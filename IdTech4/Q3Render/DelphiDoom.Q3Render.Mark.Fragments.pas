{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the marks on the walls                     }
{                                                                              }
{  R_ChopPolyBehindPlane, R_BoxSurfaces_r, R_AddMarkFragments and              }
{  R_MarkFragments (RE_MarkFragments) of renderer\tr_marks.c, over the tree,   }
{  the planar faces and the patch grids that TQ3WorldLoader keeps. Based on    }
{  the Quake III Arena GPL Source Code (id Software). Copyright (C) 1999-2005  }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2 }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Mark.Fragments;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Collision.Q3.Types, DelphiDoom.MapFile.Bsp.RenderTypes,
  DelphiDoom.MathCore.Patch.Intf, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Mark.Types;

type
  /// <summary>
  ///   RE_MarkFragments: the polygon of a mark (a bullet hole, a scorch, the shadow of a player) projected on the
  ///   planar faces and the patch grids of the world and cut into fragments that lie on them. The flags of the
  ///   shader of every surface come from the caller (SurfaceFlagsOf for the shader table of a renderer). The C keeps
  ///   the "already in the list" mark in msurface_t.viewCount with tr.viewCount++: here a counter of its own, which
  ///   gives the same lists (a new count is never one a surface already has)
  /// </summary>
  /// <remarks>
  ///   Differences from the C, declared: no points (or a negative number) give no fragments (the C reads points[0]
  ///   for the near and far planes); a leaf surface index, a face index or a triangle that is not in the lumps is
  ///   skipped (the C reads past the arrays); the surfaces that the loaders refused are as the other kinds that are
  ///   not faces or grids (left out). Kept as the C does them: the bounds use all the points before the polygon is
  ///   cut down to 64; R_ChopPolyBehindPlane gives no points for a polygon of 62 or more; the list of the surfaces
  ///   stops at 64; maxFragments is looked at only after a fragment is written, so 0 (or less) does not stop the
  ///   writing; a fragment that does not fit in maxPoints is left out and the next ones are still tried. The
  ///   exceptions of the FPU are not masked here (the C runs with them masked, so does the client of Quake3Server)
  /// </remarks>
  TQ3MarkFragments = class
  strict private
    type
      TQ3MarkPolygon = array[0..Q3_MARK_MAX_POLYGON_POINTS - 1] of TQ3Vec3;
    var
      FNodes: TArray<TBspRenderNode>;
      FNodeMins: TArray<TQ3Vec3>;
      FNodeMaxs: TArray<TQ3Vec3>;
      FPlanes: TArray<TQ3Plane>;
      FLeafSurfaces: TArray<Integer>;
      FSurfaces: TArray<TQ3WorldSurface>;
      FFaces: TArray<TBspFaceSurface>;
      FFacePlanes: TArray<TQ3Plane>;
      FGrids: TArray<IPatchGrid>;
      FFlags: TArray<TQ3MarkSurfaceFlags>;
      FSurfaceStamp: TArray<Integer>;
      FStamp: Integer;
      // the state of one call of Mark
      FList: array[0..Q3_MARK_MAX_SURFACES - 1] of Integer;
      FListLength: Integer;
      FNormals: array[0..Q3_MARK_MAX_POLYGON_POINTS + 1] of TQ3Vec3;
      FDists: array[0..Q3_MARK_MAX_POLYGON_POINTS + 1] of Single;
      FPlaneCount: Integer;
      FClip: array[0..1] of TQ3MarkPolygon;
      FMaxPoints: Integer;
      FResult: TQ3MarkResult;
    procedure ResolveWorld(const AWorld: IQ3RenderWorld);
    function FlagsOf(ASurface: Integer): TQ3MarkSurfaceFlags;
    procedure ChopPolygonBehindPlane(const AInput: TQ3MarkPolygon; AInputCount: Integer; var AOutput: TQ3MarkPolygon;
      out AOutputCount: Integer; const ANormal: TQ3Vec3; ADistance, AEpsilon: Single);
    procedure BoxSurfaces(ANode: Integer; const AMins, AMaxs, ADirection: TQ3Vec3);
    procedure AddMarkFragments(APointCount: Integer);
    function MarkGrid(ASurface: Integer; const ADirection: TQ3Vec3; AMaxFragments: Integer): Boolean;
    function MarkFace(ASurface: Integer; const ADirection: TQ3Vec3; AMaxFragments: Integer): Boolean;
    class function NormalizeInto(const AVector: TQ3Vec3): TQ3Vec3; static;
    class procedure NormalizeFast(var AVector: TQ3Vec3); static;
    class function OffsetPoint(const APoint, ANormal: TQ3Vec3): TQ3Vec3; static;
    class procedure AddPointToBounds(const APoint: TQ3Vec3; var AMins, AMaxs: TQ3Vec3); static;
  public
    /// <summary>
    ///   The world the marks go on and the flags of the shader of every surface (index = surface of the world; a
    ///   surface past the array has no flags); raises EArgumentNilException when the world is nil
    /// </summary>
    constructor Create(const AWorld: IQ3RenderWorld; const AFlags: TArray<TQ3MarkSurfaceFlags>);
    /// <summary>
    ///   R_MarkFragments: the polygon APoints moved along AProjection, cut into the fragments that fall on the world;
    ///   at most AMaxPoints points, and AMaxFragments fragments when it is 1 or more
    /// </summary>
    function Mark(const APoints: TArray<TQ3Vec3>; const AProjection: TQ3Vec3;
      AMaxPoints, AMaxFragments: Integer): TQ3MarkResult;
    /// <summary>
    ///   The flags of the shader of every surface of a world as a renderer resolves them (ShaderForShaderNum, the
    ///   default shader for a defective one and for a face of too many points), read from the shader table without
    ///   adding entries to it (every key is already there when the front end has the world)
    /// </summary>
    class function SurfaceFlagsOf(const AWorld: IQ3RenderWorld; const AShaders: IQ3ShaderTable;
      const ASettings: TQ3RenderSettings): TArray<TQ3MarkSurfaceFlags>; static;
  end;

