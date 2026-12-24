{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the movement of idPlayer                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (the physics of               }
{  idPlayer::Spawn, SetClipModel, the physics of Init and SpawnToPoint,        }
{  AdjustSpeed of EvaluateControls, the physics part of Move with its          }
{  CrashLand). The vehicles, the AAS location, the push of a monster the       }
{  player stands on and the sound of the ladder are not ported.                }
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
unit DelphiDoom.D3Game.PlayerMovement;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.StaminaCVar.Intf, DelphiDoom.D3Game.PlayerPhysics.Types, DelphiDoom.D3Game.Physics.Player,
  DelphiDoom.D3Game.PlayerSpeed, DelphiDoom.D3Game.PlayerLanding, DelphiDoom.D3Game.PlayerMoveRules,
  DelphiDoom.D3Game.PlayerView.Types, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The body of idPlayer that moves: idPhysics_Player on a box of idClip, the stamina and the speed, the set up of
  ///   idPlayer::Move and its landing. Without a clip (the rigs of the tests) there is no physics and the player
  ///   stands where it is put.
  /// </summary>
  TD3PlayerMovement = class
  strict private
    FSelf: TD3Entity;
    FGravity: ID3GravityCVar;
    FStaminaCVar: ID3StaminaCVar;
    FSettings: TD3PlayerPhysicsSettings;
    FPhysics: TD3PhysicsPlayer;
    FPhysicsReference: ID3Physics;
    FSpeed: TD3PlayerSpeed;
    FOldOrigin: TIdVec3;
    FOldVelocity: TIdVec3;
    FPushVelocity: TIdVec3;
    FJumps: Integer;
    FLandings: Integer;
    FSteps: Integer;
    FTravelled: Single;
    FHighestFall: Single;
    FFrozenFrames: Integer;
    FLastFrozenTime: Integer;
    function GravityVector: TIdVec3;
  public
    /// <summary>The movement of <c>ASelf</c>; nil cvars: <c>g_gravity</c> 1066 and <c>pm_stamina</c> 24</summary>
    constructor Create(const ASelf: TD3Entity; const AGravity: ID3GravityCVar; const AStamina: ID3StaminaCVar);
    destructor Destroy; override;
    /// <summary>
    ///   The physics of idPlayer::Spawn: the box of SetClipModel at the origin, the mass, CONTENTS_BODY and
    ///   MASK_PLAYERSOLID. Nil (and nothing done) in a game with no clip; else the physics to give to SetPhysics.
    ///   <c>AHost</c> is the one of the entity (time, think flags, master).
    /// </summary>
    function Install(const AGame: ID3EntityGame; const AHost: TD3PhysicsHost; const AMass: Single;
      const AOrigin: TIdVec3): ID3Physics;
    /// <summary>
    ///   The physics of idPlayer::Init and SpawnToPoint before the origin is set: the gravity, the axis of the clip
    ///   model, no velocity, the stamina at its maximum. The knock back of the spawn is <c>FinishSpawn</c>.
    /// </summary>
    procedure PrepareSpawn;
    /// <summary>The end of the physics of SpawnToPoint: MASK_PLAYERSOLID, a knock back of 100 ms</summary>
    procedure FinishSpawn;
    /// <summary>
    ///   idPlayer::AdjustSpeed: the stamina, bobFrac and the speeds of the physics; <c>ASlowed</c>: an influence of
    ///   level 3 (a third of the speed)
    /// </summary>
    procedure AdjustSpeed(const AUsercmd: TD3Usercmd; const ASpectating: Boolean; const AMsec: Integer;
      const ASlowed: Boolean = False);
    /// <summary>
    ///   The start of idPlayer::Move: the old origin and velocity, the set up of the physics and the input (the view
    ///   angles, not the ones of the usercmd)
    /// </summary>
    procedure BeginMove(const AUsercmd: TD3Usercmd; const AViewAngles: TIdAngles; const AState: TD3PlayerMoveState);
    /// <summary>The end of idPlayer::Move after RunPhysics: idPlayer::CrashLand</summary>
    function EndMove: TD3PlayerLanding;
    /// <summary>What the physics tells the view (the pushed velocity is the one before RunPhysics, for BobCycle)</summary>
    function Motion: TD3PlayerMotion;
    /// <summary>The physics of the player; nil without a clip</summary>
    property Physics: TD3PhysicsPlayer read FPhysics;
    /// <summary>The stamina and the speed</summary>
    property Speed: TD3PlayerSpeed read FSpeed;
    /// <summary>The jumps since the spawn (a count of the port, for the summary of Doom3)</summary>
    property Jumps: Integer read FJumps;
    /// <summary>The landings that move the view (landChange) since the spawn</summary>
    property Landings: Integer read FLandings;
    /// <summary>The frames that stepped up or down</summary>
    property Steps: Integer read FSteps;
    /// <summary>The length of the moves of the origin since the spawn</summary>
    property Travelled: Single read FTravelled;
    /// <summary>The largest delta of a landing (the square of its speed over 10000)</summary>
    property HighestFall: Single read FHighestFall;
    /// <summary>The frames of PM_FREEZE (a cinematic or a camera) since the spawn</summary>
    property FrozenFrames: Integer read FFrozenFrames;
    /// <summary>The game time of the last frame of PM_FREEZE (-1 if none)</summary>
    property LastFrozenTime: Integer read FLastFrozenTime;
    /// <summary>
    ///   The movement part of idPlayer::Save: the stamina and the speed, the origin and the velocities of the last
    ///   move, the counts of the port, then idPhysics_Player (none in a game with no clip)
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The restore of <c>SaveTo</c> over the movement of the player spawned again; an error if one of the two has a
    ///   physics and the other has none
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.PlayerClipBody, DelphiDoom.D3Game.PlayerPhysicsOwner;

