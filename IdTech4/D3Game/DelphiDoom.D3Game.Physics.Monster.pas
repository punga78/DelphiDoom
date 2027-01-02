{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics of the monsters               }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_Monster.cpp              }
{  (idPhysics_Monster) and the parts of Physics_Actor.cpp and Physics_Base.cpp }
{  it uses, and the parts idPush asks for (SaveState, RestoreState,           }
{  Translate, Rotate, SetPushed, the push velocity of Evaluate). Not ported:   }
{  the flying and velocity moves and a gravity that does not point down.       }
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
unit DelphiDoom.D3Game.Physics.Monster;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Physics.Impact.Intf,
  DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>monsterMoveResult_t</summary>
  TD3MonsterMoveResult = (Ok, Sliding, Blocked, Stepped, Falling);

  /// <summary>
  ///   idPhysics_Monster: a box that walks. <c>SetDelta</c> gives the move of the next frame (from the animation);
  ///   the body slides along what it hits, steps up and down stairs and falls when there is no floor under it. It
  ///   rests, and stops thinking, when there is nothing to move.
  /// </summary>
  TD3PhysicsMonster = class(TInterfacedObject, ID3Physics, ID3ImpactPhysics, ID3GroundContacts, ID3LinearVelocity,
    ID3PushBody, ID3BodyVelocity)
  strict private
    type
      /// <summary>monsterPState_t: what SaveState keeps</summary>
      TState = record
        AtRest: Integer;
        OnGround: Boolean;
        Origin: TIdVec3;
        Velocity: TIdVec3;
        LocalOrigin: TIdVec3;
        PushVelocity: TIdVec3;
      end;
  strict private
    FHost: TD3PhysicsHost;
    FGame: ID3EntityGame;
    FClip: TD3Clip;
    FSelf: TD3Entity;
    FClipModel: TD3ClipModel;
    FClipMask: Integer;
    FOrigin: TIdVec3;
    FVelocity: TIdVec3;
    FLocalOrigin: TIdVec3;
    FOnGround: Boolean;
    FAtRest: Integer;
    FGravityVector: TIdVec3;
    FGravityNormal: TIdVec3;
    FDelta: TIdVec3;
    FMaxStepHeight: Single;
    FMinFloorCosine: Single;
    FMoveResult: TD3MonsterMoveResult;
    FForceDeltaMove: Boolean;
    FFly: Boolean;
    FMass: Single;
    FInverseMass: Single;
    FNoImpact: Boolean;
    FPushVelocity: TIdVec3;
    FSaved: TState;
    FHasMaster: Boolean;
    FBlocking: TD3EntityPtr;
    FContacts: TList<TContactInfo>;
    FContactEntities: TList<TD3EntityPtr>;
    class function IsZero(const AVector: TIdVec3): Boolean; static;
    function ModelAxis: TIdMat3;
    procedure LinkAt(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    procedure Trace(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3);
    function EntityByNumber(const ANumber: Integer): TD3Entity;
    procedure Rest;
    procedure CheckGround;
    function SlideMove(var AStart, AVelocity: TIdVec3; const ADelta: TIdVec3): TD3MonsterMoveResult;
    function StepMove(var AStart, AVelocity: TIdVec3; const ADelta: TIdVec3): TD3MonsterMoveResult;
    function StepUp(var AStart, AVelocity: TIdVec3; const ADelta, ANoStepPosition, ANoStepVelocity: TIdVec3;
      const ANoStepResult: TD3MonsterMoveResult): TD3MonsterMoveResult;
    procedure AirMove(const ATimeStep, AUpSpeed: Single);
    procedure GroundMove(const ATimeStep: Single);
    procedure EvaluateContacts;
    procedure ClearContacts;
    procedure ActivateContactEntities;
    function IsOutsideWorld: Boolean;
    function IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean; const AId: Integer): Boolean;
  public
    /// <summary>A body with no clip model, at rest nowhere</summary>
    constructor Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
      const ASelf: TD3Entity);
    /// <summary>Frees the clip model</summary>
    destructor Destroy; override;
    /// <summary>idPhysics_Actor::SetClipModel: the physics owns the model and links it upright</summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>idPhysics_Actor::SetMass</summary>
    procedure SetMass(const AMass: Single);
    /// <summary>idPhysics_Base::SetClipMask</summary>
    procedure SetClipMask(const AMask: Integer);
    /// <summary>idPhysics_Base::GetClipMask</summary>
    function GetClipMask: Integer;
    /// <summary>idPhysics_Actor::GetGravityNormal: zero without gravity</summary>
    function GetGravityNormal: TIdVec3;
    /// <summary>idPhysics_Base::GetGravity</summary>
    function GetGravity: TIdVec3;
    /// <summary>idPhysics_Base::SetGravity (the clip model stays upright)</summary>
    procedure SetGravity(const AGravity: TIdVec3);
    /// <summary>The move of the next frame; a move that is not zero wakes the body</summary>
    procedure SetDelta(const ADelta: TIdVec3);
    /// <summary>Moves as the delta says also with no ground under the body</summary>
    procedure ForceDeltaMove(const AForce: Boolean);
    /// <summary>idPhysics_Monster::UseFlyMove: the velocity moves the body, without gravity, on the ground too</summary>
    procedure UseFlyMove(const AFly: Boolean);
    /// <summary>idPhysics_Monster::SetMaxStepHeight</summary>
    procedure SetMaxStepHeight(const AHeight: Single);
    /// <summary>idPhysics_Monster::OnGround</summary>
    function OnGround: Boolean;
    /// <summary>idPhysics_Monster::GetMoveResult</summary>
    function GetMoveResult: TD3MonsterMoveResult;
    /// <summary>idPhysics_Monster::GetSlideMoveEntity: what blocked the last move; nil if nothing</summary>
    function GetSlideMoveEntity: TD3Entity;
    /// <summary>idPhysics_Monster::GetLinearVelocity</summary>
    function GetLinearVelocity: TIdVec3;
    /// <summary>idPhysics_Monster::Evaluate</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>Nothing, as in the original</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>idPhysics_Monster::Activate</summary>
    procedure Activate;
    /// <summary>idPhysics_Monster::SetMaster: the binding is never orientated</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>The position</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idPhysics_Monster::SetOrigin</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>The axis of the clip model</summary>
    function GetAxis: TIdMat3;
    /// <summary>idPhysics_Monster::SetAxis</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>The absolute bounds of the clip model</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The absolute bounds of the clip model</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>0: there is no motion with an end</summary>
    function GetLinearEndTime: Integer;
    /// <summary>0: there is no motion with an end</summary>
    function GetAngularEndTime: Integer;
    /// <summary>idPhysics_Monster::IsAtRest</summary>
    function IsAtRest: Boolean;
    /// <summary>False</summary>
    function IsParametric: Boolean;
    /// <summary>The clip model</summary>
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
    /// <summary>Puts the clip model back</summary>
    procedure LinkClip;
    /// <summary>idPhysics_Actor::ClipContents</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>idPhysics_Monster::GetImpactInfo</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>idPhysics_Monster::ApplyImpulse</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>idPhysics_Base::AddContactEntity</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::HasGroundContacts</summary>
    function HasGroundContacts: Boolean;
    /// <summary>idPhysics_Monster::EnableImpact: impulses move the body</summary>
    procedure EnableImpact;
    /// <summary>idPhysics_Monster::DisableImpact: impulses are ignored</summary>
    procedure DisableImpact;
    /// <summary>idPhysics_Monster::SetLinearVelocity: the velocity, and the body wakes up</summary>
    procedure SetLinearVelocity(const AVelocity: TIdVec3);
    /// <summary>ID3BodyVelocity: SetLinearVelocity (one body)</summary>
    procedure SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics_Base::GetAngularVelocity: zero</summary>
    function GetBodyAngularVelocity(const AId: Integer): TIdVec3;
    /// <summary>idPhysics_Base::SetAngularVelocity: nothing</summary>
    procedure SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics_Monster::PutToRest: Rest (no velocity, no physics think)</summary>
    procedure PutToRest;
    { ID3PushBody }
    /// <summary>idPhysics_Actor::IsPushable: not bound to a master</summary>
    function IsPushable: Boolean;
    /// <summary>idPhysics_Actor::GetMass</summary>
    function GetMass: Single;
    /// <summary>idPhysics_Base::IsGroundEntity: a contact with the entity whose normal points against the gravity</summary>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <summary>idPhysics_Base::IsGroundClipModel: the same for one clip model of the entity</summary>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <summary>idPhysics_Monster::Translate: moves the body and wakes it</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>idPhysics_Monster::Rotate: turns the origin and the clip model and wakes the body</summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>idPhysics_Actor::ClipTranslation</summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_Actor::ClipRotation</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_Monster::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics_Monster::RestoreState: back to the saved state, linked there, with its contacts</summary>
    procedure RestoreState;
    /// <summary>True: the body is an idPhysics_Actor</summary>
    function IsActorPhysics: Boolean;
    /// <summary>idPhysics_Monster::SetPushed: the push velocity grows by the move since SaveState</summary>
    procedure SetPushed(const ADeltaTime: Integer);
    /// <summary>idPhysics_Monster::GetPushedLinearVelocity</summary>
    function GetPushedLinearVelocity: TIdVec3;
    /// <summary>The origin relative to the master (the world origin with no master)</summary>
    function GetLocalOrigin: TIdVec3;
    { the save game }
    /// <summary>
    ///   idPhysics_Monster::Save (T33): the state (origin, velocity, local origin, on ground, at rest, push
    ///   velocity), the saved state of idPush, the gravity, the delta, the step height, the floor cosine, the move
    ///   result, forceDeltaMove, fly, noImpact, the mass, the master, the blocking entity, the clip mask and the part of
    ///   WriteClipModel that changes (contents, enabled, linked). The contacts are made again by the next step, the
    ///   entities at rest on the body are saved.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>idPhysics_Monster::Restore over the body the spawn made; the clip model is linked where it is</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.ContactEntitiesSave,
  DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.PushClip;

