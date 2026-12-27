{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the surface of a beam                     }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\Model_beam.cpp (the srfTriangles_t   }
{  of idRenderModelBeam::InstantiateDynamicModel: four vertexes, six indexes,  }
{  R_BoundTriSurf).                                                            }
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
unit DelphiDoom.D3Render.BeamTriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.SurfaceVertexes.Intf;

const
  /// <summary>The vertexes of the quad of a beam</summary>
  D3_BEAM_NUM_VERTS = 4;

type
  /// <summary>The four vertexes of a beam (position, texture coordinates and colour; normal and tangents 0)</summary>
  TD3BeamVerts = array[0..D3_BEAM_NUM_VERTS - 1] of TStaticDrawVert;

  /// <summary>
  ///   The quad of a beam in the space of its entity: the vertexes 0 and 1 at the start (st 0 0 and 0 1), 2 and 3 at
  ///   the end (st 1 0 and 1 1), the indexes 0 2 1 2 3 1, the bounds of the vertexes (R_BoundTriSurf). The original
  ///   has no silhouette indexes (the surface does not make a shadow): here they are the indexes, as for the
  ///   particles, and there is no silhouette edge
  /// </summary>
  TD3BeamTriSurface = class(TInterfacedObject, ID3TriSurface, ID3SurfaceVertexes)
  strict private
    FDrawVerts: TArray<TStaticDrawVert>;
    FVerts: TArray<TIdVec3>;
    FIndexes: TArray<Integer>;
    FBounds: TGeoBounds;
    FFacePlanes: TArray<TGeoPlane>;
    FFacePlanesCalculated: Boolean;
  public
    /// <summary>The surface of the four vertexes</summary>
    constructor Create(const AVerts: TD3BeamVerts);
    /// <summary>4</summary>
    function NumVerts: Integer;
    /// <summary>The positions of the vertexes</summary>
    function Verts: TArray<TIdVec3>;
    /// <summary>6</summary>
    function NumIndexes: Integer;
    /// <summary>0 2 1 2 3 1</summary>
    function Indexes: TArray<Integer>;
    /// <summary>The indexes again</summary>
    function SilIndexes: TArray<Integer>;
    /// <summary>None</summary>
    function SilEdges: TArray<TD3SilEdge>;
    /// <summary>False</summary>
    function PerfectHull: Boolean;
    /// <summary>The bounds of the four positions</summary>
    function Bounds: TGeoBounds;
    /// <summary>R_DeriveFacePlanes, made once</summary>
    function FacePlanes: TArray<TGeoPlane>;
    /// <summary>The vertexes for the drawing</summary>
    function DrawVerts: TArray<TStaticDrawVert>;
  end;

implementation

uses
  DelphiDoom.D3Render.TriSurface;

{ TD3BeamTriSurface }

constructor TD3BeamTriSurface.Create(const AVerts: TD3BeamVerts);
var
  LIndex: Integer;
begin
  inherited Create;
  SetLength(FDrawVerts, D3_BEAM_NUM_VERTS);
  SetLength(FVerts, D3_BEAM_NUM_VERTS);
  FBounds.Clear;
  for LIndex := 0 to D3_BEAM_NUM_VERTS - 1 do
  begin
    FDrawVerts[LIndex] := AVerts[LIndex];
    FVerts[LIndex] := AVerts[LIndex].Xyz;
    FBounds.AddPoint(FVerts[LIndex]);
  end;
  FIndexes := [0, 2, 1, 2, 3, 1];
end;

function TD3BeamTriSurface.NumVerts: Integer;
begin
  Result := Length(FVerts);
end;

function TD3BeamTriSurface.Verts: TArray<TIdVec3>;
begin
  Result := FVerts;
end;

function TD3BeamTriSurface.NumIndexes: Integer;
begin
  Result := Length(FIndexes);
end;

function TD3BeamTriSurface.Indexes: TArray<Integer>;
begin
  Result := FIndexes;
end;

function TD3BeamTriSurface.SilIndexes: TArray<Integer>;
begin
  Result := FIndexes;
end;

function TD3BeamTriSurface.SilEdges: TArray<TD3SilEdge>;
begin
  Result := nil;
end;

function TD3BeamTriSurface.PerfectHull: Boolean;
begin
  Result := False;
end;

function TD3BeamTriSurface.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3BeamTriSurface.FacePlanes: TArray<TGeoPlane>;
begin
  if not FFacePlanesCalculated then
  begin
    FFacePlanes := TD3TriSurface.DeriveTriPlanes(FVerts, FIndexes);
    FFacePlanesCalculated := True;
  end;
  Result := FFacePlanes;
end;

function TD3BeamTriSurface.DrawVerts: TArray<TStaticDrawVert>;
begin
  Result := FDrawVerts;
end;

end.
