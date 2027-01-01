{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - how a brittle pane is cut in shards       }
{                                                                              }
{  Port of Doom 3 (id Software): game\BrittleFracture.cpp                      }
{  (Fracture_r, FindNeighbours and the search of DropFloatingIslands).         }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Fracture.Geometry;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane,
  DelphiDoom.Geometry.TexturedWinding, DelphiDoom.D3Game.Fracture.Shard;

type
  /// <summary>Receives a shard: the winding around its center (valid during the call) and the center</summary>
  TD3ShardProc = reference to procedure(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3);

  /// <summary>
  ///   The geometry of idBrittleFracture, without physics: the cut of a triangle of the pane in shards, which shards
  ///   touch, and the groups of shards that hold to nothing
  /// </summary>
  TD3FractureGeometry = class
  strict private
    FMaxShardArea: Single;
    FRandomFloat: TFunc<Single>;
    procedure FindSplitPlane(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3; out APlane: TGeoPlane);
    class procedure JoinAcrossEdge(const AShard: TD3FractureShard; const AEdge: Integer;
      const AShards: TList<TD3FractureShard>); static;
    class function WorldPoint(const AShard: TD3FractureShard; const AIndex: Integer): TIdVec3; static;
  public
    /// <summary>The area under which a winding is a shard, and the random numbers of the game</summary>
    constructor Create(const AMaxShardArea: Single; const ARandomFloat: TFunc<Single>);
    /// <summary>
    ///   Fracture_r: cuts the winding through its center, by one random number for every cut, until the parts are
    ///   smaller than the area; the parts behind a cut come first. The winding is changed
    /// </summary>
    procedure Fracture(const AWinding: TGeoTexturedWinding; const AAddShard: TD3ShardProc);
    /// <summary>FindNeighbours: joins the shards that share an edge and finds those at the edge of the pane</summary>
    class procedure FindNeighbours(const AShards: TList<TD3FractureShard>); static;
    /// <summary>
    ///   The search of DropFloatingIslands: numbers the islands of the shards still in the pane and gives the shards
    ///   of those that touch no edge, in the order they drop
    /// </summary>
    class function FloatingIslands(const AShards: TList<TD3FractureShard>): TArray<TD3FractureShard>; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Geometry.Types, DelphiDoom.Geometry.Frustum,
  DelphiDoom.Geometry.TexturedPoint;

const
  SRandomFloat = 'ARandomFloat';
  FRACTURE_TWO_PI: Single = 2.0 * Pi;
  // the epsilon of the sides in FindNeighbours
  NEIGHBOUR_EPSILON: Single = 0.1;

constructor TD3FractureGeometry.Create(const AMaxShardArea: Single; const ARandomFloat: TFunc<Single>);
begin
  inherited Create;
  if not Assigned(ARandomFloat) then
    raise EArgumentNilException.Create(SRandomFloat);
  FMaxShardArea := AMaxShardArea;
  FRandomFloat := ARandomFloat;
end;

procedure TD3FractureGeometry.FindSplitPlane(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3;
  out APlane: TGeoPlane);
var
  LWindingPlane: TGeoPlane;
  LPlanes: array[0..1] of TGeoPlane;
  LLeft, LDown, LNormal: TIdVec3;
  LAngle, LCos, LSin, LDistance, LBestDistance: Single;
  LIndex, LPoint, LBest: Integer;
begin
  AWinding.GetPlane(LWindingPlane);
  // randomly create a split plane
  LAngle := FRandomFloat() * FRACTURE_TWO_PI;
  LCos := Cos(LAngle);
  LSin := -Sin(LAngle);
  LNormal := LWindingPlane.Normal;
  LNormal.NormalVectors(LLeft, LDown);
  LPlanes[0].Zero;
  LPlanes[0].SetNormal(LLeft * LCos + LDown * LSin);
  LPlanes[1].Zero;
  LPlanes[1].SetNormal(LLeft * LSin + LDown * -LCos);

  // get the best split plane
  LBestDistance := 0;
  LBest := 0;
  for LIndex := 0 to 1 do
  begin
    LPlanes[LIndex].FitThroughPoint(ACenter);
    for LPoint := 0 to AWinding.NumPoints - 1 do
    begin
      LDistance := LPlanes[LIndex].Distance(AWinding[LPoint].Xyz);
      if LDistance > LBestDistance then
      begin
        LBestDistance := LDistance;
        LBest := LIndex;
      end;
    end;
  end;
  APlane := LPlanes[LBest];
end;

procedure TD3FractureGeometry.Fracture(const AWinding: TGeoTexturedWinding; const AAddShard: TD3ShardProc);
var
  LBack: TGeoTexturedWinding;
  LCenter: TIdVec3;
  LPlane: TGeoPlane;
  LPoint: TGeoTexturedPoint;
  LIndex: Integer;
begin
  LBack := TGeoTexturedWinding.Create;
  try
    while AWinding.GetArea >= FMaxShardArea do
    begin
      FindSplitPlane(AWinding, AWinding.GetCenter, LPlane);
      // a plane through the center leaves something on both sides: anything else is the end of the original's loop
      if AWinding.Split(LBack, LPlane) <> PLANESIDE_CROSS then
        Break;
      // recursively create shards for the back winding
      Fracture(LBack, AAddShard);
    end;
  finally
    LBack.Free;
  end;

  // translate the winding to its center
  LCenter := AWinding.GetCenter;
  for LIndex := 0 to AWinding.NumPoints - 1 do
  begin
    LPoint := AWinding[LIndex];
    LPoint.Xyz := LPoint.Xyz - LCenter;
    AWinding[LIndex] := LPoint;
  end;
  AWinding.RemoveEqualPoints;
  AAddShard(AWinding, LCenter);