const
  SOutsideWorld = 'clip model outside world bounds for entity ''%s'' at (%s)';
  SSaveMonster: AnsiString = 'idPhysics_Monster::Restore: the body differs from the save';
  D3_OVERCLIP: Single = 1.001;
  D3_CONTACT_EPSILON: Single = 0.25;
  D3_WORLD_EXPAND: Single = 128.0;
  D3_MAX_CONTACTS = 10;
  D3_SLIDE_STEPS = 3;
  D3_DEFAULT_STEP_HEIGHT = 18.0;
  D3_DEFAULT_FLOOR_COSINE: Single = 0.7;
  D3_DEFAULT_MASS = 100.0;
  D3_MS2SEC: Single = 0.001;

constructor TD3PhysicsMonster.Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
  const ASelf: TD3Entity);
begin
  inherited Create;
  FHost := AHost;
  FGame := AGame;
  FClip := AClip;
  FSelf := ASelf;
  FAtRest := -1;
  FOrigin.Zero;
  FVelocity.Zero;
  FLocalOrigin.Zero;
  FDelta.Zero;
  FGravityVector.Zero;
  FGravityNormal.Zero;
  FMaxStepHeight := D3_DEFAULT_STEP_HEIGHT;
  FMinFloorCosine := D3_DEFAULT_FLOOR_COSINE;
  FMass := D3_DEFAULT_MASS;
  FInverseMass := 1.0 / D3_DEFAULT_MASS;
  FPushVelocity.Zero;
  FContacts := TList<TContactInfo>.Create;
  FContactEntities := TList<TD3EntityPtr>.Create;
  // saved = current of the constructor
  SaveState;
