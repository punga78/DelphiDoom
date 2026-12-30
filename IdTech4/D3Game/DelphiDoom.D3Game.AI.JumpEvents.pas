{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of an AI that leaps            }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp                         }
{  (idAI::Event_PredictEnemyPos, idAI::Event_GetJumpVelocity).                 }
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
unit DelphiDoom.D3Game.AI.JumpEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.AI;

type
  /// <summary>
  ///   The events with which the scripts of the monsters prepare a leap (the imp: <c>predictEnemyPos</c>, then
  ///   <c>getJumpVelocity</c>); the script leaps with the <c>setLinearVelocity</c> of idEntity
  /// </summary>
  TD3AIJumpEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idAI::Event_PredictEnemyPos: where the enemy will be after the seconds if it goes on as now; the origin of
    ///   the AI without an enemy
    /// </summary>
    class function PredictEnemyPos(const AAI: TD3AI; const ASeconds: Single): TIdVec3; static;
    /// <summary>
    ///   idAI::Event_GetJumpVelocity: the velocity of a leap to the position (16 units short of it) with nothing in
    ///   the way but the enemy; zero without an enemy or such a leap. A speed not above zero is an error
    /// </summary>
    class function GetJumpVelocity(const AAI: TD3AI; const AGame: TD3GameLocal; const APosition: TIdVec3;
      const ASpeed, AMaxHeight: Single): TIdVec3; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Physics.Monster, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.ShotWorld,
  DelphiDoom.D3Game.AI.Trajectory;

const
  SInvalidSpeed = 'Invalid speed.  speed must be > 0.';

  MASK_MONSTERSOLID = CONTENTS_SOLID or CONTENTS_MONSTERCLIP or CONTENTS_BODY;
  // the leap ends this short of the position
  JUMP_SHORT_DISTANCE: Single = 16;
  D3_SEC2MS = 1000;

class procedure TD3AIJumpEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('predictEnemyPos', 'f', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnVector(PredictEnemyPos(TD3AI(ATarget), AArgs[0].FloatValue));
    end);
  AType.AddEvent(ARegistry.Define('getJumpVelocity', 'vff', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnVector(GetJumpVelocity(TD3AI(ATarget), LGame, AArgs[0].VectorValue, AArgs[1].FloatValue,
          AArgs[2].FloatValue));
    end);
end;

class function TD3AIJumpEvents.PredictEnemyPos(const AAI: TD3AI; const ASeconds: Single): TIdVec3;
var
  LEnemy: TD3Entity;
  LMoving: ID3LinearVelocity;
  LVelocity: TIdVec3;
begin
  LEnemy := AAI.EnemyOf;
  if not Assigned(LEnemy) then
    Exit(AAI.GetPhysics.GetOrigin);
  LVelocity.Zero;
  if Supports(LEnemy.GetPhysics, ID3LinearVelocity, LMoving) then
    LVelocity := LMoving.GetLinearVelocity;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  Result := AAI.Movement.PredictPosition(LEnemy, AAI.Enemy.LastVisibleEnemyPos, LVelocity,
    Round(ASeconds * D3_SEC2MS));
end;

class function TD3AIJumpEvents.GetJumpVelocity(const AAI: TD3AI; const AGame: TD3GameLocal;
  const APosition: TIdVec3; const ASpeed, AMaxHeight: Single): TIdVec3;
var
  LEnemy: TD3Entity;
  LPhysics: TObject;
  LBody: TD3PhysicsMonster;
  LWorld: ID3ShotWorld;
  LStart, LEnd, LDirection: TIdVec3;
begin
  Result.Zero;
  LEnemy := AAI.EnemyOf;
  if not Assigned(LEnemy) then
    Exit;
  if ASpeed <= 0 then
    AGame.Error(SInvalidSpeed);
  // without a clip of the game an AI has the static physics: nothing leaps
  LPhysics := AAI.GetPhysics as TObject;
  if not (LPhysics is TD3PhysicsMonster) then
    Exit;
  LBody := TD3PhysicsMonster(LPhysics);

  LStart := LBody.GetOrigin;
  LEnd := APosition;
  LDirection := LEnd - LStart;
  if LDirection.Normalize > JUMP_SHORT_DISTANCE then
    LEnd := LEnd - LDirection * JUMP_SHORT_DISTANCE;

  LWorld := TD3GameShotWorld.Create(AGame, AGame);
  if TD3AITrajectory.PredictTrajectory(LWorld, LStart, LEnd, ASpeed, LBody.GetGravity, LBody.GetClipModel,
    LBody.GetClipModel.Bounds, MASK_MONSTERSOLID, AMaxHeight, AAI, LWorld.DescribeTarget(LEnemy).AbsBounds, LEnemy,
    LDirection) then
    Result := LDirection * ASpeed;
end;

end.