implementation

uses
  DelphiDoom.Collision.Q3.Math, DelphiDoom.Collision.Q3.VectorMath, DelphiDoom.Decl.Q3Shader.Types,
  DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.MapFile.Bsp.Intf, DelphiDoom.MapFile.Bsp.Types,
  DelphiDoom.MathCore.Patch.Types, DelphiDoom.Q3Render.World.Surfaces;

const
  SIDE_FRONT = 0;
  SIDE_BACK = 1;
  SIDE_ON = 2;
  // MARKER_OFFSET of tr_marks.c: 0 (it was 1)
  MARKER_OFFSET: Single = 0;
  // the double literals of the comparisons of the C (in Delphi a bare literal would be an Extended)
  FACE_ANGLE_LIMIT: Double = -0.5;
  GRID_FIRST_ANGLE_LIMIT: Double = -0.1;
  GRID_SECOND_ANGLE_LIMIT: Double = -0.05;
  CHOP_EPSILON: Single = 0.5;
  NEAR_DISTANCE: Single = 32;
  FAR_DISTANCE: Single = 20;
  BEHIND_DISTANCE: Single = -20;
  BOUNDS_LIMIT: Single = 99999;

{ TQ3MarkFragments }

constructor TQ3MarkFragments.Create(const AWorld: IQ3RenderWorld; const AFlags: TArray<TQ3MarkSurfaceFlags>);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FFlags := AFlags;
  ResolveWorld(AWorld);
end;

procedure TQ3MarkFragments.ResolveWorld(const AWorld: IQ3RenderWorld);
var
  LBsp: IBspFile;
  LBspPlanes: TArray<TBspPlane>;
  LIndex, LAxis: Integer;