end;

destructor TD3PhysicsMonster.Destroy;
begin
  FreeAndNil(FClipModel);
  FreeAndNil(FContactEntities);
  FreeAndNil(FContacts);
  inherited Destroy;
end;

class function TD3PhysicsMonster.IsZero(const AVector: TIdVec3): Boolean;
begin
  Result := (AVector.X = 0) and (AVector.Y = 0) and (AVector.Z = 0);
end;

function TD3PhysicsMonster.ModelAxis: TIdMat3;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.Axis
  else
    Result := TIdMat3.Identity;
end;

procedure TD3PhysicsMonster.LinkAt(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  if Assigned(FClipModel) then
    FClip.Link(FClipModel, FSelf, 0, AOrigin, AAxis);
end;

procedure TD3PhysicsMonster.SetClipModel(const AModel: TD3ClipModel);
begin
  if FClipModel <> AModel then
    FreeAndNil(FClipModel);
  FClipModel := AModel;
  if Assigned(FClipModel) then
    LinkAt(FClipModel.Origin, TIdMat3.Identity);
end;

procedure TD3PhysicsMonster.SetMass(const AMass: Single);
begin
  if AMass > 0 then
  begin
    FMass := AMass;
    FInverseMass := 1.0 / AMass;
  end;
end;

procedure TD3PhysicsMonster.SetClipMask(const AMask: Integer);
begin
  FClipMask := AMask;
end;

function TD3PhysicsMonster.GetClipMask: Integer;
begin
  Result := FClipMask;
end;

function TD3PhysicsMonster.GetGravityNormal: TIdVec3;
begin
  Result := FGravityNormal;
end;

function TD3PhysicsMonster.GetGravity: TIdVec3;
begin
  Result := FGravityVector;
end;

procedure TD3PhysicsMonster.SetGravity(const AGravity: TIdVec3);
begin
  FGravityVector := AGravity;
  FGravityNormal := AGravity;
  FGravityNormal.Normalize;
end;

procedure TD3PhysicsMonster.SetDelta(const ADelta: TIdVec3);
begin
  FDelta := ADelta;
  if not IsZero(FDelta) then
    Activate;
end;

procedure TD3PhysicsMonster.ForceDeltaMove(const AForce: Boolean);
begin
  FForceDeltaMove := AForce;
end;

procedure TD3PhysicsMonster.SetMaxStepHeight(const AHeight: Single);
begin
  FMaxStepHeight := AHeight;
end;

function TD3PhysicsMonster.OnGround: Boolean;
begin
  Result := FOnGround;
end;

function TD3PhysicsMonster.GetMoveResult: TD3MonsterMoveResult;
begin
  Result := FMoveResult;
end;

function TD3PhysicsMonster.EntityByNumber(const ANumber: Integer): TD3Entity;
begin
  Result := nil;
  if (ANumber >= 0) and (ANumber < D3_MAX_GENTITIES) then
    Result := FGame.GetEntityByNumber(ANumber);
end;

function TD3PhysicsMonster.GetSlideMoveEntity: TD3Entity;
begin
  Result := FBlocking.GetEntity(FGame);
end;

function TD3PhysicsMonster.GetLinearVelocity: TIdVec3;
begin
  Result := FVelocity;
end;

procedure TD3PhysicsMonster.Trace(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3);
begin
  FClip.Translation(ATrace, AStart, AEnd, FClipModel,
    FClipModel.Axis, FClipMask, FSelf);
end;

procedure TD3PhysicsMonster.CheckGround;
var
  LTrace: TCollisionTrace;
  LGround: TD3Entity;
  LImpact: TD3ImpactInfo;
  LPoint: TIdVec3;
begin
  if IsZero(FGravityNormal) then
  begin
    FOnGround := False;
    Exit;
  end;
  Trace(LTrace, FOrigin, FOrigin + FGravityNormal * D3_CONTACT_EPSILON);
  if LTrace.Fraction = 1.0 then
  begin
    FOnGround := False;
    Exit;
  end;
  if (LTrace.C.Normal * -FGravityNormal) < FMinFloorCosine then
  begin
    FOnGround := False;
    Exit;
  end;
  FOnGround := True;
  // let the entity know about the collision
  FSelf.Collide(LTrace, FVelocity);

  // apply impact to a floor entity that is not the world
  if LTrace.C.EntityNum = D3_ENTITYNUM_WORLD then
    Exit;
  LGround := EntityByNumber(LTrace.C.EntityNum);
  if not Assigned(LGround) then
    Exit;
  LPoint := LTrace.C.Point;
  LImpact := LGround.GetImpactInfo(LTrace.C.Id, LPoint);
  if LImpact.InvMass <> 0 then
    LGround.ApplyImpulse(0, LPoint, FVelocity / (LImpact.InvMass * 10.0));
end;

function TD3PhysicsMonster.SlideMove(var AStart, AVelocity: TIdVec3;
  const ADelta: TIdVec3): TD3MonsterMoveResult;
var
  LIndex: Integer;
  LTrace: TCollisionTrace;
  LMove: TIdVec3;
  LNormal: TIdVec3;
begin
  FBlocking := TD3EntityPtr.Make(FGame, nil);
  LMove := ADelta;
  for LIndex := 0 to D3_SLIDE_STEPS - 1 do
  begin
    Trace(LTrace, AStart, AStart + LMove);
    AStart := LTrace.EndPos;
    if LTrace.Fraction = 1.0 then
    begin
      if LIndex > 0 then
        Exit(TD3MonsterMoveResult.Sliding);
      Exit(TD3MonsterMoveResult.Ok);
    end;
    if LTrace.C.EntityNum <> D3_ENTITYNUM_NONE then
      FBlocking := TD3EntityPtr.Make(FGame, EntityByNumber(LTrace.C.EntityNum));
    // clip the movement delta and velocity
    LNormal := LTrace.C.Normal;
    LMove.ProjectOntoPlane(LNormal, D3_OVERCLIP);
    AVelocity.ProjectOntoPlane(LNormal, D3_OVERCLIP);
  end;
  Result := TD3MonsterMoveResult.Blocked;
end;

function TD3PhysicsMonster.StepMove(var AStart, AVelocity: TIdVec3;
  const ADelta: TIdVec3): TD3MonsterMoveResult;
var
  LTrace: TCollisionTrace;
  LPosition: TIdVec3;
  LVelocity: TIdVec3;
  LResult: TD3MonsterMoveResult;
begin
  if IsZero(ADelta) then
    Exit(TD3MonsterMoveResult.Ok);

  // try to move without stepping up
  LPosition := AStart;
  LVelocity := AVelocity;
  LResult := SlideMove(LPosition, LVelocity, ADelta);
  if LResult = TD3MonsterMoveResult.Ok then
  begin
    AVelocity := LVelocity;
    if IsZero(FGravityNormal) then
    begin
      AStart := LPosition;
      Exit(TD3MonsterMoveResult.Ok);
    end;
    // try to step down so that we walk down slopes and stairs at a normal rate
    Trace(LTrace, LPosition, LPosition + FGravityNormal * FMaxStepHeight);
    if LTrace.Fraction < 1.0 then
    begin
      AStart := LTrace.EndPos;
      Exit(TD3MonsterMoveResult.Stepped);
    end;
    AStart := LPosition;
    Exit(TD3MonsterMoveResult.Ok);
  end;

  if GetSlideMoveEntity is TD3Actor then
  begin
    // try to step down in case walking into an actor while going down steps
    Trace(LTrace, LPosition, LPosition + FGravityNormal * FMaxStepHeight);
    AStart := LTrace.EndPos;
    AVelocity := LVelocity;
    Exit(TD3MonsterMoveResult.Blocked);
  end;

  if IsZero(FGravityNormal) then
    Exit(LResult);
  Result := StepUp(AStart, AVelocity, ADelta, LPosition, LVelocity, LResult);
end;

function TD3PhysicsMonster.StepUp(var AStart, AVelocity: TIdVec3;
  const ADelta, ANoStepPosition, ANoStepVelocity: TIdVec3;
  const ANoStepResult: TD3MonsterMoveResult): TD3MonsterMoveResult;
var
  LTrace: TCollisionTrace;
  LPosition: TIdVec3;
  LVelocity: TIdVec3;
  LNoStepDistance: Single;
  LStepDistance: Single;
begin
  // try to step up
  Trace(LTrace, AStart, AStart - FGravityNormal * FMaxStepHeight);
  if LTrace.Fraction = 0.0 then
  begin
    AStart := ANoStepPosition;
    AVelocity := ANoStepVelocity;
    Exit(ANoStepResult);
  end;

  // try to move at the stepped up position
  LPosition := LTrace.EndPos;
  LVelocity := AVelocity;
  if SlideMove(LPosition, LVelocity, ADelta) = TD3MonsterMoveResult.Blocked then
  begin
    AStart := ANoStepPosition;
    AVelocity := ANoStepVelocity;
    Exit(ANoStepResult);
  end;

  // step down again
  Trace(LTrace, LPosition, LPosition + FGravityNormal * FMaxStepHeight);
  LPosition := LTrace.EndPos;

  // if the move is further without stepping up, or the slope is too steep, don't step up
  LNoStepDistance := (ANoStepPosition - AStart).LengthSqr;
  LStepDistance := (LPosition - AStart).LengthSqr;
  if (LNoStepDistance >= LStepDistance) or
    ((LTrace.C.Normal * -FGravityNormal) < FMinFloorCosine) then
  begin
    AStart := ANoStepPosition;
    AVelocity := ANoStepVelocity;
    Exit(TD3MonsterMoveResult.Sliding);
  end;

  AStart := LPosition;
  AVelocity := LVelocity;
  Result := TD3MonsterMoveResult.Stepped;
end;

procedure TD3PhysicsMonster.Activate;
begin
  FAtRest := -1;
  if Assigned(FHost.BecomeActive) then
    FHost.BecomeActive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsMonster.Rest;
begin
  FAtRest := GetTime;
  FVelocity.Zero;
  if Assigned(FHost.BecomeInactive) then
    FHost.BecomeInactive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsMonster.UseFlyMove(const AFly: Boolean);
begin
  FFly := AFly;
end;

// the branch of Evaluate in the air, and of a body that flies
procedure TD3PhysicsMonster.AirMove(const ATimeStep, AUpSpeed: Single);
begin
  if AUpSpeed < 0.0 then
    FMoveResult := TD3MonsterMoveResult.Falling
  else
  begin
    FOnGround := False;
    FMoveResult := TD3MonsterMoveResult.Ok;
  end;
  FDelta := FVelocity * ATimeStep;
  if not IsZero(FDelta) then
  begin
    FMoveResult := SlideMove(FOrigin, FVelocity, FDelta);
    FDelta.Zero;
  end;
  if not FFly then
    FVelocity := FVelocity + FGravityVector * ATimeStep;
end;

// the branch of Evaluate on the ground
procedure TD3PhysicsMonster.GroundMove(const ATimeStep: Single);
begin
  FVelocity := FDelta / ATimeStep;
  FVelocity := FVelocity - FGravityNormal * (FVelocity * FGravityNormal);
  if IsZero(FDelta) then
    Rest
  else
  begin
    // try moving into the desired direction
    FMoveResult := StepMove(FOrigin, FVelocity, FDelta);
    FDelta.Zero;
  end;
end;

function TD3PhysicsMonster.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
var
  LTimeStep: Single;
  LOldOrigin: TIdVec3;
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
  LUpSpeed: Single;
begin
  LTimeStep := ATimeStepMSec * D3_MS2SEC;
  FMoveResult := TD3MonsterMoveResult.Ok;
  FBlocking := TD3EntityPtr.Make(FGame, nil);
  LOldOrigin := FOrigin;
  if (not Assigned(FClipModel)) or (LTimeStep <= 0) then
    Exit(False);

  // if bound to a master
  if FHasMaster then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FOrigin := LMasterOrigin + FLocalOrigin * LMasterAxis;
    LinkAt(FOrigin, ModelAxis);
    FVelocity := (FOrigin - LOldOrigin) / LTimeStep;
    Exit(True);
  end;

  // if the monster is at rest
  if FAtRest >= 0 then
    Exit(False);

  ActivateContactEntities;

  // move the monster velocity into the frame of a pusher
  FVelocity := FVelocity - FPushVelocity;

  FClipModel.Unlink;
  CheckGround;

  // if not on the ground or moving upwards
  LUpSpeed := -(FVelocity * FGravityNormal);
  if IsZero(FGravityNormal) then
    LUpSpeed := FVelocity.Z;
  if FFly or ((not FForceDeltaMove) and ((not FOnGround) or (LUpSpeed > 1.0))) then
    AirMove(LTimeStep, LUpSpeed)
  else
    GroundMove(LTimeStep);

  LinkAt(FOrigin, ModelAxis);
  EvaluateContacts;

  // move the monster velocity back into the world frame
  FVelocity := FVelocity + FPushVelocity;
  FPushVelocity.Zero;

  if IsOutsideWorld then
  begin
    FGame.Warning(AnsiString(Format(SOutsideWorld, [string(FSelf.GetName), string(FOrigin.ToString(0))])));
    Rest;
  end;
  Result := (FOrigin.X <> LOldOrigin.X) or (FOrigin.Y <> LOldOrigin.Y) or (FOrigin.Z <> LOldOrigin.Z);
end;

procedure TD3PhysicsMonster.EvaluateContacts;
var
  LContact: TContactInfo;
  LEntity: TD3Entity;
begin
  ClearContacts;
  FClip.Contacts(FContacts, D3_MAX_CONTACTS, FClipModel.Origin, FGravityNormal,
    D3_CONTACT_EPSILON, FClipModel, FClipModel.Axis, FClipMask, FSelf);
  for LContact in FContacts do
  begin
    LEntity := EntityByNumber(LContact.EntityNum);
    if Assigned(LEntity) and (LEntity <> FSelf) then
      LEntity.AddContactEntity(FSelf);
  end;
end;

procedure TD3PhysicsMonster.ClearContacts;
var
  LContact: TContactInfo;
  LEntity: TD3Entity;
begin
  for LContact in FContacts do
  begin
    LEntity := EntityByNumber(LContact.EntityNum);
    if Assigned(LEntity) then
      LEntity.RemoveContactEntity(FSelf);
  end;
  FContacts.Clear;
end;

procedure TD3PhysicsMonster.ActivateContactEntities;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  LIndex := 0;
  while LIndex < FContactEntities.Count do
  begin
    LEntity := FContactEntities[LIndex].GetEntity(FGame);
    if Assigned(LEntity) then
    begin
      LEntity.ActivatePhysics;
      Inc(LIndex);
    end
    else
      FContactEntities.Delete(LIndex);
  end;
end;

procedure TD3PhysicsMonster.AddContactEntity(const AEntity: TObject);
var
  LPointer: TD3EntityPtr;
begin
  for LPointer in FContactEntities do
    if LPointer.GetEntity(FGame) = AEntity then
      Exit;
  FContactEntities.Add(TD3EntityPtr.Make(FGame, TD3Entity(AEntity)));
end;

procedure TD3PhysicsMonster.RemoveContactEntity(const AEntity: TObject);
var
  LIndex: Integer;
begin
  for LIndex := FContactEntities.Count - 1 downto 0 do
    if FContactEntities[LIndex].GetEntity(FGame) = AEntity then
      FContactEntities.Delete(LIndex);
end;

function TD3PhysicsMonster.HasGroundContacts: Boolean;
begin
  Result := FContacts.Count > 0;
end;

function TD3PhysicsMonster.IsOutsideWorld: Boolean;
var
  LWorld: TGeoBounds;
begin
  LWorld := FClip.WorldBounds.Expand(D3_WORLD_EXPAND);
  Result := not LWorld.IntersectsBounds(FClipModel.AbsBounds);
end;

function TD3PhysicsMonster.GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
begin
  Result := Default(TD3ImpactInfo);
  Result.InvMass := FInverseMass;
  Result.Velocity := FVelocity;
end;

procedure TD3PhysicsMonster.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
begin
  if FNoImpact then
    Exit;
  FVelocity := FVelocity + AImpulse * FInverseMass;
  Activate;
end;

procedure TD3PhysicsMonster.SetMaster(const AHasMaster, AOrientated: Boolean);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if AHasMaster then
  begin
    if (not FHasMaster) and Assigned(FHost.GetMasterPosition) then
    begin
      // from world space to master space
      FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
      FLocalOrigin := (FOrigin - LMasterOrigin) * LMasterAxis.Transpose;
      FHasMaster := True;
    end;
    ClearContacts;
  end
  else if FHasMaster then
  begin
    FHasMaster := False;
    Activate;
  end;
end;

function TD3PhysicsMonster.GetOrigin: TIdVec3;
begin
  Result := FOrigin;
end;

procedure TD3PhysicsMonster.SetOrigin(const AOrigin: TIdVec3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FLocalOrigin := AOrigin;
  if FHasMaster then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FOrigin := LMasterOrigin + AOrigin * LMasterAxis;
  end
  else
    FOrigin := AOrigin;
  // the original links at the given origin, also under a master
  LinkAt(AOrigin, ModelAxis);
  Activate;
end;

function TD3PhysicsMonster.GetAxis: TIdMat3;
begin
  Result := ModelAxis;
end;

procedure TD3PhysicsMonster.SetAxis(const AAxis: TIdMat3);
begin
  // where the clip model is, not the origin: under a master SetOrigin linked it at the local origin
  if Assigned(FClipModel) then
    LinkAt(FClipModel.Origin, AAxis);
  Activate;
end;

procedure TD3PhysicsMonster.UpdateTime(const AEndTimeMSec: Integer);
begin
end;

function TD3PhysicsMonster.GetTime: Integer;
begin
  if Assigned(FHost.GetTime) then
    Result := FHost.GetTime()
  else
    Result := 0;
end;

function TD3PhysicsMonster.GetLinearEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsMonster.GetAngularEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsMonster.IsAtRest: Boolean;
begin
  Result := FAtRest >= 0;
end;

function TD3PhysicsMonster.IsParametric: Boolean;
begin
  Result := False;
end;

function TD3PhysicsMonster.GetClipModel: TD3ClipModel;
begin
  Result := FClipModel;
end;

function TD3PhysicsMonster.GetNumClipModels: Integer;
begin
  Result := Ord(Assigned(FClipModel));
end;

function TD3PhysicsMonster.GetAbsBoundsMin: TIdVec3;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.AbsBounds.Mins
  else
    Result := FOrigin;
end;

function TD3PhysicsMonster.GetAbsBoundsMax: TIdVec3;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.AbsBounds.Maxs
  else
    Result := FOrigin;
end;

procedure TD3PhysicsMonster.SetContents(const AContents: Integer);
begin
  if Assigned(FClipModel) then
    FClipModel.Contents := AContents;
end;

function TD3PhysicsMonster.GetContents: Integer;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.Contents
  else
    Result := 0;
end;

procedure TD3PhysicsMonster.DisableClip;
begin
  if Assigned(FClipModel) then
    FClipModel.Disable;
end;

procedure TD3PhysicsMonster.EnableClip;
begin
  if Assigned(FClipModel) then
    FClipModel.Enable;
end;

procedure TD3PhysicsMonster.UnlinkClip;
begin
  if Assigned(FClipModel) then
    FClipModel.Unlink;
end;

procedure TD3PhysicsMonster.LinkClip;
begin
  LinkAt(FOrigin, ModelAxis);
end;

function TD3PhysicsMonster.ClipContents(const AModel: TD3ClipModel): Integer;
begin
  if not Assigned(FClipModel) then
    Result := 0
  else if Assigned(AModel) then
    Result := FClip.ContentsModel(FClipModel.Origin, FClipModel, FClipModel.Axis, -1, AModel.Handle, AModel.Origin,
      AModel.Axis)
  else
    Result := FClip.Contents(FClipModel.Origin, FClipModel, FClipModel.Axis, -1, nil);
end;

procedure TD3PhysicsMonster.EnableImpact;
begin
  FNoImpact := False;
end;

procedure TD3PhysicsMonster.DisableImpact;
begin
  FNoImpact := True;
end;

procedure TD3PhysicsMonster.SetLinearVelocity(const AVelocity: TIdVec3);
begin
  FVelocity := AVelocity;
  Activate;
end;

procedure TD3PhysicsMonster.SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  SetLinearVelocity(AVelocity);
end;

function TD3PhysicsMonster.GetBodyAngularVelocity(const AId: Integer): TIdVec3;
begin
  Result.Zero;
end;

procedure TD3PhysicsMonster.SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  // idPhysics_Base: an actor does not rotate
end;

procedure TD3PhysicsMonster.PutToRest;
begin
  Rest;
end;

function TD3PhysicsMonster.IsPushable: Boolean;
begin
  Result := not FHasMaster;
end;

function TD3PhysicsMonster.GetMass: Single;
begin
  Result := FMass;
end;

function TD3PhysicsMonster.IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean;
  const AId: Integer): Boolean;
var
  LContact: TContactInfo;
begin
  for LContact in FContacts do
    if (LContact.EntityNum = AEntityNum) and ((not ACheckId) or (LContact.Id = AId)) and
      (LContact.Normal * -FGravityNormal > 0.0) then
      Exit(True);
  Result := False;
end;

function TD3PhysicsMonster.IsGroundEntity(const AEntityNum: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, False, 0);
end;

function TD3PhysicsMonster.IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, True, AId);
end;

