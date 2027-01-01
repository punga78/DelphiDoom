{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPhantomObjects                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idPhantomObjects).     }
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
unit DelphiDoom.D3Game.PhantomObjects;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idPhantomObjects (<c>func_phantom_objects</c>): when activated its targets, one after the other within
  ///   <c>time</c> seconds, shake for <c>shake_time</c> and fly at the actor that activated it (else the player) with
  ///   <c>speed</c>; with <c>end_time</c> they are thrown again every <c>min_wait</c> to <c>max_wait</c> seconds until
  ///   it ends. A second activation stops it.
  ///   <para>Differences: a target that has no rigid body is counted but not moved (the static physics of the original
  ///   has no velocity either; an articulated figure would fly); the frame that finds the actor gone ends there (the
  ///   original goes on with a null pointer); a <c>shake_time</c> of 0 gives no angular velocity at the very time of
  ///   the throw (the original divides 0 by 0).</para>
  /// </summary>
  TD3PhantomObjects = class(TD3Entity)
  strict private
    FEndTime: Integer;
    FThrowTime: Single;
    FShakeTime: Single;
    FShakeAngles: TIdVec3;
    FSpeed: Single;
    FMinWait: Integer;
    FMaxWait: Integer;
    FTarget: TD3EntityPtr;
    FTargetTimes: TArray<Integer>;
    FLastTargetPositions: TArray<TIdVec3>;
    procedure SpawnObjects;
    procedure EventActivate(const AActivator: TD3Entity);
    procedure UpdateObject(const AIndex: Integer; const AObject, ATarget: TD3Entity; const AToPosition: TIdVec3);
    procedure ThrowObject(const AIndex: Integer; const AObject, ATarget: TD3Entity;
      const ABody: TD3PhysicsRigidBody);
    procedure ShakeObject(const ABody: TD3PhysicsRigidBody; const ATimeLeft: Single);
  public
    /// <summary>idPhantomObjects::Spawn: hidden and not solid</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idPhantomObjects::Think</summary>
    procedure Think; override;
    /// <summary>idPhantomObjects::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idPhantomObjects::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idPhantomObjects</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>The time each target is thrown at; 0 for one that is not thrown any more</summary>
    property TargetTimes: TArray<Integer> read FTargetTimes;
  end;

implementation

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Actor.Eyes,
  DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.ShotWorld,
  DelphiDoom.D3Game.AI.Trajectory;

const
  SPhantomObjectsClass = 'idPhantomObjects';
  SInvalidCount = 'idPhantomObjects::Restore: invalid number of objects';
  D3_SEC2MS: Single = 1000;
  // MASK_OPAQUE of Game_local.h
  MASK_OPAQUE = CONTENTS_OPAQUE;
  MAX_TRAJECTORY_HEIGHT = 256.0;
  // seconds of damage of a thrown idMoveable
  DAMAGE_DURATION = 2.5;

