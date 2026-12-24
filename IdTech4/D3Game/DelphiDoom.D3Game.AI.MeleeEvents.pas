{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of the melee of idAI    }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_AttackMelee,     }
{  Event_DirectDamage, Event_MeleeAttackToJoint, Event_TestMeleeAttack).       }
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
unit DelphiDoom.D3Game.AI.MeleeEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of the melee of <c>idAI</c>: <c>attackMelee</c> (also the frame command <c>melee</c>),
  ///   <c>testMeleeAttack</c>, <c>directDamage</c> and <c>meleeAttackToJoint</c>. In a world that is not a game they
  ///   answer false and do nothing.
  /// </summary>
  TD3AIMeleeEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.AI;

class procedure TD3AIMeleeEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('attackMelee', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).AttackMelee(AArgs[0].StringValue);
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('testMeleeAttack', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).TestMelee;
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('directDamage', 'es'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).DirectDamage(AArgs[1].StringValue, TD3AI(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(ARegistry.Define('meleeAttackToJoint', 'ss', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).MeleeAttackToJoint(AArgs[0].StringValue, AArgs[1].StringValue);
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
end;

end.