procedure TD3PhysicsMonster.Translate(const ATranslation: TIdVec3);
begin
  FLocalOrigin := FLocalOrigin + ATranslation;
  FOrigin := FOrigin + ATranslation;
  LinkAt(FOrigin, ModelAxis);
  Activate;
end;

procedure TD3PhysicsMonster.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  LRotation := ARotation;
  FOrigin := LRotation * FOrigin;
  if FHasMaster and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FLocalOrigin := (FOrigin - LMasterOrigin) * LMasterAxis.Transpose;
  end
  else
    FLocalOrigin := FOrigin;
  LinkAt(FOrigin, ModelAxis * LRotation.ToMat3);
  Activate;
end;

procedure TD3PhysicsMonster.ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
begin
  TD3PushClip.Translation(AResults, FClip, FClipModel, FClipMask, FSelf, ATranslation, AModel);
end;

procedure TD3PhysicsMonster.ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
  const AModel: ID3PushClipModel);
begin
  TD3PushClip.Rotation(AResults, FClip, FClipModel, FClipMask, FSelf, ARotation, AModel);
end;

procedure TD3PhysicsMonster.SaveState;
begin
  FSaved.AtRest := FAtRest;
  FSaved.OnGround := FOnGround;
  FSaved.Origin := FOrigin;
  FSaved.Velocity := FVelocity;
  FSaved.LocalOrigin := FLocalOrigin;
  FSaved.PushVelocity := FPushVelocity;
