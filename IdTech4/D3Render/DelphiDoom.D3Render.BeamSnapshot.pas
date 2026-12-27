{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the snapshot of a beam for a view         }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\Model_beam.cpp (the                  }
{  idRenderModelStatic "_beam_Snapshot_" of InstantiateDynamicModel: one       }
{  surface with tr.defaultMaterial, the bounds of its triangles).              }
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
unit DelphiDoom.D3Render.BeamSnapshot;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.BeamTriSurface;

const
  /// <summary>beam_SnapshotName</summary>
  D3_BEAM_SNAPSHOT_NAME: AnsiString = '_beam_Snapshot_';
  /// <summary>tr.defaultMaterial: the material of the surface (the skin of the entity remaps it)</summary>
  D3_BEAM_DEFAULT_MATERIAL: AnsiString = '_default';

type
  /// <summary>
  ///   The model of a beam for one view: one surface (id 0) with the default material, six indexes and no silhouette
  ///   edge; its bounds are those of the quad
  /// </summary>
  TD3BeamSnapshotModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces, ID3RenderModelGeometry)
  strict private
    FSurface: TD3ModelSurface;
    FGeometry: ID3TriSurface;
  public
    /// <summary>The snapshot of the four vertexes</summary>
    constructor Create(const AVerts: TD3BeamVerts);
    /// <summary>_beam_Snapshot_</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the quad (staticModel-&gt;bounds = tri-&gt;bounds)</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>1</summary>
    function NumSurfaces: Integer;
    /// <summary>The surface: the default material, the bounds of the quad, six indexes</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
    /// <summary>The quad (<c>TD3BeamTriSurface</c>)</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
  end;

implementation

{ TD3BeamSnapshotModel }

constructor TD3BeamSnapshotModel.Create(const AVerts: TD3BeamVerts);
begin
  inherited Create;
  FGeometry := TD3BeamTriSurface.Create(AVerts);
  FSurface := Default(TD3ModelSurface);
  FSurface.MaterialName := D3_BEAM_DEFAULT_MATERIAL;
  FSurface.Bounds := FGeometry.Bounds;
  FSurface.NumIndexes := FGeometry.NumIndexes;
  FSurface.HasSilEdges := False;
end;

function TD3BeamSnapshotModel.Name: AnsiString;
begin
  Result := D3_BEAM_SNAPSHOT_NAME;
end;

function TD3BeamSnapshotModel.Bounds: TGeoBounds;
begin
  Result := FSurface.Bounds;
end;

function TD3BeamSnapshotModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3BeamSnapshotModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3BeamSnapshotModel.NumSurfaces: Integer;
begin
  Result := 1;
end;

function TD3BeamSnapshotModel.Surface(const AIndex: Integer): TD3ModelSurface;
begin
  Result := FSurface;
end;

function TD3BeamSnapshotModel.SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
begin
  Result := FGeometry;
end;

end.
