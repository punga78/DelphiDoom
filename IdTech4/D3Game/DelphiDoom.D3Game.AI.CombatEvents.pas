{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idAI that decide an  }
{  attack and move toward the enemy                                            }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_CanHitEnemy,     }
{  Event_CanHitEnemyFromAnim, Event_CanReachEnemy, Event_LocateEnemy,          }
{  Event_MoveToEnemy, Event_MoveToAttackPosition, Event_EntityInAttackCone).   }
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
unit DelphiDoom.D3Game.AI.CombatEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of <c>idAI</c> with which the scripts decide an attack and go to the enemy: <c>canHitEnemy</c>,
  ///   <c>canHitEnemyFromAnim</c>, <c>canReachEnemy</c>, <c>locateEnemy</c>, <c>moveToEnemy</c>,
  ///   <c>moveToAttackPosition</c> and <c>entityInAttackCone</c>. In a world that is not a game (no enemy, no navigation) they answer false or stop
  ///   the move, as the original does without an enemy.
  /// </summary>
  TD3AICombatEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.AI;

class procedure TD3AICombatEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('canHitEnemy', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).CanHitEnemy;
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('canHitEnemyFromAnim', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).CanHitEnemyFromAnim(AArgs[0].StringValue);
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('canReachEnemy', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).CanReachEnemy;
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('locateEnemy'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).LocateEnemy;
    end);
  AType.AddEvent(ARegistry.Define('moveToEnemy'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveToEnemy;
    end);
  AType.AddEvent(ARegistry.Define('moveToAttackPosition', 'es'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveToAttackPosition(TD3AI(ATarget).EntityFromArg(AArgs[0]), AArgs[1].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('entityInAttackCone', 'E', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).EntityInAttackCone(TD3AI(ATarget).EntityFromArg(AArgs[0]));
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(LResult));
    end);
end;

end.