begin
  LBsp := AWorld.GetBsp;
  FNodes := AWorld.GetTree.Nodes;
  FSurfaces := AWorld.GetSurfaces;
  FFaces := AWorld.GetFaces;
  FGrids := AWorld.GetGrids;
  FLeafSurfaces := LBsp.LeafSurfaces;
  SetLength(FNodeMins, Length(FNodes));
  SetLength(FNodeMaxs, Length(FNodes));
  for LIndex := 0 to High(FNodes) do
  begin
    FNodeMins[LIndex][0] := FNodes[LIndex].Mins.X;
    FNodeMins[LIndex][1] := FNodes[LIndex].Mins.Y;
    FNodeMins[LIndex][2] := FNodes[LIndex].Mins.Z;
    FNodeMaxs[LIndex][0] := FNodes[LIndex].Maxs.X;
    FNodeMaxs[LIndex][1] := FNodes[LIndex].Maxs.Y;
    FNodeMaxs[LIndex][2] := FNodes[LIndex].Maxs.Z;
  end;
  // R_LoadPlanes: the type and the sign bits that BoxOnPlaneSide reads
  LBspPlanes := LBsp.Planes;
  SetLength(FPlanes, Length(LBspPlanes));
  for LIndex := 0 to High(LBspPlanes) do
  begin
    for LAxis := 0 to 2 do
      FPlanes[LIndex].Normal[LAxis] := LBspPlanes[LIndex].Normal[LAxis];
    FPlanes[LIndex].Dist := LBspPlanes[LIndex].Dist;
    FPlanes[LIndex].PlaneType := TQ3Math.PlaneTypeForNormal(FPlanes[LIndex].Normal);
    FPlanes[LIndex].SignBits := TQ3Math.SignBitsOf(FPlanes[LIndex].Normal);
  end;
  SetLength(FFacePlanes, Length(FFaces));
  for LIndex := 0 to High(FFaces) do
  begin
    for LAxis := 0 to 2 do
      FFacePlanes[LIndex].Normal[LAxis] := FFaces[LIndex].PlaneNormal[LAxis];
    FFacePlanes[LIndex].Dist := FFaces[LIndex].PlaneDist;
    FFacePlanes[LIndex].PlaneType := FFaces[LIndex].PlaneType;
    FFacePlanes[LIndex].SignBits := FFaces[LIndex].PlaneSignBits;
  end;
  SetLength(FSurfaceStamp, Length(FSurfaces));
  FStamp := 0;
end;

function TQ3MarkFragments.FlagsOf(ASurface: Integer): TQ3MarkSurfaceFlags;
begin
  if (ASurface >= 0) and (ASurface < Length(FFlags)) then
    Result := FFlags[ASurface]
  else
    Result := Default(TQ3MarkSurfaceFlags);
end;

class function TQ3MarkFragments.NormalizeInto(const AVector: TQ3Vec3): TQ3Vec3;
var
  LLength, LInverse: Single;
begin
  // VectorNormalize2: the length through the double of sqrt, 1 / length in float; a null vector is cleared
  LLength := TQ3VectorMath.LengthSquared(AVector);
  LLength := Sqrt(LLength);
  if LLength <> 0 then
  begin
    LInverse := 1 / LLength;
    Result[0] := AVector[0] * LInverse;
    Result[1] := AVector[1] * LInverse;
    Result[2] := AVector[2] * LInverse;
  end
  else
  begin
    Result[0] := 0;
    Result[1] := 0;
    Result[2] := 0;
  end;
end;

class procedure TQ3MarkFragments.NormalizeFast(var AVector: TQ3Vec3);
var
  LInverse: Single;
begin
  // VectorNormalizeFast: Q_rsqrt of the dot product, no test for a null vector
  LInverse := TQ3CMath.Rsqrt(TQ3Math.Dot(AVector, AVector));
  AVector[0] := AVector[0] * LInverse;
  AVector[1] := AVector[1] * LInverse;
  AVector[2] := AVector[2] * LInverse;
end;

class function TQ3MarkFragments.OffsetPoint(const APoint, ANormal: TQ3Vec3): TQ3Vec3;
var
  LAxis: Integer;
  LTerm: Single;
begin
  // VectorMA( v, MARKER_OFFSET, normal, out ): with an offset of 0 it is still a sum (a -0 becomes +0)
  for LAxis := 0 to 2 do
  begin
    LTerm := ANormal[LAxis] * MARKER_OFFSET;
    Result[LAxis] := APoint[LAxis] + LTerm;
  end;
end;

class procedure TQ3MarkFragments.AddPointToBounds(const APoint: TQ3Vec3; var AMins, AMaxs: TQ3Vec3);
var
  LAxis: Integer;
