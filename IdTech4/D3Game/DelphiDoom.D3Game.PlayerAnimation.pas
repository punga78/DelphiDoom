{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the animations and the script of idPlayer }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp and game\Actor.cpp, the part  }
{  of idPlayer that is an idActor: the animator of the model of the player     }
{  with its torso and legs channels, the three idAnimState, the script object  }
{  (object player of script\ai_player.script) with its thread and the AI_*     }
{  variables (LinkScriptVariables, the values of Init, UpdateConditions,       }
{  AdjustBodyAngles, the flags of Move), SetState, UpdateScript and            }
{  UpdateAnimState. A component of TD3Player, which is not an idActor here.   }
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
unit DelphiDoom.D3Game.PlayerAnimation;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.Models.Anim.Animator, DelphiDoom.Models.Anim.Blend.Types,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.Animation.Intf,
  DelphiDoom.D3Game.Actor.Anims, DelphiDoom.D3Game.Actor.Script, DelphiDoom.D3Game.PlayerBodyAngles,
  DelphiDoom.D3Game.PlayerAnimation.Types, DelphiDoom.D3Game.PlayerView.Types, DelphiDoom.D3Game.PlayerAnimation.Intf,
  DelphiDoom.D3Game.PlayerAnimationStates.Intf, DelphiDoom.D3Game.PlayerBodyModel.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>What the animations of the player ask to the game</summary>
  TD3PlayerAnimationLinks = record
    /// <summary>gameLocal.time</summary>
    Time: TFunc<Integer>;
    /// <summary>gameLocal.random.RandomInt( max ): the variants of the animations</summary>
    RandomInt: TFunc<Integer, Integer>;
    /// <summary>gameLocal.random.RandomFloat: the random start of the cycles</summary>
    RandomFloat: TFunc<Single>;
    /// <summary>gameLocal.Warning</summary>
    Warning: TProc<AnsiString>;
  end;

  /// <summary>
  ///   The part of idPlayer that is an idActor: an animator on the <c>model</c> of the player (model_sp_marine), the
  ///   states of the head (on the body: no head entity), the torso and the legs, the script object of the
  ///   <c>scriptobject</c> key with its thread, and the AI_* variables of LinkScriptVariables, written in the script
  ///   object only. A script error stops the animations of the player with a warning (the original drops the map).
  /// </summary>
  // stile-ok: S05 i collegamenti al gioco stanno nel record dichiarato sopra
  TD3PlayerAnimation = class(TInterfacedObject, ID3PlayerAnimation, ID3PlayerAnimationStates, ID3PlayerBodyModel)
  strict private
    FAnimation: ID3Animation;
    FScripts: ID3ActorScripts;
    FObjects: ID3ScriptObjects;
    FLinks: TD3PlayerAnimationLinks;
    FAnimator: TAnimator;
    FAnims: TD3ActorAnims;
    FScript: TD3ActorScript;
    FScriptThread: ID3ScriptThread;
    FBody: TD3PlayerBodyAngles;
    FEntityNumber: Integer;
    FName: AnsiString;
    FHipJoint: Integer;
    FActive: Boolean;
    FFailed: Boolean;
    FStaminaCVar: Single;
    FStaminaThreshold: Single;
    FStats: TD3PlayerAnimationStats;
    function AnimSource: TD3ActorAnimSource;
    function RandomFloatSource: TAnimRandomFloat;
    function FindAnim(const AName: AnsiString): Integer;
    function Now: Integer;
    procedure Warn(const AText: string);
    procedure Fail(const AText: string);
    procedure SetupBody(const ASpawnArgs: TIdDict);
    procedure InitScriptVariables;
    procedure ConstructScriptObject;
    procedure CheckFunction(const AName: AnsiString);
  public
    /// <summary>An animator with no model and no script; <c>Spawn</c> makes it active</summary>
    constructor Create(const AAnimation: ID3Animation; const AScripts: ID3ActorScripts;
      const AObjects: ID3ScriptObjects; const ALinks: TD3PlayerAnimationLinks);
    /// <summary>idActor::ShutdownThreads: the states, then the thread of the script; then the animator</summary>
    destructor Destroy; override;
    /// <summary>
    ///   The idActor part of idPlayer::Spawn and Init: the model, the bind pose, FinishSetup (the type of the script
    ///   object, its thread on <c>init</c>), SetupBody (the threads of the states), the AI_* values of Init, the
    ///   script object constructed again and its constructor run at once. False (and nothing active) without a
    ///   <c>model</c> declaration or a <c>scriptobject</c> key.
    /// </summary>
    function Spawn(const AEntityNumber: Integer; const AName: AnsiString; const ASpawnArgs: TIdDict): Boolean;
    /// <summary>idPlayer::AdjustBodyAngles: the turn flags, the axis of the hips and the pitch blends</summary>
    procedure AdjustBodyAngles(const AInput: TD3PlayerBodyInput);
    /// <summary>idPlayer::Teleport: the legs straight again, the old yaw the one of the view</summary>
    procedure ResetLegsYaw(const AViewYaw: Single);
    /// <summary>
    ///   The flags of idPlayer::Move: AI_CROUCH, AI_ONGROUND, AI_ONLADDER, AI_JUMP; frozen, all false but AI_ONGROUND,
    ///   which is <c>AFrozenOnGround</c>
    /// </summary>
    procedure UpdateMoveConditions(const AFrozen, AFrozenOnGround: Boolean; const AMotion: TD3PlayerMotion);
    /// <summary>idPlayer::UpdateConditions; the AI_ONGROUND of the input is read from the script object</summary>
    procedure UpdateConditions(const AInput: TD3PlayerConditionInput);
    /// <summary>idActor::UpdateScript: the state function of the script</summary>
    procedure UpdateScript;
    /// <summary>idActor::UpdateAnimState: the functions of the three states</summary>
    procedure UpdateAnimState;
    /// <summary>
    ///   idActor::SetState( name ), with UpdateScript when <c>AUpdate</c> (RaiseWeapon, LowerWeapon, ReloadWeapon,
    ///   EnterCinematic, ExitCinematic); nothing if the object has no such function
    /// </summary>
    procedure SetState(const AName: AnsiString; const AUpdate: Boolean);
    /// <summary>The script part of idPlayer::EnterCinematic: the state <c>EnterCinematic</c>, the flags reset</summary>
    procedure EnterCinematic(const ADead: Boolean);
    /// <summary>The script part of idPlayer::ExitCinematic: the state <c>ExitCinematic</c></summary>
    procedure ExitCinematic;
    /// <summary>An AI_* variable of the script object (idScriptBool::operator=)</summary>
    procedure SetFlag(const AName: AnsiString; const AValue: Boolean);
    /// <summary>The value of an AI_* variable</summary>
    function GetFlag(const AName: AnsiString): Boolean;
    /// <summary>idActor::animPrefix</summary>
    procedure SetAnimPrefix(const APrefix: AnsiString);
    /// <summary>idActor::SetAnimState: an error of the game if the function or the channel is unknown</summary>
    procedure SetAnimState(const AChannel: Integer; const AName: AnsiString; const ABlendFrames: Integer);
    /// <summary>The body of <c>playAnim</c> and <c>playCycle</c>: false if the animation is missing</summary>
    function PlayChannel(const AChannel: Integer; const AName: AnsiString; const ACycle: Boolean): Boolean;
    /// <summary>The body of <c>idleAnim</c>: false if the animation is missing</summary>
    function IdleChannel(const AChannel: Integer; const AName: AnsiString): Boolean;
    /// <summary>An error of the game if the channel is not head, torso or legs</summary>
    procedure CheckAnimGroup(const AChannel: Integer);
    /// <summary>
    ///   Active and failed, then for an active one the animator (TD3AnimatorSave), the states, the script and the body
    ///   angles. The counts of the summary are not saved.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of SaveTo; an error of the restore if the save is active and the spawn was not</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>The animator of the model of the player</summary>
    property Animator: TAnimator read FAnimator;
    /// <summary>The states of head, torso and legs</summary>
    property Anims: TD3ActorAnims read FAnims;
    /// <summary>The body angles of AdjustBodyAngles</summary>
    property Body: TD3PlayerBodyAngles read FBody;
    /// <summary><c>Spawn</c> has given a model and a script object</summary>
    property Active: Boolean read FActive;
    /// <summary>A script error has stopped the animations</summary>
    property Failed: Boolean read FFailed;
    /// <summary>The counts of the states and of the animations</summary>
    property Stats: TD3PlayerAnimationStats read FStats;
    /// <summary>The state function of the script; empty before the first one</summary>
    function ScriptState: AnsiString;
    /// <inheritdoc/>
    function GetAllowPain: Boolean;
    /// <inheritdoc/>
    function GetAnimPrefix: AnsiString;
    /// <inheritdoc/>
    function HasAnim(const AName: AnsiString): Boolean;
    /// <inheritdoc/>
    procedure ClearWaitState;
    /// <inheritdoc/>
    procedure ClearAllJoints;
    /// <summary>The animator, once <c>Spawn</c> has given a model (ID3PlayerBodyModel); nil before</summary>
    function GetBodyAnimator: TAnimator;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.DoomScript.Types, DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AnimState, DelphiDoom.D3Game.PlayerConditions,
  DelphiDoom.D3Game.AnimatorSave;