class procedure TD3PhantomObjects.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SPhantomObjectsClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3PhantomObjects.Create(LGame, LGame);
    end, TD3PhantomObjects.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3PhantomObjects(ATarget).EventActivate(TD3PhantomObjects(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3PhantomObjects.SpawnClass(const AInstance: TD3Class);
begin
  TD3PhantomObjects(AInstance).SpawnObjects;
end;

procedure TD3PhantomObjects.SpawnObjects;
begin
  FThrowTime := SpawnArgs.GetFloat('time', '5');
  FSpeed := SpawnArgs.GetFloat('speed', '1200');
  FShakeTime := SpawnArgs.GetFloat('shake_time', '1');
  FThrowTime := FThrowTime - FShakeTime;
  if FThrowTime < 0 then
    FThrowTime := 0;
  FMinWait := Round(SpawnArgs.GetFloat('min_wait', '1') * D3_SEC2MS);
  FMaxWait := Round(SpawnArgs.GetFloat('max_wait', '3') * D3_SEC2MS);
  FShakeAngles := SpawnArgs.GetVector('shake_ang', '65 65 65');
  Hide;
  GetPhysics.SetContents(0);
end;

procedure TD3PhantomObjects.EventActivate(const AActivator: TD3Entity);
var
  LTarget: TD3Entity;
  LIndex: Integer;
  LTime, LFraction, LScale: Single;
  LToPosition: TIdVec3;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
  begin
    BecomeInactive(D3_TH_THINK);
    Exit;
  end;

  RemoveNullTargets;
  if NumTargets = 0 then
    Exit;

  if AActivator is TD3Actor then
    LTarget := AActivator
  else
    LTarget := Game.GetLocalPlayer;
  if not Assigned(LTarget) then
    Exit;
  FTarget := TD3EntityPtr.Make(Game, LTarget);

  FEndTime := Game.GetTime + Round(SpawnArgs.GetFloat('end_time', '0') * D3_SEC2MS);

  SetLength(FTargetTimes, NumTargets);
  SetLength(FLastTargetPositions, NumTargets);
  LToPosition := TD3ActorEyes.EyePosition(LTarget);

  // calculate the relative times of all the objects
  LTime := 0;
  for LIndex := 0 to High(FTargetTimes) do
  begin
    FTargetTimes[LIndex] := Round(LTime * D3_SEC2MS);
    FLastTargetPositions[LIndex] := LToPosition;
    LFraction := 1.0 - LIndex / Length(FTargetTimes);
    LTime := LTime + (Game.RandomFloat + 1.0) * 0.5 * LFraction + 0.1;
  end;

  // scale up the times to fit within the time of the throws
  LScale := FThrowTime / LTime;
  for LIndex := 0 to High(FTargetTimes) do
    FTargetTimes[LIndex] := Trunc(Game.GetTime + Round(FShakeTime * D3_SEC2MS) + FTargetTimes[LIndex] * LScale);

  BecomeActive(D3_TH_THINK);
end;

procedure TD3PhantomObjects.Think;
var
  LTarget, LObject: TD3Entity;
  LIndex, LCount: Integer;
  LToPosition: TIdVec3;
begin
  // if we are completely closed off from the player, don't do anything at all
  if CheckDormant then
    Exit;

  if (ThinkFlags and D3_TH_THINK) = 0 then
  begin
    BecomeInactive(ThinkFlags and not D3_TH_THINK);
    Exit;
  end;

  LTarget := FTarget.GetEntity(Game);
  // end_time is never 0 once activated: it is the time of the activation plus the key
  if not Assigned(LTarget) or (LTarget.Health <= 0) or ((FEndTime <> 0) and (Game.GetTime > FEndTime)) or
    Game.IsInCinematic then
    BecomeInactive(D3_TH_THINK);
  if not Assigned(LTarget) then
    Exit;
  LToPosition := TD3ActorEyes.EyePosition(LTarget);

  LCount := 0;
  for LIndex := 0 to NumTargets - 1 do
  begin
    LObject := GetTarget(LIndex);
    // don't throw hidden objects, nor those already thrown
    if not Assigned(LObject) or LObject.IsHidden or (FTargetTimes[LIndex] = 0) then
      Continue;
    Inc(LCount);
    UpdateObject(LIndex, LObject, LTarget, LToPosition);
  end;

  if LCount = 0 then
    BecomeInactive(D3_TH_THINK);
end;

procedure TD3PhantomObjects.UpdateObject(const AIndex: Integer; const AObject, ATarget: TD3Entity;
  const AToPosition: TIdVec3);
var
  LTimeLeft: Single;
  LPhysics: TObject;
  LWorld: ID3ShotWorld;
  LTrace: TD3ShotTrace;
begin
  LTimeLeft := (FTargetTimes[AIndex] - Game.GetTime) * D3_MS2SEC;
  if LTimeLeft > FShakeTime then
    Exit;

  LWorld := TD3GameShotWorld.Create(Game, World);
  LTrace := LWorld.Translation(AObject.GetPhysics.GetOrigin, AToPosition, nil, TIdMat3.Identity, MASK_OPAQUE,
    AObject);
  if (LTrace.Fraction >= 1) or (LTrace.Entity = ATarget) then
    FLastTargetPositions[AIndex] := AToPosition;

  LPhysics := AObject.GetPhysics as TObject;
  if LPhysics is TD3PhysicsRigidBody then
  begin
    if LTimeLeft < 0 then
      ThrowObject(AIndex, AObject, ATarget, TD3PhysicsRigidBody(LPhysics))
    else
      ShakeObject(TD3PhysicsRigidBody(LPhysics), LTimeLeft);
  end;
end;

procedure TD3PhantomObjects.ThrowObject(const AIndex: Integer; const AObject, ATarget: TD3Entity;
  const ABody: TD3PhysicsRigidBody);
var
  LWorld: ID3ShotWorld;
  LVelocity: TIdVec3;
begin
  LWorld := TD3GameShotWorld.Create(Game, World);
  // the direction is the answer also when there is no free trajectory
  TD3AITrajectory.PredictTrajectory(LWorld, ABody.GetOrigin, FLastTargetPositions[AIndex], FSpeed, ABody.GetGravity,
    ABody.GetClipModel, ABody.GetClipModel.Bounds, ABody.GetClipMask, MAX_TRAJECTORY_HEIGHT, AObject,
    LWorld.DescribeTarget(ATarget).AbsBounds, ATarget, LVelocity);
  ABody.SetLinearVelocity(LVelocity * FSpeed);

  if FEndTime = 0 then
    FTargetTimes[AIndex] := 0
  else
    FTargetTimes[AIndex] := Game.GetTime + Game.RandomInt(FMaxWait - FMinWait) + FMinWait;

  if AObject is TD3Moveable then
    TD3Moveable(AObject).EnableDamage(True, DAMAGE_DURATION);
end;

procedure TD3PhantomObjects.ShakeObject(const ABody: TD3PhysicsRigidBody; const ATimeLeft: Single);
var
  LAngular: TIdVec3;
begin
  // this is not the right way to set the angular velocity, but the effect is nice (the original keeps it)
  LAngular.X := Game.CRandomFloat * FShakeAngles.X;
  LAngular.Y := Game.CRandomFloat * FShakeAngles.Y;
  LAngular.Z := Game.CRandomFloat * FShakeAngles.Z;
  if FShakeTime <= 0 then
    Exit;
  ABody.SetAngularVelocity(LAngular * (1.0 - ATimeLeft / FShakeTime));
end;

class procedure TD3PhantomObjects.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LObjects: TD3PhantomObjects;
  LIndex: Integer;
begin
  LObjects := TD3PhantomObjects(AInstance);
  ASave.WriteInt(LObjects.FEndTime);
  ASave.WriteFloat(LObjects.FThrowTime);
  ASave.WriteFloat(LObjects.FShakeTime);
  ASave.WriteVec3(LObjects.FShakeAngles);
  ASave.WriteFloat(LObjects.FSpeed);
  ASave.WriteInt(LObjects.FMinWait);
  ASave.WriteInt(LObjects.FMaxWait);
  ASave.WriteInt(LObjects.FTarget.Value);
  ASave.WriteInt(Length(LObjects.FTargetTimes));
  for LIndex := 0 to High(LObjects.FTargetTimes) do
    ASave.WriteInt(LObjects.FTargetTimes[LIndex]);
  for LIndex := 0 to High(LObjects.FLastTargetPositions) do
    ASave.WriteVec3(LObjects.FLastTargetPositions[LIndex]);
end;

class procedure TD3PhantomObjects.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LObjects: TD3PhantomObjects;
  LIndex, LCount: Integer;
begin
  LObjects := TD3PhantomObjects(AInstance);
  LObjects.FEndTime := ARestore.ReadInt;
  LObjects.FThrowTime := ARestore.ReadFloat;
  LObjects.FShakeTime := ARestore.ReadFloat;
  LObjects.FShakeAngles := ARestore.ReadVec3;
  LObjects.FSpeed := ARestore.ReadFloat;
  LObjects.FMinWait := ARestore.ReadInt;
  LObjects.FMaxWait := ARestore.ReadInt;
  LObjects.FTarget := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(SInvalidCount);
  SetLength(LObjects.FTargetTimes, LCount);
  SetLength(LObjects.FLastTargetPositions, LCount);
  for LIndex := 0 to LCount - 1 do
    LObjects.FTargetTimes[LIndex] := ARestore.ReadInt;
  for LIndex := 0 to LCount - 1 do
    LObjects.FLastTargetPositions[LIndex] := ARestore.ReadVec3;
end;

end.
