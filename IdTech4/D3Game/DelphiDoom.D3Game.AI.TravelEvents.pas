{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idAI on the travel   }
{  distances                                                                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp                         }
{  (Event_TravelDistanceToPoint, Event_TravelDistanceToEntity,                 }
{  Event_TravelDistanceBetweenPoints, Event_TravelDistanceBetweenEntities,     }
{  Event_TestAnimMove, Event_TestAnimMoveTowardEnemy).                         }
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
unit DelphiDoom.D3Game.AI.TravelEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.AI;

type
  /// <summary>
  ///   The events of <c>idAI</c> that measure a way through the navigation (<c>idAI::TravelDistance</c>, in
  ///   TD3AIMovement): <c>travelDistanceToPoint</c>, <c>travelDistanceToEntity</c>,
  ///   <c>travelDistanceBetweenPoints</c> and <c>travelDistanceBetweenEntities</c>; the sentries of the scripts wait
  ///   for the player with them. A null entity is an error of the game (the original asserts and dereferences it).
  ///   Then <c>testAnimMove</c> (idAI::Event_TestAnimMove): whether the move of an animation of the legs, turned to
  ///   the ideal yaw, goes a second along the navigation without a block, a ledge or an obstacle; and
  ///   <c>testAnimMoveTowardEnemy</c>, the same turned to the enemy (false without one).
  /// </summary>
  TD3AITravelEvents = class sealed
  strict private
    class function OriginOf(const AAI: TD3AI; const AArg: TDoomScriptEventArg;
      const AEvent: TDoomScriptEventDef): TIdVec3; static;
    class function TestAnimMove(const AAI: TD3AI; const AAnimName: AnsiString; const AYaw: Single): Boolean; static;
    class function TestAnimMoveTowardEnemy(const AAI: TD3AI; const AAnimName: AnsiString): Boolean; static;
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Models.Anim.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity;

const
  SNullEntity = '%s: no entity for the travel distance';

class function TD3AITravelEvents.OriginOf(const AAI: TD3AI; const AArg: TDoomScriptEventArg;
  const AEvent: TDoomScriptEventDef): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := AAI.EntityFromArg(AArg);
  if not Assigned(LEntity) then
    raise ED3GameException.CreateFmt(SNullEntity, [string(AEvent.Name)]);
  Result := LEntity.GetPhysics.GetOrigin;
end;

class procedure TD3AITravelEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('travelDistanceToPoint', 'v', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LAI: TD3AI;
    begin
      LThreads := LGame.GetScriptThreads;
      LAI := TD3AI(ATarget);
      if Assigned(LThreads) then
        LThreads.ReturnFloat(LAI.Movement.TravelDistance(LAI.GetPhysics.GetOrigin, AArgs[0].VectorValue));
    end);
  AType.AddEvent(ARegistry.Define('travelDistanceToEntity', 'e', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LAI: TD3AI;
    begin
      LThreads := LGame.GetScriptThreads;
      LAI := TD3AI(ATarget);
      if Assigned(LThreads) then
        LThreads.ReturnFloat(LAI.Movement.TravelDistance(LAI.GetPhysics.GetOrigin, OriginOf(LAI, AArgs[0], AEvent)));
    end);
  AType.AddEvent(ARegistry.Define('travelDistanceBetweenPoints', 'vv', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3AI(ATarget).Movement.TravelDistance(AArgs[0].VectorValue, AArgs[1].VectorValue));
    end);
  AType.AddEvent(ARegistry.Define('travelDistanceBetweenEntities', 'ee', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LAI: TD3AI;
    begin
      LThreads := LGame.GetScriptThreads;
      LAI := TD3AI(ATarget);
      if Assigned(LThreads) then
        LThreads.ReturnFloat(LAI.Movement.TravelDistance(OriginOf(LAI, AArgs[0], AEvent),
          OriginOf(LAI, AArgs[1], AEvent)));
    end);
  AType.AddEvent(ARegistry.Define('testAnimMove', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TestAnimMove(TD3AI(ATarget), AArgs[0].StringValue,
          TD3AI(ATarget).Turning.IdealYaw)));
    end);
  AType.AddEvent(ARegistry.Define('testAnimMoveTowardEnemy', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TestAnimMoveTowardEnemy(TD3AI(ATarget), AArgs[0].StringValue)));
    end);
end;

class function TD3AITravelEvents.TestAnimMoveTowardEnemy(const AAI: TD3AI; const AAnimName: AnsiString): Boolean;
var
  LEnemy: TD3Entity;
begin
  LEnemy := AAI.EnemyOf;
  Result := Assigned(LEnemy) and
    TestAnimMove(AAI, AAnimName, (LEnemy.GetPhysics.GetOrigin - AAI.GetPhysics.GetOrigin).ToYaw);
end;

class function TD3AITravelEvents.TestAnimMove(const AAI: TD3AI; const AAnimName: AnsiString;
  const AYaw: Single): Boolean;
var
  LAnim: Integer;
  LMove: TIdVec3;
begin
  // a missing animation is a DWarning of the original, printed only in developer mode
  LAnim := AAI.Anims.GetAnim(ANIMCHANNEL_LEGS, AAnimName);
  if (LAnim = 0) or not Assigned(AAI.Animator) then
    Exit(False);
  LMove := AAI.Animator.TotalMovementDelta(LAnim) *
    TIdRotationConversions.AnglesToMat(TIdAngles.Create(0.0, AYaw, 0.0));
  Result := AAI.Movement.PredictMove(AAI.GetPhysics.GetOrigin, LMove);
end;

end.
