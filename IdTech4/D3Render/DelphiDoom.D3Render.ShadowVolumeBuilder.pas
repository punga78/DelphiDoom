{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the clipped shadow volumes                }
{                                                                              }
{  Port of R_CreateShadowVolume (without the turbo and the offline paths),     }
{  R_CreateShadowVolumeInFrustum, R_CalcPointCull, R_AddSilEdges,              }
{  R_AddClipSilEdges, R_ClipLineToLight, R_ClipTriangleToLight,                }
{  R_ChopWinding, R_ProjectPointsToFarPlane, R_LightProjectionMatrix and       }
{  PointsOrdered (tr_stencilshadow.cpp) of the Doom 3 GPL Source Code.         }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit }
{  is derived from the Doom 3 GPL source code and is therefore available under }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ShadowVolumeBuilder;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   The shadow volume of the static path (SG_STATIC, the really large models): the back faces of the surface are
  ///   clipped to every shadow frustum of the light, copied as front caps, projected on the far plane of the frustum
  ///   as rear caps, and joined by the silhouette quads (and, for a frustum that makes clipped planes, by the quads of
  ///   the edges the clipping made). The indexes are sorted: silhouettes, rear caps, front caps. The bounds stay
  ///   cleared, as in the original. The work buffers (MAX_SHADOW_VERTS, MAX_SHADOW_INDEXES) are the object's: one
  ///   object makes one volume at a time
  /// </summary>
  TD3ShadowVolumeBuilder = class
  strict private
    type
      TClipTriangle = record
        NumVerts: Integer;
        Verts: array[0..19] of TGeoVec3;
        EdgeFlags: array[0..19] of Integer;
      end;
      TClipPingPong = array[0..1] of TClipTriangle;
      TIndexRef = record
        FrontCapStart: Integer;
        RearCapStart: Integer;
        SilStart: Integer;
        EndIndex: Integer;
      end;
    var
      FNumClipSilEdges: Integer;
      FClipSilEdges: array of array[0..1] of Integer;
      FFacing: TArray<Byte>;
      FFaceCastsShadow: TArray<Byte>;
      FRemap: TArray<Integer>;
      FNumShadowIndexes: Integer;
      FShadowIndexes: TArray<Integer>;
      FNumShadowVerts: Integer;
      FShadowVerts: TArray<TD3ShadowVertex>;
      FOverflowed: Boolean;
      FIndexRef: array[0..5] of TIndexRef;
      FIndexFrustumNumber: Integer;
    class function PointsOrdered(const AFirst, ASecond: TD3ShadowVertex): Boolean; static;
    class function ChopWinding(var AClipTris: TClipPingPong; const AInNum: Integer;
      const APlane: TGeoPlane): Integer; static;
    class function ClipLineToLight(const AStart, AEnd: TGeoVec3; const AFrustum: array of TGeoPlane;
      out AP1, AP2: TGeoVec3): Boolean; static;
    procedure SetShadowXyz(const AIndex: Integer; const APoint: TGeoVec3);
    function ClipTriangleToLight(const AA, AB, AC: TGeoVec3; const APlaneBits: Integer;
      const AFrustum: array of TGeoPlane): Boolean;
    procedure AddClipSilEdges;
    procedure AddSilEdges(const ATri: ID3TriSurface; const APointCull: TArray<Word>;
      const AFrustum: array of TGeoPlane);
    procedure CalcPointCull(const ATri: ID3TriSurface; const AFrustum: array of TGeoPlane;
      var APointCull: TArray<Word>);
    procedure ProjectPointsToFarPlane(const AModelMatrix: TD3Matrix4; const ALight: TD3RenderLightLocal;
      const ALightPlaneLocal: TGeoPlane; const AFirstShadowVert: Integer);
    procedure CreateShadowVolumeInFrustum(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; const AFrustum: array of TGeoPlane; const AMakeClippedPlanes: Boolean);
  public
    /// <summary>The work buffers</summary>
    constructor Create;
    /// <summary>
    ///   R_CreateShadowVolume for SG_STATIC: false (NULL) when the surface has no silhouette edge, no triangle facing
    ///   away from the light, no back face inside a shadow frustum or when the buffers overflow. The facing is made in
    ///   ACullInfo if missing
    /// </summary>
    function CreateShadowVolume(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo; out AVolume: TD3ShadowVolume): Boolean;
    /// <summary>
    ///   R_LightProjectionMatrix: the matrix that projects a point from the light origin on the rear plane
    ///   (rows of four)
    /// </summary>
    class procedure LightProjectionMatrix(const AOrigin: TGeoVec3; const ARearPlane: TGeoPlane;
      out AMatrix: TD3Matrix4); static;
  end;

implementation

uses
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.InteractionCull;

const
  MAX_CLIP_SIL_EDGES = 2048;
  MAX_SHADOW_INDEXES = $18000;
  MAX_SHADOW_VERTS = $18000;
  SIDE_FRONT = 0;
  SIDE_BACK = 1;
  SIDE_ON = 2;
  // the low six bits: on or outside the plane; the high six: on or inside
  INSIDE_BITS = $FC0;
  SBadSilPlanes = 'Bad sil planes';
  SBadRemap = 'R_AddSilEdges: bad remap[]';