end;

class function TD3FractureGeometry.WorldPoint(const AShard: TD3FractureShard; const AIndex: Integer): TIdVec3;
begin
  Result := AShard.Origin + AShard.Winding[AIndex].Xyz * AShard.Axis;
end;

class procedure TD3FractureGeometry.JoinAcrossEdge(const AShard: TD3FractureShard; const AEdge: Integer;
  const AShards: TList<TD3FractureShard>);

  function IsOn(const APlane: TGeoPlane; const APoint: TIdVec3): Boolean;
  begin
    Result := APlane.Side(APoint, NEIGHBOUR_EPSILON) = PLANESIDE_ON;
  end;

  function IsInFront(const APlane: TGeoPlane; const APoint: TIdVec3): Boolean;
  begin
    Result := APlane.Side(APoint, NEIGHBOUR_EPSILON) = PLANESIDE_FRONT;
  end;

var
  LPlanes: array[0..3] of TGeoPlane;
  LStart, LEnd, LDir: TIdVec3;
  LOther: TD3FractureShard;
  LIndex, LCount, LPrevious: Integer;
begin
  LStart := WorldPoint(AShard, AEdge);
  LEnd := WorldPoint(AShard, (AEdge + 1) mod AShard.Winding.NumPoints);
  LDir := LEnd - LStart;
  LDir.Normalize;
  // the two ends of the edge, and two planes that hold its line
  for LIndex := 0 to High(LPlanes) do
    LPlanes[LIndex].Zero;
  LPlanes[0].SetNormal(LDir);
  LPlanes[0].FitThroughPoint(LStart);
  LPlanes[1].SetNormal(-LDir);
  LPlanes[1].FitThroughPoint(LEnd);
  LPlanes[2].SetNormal(TGeoFrustum.VectorToMat3(LDir).Rows[1]);
  LPlanes[2].FitThroughPoint(LStart);
  LPlanes[3].SetNormal(TGeoFrustum.VectorToMat3(LDir).Rows[2]);
  LPlanes[3].FitThroughPoint(LStart);

  for LOther in AShards do
  begin
    if (LOther = AShard) or AShard.Neighbours.Contains(LOther) then
      Continue;
    LCount := LOther.Winding.NumPoints;
    for LIndex := LCount - 1 downto 0 do
    begin
      LPrevious := (LIndex - 1 + LCount) mod LCount;
      LStart := WorldPoint(LOther, LIndex);
      LEnd := WorldPoint(LOther, LPrevious);
      if IsInFront(LPlanes[0], LEnd) and IsInFront(LPlanes[1], LStart) and IsOn(LPlanes[2], LStart) and
        IsOn(LPlanes[3], LStart) and IsOn(LPlanes[2], LEnd) and IsOn(LPlanes[3], LEnd) then
      begin
        AShard.Join(LOther);
        AShard.MarkEdge(AEdge);
        LOther.MarkEdge(LPrevious);
        Break;
      end;
    end;
  end;
end;

class procedure TD3FractureGeometry.FindNeighbours(const AShards: TList<TD3FractureShard>);
var
  LShard: TD3FractureShard;
  LEdge: Integer;
begin
  for LShard in AShards do
  begin
    for LEdge := 0 to LShard.Winding.NumPoints - 1 do
      JoinAcrossEdge(LShard, LEdge, AShards);
    LShard.FindAtEdge;
  end;
end;

class function TD3FractureGeometry.FloatingIslands(const AShards: TList<TD3FractureShard>): TArray<TD3FractureShard>;
var
  LShard, LNeighbour: TD3FractureShard;
  LIsland, LFloating: TList<TD3FractureShard>;
  LNumIslands, LIndex: Integer;
  LTouchesEdge: Boolean;
begin
  for LShard in AShards do
    LShard.IslandNum := 0;

  LNumIslands := 0;
  LFloating := nil;
  LIsland := TList<TD3FractureShard>.Create;
  try
    LFloating := TList<TD3FractureShard>.Create;
    for LShard in AShards do
    begin
      if LShard.IsDropped or (LShard.IslandNum <> 0) then
        Continue;
      Inc(LNumIslands);
      LIsland.Clear;
      LIsland.Add(LShard);
      LShard.IslandNum := LNumIslands;
      LTouchesEdge := LShard.AtEdge;
      // the list is the queue of the original: it grows while it is read
      LIndex := 0;
      while LIndex < LIsland.Count do
      begin
        for LNeighbour in LIsland[LIndex].Neighbours do
        begin
          if LNeighbour.IsDropped or (LNeighbour.IslandNum <> 0) then
            Continue;
          LIsland.Add(LNeighbour);
          LNeighbour.IslandNum := LNumIslands;
          LTouchesEdge := LTouchesEdge or LNeighbour.AtEdge;
        end;
        Inc(LIndex);
      end;
      // if the island is not connected to the world at any edges
      if not LTouchesEdge then
        LFloating.AddRange(LIsland);
    end;
    Result := LFloating.ToArray;
  finally
    LFloating.Free;
    LIsland.Free;
  end;
end;

end.