const
  SScriptObjectMissing = 'Script object ''%s'' not found on entity ''%s''.';
  SMissingConstructor = 'Missing constructor on ''%s'' for entity ''%s''';
  SMissingFunction = 'Can''t find function ''%s'' in object ''%s''';
  SUnknownAnimGroup = 'idActor: Unknown anim group';
  SHipsNotFound = 'Joint ''%s'' not found for ''bone_hips'' on ''%s''';
  SScriptStopped = 'the player script of ''%s'' is stopped by an error: %s';
  SLockup = 'idActor::UpdateScript: exited loop to prevent lockup';
  SPoseAnim = 'ik_pose';
  SIdleAnim = 'idle';
  SBlinkAnim = 'blink';
  SSaveActive: AnsiString = 'idPlayer::Restore: the animations of the player are not the ones of the save';

constructor TD3PlayerAnimation.Create(const AAnimation: ID3Animation; const AScripts: ID3ActorScripts;
  const AObjects: ID3ScriptObjects; const ALinks: TD3PlayerAnimationLinks);
begin
  inherited Create;
  if not Assigned(AAnimation) then
    raise EArgumentNilException.Create('AAnimation');
  if not Assigned(AScripts) then
    raise EArgumentNilException.Create('AScripts');
  if not Assigned(AObjects) then
    raise EArgumentNilException.Create('AObjects');
  FAnimation := AAnimation;
  FScripts := AScripts;
  FObjects := AObjects;
  FLinks := ALinks;
  FHipJoint := D3_INVALID_JOINT;
  FAnimator := TAnimator.Create(FAnimation.GetLog, RandomFloatSource());
  FAnims := TD3ActorAnims.Create(AnimSource);
  FScript := TD3ActorScript.Create;
  FBody := TD3PlayerBodyAngles.Create;
