{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the snapshot of a particle system         }
{                                                                              }
{  The idRenderModelStatic "_ParametricParticle_Snapshot_" that               }
{  idRenderModelPrt::InstantiateDynamicModel returns: one surface for every    }
{  stage drawn at the time of the view. Based on the Doom 3 GPL Source Code    }
{  (id Software): renderer\Model_prt.cpp. Copyright (C) 1999-2011 id Software  }
{  LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL      }
{  source code and is therefore available under the GNU General Public         }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleSnapshot;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Decl.Particle.Types, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf;

const
  /// <summary>parametricParticle_SnapshotName: the name of every snapshot</summary>
  D3_PARTICLE_SNAPSHOT_NAME: AnsiString = '_ParametricParticle_Snapshot_';

type
  /// <summary>
  ///   The snapshot of a particle system for a view: the surfaces of the stages (a stage without particles alive has a
  ///   surface without indexes, which the frontend skips), each with its triangles (<c>TD3ParticleTriSurface</c>).
  ///   The bounds of the model are those of the declaration (idRenderModelStatic::Bounds of the snapshot is never
  ///   asked by the frontend: the entity keeps the bounds of the particle model)
  /// </summary>
  TD3ParticleSnapshotModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces, ID3RenderModelGeometry)
  strict private
    FBounds: TGeoBounds;
    FSurfaces: TArray<TD3ModelSurface>;
    FGeometry: TArray<ID3TriSurface>;
  public
    /// <summary>The surfaces the builder made (in the order of the stages) and the bounds of the declaration</summary>
    constructor Create(const ASurfaces: TArray<TParticleSurface>; const ABounds: TGeoBounds);
    /// <summary>_ParametricParticle_Snapshot_</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the declaration</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False: a particle material is not a portal sky</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>One for every stage drawn</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface: the material of the stage, its bounds, six indexes for every quad, no silhouette</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
    /// <summary>The triangles of a surface (<c>TD3ParticleTriSurface</c>)</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
  end;

implementation

uses
  DelphiDoom.D3Render.ParticleTriSurface;

{ TD3ParticleSnapshotModel }

constructor TD3ParticleSnapshotModel.Create(const ASurfaces: TArray<TParticleSurface>; const ABounds: TGeoBounds);
var
  LIndex: Integer;
begin
  inherited Create;
  FBounds := ABounds;
  SetLength(FSurfaces, Length(ASurfaces));
  SetLength(FGeometry, Length(ASurfaces));
  for LIndex := 0 to High(ASurfaces) do
  begin
    FSurfaces[LIndex] := Default(TD3ModelSurface);
    FSurfaces[LIndex].MaterialName := ASurfaces[LIndex].MaterialName;
    FSurfaces[LIndex].Bounds := ASurfaces[LIndex].Bounds;
    FSurfaces[LIndex].NumIndexes := Length(ASurfaces[LIndex].Indexes);
    FSurfaces[LIndex].HasSilEdges := False;
    FGeometry[LIndex] := TD3ParticleTriSurface.Create(ASurfaces[LIndex].StageNum, ASurfaces[LIndex].NumParticles,
      ASurfaces[LIndex].Verts, ASurfaces[LIndex].Indexes, ASurfaces[LIndex].Bounds);
  end;
end;

function TD3ParticleSnapshotModel.Name: AnsiString;
begin
  Result := D3_PARTICLE_SNAPSHOT_NAME;
end;

function TD3ParticleSnapshotModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3ParticleSnapshotModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3ParticleSnapshotModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3ParticleSnapshotModel.NumSurfaces: Integer;
begin
  Result := Length(FSurfaces);
end;

function TD3ParticleSnapshotModel.Surface(const AIndex: Integer): TD3ModelSurface;
begin
  Result := FSurfaces[AIndex];
end;

function TD3ParticleSnapshotModel.SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
begin
  Result := FGeometry[AIndex];
end;

end.
