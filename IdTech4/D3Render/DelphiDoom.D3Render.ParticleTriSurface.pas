{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the triangles of a stage of particles     }
{                                                                              }
{  The srfTriangles_t that idRenderModelPrt::InstantiateDynamicModel fills     }
{  for a stage: the quads of the particles, no silhouette, the bounds of the   }
{  stage ("just always draw the particles"), tangents and face planes not      }
{  calculated. Based on the Doom 3 GPL Source Code (id Software):              }
{  renderer\Model_prt.cpp. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleTriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Static.Types, DelphiDoom.Decl.Particle.Types, DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.SurfaceVertexes.Intf,
  DelphiDoom.D3Render.ParticleSurface.Intf;

type
  /// <summary>
  ///   The surface of one stage of a particle system at the time of a view: the vertexes the particle code made
  ///   (four for every quad), the indexes 0 2 3 0 3 1 of every quad, the silhouette indexes equal to the indexes, no
  ///   silhouette edge, not a hull, the bounds of the stage. The face planes are made the first time they are asked
  ///   (the original leaves <c>facePlanesCalculated</c> false: R_DeriveFacePlanes would make them the same way)
  /// </summary>
  TD3ParticleTriSurface = class(TInterfacedObject, ID3TriSurface, ID3SurfaceVertexes, ID3ParticleSurface)
  strict private
    FStageNum: Integer;
    FNumParticles: Integer;
    FParticleVerts: TArray<TParticleVertex>;
    FVerts: TArray<TGeoVec3>;
    FIndexes: TArray<Integer>;
    FBounds: TGeoBounds;
    FDrawVerts: TArray<TStaticDrawVert>;
    FFacePlanes: TArray<TGeoPlane>;
    FFacePlanesCalculated: Boolean;
    FDrawVertsMade: Boolean;
  public
    /// <summary>
    ///   The surface of a stage: its number, the particles that made vertexes, the vertexes and indexes (not copied)
    ///   and the bounds of the stage
    /// </summary>
    constructor Create(const AStageNum, ANumParticles: Integer; const AVerts: TArray<TParticleVertex>;
      const AIndexes: TArray<Integer>; const ABounds: TGeoBounds);
    /// <summary>The number of vertexes</summary>
    function NumVerts: Integer;
    /// <summary>The positions of the vertexes</summary>
    function Verts: TArray<TGeoVec3>;
    /// <summary>The number of indexes, six for every quad</summary>
    function NumIndexes: Integer;
    /// <summary>The indexes</summary>
    function Indexes: TArray<Integer>;
    /// <summary>The indexes again: the particles have no silhouette</summary>
    function SilIndexes: TArray<Integer>;
    /// <summary>None</summary>
    function SilEdges: TArray<TD3SilEdge>;
    /// <summary>False</summary>
    function PerfectHull: Boolean;
    /// <summary>The bounds of the stage (not those of the vertexes, as the original)</summary>
    function Bounds: TGeoBounds;
    /// <summary>R_DeriveFacePlanes, made once</summary>
    function FacePlanes: TArray<TGeoPlane>;
    /// <summary>The vertexes for the drawing: position, texture coordinates, colour; normal and tangents 0</summary>
    function DrawVerts: TArray<TStaticDrawVert>;
    /// <summary>The number of the stage</summary>
    function StageNum: Integer;
    /// <summary>The particles that made vertexes</summary>
    function NumParticles: Integer;
    /// <summary>The vertexes as the particle code made them</summary>
    function ParticleVerts: TArray<TParticleVertex>;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.GeometryAdapter, DelphiDoom.D3Render.TriSurface;

{ TD3ParticleTriSurface }

constructor TD3ParticleTriSurface.Create(const AStageNum, ANumParticles: Integer;
  const AVerts: TArray<TParticleVertex>; const AIndexes: TArray<Integer>; const ABounds: TGeoBounds);
var
  LIndex: Integer;
begin
  inherited Create;
  FStageNum := AStageNum;
  FNumParticles := ANumParticles;
  FParticleVerts := AVerts;
  FIndexes := AIndexes;
  FBounds := ABounds;
  SetLength(FVerts, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
    FVerts[LIndex] := TIdGeometryAdapter.ToGeo(AVerts[LIndex].Xyz);
end;

function TD3ParticleTriSurface.NumVerts: Integer;
begin
  Result := Length(FVerts);
end;

function TD3ParticleTriSurface.Verts: TArray<TGeoVec3>;
begin
  Result := FVerts;
end;

function TD3ParticleTriSurface.NumIndexes: Integer;
begin
  Result := Length(FIndexes);
end;

function TD3ParticleTriSurface.Indexes: TArray<Integer>;
begin
  Result := FIndexes;
end;

function TD3ParticleTriSurface.SilIndexes: TArray<Integer>;
begin
  Result := FIndexes;
end;

function TD3ParticleTriSurface.SilEdges: TArray<TD3SilEdge>;
begin
  Result := nil;
end;

function TD3ParticleTriSurface.PerfectHull: Boolean;
begin
  Result := False;
end;

function TD3ParticleTriSurface.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3ParticleTriSurface.FacePlanes: TArray<TGeoPlane>;
begin
  if not FFacePlanesCalculated then
  begin
    FFacePlanes := TD3TriSurface.DeriveTriPlanes(FVerts, FIndexes);
    FFacePlanesCalculated := True;
  end;
  Result := FFacePlanes;
end;

function TD3ParticleTriSurface.DrawVerts: TArray<TStaticDrawVert>;
var
  LIndex: Integer;
begin
  if not FDrawVertsMade then
  begin
    SetLength(FDrawVerts, Length(FParticleVerts));
    for LIndex := 0 to High(FParticleVerts) do
    begin
      FDrawVerts[LIndex].Clear;
      FDrawVerts[LIndex].Xyz := FParticleVerts[LIndex].Xyz;
      FDrawVerts[LIndex].St.X := FParticleVerts[LIndex].St[0];
      FDrawVerts[LIndex].St.Y := FParticleVerts[LIndex].St[1];
      FDrawVerts[LIndex].Color.R := FParticleVerts[LIndex].Color[0];
      FDrawVerts[LIndex].Color.G := FParticleVerts[LIndex].Color[1];
      FDrawVerts[LIndex].Color.B := FParticleVerts[LIndex].Color[2];
      FDrawVerts[LIndex].Color.A := FParticleVerts[LIndex].Color[3];
    end;
    FDrawVertsMade := True;
  end;
  Result := FDrawVerts;
end;

function TD3ParticleTriSurface.StageNum: Integer;
begin
  Result := FStageNum;
end;

function TD3ParticleTriSurface.NumParticles: Integer;
begin
  Result := FNumParticles;
end;

function TD3ParticleTriSurface.ParticleVerts: TArray<TParticleVertex>;
begin
  Result := FParticleVerts;
end;

end.