{ TD3ShadowVolumeBuilder }

constructor TD3ShadowVolumeBuilder.Create;
begin
  inherited Create;
  SetLength(FClipSilEdges, MAX_CLIP_SIL_EDGES);
  SetLength(FShadowIndexes, MAX_SHADOW_INDEXES);
  SetLength(FShadowVerts, MAX_SHADOW_VERTS);
end;

class function TD3ShadowVolumeBuilder.PointsOrdered(const AFirst, ASecond: TD3ShadowVertex): Boolean;
var
  LFirst, LSecond: Single;
begin
  // scale by some odd numbers so -8, 8, 8 will not be equal to 8, -8, 8; in the very rare case that these might be
  // equal, all that would happen is an oportunity for a tiny rasterization shadow crack
  LFirst := AFirst.X + AFirst.Y * 127 + AFirst.Z * 1023;
  LSecond := ASecond.X + ASecond.Y * 127 + ASecond.Z * 1023;
  Result := LFirst < LSecond;
end;

class procedure TD3ShadowVolumeBuilder.LightProjectionMatrix(const AOrigin: TGeoVec3; const ARearPlane: TGeoPlane;
  out AMatrix: TD3Matrix4);
var
  LLg: Single;
begin
  // calculate the homogenious light vector (origin, 1)
  LLg := ARearPlane.A * AOrigin.X + ARearPlane.B * AOrigin.Y + ARearPlane.C * AOrigin.Z + ARearPlane.D * 1;

  // outer product
  AMatrix[0] := LLg - ARearPlane.A * AOrigin.X;
  AMatrix[1] := -ARearPlane.B * AOrigin.X;
  AMatrix[2] := -ARearPlane.C * AOrigin.X;
  AMatrix[3] := -ARearPlane.D * AOrigin.X;

  AMatrix[4] := -ARearPlane.A * AOrigin.Y;
  AMatrix[5] := LLg - ARearPlane.B * AOrigin.Y;
  AMatrix[6] := -ARearPlane.C * AOrigin.Y;
  AMatrix[7] := -ARearPlane.D * AOrigin.Y;

  AMatrix[8] := -ARearPlane.A * AOrigin.Z;
  AMatrix[9] := -ARearPlane.B * AOrigin.Z;
  AMatrix[10] := LLg - ARearPlane.C * AOrigin.Z;
  AMatrix[11] := -ARearPlane.D * AOrigin.Z;

  AMatrix[12] := -ARearPlane.A * 1;
  AMatrix[13] := -ARearPlane.B * 1;
  AMatrix[14] := -ARearPlane.C * 1;
  AMatrix[15] := LLg - ARearPlane.D * 1;
end;

procedure TD3ShadowVolumeBuilder.SetShadowXyz(const AIndex: Integer; const APoint: TGeoVec3);
begin
  FShadowVerts[AIndex].X := APoint.X;
  FShadowVerts[AIndex].Y := APoint.Y;
  FShadowVerts[AIndex].Z := APoint.Z;
end;

procedure TD3ShadowVolumeBuilder.ProjectPointsToFarPlane(const AModelMatrix: TD3Matrix4;
  const ALight: TD3RenderLightLocal; const ALightPlaneLocal: TGeoPlane; const AFirstShadowVert: Integer);
var
  LLightOrigin: TGeoVec3;
  LMatrix: TD3Matrix4;
  LIndex: Integer;
  LW, LOneOverW: Single;
  LIn: TD3ShadowVertex;
begin
  LLightOrigin := TD3Transform.GlobalPointToLocal(AModelMatrix, ALight.GlobalLightOrigin);
  LightProjectionMatrix(LLightOrigin, ALightPlaneLocal, LMatrix);

  // make a projected copy of the even verts into the odd spots
  LIndex := AFirstShadowVert;
  while LIndex < FNumShadowVerts do
  begin
    FShadowVerts[LIndex].W := 1;
    LIn := FShadowVerts[LIndex];
    LW := LIn.X * LMatrix[12] + LIn.Y * LMatrix[13] + LIn.Z * LMatrix[14] + LMatrix[15];
    if LW = 0 then
    begin
      FShadowVerts[LIndex + 1] := LIn;
      Inc(LIndex, 2);
      Continue;
    end;
    LOneOverW := 1.0 / LW;
    FShadowVerts[LIndex + 1].X := (LIn.X * LMatrix[0] + LIn.Y * LMatrix[1] + LIn.Z * LMatrix[2] + LMatrix[3]) *
      LOneOverW;
    FShadowVerts[LIndex + 1].Y := (LIn.X * LMatrix[4] + LIn.Y * LMatrix[5] + LIn.Z * LMatrix[6] + LMatrix[7]) *
      LOneOverW;
    FShadowVerts[LIndex + 1].Z := (LIn.X * LMatrix[8] + LIn.Y * LMatrix[9] + LIn.Z * LMatrix[10] + LMatrix[11]) *
      LOneOverW;
    FShadowVerts[LIndex + 1].W := 1;
    Inc(LIndex, 2);
  end;
