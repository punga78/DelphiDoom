{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the model of the smoke of the game        }
{                                                                              }
{  Port of Doom 3 (id Software): game\SmokeParticles.cpp (the model of         }
{  renderEntity, idSmokeParticles::ModelCallback).                             }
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
unit DelphiDoom.D3Game.SmokeRenderModel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.ViewDynamicModel.Intf, DelphiDoom.D3Game.SmokeParticles;

const
  /// <summary>The huge bounds of the smoke, so it will be present in every world area</summary>
  D3_SMOKE_WORLD_BOUNDS = 100000;

type
  /// <summary>
  ///   The model of the render entity of the smoke: at every view the model callback of the original
  ///   (UpdateRenderEntity at the time and with the axis of the view), its surfaces in a particle snapshot. Outside a
  ///   view (decals, traces) the model is empty (nil) and the smoke is not asked (the original empties its model then).
  ///   <para>Differences: the model is a continuous dynamic model of the render world (the original is a static model
  ///   with a callback: the render world here has no callback for the entities); the snapshot is named
  ///   <c>_ParametricParticle_Snapshot_</c>; forceUpdate of the view is always false. The smoke is not owned:
  ///   <c>Detach</c> before it goes.</para>
  /// </summary>
  TD3SmokeRenderModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel, ID3ViewDynamicRenderModel)
  strict private
    FSmoke: TD3SmokeParticles;
    FSurfaces: Integer;
    FParticles: Integer;
  public
    /// <summary>Over the smoke of the game (not owned)</summary>
    constructor Create(const ASmoke: TD3SmokeParticles);
    /// <summary>The model does not read the smoke any more (it is empty)</summary>
    procedure Detach;
    /// <summary>_SmokeParticle_Snapshot_</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the whole world</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>DM_CONTINUOUS: made at every view</summary>
    function DynamicKind: TD3DynamicModelKind;
    /// <summary>Without a view: nil</summary>
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
    /// <summary>The surfaces of UpdateRenderEntity for the view (none for a second view at the same time)</summary>
    function InstantiateForView(const AParms: TD3RenderEntityParms; const AView: TD3RenderView): ID3RenderModel;
    /// <summary>The surfaces made for the last view that regenerated the smoke</summary>
    property LastSurfaces: Integer read FSurfaces;
    /// <summary>The particles that made vertexes for the last view that regenerated the smoke</summary>
    property LastParticles: Integer read FParticles;
  end;

implementation

uses
  DelphiDoom.Decl.Particle.Types, DelphiDoom.MathCore.Float.GeometryAdapter, DelphiDoom.D3Render.ParticleSnapshot,
  DelphiDoom.D3Game.SmokeParticles.Types;

constructor TD3SmokeRenderModel.Create(const ASmoke: TD3SmokeParticles);
begin
  inherited Create;
  FSmoke := ASmoke;
end;

procedure TD3SmokeRenderModel.Detach;
begin
  FSmoke := nil;
end;

function TD3SmokeRenderModel.Name: AnsiString;
begin
  Result := D3_SMOKE_SNAPSHOT_NAME;
end;

function TD3SmokeRenderModel.Bounds: TGeoBounds;
begin
  Result.Mins.X := -D3_SMOKE_WORLD_BOUNDS;
  Result.Mins.Y := -D3_SMOKE_WORLD_BOUNDS;
  Result.Mins.Z := -D3_SMOKE_WORLD_BOUNDS;
  Result.Maxs.X := D3_SMOKE_WORLD_BOUNDS;
  Result.Maxs.Y := D3_SMOKE_WORLD_BOUNDS;
  Result.Maxs.Z := D3_SMOKE_WORLD_BOUNDS;
end;

function TD3SmokeRenderModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3SmokeRenderModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3SmokeRenderModel.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.ContinuousModel;
end;

function TD3SmokeRenderModel.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
begin
  // this may be triggered by a model trace or other non-view related source, to which we should look like an empty
  // model
  Result := nil;
end;

function TD3SmokeRenderModel.InstantiateForView(const AParms: TD3RenderEntityParms;
  const AView: TD3RenderView): ID3RenderModel;
var
  LSurfaces: TArray<TParticleSurface>;
  LIndex: Integer;
begin
  LSurfaces := nil;
  if Assigned(FSmoke) and FSmoke.UpdateRenderEntity(True, AView.Time, False, TIdGeometryAdapter.ToId(AView.ViewAxis),
    LSurfaces) then
  begin
    FSurfaces := Length(LSurfaces);
    FParticles := 0;
    for LIndex := 0 to High(LSurfaces) do
      Inc(FParticles, LSurfaces[LIndex].NumParticles);
  end;
  Result := TD3ParticleSnapshotModel.Create(LSurfaces, Bounds);
end;

end.
