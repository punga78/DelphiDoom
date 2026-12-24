{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the animation events of idPlayer          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (the EVENT lines of idActor    }
{  that object player of script\ai_player.script calls on itself).            }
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
unit DelphiDoom.D3Game.PlayerAnimation.Events;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   The events of idActor on the type <c>idPlayer</c>, which is not an idActor here: <c>animState</c>,
  ///   <c>getAnimState</c>, <c>inAnimState</c>, <c>playAnim</c>, <c>playCycle</c>, <c>idleAnim</c>, <c>animDone</c>,
  ///   <c>hasAnim</c>, <c>stopAnim</c>, <c>overrideAnim</c>, <c>enableAnim</c>, <c>setBlendFrames</c>,
  ///   <c>getBlendFrames</c>, <c>setAnimPrefix</c>, <c>finishAction</c>, <c>getPainAnim</c>, and the enemy list
  ///   (<c>hasEnemies</c>, <c>nextEnemy</c>, <c>closestEnemyToPoint</c>, with or without the script). A player
  ///   without animations (<c>g_playerScript 0</c>) answers the neutral value and does nothing.
  /// </summary>
  TD3PlayerAnimationEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idPlayer</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: ID3EntityGame); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerAnimation, DelphiDoom.D3Game.AnimState, DelphiDoom.D3Game.EnemyList.Events;

function AnimationOf(const ATarget: TD3Class; out AAnimation: TD3PlayerAnimation): Boolean;
begin
  AAnimation := nil;
  if Assigned(TD3Player(ATarget).Animation) then
    AAnimation := TD3Player(ATarget).Animation as TD3PlayerAnimation;
  Result := Assigned(AAnimation) and AAnimation.Active;
end;

procedure ReturnInteger(const AGame: ID3EntityGame; const AValue: Integer);
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := AGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnInteger(AValue);
end;

class procedure TD3PlayerAnimationEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: ID3EntityGame);
var
  LGame: ID3EntityGame;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('animState', 'dsd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      if AnimationOf(ATarget, LAnimation) then
        LAnimation.SetAnimState(AArgs[0].IntValue, AArgs[1].StringValue, AArgs[2].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('getAnimState', 'd', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
      LThreads: ID3ScriptThreads;
      LState: AnsiString;
    begin
      LState := '';
      if AnimationOf(ATarget, LAnimation) then
      begin
        LAnimation.CheckAnimGroup(AArgs[0].IntValue);
        LState := LAnimation.Anims.StateOf(AArgs[0].IntValue).State;
      end;
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnString(LState);
    end);
  AType.AddEvent(ARegistry.Define('inAnimState', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
      LValue: Boolean;
    begin
      LValue := False;
      if AnimationOf(ATarget, LAnimation) then
      begin
        LAnimation.CheckAnimGroup(AArgs[0].IntValue);
        LValue := LAnimation.Anims.StateOf(AArgs[0].IntValue).State = AArgs[1].StringValue;
      end;
      ReturnInteger(LGame, Ord(LValue));
    end);
  AType.AddEvent(ARegistry.Define('playAnim', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      ReturnInteger(LGame, Ord(AnimationOf(ATarget, LAnimation) and
        LAnimation.PlayChannel(AArgs[0].IntValue, AArgs[1].StringValue, False)));
    end);
  AType.AddEvent(ARegistry.Define('playCycle', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      ReturnInteger(LGame, Ord(AnimationOf(ATarget, LAnimation) and
        LAnimation.PlayChannel(AArgs[0].IntValue, AArgs[1].StringValue, True)));
    end);
  AType.AddEvent(ARegistry.Define('idleAnim', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      ReturnInteger(LGame, Ord(AnimationOf(ATarget, LAnimation) and
        LAnimation.IdleChannel(AArgs[0].IntValue, AArgs[1].StringValue)));
    end);
  AType.AddEvent(ARegistry.Define('animDone', 'dd', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
      LDone: Boolean;
    begin
      // without animations nothing is playing: done
      LDone := True;
      if AnimationOf(ATarget, LAnimation) then
      begin
        LAnimation.CheckAnimGroup(AArgs[0].IntValue);
        LDone := LAnimation.Anims.StateOf(AArgs[0].IntValue).AnimDone(AArgs[1].IntValue);
      end;
      ReturnInteger(LGame, Ord(LDone));
    end);
  AType.AddEvent(ARegistry.Define('hasAnim', 'ds', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
      LThreads: ID3ScriptThreads;
      LHas: Boolean;
    begin
      LHas := AnimationOf(ATarget, LAnimation) and
        (LAnimation.Anims.GetAnim(AArgs[0].IntValue, AArgs[1].StringValue) <> 0);
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LHas));
    end);
  AType.AddEvent(ARegistry.Define('stopAnim', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      if not AnimationOf(ATarget, LAnimation) then
        Exit;
      LAnimation.CheckAnimGroup(AArgs[0].IntValue);
      LAnimation.Anims.StateOf(AArgs[0].IntValue).StopAnim(AArgs[1].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('overrideAnim', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      if not AnimationOf(ATarget, LAnimation) then
        Exit;
      LAnimation.CheckAnimGroup(AArgs[0].IntValue);
      LAnimation.Anims.OverrideChannel(AArgs[0].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('enableAnim', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      if not AnimationOf(ATarget, LAnimation) then
        Exit;
      LAnimation.CheckAnimGroup(AArgs[0].IntValue);
      LAnimation.Anims.StateOf(AArgs[0].IntValue).Enable(AArgs[1].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('setBlendFrames', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
      LState: TD3AnimState;
    begin
      if not AnimationOf(ATarget, LAnimation) then
        Exit;
      LAnimation.CheckAnimGroup(AArgs[0].IntValue);
      LState := LAnimation.Anims.StateOf(AArgs[0].IntValue);
      LState.BlendFrames := AArgs[1].IntValue;
      LState.LastBlendFrames := AArgs[1].IntValue;
    end);
  AType.AddEvent(ARegistry.Define('getBlendFrames', 'd', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
      LFrames: Integer;
    begin
      LFrames := 0;
      if AnimationOf(ATarget, LAnimation) then
      begin
        LAnimation.CheckAnimGroup(AArgs[0].IntValue);
        LFrames := LAnimation.Anims.StateOf(AArgs[0].IntValue).BlendFrames;
      end;
      ReturnInteger(LGame, LFrames);
    end);
  AType.AddEvent(ARegistry.Define('setAnimPrefix', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      if AnimationOf(ATarget, LAnimation) then
        LAnimation.Anims.Prefix := AArgs[0].StringValue;
    end);
  AType.AddEvent(ARegistry.Define('finishAction', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAnimation: TD3PlayerAnimation;
    begin
      if AnimationOf(ATarget, LAnimation) and (LAnimation.Anims.WaitState = AArgs[0].StringValue) then
        LAnimation.Anims.WaitState := '';
    end);
  AType.AddEvent(ARegistry.Define('getPainAnim', '', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      // idActor::Event_GetPainAnim: the pain of the player is not ported, 'pain' as before the first one
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnString('pain');
    end);
  // the player is an idActor in the original: the AIs that attack it are in its enemy list
  TD3EnemyListEvents.Declare(AType, ARegistry, AGame);
end;

end.