end;

class function TD3ShadowVolumeBuilder.ChopWinding(var AClipTris: TClipPingPong; const AInNum: Integer;
  const APlane: TGeoPlane): Integer;
var
  LDists: array[0..20] of Single;
  LSides: array[0..20] of Integer;
  LCounts: array[0..2] of Integer;
  LDot: Single;
  LIndex, LAxis, LOutNum: Integer;
  LP1, LP2, LMid: TGeoVec3;
begin
  LOutNum := AInNum xor 1;
  LCounts[0] := 0;
  LCounts[1] := 0;
  LCounts[2] := 0;

  // determine sides for each point
  for LIndex := 0 to AClipTris[AInNum].NumVerts - 1 do
  begin
    LDot := APlane.Distance(AClipTris[AInNum].Verts[LIndex]);
    LDists[LIndex] := LDot;
    if LDot < -D3_LIGHT_CLIP_EPSILON then
      LSides[LIndex] := SIDE_BACK
    else if LDot > D3_LIGHT_CLIP_EPSILON then
      LSides[LIndex] := SIDE_FRONT
    else
      LSides[LIndex] := SIDE_ON;
    Inc(LCounts[LSides[LIndex]]);
  end;

  // if none in front, it is completely clipped away
  if LCounts[SIDE_FRONT] = 0 then
  begin
    AClipTris[AInNum].NumVerts := 0;
    Exit(AInNum);
  end;
  // inout stays the same
  if LCounts[SIDE_BACK] = 0 then
    Exit(AInNum);

  // avoid wrapping checks by duplicating first value to end
  LIndex := AClipTris[AInNum].NumVerts;
  LSides[LIndex] := LSides[0];
  LDists[LIndex] := LDists[0];
  AClipTris[AInNum].Verts[LIndex] := AClipTris[AInNum].Verts[0];
  AClipTris[AInNum].EdgeFlags[LIndex] := AClipTris[AInNum].EdgeFlags[0];

  AClipTris[LOutNum].NumVerts := 0;
  for LIndex := 0 to AClipTris[AInNum].NumVerts - 1 do
  begin
    LP1 := AClipTris[AInNum].Verts[LIndex];

    if LSides[LIndex] <> SIDE_BACK then
    begin
      AClipTris[LOutNum].Verts[AClipTris[LOutNum].NumVerts] := LP1;
      if (LSides[LIndex] = SIDE_ON) and (LSides[LIndex + 1] = SIDE_BACK) then
        AClipTris[LOutNum].EdgeFlags[AClipTris[LOutNum].NumVerts] := 1
      else
        AClipTris[LOutNum].EdgeFlags[AClipTris[LOutNum].NumVerts] := AClipTris[AInNum].EdgeFlags[LIndex];
      Inc(AClipTris[LOutNum].NumVerts);
    end;

    if ((LSides[LIndex] = SIDE_FRONT) and (LSides[LIndex + 1] = SIDE_BACK)) or
      ((LSides[LIndex] = SIDE_BACK) and (LSides[LIndex + 1] = SIDE_FRONT)) then
    begin
      // generate a split point
      LP2 := AClipTris[AInNum].Verts[LIndex + 1];
      LDot := LDists[LIndex] / (LDists[LIndex] - LDists[LIndex + 1]);
      for LAxis := 0 to 2 do
        LMid[LAxis] := LP1[LAxis] + LDot * (LP2[LAxis] - LP1[LAxis]);
      AClipTris[LOutNum].Verts[AClipTris[LOutNum].NumVerts] := LMid;

      // set the edge flag
      if LSides[LIndex + 1] <> SIDE_FRONT then
        AClipTris[LOutNum].EdgeFlags[AClipTris[LOutNum].NumVerts] := 1
      else
        AClipTris[LOutNum].EdgeFlags[AClipTris[LOutNum].NumVerts] := AClipTris[AInNum].EdgeFlags[LIndex];
      Inc(AClipTris[LOutNum].NumVerts);
    end;
  end;

  Result := LOutNum;
end;

function TD3ShadowVolumeBuilder.ClipTriangleToLight(const AA, AB, AC: TGeoVec3; const APlaneBits: Integer;
  const AFrustum: array of TGeoPlane): Boolean;
var
  LPingPong: TClipPingPong;
  LPlane, LPoint, LCurrent, LBase: Integer;
