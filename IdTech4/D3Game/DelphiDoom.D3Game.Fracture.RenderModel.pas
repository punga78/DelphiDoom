{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the render model of a pane in shards      }
{                                                                              }
{  Port of Doom 3 (id Software): game\BrittleFracture.cpp                      }
{  (idBrittleFracture::UpdateRenderEntity).                                    }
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
unit DelphiDoom.D3Game.Fracture.RenderModel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.TexturedWinding, DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Game.Fracture.Shard;

const
  /// <summary>const int SHARD_ALIVE_TIME: how long a dropped shard lives, in milliseconds</summary>
  D3_SHARD_ALIVE_TIME = 5000;
  /// <summary>const int SHARD_FADE_START: when a dropped shard starts to fade</summary>
  D3_SHARD_FADE_START = 2000;

type
  /// <summary>
  ///   Makes the render model of the shards where they are now, in the space of the world: a surface with the material
  ///   of the pane and one with the decals. The dropped shards fade through the colour of their vertexes.
  ///   <para>Difference: the original fills its model at a view; this one makes a new model when the pane changed, and
  ///   an empty surface is left out.</para>
  /// </summary>
  TD3FractureRenderModel = class
  strict private
    FVerts: TList<TStaticDrawVert>;
    FIndexes: TList<Integer>;
    FBackSides: Boolean;
    procedure AddWinding(const AWinding: TGeoTexturedWinding; const AOrigin: TIdVec3; const AAxis, ATangents: TIdMat3;
      const AColor: TStaticColor);
    class function Pack(const AColor: TIdVec4; const AFade: Single): TStaticColor; static;
  public
    /// <summary>A surface with no triangles yet, drawn from both sides or from the front</summary>
    constructor Create(const ABackSides: Boolean);
    destructor Destroy; override;
    /// <summary>Adds the triangles of the shards, or those of their decals, at a time of the game</summary>
    procedure AddShards(const AShards: TList<TD3FractureShard>; const ADecals: Boolean; const AColor: TIdVec4;
      const ATime: Integer);
    /// <summary>The triangles added, nil without any</summary>
    function Triangles: ID3TriSurface;
    /// <summary>
    ///   The opacity of a shard at a time: 1 in the pane and for 2 seconds after the drop, then down to 0 in 3
    ///   seconds
    /// </summary>
    class function Fade(const AShard: TD3FractureShard; const ATime: Integer): Single; static;
    /// <summary>The model with the surfaces that have triangles (nil surfaces are left out)</summary>
    class function Model(const AMaterials: array of AnsiString;
      const ASurfaces: array of ID3TriSurface): ID3RenderModel; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Frustum, DelphiDoom.Geometry.TexturedPoint,
  DelphiDoom.D3Render.DrawVertTriSurface, DelphiDoom.D3Render.DrawVertsCleanup.Types, DelphiDoom.D3Render.SurfaceModel;

const
  // static const char *brittleFracture_SnapshotName
  SSnapshotName = '_BrittleFracture_Snapshot_';

constructor TD3FractureRenderModel.Create(const ABackSides: Boolean);
begin
  inherited Create;
  FBackSides := ABackSides;
  FVerts := TList<TStaticDrawVert>.Create;
  FIndexes := TList<Integer>.Create;
end;

destructor TD3FractureRenderModel.Destroy;
begin
  FIndexes.Free;
  FVerts.Free;
  inherited Destroy;
end;

class function TD3FractureRenderModel.Fade(const AShard: TD3FractureShard; const ATime: Integer): Single;
var
  LMilliseconds: Integer;
begin
  Result := 1;
  if not AShard.IsDropped then
    Exit;
  LMilliseconds := ATime - AShard.DroppedTime - D3_SHARD_FADE_START;
  if LMilliseconds > 0 then
    Result := 1 - LMilliseconds / (D3_SHARD_ALIVE_TIME - D3_SHARD_FADE_START);
end;

// PackColor: the low byte of the component (it wraps above 1, as the original), zero for a negative one
class function TD3FractureRenderModel.Pack(const AColor: TIdVec4; const AFade: Single): TStaticColor;

  function ToByte(const AValue: Single): Byte;
  begin
    Result := 0;
    if AValue > 0 then
      Result := Trunc(AValue * 255) and $FF;
  end;