end;

procedure TD3PhysicsMonster.RestoreState;
begin
  FAtRest := FSaved.AtRest;
  FOnGround := FSaved.OnGround;
  FOrigin := FSaved.Origin;
  FVelocity := FSaved.Velocity;
  FLocalOrigin := FSaved.LocalOrigin;
  FPushVelocity := FSaved.PushVelocity;
  LinkAt(FOrigin, ModelAxis);
  if Assigned(FClipModel) then
    EvaluateContacts;
end;

function TD3PhysicsMonster.IsActorPhysics: Boolean;
begin
  Result := True;
end;

procedure TD3PhysicsMonster.SetPushed(const ADeltaTime: Integer);
begin
  // velocity with which the monster is pushed
  FPushVelocity := FPushVelocity + (FOrigin - FSaved.Origin) / (ADeltaTime * D3_MS2SEC);
end;

function TD3PhysicsMonster.GetPushedLinearVelocity: TIdVec3;
begin
  Result := FPushVelocity;
end;

function TD3PhysicsMonster.GetLocalOrigin: TIdVec3;
begin
  Result := FLocalOrigin;
end;

procedure TD3PhysicsMonster.SaveTo(const ASave: ID3SaveGame);
begin
  TD3ContactEntitiesSave.SaveTo(FContacts, FContactEntities, ASave);
  ASave.WriteVec3(FOrigin);
  ASave.WriteVec3(FVelocity);
  ASave.WriteVec3(FLocalOrigin);
  ASave.WriteBool(FOnGround);
  ASave.WriteInt(FAtRest);
  // the push velocity and the state idPush saved (idPhysics_Monster_SavePState of current and saved)
  ASave.WriteVec3(FPushVelocity);
  ASave.WriteVec3(FSaved.Origin);
  ASave.WriteVec3(FSaved.Velocity);
  ASave.WriteVec3(FSaved.LocalOrigin);
  ASave.WriteVec3(FSaved.PushVelocity);
  ASave.WriteBool(FSaved.OnGround);
  ASave.WriteInt(FSaved.AtRest);
  ASave.WriteBool(FNoImpact);
  ASave.WriteVec3(FGravityVector);
  ASave.WriteVec3(FGravityNormal);
  ASave.WriteVec3(FDelta);
  ASave.WriteFloat(FMaxStepHeight);
  ASave.WriteFloat(FMinFloorCosine);
  ASave.WriteInt(Ord(FMoveResult));
  ASave.WriteBool(FForceDeltaMove);
  ASave.WriteBool(FFly);
  ASave.WriteFloat(FInverseMass);
  ASave.WriteBool(FHasMaster);
  ASave.WriteInt(FBlocking.Value);
  ASave.WriteInt(FClipMask);
  ASave.WriteBool(Assigned(FClipModel));
  if Assigned(FClipModel) then
  begin
    ASave.WriteInt(FClipModel.Contents);
    ASave.WriteBool(FClipModel.IsEnabled);
    ASave.WriteBool(FClipModel.IsLinked);
  end;