end;

destructor TD3PlayerAnimation.Destroy;
begin
  // idActor::ShutdownThreads: the animation states, then the script
  FreeAndNil(FAnims);
  if Assigned(FScript) then
    FScript.Shutdown;
  FreeAndNil(FScript);
  FScriptThread := nil;
  FreeAndNil(FBody);
  FreeAndNil(FAnimator);
  inherited Destroy;
end;

function TD3PlayerAnimation.Now: Integer;
begin
  Result := 0;
  if Assigned(FLinks.Time) then
    Result := FLinks.Time();
end;

procedure TD3PlayerAnimation.Warn(const AText: string);
begin
  if Assigned(FLinks.Warning) then
    FLinks.Warning(AnsiString(AText));
end;

function TD3PlayerAnimation.RandomFloatSource: TAnimRandomFloat;
var
  LRandom: TFunc<Single>;
begin
  Result := nil;
  LRandom := FLinks.RandomFloat;
  if Assigned(LRandom) then
    Result :=
      function: Single
      begin
        Result := LRandom();
      end;
end;

function TD3PlayerAnimation.FindAnim(const AName: AnsiString): Integer;
var
  LLinks: TD3PlayerAnimationLinks;
begin
  LLinks := FLinks;
  Result := FAnimator.GetAnim(AName,
    function(const AMax: Integer): Integer
    begin
      if Assigned(LLinks.RandomInt) then
        Result := LLinks.RandomInt(AMax)
      else
        Result := 0;
    end);
