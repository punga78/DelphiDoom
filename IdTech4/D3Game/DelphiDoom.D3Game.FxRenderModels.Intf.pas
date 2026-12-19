{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the render models of the effects          }
{  (contract)                                                                  }
{                                                                              }
{  What idEntityFx asks of renderModelManager and gameRenderWorld for its      }
{  model and particle actions. Written for this repository; licensed under the }
{  GNU General Public License, version 2 or later.                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.FxRenderModels.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   The render world as the actions <c>model</c>, <c>particle</c> and <c>attachEntity</c> of an effect
  ///   (idEntityFx::Run) see it: a model by its name and the entity definitions of the actions
  /// </summary>
  ID3FxRenderModels = interface
    ['{9A4C2E17-6B3D-4F58-8E0A-D5B71C36F294}']
    /// <summary>renderModelManager->FindModel: the model of the name, nil when the world has none</summary>
    function FindModel(const AName: AnsiString): ID3RenderModel;
    /// <summary>gameRenderWorld->AddEntityDef: the handle of the new definition</summary>
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    /// <summary>gameRenderWorld->UpdateEntityDef</summary>
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>gameRenderWorld->FreeEntityDef</summary>
    procedure FreeEntityDef(const AHandle: Integer);
  end;

implementation

end.