end;

procedure TD3PhysicsMonster.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LResult: Integer;
  LLinked: Boolean;
begin
  TD3ContactEntitiesSave.RestoreFrom(FContacts, FContactEntities, ARestore);
  FOrigin := ARestore.ReadVec3;
  FVelocity := ARestore.ReadVec3;
  FLocalOrigin := ARestore.ReadVec3;
  FOnGround := ARestore.ReadBool;
  FAtRest := ARestore.ReadInt;
  FPushVelocity := ARestore.ReadVec3;
  FSaved.Origin := ARestore.ReadVec3;
  FSaved.Velocity := ARestore.ReadVec3;
  FSaved.LocalOrigin := ARestore.ReadVec3;
  FSaved.PushVelocity := ARestore.ReadVec3;
  FSaved.OnGround := ARestore.ReadBool;
  FSaved.AtRest := ARestore.ReadInt;
  FNoImpact := ARestore.ReadBool;
  FGravityVector := ARestore.ReadVec3;
  FGravityNormal := ARestore.ReadVec3;
  FDelta := ARestore.ReadVec3;
  FMaxStepHeight := ARestore.ReadFloat;
  FMinFloorCosine := ARestore.ReadFloat;
  LResult := ARestore.ReadInt;
  if (LResult < Ord(Low(TD3MonsterMoveResult))) or (LResult > Ord(High(TD3MonsterMoveResult))) then
    ARestore.Error(SSaveMonster);
  FMoveResult := TD3MonsterMoveResult(LResult);
  FForceDeltaMove := ARestore.ReadBool;
  FFly := ARestore.ReadBool;
  FInverseMass := ARestore.ReadFloat;
  FHasMaster := ARestore.ReadBool;
  FBlocking := TD3EntityPtr.FromValue(ARestore.ReadInt);
  FClipMask := ARestore.ReadInt;
  if ARestore.ReadBool <> Assigned(FClipModel) then
    ARestore.Error(SSaveMonster);
  if not Assigned(FClipModel) then
    Exit;
  FClipModel.Contents := ARestore.ReadInt;
  if ARestore.ReadBool then
    FClipModel.Enable
  else
    FClipModel.Disable;
  LLinked := ARestore.ReadBool;
  // ReadClipModel links the model where the save had it: here where the body is now
  if LLinked then
    LinkClip
  else
    FClipModel.Unlink;
end;

end.
