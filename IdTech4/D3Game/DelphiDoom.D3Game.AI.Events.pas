{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idAI                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_CanBecomeSolid,  }
{  Event_BecomeSolid, Event_RandomPath, Event_StopMove, Event_HeardSound,      }
{  Event_AllowMovement, the one of setBoneMod, Event_TurnTo, TurnToPos,        }
{  TurnToEntity, FacingIdeal, GetTurnDelta, GetCurrentYaw, Get/SetTurnRate,    }
{  AnimTurn and SetTalkState).                                                 }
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
  ///   The events of <c>idAI</c> that a script needs to go on without perception and navigation:
  ///   <c>canBecomeSolid</c>, <c>becomeSolid</c>, <c>randomPath</c>, <c>stopMove</c>, <c>heardSound</c>,
  ///   <c>allowMovement</c>, <c>setBoneMod</c>, the turning ones and <c>setTalkState</c>. Nothing alerts the AIs here,
  ///   so <c>heardSound</c> answers nobody.
  /// </summary>
  TD3AIEvents = class sealed
  strict private
    class procedure DeclareMovement(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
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
  DelphiDoom.D3Game.Entity;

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
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnEntity(-1);
    end);
  DeclareMovement(AType, ARegistry);
  DeclareTurning(AType, ARegistry);
  DeclareTurnQueries(AType, ARegistry, LGame);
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
