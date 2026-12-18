{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the decals of an entity                   }
{                                                                              }
{  Port of idRenderModelDecal (ModelDecal.h, ModelDecal.cpp) and of            }
{  idSIMD_Generic::DecalPointCull (Simd_Generic.cpp) of the Doom 3 GPL Source  }
{  Code, without the vertex cache, the demo files and the draw surface of the  }
{  backend. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.  }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.RenderModelDecal;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.TexturedWinding, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.Decal.Types;

const
  /// <summary>The vertexes of one decal block (MAX_DECAL_VERTS)</summary>
  D3_MAX_DECAL_VERTS = 40;
  /// <summary>The indexes of one decal block (MAX_DECAL_INDEXES)</summary>
  D3_MAX_DECAL_INDEXES = 60;

type
  /// <summary>
  ///   A block of decal triangles of one material (idRenderModelDecal) and the next block of the chain of the
  ///   entity: at most D3_MAX_DECAL_VERTS vertexes and D3_MAX_DECAL_INDEXES indexes, every triangle with the time it
  ///   was made. A block without a material takes the first winding given; a winding that does not fit, or has
  ///   another material, goes down the chain and a new block is put at the end. A block does not own the next one:
  ///   FreeChain frees a chain, RemoveFadedDecals frees the blocks it takes off
  /// </summary>
  TD3RenderModelDecal = class
  strict private
    FMaterialName: AnsiString;
    FHasMaterial: Boolean;
    FDecalInfo: TD3DecalInfo;
    FNumVerts: Integer;
    FNumIndexes: Integer;
    FVerts: array[0..D3_MAX_DECAL_VERTS - 1] of TD3DecalVertex;
    FVertDepthFade: array[0..D3_MAX_DECAL_VERTS - 1] of Single;
    FIndexes: array[0..D3_MAX_DECAL_INDEXES - 1] of Integer;
    FIndexStartTime: array[0..D3_MAX_DECAL_INDEXES - 1] of Integer;
    FNext: TD3RenderModelDecal;
    function GetVert(AIndex: Integer): TD3DecalVertex;
    function GetVertDepthFade(AIndex: Integer): Single;
    function GetIndex(AIndex: Integer): Integer;
    function GetIndexStartTime(AIndex: Integer): Integer;
  public
    /// <summary>
    ///   AddWinding: the triangles of the winding as a fan, in this block or further down the chain. The color of a
    ///   vertex is the start color of the material scaled by how far it is from the fade planes
    /// </summary>
    procedure AddWinding(const AWinding: TGeoTexturedWinding; const AMaterialName: AnsiString;
      const ADecalInfo: TD3DecalInfo; const AFadePlanes: TD3DecalFadePlanes; const AFadeDepth: Single;
      const AStartTime: Integer);
    /// <summary>
    ///   AddDepthFadedWinding: the parts of the winding behind each fade plane are added first (cut at 0.1), then
    ///   what is left
    /// </summary>
    procedure AddDepthFadedWinding(const AWinding: TGeoTexturedWinding; const AMaterialName: AnsiString;
      const ADecalInfo: TD3DecalInfo; const AFadePlanes: TD3DecalFadePlanes; const AFadeDepth: Single;
      const AStartTime: Integer);
    /// <summary>
    ///   CreateDecal: every triangle of every surface of the model (with triangles and a material that allows
    ///   overlays, or any with Force) that is not off one side of the volume and not turned away (when the surface
    ///   has its face planes) is clipped to the volume and added with its texture coordinates. AModel needs
    ///   ID3RenderModelSurfaces and ID3RenderModelGeometry, otherwise nothing is added
    /// </summary>
    procedure CreateDecal(const AModel: ID3RenderModel; const AMaterials: ID3RenderMaterials;
      const ALocalInfo: TD3DecalProjectionInfo);
    /// <summary>
    ///   RemoveFadedDecals: takes off (and frees) the triangles that have faded away at the time, the vertexes no
    ///   longer used and the blocks left empty or without a material, from the end of the chain; the new head
    /// </summary>
    class function RemoveFadedDecals(const ADecals: TD3RenderModelDecal; const ATime: Integer): TD3RenderModelDecal;
      static;
    /// <summary>Frees every block of the chain (R_FreeEntityDefDecals)</summary>
    class procedure FreeChain(var ADecals: TD3RenderModelDecal); static;
    /// <summary>
    ///   AddDecalDrawSurf without the vertex cache: the vertex colors of the triangles that are fading at the time
    ///   are set (in the block: the original changes them in place) and the draw surface gets a copy of the
    ///   vertexes and indexes. False (and nothing changes) for a block without indexes
    /// </summary>
    function MakeDrawSurf(const ATime: Integer; var ADrawSurf: TD3DrawSurf): Boolean;
    /// <summary>
    ///   DecalPointCull: for every vertex one bit for each plane it is behind (the sign bit of the distance: -0
    ///   counts), then the six low bits flipped
    /// </summary>
    class function PointCull(const APlanes: array of TGeoPlane; const AVerts: TArray<TGeoVec3>): TArray<Byte>; static;
    /// <summary>The next block of the chain, nil at the end</summary>
    property Next: TD3RenderModelDecal read FNext;
    /// <summary>The material of the block, empty when it has none yet</summary>
    property MaterialName: AnsiString read FMaterialName;
    /// <summary>The block has a material</summary>
    property HasMaterial: Boolean read FHasMaterial;
    /// <summary>The number of vertexes</summary>
    property NumVerts: Integer read FNumVerts;
    /// <summary>The number of indexes</summary>
    property NumIndexes: Integer read FNumIndexes;
    /// <summary>A vertex</summary>
    property Verts[AIndex: Integer]: TD3DecalVertex read GetVert;
    /// <summary>The fade by depth of a vertex (vertDepthFade)</summary>
    property VertDepthFade[AIndex: Integer]: Single read GetVertDepthFade;
    /// <summary>An index</summary>
    property Indexes[AIndex: Integer]: Integer read GetIndex;
    /// <summary>The time the triangle of the index was made (indexStartTime)</summary>
    property IndexStartTime[AIndex: Integer]: Integer read GetIndexStartTime;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Types, DelphiDoom.Geometry.TexturedPoint, DelphiDoom.IdLib.Math.Math,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.TriSurface.Intf;

