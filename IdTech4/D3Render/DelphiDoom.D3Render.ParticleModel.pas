{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the model of a particle system            }
{                                                                              }
{  Port of idRenderModelPrt (renderer\Model_prt.cpp: InitFromFile,            }
{  InstantiateDynamicModel, IsDynamicModel, Bounds, DepthHack) of the Doom 3   }
{  GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media   }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Decl.Particle.Intf, DelphiDoom.Decl.Particle.ModelBuilder,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.DynamicModel.Intf,
  DelphiDoom.D3Render.ViewDynamicModel.Intf, DelphiDoom.D3Render.ParticleModel.Intf;

type
  /// <summary>
  ///   The model of a particle system (idRenderModelPrt): a continuous dynamic model whose snapshot is made at every
  ///   frame for the time and the axis of the view (<c>TParticleModelBuilder</c>, then
  ///   <c>TD3ParticleSnapshotModel</c>). Outside a view (decals, traces) it is an empty model (nil), as the original
  ///   with a NULL viewDef. The bounds are those of the declaration. <c>r_skipParticles</c> is
  ///   <c>SkipParticles</c>. The reuse of the snapshot of the frame before (<c>cachedModel</c>) is not ported: the
  ///   world frees the snapshot of a continuous model at every frame, so the original never reuses it either
  /// </summary>
  TD3ParticleRenderModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel, ID3ViewDynamicRenderModel,
    ID3ParticleRenderModel)
  strict private
    FName: AnsiString;
    FParticle: IDeclParticle;
    FGenerator: IParticleGenerator;
    FBuilder: TParticleModelBuilder;
    function GetSkipParticles: Boolean;
    procedure SetSkipParticles(const AValue: Boolean);
  public
    /// <summary>
    ///   The model of the file name (InitFromFile: the name is kept, the declaration is the one found for it) with the
    ///   generator of the particles
    /// </summary>
    constructor Create(const AName: AnsiString; const AParticle: IDeclParticle; const AGenerator: IParticleGenerator);
    destructor Destroy; override;
    /// <summary>The file name the model was found with</summary>
    function Name: AnsiString;
    /// <summary>idRenderModelPrt::Bounds: those of the declaration</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>DM_CONTINUOUS</summary>
    function DynamicKind: TD3DynamicModelKind;
    /// <summary>Without a view: nil (the original's "look like an empty model")</summary>
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
    /// <summary>The snapshot at the time of the view (nil with <c>SkipParticles</c>)</summary>
    function InstantiateForView(const AParms: TD3RenderEntityParms; const AView: TD3RenderView): ID3RenderModel;
    /// <summary>The declaration</summary>
    function Particle: IDeclParticle;
    /// <summary>The depthHack of the declaration</summary>
    function DepthHack: Single;
    /// <summary>r_skipParticles</summary>
    property SkipParticles: Boolean read GetSkipParticles write SetSkipParticles;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Particle.Types, DelphiDoom.MathCore.Float.GeometryAdapter,
  DelphiDoom.D3Render.ParticleSnapshot;

const
  SNilParticle = 'AParticle';
  SNilGenerator = 'AGenerator';

{ TD3ParticleRenderModel }

constructor TD3ParticleRenderModel.Create(const AName: AnsiString; const AParticle: IDeclParticle;
  const AGenerator: IParticleGenerator);
begin
  inherited Create;
  if not Assigned(AParticle) then
    raise EArgumentNilException.Create(SNilParticle);
  if not Assigned(AGenerator) then
    raise EArgumentNilException.Create(SNilGenerator);
  FName := AName;
  FParticle := AParticle;
  FGenerator := AGenerator;
  FBuilder := TParticleModelBuilder.Create(AGenerator);
end;

destructor TD3ParticleRenderModel.Destroy;
begin
  FBuilder.Free;
  inherited Destroy;
end;

function TD3ParticleRenderModel.GetSkipParticles: Boolean;
begin
  Result := FBuilder.SkipParticles;
end;

procedure TD3ParticleRenderModel.SetSkipParticles(const AValue: Boolean);
begin
  FBuilder.SkipParticles := AValue;
end;

function TD3ParticleRenderModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3ParticleRenderModel.Bounds: TGeoBounds;
begin
  Result := FParticle.GetBounds;
end;

function TD3ParticleRenderModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3ParticleRenderModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3ParticleRenderModel.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.ContinuousModel;
end;

function TD3ParticleRenderModel.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
begin
  // this may be triggered by a model trace or other non-view related source, to which we should look like an empty
  // model
  Result := nil;
end;

function TD3ParticleRenderModel.InstantiateForView(const AParms: TD3RenderEntityParms;
  const AView: TD3RenderView): ID3RenderModel;
var
  LEntity: TParticleEntity;
  LView: TParticleView;
  LIndex: Integer;
begin
  if FBuilder.SkipParticles then
    Exit(nil);
  // g.renderEnt: the axis and the shader parms of the entity; g.renderView: the axis of the view
  LEntity.Axis := TIdGeometryAdapter.ToId(AParms.Axis);
  for LIndex := 0 to High(LEntity.ShaderParms) do
    LEntity.ShaderParms[LIndex] := AParms.ShaderParms[LIndex];
  LView.ViewAxis := TIdGeometryAdapter.ToId(AView.ViewAxis);
  Result := TD3ParticleSnapshotModel.Create(FBuilder.Instantiate(FParticle, AView.Time, LEntity, LView),
    FParticle.GetBounds);
end;

function TD3ParticleRenderModel.Particle: IDeclParticle;
begin
  Result := FParticle;
end;

function TD3ParticleRenderModel.DepthHack: Single;
begin
  Result := FParticle.GetDepthHack;
end;

end.