end;

function TD3PlayerAnimation.AnimSource: TD3ActorAnimSource;
var
  LSelf: TD3PlayerAnimation;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result.Body :=
    function: TAnimator
    begin
      Result := LSelf.FAnimator;
    end;
  // the head of player_doommarine (def_head) is not spawned: the head channel is the one of the body
  Result.Head :=
    function: TAnimator
    begin
      Result := nil;
    end;
  Result.FindBodyAnim :=
    function(AName: AnsiString): Integer
    begin
      Result := LSelf.FindAnim(AName);
    end;
  Result.FindHeadAnim :=
    function(AName: AnsiString): Integer
    begin
      Result := 0;
    end;
  Result.Time :=
    function: Integer
    begin
      Result := LSelf.Now;
    end;
end;

function TD3PlayerAnimation.Spawn(const AEntityNumber: Integer; const AName: AnsiString;
  const ASpawnArgs: TIdDict): Boolean;
var
  LModel, LType, LHips: AnsiString;
begin
  Result := False;
  FEntityNumber := AEntityNumber;
  FName := AName;
  LModel := ASpawnArgs.GetString('model');
  if not ((Length(LModel) > 0) and FAnimator.SetModelDef(FAnimation.FindModelDef(LModel))) then
    Exit;
  if not (ASpawnArgs.GetString('scriptobject', '', LType) and (Length(LType) > 0)) then
    Exit;
  FStaminaCVar := ASpawnArgs.GetFloat('pm_stamina', '24');
  FStaminaThreshold := ASpawnArgs.GetFloat('pm_staminathreshold', '45');

  // idActor::Spawn: the parts bind in the pose of the IK (no parts here), then the bind anim is cleared
  FAnimator.ClearAllAnims(Now, 0);
  FAnimator.SetFrame(ANIMCHANNEL_ALL, FindAnim(SPoseAnim), 0, 0, 0);
  FAnimator.ClearAllAnims(Now, 0);
  // set up blinking: no head, the blink of the body (model_sp_marine has none: CheckBlink never blinks)
  FindAnim(SBlinkAnim);

  // idActor::FinishSetup
  if not FObjects.SetType(FEntityNumber, LType) then
    raise ED3GameException.CreateFmt(SScriptObjectMissing, [string(LType), string(FName)]);
  FScriptThread := FScripts.CreateThread(FName);
  ConstructScriptObject;
  SetupBody(ASpawnArgs);

  // idPlayer::Spawn
  FAnimator.SetRemoveOriginOffset(True);
  LHips := ASpawnArgs.GetString('bone_hips', '');
  FHipJoint := FAnimator.GetJointHandle(LHips);
  if FHipJoint = D3_INVALID_JOINT then
    // an error in the original
    Warn(Format(SHipsNotFound, [string(LHips), string(FName)]));
  FActive := True;
  // idPlayer::Init: the script variables, the script object again, its constructor at once
  InitScriptVariables;
  ConstructScriptObject;
  try
    FScriptThread.Execute;
  except
    on LError: EDoomScriptError do
      Fail(LError.Message);
    on LError: ED3GameException do
      Fail(LError.Message);
  end;
  Result := True;
end;

procedure TD3PlayerAnimation.ConstructScriptObject;
begin
  if not FScripts.HasFunction(FEntityNumber, 'init') then
    raise ED3GameException.CreateFmt(SMissingConstructor, [string(FScripts.GetTypeName(FEntityNumber)),
      string(FName)]);
  // init the script object's data; just set the current function on the script
  FScripts.ClearObject(FEntityNumber);
  FScript.Construct(FEntityNumber, FScriptThread);