begin
  for LAxis := 0 to 2 do
  begin
    if APoint[LAxis] < AMins[LAxis] then
      AMins[LAxis] := APoint[LAxis];
    if APoint[LAxis] > AMaxs[LAxis] then
      AMaxs[LAxis] := APoint[LAxis];
  end;
end;

procedure TQ3MarkFragments.ChopPolygonBehindPlane(const AInput: TQ3MarkPolygon; AInputCount: Integer;
  var AOutput: TQ3MarkPolygon; out AOutputCount: Integer; const ANormal: TQ3Vec3; ADistance, AEpsilon: Single);
var
  LDistances: array[0..Q3_MARK_MAX_POLYGON_POINTS + 3] of Single;
  LSides: array[0..Q3_MARK_MAX_POLYGON_POINTS + 3] of Integer;
  LCounts: array[0..2] of Integer;
  LDot, LDelta, LTerm: Single;
  LIndex, LAxis, LNext: Integer;
begin
  // don't clip if it might overflow
  if AInputCount >= Q3_MARK_MAX_POLYGON_POINTS - 2 then
  begin
    AOutputCount := 0;
    Exit;
  end;
  LCounts[0] := 0;
  LCounts[1] := 0;
  LCounts[2] := 0;
  // the side of every point
  for LIndex := 0 to AInputCount - 1 do
  begin
    LDot := TQ3Math.Dot(AInput[LIndex], ANormal);
    LDot := LDot - ADistance;
    LDistances[LIndex] := LDot;
    if LDot > AEpsilon then
      LSides[LIndex] := SIDE_FRONT
    else if LDot < -AEpsilon then
      LSides[LIndex] := SIDE_BACK
    else
      LSides[LIndex] := SIDE_ON;
    Inc(LCounts[LSides[LIndex]]);
  end;
  LSides[AInputCount] := LSides[0];
  LDistances[AInputCount] := LDistances[0];
  AOutputCount := 0;
  if LCounts[SIDE_FRONT] = 0 then
    Exit;
  if LCounts[SIDE_BACK] = 0 then
  begin
    AOutputCount := AInputCount;
    for LIndex := 0 to AInputCount - 1 do
      AOutput[LIndex] := AInput[LIndex];
    Exit;
  end;
  for LIndex := 0 to AInputCount - 1 do
  begin
    if LSides[LIndex] = SIDE_ON then
    begin
      AOutput[AOutputCount] := AInput[LIndex];
      Inc(AOutputCount);
      Continue;
    end;
    if LSides[LIndex] = SIDE_FRONT then
    begin
      AOutput[AOutputCount] := AInput[LIndex];
      Inc(AOutputCount);
    end;
    if (LSides[LIndex + 1] = SIDE_ON) or (LSides[LIndex + 1] = LSides[LIndex]) then
      Continue;
    // a split point
    LNext := (LIndex + 1) mod AInputCount;
    LDelta := LDistances[LIndex] - LDistances[LIndex + 1];
    if LDelta = 0 then
      LDot := 0
    else
      LDot := LDistances[LIndex] / LDelta;
    for LAxis := 0 to 2 do
    begin
      LTerm := AInput[LNext][LAxis] - AInput[LIndex][LAxis];
      LTerm := LDot * LTerm;
      AOutput[AOutputCount][LAxis] := AInput[LIndex][LAxis] + LTerm;
    end;
    Inc(AOutputCount);
  end;
end;

procedure TQ3MarkFragments.BoxSurfaces(ANode: Integer; const AMins, AMaxs, ADirection: TQ3Vec3);
var
  LSide, LMark, LCount, LSurface: Integer;
  LFlags: TQ3MarkSurfaceFlags;
  LFace: Integer;