const
  // the float constants of the original (0.99f, -0.1f): an Extended literal would compare differently
  FADE_LIMIT: Single = 0.99;
  BACK_FACE_LIMIT: Single = -0.1;

{ TD3RenderModelDecal }

function TD3RenderModelDecal.GetVert(AIndex: Integer): TD3DecalVertex;
begin
  Result := FVerts[AIndex];
end;

function TD3RenderModelDecal.GetVertDepthFade(AIndex: Integer): Single;
begin
  Result := FVertDepthFade[AIndex];
end;

function TD3RenderModelDecal.GetIndex(AIndex: Integer): Integer;
begin
  Result := FIndexes[AIndex];
end;

function TD3RenderModelDecal.GetIndexStartTime(AIndex: Integer): Integer;
begin
  Result := FIndexStartTime[AIndex];
end;

// the color byte of a vertex: FtoiFast of the float (round to nearest) clamped to 0 .. 255
function ColorByte(const AValue: Single): Byte;
var
  LColor: Integer;
begin
  LColor := TIdMath.FtoiFast(AValue);
  if LColor < 0 then
    LColor := 0
  else if LColor > 255 then
    LColor := 255;
  Result := LColor;
end;

procedure TD3RenderModelDecal.AddWinding(const AWinding: TGeoTexturedWinding; const AMaterialName: AnsiString;
  const ADecalInfo: TD3DecalInfo; const AFadePlanes: TD3DecalFadePlanes; const AFadeDepth: Single;
  const AStartTime: Integer);
var
  LIndex, LComponent, LVertex: Integer;
  LInverseFadeDepth, LFade, LColor: Single;