begin
  Result := TStaticColor.Make(ToByte(AColor.X * AFade), ToByte(AColor.Y * AFade), ToByte(AColor.Z * AFade),
    ToByte(AFade));
end;

procedure TD3FractureRenderModel.AddWinding(const AWinding: TGeoTexturedWinding; const AOrigin: TIdVec3;
  const AAxis, ATangents: TIdMat3; const AColor: TStaticColor);

  procedure AddPoint(const APoint: TGeoTexturedPoint);
  var
    LVert: TStaticDrawVert;
  begin
    LVert.Clear;
    LVert.Xyz := AOrigin + APoint.Xyz * AAxis;
    LVert.St.X := APoint.S;
    LVert.St.Y := APoint.T;
    LVert.Normal := ATangents.Rows[0];
    LVert.Tangents[0] := ATangents.Rows[1];
    LVert.Tangents[1] := ATangents.Rows[2];
    LVert.Color := AColor;
    FVerts.Add(LVert);
  end;

var
  LIndex, LFirst: Integer;
begin
  // a fan with its own vertexes for every triangle, as the original
  for LIndex := 2 to AWinding.NumPoints - 1 do
  begin
    LFirst := FVerts.Count;
    AddPoint(AWinding[0]);
    AddPoint(AWinding[LIndex - 1]);
    AddPoint(AWinding[LIndex]);
    FIndexes.AddRange([LFirst, LFirst + 1, LFirst + 2]);
    if FBackSides then
      FIndexes.AddRange([LFirst + 1, LFirst, LFirst + 2]);
  end;
end;

procedure TD3FractureRenderModel.AddShards(const AShards: TList<TD3FractureShard>; const ADecals: Boolean;
  const AColor: TIdVec4; const ATime: Integer);
var
  LShard: TD3FractureShard;
  LDecal: TGeoTexturedWinding;
  LPlane: TGeoPlane;
  LTangents: TIdMat3;
  LColor: TStaticColor;
begin
  for LShard in AShards do
  begin
    LColor := Pack(AColor, Fade(LShard, ATime));
    LShard.Winding.GetPlane(LPlane);
    LTangents := TGeoFrustum.VectorToMat3(LPlane.Normal * LShard.Axis);
    if ADecals then
      for LDecal in LShard.Decals do
        AddWinding(LDecal, LShard.Origin, LShard.Axis, LTangents, LColor)
    else
      AddWinding(LShard.Winding, LShard.Origin, LShard.Axis, LTangents, LColor);
  end;
end;

function TD3FractureRenderModel.Triangles: ID3TriSurface;
var
  LIndexes: TArray<Integer>;
begin
  Result := nil;
  if FIndexes.Count = 0 then
    Exit;
  LIndexes := FIndexes.ToArray;
  Result := TD3DrawVertTriSurface.Create(FVerts.ToArray, LIndexes, LIndexes, nil, False, TD3SurfaceTangents.Keep);
end;

class function TD3FractureRenderModel.Model(const AMaterials: array of AnsiString;
  const ASurfaces: array of ID3TriSurface): ID3RenderModel;
var
  LSurfaces: TArray<TD3ModelSurface>;
  LTriangles: TArray<ID3TriSurface>;
  LSurface: TD3ModelSurface;
  LIndex: Integer;
begin
  LSurfaces := nil;
  LTriangles := nil;
  for LIndex := 0 to High(ASurfaces) do
  begin
    if not Assigned(ASurfaces[LIndex]) then
      Continue;
    LSurface.MaterialName := AMaterials[LIndex];
    LSurface.Bounds := ASurfaces[LIndex].Bounds;
    LSurface.NumIndexes := ASurfaces[LIndex].NumIndexes;
    LSurface.HasSilEdges := False;
    LSurfaces := LSurfaces + [LSurface];
    LTriangles := LTriangles + [ASurfaces[LIndex]];
  end;
  Result := TD3SurfaceModel.Create(SSnapshotName, LSurfaces, LTriangles);
end;

end.