begin
  // the tail of the recursion in a loop
  while FNodes[ANode].IsNode do
  begin
    LSide := TQ3Math.BoxOnPlaneSide(AMins, AMaxs, FPlanes[FNodes[ANode].PlaneNum]);
    if LSide = 1 then
      ANode := FNodes[ANode].Children[0]
    else if LSide = 2 then
      ANode := FNodes[ANode].Children[1]
    else
    begin
      BoxSurfaces(FNodes[ANode].Children[0], AMins, AMaxs, ADirection);
      ANode := FNodes[ANode].Children[1];
    end;
  end;
  // the surfaces of the leaf
  LMark := FNodes[ANode].FirstMarkSurface;
  LCount := FNodes[ANode].NumMarkSurfaces;
  while LCount > 0 do
  begin
    Dec(LCount);
    if FListLength >= Q3_MARK_MAX_SURFACES then
      Break;
    if (LMark < 0) or (LMark >= Length(FLeafSurfaces)) or (FLeafSurfaces[LMark] < 0) or
      (FLeafSurfaces[LMark] >= Length(FSurfaces)) then
    begin
      Inc(LMark);
      Continue;
    end;
    LSurface := FLeafSurfaces[LMark];
    LFlags := FlagsOf(LSurface);
    // a surface with NOIMPACT or NOMARKS, or a fog, takes no marks
    if ((LFlags.SurfaceFlags and (SURF_NOIMPACT or SURF_NOMARKS)) <> 0) or
      ((LFlags.ContentFlags and CONTENTS_FOG) <> 0) then
      FSurfaceStamp[LSurface] := FStamp
    else if FSurfaces[LSurface].Kind = skFace then
    begin
      // the plane of the face goes through the box, and the face does not make a sharp angle with the projection
      LFace := FSurfaces[LSurface].DataIndex;
      if (LFace < 0) or (LFace >= Length(FFaces)) then
        FSurfaceStamp[LSurface] := FStamp
      else
      begin
        LSide := TQ3Math.BoxOnPlaneSide(AMins, AMaxs, FFacePlanes[LFace]);
        if (LSide = 1) or (LSide = 2) then
          FSurfaceStamp[LSurface] := FStamp
        else if TQ3Math.Dot(FFacePlanes[LFace].Normal, ADirection) > FACE_ANGLE_LIMIT then
          FSurfaceStamp[LSurface] := FStamp;
      end;
    end
    else if (FSurfaces[LSurface].Kind <> skGrid) or (LSurface >= Length(FGrids)) or
      not Assigned(FGrids[LSurface]) then
      FSurfaceStamp[LSurface] := FStamp;
    // a surface in several leafs is added once
    if FSurfaceStamp[LSurface] <> FStamp then
    begin
      FSurfaceStamp[LSurface] := FStamp;
      FList[FListLength] := LSurface;
      Inc(FListLength);
    end;
    Inc(LMark);
  end;
end;

procedure TQ3MarkFragments.AddMarkFragments(APointCount: Integer);
var
  LPingPong, LPlane, LIndex: Integer;
  LCount: Integer;
begin
  // the surface chopped by all the bounding planes of the polygon to project
  LPingPong := 0;
  LCount := APointCount;
  for LPlane := 0 to FPlaneCount - 1 do
  begin
    ChopPolygonBehindPlane(FClip[LPingPong], LCount, FClip[1 - LPingPong], LCount, FNormals[LPlane],
      FDists[LPlane], CHOP_EPSILON);
    LPingPong := LPingPong xor 1;
    if LCount = 0 then
      Break;
  end;
  // completely clipped away
  if LCount = 0 then
    Exit;
  // not enough space for this polygon
  if LCount + FResult.PointCount > FMaxPoints then
    Exit;
  if FResult.FragmentCount >= Length(FResult.Fragments) then
    SetLength(FResult.Fragments, 2 * Length(FResult.Fragments) + 16);
  FResult.Fragments[FResult.FragmentCount].FirstPoint := FResult.PointCount;
  FResult.Fragments[FResult.FragmentCount].NumPoints := LCount;
  Inc(FResult.FragmentCount);
  if FResult.PointCount + LCount > Length(FResult.Points) then
    SetLength(FResult.Points, 2 * Length(FResult.Points) + LCount + 16);
  for LIndex := 0 to LCount - 1 do
    FResult.Points[FResult.PointCount + LIndex] := FClip[LPingPong][LIndex];
  Inc(FResult.PointCount, LCount);
end;

function TQ3MarkFragments.MarkGrid(ASurface: Integer; const ADirection: TQ3Vec3; AMaxFragments: Integer): Boolean;
var
  LGrid: IPatchGrid;
  LRow, LColumn, LBase, LWidth: Integer;
  LCorners: array[0..2] of Integer;
  LCorner: Integer;
  LVertex: TPatchVertex;
  LPosition, LNormal, LFirst, LSecond, LTriangleNormal: TQ3Vec3;
  LPass: Integer;
  LLimit: Double;