const
  // DEFAULT_GRAVITY of Game_local.h
  D3_DEFAULT_GRAVITY: Single = 1066.0;
  D3_HALF: Single = 0.5;
  // the knock back of idPlayer::SpawnToPoint: don't allow full run speed for a bit
  D3_SPAWN_KNOCKBACK = 100;
  MASK_PLAYERSOLID = CONTENTS_SOLID or CONTENTS_PLAYERCLIP or CONTENTS_BODY;
  SSavePhysics: AnsiString = 'idPlayer::Restore: the physics of the player is not the one of the save';

constructor TD3PlayerMovement.Create(const ASelf: TD3Entity; const AGravity: ID3GravityCVar;
  const AStamina: ID3StaminaCVar);
begin
  inherited Create;
  FSelf := ASelf;
  FGravity := AGravity;
  FStaminaCVar := AStamina;
  FSettings := TD3PlayerPhysicsSettings.Defaults;
  FSpeed := TD3PlayerSpeed.Create(FSettings);
  // the constructor of idPlayer: no stamina until Init
  FSpeed.Stamina := 0;
  FLastFrozenTime := -1;
end;

destructor TD3PlayerMovement.Destroy;
begin
  FPhysicsReference := nil;
  FSpeed.Free;
  inherited Destroy;
end;

function TD3PlayerMovement.GravityVector: TIdVec3;
var
  LGravity: Single;
begin
  // gameLocal.GetGravity(): g_gravity down
  LGravity := D3_DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity;
  Result := TIdVec3.Create(0, 0, -LGravity);
end;

function TD3PlayerMovement.Install(const AGame: ID3EntityGame; const AHost: TD3PhysicsHost; const AMass: Single;
  const AOrigin: TIdVec3): ID3Physics;
var
  LClip: TD3Clip;
  LBounds: TGeoBounds;
  LHalf: Single;
  LBody: TD3PlayerClipBody;
begin
  Result := nil;
  if not Assigned(AGame) then
    Exit;
  LClip := AGame.GetClip;
  if not Assigned(LClip) then
    Exit;
  // idPlayer::SetClipModel (not spectating): the origin of the clip model needs to be set before SetClipModel
  LHalf := FSettings.BoxWidth * D3_HALF;
  LBounds.Mins := TGeoVec3.Make(-LHalf, -LHalf, 0);
  LBounds.Maxs := TGeoVec3.Make(LHalf, LHalf, FSettings.NormalHeight);
  LBody := TD3PlayerClipBody.Create(LClip, FSelf, LBounds);
  LBody.Link(AOrigin, LBody.GetAxis);
  FPhysics := TD3PhysicsPlayer.Create(AHost, LBody, TD3PlayerPhysicsOwner.Create(FSelf, AGame),
    FSettings);
  FPhysicsReference := FPhysics;
  FPhysics.SetOrigin(AOrigin);
  FPhysics.SetMass(AMass);
  FPhysics.SetContents(CONTENTS_BODY);
  FPhysics.SetClipMask(MASK_PLAYERSOLID);
  Result := FPhysicsReference;
end;

procedure TD3PlayerMovement.PrepareSpawn;
begin
  // stamina always initialized to maximum (pm_stamina, 0 on a map with no_stamina)
  if Assigned(FStaminaCVar) then
    FSpeed.SetStaminaLimit(FStaminaCVar.GetStamina);
  FSpeed.ResetStamina;
  FTravelled := 0;
  if not Assigned(FPhysics) then
    Exit;
  // idPlayer::Init: set the gravity
  FPhysics.SetGravity(GravityVector);
  // SpawnToPoint: set back the player physics
  FPhysics.SetClipModelAxis;
  FPhysics.EnableClip;
  FPhysics.SetLinearVelocity(TIdVec3.Create(0, 0, 0));
end;

procedure TD3PlayerMovement.FinishSpawn;
begin
  if not Assigned(FPhysics) then
    Exit;
  // the clip mask is usually maintained in Move(), but KillBox requires it (KillBox is not ported)
  FPhysics.SetClipMask(MASK_PLAYERSOLID);
  FPhysics.SetKnockBack(D3_SPAWN_KNOCKBACK);
end;

procedure TD3PlayerMovement.AdjustSpeed(const AUsercmd: TD3Usercmd; const ASpectating: Boolean; const AMsec: Integer;
  const ASlowed: Boolean);
var
  LInput: TD3PlayerSpeedInput;
