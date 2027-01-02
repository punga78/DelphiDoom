{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idAI                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_CanBecomeSolid,  }
{  Event_BecomeSolid, Event_RandomPath, Event_StopMove, Event_HeardSound,      }
{  Event_AllowMovement, the one of setBoneMod, Event_TurnTo, TurnToPos,        }
{  TurnToEntity, FacingIdeal, GetTurnDelta, GetCurrentYaw, Get/SetTurnRate,    }
{  AnimTurn, SetTalkState, MoveToEntity, MoveToPosition, MoveStatus,          }
{  WaitMove, Get/SetMoveType, SaveMove, RestoreMove, GetObstacle, Kill,       }
{  RealKill, SetHealth, BecomeRagdoll, StopRagdoll, WaitAction and            }
{  StopThinking).                                                              }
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
unit DelphiDoom.D3Game.AI.Events;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.AI;

type
  /// <summary>
  ///   The events of <c>idAI</c> that a script needs to go on without perception:
  ///   <c>canBecomeSolid</c>, <c>becomeSolid</c>, <c>randomPath</c>, <c>stopMove</c>, <c>heardSound</c>,
  ///   <c>allowMovement</c>, <c>allowHiddenMovement</c>, <c>setBoneMod</c>, the turning ones, <c>setTalkState</c>
  ///   and the ones of the move:
  ///   <c>moveToEntity</c>, <c>moveToPosition</c>, <c>moveStatus</c>, <c>waitMove</c>, <c>getMoveType</c>,
  ///   <c>setMoveType</c>, <c>saveMove</c>, <c>restoreMove</c> and <c>getObstacle</c>; and the death: <c>kill</c>
  ///   (which posts <c>&lt;kill&gt;</c>), <c>setHealth</c>, <c>becomeRagdoll</c>, <c>stopRagdoll</c>,
  ///   <c>waitAction</c>, <c>stopThinking</c>. <c>heardSound</c> answers the actor heard in the last frame
  ///   (TD3AIEnemy.HeardSound).
  /// </summary>
  TD3AIEvents = class sealed
  strict private
    class procedure DeclareDeath(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure DeclareMovement(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    class procedure DeclareMoveControl(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure DeclareMoveQueries(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure ReturnRandomPath(const AGame: TD3GameLocal; const AActor: TD3AI); static;
    class procedure DeclareTurning(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    class procedure DeclareTurnQueries(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.PathCorner,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.Enemy;

class procedure TD3AIEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('canBecomeSolid', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(TD3AI(ATarget).CanBecomeSolid));
    end);
  AType.AddEvent(ARegistry.Define('becomeSolid'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).BecomeSolid;
    end);
  AType.AddEvent(ARegistry.Define('randomPath', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnRandomPath(LGame, TD3AI(ATarget));
    end);
  AType.AddEvent(ARegistry.Define('heardSound', 'd', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LHeard: TObject;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LHeard := nil;
      if Assigned(TD3AI(ATarget).Enemy) then
        LHeard := TD3AI(ATarget).Enemy.HeardSound(AArgs[0].IntValue <> 0);
      if LHeard is TD3Entity then
        LThreads.ReturnEntity(TD3Entity(LHeard).EntityNumber)
      else
        LThreads.ReturnEntity(-1);
    end);
  DeclareDeath(AType, ARegistry, LGame);
  DeclareMovement(AType, ARegistry);
  DeclareTurning(AType, ARegistry);
  DeclareTurnQueries(AType, ARegistry, LGame);
  DeclareMoveControl(AType, ARegistry, LGame);
  DeclareMoveQueries(AType, ARegistry, LGame);
end;

class procedure TD3AIEvents.DeclareDeath(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LRealKill: TDoomScriptEventDef;
begin
  LGame := AGame;
  LRealKill := ARegistry.Define('<kill>');
  AType.AddEvent(LRealKill,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).RealKill;
    end);
  AType.AddEvent(ARegistry.Define('kill'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).PostEventMS(LRealKill, 0);
    end);
  AType.AddEvent(ARegistry.Define('setHealth', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // health = newHealth: a float into an int
      TD3AI(ATarget).SetHealth(Trunc(AArgs[0].FloatValue));
    end);
  AType.AddEvent(ARegistry.Define('becomeRagdoll', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LResult: Boolean;
      LThreads: ID3ScriptThreads;
    begin
      LResult := TD3AI(ATarget).StartRagdoll;
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('stopRagdoll'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).StopRagdoll;
    end);
  AType.AddEvent(ARegistry.Define('waitAction', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      // the interpreter calls the event again at every frame until finishAction clears the wait state
      if LThreads.BeginMultiFrameEvent(ATarget, AEvent) then
        TD3AI(ATarget).Anims.WaitState := AArgs[0].StringValue;
      if TD3AI(ATarget).Anims.WaitState = '' then
        LThreads.EndMultiFrameEvent(ATarget, AEvent);
    end);
  AType.AddEvent(ARegistry.Define('stopThinking'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).StopThinking;
    end);
end;

class procedure TD3AIEvents.DeclareMoveControl(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('moveToPosition', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveToPosition(AArgs[0].VectorValue);
    end);
  AType.AddEvent(ARegistry.Define('wander'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).WanderAround;
    end);
  AType.AddEvent(ARegistry.Define('kickObstacles', 'Ef'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).KickObstacles(TD3AI(ATarget).EntityFromArg(AArgs[0]), AArgs[1].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('waitMove'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      // the interpreter calls the event again at every frame until it ends
      LThreads.BeginMultiFrameEvent(ATarget, AEvent);
      if TD3AI(ATarget).Movement.MoveDone then
        LThreads.EndMultiFrameEvent(ATarget, AEvent);
    end);
  AType.AddEvent(ARegistry.Define('setMoveType', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).SetMoveType(AArgs[0].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('saveMove'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).Movement.SaveMove;
    end);
  AType.AddEvent(ARegistry.Define('restoreMove'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).RestoreMove;
    end);
  AType.AddEvent(ARegistry.Define('slideTo', 'vf'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).Movement.SlideToPosition(AArgs[0].VectorValue, AArgs[1].FloatValue);
    end);
end;

class procedure TD3AIEvents.DeclareMoveQueries(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('getMoveType', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TD3AI(ATarget).Movement.State.MoveType));
    end);
  AType.AddEvent(ARegistry.Define('getObstacle', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LObstacle: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LObstacle := TD3AI(ATarget).Movement.State.Obstacle.GetEntity(LGame);
      if Assigned(LObstacle) then
        LThreads.ReturnEntity(LObstacle.EntityNumber)
      else
        LThreads.ReturnEntity(-1);
    end);
end;

class procedure TD3AIEvents.DeclareTurning(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define('turnTo', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).Turning.TurnToward(AArgs[0].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('turnToPos', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).TurnTowardPoint(AArgs[0].VectorValue);
    end);
  AType.AddEvent(ARegistry.Define('turnToEntity', 'E'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := TD3AI(ATarget).EntityFromArg(AArgs[0]);
      if Assigned(LEntity) then
        TD3AI(ATarget).TurnTowardPoint(LEntity.GetPhysics.GetOrigin);
    end);
  AType.AddEvent(ARegistry.Define('setTurnRate', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).Turning.Rate := AArgs[0].FloatValue;
    end);
  AType.AddEvent(ARegistry.Define('animTurn', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).AnimTurn(AArgs[0].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('setTalkState', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).SetTalkState(AArgs[0].IntValue);
    end);
end;

class procedure TD3AIEvents.DeclareTurnQueries(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('moveStatus', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TD3AI(ATarget).GetMoveStatus));
    end);
  AType.AddEvent(ARegistry.Define('facingIdeal', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TD3AI(ATarget).Turning.FacingIdeal));
    end);
  AType.AddEvent(ARegistry.Define('getTurnDelta', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3AI(ATarget).Turning.Delta);
    end);
  AType.AddEvent(ARegistry.Define('getCurrentYaw', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3AI(ATarget).Turning.CurrentYaw);
    end);
  AType.AddEvent(ARegistry.Define('getTurnRate', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3AI(ATarget).Turning.Rate);
    end);
end;

class procedure TD3AIEvents.DeclareMovement(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define('moveToEntity', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveToEntity(TD3AI(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(ARegistry.Define('stopMove'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).StopMove;
    end);
  AType.AddEvent(ARegistry.Define('allowMovement', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).AllowMovement := AArgs[0].FloatValue <> 0;
    end);
  AType.AddEvent(ARegistry.Define('allowHiddenMovement', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).AllowHiddenMovement := AArgs[0].IntValue <> 0;
    end);
  AType.AddEvent(ARegistry.Define('setBoneMod', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).AllowJointMod := AArgs[0].IntValue <> 0;
    end);
end;

class procedure TD3AIEvents.ReturnRandomPath(const AGame: TD3GameLocal; const AActor: TD3AI);
var
  LThreads: ID3ScriptThreads;
  LPath: TD3PathCorner;
begin
  // the number is drawn even if nothing reads the answer
  LPath := TD3PathCorner.RandomPath(AActor, nil, AGame);
  LThreads := AGame.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  if Assigned(LPath) then
    LThreads.ReturnEntity(LPath.EntityNumber)
  else
    LThreads.ReturnEntity(-1);
end;

end.