begin
  // the grid is cut into triangles; LOD is not taken into account
  Result := False;
  LGrid := FGrids[ASurface];
  LWidth := LGrid.Width;
  for LRow := 0 to LGrid.Height - 2 do
    for LColumn := 0 to LWidth - 2 do
    begin
      LBase := LRow * LWidth + LColumn;
      for LPass := 0 to 1 do
      begin
        if LPass = 0 then
        begin
          LCorners[0] := LBase;
          LCorners[1] := LBase + LWidth;
          LCorners[2] := LBase + 1;
          LLimit := GRID_FIRST_ANGLE_LIMIT;
        end
        else
        begin
          LCorners[0] := LBase + 1;
          LCorners[1] := LBase + LWidth;
          LCorners[2] := LBase + LWidth + 1;
          LLimit := GRID_SECOND_ANGLE_LIMIT;
        end;
        for LCorner := 0 to 2 do
        begin
          LVertex := LGrid.Vertices[LCorners[LCorner]];
          LPosition[0] := LVertex.Position.X;
          LPosition[1] := LVertex.Position.Y;
          LPosition[2] := LVertex.Position.Z;
          LNormal[0] := LVertex.Normal.X;
          LNormal[1] := LVertex.Normal.Y;
          LNormal[2] := LVertex.Normal.Z;
          FClip[0][LCorner] := OffsetPoint(LPosition, LNormal);
        end;
        // the normal of this triangle
        LFirst := TQ3VectorMath.Subtract(FClip[0][0], FClip[0][1]);
        LSecond := TQ3VectorMath.Subtract(FClip[0][2], FClip[0][1]);
        LTriangleNormal := TQ3VectorMath.Cross(LFirst, LSecond);
        NormalizeFast(LTriangleNormal);
        if TQ3Math.Dot(LTriangleNormal, ADirection) < LLimit then
        begin
          AddMarkFragments(3);
          // not enough space for more fragments
          if FResult.FragmentCount = AMaxFragments then
            Exit(True);
        end;
      end;
    end;
end;

function TQ3MarkFragments.MarkFace(ASurface: Integer; const ADirection: TQ3Vec3; AMaxFragments: Integer): Boolean;
var
  LFace, LIndex, LCorner, LPoint: Integer;
  LPosition: TQ3Vec3;
  LInside: Boolean;
begin
  Result := False;
  LFace := FSurfaces[ASurface].DataIndex;
  // the normal of the face
  if TQ3Math.Dot(FFacePlanes[LFace].Normal, ADirection) > FACE_ANGLE_LIMIT then
    Exit;
  LIndex := 0;
  while LIndex + 2 < Length(FFaces[LFace].Indexes) do
  begin
    LInside := True;
    for LCorner := 0 to 2 do
    begin
      LPoint := FFaces[LFace].Indexes[LIndex + LCorner];
      if (LPoint < 0) or (LPoint >= Length(FFaces[LFace].Points)) then
      begin
        LInside := False;
        Break;
      end;
      LPosition[0] := FFaces[LFace].Points[LPoint].Xyz[0];
      LPosition[1] := FFaces[LFace].Points[LPoint].Xyz[1];
      LPosition[2] := FFaces[LFace].Points[LPoint].Xyz[2];
      FClip[0][LCorner] := OffsetPoint(LPosition, FFacePlanes[LFace].Normal);
    end;
    if LInside then
    begin
      AddMarkFragments(3);
      // not enough space for more fragments
      if FResult.FragmentCount = AMaxFragments then
        Exit(True);
    end;
    Inc(LIndex, 3);
  end;
end;

function TQ3MarkFragments.Mark(const APoints: TArray<TQ3Vec3>; const AProjection: TQ3Vec3;
  AMaxPoints, AMaxFragments: Integer): TQ3MarkResult;
var
  LDirection, LTemporary, LFirst, LSecond: TQ3Vec3;
  LMins, LMaxs: TQ3Vec3;
  LIndex, LAxis, LCount: Integer;
  LTerm: Single;