end;

procedure TD3PlayerAnimation.SetupBody(const ASpawnArgs: TIdDict);
var
  LEyeHeight: AnsiString;
  LSource: TD3ActorAnimSource;
begin
  FAnimator.ClearAllAnims(Now, 0);
  FAnimator.ClearAllJoints;
  // without the key the original bases the eyes on the idle animation: the search draws a number of the game
  if not ASpawnArgs.GetString('eye_height', '', LEyeHeight) then
    FindAnim(SIdleAnim);
  LSource := AnimSource;
  FAnims.Head.Init(FEntityNumber, ANIMCHANNEL_HEAD, LSource.Body, LSource.Time, FScripts.CreateThread(''));
  FAnims.WaitState := '';
  FAnims.Torso.Init(FEntityNumber, ANIMCHANNEL_TORSO, LSource.Body, LSource.Time, FScripts.CreateThread(''));
  FAnims.Legs.Init(FEntityNumber, ANIMCHANNEL_LEGS, LSource.Body, LSource.Time, FScripts.CreateThread(''));
end;

procedure TD3PlayerAnimation.InitScriptVariables;
const
  FALSE_AT_INIT: array[0..17] of AnsiString = (SPlayerForward, SPlayerBackward, SPlayerStrafeLeft,
    SPlayerStrafeRight, SPlayerAttackHeld, SPlayerWeaponFired, SPlayerJump, SPlayerDead, SPlayerCrouch,
    SPlayerOnLadder, SPlayerHardLanding, SPlayerSoftLanding, SPlayerRun, SPlayerPain, SPlayerReload,
    SPlayerTeleport, SPlayerTurnLeft, SPlayerTurnRight);
var
  LName: AnsiString;
begin
  // ConstructScriptObject clears them right after, as in the original (AI_ONGROUND too)
  for LName in FALSE_AT_INIT do
    SetFlag(LName, False);
  SetFlag(SPlayerOnGround, True);
end;

procedure TD3PlayerAnimation.Fail(const AText: string);
begin
  FFailed := True;
  Warn(Format(SScriptStopped, [string(FName), Trim(AText)]));
  FScript.Stop;
  FAnims.Head.Disable;
  FAnims.Torso.Disable;
  FAnims.Legs.Disable;
end;

procedure TD3PlayerAnimation.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteBool(FActive);
  ASave.WriteBool(FFailed);
  if not FActive then
    Exit;
  TD3AnimatorSave.SaveTo(FAnimator, ASave);
  FAnims.SaveTo(ASave);
  FScript.SaveTo(ASave);
  FBody.SaveTo(ASave);
end;

procedure TD3PlayerAnimation.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if ARestore.ReadBool <> FActive then
    ARestore.Error(SSaveActive);
  FFailed := ARestore.ReadBool;
  if not FActive then
    Exit;
  TD3AnimatorSave.RestoreFrom(FAnimator, ARestore);
  FAnims.RestoreFrom(ARestore);
  FScript.RestoreFrom(ARestore);
  FBody.RestoreFrom(ARestore);
end;

procedure TD3PlayerAnimation.SetFlag(const AName: AnsiString; const AValue: Boolean);
begin
  if FActive then
    FScripts.SetBoolean(FEntityNumber, AName, AValue);
end;

function TD3PlayerAnimation.GetFlag(const AName: AnsiString): Boolean;
begin
  Result := FActive and FScripts.GetBoolean(FEntityNumber, AName);
end;

procedure TD3PlayerAnimation.ResetLegsYaw(const AViewYaw: Single);
begin
  // the angles are members of idPlayer: they change also when the script is not active
  FBody.ResetLegsYaw(AViewYaw);
end;

procedure TD3PlayerAnimation.AdjustBodyAngles(const AInput: TD3PlayerBodyInput);
var
  LPose: TD3PlayerBodyPose;
  LChannel: Integer;