begin
  LPingPong[0].NumVerts := 3;
  LPingPong[0].EdgeFlags[0] := 0;
  LPingPong[0].EdgeFlags[1] := 0;
  LPingPong[0].EdgeFlags[2] := 0;
  LPingPong[0].Verts[0] := AA;
  LPingPong[0].Verts[1] := AB;
  LPingPong[0].Verts[2] := AC;

  LCurrent := 0;
  for LPlane := 0 to 5 do
    if APlaneBits and (1 shl LPlane) <> 0 then
    begin
      LCurrent := ChopWinding(LPingPong, LCurrent, AFrustum[LPlane]);
      if LPingPong[LCurrent].NumVerts < 1 then
        Exit(False);
    end;

  // copy the clipped points out to shadowVerts
  if FNumShadowVerts + LPingPong[LCurrent].NumVerts * 2 > MAX_SHADOW_VERTS then
  begin
    FOverflowed := True;
    Exit(False);
  end;

  LBase := FNumShadowVerts;
  for LPoint := 0 to LPingPong[LCurrent].NumVerts - 1 do
    SetShadowXyz(LBase + LPoint * 2, LPingPong[LCurrent].Verts[LPoint]);
  Inc(FNumShadowVerts, LPingPong[LCurrent].NumVerts * 2);

  if FNumShadowIndexes + 3 * (LPingPong[LCurrent].NumVerts - 2) > MAX_SHADOW_INDEXES then
  begin
    FOverflowed := True;
    Exit(False);
  end;

  for LPoint := 2 to LPingPong[LCurrent].NumVerts - 1 do
  begin
    FShadowIndexes[FNumShadowIndexes] := LBase + LPoint * 2;
    FShadowIndexes[FNumShadowIndexes + 1] := LBase + (LPoint - 1) * 2;
    FShadowIndexes[FNumShadowIndexes + 2] := LBase;
    Inc(FNumShadowIndexes, 3);
  end;

  // any edges that were created by the clipping process will have a silhouette quad created for it, because it is
  // one of the exterior bounds of the shadow volume
  for LPoint := 0 to LPingPong[LCurrent].NumVerts - 1 do
    if LPingPong[LCurrent].EdgeFlags[LPoint] <> 0 then
    begin
      if FNumClipSilEdges = MAX_CLIP_SIL_EDGES then
        Break;
      FClipSilEdges[FNumClipSilEdges][0] := LBase + LPoint * 2;
      if LPoint = LPingPong[LCurrent].NumVerts - 1 then
        FClipSilEdges[FNumClipSilEdges][1] := LBase
      else
        FClipSilEdges[FNumClipSilEdges][1] := LBase + (LPoint + 1) * 2;
      Inc(FNumClipSilEdges);
    end;

  Result := True;
end;

class function TD3ShadowVolumeBuilder.ClipLineToLight(const AStart, AEnd: TGeoVec3;
  const AFrustum: array of TGeoPlane; out AP1, AP2: TGeoVec3): Boolean;
var
  LPlane, LAxis: Integer;
  LD1, LD2, LFraction: Single;
  LClipped: TGeoVec3;
begin
  AP1 := AStart;
  AP2 := AEnd;

  // clip it
  for LPlane := 0 to 5 do
  begin
    LD1 := AFrustum[LPlane].Distance(AP1);
    LD2 := AFrustum[LPlane].Distance(AP2);

    // if both on or in front, not clipped to this plane
    if (LD1 > -D3_LIGHT_CLIP_EPSILON) and (LD2 > -D3_LIGHT_CLIP_EPSILON) then
      Continue;

    // if one is behind and the other isn't clearly in front, the edge is clipped off
    if (LD1 <= -D3_LIGHT_CLIP_EPSILON) and (LD2 < D3_LIGHT_CLIP_EPSILON) then
      Exit(False);
    if (LD2 <= -D3_LIGHT_CLIP_EPSILON) and (LD1 < D3_LIGHT_CLIP_EPSILON) then
      Exit(False);

    // clip it, keeping the negative side
    LFraction := LD1 / (LD1 - LD2);
    for LAxis := 0 to 2 do
      LClipped[LAxis] := AP1[LAxis] + LFraction * (AP2[LAxis] - AP1[LAxis]);
    if LD1 < 0 then
      AP1 := LClipped
    else
      AP2 := LClipped;
  end;

  // retain a fragment
  Result := True;
end;

procedure TD3ShadowVolumeBuilder.AddClipSilEdges;
var
  LEdge, LV1, LV2: Integer;
begin
  // don't allow it to overflow
  if FNumShadowIndexes + FNumClipSilEdges * 6 > MAX_SHADOW_INDEXES then
  begin
    FOverflowed := True;
    Exit;
  end;

  for LEdge := 0 to FNumClipSilEdges - 1 do
  begin
    LV1 := FClipSilEdges[LEdge][0];
    LV2 := FClipSilEdges[LEdge][1];
    if PointsOrdered(FShadowVerts[LV1], FShadowVerts[LV2]) then
    begin
      FShadowIndexes[FNumShadowIndexes] := LV1;
      FShadowIndexes[FNumShadowIndexes + 1] := LV2;
      FShadowIndexes[FNumShadowIndexes + 2] := LV1 + 1;
      FShadowIndexes[FNumShadowIndexes + 3] := LV2;
      FShadowIndexes[FNumShadowIndexes + 4] := LV2 + 1;
      FShadowIndexes[FNumShadowIndexes + 5] := LV1 + 1;
    end
    else
    begin
      FShadowIndexes[FNumShadowIndexes] := LV1;
      FShadowIndexes[FNumShadowIndexes + 1] := LV2;
      FShadowIndexes[FNumShadowIndexes + 2] := LV2 + 1;
      FShadowIndexes[FNumShadowIndexes + 3] := LV1;
      FShadowIndexes[FNumShadowIndexes + 4] := LV2 + 1;
      FShadowIndexes[FNumShadowIndexes + 5] := LV1 + 1;
    end;
    Inc(FNumShadowIndexes, 6);
  end;