begin
  LInput := Default(TD3PlayerSpeedInput);
  LInput.Spectating := ASpectating;
  if Assigned(FPhysics) then
  begin
    LInput.OnLadder := FPhysics.OnLadder;
    LInput.Crouching := FPhysics.IsCrouching;
  end;
  LInput.Buttons := AUsercmd.Buttons;
  LInput.ForwardMove := AUsercmd.ForwardMove;
  LInput.RightMove := AUsercmd.RightMove;
  LInput.UpMove := AUsercmd.UpMove;
  LInput.Msec := AMsec;
  LInput.Slowed := ASlowed;
  FSpeed.Adjust(LInput);
  if Assigned(FPhysics) then
    FPhysics.SetSpeed(FSpeed.Speed, FSpeed.CrouchSpeed);
end;

procedure TD3PlayerMovement.BeginMove(const AUsercmd: TD3Usercmd; const AViewAngles: TIdAngles;
  const AState: TD3PlayerMoveState);
var
  LCommand: TD3PlayerMoveCmd;
begin
  if not Assigned(FPhysics) then
    Exit;
  // save old origin and velocity for crashlanding
  FOldOrigin := FPhysics.GetOrigin;
  FOldVelocity := FPhysics.GetLinearVelocity;
  FPushVelocity := FPhysics.GetPushedLinearVelocity;
  TD3PlayerMoveRules.Apply(FPhysics, FSettings, AState);
  if FPhysics.GetState.MovementType = D3_PM_FREEZE then
  begin
    Inc(FFrozenFrames);
    FLastFrozenTime := FPhysics.GetTime;
  end;
  LCommand.ForwardMove := AUsercmd.ForwardMove;
  LCommand.RightMove := AUsercmd.RightMove;
  LCommand.UpMove := AUsercmd.UpMove;
  FPhysics.SetPlayerInput(LCommand, AViewAngles);
end;

function TD3PlayerMovement.EndMove: TD3PlayerLanding;
begin
  Result := Default(TD3PlayerLanding);
  if not Assigned(FPhysics) then
    Exit;
  if FPhysics.HasJumped then
    Inc(FJumps);
  if FPhysics.HasSteppedUp then
    Inc(FSteps);
  FTravelled := FTravelled + (FPhysics.GetOrigin - FOldOrigin).Length;
  Result := TD3PlayerCrashLand.Evaluate(FPhysics, FOldOrigin, FOldVelocity, False);
  if Result.Landed then
    Inc(FLandings);
  if Result.Delta > FHighestFall then
    FHighestFall := Result.Delta;
end;

function TD3PlayerMovement.Motion: TD3PlayerMotion;
begin
  Result := Default(TD3PlayerMotion);
  Result.Origin := FPhysics.GetOrigin;
  Result.LinearVelocity := FPhysics.GetLinearVelocity;
  Result.PushedLinearVelocity := FPushVelocity;
  Result.GravityNormal := FPhysics.GetGravityNormal;
  Result.GravityAxis := FPhysics.GetGravityAxis;
  Result.HasGroundContacts := FPhysics.HasGroundContacts;
  Result.IsCrouching := FPhysics.IsCrouching;
  Result.HasSteppedUp := FPhysics.HasSteppedUp;
  Result.StepUp := FPhysics.GetStepUp;
  Result.OnLadder := FPhysics.OnLadder;
  Result.HasJumped := FPhysics.HasJumped;
end;

procedure TD3PlayerMovement.SaveTo(const ASave: ID3SaveGame);
begin
  FSpeed.SaveTo(ASave);
  ASave.WriteVec3(FOldOrigin);
  ASave.WriteVec3(FOldVelocity);
  ASave.WriteVec3(FPushVelocity);
  // the counts of the port go on after a restore: the summary of Doom3 is of the whole game
  ASave.WriteInt(FJumps);
  ASave.WriteInt(FLandings);
  ASave.WriteInt(FSteps);
  ASave.WriteFloat(FTravelled);
  ASave.WriteFloat(FHighestFall);
  ASave.WriteInt(FFrozenFrames);
  ASave.WriteInt(FLastFrozenTime);
  ASave.WriteBool(Assigned(FPhysics));
  if Assigned(FPhysics) then
    FPhysics.SaveTo(ASave);
end;

procedure TD3PlayerMovement.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FSpeed.RestoreFrom(ARestore);
  FOldOrigin := ARestore.ReadVec3;
  FOldVelocity := ARestore.ReadVec3;
  FPushVelocity := ARestore.ReadVec3;
  FJumps := ARestore.ReadInt;
  FLandings := ARestore.ReadInt;
  FSteps := ARestore.ReadInt;
  FTravelled := ARestore.ReadFloat;
  FHighestFall := ARestore.ReadFloat;
  FFrozenFrames := ARestore.ReadInt;
  FLastFrozenTime := ARestore.ReadInt;
  if ARestore.ReadBool <> Assigned(FPhysics) then
    ARestore.Error(SSavePhysics);
  if Assigned(FPhysics) then
    FPhysics.RestoreFrom(ARestore);
end;

end.
