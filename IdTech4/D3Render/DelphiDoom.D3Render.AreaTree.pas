{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the tree of the area nodes               }
{                                                                              }
{  Port of areaNode_t and of idRenderWorldLocal::PointInArea, BoundsInAreas,   }
{  BoundsInAreas_r (RenderWorld.cpp), CommonChildrenArea_r, ClearWorld         }
{  (RenderWorld_load.cpp), PushVolumeIntoTree and PushVolumeIntoTree_r         }
{  (RenderWorld.cpp) of the Doom 3 GPL Source Code. Copyright (C) 1999-2011    }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the     }
{  Doom 3 GPL source code and is therefore available under the GNU General     }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.AreaTree;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   The node tree of the areas of a map: the area of a point, the areas of a box and the areas a volume (the
  ///   corners of a box, a light frustum) is pushed into.
  ///   <para>A tree with no nodes answers -1 and no areas (the original with no <c>areaNodes</c>). A child that is
  ///   not a node, an area out of range or a cycle are ED3RenderException (the original reads out of its array or,
  ///   for the area of <c>PointInArea</c>, stops with an error).</para>
  /// </summary>
  TD3AreaTree = class
  strict private
    FNodes: TArray<TD3AreaNode>;
    FNumAreas: Integer;
    // viewCount of the areas and tr.viewCount, for the pushes only
    FAreaStamps: TArray<Integer>;
    FStamp: Integer;
    FUseCommonChildren: Boolean;
    procedure CheckNode(const ANodeNum: Integer);
    function AreaOfChild(const AChild: Integer): Integer;
    function CommonChildrenArea(const ANodeNum, ADepth: Integer): Integer;
    procedure CollectAreas(const ANodeNum: Integer; const ABounds: TGeoBounds; var AAreas: TArray<Integer>;
      var ANumAreas: Integer; const AMaxAreas, ADepth: Integer);
    procedure PushVolume(const ASphere: TGeoVec3; const ARadius: Single; const APoints: array of TGeoVec3;
      const ANumPoints, ANodeNum, ADepth: Integer; const AAreas: TList<Integer>);
  public
    /// <summary>
    ///   A tree over these nodes (copied) and areas; the common children of the nodes are computed here
    ///   (CommonChildrenArea_r from the first node, as InitFromMap)
    /// </summary>
    constructor Create(const ANodes: TArray<TD3AreaNode>; const ANumAreas: Integer);
    /// <summary>
    ///   The tree of a world of a single area (ClearWorld): one node with d = 1 and both children on area 0, so
    ///   every point is in area 0
    /// </summary>
    constructor CreateSingleArea;
    /// <summary>The number of areas</summary>
    property NumAreas: Integer read FNumAreas;
    /// <summary>The number of nodes</summary>
    function NumNodes: Integer;
    /// <summary>A node by number</summary>
    function Node(const ANodeNum: Integer): TD3AreaNode;
    /// <summary>r_useNodeCommonChildren (on by default)</summary>
    property UseCommonChildren: Boolean read FUseCommonChildren write FUseCommonChildren;
    /// <summary>The area of a point: 0 .. NumAreas-1, or -1 in solid or with no nodes (PointInArea)</summary>
    function PointInArea(const APoint: TGeoVec3): Integer;
    /// <summary>
    ///   Fills <c>AAreas</c> with up to <c>AMaxAreas</c> different areas the box touches and returns how many
    ///   (BoundsInAreas); the array grows to <c>AMaxAreas</c> if it is shorter
    /// </summary>
    function BoundsInAreas(const ABounds: TGeoBounds; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    /// <summary>
    ///   The areas the volume of the points is in, each once, in the order the tree reaches them
    ///   (PushVolumeIntoTree: a bounding sphere, then the points against the planes; the points are not clipped,
    ///   so some slop occurs). Nothing with no nodes or no points
    /// </summary>
    procedure PushVolumeIntoTree(const APoints: array of TGeoVec3; const ANumPoints: Integer;
      const AAreas: TList<Integer>);
  end;

implementation

uses
  System.SysUtils;

const
  SNodeOutOfRange = 'node %d is not in 0..%d';
  SAreaOutOfRange = 'idRenderWorld::PointInArea: area out of range (%d of %d)';
  STreeTooDeep = 'the area node tree is deeper than its number of nodes';

{ TD3AreaTree }

constructor TD3AreaTree.Create(const ANodes: TArray<TD3AreaNode>; const ANumAreas: Integer);
begin
  inherited Create;
  FNodes := Copy(ANodes);
  FNumAreas := ANumAreas;
  SetLength(FAreaStamps, FNumAreas);
  FUseCommonChildren := True;
  // find the points where we can early-out of reference pushing into the BSP tree
  if Length(FNodes) > 0 then
    CommonChildrenArea(0, 0);
end;

constructor TD3AreaTree.CreateSingleArea;
var
  LNodes: TArray<TD3AreaNode>;
begin
  SetLength(LNodes, 1);
  LNodes[0].Plane := TGeoPlane.Make(0, 0, 0, 1);
  LNodes[0].Children[0] := -1;
  LNodes[0].Children[1] := -1;
  Create(LNodes, 1);
end;

function TD3AreaTree.NumNodes: Integer;
begin
  Result := Length(FNodes);
end;

function TD3AreaTree.Node(const ANodeNum: Integer): TD3AreaNode;
begin
  CheckNode(ANodeNum);
  Result := FNodes[ANodeNum];
end;

procedure TD3AreaTree.CheckNode(const ANodeNum: Integer);
begin
  if (ANodeNum < 0) or (ANodeNum >= Length(FNodes)) then
    raise ED3RenderException.CreateFmt(SNodeOutOfRange, [ANodeNum, Length(FNodes) - 1]);
end;

function TD3AreaTree.AreaOfChild(const AChild: Integer): Integer;
begin
  Result := -1 - AChild;
  if Result >= FNumAreas then
    raise ED3RenderException.CreateFmt(SAreaOutOfRange, [Result, FNumAreas]);
end;

function TD3AreaTree.CommonChildrenArea(const ANodeNum, ADepth: Integer): Integer;
var
  LNums: array[0..1] of Integer;
  LIndex: Integer;
begin
  if ADepth > Length(FNodes) then
    raise ED3RenderException.Create(STreeTooDeep);
  CheckNode(ANodeNum);
  for LIndex := 0 to 1 do
    if FNodes[ANodeNum].Children[LIndex] <= 0 then
      LNums[LIndex] := -1 - FNodes[ANodeNum].Children[LIndex]
    else
      LNums[LIndex] := CommonChildrenArea(FNodes[ANodeNum].Children[LIndex], ADepth + 1);

  // solid nodes will match any area
  if LNums[0] = D3_AREANUM_SOLID then
    LNums[0] := LNums[1];
  if LNums[1] = D3_AREANUM_SOLID then
    LNums[1] := LNums[0];

  if LNums[0] = LNums[1] then
    Result := LNums[0]
  else
    Result := D3_CHILDREN_HAVE_MULTIPLE_AREAS;
  FNodes[ANodeNum].CommonChildrenArea := Result;
end;

function TD3AreaTree.PointInArea(const APoint: TGeoVec3): Integer;
var
  LNodeNum, LSteps: Integer;
  LDistance: Single;
begin
  if Length(FNodes) = 0 then
    Exit(-1);
  LNodeNum := 0;
  LSteps := 0;
  while True do
  begin
    Inc(LSteps);
    if LSteps > Length(FNodes) then
      raise ED3RenderException.Create(STreeTooDeep);
    CheckNode(LNodeNum);
    LDistance := APoint.X * FNodes[LNodeNum].Plane.A + APoint.Y * FNodes[LNodeNum].Plane.B +
      APoint.Z * FNodes[LNodeNum].Plane.C + FNodes[LNodeNum].Plane.D;
    if LDistance > 0 then
      LNodeNum := FNodes[LNodeNum].Children[0]
    else
      LNodeNum := FNodes[LNodeNum].Children[1];
    if LNodeNum = 0 then
      Exit(-1); // in solid
    if LNodeNum < 0 then
      Exit(AreaOfChild(LNodeNum));
  end;
end;

procedure TD3AreaTree.CollectAreas(const ANodeNum: Integer; const ABounds: TGeoBounds; var AAreas: TArray<Integer>;
  var ANumAreas: Integer; const AMaxAreas, ADepth: Integer);
var
  LNodeNum, LSide, LIndex, LArea: Integer;
  LKnown: Boolean;
begin
  if ADepth > Length(FNodes) then
    raise ED3RenderException.Create(STreeTooDeep);
  LNodeNum := ANodeNum;
  repeat
    if LNodeNum < 0 then
    begin
      LArea := -1 - LNodeNum;
      LKnown := False;
      for LIndex := 0 to ANumAreas - 1 do
        if AAreas[LIndex] = LArea then
        begin
          LKnown := True;
          Break;
        end;
      if not LKnown and (ANumAreas < AMaxAreas) then
      begin
        AAreas[ANumAreas] := LArea;
        Inc(ANumAreas);
      end;
      Exit;
    end;
    CheckNode(LNodeNum);
    LSide := ABounds.PlaneSide(FNodes[LNodeNum].Plane);
    if LSide = 0 then // PLANESIDE_FRONT
      LNodeNum := FNodes[LNodeNum].Children[0]
    else if LSide = 1 then // PLANESIDE_BACK
      LNodeNum := FNodes[LNodeNum].Children[1]
    else
    begin
      if FNodes[LNodeNum].Children[1] <> 0 then
      begin
        CollectAreas(FNodes[LNodeNum].Children[1], ABounds, AAreas, ANumAreas, AMaxAreas, ADepth + 1);
        if ANumAreas >= AMaxAreas then
          Exit;
      end;
      LNodeNum := FNodes[LNodeNum].Children[0];
    end;
  until LNodeNum = 0;
end;

function TD3AreaTree.BoundsInAreas(const ABounds: TGeoBounds; var AAreas: TArray<Integer>;
  const AMaxAreas: Integer): Integer;
begin
  Result := 0;
  if Length(FNodes) = 0 then
    Exit;
  if Length(AAreas) < AMaxAreas then
    SetLength(AAreas, AMaxAreas);
  CollectAreas(0, ABounds, AAreas, Result, AMaxAreas, 0);
end;

procedure TD3AreaTree.PushVolume(const ASphere: TGeoVec3; const ARadius: Single; const APoints: array of TGeoVec3;
  const ANumPoints, ANodeNum, ADepth: Integer; const AAreas: TList<Integer>);
var
  LArea, LIndex, LCommon, LChild: Integer;
  LDistance, LSphereDistance: Single;
  LFront, LBack: Boolean;
begin
  if ADepth > Length(FNodes) then
    raise ED3RenderException.Create(STreeTooDeep);
  if ANodeNum < 0 then
  begin
    LArea := AreaOfChild(ANodeNum);
    if FAreaStamps[LArea] = FStamp then
      Exit; // already added a reference here
    FAreaStamps[LArea] := FStamp;
    AAreas.Add(LArea);
    Exit;
  end;
  CheckNode(ANodeNum);

  // if we know that all possible children nodes only touch an area we have already marked, we can early out;
  // the reference is not set yet, because the volume may yet wind up being in the solid part
  LCommon := FNodes[ANodeNum].CommonChildrenArea;
  // two solid children give -1: the original would read the area before the first one
  if FUseCommonChildren and (LCommon >= 0) and (LCommon < FNumAreas) then
    if FAreaStamps[LCommon] = FStamp then
      Exit;

  // if the bounding sphere is completely on one side, don't bother checking the individual points
  LSphereDistance := FNodes[ANodeNum].Plane.Distance(ASphere);
  if LSphereDistance >= ARadius then
  begin
    LChild := FNodes[ANodeNum].Children[0];
    if LChild <> 0 then // 0 = solid
      PushVolume(ASphere, ARadius, APoints, ANumPoints, LChild, ADepth + 1, AAreas);
    Exit;
  end;
  if LSphereDistance <= -ARadius then
  begin
    LChild := FNodes[ANodeNum].Children[1];
    if LChild <> 0 then
      PushVolume(ASphere, ARadius, APoints, ANumPoints, LChild, ADepth + 1, AAreas);
    Exit;
  end;

  // exact check all the points against the node plane
  LFront := False;
  LBack := False;
  for LIndex := 0 to ANumPoints - 1 do
  begin
    LDistance := APoints[LIndex].X * FNodes[ANodeNum].Plane.A + APoints[LIndex].Y * FNodes[ANodeNum].Plane.B +
      APoints[LIndex].Z * FNodes[ANodeNum].Plane.C + FNodes[ANodeNum].Plane.D;
    if LDistance >= 0 then
      LFront := True
    else if LDistance <= 0 then
      LBack := True;
    if LBack and LFront then
      Break;
  end;
  if LFront then
  begin
    LChild := FNodes[ANodeNum].Children[0];
    if LChild <> 0 then
      PushVolume(ASphere, ARadius, APoints, ANumPoints, LChild, ADepth + 1, AAreas);
  end;
  if LBack then
  begin
    LChild := FNodes[ANodeNum].Children[1];
    if LChild <> 0 then
      PushVolume(ASphere, ARadius, APoints, ANumPoints, LChild, ADepth + 1, AAreas);
  end;
end;

procedure TD3AreaTree.PushVolumeIntoTree(const APoints: array of TGeoVec3; const ANumPoints: Integer;
  const AAreas: TList<Integer>);
var
  LIndex: Integer;
  LRadSquared, LLength: Single;
  LMid, LDir: TGeoVec3;
begin
  if (Length(FNodes) = 0) or (ANumPoints <= 0) then
    Exit;
  // bump the view count so we can tell if an area already has a reference
  Inc(FStamp);

  // calculate a bounding sphere for the points
  LMid.Zero;
  for LIndex := 0 to ANumPoints - 1 do
    LMid := LMid + APoints[LIndex];
  LMid := LMid * (1.0 / ANumPoints);

  LRadSquared := 0;
  for LIndex := 0 to ANumPoints - 1 do
  begin
    LDir := APoints[LIndex] - LMid;
    LLength := LDir.Dot(LDir);
    if LLength > LRadSquared then
      LRadSquared := LLength;
  end;

  PushVolume(LMid, Sqrt(LRadSquared), APoints, ANumPoints, 0, 0, AAreas);
end;

end.