begin
  if (not FHasMaterial or (FMaterialName = AMaterialName)) and
    (FNumVerts + AWinding.NumPoints < D3_MAX_DECAL_VERTS) and
    (FNumIndexes + (AWinding.NumPoints - 2) * 3 < D3_MAX_DECAL_INDEXES) then
  begin
    FMaterialName := AMaterialName;
    FHasMaterial := True;
    // add to this decal
    FDecalInfo := ADecalInfo;
    LInverseFadeDepth := -1.0 / AFadeDepth;

    for LIndex := 0 to AWinding.NumPoints - 1 do
    begin
      LFade := AFadePlanes[0].Distance(AWinding[LIndex].Xyz) * LInverseFadeDepth;
      if LFade < 0 then
        LFade := AFadePlanes[1].Distance(AWinding[LIndex].Xyz) * LInverseFadeDepth;
      if LFade < 0 then
        LFade := 0
      else if LFade > FADE_LIMIT then
        LFade := 1;
      LFade := 1 - LFade;
      LVertex := FNumVerts + LIndex;
      FVertDepthFade[LVertex] := LFade;
      FVerts[LVertex].Xyz := AWinding[LIndex].Xyz;
      FVerts[LVertex].S := AWinding[LIndex].S;
      FVerts[LVertex].T := AWinding[LIndex].T;
      for LComponent := 0 to 3 do
      begin
        LColor := FDecalInfo.Start[LComponent] * LFade * 255;
        FVerts[LVertex].Color[LComponent] := ColorByte(LColor);
      end;
    end;
    for LIndex := 2 to AWinding.NumPoints - 1 do
    begin
      FIndexes[FNumIndexes + 0] := FNumVerts;
      FIndexes[FNumIndexes + 1] := FNumVerts + LIndex - 1;
      FIndexes[FNumIndexes + 2] := FNumVerts + LIndex;
      FIndexStartTime[FNumIndexes] := AStartTime;
      FIndexStartTime[FNumIndexes + 1] := AStartTime;
      FIndexStartTime[FNumIndexes + 2] := AStartTime;
      Inc(FNumIndexes, 3);
    end;
    Inc(FNumVerts, AWinding.NumPoints);
    Exit;
  end;

  // if we are at the end of the list, create a new decal
  if not Assigned(FNext) then
    FNext := TD3RenderModelDecal.Create;
  // let the next decal on the chain take a look
  FNext.AddWinding(AWinding, AMaterialName, ADecalInfo, AFadePlanes, AFadeDepth, AStartTime);
end;

procedure TD3RenderModelDecal.AddDepthFadedWinding(const AWinding: TGeoTexturedWinding;
  const AMaterialName: AnsiString; const ADecalInfo: TD3DecalInfo; const AFadePlanes: TD3DecalFadePlanes;
  const AFadeDepth: Single; const AStartTime: Integer);
var
  LFront, LBack: TGeoTexturedWinding;
begin
  LFront := TGeoTexturedWinding.Create;
  LBack := TGeoTexturedWinding.Create;
  try
    LFront.Assign(AWinding);
    if LFront.Split(LBack, AFadePlanes[0], 0.1) = PLANESIDE_CROSS then
      AddWinding(LBack, AMaterialName, ADecalInfo, AFadePlanes, AFadeDepth, AStartTime);
    if LFront.Split(LBack, AFadePlanes[1], 0.1) = PLANESIDE_CROSS then
      AddWinding(LBack, AMaterialName, ADecalInfo, AFadePlanes, AFadeDepth, AStartTime);
    AddWinding(LFront, AMaterialName, ADecalInfo, AFadePlanes, AFadeDepth, AStartTime);
  finally
    LBack.Free;
    LFront.Free;
  end;
end;

function SignBit(const AValue: Single): Byte; inline;
begin
  Result := PCardinal(@AValue)^ shr 31;
end;

class function TD3RenderModelDecal.PointCull(const APlanes: array of TGeoPlane;
  const AVerts: TArray<TGeoVec3>): TArray<Byte>;
var
  LIndex, LPlane: Integer;
  LBits: Byte;
  LDistance: Single;