begin
  if not FActive then
    Exit;
  LPose := FBody.Adjust(AInput);
  if not LPose.Adjusted then
    Exit;
  SetFlag(SPlayerTurnLeft, LPose.TurnLeft);
  SetFlag(SPlayerTurnRight, LPose.TurnRight);
  if LPose.TurnLeft or LPose.TurnRight then
    Inc(FStats.Turns);
  if FHipJoint <> D3_INVALID_JOINT then
    FAnimator.SetJointAxis(FHipJoint, jmWorld,
      TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, LPose.LegsYaw, 0)));
  for LChannel in [ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS] do
  begin
    FAnimator.CurrentAnim(LChannel).SetSyncedAnimWeight(0, LPose.DownBlend);
    FAnimator.CurrentAnim(LChannel).SetSyncedAnimWeight(1, LPose.ForwardBlend);
    FAnimator.CurrentAnim(LChannel).SetSyncedAnimWeight(2, LPose.UpBlend);
  end;
end;

procedure TD3PlayerAnimation.UpdateMoveConditions(const AFrozen, AFrozenOnGround: Boolean;
  const AMotion: TD3PlayerMotion);
begin
  if not FActive then
    Exit;
  if AFrozen then
  begin
    // cinematic or influence of level 2 (noclip is not ported)
    SetFlag(SPlayerCrouch, False);
    SetFlag(SPlayerOnGround, AFrozenOnGround);
    SetFlag(SPlayerOnLadder, False);
    SetFlag(SPlayerJump, False);
    Exit;
  end;
  SetFlag(SPlayerCrouch, AMotion.IsCrouching);
  SetFlag(SPlayerOnGround, AMotion.HasGroundContacts);
  SetFlag(SPlayerOnLadder, AMotion.OnLadder);
  SetFlag(SPlayerJump, AMotion.HasJumped);
end;

procedure TD3PlayerAnimation.UpdateConditions(const AInput: TD3PlayerConditionInput);
var
  LInput: TD3PlayerConditionInput;
  LConditions: TD3PlayerConditions;
begin
  if not FActive then
    Exit;
  LInput := AInput;
  LInput.OnGround := GetFlag(SPlayerOnGround);
  LInput.StaminaCVar := FStaminaCVar;
  LInput.StaminaThreshold := FStaminaThreshold;
  LConditions := TD3PlayerConditionRules.Evaluate(LInput);
  SetFlag(SPlayerForward, LConditions.Forward);
  SetFlag(SPlayerBackward, LConditions.Backward);
  SetFlag(SPlayerStrafeLeft, LConditions.StrafeLeft);
  SetFlag(SPlayerStrafeRight, LConditions.StrafeRight);
  SetFlag(SPlayerRun, LConditions.Run);
  SetFlag(SPlayerDead, LConditions.Dead);
end;

procedure TD3PlayerAnimation.UpdateScript;
begin
  if (not FActive) or FFailed then
    Exit;
  try
    if not FScript.Update then
      FScript.Warning(SLockup);
  except
    on LError: EDoomScriptError do
      Fail(LError.Message);
    on LError: ED3GameException do
      Fail(LError.Message);
  end;
end;

procedure TD3PlayerAnimation.UpdateAnimState;
begin
  if (not FActive) or FFailed then
    Exit;
  try
    FAnims.UpdateStates;
  except
    on LError: EDoomScriptError do
      Fail(LError.Message);
    on LError: ED3GameException do
      Fail(LError.Message);
  end;
end;

procedure TD3PlayerAnimation.SetState(const AName: AnsiString; const AUpdate: Boolean);
begin
  if (not FActive) or FFailed or not FScripts.HasFunction(FEntityNumber, AName) then
    Exit;
  FScript.SetState(AName);
  if AUpdate then
    UpdateScript;
end;

procedure TD3PlayerAnimation.EnterCinematic(const ADead: Boolean);
const
  FALSE_IN_CINEMATIC: array[0..16] of AnsiString = (SPlayerForward, SPlayerBackward, SPlayerStrafeLeft,
    SPlayerStrafeRight, SPlayerRun, SPlayerAttackHeld, SPlayerWeaponFired, SPlayerJump, SPlayerCrouch,
    SPlayerOnLadder, SPlayerPain, SPlayerHardLanding, SPlayerSoftLanding, SPlayerReload, SPlayerTeleport,
    SPlayerTurnLeft, SPlayerTurnRight);