end;

procedure TD3ShadowVolumeBuilder.AddSilEdges(const ATri: ID3TriSurface; const APointCull: TArray<Word>;
  const AFrustum: array of TGeoPlane);
var
  LSilEdges: TArray<TD3SilEdge>;
  LVerts: TArray<TGeoVec3>;
  LEdge, LV1, LV2, LNumPlanes: Integer;
  LSil: TD3SilEdge;
  LP1, LP2: TGeoVec3;
begin
  LSilEdges := ATri.SilEdges;
  LVerts := ATri.Verts;
  LNumPlanes := ATri.NumIndexes div 3;

  // add sil edges for any true silhouette boundaries on the surface
  for LEdge := 0 to High(LSilEdges) do
  begin
    LSil := LSilEdges[LEdge];
    if (LSil.P1 < 0) or (LSil.P1 > LNumPlanes) or (LSil.P2 < 0) or (LSil.P2 > LNumPlanes) then
      raise ED3RenderException.Create(SBadSilPlanes);

    // an edge will be a silhouette edge if the face on one side casts a shadow, but the face on the other side
    // doesn't. This will cause edges that are exactly on the frustum plane to be considered sil edges if the face
    // inside casts a shadow.
    if FFaceCastsShadow[LSil.P1] xor FFaceCastsShadow[LSil.P2] = 0 then
      Continue;

    // if the edge is completely off the negative side of a frustum plane, don't add it at all (EDGE_CULLED). This
    // can still happen even if the face is visible and casting a shadow if it is partially clipped
    if (APointCull[LSil.V1] xor INSIDE_BITS) and (APointCull[LSil.V2] xor INSIDE_BITS) and INSIDE_BITS <> 0 then
      Continue;

    // see if the edge needs to be clipped (EDGE_CLIPPED)
    if APointCull[LSil.V1] and APointCull[LSil.V2] and INSIDE_BITS <> INSIDE_BITS then
    begin
      if FNumShadowVerts + 4 > MAX_SHADOW_VERTS then
      begin
        FOverflowed := True;
        Exit;
      end;
      LV1 := FNumShadowVerts;
      LV2 := LV1 + 2;
      if not ClipLineToLight(LVerts[LSil.V1], LVerts[LSil.V2], AFrustum, LP1, LP2) then
        // clipped away
        Continue;
      SetShadowXyz(LV1, LP1);
      SetShadowXyz(LV2, LP2);
      Inc(FNumShadowVerts, 4);
    end
    else
    begin
      // use the entire edge
      LV1 := FRemap[LSil.V1];
      LV2 := FRemap[LSil.V2];
      if (LV1 < 0) or (LV2 < 0) then
        raise ED3RenderException.Create(SBadRemap);
    end;

    // don't overflow
    if FNumShadowIndexes + 6 > MAX_SHADOW_INDEXES then
    begin
      FOverflowed := True;
      Exit;
    end;

    // we need to choose the correct way of triangulating the silhouette quad consistantly between any two points,
    // no matter which order they are specified. If this wasn't done, slight rasterization cracks would show in the
    // shadow volume when two sil edges were exactly coincident
    if FFaceCastsShadow[LSil.P2] <> 0 then
    begin
      if PointsOrdered(FShadowVerts[LV1], FShadowVerts[LV2]) then
      begin
        FShadowIndexes[FNumShadowIndexes] := LV1;
        FShadowIndexes[FNumShadowIndexes + 1] := LV1 + 1;
        FShadowIndexes[FNumShadowIndexes + 2] := LV2;
        FShadowIndexes[FNumShadowIndexes + 3] := LV2;
        FShadowIndexes[FNumShadowIndexes + 4] := LV1 + 1;
        FShadowIndexes[FNumShadowIndexes + 5] := LV2 + 1;
      end
      else
      begin
        FShadowIndexes[FNumShadowIndexes] := LV1;
        FShadowIndexes[FNumShadowIndexes + 1] := LV2 + 1;
        FShadowIndexes[FNumShadowIndexes + 2] := LV2;
        FShadowIndexes[FNumShadowIndexes + 3] := LV1;
        FShadowIndexes[FNumShadowIndexes + 4] := LV1 + 1;
        FShadowIndexes[FNumShadowIndexes + 5] := LV2 + 1;
      end;
    end
    else if PointsOrdered(FShadowVerts[LV1], FShadowVerts[LV2]) then
    begin
      FShadowIndexes[FNumShadowIndexes] := LV1;
      FShadowIndexes[FNumShadowIndexes + 1] := LV2;
      FShadowIndexes[FNumShadowIndexes + 2] := LV1 + 1;
      FShadowIndexes[FNumShadowIndexes + 3] := LV2;
      FShadowIndexes[FNumShadowIndexes + 4] := LV2 + 1;
      FShadowIndexes[FNumShadowIndexes + 5] := LV1 + 1;
    end
    else
    begin
      FShadowIndexes[FNumShadowIndexes] := LV1;
      FShadowIndexes[FNumShadowIndexes + 1] := LV2;
      FShadowIndexes[FNumShadowIndexes + 2] := LV2 + 1;
      FShadowIndexes[FNumShadowIndexes + 3] := LV1;
      FShadowIndexes[FNumShadowIndexes + 4] := LV2 + 1;
      FShadowIndexes[FNumShadowIndexes + 5] := LV1 + 1;
    end;
    Inc(FNumShadowIndexes, 6);
  end;
