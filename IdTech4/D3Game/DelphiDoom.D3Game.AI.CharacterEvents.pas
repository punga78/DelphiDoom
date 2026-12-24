{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the talk, flashlight and reach events of  }
{  idAI                                                                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_SetTalkTarget,   }
{  Event_GetTalkTarget, Event_WakeOnFlashlight,                                }
{  Event_GetReachableEntityPosition, Event_GetAngles).                         }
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
unit DelphiDoom.D3Game.AI.CharacterEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of <c>idAI</c> that the scripts of the characters and of the monsters call at the start or to
  ///   follow someone: <c>setTalkTarget</c>, <c>getTalkTarget</c>, <c>wakeOnFlashlight</c>,
  ///   <c>getReachableEntityPosition</c> and <c>getAngles</c> (the current yaw). In a world that is not a game they
  ///   answer as the original does without navigation.
  /// </summary>
  TD3AICharacterEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.AI;

const
  SNotATalkTarget = 'Cannot set talk target to ''%s''.  Not a character or player.';

class procedure TD3AICharacterEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('setTalkTarget', 'E'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := TD3AI(ATarget).EntityFromArg(AArgs[0]);
      // idPlayer is an idActor in the original
      if Assigned(LEntity) and not ((LEntity is TD3Actor) or (LEntity is TD3Player)) then
        LGame.Error(AnsiString(Format(SNotATalkTarget, [string(LEntity.GetName)])))
      else
        TD3AI(ATarget).SetTalkTarget(LEntity);
    end);
  AType.AddEvent(ARegistry.Define('getTalkTarget', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEntity: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LEntity := TD3AI(ATarget).GetTalkTarget;
      if Assigned(LEntity) then
        LThreads.ReturnEntity(LEntity.EntityNumber)
      else
        LThreads.ReturnEntity(-1);
    end);
  AType.AddEvent(ARegistry.Define('wakeOnFlashlight', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).WakeOnFlashlight := AArgs[0].IntValue <> 0;
    end);
  AType.AddEvent(ARegistry.Define('getReachableEntityPosition', 'e', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LPosition: TIdVec3;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LPosition := TIdVec3.Create(0, 0, 0);
      if Assigned(TD3AI(ATarget).Enemy) then
        LPosition := TD3AI(ATarget).Enemy.ReachableEntityPosition(TD3AI(ATarget).EntityFromArg(AArgs[0]));
      LThreads.ReturnVector(LPosition);
    end);
  AType.AddEvent(ARegistry.Define('getAngles', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      // idAI::Event_GetAngles: the yaw the AI faces, not the axis of its physics
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnVector(TIdVec3.Create(0, TD3AI(ATarget).Turning.CurrentYaw, 0));
    end);
end;

end.
