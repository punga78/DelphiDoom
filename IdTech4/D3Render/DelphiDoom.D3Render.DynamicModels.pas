{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the models made for the entities          }
{                                                                              }
{  Port of R_EntityDefDynamicModel and R_ClearEntityDefDynamicModel            }
{  (tr_light.cpp, tr_lightrun.cpp) of the Doom 3 GPL Source Code, without the  }
{  entity callbacks and the depth hack. Copyright (C) 1999-2011                }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the     }
{  Doom 3 GPL source code and is therefore available under the GNU General     }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DynamicModels;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.Interactions,
  DelphiDoom.D3Render.RenderState;

type
  /// <summary>
  ///   Gives the model an entity is drawn with: its own model when static, otherwise the one made from its
  ///   parameters, kept until the entity changes (or, for a model made at every frame, until the frame changes).
  ///   Making it again frees the surfaces of the interactions of the entity. The callbacks of the game are not
  ///   ported: the parameters carry the joints. The table and the state are not owned.
  ///   <para>Inside a view (<c>BeginView</c> .. <c>EndView</c>) a model with <c>ID3ViewDynamicRenderModel</c> (the
  ///   particle systems) is made for that view (tr.viewDef of the original); outside, with the contract without the
  ///   view.</para>
  /// </summary>
  TD3DynamicModels = class
  strict private
    FInteractions: TD3InteractionTable;
    FState: TD3RenderState;
    FView: TD3RenderView;
    FInView: Boolean;
  public
    /// <summary>Over the interactions and the counters of the world</summary>
    constructor Create(const AInteractions: TD3InteractionTable; const AState: TD3RenderState);
    /// <summary>R_ClearEntityDefDynamicModel: the surfaces of the interactions and the dynamic model go</summary>
    procedure ClearEntityDefDynamicModel(const ADef: TD3RenderEntityLocal);
    /// <summary>R_EntityDefDynamicModel: the model to draw, nil when a dynamic model cannot be made</summary>
    function EntityDefDynamicModel(const ADef: TD3RenderEntityLocal): ID3RenderModel;
    /// <summary>The view the models are made for from now (tr.viewDef)</summary>
    procedure BeginView(const AView: TD3RenderView);
    /// <summary>No view any more (tr.viewDef NULL)</summary>
    procedure EndView;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.DynamicModel.Intf,
  DelphiDoom.D3Render.OverlaidModel, DelphiDoom.D3Render.ViewDynamicModel.Intf;

const
  SNullModel = 'R_EntityDefDynamicModel: NULL model';

{ TD3DynamicModels }

constructor TD3DynamicModels.Create(const AInteractions: TD3InteractionTable; const AState: TD3RenderState);
begin
  inherited Create;
  FInteractions := AInteractions;
  FState := AState;
end;

procedure TD3DynamicModels.ClearEntityDefDynamicModel(const ADef: TD3RenderEntityLocal);
begin
  // free all the interaction surfaces
  FInteractions.ClearEntitySurfaces(ADef);
  // clear the dynamic model if present
  ADef.DynamicModel := nil;
end;

function TD3DynamicModels.EntityDefDynamicModel(const ADef: TD3RenderEntityLocal): ID3RenderModel;
var
  LDynamic: ID3DynamicRenderModel;
  LViewDynamic: ID3ViewDynamicRenderModel;
begin
  Result := ADef.Parms.Model;
  if not Assigned(Result) then
    raise ED3RenderException.Create(SNullModel);

  if not Supports(Result, ID3DynamicRenderModel, LDynamic) or
    (LDynamic.DynamicKind = TD3DynamicModelKind.StaticModel) then
  begin
    ADef.DynamicModel := nil;
    ADef.DynamicModelFrameCount := 0;
    Exit;
  end;

  // continously animating models (particle systems, etc) will have their snapshot updated every single view
  if (LDynamic.DynamicKind = TD3DynamicModelKind.ContinuousModel) and
    (ADef.DynamicModelFrameCount <> FState.FrameCount) then
    ClearEntityDefDynamicModel(ADef);

  // if we don't have a snapshot of the dynamic model, generate it now
  if not Assigned(ADef.DynamicModel) then
  begin
    if FInView and Supports(LDynamic, ID3ViewDynamicRenderModel, LViewDynamic) then
      ADef.DynamicModel := LViewDynamic.InstantiateForView(ADef.Parms, FView)
    else
      ADef.DynamicModel := LDynamic.InstantiateDynamicModel(ADef.Parms);
    // add any overlays to the snapshot of the dynamic model (seventh slice: a model that decorates it)
    if Assigned(ADef.DynamicModel) and Assigned(ADef.Overlay) and (ADef.Overlay.MaterialCount > 0) then
      ADef.DynamicModel := TD3OverlaidModel.Create(ADef.DynamicModel,
        ADef.Overlay.AddOverlaySurfaces(ADef.DynamicModel));
    ADef.DynamicModelFrameCount := FState.FrameCount;
  end;
  Result := ADef.DynamicModel;
end;

procedure TD3DynamicModels.BeginView(const AView: TD3RenderView);
begin
  FView := AView;
  FInView := True;
end;

procedure TD3DynamicModels.EndView;
begin
  FInView := False;
end;

end.