begin
  FResult := Default(TQ3MarkResult);
  FMaxPoints := AMaxPoints;
  FListLength := 0;
  if (Length(APoints) = 0) or (Length(FNodes) = 0) then
    Exit(FResult);
  // a new count: no surface is in the list yet
  Inc(FStamp);
  LDirection := NormalizeInto(AProjection);
  // the bounds of all the leafs to look at (also the ones in front of the hit surface)
  for LAxis := 0 to 2 do
  begin
    LMins[LAxis] := BOUNDS_LIMIT;
    LMaxs[LAxis] := -BOUNDS_LIMIT;
  end;
  for LIndex := 0 to High(APoints) do
  begin
    AddPointToBounds(APoints[LIndex], LMins, LMaxs);
    LTemporary := TQ3VectorMath.Add(APoints[LIndex], AProjection);
    AddPointToBounds(LTemporary, LMins, LMaxs);
    for LAxis := 0 to 2 do
    begin
      LTerm := LDirection[LAxis] * BEHIND_DISTANCE;
      LTemporary[LAxis] := APoints[LIndex][LAxis] + LTerm;
    end;
    AddPointToBounds(LTemporary, LMins, LMaxs);
  end;
  LCount := Length(APoints);
  if LCount > Q3_MARK_MAX_POLYGON_POINTS then
    LCount := Q3_MARK_MAX_POLYGON_POINTS;
  // the bounding planes of the polygon to project
  for LIndex := 0 to LCount - 1 do
  begin
    LFirst := TQ3VectorMath.Subtract(APoints[(LIndex + 1) mod LCount], APoints[LIndex]);
    LSecond := TQ3VectorMath.Add(APoints[LIndex], AProjection);
    LSecond := TQ3VectorMath.Subtract(APoints[LIndex], LSecond);
    FNormals[LIndex] := TQ3VectorMath.Cross(LFirst, LSecond);
    NormalizeFast(FNormals[LIndex]);
    FDists[LIndex] := TQ3Math.Dot(FNormals[LIndex], APoints[LIndex]);
  end;
  // the near and far planes of the projection
  FNormals[LCount] := LDirection;
  FDists[LCount] := TQ3Math.Dot(FNormals[LCount], APoints[0]);
  FDists[LCount] := FDists[LCount] - NEAR_DISTANCE;
  FNormals[LCount + 1] := TQ3VectorMath.Negate(LDirection);
  FDists[LCount + 1] := TQ3Math.Dot(FNormals[LCount + 1], APoints[0]);
  FDists[LCount + 1] := FDists[LCount + 1] - FAR_DISTANCE;
  FPlaneCount := LCount + 2;
  BoxSurfaces(0, LMins, LMaxs, LDirection);
  for LIndex := 0 to FListLength - 1 do
    case FSurfaces[FList[LIndex]].Kind of
      skGrid:
        if MarkGrid(FList[LIndex], LDirection, AMaxFragments) then
          Break;
      skFace:
        if MarkFace(FList[LIndex], LDirection, AMaxFragments) then
          Break;
    end;
  Result := FResult;
  FResult := Default(TQ3MarkResult);
end;

class function TQ3MarkFragments.SurfaceFlagsOf(const AWorld: IQ3RenderWorld; const AShaders: IQ3ShaderTable;
  const ASettings: TQ3RenderSettings): TArray<TQ3MarkSurfaceFlags>;
var
  LAdder: TQ3WorldSurfaceAdder;
  LEntry: TQ3ShaderEntry;
  LIndex: Integer;
begin
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  // the adder resolves the shader of every surface as the front end did (the same keys: nothing is added)
  LAdder := TQ3WorldSurfaceAdder.Create(AWorld, AShaders, ASettings);
  try
    SetLength(Result, Length(AWorld.GetSurfaces));
    for LIndex := 0 to High(Result) do
    begin
      LEntry := AShaders.GetEntry(LAdder.SurfaceShader(LIndex));
      Result[LIndex].SurfaceFlags := LEntry.Data.SurfaceFlags;
      Result[LIndex].ContentFlags := LEntry.Data.ContentFlags;
    end;
  finally
    LAdder.Free;
  end;
end;

end.
