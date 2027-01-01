{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a shard of a brittle pane                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\BrittleFracture.h (shard_t)              }
{  and the removal of its neighbours in idBrittleFracture::DropShard.          }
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
unit DelphiDoom.D3Game.Fracture.Shard;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.TexturedWinding, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.PhysicsRigidBody;

const
  /// <summary>The dropped time of a shard still in the pane</summary>
  D3_SHARD_NOT_DROPPED = -1;

type
  /// <summary>
  ///   shard_t: a piece of the pane. Its winding is around its own center; the clip model belongs to the physics of
  ///   the pane until the shard drops, then to the rigid body of the shard
  /// </summary>
  TD3FractureShard = class
  strict private
    FWinding: TGeoTexturedWinding;
    FDecals: TObjectList<TGeoTexturedWinding>;
    FNeighbours: TList<TD3FractureShard>;
    FEdgeHasNeighbour: TArray<Boolean>;
    FOrigin: TIdVec3;
    FAxis: TIdMat3;
    FClipModel: TD3ClipModel;
    FBody: TD3PhysicsRigidBody;
    // the rigid body is reference counted
    FBodyReference: IInterface;
    FDroppedTime: Integer;
    FIslandNum: Integer;
    FAtEdge: Boolean;
    function GetOrigin: TIdVec3;
    function GetAxis: TIdMat3;
  public
    /// <summary>A shard of the winding (copied) where it is in the world, still in the pane, with no neighbour</summary>
    constructor Create(const AWinding: TGeoTexturedWinding; const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>Frees the decals and, if the shard dropped, its rigid body with the clip model</summary>
    destructor Destroy; override;
    /// <summary>Marks the two shards as neighbours of each other</summary>
    procedure Join(const AOther: TD3FractureShard);
    /// <summary>The shard is no more a neighbour of its neighbours, and has none</summary>
    procedure Leave;
    /// <summary>The edge that starts at the point of that index is shared with another shard</summary>
    procedure MarkEdge(const AIndex: Integer);
    /// <summary>atEdge: whether an edge has no neighbour, that is the shard touches the frame of the pane</summary>
    procedure FindAtEdge;
    /// <summary>The flags of the edges, for the save game</summary>
    procedure SetEdges(const AEdges: TArray<Boolean>);
    /// <summary>Gives the shard its rigid body, which owns the clip model from now on</summary>
    procedure SetBody(const ABody: TD3PhysicsRigidBody);
    /// <summary>Whether the shard fell out of the pane</summary>
    function IsDropped: Boolean;
    /// <summary>The polygon around its center, with the texture coordinates of the pane</summary>
    property Winding: TGeoTexturedWinding read FWinding;
    /// <summary>The decals projected on the shard (owned): the same points with other texture coordinates</summary>
    property Decals: TObjectList<TGeoTexturedWinding> read FDecals;
    /// <summary>The shards that share an edge, those still in the pane</summary>
    property Neighbours: TList<TD3FractureShard> read FNeighbours;
    /// <summary>edgeHasNeighbour: one flag for every point of the winding</summary>
    property EdgeHasNeighbour: TArray<Boolean> read FEdgeHasNeighbour;
    /// <summary>Where the center is in the world: the clip model's, or the one of the creation without it</summary>
    property Origin: TIdVec3 read GetOrigin;
    /// <summary>The axis of the clip model, or the one of the creation without it</summary>
    property Axis: TIdMat3 read GetAxis;
    /// <summary>The clip model; not owned here</summary>
    property ClipModel: TD3ClipModel read FClipModel write FClipModel;
    /// <summary>The rigid body of a dropped shard, nil before</summary>
    property Body: TD3PhysicsRigidBody read FBody;
    /// <summary>The time the shard dropped, <c>D3_SHARD_NOT_DROPPED</c> before</summary>
    property DroppedTime: Integer read FDroppedTime write FDroppedTime;
    /// <summary>The number of the island found by the last search, 0 for none</summary>
    property IslandNum: Integer read FIslandNum write FIslandNum;
    /// <summary>Whether the shard holds to the frame of the pane</summary>
    property AtEdge: Boolean read FAtEdge write FAtEdge;
  end;

implementation

constructor TD3FractureShard.Create(const AWinding: TGeoTexturedWinding; const AOrigin: TIdVec3;
  const AAxis: TIdMat3);
begin
  inherited Create;
  FWinding := TGeoTexturedWinding.Create;
  FWinding.Assign(AWinding);
  FDecals := TObjectList<TGeoTexturedWinding>.Create;
  FNeighbours := TList<TD3FractureShard>.Create;
  SetLength(FEdgeHasNeighbour, AWinding.NumPoints);
  FOrigin := AOrigin;
  FAxis := AAxis;
  FDroppedTime := D3_SHARD_NOT_DROPPED;
end;

destructor TD3FractureShard.Destroy;
begin
  FBody := nil;
  FBodyReference := nil;
  FNeighbours.Free;
  FDecals.Free;
  FWinding.Free;
  inherited Destroy;
end;

function TD3FractureShard.GetOrigin: TIdVec3;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.Origin
  else
    Result := FOrigin;
end;

function TD3FractureShard.GetAxis: TIdMat3;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.Axis
  else
    Result := FAxis;
end;

procedure TD3FractureShard.Join(const AOther: TD3FractureShard);
begin
  FNeighbours.Add(AOther);
  AOther.Neighbours.Add(Self);
end;

procedure TD3FractureShard.Leave;
var
  LNeighbour: TD3FractureShard;
begin
  for LNeighbour in FNeighbours do
    LNeighbour.Neighbours.Remove(Self);
  FNeighbours.Clear;
end;

procedure TD3FractureShard.MarkEdge(const AIndex: Integer);
begin
  FEdgeHasNeighbour[AIndex] := True;
end;

procedure TD3FractureShard.FindAtEdge;
var
  LHasNeighbour: Boolean;
begin
  FAtEdge := False;
  for LHasNeighbour in FEdgeHasNeighbour do
    if not LHasNeighbour then
      FAtEdge := True;
end;

procedure TD3FractureShard.SetEdges(const AEdges: TArray<Boolean>);
begin
  FEdgeHasNeighbour := AEdges;
end;

procedure TD3FractureShard.SetBody(const ABody: TD3PhysicsRigidBody);
begin
  FBody := ABody;
  FBodyReference := ABody;
end;

function TD3FractureShard.IsDropped: Boolean;
begin
  Result := FDroppedTime <> D3_SHARD_NOT_DROPPED;
end;

end.
