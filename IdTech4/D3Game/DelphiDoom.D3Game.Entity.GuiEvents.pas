{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the gui events of idEntity                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (Event_SetGuiParm,           }
{  Event_SetGuiFloat).                                                         }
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
unit DelphiDoom.D3Game.Entity.GuiEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of <c>idEntity</c> that write into the guis of the entity (renderEntity.gui): <c>setGuiParm</c>
  ///   and <c>setGuiFloat</c>. An entity with no gui ignores them, as in the original.
  /// </summary>
  TD3EntityGuiEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityGuiSet;

const
  SSetGuiParm = 'setGuiParm';
  SSetGuiFloat = 'setGuiFloat';

class procedure TD3EntityGuiEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define(SSetGuiParm, 'ss'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := TD3Entity(ATarget);
      if Assigned(LEntity.Guis) then
        LEntity.Guis.SetGuiParm(AArgs[0].StringValue, AArgs[1].StringValue, LEntity.SpawnArgs, LGame.GetTime);
    end);
  AType.AddEvent(ARegistry.Define(SSetGuiFloat, 'sf'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := TD3Entity(ATarget);
      if Assigned(LEntity.Guis) then
        LEntity.Guis.SetGuiFloat(AArgs[0].StringValue, AArgs[1].FloatValue, LGame.GetTime);
    end);
end;

end.
