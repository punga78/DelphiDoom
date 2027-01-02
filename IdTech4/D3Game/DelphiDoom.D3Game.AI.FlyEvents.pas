{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of an AI that flies or charges }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_SetFlySpeed,     }
{  Event_SetFlyOffset, Event_ClearFlyOffset, Event_MoveToEnemyHeight,          }
{  Event_MoveOutOfRange, Event_ChargeAttack, Event_TestChargeAttack).          }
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
unit DelphiDoom.D3Game.AI.FlyEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events with which the scripts of the lost soul, of the cacodemon and of the seeker of the guardian fly:
  ///   <c>setFlySpeed</c>, <c>setFlyOffset</c>, <c>clearFlyOffset</c>, <c>moveToEnemyHeight</c>, <c>moveOutOfRange</c>,
  ///   and the charge, which the monsters that walk have too: <c>chargeAttack</c>, <c>testChargeAttack</c>
  /// </summary>
  TD3AIFlyEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.AI;

class procedure TD3AIFlyEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('setFlySpeed', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).Movement.ChangeFlySpeed(AArgs[0].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('setFlyOffset', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).Movement.FlyOffset := AArgs[0].IntValue;
    end);
  AType.AddEvent(ARegistry.Define('clearFlyOffset'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).ClearFlyOffset;
    end);
  AType.AddEvent(ARegistry.Define('moveToEnemyHeight'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveToEnemyHeight;
    end);
  AType.AddEvent(ARegistry.Define('moveOutOfRange', 'ef'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveOutOfRange(TD3AI(ATarget).EntityFromArg(AArgs[0]), AArgs[1].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('chargeAttack', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).ChargeAttack(AArgs[0].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('testChargeAttack', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3AI(ATarget).TestChargeAttack);
    end);
end;

end.