end;

procedure TD3ShadowVolumeBuilder.CalcPointCull(const ATri: ID3TriSurface; const AFrustum: array of TGeoPlane;
  var APointCull: TArray<Word>);
var
  LVerts: TArray<TGeoVec3>;
  LPlane, LFrontBits, LVertex: Integer;
  LSide1, LSide2: TArray<Byte>;
  LPlaneSide: Single;
begin
  LVerts := ATri.Verts;
  SetLength(FRemap, Length(LVerts));
  for LVertex := 0 to High(FRemap) do
    FRemap[LVertex] := -1;

  LFrontBits := 0;
  for LPlane := 0 to 5 do
    // get front bits for the whole surface
    if ATri.Bounds.PlaneDistance(AFrustum[LPlane]) >= D3_LIGHT_CLIP_EPSILON then
      LFrontBits := LFrontBits or (1 shl (LPlane + 6));

  // initialize point cull
  SetLength(APointCull, Length(LVerts));
  for LVertex := 0 to High(APointCull) do
    APointCull[LVertex] := LFrontBits;

  // if the surface is not completely inside the light frustum
  if LFrontBits = INSIDE_BITS then
    Exit;

  SetLength(LSide1, Length(LVerts));
  SetLength(LSide2, Length(LVerts));
  for LPlane := 0 to 5 do
  begin
    if LFrontBits and (1 shl (LPlane + 6)) <> 0 then
      Continue;
    for LVertex := 0 to High(LVerts) do
    begin
      LPlaneSide := AFrustum[LPlane].A * LVerts[LVertex].X + AFrustum[LPlane].B * LVerts[LVertex].Y +
        AFrustum[LPlane].C * LVerts[LVertex].Z + AFrustum[LPlane].D;
      if LPlaneSide < D3_LIGHT_CLIP_EPSILON then
        LSide1[LVertex] := LSide1[LVertex] or (1 shl LPlane);
      if LPlaneSide > -D3_LIGHT_CLIP_EPSILON then
        LSide2[LVertex] := LSide2[LVertex] or (1 shl LPlane);
    end;
  end;
  for LVertex := 0 to High(LVerts) do
    APointCull[LVertex] := APointCull[LVertex] or LSide1[LVertex] or (LSide2[LVertex] shl 6);
end;

procedure TD3ShadowVolumeBuilder.CreateShadowVolumeInFrustum(const AModelMatrix: TD3Matrix4;
  const ATri: ID3TriSurface; const ALight: TD3RenderLightLocal; const AFrustum: array of TGeoPlane;
  const AMakeClippedPlanes: Boolean);
var
  LPointCull: TArray<Word>;
  LSilIndexes: TArray<Integer>;
  LVerts: TArray<TGeoVec3>;
  LFirstShadowIndex, LFirstShadowVert, LNumTris, LTriangle, LI1, LI2, LI3, LCullBits, LNumCapIndexes: Integer;
  LIndex, LPreSilIndexes: Integer;

  procedure CopyVertex(const AVertex: Integer);
  begin
    // a point that is on the plane is NOT culled (POINT_CULLED)
    if (LPointCull[AVertex] and INSIDE_BITS = INSIDE_BITS) and (FRemap[AVertex] = -1) then
    begin
      FRemap[AVertex] := FNumShadowVerts;
      SetShadowXyz(FNumShadowVerts, LVerts[AVertex]);
      Inc(FNumShadowVerts, 2);
    end;
  end;

