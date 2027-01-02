{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTeleporter                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Fx.h, Fx.cpp (idTeleporter).             }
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
unit DelphiDoom.D3Game.Teleporter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.EntityFx, DelphiDoom.D3Game.FxDecls.Intf, DelphiDoom.D3Game.FxRenderModels.Intf,
  DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idTeleporter: an effect (<c>idEntityFx</c>) that, when its action comes (<c>fxActionDelay</c> after the
  ///   <c>activate</c>), moves who activated it to its origin, looking along its <c>angle</c>. No member of its own.
  /// </summary>
  TD3Teleporter = class(TD3EntityFx)
  strict private
    procedure EventDoAction(const AActivator: TD3Entity);
  public
    /// <summary>
    ///   Declares <c>idTeleporter</c> (superclass <c>idEntityFx</c>, which must be declared) with its event
    ///   <c>_fxAction</c>; call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal; const ADecls: ID3FxDecls; const ARenderModels: ID3FxRenderModels); static;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef;

const
  STeleporterClass = 'idTeleporter';
  SEntityFxClass = 'idEntityFx';

class procedure TD3Teleporter.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal; const ADecls: ID3FxDecls; const ARenderModels: ID3FxRenderModels);
var
  LGame: TD3GameLocal;
  LDecls: ID3FxDecls;
  LRenderModels: ID3FxRenderModels;
begin
  LGame := AGame;
  LDecls := ADecls;
  LRenderModels := ARenderModels;
  AClasses.Declare(STeleporterClass, SEntityFxClass,
    function: TD3Class
    begin
      Result := TD3Teleporter.Create(LGame, LGame, LDecls, LRenderModels);
    end, TD3EntityFx.SpawnClass).AddEvent(AEvents.FxAction,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Teleporter(ATarget).EventDoAction(TD3Teleporter(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

procedure TD3Teleporter.EventDoAction(const AActivator: TD3Entity);
begin
  // the original dereferences who is gone
  if Assigned(AActivator) then
    AActivator.Teleport(GetPhysics.GetOrigin, TIdAngles.Create(0, SpawnArgs.GetFloat('angle'), 0), nil);
end;

end.
