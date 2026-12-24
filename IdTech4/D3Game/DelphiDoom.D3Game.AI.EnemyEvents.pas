{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of the enemy of idAI    }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_FindEnemy,       }
{  Event_FindEnemyAI, Event_SetEnemy, Event_ClearEnemy, Event_GetEnemy,        }
{  Event_CanSeeEntity, Event_FaceEnemy, Event_LookAtEnemy,                     }
{  Event_CanHitEnemyFromJoint, Event_EnemyRange, Event_EnemyRange2D,           }
{  Event_GetEnemyPos, Event_GetEnemyEyePos, Event_EnemyPositionValid,          }
{  Event_IgnoreDamage, Event_AllowDamage, Event_ClosestReachableEnemyOfEntity, }
{  Event_LookAtEntity, Event_CanReachEntity).                                  }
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
unit DelphiDoom.D3Game.AI.EnemyEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of the enemy of <c>idAI</c>: <c>findEnemy</c>, <c>findEnemyAI</c>, <c>setEnemy</c>,
  ///   <c>clearEnemy</c>, <c>getEnemy</c>, <c>canSee</c>, <c>faceEnemy</c>, <c>lookAtEnemy</c>,
  ///   <c>canHitEnemyFromJoint</c>, <c>enemyRange</c>, <c>enemyRange2D</c>, <c>getEnemyPos</c>,
  ///   <c>getEnemyEyePos</c>, <c>enemyPositionValid</c>, <c>closestReachableEnemyOfEntity</c>, <c>lookAt</c>,
  ///   <c>canReachEntity</c>, and
  ///   <c>ignoreDamage</c>/<c>allowDamage</c>. In a world that
  ///   is not a game (no enemy) they answer as the original does without one.
  /// </summary>
  TD3AIEnemyEvents = class sealed
  strict private
    class procedure DeclareQueries(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure DeclarePositions(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure DeclareActions(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Math, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Actor,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.AI.Enemy;

const
  SNotAnActor = '''%s'' is not an idActor (player or ai controlled character)';
  SNotACharacter = 'Entity ''%s'' is not an AI character or player';

class procedure TD3AIEnemyEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
begin
  DeclareQueries(AType, ARegistry, AGame);
  DeclarePositions(AType, ARegistry, AGame);
  DeclareActions(AType, ARegistry, AGame);
end;

// an entity of the answer: its number, -1 for none
function EntityNumberOf(const AEntity: TObject): Integer;
begin
  if AEntity is TD3Entity then
    Result := TD3Entity(AEntity).EntityNumber
  else
    Result := -1;
end;

class procedure TD3AIEnemyEvents.DeclareQueries(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('findEnemy', 'd', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LEnemy) then
        LThreads.ReturnEntity(EntityNumberOf(LEnemy.FindEnemy(AArgs[0].IntValue <> 0)))
      else
        LThreads.ReturnEntity(-1);
    end);
  AType.AddEvent(ARegistry.Define('findEnemyAI', 'd', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LEnemy) then
        LThreads.ReturnEntity(EntityNumberOf(LEnemy.FindEnemyAI(AArgs[0].IntValue <> 0)))
      else
        LThreads.ReturnEntity(-1);
    end);
  AType.AddEvent(ARegistry.Define('closestReachableEnemyOfEntity', 'E', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
      LTeamMate: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      LTeamMate := TD3AI(ATarget).EntityFromArg(AArgs[0]);
      // the original reads the type of the entity without checking it is there: nobody is not an actor either
      if not Assigned(LTeamMate) then
        LGame.Error(AnsiString(Format(SNotACharacter, [''])))
      else if not LTeamMate.IsActor then
        LGame.Error(AnsiString(Format(SNotACharacter, [string(LTeamMate.GetName)])));
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LEnemy) then
        LThreads.ReturnEntity(EntityNumberOf(LEnemy.ClosestReachableEnemyOf(LTeamMate)))
      else
        LThreads.ReturnEntity(-1);
    end);
  AType.AddEvent(ARegistry.Define('getEnemy', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LEnemy) then
        LThreads.ReturnEntity(EntityNumberOf(LEnemy.GetEnemy))
      else
        LThreads.ReturnEntity(-1);
    end);
  AType.AddEvent(ARegistry.Define('canSee', 'E', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
      LEntity: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      LEntity := TD3AI(ATarget).EntityFromArg(AArgs[0]);
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(Assigned(LEntity) and Assigned(LEnemy) and LEnemy.CanSee(LEntity, False)));
    end);
  AType.AddEvent(ARegistry.Define('canHitEnemyFromJoint', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := TD3AI(ATarget).CanHitEnemyFromJoint(AArgs[0].StringValue);
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('enemyPositionValid', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(Assigned(LEnemy) and LEnemy.EnemyPositionValid));
    end);
end;

class procedure TD3AIEnemyEvents.DeclarePositions(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('enemyRange', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LEnemy) then
        LThreads.ReturnFloat(LEnemy.EnemyRange)
      else
        LThreads.ReturnFloat(ID_INFINITY);
    end);
  AType.AddEvent(ARegistry.Define('enemyRange2D', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LEnemy) then
        LThreads.ReturnFloat(LEnemy.EnemyRange2D)
      else
        LThreads.ReturnFloat(ID_INFINITY);
    end);
  AType.AddEvent(ARegistry.Define('getEnemyPos', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
      LPosition: TIdVec3;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      LPosition.Zero;
      if Assigned(LEnemy) then
        LPosition := LEnemy.LastVisibleEnemyPos;
      if Assigned(LThreads) then
        LThreads.ReturnVector(LPosition);
    end);
  AType.AddEvent(ARegistry.Define('getEnemyEyePos', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEnemy: TD3AIEnemy;
      LPosition: TIdVec3;
    begin
      LThreads := LGame.GetScriptThreads;
      LEnemy := TD3AI(ATarget).Enemy;
      LPosition.Zero;
      if Assigned(LEnemy) then
        LPosition := LEnemy.LastVisibleEnemyPos + LEnemy.LastVisibleEnemyEyeOffset;
      if Assigned(LThreads) then
        LThreads.ReturnVector(LPosition);
    end);
end;

class procedure TD3AIEnemyEvents.DeclareActions(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('setEnemy', 'E'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEnemy: TD3AIEnemy;
      LEntity: TD3Entity;
    begin
      LEnemy := TD3AI(ATarget).Enemy;
      LEntity := TD3AI(ATarget).EntityFromArg(AArgs[0]);
      if not Assigned(LEnemy) then
        Exit;
      if not Assigned(LEntity) then
        LEnemy.ClearEnemy
      else if not ((LEntity is TD3Actor) or (LEntity is TD3Player)) then
        LGame.Error(AnsiString(Format(SNotAnActor, [string(LEntity.GetName)])))
      else
        LEnemy.SetEnemy(LEntity);
    end);
  AType.AddEvent(ARegistry.Define('clearEnemy'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Enemy) then
        TD3AI(ATarget).Enemy.ClearEnemy;
    end);
  AType.AddEvent(ARegistry.Define('faceEnemy'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Enemy) then
        TD3AI(ATarget).Enemy.FaceEnemy;
    end);
  AType.AddEvent(ARegistry.Define('lookAtEnemy', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Enemy) then
        TD3AI(ATarget).Enemy.LookAtEnemy(AArgs[0].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('lookAt', 'Ef'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Enemy) then
        TD3AI(ATarget).Enemy.LookAt(TD3AI(ATarget).EntityFromArg(AArgs[0]), AArgs[1].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('canReachEntity', 'E', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := Assigned(TD3AI(ATarget).Enemy) and
        TD3AI(ATarget).Enemy.CanReachEntity(TD3AI(ATarget).EntityFromArg(AArgs[0]));
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('ignoreDamage'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).TakeDamage := False;
    end);
  AType.AddEvent(ARegistry.Define('allowDamage'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).TakeDamage := True;
    end);
end;

end.