begin
  // test the vertexes for inside the light frustum, which will allow us to completely cull away some triangles from
  // consideration
  CalcPointCull(ATri, AFrustum, LPointCull);

  // this may not be the first frustum added to the volume
  LFirstShadowIndex := FNumShadowIndexes;
  LFirstShadowVert := FNumShadowVerts;
  LSilIndexes := ATri.SilIndexes;
  LVerts := ATri.Verts;

  // decide which triangles front shadow volumes, clipping as needed
  FNumClipSilEdges := 0;
  LNumTris := ATri.NumIndexes div 3;
  for LTriangle := 0 to LNumTris - 1 do
  begin
    // until shown otherwise
    FFaceCastsShadow[LTriangle] := 0;

    // if it isn't facing the right way, don't add it to the shadow volume
    if FFacing[LTriangle] <> 0 then
      Continue;

    LI1 := LSilIndexes[LTriangle * 3];
    LI2 := LSilIndexes[LTriangle * 3 + 1];
    LI3 := LSilIndexes[LTriangle * 3 + 2];

    // if all the verts are off one side of the frustum, don't add any of them (TRIANGLE_CULLED)
    if LPointCull[LI1] and LPointCull[LI2] and LPointCull[LI3] and $3F <> 0 then
      Continue;

    // make sure the verts that are not on the negative sides of the frustum are copied over. we need to get the
    // original verts even from clipped triangles so the edges reference correctly, because an edge may be unclipped
    // even when a triangle is clipped.
    if FNumShadowVerts + 6 > MAX_SHADOW_VERTS then
    begin
      FOverflowed := True;
      Exit;
    end;
    CopyVertex(LI1);
    CopyVertex(LI2);
    CopyVertex(LI3);

    // clip the triangle if any points are on the negative sides (TRIANGLE_CLIPPED)
    if LPointCull[LI1] and LPointCull[LI2] and LPointCull[LI3] and INSIDE_BITS <> INSIDE_BITS then
    begin
      LCullBits := ((LPointCull[LI1] xor INSIDE_BITS) or (LPointCull[LI2] xor INSIDE_BITS) or
        (LPointCull[LI3] xor INSIDE_BITS)) shr 6;
      // this will also define clip edges that will become silhouette planes
      if ClipTriangleToLight(LVerts[LI1], LVerts[LI2], LVerts[LI3], LCullBits, AFrustum) then
        FFaceCastsShadow[LTriangle] := 1;
    end
    else
    begin
      // instead of overflowing or drawing a streamer shadow, don't draw a shadow at all
      if FNumShadowIndexes + 3 > MAX_SHADOW_INDEXES then
      begin
        FOverflowed := True;
        Exit;
      end;
      if (FRemap[LI1] = -1) or (FRemap[LI2] = -1) or (FRemap[LI3] = -1) then
        raise ED3RenderException.Create(SBadRemap);
      FShadowIndexes[FNumShadowIndexes] := FRemap[LI3];
      FShadowIndexes[FNumShadowIndexes + 1] := FRemap[LI2];
      FShadowIndexes[FNumShadowIndexes + 2] := FRemap[LI1];
      Inc(FNumShadowIndexes, 3);
      FFaceCastsShadow[LTriangle] := 1;
    end;
  end;

  // add indexes for the back caps, which will just be reversals of the front caps using the back vertexes
  LNumCapIndexes := FNumShadowIndexes - LFirstShadowIndex;

  // if no faces have been defined for the shadow volume, there won't be anything at all
  if LNumCapIndexes = 0 then
    Exit;

  // the dangling edge "face" is never considered to cast a shadow, so any face with dangling edges that casts a
  // shadow will have it's dangling sil edge trigger a sil plane
  FFaceCastsShadow[LNumTris] := 0;

  // instead of overflowing or drawing a streamer shadow, don't draw a shadow at all if we ran out of space
  if FNumShadowIndexes + LNumCapIndexes > MAX_SHADOW_INDEXES then
  begin
    FOverflowed := True;
    Exit;
  end;
  LIndex := 0;
  while LIndex < LNumCapIndexes do
  begin
    FShadowIndexes[FNumShadowIndexes + LIndex] := FShadowIndexes[LFirstShadowIndex + LIndex + 2] + 1;
    FShadowIndexes[FNumShadowIndexes + LIndex + 1] := FShadowIndexes[LFirstShadowIndex + LIndex + 1] + 1;
    FShadowIndexes[FNumShadowIndexes + LIndex + 2] := FShadowIndexes[LFirstShadowIndex + LIndex] + 1;
    Inc(LIndex, 3);
  end;
  Inc(FNumShadowIndexes, LNumCapIndexes);

  LPreSilIndexes := FNumShadowIndexes;

  // if any triangles were clipped, we will have a list of edges on the frustum which must now become sil edges
  if AMakeClippedPlanes then
    AddClipSilEdges;

  // any edges that are a transition between a shadowing and non-shadowing triangle will cast a silhouette edge
  AddSilEdges(ATri, LPointCull, AFrustum);

  // project all of the vertexes to the shadow plane, generating an equal number of back vertexes
  ProjectPointsToFarPlane(AModelMatrix, ALight, AFrustum[5], LFirstShadowVert);

  // note the index distribution so we can sort all the caps after all the sils
  FIndexRef[FIndexFrustumNumber].FrontCapStart := LFirstShadowIndex;
  FIndexRef[FIndexFrustumNumber].RearCapStart := LFirstShadowIndex + LNumCapIndexes;
  FIndexRef[FIndexFrustumNumber].SilStart := LPreSilIndexes;
  FIndexRef[FIndexFrustumNumber].EndIndex := FNumShadowIndexes;
  Inc(FIndexFrustumNumber);