begin
  SetLength(Result, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
  begin
    LBits := 0;
    for LPlane := 0 to 5 do
    begin
      LDistance := APlanes[LPlane].Distance(AVerts[LIndex]);
      LBits := LBits or (SignBit(LDistance) shl LPlane);
    end;
    // flip lower 6 bits
    Result[LIndex] := LBits xor $3F;
  end;
end;

procedure TD3RenderModelDecal.CreateDecal(const AModel: ID3RenderModel; const AMaterials: ID3RenderMaterials;
  const ALocalInfo: TD3DecalProjectionInfo);
var
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTri: ID3TriSurface;
  LMaterial: ID3RenderMaterial;
  LSurfaceNum, LIndex, LTriangle, LCorner, LPlane, LOrBits: Integer;
  LV1, LV2, LV3: Integer;
  LCullBits: TArray<Byte>;
  LVerts: TArray<TGeoVec3>;
  LIndexes: TArray<Integer>;
  LFacePlanes: TArray<TGeoPlane>;
  LWinding: TGeoTexturedWinding;
  LPoint: TGeoTexturedPoint;
  LDir: TGeoVec3;
  LScale: Single;
begin
  if not Supports(AModel, ID3RenderModelSurfaces, LSurfaces) or
    not Supports(AModel, ID3RenderModelGeometry, LGeometry) then
    Exit;
  LWinding := TGeoTexturedWinding.Create;
  try
    // check all model surfaces
    for LSurfaceNum := 0 to LSurfaces.NumSurfaces - 1 do
    begin
      // if no geometry or no shader
      LTri := LGeometry.SurfaceGeometry(LSurfaceNum);
      if not Assigned(LTri) or (LSurfaces.Surface(LSurfaceNum).MaterialName = '') then
        Continue;
      LMaterial := AMaterials.FindMaterial(LSurfaces.Surface(LSurfaceNum).MaterialName);
      if not Assigned(LMaterial) then
        Continue;
      // decals and overlays use the same rules
      if not ALocalInfo.Force and not LMaterial.Info.AllowOverlays then
        Continue;
      // if the triangle bounds do not overlap with projection bounds
      if not ALocalInfo.ProjectionBounds.IntersectsBounds(LTri.Bounds) then
        Continue;

      // catagorize all points by the planes
      LVerts := LTri.Verts;
      LIndexes := LTri.Indexes;
      LCullBits := PointCull(ALocalInfo.BoundingPlanes, LVerts);
      LFacePlanes := LTri.FacePlanes;

      // find triangles inside the projection volume
      LTriangle := 0;
      LIndex := 0;
      while LIndex < LTri.NumIndexes do
      begin
        LV1 := LIndexes[LIndex];
        LV2 := LIndexes[LIndex + 1];
        LV3 := LIndexes[LIndex + 2];

        // skip triangles completely off one side
        if LCullBits[LV1] and LCullBits[LV2] and LCullBits[LV3] <> 0 then
        begin
          Inc(LIndex, 3);
          Inc(LTriangle);
          Continue;
        end;

        // skip back facing triangles
        if LFacePlanes[LTriangle].Normal.Dot(ALocalInfo.BoundingPlanes[D3_NUM_DECAL_BOUNDING_PLANES - 2].Normal) <
          BACK_FACE_LIMIT then
        begin
          Inc(LIndex, 3);
          Inc(LTriangle);
          Continue;
        end;

        // create a winding with texture coordinates for the triangle
        LWinding.Clear;
        for LCorner := 0 to 2 do
        begin
          LPoint.Xyz := LVerts[LIndexes[LIndex + LCorner]];
          if ALocalInfo.Parallel then
          begin
            LPoint.S := ALocalInfo.TextureAxis[0].Distance(LPoint.Xyz);
            LPoint.T := ALocalInfo.TextureAxis[1].Distance(LPoint.Xyz);
          end
          else
          begin
            LDir := LPoint.Xyz - ALocalInfo.ProjectionOrigin;
            ALocalInfo.BoundingPlanes[D3_NUM_DECAL_BOUNDING_PLANES - 1].RayIntersection(LPoint.Xyz, LDir, LScale);
            LDir := LPoint.Xyz + LScale * LDir;
            LPoint.S := ALocalInfo.TextureAxis[0].Distance(LDir);
            LPoint.T := ALocalInfo.TextureAxis[1].Distance(LDir);
          end;
          LWinding.AddPoint(LPoint);
        end;

        LOrBits := LCullBits[LV1] or LCullBits[LV2] or LCullBits[LV3];

        // clip the exact surface triangle to the projection volume
        for LPlane := 0 to D3_NUM_DECAL_BOUNDING_PLANES - 1 do
          if LOrBits and (1 shl LPlane) <> 0 then
            if not LWinding.ClipInPlace(-ALocalInfo.BoundingPlanes[LPlane]) then
              Break;

        if LWinding.NumPoints > 0 then
          AddDepthFadedWinding(LWinding, ALocalInfo.MaterialName, ALocalInfo.DecalInfo, ALocalInfo.FadePlanes,
            ALocalInfo.FadeDepth, ALocalInfo.StartTime);
        Inc(LIndex, 3);
        Inc(LTriangle);
      end;
    end;
  finally
    LWinding.Free;
  end;
end;

class function TD3RenderModelDecal.RemoveFadedDecals(const ADecals: TD3RenderModelDecal;
  const ATime: Integer): TD3RenderModelDecal;
var
  LIndex, LCorner, LMinTime, LNewNumIndexes, LNewNumVerts: Integer;
  LInUse: array[0..D3_MAX_DECAL_VERTS - 1] of Integer;
begin
  if not Assigned(ADecals) then
    Exit(nil);

  // recursively free any next decals
  ADecals.FNext := RemoveFadedDecals(ADecals.FNext, ATime);

  // free the decals if no material set
  if not ADecals.FHasMaterial then
  begin
    Result := ADecals.FNext;
    ADecals.Free;
    Exit;
  end;

  LMinTime := ATime - (ADecals.FDecalInfo.StayTime + ADecals.FDecalInfo.FadeTime);

  LNewNumIndexes := 0;
  LIndex := 0;
  while LIndex < ADecals.FNumIndexes do
  begin
    if ADecals.FIndexStartTime[LIndex] > LMinTime then
    begin
      // keep this triangle
      if LNewNumIndexes <> LIndex then
        for LCorner := 0 to 2 do
        begin
          ADecals.FIndexes[LNewNumIndexes + LCorner] := ADecals.FIndexes[LIndex + LCorner];
          ADecals.FIndexStartTime[LNewNumIndexes + LCorner] := ADecals.FIndexStartTime[LIndex + LCorner];
        end;
      Inc(LNewNumIndexes, 3);
    end;
    Inc(LIndex, 3);
  end;

  // free the decals if all trianges faded away
  if LNewNumIndexes = 0 then
  begin
    Result := ADecals.FNext;
    ADecals.Free;
    Exit;
  end;

  ADecals.FNumIndexes := LNewNumIndexes;

  FillChar(LInUse, SizeOf(LInUse), 0);
  for LIndex := 0 to ADecals.FNumIndexes - 1 do
    LInUse[ADecals.FIndexes[LIndex]] := 1;

  LNewNumVerts := 0;
  for LIndex := 0 to ADecals.FNumVerts - 1 do
  begin
    if LInUse[LIndex] = 0 then
      Continue;
    ADecals.FVerts[LNewNumVerts] := ADecals.FVerts[LIndex];
    ADecals.FVertDepthFade[LNewNumVerts] := ADecals.FVertDepthFade[LIndex];
    LInUse[LIndex] := LNewNumVerts;
    Inc(LNewNumVerts);
  end;
  ADecals.FNumVerts := LNewNumVerts;

  for LIndex := 0 to ADecals.FNumIndexes - 1 do
    ADecals.FIndexes[LIndex] := LInUse[ADecals.FIndexes[LIndex]];

  Result := ADecals;
end;

class procedure TD3RenderModelDecal.FreeChain(var ADecals: TD3RenderModelDecal);
var
  LNext: TD3RenderModelDecal;
begin
  while Assigned(ADecals) do
  begin
    LNext := ADecals.FNext;
    ADecals.Free;
    ADecals := LNext;
  end;
end;

function TD3RenderModelDecal.MakeDrawSurf(const ATime: Integer; var ADrawSurf: TD3DrawSurf): Boolean;
var
  LIndex, LCorner, LComponent, LMaxTime, LDeltaTime, LVertex: Integer;
  LFraction, LColor, LValue: Single;
begin
  if FNumIndexes = 0 then
    Exit(False);

  // fade down all the verts with time
  LMaxTime := FDecalInfo.StayTime + FDecalInfo.FadeTime;

  // set vertex colors and remove faded triangles
  LIndex := 0;
  while LIndex < FNumIndexes do
  begin
    LDeltaTime := ATime - FIndexStartTime[LIndex];
    if (LDeltaTime > LMaxTime) or (LDeltaTime <= FDecalInfo.StayTime) then
    begin
      Inc(LIndex, 3);
      Continue;
    end;

    LDeltaTime := LDeltaTime - FDecalInfo.StayTime;
    LFraction := LDeltaTime / FDecalInfo.FadeTime;

    for LCorner := 0 to 2 do
    begin
      LVertex := FIndexes[LIndex + LCorner];
      for LComponent := 0 to 3 do
      begin
        LColor := FDecalInfo.Start[LComponent] + (FDecalInfo.Finish[LComponent] - FDecalInfo.Start[LComponent]) *
          LFraction;
        LValue := LColor * FVertDepthFade[LVertex] * 255;
        FVerts[LVertex].Color[LComponent] := ColorByte(LValue);
      end;
    end;
    Inc(LIndex, 3);
  end;

  // the draw surface gets a copy, as the original copies the triangles to frame memory
  ADrawSurf.IsDecal := True;
  ADrawSurf.MaterialName := FMaterialName;
  SetLength(ADrawSurf.DecalVerts, FNumVerts);
  for LIndex := 0 to FNumVerts - 1 do
    ADrawSurf.DecalVerts[LIndex] := FVerts[LIndex];
  SetLength(ADrawSurf.DecalIndexes, FNumIndexes);
  for LIndex := 0 to FNumIndexes - 1 do
    ADrawSurf.DecalIndexes[LIndex] := FIndexes[LIndex];
  Result := True;
end;

end.