var
  LName: AnsiString;
begin
  if not FActive then
    Exit;
  SetState('EnterCinematic', True);
  for LName in FALSE_IN_CINEMATIC do
    SetFlag(LName, False);
  SetFlag(SPlayerOnGround, True);
  SetFlag(SPlayerDead, ADead);
end;

procedure TD3PlayerAnimation.ExitCinematic;
begin
  SetState('ExitCinematic', True);
end;

procedure TD3PlayerAnimation.SetAnimPrefix(const APrefix: AnsiString);
begin
  FAnims.Prefix := APrefix;
end;

function TD3PlayerAnimation.GetAllowPain: Boolean;
begin
  Result := FAnims.AllowPain;
end;

function TD3PlayerAnimation.GetAnimPrefix: AnsiString;
begin
  Result := FAnims.Prefix;
end;

function TD3PlayerAnimation.HasAnim(const AName: AnsiString): Boolean;
begin
  Result := FAnimator.HasAnim(AName);
end;

procedure TD3PlayerAnimation.ClearWaitState;
begin
  FAnims.WaitState := '';
end;

procedure TD3PlayerAnimation.ClearAllJoints;
begin
  FAnimator.ClearAllJoints;
end;

function TD3PlayerAnimation.GetBodyAnimator: TAnimator;
begin
  Result := nil;
  if FActive then
    Result := FAnimator;
end;

function TD3PlayerAnimation.ScriptState: AnsiString;
begin
  Result := FScript.State;
end;

procedure TD3PlayerAnimation.CheckFunction(const AName: AnsiString);
begin
  if not FScripts.HasFunction(FEntityNumber, AName) then
    raise ED3GameException.CreateFmt(SMissingFunction, [string(AName),
      string(FScripts.GetTypeName(FEntityNumber))]);
end;

procedure TD3PlayerAnimation.CheckAnimGroup(const AChannel: Integer);
begin
  if not Assigned(FAnims.StateOf(AChannel)) then
    raise ED3GameException.Create(SUnknownAnimGroup);
end;

procedure TD3PlayerAnimation.SetAnimState(const AChannel: Integer; const AName: AnsiString;
  const ABlendFrames: Integer);
begin
  CheckFunction(AName);
  CheckAnimGroup(AChannel);
  if not FAnims.SetAnimState(AChannel, AName, ABlendFrames) then
    Exit;
  if AChannel = ANIMCHANNEL_TORSO then
    Inc(FStats.TorsoStates)
  else if AChannel = ANIMCHANNEL_LEGS then
    Inc(FStats.LegsStates);
end;

function TD3PlayerAnimation.PlayChannel(const AChannel: Integer; const AName: AnsiString;
  const ACycle: Boolean): Boolean;
var
  LAnim: Integer;
begin
  LAnim := FAnims.GetAnim(AChannel, AName);
  Result := LAnim <> 0;
  if not Result then
    Exit;
  CheckAnimGroup(AChannel);
  FAnims.Play(AChannel, LAnim, ACycle);
  if AChannel = ANIMCHANNEL_TORSO then
    Inc(FStats.TorsoAnims)
  else if AChannel = ANIMCHANNEL_LEGS then
    Inc(FStats.LegsAnims);
end;

function TD3PlayerAnimation.IdleChannel(const AChannel: Integer; const AName: AnsiString): Boolean;
var
  LAnim: Integer;
begin
  LAnim := FAnims.GetAnim(AChannel, AName);
  CheckAnimGroup(AChannel);
  Result := LAnim <> 0;
  if not Result then
  begin
    FAnims.StateOf(AChannel).BecomeIdle;
    Exit;
  end;
  FAnims.Idle(AChannel, LAnim);
  if AChannel = ANIMCHANNEL_TORSO then
    Inc(FStats.TorsoAnims)
  else if AChannel = ANIMCHANNEL_LEGS then
    Inc(FStats.LegsAnims);
end;

end.