end;

function TD3ShadowVolumeBuilder.CreateShadowVolume(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
  const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo; out AVolume: TD3ShadowVolume): Boolean;
var
  LFrustums: TArray<TD3ShadowFrustum>;
  LFrustum: array[0..5] of TGeoPlane;
  LNumFaces, LFace, LFrustumNum, LPlane, LOldFrustumNumber, LCapPlaneBits, LRef, LCount, LOut: Integer;
  LAllFront: Boolean;
begin
  AVolume := Default(TD3ShadowVolume);
  if (Length(ATri.SilEdges) = 0) or (ATri.NumIndexes = 0) or (ATri.NumVerts = 0) then
    Exit(False);

  TD3InteractionCull.CalcFacing(AModelMatrix, ATri, ALight, ACullInfo);

  // if no faces are the right direction, don't make a shadow at all
  LNumFaces := ATri.NumIndexes div 3;
  LAllFront := True;
  for LFace := 0 to LNumFaces - 1 do
    if ACullInfo.Facing[LFace] = 0 then
    begin
      LAllFront := False;
      Break;
    end;
  if LAllFront then
    Exit(False);

  // clear the shadow volume
  FNumShadowIndexes := 0;
  FNumShadowVerts := 0;
  FOverflowed := False;
  FIndexFrustumNumber := 0;
  LCapPlaneBits := 0;

  // the facing information will be the same for all six projections from a point light
  FFacing := ACullInfo.Facing;
  // + 1 for fake dangling edge face
  SetLength(FFaceCastsShadow, LNumFaces + 1);

  // run through all the shadow frustums, which is one for a projected light, and usually six for a point light, but
  // point lights with centers outside the box may have less
  LFrustums := ALight.ShadowFrustums;
  for LFrustumNum := 0 to High(LFrustums) do
  begin
    // transform the planes into entity space; try to cull the entire surface against this frustum
    LPlane := 0;
    while LPlane < LFrustums[LFrustumNum].NumPlanes do
    begin
      LFrustum[LPlane] := TD3Transform.GlobalPlaneToLocal(AModelMatrix, LFrustums[LFrustumNum].Planes[LPlane]);
      if ATri.Bounds.PlaneDistance(LFrustum[LPlane]) < -D3_LIGHT_CLIP_EPSILON then
        Break;
      Inc(LPlane);
    end;
    if LPlane <> LFrustums[LFrustumNum].NumPlanes then
      Continue;

    // we need to check all the triangles
    LOldFrustumNumber := FIndexFrustumNumber;
    CreateShadowVolumeInFrustum(AModelMatrix, ATri, ALight, LFrustum, LFrustums[LFrustumNum].MakeClippedPlanes);

    // if we couldn't make a complete shadow volume, it is better to not draw one at all, avoiding streamer problems
    if FOverflowed then
      Exit(False);

    // note that we have caps projected against this frustum, which may allow us to skip drawing the caps if all
    // projected planes face away from the viewer and the viewer is outside the light volume
    if FIndexFrustumNumber <> LOldFrustumNumber then
      LCapPlaneBits := LCapPlaneBits or (1 shl LFrustumNum);
  end;

  // if no faces have been defined for the shadow volume, there won't be anything at all
  if FNumShadowIndexes = 0 then
    Exit(False);

  // we might consider setting the bounds, but it would only help for large lights that are partially off screen
  AVolume.Bounds.Clear;
  AVolume.NumVerts := FNumShadowVerts;
  AVolume.Verts := Copy(FShadowVerts, 0, FNumShadowVerts);
  SetLength(AVolume.Indexes, FNumShadowIndexes);
  AVolume.ShadowCapPlaneBits := LCapPlaneBits;

  // copy the sil indexes first, then the rear caps, then the front caps
  LOut := 0;
  for LRef := 0 to FIndexFrustumNumber - 1 do
    for LCount := FIndexRef[LRef].SilStart to FIndexRef[LRef].EndIndex - 1 do
    begin
      AVolume.Indexes[LOut] := FShadowIndexes[LCount];
      Inc(LOut);
    end;
  AVolume.NumShadowIndexesNoCaps := LOut;
  for LRef := 0 to FIndexFrustumNumber - 1 do
    for LCount := FIndexRef[LRef].RearCapStart to FIndexRef[LRef].SilStart - 1 do
    begin
      AVolume.Indexes[LOut] := FShadowIndexes[LCount];
      Inc(LOut);
    end;
  AVolume.NumShadowIndexesNoFrontCaps := LOut;
  for LRef := 0 to FIndexFrustumNumber - 1 do
    for LCount := FIndexRef[LRef].FrontCapStart to FIndexRef[LRef].RearCapStart - 1 do
    begin
      AVolume.Indexes[LOut] := FShadowIndexes[LCount];
      Inc(LOut);
    end;
  Result := True;
end;

end.
