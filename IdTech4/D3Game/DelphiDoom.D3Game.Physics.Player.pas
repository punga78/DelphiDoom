{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics of the player                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_Player.cpp               }
{  (idPhysics_Player: walk, run, jump, crouch, ladders, water, water jump,     }
{  fly, noclip, dead, the step up and down of SlideMove, the ground checks)    }
{  and the parts of Physics_Actor.cpp and Physics_Base.cpp it uses. Not        }
{  ported: pushing other entities (idPush, the push branch of SlideMove is     }
{  skipped), the cylinder of pm_usecylinder, the debug prints, the snapshots,  }
{  Rotate. Save and Restore write the clip model as its place, bounds and      }
{  contents.                                                                   }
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
unit DelphiDoom.D3Game.Physics.Player;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Physics.Impact.Intf,
  DelphiDoom.D3Game.PlayerBody.Intf,
  DelphiDoom.D3Game.PlayerPhysicsOwner.Intf, DelphiDoom.D3Game.PlayerPhysics.Types, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idPhysics_Player: simulates the motion of a player through the environment. The input of the player (the
  ///   moves of the usercmd and the view angles of <c>SetPlayerInput</c>) gives a degree of control over the motion;
  ///   the body (<c>ID3PlayerBody</c>) answers the traces, the contents and the contacts.
  /// </summary>
  TD3PhysicsPlayer = class(TInterfacedObject, ID3Physics, ID3ImpactPhysics, ID3GroundContacts, ID3LinearVelocity,
    ID3BodyVelocity)
  strict private
    FHost: TD3PhysicsHost;
    FBody: ID3PlayerBody;
    FOwner: ID3PlayerPhysicsOwner;
    FSettings: TD3PlayerPhysicsSettings;
    // idPhysics_Base and idPhysics_Actor
    FClipMask: Integer;
    FGravityVector: TIdVec3;
    FGravityNormal: TIdVec3;
    FClipModelAxis: TIdMat3;
    FInverseMass: Single;
    FMass: Single;
    FContacts: TList<TContactInfo>;
    FHasMaster: Boolean;
    FMasterYaw: Single;
    FMasterDeltaYaw: Single;
    FGroundEntityNumber: Integer;
    // player physics state
    FCurrent: TD3PlayerPState;
    FSaved: TD3PlayerPState;
    // properties
    FWalkSpeed: Single;
    FCrouchSpeed: Single;
    FMaxStepHeight: Single;
    FMaxJumpHeight: Single;
    // player input
    FCommand: TD3PlayerMoveCmd;
    FViewAngles: TIdAngles;
    // run-time variables
    FFrameMsec: Integer;
    FFrameTime: Single;
    FPlayerSpeed: Single;
    FViewForward: TIdVec3;
    FViewRight: TIdVec3;
    // walk movement
    FWalking: Boolean;
    FGroundPlane: Boolean;
    FGroundTrace: TCollisionTrace;
    FGroundMaterial: TCollisionMaterial;
    // ladder movement
    FLadder: Boolean;
    FLadderNormal: TIdVec3;
    // results of last evaluate
    FWaterLevel: Integer;
    FWaterType: Integer;
    class function IsZero(const AVector: TIdVec3): Boolean; static;
    class function HasSurfaceFlag(const AMaterial: TCollisionMaterial; const AFlag: Integer): Boolean; static;
    class function MulAdd(const AStart: TIdVec3; const AScale: Single; const ADirection: TIdVec3): TIdVec3; static;
    class function RemoveAlong(const AVector, ANormal: TIdVec3): TIdVec3; static;
    class function AlongOnly(const AVector, ANormal: TIdVec3): TIdVec3; static;
    class procedure ProjectOntoPlane(var AVector: TIdVec3; const ANormal: TIdVec3); static;
    procedure Trace(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3);
    function GroundNormal: TIdVec3;
    function CmdScale: Single;
    procedure Accelerate(const AWishDir: TIdVec3; const AWishSpeed, AAccel: Single);
    function SlideMove(const AGravity, AStepUp, AStepDown, APush: Boolean): Boolean;
    procedure Friction;
    procedure WaterJumpMove;
    procedure WaterMove;
    procedure AirMove;
    procedure WalkMove;
    procedure DeadMove;
    procedure NoclipMove;
    procedure SpectatorMove;
    procedure LadderMove;
    procedure CorrectAllSolid(var ATrace: TCollisionTrace; const AContents: Integer);
    procedure CheckGround;
    procedure CheckDuck;
    procedure CheckLadder;
    function CheckJump: Boolean;
    function CheckWaterJump: Boolean;
    procedure SetWaterLevel;
    procedure DropTimers;
    procedure MovePlayer(const AMsec: Integer);
    procedure ClearContacts;
    procedure LinkAt(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    class procedure SavePState(const ASave: ID3SaveGame; const AState: TD3PlayerPState); static;
    class function RestorePState(const ARestore: ID3RestoreGame): TD3PlayerPState; static;
  public
    /// <summary>
    ///   A player physics on the body; <c>AOwner</c> is its entity. Nothing moves until <c>SetPlayerInput</c> and
    ///   <c>Evaluate</c>.
    /// </summary>
    constructor Create(const AHost: TD3PhysicsHost; const ABody: ID3PlayerBody; const AOwner: ID3PlayerPhysicsOwner;
      const ASettings: TD3PlayerPhysicsSettings);
    destructor Destroy; override;
    /// <summary>idPhysics_Actor::SetMass</summary>
    procedure SetMass(const AMass: Single);
    /// <summary>idPhysics_Base::SetClipMask</summary>
    procedure SetClipMask(const AMask: Integer);
    /// <summary>idPhysics_Base::GetClipMask</summary>
    function GetClipMask: Integer;
    /// <summary>idPhysics_Base::SetGravity</summary>
    procedure SetGravity(const AGravity: TIdVec3);
    /// <summary>idPhysics_Base::GetGravity</summary>
    function GetGravity: TIdVec3;
    /// <summary>idPhysics_Base::GetGravityNormal</summary>
    function GetGravityNormal: TIdVec3;
    /// <summary>idPhysics_Actor::SetClipModelAxis: aligns the clip model to the gravity and relinks it</summary>
    procedure SetClipModelAxis;
    /// <summary>idPhysics_Actor::GetGravityAxis</summary>
    function GetGravityAxis: TIdMat3;
    /// <summary>idPhysics_Player::SetSpeed</summary>
    procedure SetSpeed(const AWalkSpeed, ACrouchSpeed: Single);
    /// <summary>idPhysics_Player::SetMaxStepHeight</summary>
    procedure SetMaxStepHeight(const AHeight: Single);
    /// <summary>idPhysics_Player::GetMaxStepHeight</summary>
    function GetMaxStepHeight: Single;
    /// <summary>idPhysics_Player::SetMaxJumpHeight</summary>
    procedure SetMaxJumpHeight(const AHeight: Single);
    /// <summary>idPhysics_Player::SetMovementType (PM_*)</summary>
    procedure SetMovementType(const AType: Integer);
    /// <summary>idPhysics_Player::SetPlayerInput: the moves of the usercmd and the view angles</summary>
    procedure SetPlayerInput(const ACommand: TD3PlayerMoveCmd; const AViewAngles: TIdAngles);
    /// <summary>idPhysics_Player::SetKnockBack: nothing while a timer runs</summary>
    procedure SetKnockBack(const AKnockBackTime: Integer);
    /// <summary>idPhysics_Player::GetWaterLevel (WATERLEVEL_*)</summary>
    function GetWaterLevel: Integer;
    /// <summary>idPhysics_Player::GetWaterType</summary>
    function GetWaterType: Integer;
    /// <summary>idPhysics_Player::HasJumped</summary>
    function HasJumped: Boolean;
    /// <summary>idPhysics_Player::HasSteppedUp: stepped up or down this frame</summary>
    function HasSteppedUp: Boolean;
    /// <summary>idPhysics_Player::GetStepUp</summary>
    function GetStepUp: Single;
    /// <summary>idPhysics_Player::IsCrouching</summary>
    function IsCrouching: Boolean;
    /// <summary>idPhysics_Player::OnLadder</summary>
    function OnLadder: Boolean;
    /// <summary>ladderNormal: the normal of the ladder of the last CheckLadder that found one</summary>
    function GetLadderNormal: TIdVec3;
    /// <summary>idPhysics_Player::PlayerGetOrigin: the origin of the state (GetOrigin is the clip model's)</summary>
    function PlayerGetOrigin: TIdVec3;
    /// <summary>The state of the last evaluation (playerPState_t current)</summary>
    function GetState: TD3PlayerPState;
    /// <summary>walking: on a ground that is not too steep</summary>
    function IsWalking: Boolean;
    /// <summary>groundPlane: something under the player</summary>
    function HasGroundPlane: Boolean;
    /// <summary>The number of the entity of groundEntityPtr; ENTITYNUM_NONE without ground</summary>
    function GetGroundEntityNumber: Integer;
    /// <summary>idPhysics_Base::GetNumContacts</summary>
    function GetNumContacts: Integer;
    /// <summary>idPhysics_Base::GetContact</summary>
    function GetContact(const AIndex: Integer): TContactInfo;
    /// <summary>idPhysics_Player::SetLinearVelocity</summary>
    procedure SetLinearVelocity(const AVelocity: TIdVec3);
    /// <summary>ID3BodyVelocity: SetLinearVelocity (one body)</summary>
    procedure SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics_Base::GetAngularVelocity: zero</summary>
    function GetBodyAngularVelocity(const AId: Integer): TIdVec3;
    /// <summary>idPhysics_Base::SetAngularVelocity: nothing</summary>
    procedure SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics_Player::GetLinearVelocity</summary>
    function GetLinearVelocity: TIdVec3;
    /// <summary>idPhysics_Player::GetPushedLinearVelocity</summary>
    function GetPushedLinearVelocity: TIdVec3;
    /// <summary>idPhysics_Player::ClearPushedVelocity</summary>
    procedure ClearPushedVelocity;
    /// <summary>idPhysics_Player::SetPushed: the velocity of a push of <c>ADeltaTime</c> ms</summary>
    procedure SetPushed(const ADeltaTime: Integer);
    /// <summary>idPhysics_Player::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics_Player::RestoreState</summary>
    procedure RestoreState;
    /// <summary>idPhysics_Player::Translate</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>
    ///   idPhysics_Player::Rotate: the origin turns with the rotation and the clip model is linked with its axis turned
    ///   (idPush turns it back to axial)
    /// </summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>idPhysics_Player::EvaluateContacts: the contacts of the box with what is under it</summary>
    function EvaluateContacts: Boolean;
    /// <summary>idPhysics_Actor::GetMass (100 until SetMass)</summary>
    function GetMass: Single;
    /// <summary>idPhysics_Actor::IsPushable: not bound to a master</summary>
    function IsPushable: Boolean;
    /// <summary>The yaw the master turned in the last evaluation (masterDeltaYaw)</summary>
    function GetMasterDeltaYaw: Single;
    { ID3Physics }
    /// <summary>idPhysics_Player::Evaluate: always true</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>Nothing, as in the original</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>idPhysics_Actor::GetOrigin: the origin of the clip model</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idPhysics_Player::SetOrigin</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>idPhysics_Actor::GetAxis: the axis of the clip model</summary>
    function GetAxis: TIdMat3;
    /// <summary>idPhysics_Player::SetAxis</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>The absolute bounds of the clip model</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The absolute bounds of the clip model</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>0</summary>
    function GetLinearEndTime: Integer;
    /// <summary>0</summary>
    function GetAngularEndTime: Integer;
    /// <summary>idPhysics_Player::IsAtRest: false</summary>
    function IsAtRest: Boolean;
    /// <summary>False</summary>
    function IsParametric: Boolean;
    /// <summary>The model belongs to the body: a new one is freed</summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>The clip model of the body</summary>
    function GetClipModel: TD3ClipModel;
    /// <summary>1 with a clip model</summary>
    function GetNumClipModels: Integer;
    /// <summary>The contents of the clip model</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the clip model</summary>
    function GetContents: Integer;
    /// <summary>The queries skip the clip model</summary>
    procedure DisableClip;
    /// <summary>The queries see the clip model</summary>
    procedure EnableClip;
    /// <summary>Takes the clip model out of the world</summary>
    procedure UnlinkClip;
    /// <summary>idPhysics_Actor::LinkClip</summary>
    procedure LinkClip;
    /// <summary>idPhysics_Actor::ClipContents</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>idPhysics_Base::Activate: nothing</summary>
    procedure Activate;
    /// <summary>idPhysics_Player::SetMaster: the binding is never orientated</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    { ID3ImpactPhysics }
    /// <summary>idPhysics_Player::GetImpactInfo</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>idPhysics_Player::ApplyImpulse: no effect in noclip</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>idPhysics_Base::AddContactEntity</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    { ID3GroundContacts }
    /// <summary>idPhysics_Base::HasGroundContacts: a contact whose normal points against the gravity</summary>
    function HasGroundContacts: Boolean;
    /// <summary>
    ///   idPhysics_Player::Save with the parts of idPhysics_Actor and idPhysics_Base: the clip model is written as the
    ///   place, the bounds and the contents of the box (not idSaveGame::WriteClipModel), the master as a flag (the
    ///   entity is the bind master of the owner), groundMaterial as the material of groundTrace; no contact entities
    ///   (not ported)
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   idPhysics_Player::Restore over the physics of the player spawned again: the box goes back to its bounds,
    ///   contents and place and is linked there; a material of the save is found by name by the restore
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Push.Intf;

const
  SOutsideWorld = 'clip model outside world bounds for entity ''%s'' at (%s)';
  SSaveContacts = 'idPhysics_Player::Restore: invalid number of contacts (%d)';
  // the contacts of EvaluateContacts are at most MAX_GROUND_CONTACTS: a save with many more is damaged
  MAX_SAVED_CONTACTS = 256;
  // the velocity of SlideMove after a push: 1 - Clamp( 0, 1000, totalMass - 20 ) * ( 1 / 950 )
  PUSH_MASS_LIMIT: Single = 1000.0;
  PUSH_MASS_FREE: Single = 20.0;
  PUSH_MASS_SCALE: Single = 1.0 / 950.0;

  // movement parameters
  PM_STOPSPEED: Single = 100.0;
  PM_SWIMSCALE: Single = 0.5;
  PM_LADDERSPEED: Single = 100.0;
  PM_STEPSCALE: Single = 1.0;

  PM_ACCELERATE: Single = 10.0;
  PM_AIRACCELERATE: Single = 1.0;
  PM_WATERACCELERATE: Single = 4.0;
  PM_FLYACCELERATE: Single = 8.0;

  PM_FRICTION: Single = 6.0;
  PM_AIRFRICTION: Single = 0.0;
  PM_WATERFRICTION: Single = 1.0;
  PM_FLYFRICTION: Single = 3.0;
  PM_NOCLIPFRICTION: Single = 12.0;

  // can't walk on very steep slopes
  MIN_WALK_NORMAL: Single = 0.7;
  OVERCLIP: Single = 1.001;
  MAX_CLIP_PLANES = 5;
  // CONTACT_EPSILON of Physics.h: maximum contact seperation distance
  CONTACT_EPSILON: Single = 0.25;
  MAX_GROUND_CONTACTS = 10;

  // the float literals of the original (a real literal of Delphi is an Extended)
  D3_SAME_PLANE: Single = 0.999;
  D3_INTO_PLANE: Single = 0.1;
  D3_STEP_DOWN_FRACTION: Single = 1E-4;
  D3_SINK_EPSILON: Single = 1E-5;
  D3_MS2SEC: Single = 0.001;
  D3_LADDER_UPSCALE: Single = 2.5;
  D3_LADDER_UP: Single = 0.9;
  D3_HALF: Single = 0.5;
  D3_THREE_QUARTERS: Single = 0.75;
  D3_PUSH_DIVISOR: Single = 10.0;
  D3_NOCLIP_STOP: Single = 0.3;

constructor TD3PhysicsPlayer.Create(const AHost: TD3PhysicsHost; const ABody: ID3PlayerBody;
  const AOwner: ID3PlayerPhysicsOwner; const ASettings: TD3PlayerPhysicsSettings);
begin
  if not Assigned(ABody) then
    raise EArgumentNilException.Create('ABody');
  if not Assigned(AOwner) then
    raise EArgumentNilException.Create('AOwner');
  inherited Create;
  FHost := AHost;
  FBody := ABody;
  FOwner := AOwner;
  FSettings := ASettings;
  FContacts := TList<TContactInfo>.Create;
  FClipModelAxis := TIdMat3.Identity;
  // idPhysics_Actor::idPhysics_Actor: mass 100 and its inverse (the port had 1 until SetMass)
  FMass := 100.0;
  FInverseMass := 1.0 / FMass;
  FCurrent := Default(TD3PlayerPState);
  FSaved := FCurrent;
  FCommand := Default(TD3PlayerMoveCmd);
  FViewAngles := TIdAngles.Create(0, 0, 0);
  FGroundTrace := Default(TCollisionTrace);
  FGroundEntityNumber := D3_ENTITYNUM_NONE;
  FWaterLevel := D3_WATERLEVEL_NONE;
end;

destructor TD3PhysicsPlayer.Destroy;
begin
  FreeAndNil(FContacts);
  inherited Destroy;
end;

{ helpers }

class function TD3PhysicsPlayer.IsZero(const AVector: TIdVec3): Boolean;
begin
  Result := (AVector.X = 0) and (AVector.Y = 0) and (AVector.Z = 0);
end;

class function TD3PhysicsPlayer.HasSurfaceFlag(const AMaterial: TCollisionMaterial; const AFlag: Integer): Boolean;
begin
  Result := Assigned(AMaterial) and ((AMaterial.SurfaceFlags and AFlag) <> 0);
end;

// The original is built without optimization: every operator of idVec3 is a call whose float results are rounded,
// while the scalar expression of one statement stays in the precision of the FPU. The operators of TIdVec3 round the
// same way, so the helpers below are written with them, never component by component.

// a + s * b (a - s * b with a negative s gives the same bits)
class function TD3PhysicsPlayer.MulAdd(const AStart: TIdVec3; const AScale: Single;
  const ADirection: TIdVec3): TIdVec3;
begin
  Result := AStart + AScale * ADirection;
end;

// v - ( v * n ) * n
class function TD3PhysicsPlayer.RemoveAlong(const AVector, ANormal: TIdVec3): TIdVec3;
begin
  Result := AVector - (AVector * ANormal) * ANormal;
end;

// ( v * n ) * n
class function TD3PhysicsPlayer.AlongOnly(const AVector, ANormal: TIdVec3): TIdVec3;
begin
  Result := (AVector * ANormal) * ANormal;
end;

// idVec3::ProjectOntoPlane( normal, OVERCLIP )
class procedure TD3PhysicsPlayer.ProjectOntoPlane(var AVector: TIdVec3; const ANormal: TIdVec3);
begin
  AVector.ProjectOntoPlane(ANormal, OVERCLIP);
end;

procedure TD3PhysicsPlayer.Trace(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3);
begin
  FBody.Translation(ATrace, AStart, AEnd, FClipMask);
end;

function TD3PhysicsPlayer.GroundNormal: TIdVec3;
begin
  Result := TD3ClipConvert.ToId(FGroundTrace.C.Normal);
end;

procedure TD3PhysicsPlayer.LinkAt(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FBody.Link(AOrigin, AAxis);
end;

{ the movement }

function TD3PhysicsPlayer.CmdScale: Single;
var
  LMax: Integer;
  LUpMove: Integer;
  LTotal: Single;
begin
  // since the crouch key doubles as downward movement, ignore downward movement when we're on the ground
  // otherwise crouch speed will be lower than specified
  if FWalking then
    LUpMove := 0
  else
    LUpMove := FCommand.UpMove;

  LMax := Abs(FCommand.ForwardMove);
  if Abs(FCommand.RightMove) > LMax then
    LMax := Abs(FCommand.RightMove);
  if Abs(LUpMove) > LMax then
    LMax := Abs(LUpMove);

  if LMax = 0 then
    Exit(0.0);

  LTotal := TIdMath.Sqrt(Single(FCommand.ForwardMove) * FCommand.ForwardMove +
    FCommand.RightMove * FCommand.RightMove + LUpMove * LUpMove);
  Result := FPlayerSpeed * LMax / (127.0 * LTotal);
end;

procedure TD3PhysicsPlayer.Accelerate(const AWishDir: TIdVec3; const AWishSpeed, AAccel: Single);
var
  LAddSpeed, LAccelSpeed, LCurrentSpeed: Single;
begin
  // q2 style
  LCurrentSpeed := FCurrent.Velocity * AWishDir;
  LAddSpeed := AWishSpeed - LCurrentSpeed;
  if LAddSpeed <= 0 then
    Exit;
  LAccelSpeed := AAccel * FFrameTime * AWishSpeed;
  if LAccelSpeed > LAddSpeed then
    LAccelSpeed := LAddSpeed;
  FCurrent.Velocity := MulAdd(FCurrent.Velocity, LAccelSpeed, AWishDir);
end;

function TD3PhysicsPlayer.SlideMove(const AGravity, AStepUp, AStepDown, APush: Boolean): Boolean;
var
  LIndex, LOther, LThird: Integer;
  LBumpCount, LNumPlanes: Integer;
  LDistance, LTimeLeft, LInto: Single;
  LDirection: TIdVec3;
  LPlanes: array[0..MAX_CLIP_PLANES - 1] of TIdVec3;
  LEnd, LStepEnd, LEndVelocity, LEndClipVelocity, LClipVelocity: TIdVec3;
  LTrace, LStepTrace, LDownTrace: TCollisionTrace;
  LNearGround, LStepped, LFixed, LSamePlane, LThirdPlane: Boolean;
  LNormal: TIdVec3;
  LTotalMass: Single;
begin
  if AGravity then
  begin
    LEndVelocity := MulAdd(FCurrent.Velocity, FFrameTime, FGravityVector);
    FCurrent.Velocity := (FCurrent.Velocity + LEndVelocity) * D3_HALF;
    if FGroundPlane then
      // slide along the ground plane
      ProjectOntoPlane(FCurrent.Velocity, GroundNormal);
  end
  else
    LEndVelocity := FCurrent.Velocity;

  LTimeLeft := FFrameTime;

  // never turn against the ground plane
  if FGroundPlane then
  begin
    LNumPlanes := 1;
    LPlanes[0] := GroundNormal;
  end
  else
    LNumPlanes := 0;

  // never turn against original velocity
  LPlanes[LNumPlanes] := FCurrent.Velocity;
  LPlanes[LNumPlanes].Normalize;
  Inc(LNumPlanes);

  // a for variable is undefined after the loop: the count is kept by hand (the result reads it)
  LBumpCount := 0;
  while LBumpCount < 4 do
  begin
    // calculate position we are trying to move to
    LEnd := MulAdd(FCurrent.Origin, LTimeLeft, FCurrent.Velocity);

    // see if we can make it there
    Trace(LTrace, FCurrent.Origin, LEnd);

    LTimeLeft := LTimeLeft - LTimeLeft * LTrace.Fraction;
    FCurrent.Origin := TD3ClipConvert.ToId(LTrace.EndPos);

    // if moved the entire distance
    if LTrace.Fraction >= 1.0 then
      Break;

    LStepped := False;

    // if we are allowed to step up
    if AStepUp then
    begin
      LNearGround := FGroundPlane or FLadder;

      if not LNearGround then
      begin
        // trace down to see if the player is near the ground
        // step checking when near the ground allows the player to move up stairs smoothly while jumping
        LStepEnd := MulAdd(FCurrent.Origin, FMaxStepHeight, FGravityNormal);
        Trace(LDownTrace, FCurrent.Origin, LStepEnd);
        LNearGround := (LDownTrace.Fraction < 1.0) and
          ((TD3ClipConvert.ToId(LDownTrace.C.Normal) * -FGravityNormal) > MIN_WALK_NORMAL);
      end;

      // may only step up if near the ground or on a ladder
      if LNearGround then
      begin
        // step up
        LStepEnd := MulAdd(FCurrent.Origin, -FMaxStepHeight, FGravityNormal);
        Trace(LDownTrace, FCurrent.Origin, LStepEnd);

        // trace along velocity
        LStepEnd := MulAdd(TD3ClipConvert.ToId(LDownTrace.EndPos), LTimeLeft, FCurrent.Velocity);
        Trace(LStepTrace, TD3ClipConvert.ToId(LDownTrace.EndPos), LStepEnd);

        // step down
        LStepEnd := MulAdd(TD3ClipConvert.ToId(LStepTrace.EndPos), FMaxStepHeight, FGravityNormal);
        Trace(LDownTrace, TD3ClipConvert.ToId(LStepTrace.EndPos), LStepEnd);

        if (LDownTrace.Fraction >= 1.0) or
          ((TD3ClipConvert.ToId(LDownTrace.C.Normal) * -FGravityNormal) > MIN_WALK_NORMAL) then
        begin
          // if moved the entire distance
          if LStepTrace.Fraction >= 1.0 then
          begin
            // the original sets time_left to 0 here: the loop ends anyway
            FCurrent.StepUp := FCurrent.StepUp -
              (TD3ClipConvert.ToId(LDownTrace.EndPos) - FCurrent.Origin) * FGravityNormal;
            FCurrent.Origin := TD3ClipConvert.ToId(LDownTrace.EndPos);
            FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_STEPPED_UP;
            FCurrent.Velocity := FCurrent.Velocity * PM_STEPSCALE;
            Break;
          end;

          // if the move is further when stepping up
          if LStepTrace.Fraction > LTrace.Fraction then
          begin
            LTimeLeft := LTimeLeft - LTimeLeft * LStepTrace.Fraction;
            FCurrent.StepUp := FCurrent.StepUp -
              (TD3ClipConvert.ToId(LDownTrace.EndPos) - FCurrent.Origin) * FGravityNormal;
            FCurrent.Origin := TD3ClipConvert.ToId(LDownTrace.EndPos);
            FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_STEPPED_UP;
            FCurrent.Velocity := FCurrent.Velocity * PM_STEPSCALE;
            LTrace := LStepTrace;
            LStepped := True;
          end;
        end;
      end;
    end;

    // if we can push other entities and not blocked by the world (a host without gameLocal.push pushes nothing: the
    // branch is skipped, as before idPush was ported)
    if APush and (LTrace.C.EntityNum <> D3_ENTITYNUM_WORLD) and Assigned(FHost.ClipTranslationalPush) then
    begin
      FBody.SetPosition(FCurrent.Origin, FBody.GetAxis);
      // clip movement, only push idMoveables, don't push entities the player is standing on; apply impact to pushed
      // objects
      LTotalMass := FHost.ClipTranslationalPush(LTrace, D3_PUSHFL_CLIP or D3_PUSHFL_ONLYMOVEABLE or
        D3_PUSHFL_NOGROUNDENTITIES or D3_PUSHFL_APPLYIMPULSE, LEnd, LEnd - FCurrent.Origin);
      if LTotalMass > 0.0 then
        // decrease velocity based on the total mass of the objects being pushed ?
        FCurrent.Velocity := FCurrent.Velocity * (1.0 - TIdMath.ClampFloat(0.0, PUSH_MASS_LIMIT,
          LTotalMass - PUSH_MASS_FREE) * PUSH_MASS_SCALE);
      FCurrent.Origin := TD3ClipConvert.ToId(LTrace.EndPos);
      LTimeLeft := LTimeLeft - LTimeLeft * LTrace.Fraction;
      // if moved the entire distance
      if LTrace.Fraction >= 1.0 then
        Break;
    end;

    if not LStepped then
      // let the entity know about the collision
      FOwner.Collide(LTrace, FCurrent.Velocity);

    if LNumPlanes >= MAX_CLIP_PLANES then
    begin
      // MrElusive: I think we have some relatively high poly LWO models with a lot of slanted tris
      // where it may hit the max clip planes
      FCurrent.Velocity.Zero;
      Exit(True);
    end;

    //
    // if this is the same plane we hit before, nudge velocity
    // out along it, which fixes some epsilon issues with
    // non-axial planes
    //
    LNormal := TD3ClipConvert.ToId(LTrace.C.Normal);
    LSamePlane := False;
    for LIndex := 0 to LNumPlanes - 1 do
      if (LNormal * LPlanes[LIndex]) > D3_SAME_PLANE then
      begin
        FCurrent.Velocity := FCurrent.Velocity + LNormal;
        LSamePlane := True;
        Break;
      end;
    if LSamePlane then
    begin
      Inc(LBumpCount);
      Continue;
    end;
    LPlanes[LNumPlanes] := LNormal;
    Inc(LNumPlanes);

    //
    // modify velocity so it parallels all of the clip planes
    //

    // find a plane that it enters
    for LIndex := 0 to LNumPlanes - 1 do
    begin
      LInto := FCurrent.Velocity * LPlanes[LIndex];
      if LInto >= D3_INTO_PLANE then
        // move doesn't interact with the plane
        Continue;

      // slide along the plane
      LClipVelocity := FCurrent.Velocity;
      ProjectOntoPlane(LClipVelocity, LPlanes[LIndex]);

      // slide along the plane
      LEndClipVelocity := LEndVelocity;
      ProjectOntoPlane(LEndClipVelocity, LPlanes[LIndex]);

      // see if there is a second plane that the new move enters
      for LOther := 0 to LNumPlanes - 1 do
      begin
        if LOther = LIndex then
          Continue;
        if (LClipVelocity * LPlanes[LOther]) >= D3_INTO_PLANE then
          // move doesn't interact with the plane
          Continue;

        // try clipping the move to the plane
        ProjectOntoPlane(LClipVelocity, LPlanes[LOther]);
        ProjectOntoPlane(LEndClipVelocity, LPlanes[LOther]);

        // see if it goes back into the first clip plane
        if (LClipVelocity * LPlanes[LIndex]) >= 0 then
          Continue;

        // slide the original velocity along the crease
        LDirection := LPlanes[LIndex].Cross(LPlanes[LOther]);
        LDirection.Normalize;
        LDistance := LDirection * FCurrent.Velocity;
        LClipVelocity := LDistance * LDirection;

        LDirection := LPlanes[LIndex].Cross(LPlanes[LOther]);
        LDirection.Normalize;
        LDistance := LDirection * LEndVelocity;
        LEndClipVelocity := LDistance * LDirection;

        // see if there is a third plane the the new move enters
        LThirdPlane := False;
        for LThird := 0 to LNumPlanes - 1 do
        begin
          if (LThird = LIndex) or (LThird = LOther) then
            Continue;
          if (LClipVelocity * LPlanes[LThird]) >= D3_INTO_PLANE then
            // move doesn't interact with the plane
            Continue;
          LThirdPlane := True;
          Break;
        end;
        if LThirdPlane then
        begin
          // stop dead at a tripple plane interaction
          FCurrent.Velocity.Zero;
          Exit(True);
        end;
      end;

      // if we have fixed all interactions, try another move
      FCurrent.Velocity := LClipVelocity;
      LEndVelocity := LEndClipVelocity;
      Break;
    end;
    Inc(LBumpCount);
  end;

  // step down
  if AStepDown and FGroundPlane then
  begin
    LStepEnd := MulAdd(FCurrent.Origin, FMaxStepHeight, FGravityNormal);
    Trace(LDownTrace, FCurrent.Origin, LStepEnd);
    if (LDownTrace.Fraction > D3_STEP_DOWN_FRACTION) and (LDownTrace.Fraction < 1.0) then
    begin
      FCurrent.StepUp := FCurrent.StepUp -
        (TD3ClipConvert.ToId(LDownTrace.EndPos) - FCurrent.Origin) * FGravityNormal;
      FCurrent.Origin := TD3ClipConvert.ToId(LDownTrace.EndPos);
      FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_STEPPED_DOWN;
      FCurrent.Velocity := FCurrent.Velocity * PM_STEPSCALE;
    end;
  end;

  if AGravity then
    FCurrent.Velocity := LEndVelocity;

  // come to a dead stop when the velocity orthogonal to the gravity flipped
  LClipVelocity := RemoveAlong(FCurrent.Velocity, FGravityNormal);
  LEndClipVelocity := RemoveAlong(LEndVelocity, FGravityNormal);
  if LClipVelocity * LEndClipVelocity < 0.0 then
    FCurrent.Velocity := AlongOnly(FCurrent.Velocity, FGravityNormal);

  LFixed := LBumpCount = 0;
  Result := LFixed;
end;

procedure TD3PhysicsPlayer.Friction;
var
  LVelocity: TIdVec3;
  LSpeed, LNewSpeed, LControl, LDrop: Single;
begin
  LVelocity := FCurrent.Velocity;
  if FWalking then
    // ignore slope movement, remove all velocity in gravity direction (the original adds it)
    LVelocity := LVelocity + AlongOnly(LVelocity, FGravityNormal);

  LSpeed := LVelocity.Length;
  if LSpeed < 1.0 then
  begin
    // remove all movement orthogonal to gravity, allows for sinking underwater
    if Abs(FCurrent.Velocity * FGravityNormal) < D3_SINK_EPSILON then
      FCurrent.Velocity.Zero
    else
      FCurrent.Velocity := AlongOnly(FCurrent.Velocity, FGravityNormal);
    // FIXME: still have z friction underwater?
    Exit;
  end;

  LDrop := 0;

  if FCurrent.MovementType = D3_PM_SPECTATOR then
    // spectator friction
    LDrop := LDrop + LSpeed * PM_FLYFRICTION * FFrameTime
  else if FWalking and (FWaterLevel <= D3_WATERLEVEL_FEET) then
  begin
    // apply ground friction; no friction on slick surfaces
    if not HasSurfaceFlag(FGroundMaterial, SURF_SLICK) then
    begin
      // if getting knocked back, no friction
      if (FCurrent.MovementFlags and D3_PMF_TIME_KNOCKBACK) = 0 then
      begin
        if LSpeed < PM_STOPSPEED then
          LControl := PM_STOPSPEED
        else
          LControl := LSpeed;
        LDrop := LDrop + LControl * PM_FRICTION * FFrameTime;
      end;
    end;
  end
  else if FWaterLevel <> 0 then
    // apply water friction even if just wading
    LDrop := LDrop + LSpeed * PM_WATERFRICTION * FWaterLevel * FFrameTime
  else
    // apply air friction
    LDrop := LDrop + LSpeed * PM_AIRFRICTION * FFrameTime;

  // scale the velocity
  LNewSpeed := LSpeed - LDrop;
  if LNewSpeed < 0 then
    LNewSpeed := 0;
  FCurrent.Velocity := FCurrent.Velocity * (LNewSpeed / LSpeed);
end;

procedure TD3PhysicsPlayer.WaterJumpMove;
begin
  // waterjump has no control, but falls
  SlideMove(True, True, False, False);

  // add gravity (the original adds the normal of the gravity)
  FCurrent.Velocity := MulAdd(FCurrent.Velocity, FFrameTime, FGravityNormal);
  // if falling down
  if FCurrent.Velocity * FGravityNormal > 0.0 then
  begin
    // cancel as soon as we are falling down again
    FCurrent.MovementFlags := FCurrent.MovementFlags and not D3_PMF_ALL_TIMES;
    FCurrent.MovementTime := 0;
  end;
end;

procedure TD3PhysicsPlayer.WaterMove;
var
  LWishVelocity, LWishDir: TIdVec3;
  LWishSpeed, LScale, LVelocity: Single;
begin
  if CheckWaterJump then
  begin
    WaterJumpMove;
    Exit;
  end;

  Friction;

  LScale := CmdScale;

  // user intentions
  if LScale = 0 then
    // sink towards bottom
    LWishVelocity := FGravityNormal * 60
  else
  begin
    LWishVelocity := LScale * (FViewForward * FCommand.ForwardMove + FViewRight * FCommand.RightMove);
    LWishVelocity := LWishVelocity - LScale * FGravityNormal * FCommand.UpMove;
  end;

  LWishDir := LWishVelocity;
  LWishSpeed := LWishDir.Normalize;

  if LWishSpeed > FPlayerSpeed * PM_SWIMSCALE then
    LWishSpeed := FPlayerSpeed * PM_SWIMSCALE;

  Accelerate(LWishDir, LWishSpeed, PM_WATERACCELERATE);

  // make sure we can go up slopes easily under water
  if FGroundPlane and ((FCurrent.Velocity * GroundNormal) < 0.0) then
  begin
    LVelocity := FCurrent.Velocity.Length;
    // slide along the ground plane
    ProjectOntoPlane(FCurrent.Velocity, GroundNormal);

    FCurrent.Velocity.Normalize;
    FCurrent.Velocity := FCurrent.Velocity * LVelocity;
  end;

  SlideMove(False, True, False, False);
end;

procedure TD3PhysicsPlayer.AirMove;
var
  LWishVelocity, LWishDir: TIdVec3;
  LWishSpeed, LScale: Single;
begin
  Friction;

  LScale := CmdScale;

  // project moves down to flat plane
  FViewForward := RemoveAlong(FViewForward, FGravityNormal);
  FViewRight := RemoveAlong(FViewRight, FGravityNormal);
  FViewForward.Normalize;
  FViewRight.Normalize;

  LWishVelocity := FViewForward * FCommand.ForwardMove + FViewRight * FCommand.RightMove;
  LWishVelocity := RemoveAlong(LWishVelocity, FGravityNormal);
  LWishDir := LWishVelocity;
  LWishSpeed := LWishDir.Normalize;
  LWishSpeed := LWishSpeed * LScale;

  // not on ground, so little effect on velocity
  Accelerate(LWishDir, LWishSpeed, PM_AIRACCELERATE);

  // we may have a ground plane that is very steep, even
  // though we don't have a groundentity
  // slide along the steep plane
  if FGroundPlane then
    ProjectOntoPlane(FCurrent.Velocity, GroundNormal);

  SlideMove(True, False, False, False);
end;

procedure TD3PhysicsPlayer.WalkMove;
var
  LWishVelocity, LWishDir: TIdVec3;
  LWishSpeed, LScale, LAccelerate: Single;
  LOldVelocity, LVelocity: TIdVec3;
  LOldVel, LNewVel: Single;
  LWaterScale: Single;
  LSlick: Boolean;
begin
  if (FWaterLevel > D3_WATERLEVEL_WAIST) and ((FViewForward * GroundNormal) > 0.0) then
  begin
    // begin swimming
    WaterMove;
    Exit;
  end;

  if CheckJump then
  begin
    // jumped away
    if FWaterLevel > D3_WATERLEVEL_FEET then
      WaterMove
    else
      AirMove;
    Exit;
  end;

  Friction;

  LScale := CmdScale;

  // project moves down to flat plane
  FViewForward := RemoveAlong(FViewForward, FGravityNormal);
  FViewRight := RemoveAlong(FViewRight, FGravityNormal);

  // project the forward and right directions onto the ground plane
  ProjectOntoPlane(FViewForward, GroundNormal);
  ProjectOntoPlane(FViewRight, GroundNormal);
  //
  FViewForward.Normalize;
  FViewRight.Normalize;

  LWishVelocity := FViewForward * FCommand.ForwardMove + FViewRight * FCommand.RightMove;
  LWishDir := LWishVelocity;
  LWishSpeed := LWishDir.Normalize;
  LWishSpeed := LWishSpeed * LScale;

  // clamp the speed lower if wading or walking on the bottom
  if FWaterLevel <> 0 then
  begin
    LWaterScale := FWaterLevel / 3.0;
    LWaterScale := 1.0 - (1.0 - PM_SWIMSCALE) * LWaterScale;
    if LWishSpeed > FPlayerSpeed * LWaterScale then
      LWishSpeed := FPlayerSpeed * LWaterScale;
  end;

  // when a player gets hit, they temporarily lose full control, which allows them to be moved a bit
  LSlick := HasSurfaceFlag(FGroundMaterial, SURF_SLICK) or
    ((FCurrent.MovementFlags and D3_PMF_TIME_KNOCKBACK) <> 0);
  if LSlick then
    LAccelerate := PM_AIRACCELERATE
  else
    LAccelerate := PM_ACCELERATE;

  Accelerate(LWishDir, LWishSpeed, LAccelerate);

  if LSlick then
    FCurrent.Velocity := MulAdd(FCurrent.Velocity, FFrameTime, FGravityVector);

  LOldVelocity := FCurrent.Velocity;

  // slide along the ground plane
  ProjectOntoPlane(FCurrent.Velocity, GroundNormal);

  // if not clipped into the opposite direction
  if LOldVelocity * FCurrent.Velocity > 0.0 then
  begin
    LNewVel := FCurrent.Velocity.LengthSqr;
    if LNewVel > 1.0 then
    begin
      LOldVel := LOldVelocity.LengthSqr;
      if LOldVel > 1.0 then
        // don't decrease velocity when going up or down a slope
        FCurrent.Velocity := FCurrent.Velocity * TIdMath.Sqrt(LOldVel / LNewVel);
    end;
  end;

  // don't do anything if standing still
  LVelocity := RemoveAlong(FCurrent.Velocity, FGravityNormal);
  if LVelocity.LengthSqr = 0 then
    Exit;

  // gameLocal.push.InitSavingPushedEntityPositions: nothing is pushed

  SlideMove(False, True, True, True);
end;

procedure TD3PhysicsPlayer.DeadMove;
var
  LForward: Single;
begin
  if not FWalking then
    Exit;

  // extra friction
  LForward := FCurrent.Velocity.Length;
  LForward := LForward - 20;
  if LForward <= 0 then
    FCurrent.Velocity.Zero
  else
  begin
    FCurrent.Velocity.Normalize;
    FCurrent.Velocity := FCurrent.Velocity * LForward;
  end;
end;

procedure TD3PhysicsPlayer.NoclipMove;
var
  LSpeed, LDrop, LNewSpeed, LStopSpeed, LScale, LWishSpeed: Single;
  LWishDir: TIdVec3;
begin
  // friction
  LSpeed := FCurrent.Velocity.Length;
  if LSpeed < 20.0 then
    FCurrent.Velocity.Zero
  else
  begin
    LStopSpeed := FPlayerSpeed * D3_NOCLIP_STOP;
    if LSpeed < LStopSpeed then
      LSpeed := LStopSpeed;
    LDrop := LSpeed * PM_NOCLIPFRICTION * FFrameTime;

    // scale the velocity
    LNewSpeed := LSpeed - LDrop;
    if LNewSpeed < 0 then
      LNewSpeed := 0;

    FCurrent.Velocity := FCurrent.Velocity * (LNewSpeed / LSpeed);
  end;

  // accelerate
  LScale := CmdScale;

  LWishDir := LScale * (FViewForward * FCommand.ForwardMove + FViewRight * FCommand.RightMove);
  LWishDir := LWishDir - LScale * FGravityNormal * FCommand.UpMove;
  LWishSpeed := LWishDir.Normalize;
  LWishSpeed := LWishSpeed * LScale;

  Accelerate(LWishDir, LWishSpeed, PM_ACCELERATE);

  // move
  FCurrent.Origin := MulAdd(FCurrent.Origin, FFrameTime, FCurrent.Velocity);
end;

procedure TD3PhysicsPlayer.SpectatorMove;
var
  LWishVelocity, LWishDir: TIdVec3;
  LWishSpeed, LScale: Single;
begin
  // fly movement
  Friction;

  LScale := CmdScale;

  if LScale = 0 then
    LWishVelocity.Zero
  else
    LWishVelocity := LScale * (FViewForward * FCommand.ForwardMove + FViewRight * FCommand.RightMove);

  LWishDir := LWishVelocity;
  LWishSpeed := LWishDir.Normalize;

  Accelerate(LWishDir, LWishSpeed, PM_FLYACCELERATE);

  SlideMove(False, False, False, False);
end;

procedure TD3PhysicsPlayer.LadderMove;
var
  LWishVelocity, LRight: TIdVec3;
  LWishSpeed, LScale, LUpScale: Single;
begin
  // stick to the ladder
  LWishVelocity := -100.0 * FLadderNormal;
  FCurrent.Velocity := AlongOnly(FCurrent.Velocity, FGravityNormal) + LWishVelocity;

  LUpScale := (-FGravityNormal * FViewForward + D3_HALF) * D3_LADDER_UPSCALE;
  if LUpScale > 1.0 then
    LUpScale := 1.0
  else if LUpScale < -1.0 then
    LUpScale := -1.0;

  LScale := CmdScale;
  LWishVelocity := -D3_LADDER_UP * FGravityNormal * LUpScale * LScale * Single(FCommand.ForwardMove);

  // strafe
  if FCommand.RightMove <> 0 then
  begin
    // right vector orthogonal to gravity
    LRight := RemoveAlong(FViewRight, FGravityNormal);
    // project right vector into ladder plane
    LRight := RemoveAlong(LRight, FLadderNormal);
    LRight.Normalize;

    // if we are looking away from the ladder, reverse the right vector
    if FLadderNormal * FViewForward > 0.0 then
      LRight := -LRight;
    LWishVelocity := LWishVelocity + 2.0 * LRight * LScale * Single(FCommand.RightMove);
  end;

  // up down movement
  if FCommand.UpMove <> 0 then
    LWishVelocity := LWishVelocity + -D3_HALF * FGravityNormal * LScale * Single(FCommand.UpMove);

  // do strafe friction
  Friction;

  // accelerate
  LWishSpeed := LWishVelocity.Normalize;
  Accelerate(LWishVelocity, LWishSpeed, PM_ACCELERATE);

  // cap the vertical velocity
  LUpScale := FCurrent.Velocity * -FGravityNormal;
  if LUpScale < -PM_LADDERSPEED then
    FCurrent.Velocity := FCurrent.Velocity + FGravityNormal * (LUpScale + PM_LADDERSPEED)
  else if LUpScale > PM_LADDERSPEED then
    FCurrent.Velocity := FCurrent.Velocity + FGravityNormal * (LUpScale - PM_LADDERSPEED);

  if (LWishVelocity * FGravityNormal) = 0.0 then
  begin
    if FCurrent.Velocity * FGravityNormal < 0.0 then
    begin
      FCurrent.Velocity := MulAdd(FCurrent.Velocity, FFrameTime, FGravityVector);
      if FCurrent.Velocity * FGravityNormal > 0.0 then
        FCurrent.Velocity := FCurrent.Velocity - AlongOnly(FCurrent.Velocity, FGravityNormal);
    end
    else
    begin
      FCurrent.Velocity := MulAdd(FCurrent.Velocity, -FFrameTime, FGravityVector);
      if FCurrent.Velocity * FGravityNormal < 0.0 then
        FCurrent.Velocity := FCurrent.Velocity - AlongOnly(FCurrent.Velocity, FGravityNormal);
    end;
  end;

  SlideMove(False, FCommand.ForwardMove > 0, False, False);
end;

procedure TD3PhysicsPlayer.CorrectAllSolid(var ATrace: TCollisionTrace; const AContents: Integer);
begin
  // FIXME: jitter around to find a free spot ?
  if ATrace.Fraction >= 1.0 then
  begin
    ATrace := Default(TCollisionTrace);
    ATrace.EndPos := TD3ClipConvert.ToGeo(FCurrent.Origin);
    ATrace.EndAxis := TD3ClipConvert.ToGeo(FClipModelAxis);
    ATrace.Fraction := 0.0;
    ATrace.C.Dist := FCurrent.Origin.Z;
    ATrace.C.Normal := TGeoVec3.Make(0, 0, 1);
    ATrace.C.Point := TD3ClipConvert.ToGeo(FCurrent.Origin);
    ATrace.C.EntityNum := D3_ENTITYNUM_WORLD;
    ATrace.C.Id := 0;
    ATrace.C.ContactType := TContactType.ctTrmVertex;
    ATrace.C.Material := nil;
    ATrace.C.Contents := AContents;
  end;
end;

procedure TD3PhysicsPlayer.CheckGround;
var
  LIndex, LContents: Integer;
  LHadGroundContacts: Boolean;
  LNormal: TIdVec3;
begin
  LHadGroundContacts := HasGroundContacts;

  // set the clip model origin before getting the contacts
  FBody.SetPosition(FCurrent.Origin, FBody.GetAxis);

  EvaluateContacts;

  // setup a ground trace from the contacts
  FGroundTrace.EndPos := TD3ClipConvert.ToGeo(FCurrent.Origin);
  FGroundTrace.EndAxis := TD3ClipConvert.ToGeo(FBody.GetAxis);
  if FContacts.Count > 0 then
  begin
    FGroundTrace.Fraction := 0.0;
    FGroundTrace.C := FContacts[0];
    LNormal := TD3ClipConvert.ToId(FGroundTrace.C.Normal);
    for LIndex := 1 to FContacts.Count - 1 do
      LNormal := LNormal + TD3ClipConvert.ToId(FContacts[LIndex].Normal);
    LNormal.Normalize;
    FGroundTrace.C.Normal := TD3ClipConvert.ToGeo(LNormal);
  end
  else
    FGroundTrace.Fraction := 1.0;

  LContents := FBody.Contents(FCurrent.Origin, -1);
  if (LContents and CONTENTS_SOLID) <> 0 then
    // do something corrective if stuck in solid
    CorrectAllSolid(FGroundTrace, LContents);

  // if the trace didn't hit anything, we are in free fall
  if FGroundTrace.Fraction = 1.0 then
  begin
    FGroundPlane := False;
    FWalking := False;
    FGroundEntityNumber := D3_ENTITYNUM_NONE;
    Exit;
  end;

  FGroundMaterial := FGroundTrace.C.Material;
  FGroundEntityNumber := FGroundTrace.C.EntityNum;

  // check if getting thrown off the ground
  if ((FCurrent.Velocity * -FGravityNormal) > 0.0) and ((FCurrent.Velocity * GroundNormal) > 10.0) then
  begin
    FGroundPlane := False;
    FWalking := False;
    Exit;
  end;

  // slopes that are too steep will not be considered onground
  if (GroundNormal * -FGravityNormal) < MIN_WALK_NORMAL then
  begin
    // FIXME: if they can't slide down the slope, let them walk (sharp crevices)

    // make sure we don't die from sliding down a steep slope
    if FCurrent.Velocity * FGravityNormal > 150.0 then
      FCurrent.Velocity := FCurrent.Velocity - (FCurrent.Velocity * FGravityNormal - 150.0) * FGravityNormal;

    FGroundPlane := True;
    FWalking := False;
    Exit;
  end;

  FGroundPlane := True;
  FWalking := True;

  // hitting solid ground will end a waterjump
  if (FCurrent.MovementFlags and D3_PMF_TIME_WATERJUMP) <> 0 then
  begin
    FCurrent.MovementFlags := FCurrent.MovementFlags and not (D3_PMF_TIME_WATERJUMP or D3_PMF_TIME_LAND);
    FCurrent.MovementTime := 0;
  end;

  // if the player didn't have ground contacts the previous frame
  if not LHadGroundContacts then
  begin
    // don't do landing time if we were just going down a slope
    if (FCurrent.Velocity * -FGravityNormal) < -200.0 then
    begin
      // don't allow another jump for a little while
      FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_TIME_LAND;
      FCurrent.MovementTime := 250;
    end;
  end;

  // let the entity know about the collision
  FOwner.Collide(FGroundTrace, FCurrent.Velocity);

  // the impulse on the ground entity (none for the world)
  FOwner.ImpactGround(FGroundTrace, FCurrent.Velocity);
end;

procedure TD3PhysicsPlayer.CheckDuck;
var
  LTrace: TCollisionTrace;
  LEnd: TIdVec3;
  LBounds: TGeoBounds;
  LMaxZ: Single;
begin
  if FCurrent.MovementType = D3_PM_DEAD then
    LMaxZ := FSettings.DeadHeight
  else
  begin
    // stand up when up against a ladder
    if (FCommand.UpMove < 0) and not FLadder then
      // duck
      FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_DUCKED
    else if (FCurrent.MovementFlags and D3_PMF_DUCKED) <> 0 then
    begin
      // stand up if possible: try to stand up
      LEnd := MulAdd(FCurrent.Origin, -(FSettings.NormalHeight - FSettings.CrouchHeight), FGravityNormal);
      Trace(LTrace, FCurrent.Origin, LEnd);
      if LTrace.Fraction >= 1.0 then
        FCurrent.MovementFlags := FCurrent.MovementFlags and not D3_PMF_DUCKED;
    end;

    if (FCurrent.MovementFlags and D3_PMF_DUCKED) <> 0 then
    begin
      FPlayerSpeed := FCrouchSpeed;
      LMaxZ := FSettings.CrouchHeight;
    end
    else
      LMaxZ := FSettings.NormalHeight;
  end;
  // if the clipModel height should change
  LBounds := FBody.GetBounds;
  if LBounds.Maxs.Z <> LMaxZ then
  begin
    LBounds.Maxs.Z := LMaxZ;
    FBody.SetBounds(LBounds);
  end;
end;

procedure TD3PhysicsPlayer.CheckLadder;
var
  LForward, LStart, LEnd: TIdVec3;
  LTrace: TCollisionTrace;
  LTraceDistance: Single;
begin
  if FCurrent.MovementTime <> 0 then
    Exit;

  // if on the ground moving backwards
  if FWalking and (FCommand.ForwardMove <= 0) then
    Exit;

  // forward vector orthogonal to gravity
  LForward := RemoveAlong(FViewForward, FGravityNormal);
  LForward.Normalize;

  if FWalking then
    // don't want to get sucked towards the ladder when still walking
    LTraceDistance := 1.0
  else
    LTraceDistance := 48.0;

  LEnd := MulAdd(FCurrent.Origin, LTraceDistance, LForward);
  Trace(LTrace, FCurrent.Origin, LEnd);

  // if near a surface
  if LTrace.Fraction < 1.0 then
  begin
    // if a ladder surface
    if HasSurfaceFlag(LTrace.C.Material, SURF_LADDER) then
    begin
      // check a step height higher
      LEnd := MulAdd(FCurrent.Origin, -(FMaxStepHeight * D3_THREE_QUARTERS), FGravityNormal);
      Trace(LTrace, FCurrent.Origin, LEnd);
      LStart := TD3ClipConvert.ToId(LTrace.EndPos);
      LEnd := MulAdd(LStart, LTraceDistance, LForward);
      Trace(LTrace, LStart, LEnd);

      // if also near a surface a step height higher
      if LTrace.Fraction < 1.0 then
      begin
        // if it also is a ladder surface
        if HasSurfaceFlag(LTrace.C.Material, SURF_LADDER) then
        begin
          FLadder := True;
          FLadderNormal := TD3ClipConvert.ToId(LTrace.C.Normal);
        end;
      end;
    end;
  end;
end;

function TD3PhysicsPlayer.CheckJump: Boolean;
var
  LAddVelocity: TIdVec3;
begin
  if FCommand.UpMove < 10 then
    // not holding jump
    Exit(False);

  // must wait for jump to be released
  if (FCurrent.MovementFlags and D3_PMF_JUMP_HELD) <> 0 then
    Exit(False);

  // don't jump if we can't stand up
  if (FCurrent.MovementFlags and D3_PMF_DUCKED) <> 0 then
    Exit(False);

  // jumping away
  FGroundPlane := False;
  FWalking := False;
  FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_JUMP_HELD or D3_PMF_JUMPED;

  LAddVelocity := 2.0 * FMaxJumpHeight * -FGravityVector;
  LAddVelocity := LAddVelocity * TIdMath.Sqrt(LAddVelocity.Normalize);
  FCurrent.Velocity := FCurrent.Velocity + LAddVelocity;

  Result := True;
end;

function TD3PhysicsPlayer.CheckWaterJump: Boolean;
var
  LSpot, LFlatForward: TIdVec3;
  LContents: Integer;
begin
  if FCurrent.MovementTime <> 0 then
    Exit(False);

  // check for water jump
  if FWaterLevel <> D3_WATERLEVEL_WAIST then
    Exit(False);

  LFlatForward := RemoveAlong(FViewForward, FGravityNormal);
  LFlatForward.Normalize;

  LSpot := MulAdd(FCurrent.Origin, 30.0, LFlatForward);
  LSpot := MulAdd(LSpot, -4.0, FGravityNormal);
  LContents := FBody.PointContents(LSpot, -1);
  if (LContents and CONTENTS_SOLID) = 0 then
    Exit(False);

  LSpot := MulAdd(LSpot, -16.0, FGravityNormal);
  LContents := FBody.PointContents(LSpot, -1);
  if LContents <> 0 then
    Exit(False);

  // jump out of water
  FCurrent.Velocity := 200.0 * FViewForward - 350.0 * FGravityNormal;
  FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_TIME_WATERJUMP;
  FCurrent.MovementTime := 2000;

  Result := True;
end;

procedure TD3PhysicsPlayer.SetWaterLevel;
var
  LPoint: TIdVec3;
  LBounds: TGeoBounds;
  LContents: Integer;
begin
  //
  // get waterlevel, accounting for ducking
  //
  FWaterLevel := D3_WATERLEVEL_NONE;
  FWaterType := 0;

  LBounds := FBody.GetBounds;

  // check at feet level
  LPoint := MulAdd(FCurrent.Origin, -(LBounds.Mins.Z + 1.0), FGravityNormal);
  LContents := FBody.PointContents(LPoint, -1);
  if (LContents and CONTENTS_WATER) <> 0 then
  begin
    FWaterType := LContents;
    FWaterLevel := D3_WATERLEVEL_FEET;

    // check at waist level
    LPoint := MulAdd(FCurrent.Origin, -((LBounds.Maxs.Z - LBounds.Mins.Z) * D3_HALF), FGravityNormal);
    LContents := FBody.PointContents(LPoint, -1);
    if (LContents and CONTENTS_WATER) <> 0 then
    begin
      FWaterLevel := D3_WATERLEVEL_WAIST;

      // check at head level
      LPoint := MulAdd(FCurrent.Origin, -(LBounds.Maxs.Z - 1.0), FGravityNormal);
      LContents := FBody.PointContents(LPoint, -1);
      if (LContents and CONTENTS_WATER) <> 0 then
        FWaterLevel := D3_WATERLEVEL_HEAD;
    end;
  end;
end;

procedure TD3PhysicsPlayer.DropTimers;
begin
  // drop misc timing counter
  if FCurrent.MovementTime <> 0 then
  begin
    if FFrameMsec >= FCurrent.MovementTime then
    begin
      FCurrent.MovementFlags := FCurrent.MovementFlags and not D3_PMF_ALL_TIMES;
      FCurrent.MovementTime := 0;
    end
    else
      FCurrent.MovementTime := FCurrent.MovementTime - FFrameMsec;
  end;
end;

procedure TD3PhysicsPlayer.MovePlayer(const AMsec: Integer);
var
  LForward: TIdVec3;
begin
  FWalking := False;
  FGroundPlane := False;
  FLadder := False;

  // determine the time
  FFrameMsec := AMsec;
  FFrameTime := FFrameMsec * D3_MS2SEC;

  // default speed
  FPlayerSpeed := FWalkSpeed;

  // remove jumped and stepped up flag
  FCurrent.MovementFlags := FCurrent.MovementFlags and not (D3_PMF_JUMPED or D3_PMF_STEPPED_UP or
    D3_PMF_STEPPED_DOWN);
  FCurrent.StepUp := 0.0;

  if FCommand.UpMove < 10 then
    // not holding jump
    FCurrent.MovementFlags := FCurrent.MovementFlags and not D3_PMF_JUMP_HELD;

  // if no movement at all
  if FCurrent.MovementType = D3_PM_FREEZE then
    Exit;

  // move the player velocity into the frame of a pusher
  FCurrent.Velocity := FCurrent.Velocity - FCurrent.PushVelocity;

  // view vectors (idVec3 *= idMat3: the vector times the transpose)
  LForward := FViewAngles.ToForward;
  FViewForward.X := FClipModelAxis.Rows[0].X * LForward.X + FClipModelAxis.Rows[1].X * LForward.Y +
    FClipModelAxis.Rows[2].X * LForward.Z;
  FViewForward.Y := FClipModelAxis.Rows[0].Y * LForward.X + FClipModelAxis.Rows[1].Y * LForward.Y +
    FClipModelAxis.Rows[2].Y * LForward.Z;
  FViewForward.Z := FClipModelAxis.Rows[0].Z * LForward.X + FClipModelAxis.Rows[1].Z * LForward.Y +
    FClipModelAxis.Rows[2].Z * LForward.Z;
  FViewRight := FGravityNormal.Cross(FViewForward);
  FViewRight.Normalize;

  // fly in spectator mode
  if FCurrent.MovementType = D3_PM_SPECTATOR then
  begin
    SpectatorMove;
    DropTimers;
    Exit;
  end;

  // special no clip mode
  if FCurrent.MovementType = D3_PM_NOCLIP then
  begin
    NoclipMove;
    DropTimers;
    Exit;
  end;

  // no control when dead
  if FCurrent.MovementType = D3_PM_DEAD then
    FCommand := Default(TD3PlayerMoveCmd);

  // set watertype and waterlevel
  SetWaterLevel;

  // check for ground
  CheckGround;

  // check if up against a ladder
  CheckLadder;

  // set clip model size
  CheckDuck;

  // handle timers
  DropTimers;

  // move
  if FCurrent.MovementType = D3_PM_DEAD then
    // dead
    DeadMove
  else if FLadder then
    // going up or down a ladder
    LadderMove
  else if (FCurrent.MovementFlags and D3_PMF_TIME_WATERJUMP) <> 0 then
    // jumping out of water
    WaterJumpMove
  else if FWaterLevel > 1 then
    // swimming
    WaterMove
  else if FWalking then
    // walking on ground
    WalkMove
  else
    // airborne
    AirMove;

  // set watertype, waterlevel and groundentity
  SetWaterLevel;
  CheckGround;

  // move the player velocity back into the world frame
  FCurrent.Velocity := FCurrent.Velocity + FCurrent.PushVelocity;
  FCurrent.PushVelocity.Zero;
end;

{ contacts }

procedure TD3PhysicsPlayer.ClearContacts;
begin
  FOwner.ContactsCleared(FContacts);
  FContacts.Clear;
end;

function TD3PhysicsPlayer.EvaluateContacts: Boolean;
begin
  // idPhysics_Actor::EvaluateContacts: get all the ground contacts
  ClearContacts;
  FBody.Contacts(FContacts, MAX_GROUND_CONTACTS, FGravityNormal, CONTACT_EPSILON, FClipMask);
  FOwner.ContactsAdded(FContacts);
  Result := FContacts.Count <> 0;
end;

function TD3PhysicsPlayer.HasGroundContacts: Boolean;
var
  LContact: TContactInfo;
begin
  for LContact in FContacts do
    if TD3ClipConvert.ToId(LContact.Normal) * -FGravityNormal > 0.0 then
      Exit(True);
  Result := False;
end;

function TD3PhysicsPlayer.GetNumContacts: Integer;
begin
  Result := FContacts.Count;
end;

function TD3PhysicsPlayer.GetContact(const AIndex: Integer): TContactInfo;
begin
  Result := FContacts[AIndex];
end;

procedure TD3PhysicsPlayer.AddContactEntity(const AEntity: TObject);
begin
  FOwner.AddContactEntity(AEntity);
end;

procedure TD3PhysicsPlayer.RemoveContactEntity(const AEntity: TObject);
begin
  FOwner.RemoveContactEntity(AEntity);
end;

{ the setters and getters }

procedure TD3PhysicsPlayer.SetMass(const AMass: Single);
begin
  if AMass > 0 then
  begin
    FMass := AMass;
    FInverseMass := 1.0 / AMass;
  end;
end;

function TD3PhysicsPlayer.GetMass: Single;
begin
  Result := FMass;
end;

function TD3PhysicsPlayer.IsPushable: Boolean;
begin
  Result := not FHasMaster;
end;

procedure TD3PhysicsPlayer.SetClipMask(const AMask: Integer);
begin
  FClipMask := AMask;
end;

function TD3PhysicsPlayer.GetClipMask: Integer;
begin
  Result := FClipMask;
end;

procedure TD3PhysicsPlayer.SetGravity(const AGravity: TIdVec3);
begin
  FGravityVector := AGravity;
  FGravityNormal := AGravity;
  FGravityNormal.Normalize;
end;

function TD3PhysicsPlayer.GetGravity: TIdVec3;
begin
  Result := FGravityVector;
end;

function TD3PhysicsPlayer.GetGravityNormal: TIdVec3;
begin
  Result := FGravityNormal;
end;

procedure TD3PhysicsPlayer.SetClipModelAxis;
var
  LLeft, LDown: TIdVec3;
begin
  // align clip model to gravity direction
  if (FGravityNormal.Z = -1.0) or IsZero(FGravityNormal) then
    FClipModelAxis := TIdMat3.Identity
  else
  begin
    FClipModelAxis.Rows[2] := -FGravityNormal;
    FClipModelAxis.Rows[2].NormalVectors(LLeft, LDown);
    FClipModelAxis.Rows[0] := LLeft;
    FClipModelAxis.Rows[1] := -LDown;
  end;
  LinkAt(FBody.GetOrigin, FClipModelAxis);
end;

function TD3PhysicsPlayer.GetGravityAxis: TIdMat3;
begin
  Result := FClipModelAxis;
end;

procedure TD3PhysicsPlayer.SetSpeed(const AWalkSpeed, ACrouchSpeed: Single);
begin
  FWalkSpeed := AWalkSpeed;
  FCrouchSpeed := ACrouchSpeed;
end;

procedure TD3PhysicsPlayer.SetMaxStepHeight(const AHeight: Single);
begin
  FMaxStepHeight := AHeight;
end;

function TD3PhysicsPlayer.GetMaxStepHeight: Single;
begin
  Result := FMaxStepHeight;
end;

procedure TD3PhysicsPlayer.SetMaxJumpHeight(const AHeight: Single);
begin
  FMaxJumpHeight := AHeight;
end;

procedure TD3PhysicsPlayer.SetMovementType(const AType: Integer);
begin
  FCurrent.MovementType := AType;
end;

procedure TD3PhysicsPlayer.SetPlayerInput(const ACommand: TD3PlayerMoveCmd; const AViewAngles: TIdAngles);
begin
  FCommand := ACommand;
  // can't use cmd.angles cause of the delta_angles
  FViewAngles := AViewAngles;
end;

procedure TD3PhysicsPlayer.SetKnockBack(const AKnockBackTime: Integer);
begin
  if FCurrent.MovementTime <> 0 then
    Exit;
  FCurrent.MovementFlags := FCurrent.MovementFlags or D3_PMF_TIME_KNOCKBACK;
  FCurrent.MovementTime := AKnockBackTime;
end;

function TD3PhysicsPlayer.GetWaterLevel: Integer;
begin
  Result := FWaterLevel;
end;

function TD3PhysicsPlayer.GetWaterType: Integer;
begin
  Result := FWaterType;
end;

function TD3PhysicsPlayer.HasJumped: Boolean;
begin
  Result := (FCurrent.MovementFlags and D3_PMF_JUMPED) <> 0;
end;

function TD3PhysicsPlayer.HasSteppedUp: Boolean;
begin
  Result := (FCurrent.MovementFlags and (D3_PMF_STEPPED_UP or D3_PMF_STEPPED_DOWN)) <> 0;
end;

function TD3PhysicsPlayer.GetStepUp: Single;
begin
  Result := FCurrent.StepUp;
end;

function TD3PhysicsPlayer.IsCrouching: Boolean;
begin
  Result := (FCurrent.MovementFlags and D3_PMF_DUCKED) <> 0;
end;

function TD3PhysicsPlayer.OnLadder: Boolean;
begin
  Result := FLadder;
end;

function TD3PhysicsPlayer.GetLadderNormal: TIdVec3;
begin
  Result := FLadderNormal;
end;

function TD3PhysicsPlayer.PlayerGetOrigin: TIdVec3;
begin
  Result := FCurrent.Origin;
end;

function TD3PhysicsPlayer.GetState: TD3PlayerPState;
begin
  Result := FCurrent;
end;

function TD3PhysicsPlayer.IsWalking: Boolean;
begin
  Result := FWalking;
end;

function TD3PhysicsPlayer.HasGroundPlane: Boolean;
begin
  Result := FGroundPlane;
end;

function TD3PhysicsPlayer.GetGroundEntityNumber: Integer;
begin
  Result := FGroundEntityNumber;
end;

procedure TD3PhysicsPlayer.SetLinearVelocity(const AVelocity: TIdVec3);
begin
  FCurrent.Velocity := AVelocity;
end;

procedure TD3PhysicsPlayer.SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  SetLinearVelocity(AVelocity);
end;

function TD3PhysicsPlayer.GetBodyAngularVelocity(const AId: Integer): TIdVec3;
begin
  Result.Zero;
end;

procedure TD3PhysicsPlayer.SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  // idPhysics_Base: an actor does not rotate
end;

function TD3PhysicsPlayer.GetLinearVelocity: TIdVec3;
begin
  Result := FCurrent.Velocity;
end;

function TD3PhysicsPlayer.GetPushedLinearVelocity: TIdVec3;
begin
  Result := FCurrent.PushVelocity;
end;

procedure TD3PhysicsPlayer.ClearPushedVelocity;
begin
  FCurrent.PushVelocity.Zero;
end;

procedure TD3PhysicsPlayer.SetPushed(const ADeltaTime: Integer);
var
  LVelocity: TIdVec3;
  LDistance: Single;
begin
  // velocity with which the player is pushed
  LVelocity := (FCurrent.Origin - FSaved.Origin) / (ADeltaTime * D3_MS2SEC);

  // remove any downward push velocity
  LDistance := LVelocity * FGravityNormal;
  if LDistance > 0.0 then
    LVelocity := LVelocity - LDistance * FGravityNormal;

  FCurrent.PushVelocity := FCurrent.PushVelocity + LVelocity;
end;

procedure TD3PhysicsPlayer.SaveState;
begin
  FSaved := FCurrent;
end;

procedure TD3PhysicsPlayer.RestoreState;
begin
  FCurrent := FSaved;
  LinkAt(FCurrent.Origin, FBody.GetAxis);
  EvaluateContacts;
end;

procedure TD3PhysicsPlayer.Translate(const ATranslation: TIdVec3);
begin
  FCurrent.LocalOrigin := FCurrent.LocalOrigin + ATranslation;
  FCurrent.Origin := FCurrent.Origin + ATranslation;
  LinkAt(FCurrent.Origin, FBody.GetAxis);
end;

procedure TD3PhysicsPlayer.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  LRotation := ARotation;
  FCurrent.Origin := LRotation * FCurrent.Origin;
  if FHasMaster and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.LocalOrigin := (FCurrent.Origin - LMasterOrigin) * LMasterAxis.Transpose;
  end
  else
    FCurrent.LocalOrigin := FCurrent.Origin;
  LinkAt(FCurrent.Origin, FBody.GetAxis * LRotation.ToMat3);
end;

function TD3PhysicsPlayer.GetMasterDeltaYaw: Single;
begin
  Result := FMasterDeltaYaw;
end;

{ ID3Physics }

function TD3PhysicsPlayer.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
var
  LMasterOrigin, LOldOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FWaterLevel := D3_WATERLEVEL_NONE;
  FWaterType := 0;
  LOldOrigin := FCurrent.Origin;

  FBody.Unlink;

  // if bound to a master
  if FHasMaster and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.Origin := LMasterOrigin + FCurrent.LocalOrigin * LMasterAxis;
    LinkAt(FCurrent.Origin, FBody.GetAxis);
    FCurrent.Velocity := (FCurrent.Origin - LOldOrigin) / (ATimeStepMSec * D3_MS2SEC);
    FMasterDeltaYaw := FMasterYaw;
    FMasterYaw := LMasterAxis.Rows[0].ToYaw;
    FMasterDeltaYaw := FMasterYaw - FMasterDeltaYaw;
    Exit(True);
  end;

  FOwner.ActivateContactEntities;

  MovePlayer(ATimeStepMSec);

  LinkAt(FCurrent.Origin, FBody.GetAxis);

  if FBody.IsOutsideWorld then
    FOwner.Warning(AnsiString(Format(SOutsideWorld, [string(FOwner.GetName), string(FCurrent.Origin.ToString(0))])));

  Result := True;
end;

procedure TD3PhysicsPlayer.UpdateTime(const AEndTimeMSec: Integer);
begin
end;

function TD3PhysicsPlayer.GetTime: Integer;
begin
  if Assigned(FHost.GetTime) then
    Result := FHost.GetTime()
  else
    Result := 0;
end;

function TD3PhysicsPlayer.GetOrigin: TIdVec3;
begin
  Result := FBody.GetOrigin;
end;

procedure TD3PhysicsPlayer.SetOrigin(const AOrigin: TIdVec3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FCurrent.LocalOrigin := AOrigin;
  if FHasMaster and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.Origin := LMasterOrigin + AOrigin * LMasterAxis;
  end
  else
    FCurrent.Origin := AOrigin;
  // the original links at the given origin, also under a master
  LinkAt(AOrigin, FBody.GetAxis);
end;

function TD3PhysicsPlayer.GetAxis: TIdMat3;
begin
  Result := FBody.GetAxis;
end;

procedure TD3PhysicsPlayer.SetAxis(const AAxis: TIdMat3);
begin
  LinkAt(FBody.GetOrigin, AAxis);
end;

function TD3PhysicsPlayer.GetAbsBoundsMin: TIdVec3;
var
  LModel: TD3ClipModel;
begin
  LModel := FBody.GetClipModel;
  if Assigned(LModel) then
    Result := TD3ClipConvert.ToId(LModel.AbsBounds.Mins)
  else
    Result := FBody.GetOrigin + TD3ClipConvert.ToId(FBody.GetBounds.Mins);
end;

function TD3PhysicsPlayer.GetAbsBoundsMax: TIdVec3;
var
  LModel: TD3ClipModel;
begin
  LModel := FBody.GetClipModel;
  if Assigned(LModel) then
    Result := TD3ClipConvert.ToId(LModel.AbsBounds.Maxs)
  else
    Result := FBody.GetOrigin + TD3ClipConvert.ToId(FBody.GetBounds.Maxs);
end;

function TD3PhysicsPlayer.GetLinearEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsPlayer.GetAngularEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsPlayer.IsAtRest: Boolean;
begin
  Result := False;
end;

function TD3PhysicsPlayer.IsParametric: Boolean;
begin
  Result := False;
end;

procedure TD3PhysicsPlayer.SetClipModel(const AModel: TD3ClipModel);
begin
  // the clip model belongs to the body (idPlayer::SetClipModel makes it from the cvars)
  if Assigned(AModel) and (AModel <> FBody.GetClipModel) then
    AModel.Free;
end;

function TD3PhysicsPlayer.GetClipModel: TD3ClipModel;
begin
  Result := FBody.GetClipModel;
end;

function TD3PhysicsPlayer.GetNumClipModels: Integer;
begin
  Result := Ord(Assigned(FBody.GetClipModel));
end;

procedure TD3PhysicsPlayer.SetContents(const AContents: Integer);
begin
  FBody.SetContents(AContents);
end;

function TD3PhysicsPlayer.GetContents: Integer;
begin
  Result := FBody.GetContents;
end;

procedure TD3PhysicsPlayer.DisableClip;
var
  LModel: TD3ClipModel;
begin
  LModel := FBody.GetClipModel;
  if Assigned(LModel) then
    LModel.Disable;
end;

procedure TD3PhysicsPlayer.EnableClip;
var
  LModel: TD3ClipModel;
begin
  LModel := FBody.GetClipModel;
  if Assigned(LModel) then
    LModel.Enable;
end;

procedure TD3PhysicsPlayer.UnlinkClip;
begin
  FBody.Unlink;
end;

procedure TD3PhysicsPlayer.LinkClip;
begin
  LinkAt(FBody.GetOrigin, FBody.GetAxis);
end;

function TD3PhysicsPlayer.ClipContents(const AModel: TD3ClipModel): Integer;
begin
  Result := FBody.ClipContents(AModel);
end;

procedure TD3PhysicsPlayer.Activate;
begin
end;

procedure TD3PhysicsPlayer.SetMaster(const AHasMaster, AOrientated: Boolean);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if AHasMaster then
  begin
    if (not FHasMaster) and Assigned(FHost.GetMasterPosition) then
    begin
      // transform from world space to master space
      FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
      FCurrent.LocalOrigin := (FCurrent.Origin - LMasterOrigin) * LMasterAxis.Transpose;
      FHasMaster := True;
      FMasterYaw := LMasterAxis.Rows[0].ToYaw;
    end;
    ClearContacts;
  end
  else if FHasMaster then
    FHasMaster := False;
end;

{ ID3ImpactPhysics }

function TD3PhysicsPlayer.GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
begin
  Result := Default(TD3ImpactInfo);
  Result.InvMass := FInverseMass;
  Result.Velocity := FCurrent.Velocity;
end;

procedure TD3PhysicsPlayer.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
begin
  if FCurrent.MovementType <> D3_PM_NOCLIP then
    FCurrent.Velocity := MulAdd(FCurrent.Velocity, FInverseMass, AImpulse);
end;

{ the save }

class procedure TD3PhysicsPlayer.SavePState(const ASave: ID3SaveGame; const AState: TD3PlayerPState);
begin
  ASave.WriteVec3(AState.Origin);
  ASave.WriteVec3(AState.Velocity);
  ASave.WriteVec3(AState.LocalOrigin);
  ASave.WriteVec3(AState.PushVelocity);
  ASave.WriteFloat(AState.StepUp);
  ASave.WriteInt(AState.MovementType);
  ASave.WriteInt(AState.MovementFlags);
  ASave.WriteInt(AState.MovementTime);
end;

class function TD3PhysicsPlayer.RestorePState(const ARestore: ID3RestoreGame): TD3PlayerPState;
begin
  Result.Origin := ARestore.ReadVec3;
  Result.Velocity := ARestore.ReadVec3;
  Result.LocalOrigin := ARestore.ReadVec3;
  Result.PushVelocity := ARestore.ReadVec3;
  Result.StepUp := ARestore.ReadFloat;
  Result.MovementType := ARestore.ReadInt;
  Result.MovementFlags := ARestore.ReadInt;
  Result.MovementTime := ARestore.ReadInt;
end;

procedure TD3PhysicsPlayer.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  // idPhysics_Base (the entity is the owner of the physics: not written)
  ASave.WriteInt(FClipMask);
  ASave.WriteVec3(FGravityVector);
  ASave.WriteVec3(FGravityNormal);
  ASave.WriteInt(FContacts.Count);
  for LIndex := 0 to FContacts.Count - 1 do
    ASave.WriteContactInfo(FContacts[LIndex]);
  // idPhysics_Actor: the clip model as the place, the bounds and the contents of the box of the body
  ASave.WriteVec3(FBody.GetOrigin);
  ASave.WriteMat3(FBody.GetAxis);
  ASave.WriteBounds(FBody.GetBounds);
  ASave.WriteInt(FBody.GetContents);
  ASave.WriteMat3(FClipModelAxis);
  ASave.WriteFloat(FMass);
  ASave.WriteFloat(FInverseMass);
  ASave.WriteBool(FHasMaster);
  ASave.WriteFloat(FMasterYaw);
  ASave.WriteFloat(FMasterDeltaYaw);
  ASave.WriteInt(FGroundEntityNumber);
  // idPhysics_Player
  SavePState(ASave, FCurrent);
  SavePState(ASave, FSaved);
  ASave.WriteFloat(FWalkSpeed);
  ASave.WriteFloat(FCrouchSpeed);
  ASave.WriteFloat(FMaxStepHeight);
  ASave.WriteFloat(FMaxJumpHeight);
  ASave.WriteInt(FCommand.ForwardMove);
  ASave.WriteInt(FCommand.RightMove);
  ASave.WriteInt(FCommand.UpMove);
  ASave.WriteAngles(FViewAngles);
  ASave.WriteInt(FFrameMsec);
  ASave.WriteFloat(FFrameTime);
  ASave.WriteFloat(FPlayerSpeed);
  ASave.WriteVec3(FViewForward);
  ASave.WriteVec3(FViewRight);
  ASave.WriteBool(FWalking);
  ASave.WriteBool(FGroundPlane);
  // groundMaterial is the material of groundTrace (CheckGround): it is not written apart
  ASave.WriteTrace(FGroundTrace);
  ASave.WriteBool(FLadder);
  ASave.WriteVec3(FLadderNormal);
  ASave.WriteInt(FWaterLevel);
  ASave.WriteInt(FWaterType);
end;

procedure TD3PhysicsPlayer.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
  LCount: Integer;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  FClipMask := ARestore.ReadInt;
  FGravityVector := ARestore.ReadVec3;
  FGravityNormal := ARestore.ReadVec3;
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > MAX_SAVED_CONTACTS) then
    ARestore.Error(AnsiString(Format(SSaveContacts, [LCount])));
  FContacts.Clear;
  for LIndex := 1 to LCount do
    FContacts.Add(ARestore.ReadContactInfo);
  LOrigin := ARestore.ReadVec3;
  LAxis := ARestore.ReadMat3;
  FBody.SetBounds(ARestore.ReadBounds);
  FBody.SetContents(ARestore.ReadInt);
  // the clip model goes back where it was, linked as the physics links it
  LinkAt(LOrigin, LAxis);
  FClipModelAxis := ARestore.ReadMat3;
  FMass := ARestore.ReadFloat;
  FInverseMass := ARestore.ReadFloat;
  FHasMaster := ARestore.ReadBool;
  FMasterYaw := ARestore.ReadFloat;
  FMasterDeltaYaw := ARestore.ReadFloat;
  FGroundEntityNumber := ARestore.ReadInt;
  FCurrent := RestorePState(ARestore);
  FSaved := RestorePState(ARestore);
  FWalkSpeed := ARestore.ReadFloat;
  FCrouchSpeed := ARestore.ReadFloat;
  FMaxStepHeight := ARestore.ReadFloat;
  FMaxJumpHeight := ARestore.ReadFloat;
  FCommand.ForwardMove := ARestore.ReadInt;
  FCommand.RightMove := ARestore.ReadInt;
  FCommand.UpMove := ARestore.ReadInt;
  FViewAngles := ARestore.ReadAngles;
  FFrameMsec := ARestore.ReadInt;
  FFrameTime := ARestore.ReadFloat;
  FPlayerSpeed := ARestore.ReadFloat;
  FViewForward := ARestore.ReadVec3;
  FViewRight := ARestore.ReadVec3;
  FWalking := ARestore.ReadBool;
  FGroundPlane := ARestore.ReadBool;
  FGroundTrace := ARestore.ReadTrace;
  FGroundMaterial := FGroundTrace.C.Material;
  FLadder := ARestore.ReadBool;
  FLadderNormal := ARestore.ReadVec3;
  FWaterLevel := ARestore.ReadInt;
  FWaterType := ARestore.ReadInt;
end;

end.
