{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the rigid body physics                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_RigidBody.h and          }
{  Physics_RigidBody.cpp, the parts of Physics_Base.cpp it uses (the contacts  }
{  and the contact entities), idODE_Euler, Save/Restore (T33) and the parts    }
{  idPush asks for (SaveState, RestoreState, Translate, Rotate, SetPushed,     }
{  ClipTranslation, ClipRotation). The snapshots, the debug drawing, AddForce  }
{  and the clones are not ported.                                              }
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
unit DelphiDoom.D3Game.PhysicsRigidBody;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Physics.Impact.Intf, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Geometry.Bounds;

type
  /// <summary>
  ///   idPhysics_RigidBody: a body with mass that falls, hits, slides and comes to rest, simulated with impulses and
  ///   an Euler integrator. It moves one trace model, which it owns. The entity it moves is told of the collisions
  ///   (<c>Collide</c>) and so are the entities it hits (<c>ApplyImpulse</c>). A collision uses the time up to the
  ///   impact and ignores the rest of the frame, as the original does.
  /// </summary>
  TD3PhysicsRigidBody = class(TInterfacedObject, ID3Physics, ID3ImpactPhysics, ID3PushBody, ID3BodyVelocity)
  strict private
    type
      /// <summary>rigidBodyIState_t: what the integrator advances</summary>
      TIntegrated = record
        Position: TIdVec3;
        Orientation: TIdMat3;
        LinearMomentum: TIdVec3;
        AngularMomentum: TIdVec3;
      end;

      /// <summary>rigidBodyPState_t</summary>
      TState = record
        AtRest: Integer;
        LastTimeStep: Single;
        LocalOrigin: TIdVec3;
        LocalAxis: TIdMat3;
        // pushVelocity: the linear and the angular half of the idVec6
        PushLinearVelocity: TIdVec3;
        PushAngularVelocity: TIdVec3;
        ExternalForce: TIdVec3;
        ExternalTorque: TIdVec3;
        I: TIntegrated;
      end;
  strict private
    FHost: TD3PhysicsHost;
    FGame: ID3EntityGame;
    FClip: TD3Clip;
    // the entity the body moves; not owned (it owns the body)
    FSelf: TD3Entity;
    FClipModel: TD3ClipModel;
    FClipMask: Integer;
    FCurrent: TState;
    FSaved: TState;
    FLinearFriction: Single;
    FAngularFriction: Single;
    FContactFriction: Single;
    FBouncyness: Single;
    FMass: Single;
    FInverseMass: Single;
    FCenterOfMass: TIdVec3;
    FInertiaTensor: TIdMat3;
    FInverseInertiaTensor: TIdMat3;
    FGravity: TIdVec3;
    FGravityNormal: TIdVec3;
    FContacts: TList<TContactInfo>;
    FContactEntities: TList<TD3EntityPtr>;
    FDropToFloor: Boolean;
    FTestSolid: Boolean;
    FNoImpact: Boolean;
    FNoContact: Boolean;
    FHasMaster: Boolean;
    FOrientated: Boolean;
    function WorldInverseInertia(const AOrientation: TIdMat3): TIdMat3;
    function WorldCenterOfMass: TIdVec3;
    function EntityByNumber(const ANumber: Integer): TD3Entity;
    procedure Integrate(const ADeltaTime: Single; var ANext: TState);
    function CheckForCollisions(var ANext: TState; out ACollision: TCollisionTrace): Boolean;
    function CollisionImpulse(const ACollision: TCollisionTrace; out AImpulse: TIdVec3): Boolean;
    procedure ContactFriction;
    function TestIfAtRest: Boolean;
    procedure DropToFloorAndRest;
    function EvaluateContacts: Boolean;
    procedure ClearContacts;
    procedure ActivateContactEntities;
    function IsOutsideWorld: Boolean;
    function EvaluateOnMaster(const ATimeStep: Single): Boolean;
    procedure Link; overload;
    procedure Warn(const AText: AnsiString);
    function IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean; const AId: Integer): Boolean;
    procedure PushEvaluateContacts;
    procedure ID3PushBody.EvaluateContacts = PushEvaluateContacts;
    class procedure WriteState(const ASave: ID3SaveGame; const AState: TState); static;
    class procedure ReadState(const ARestore: ID3RestoreGame; var AState: TState); static;
  public
    /// <param name="AHost">the time, the think flags and the master of the entity</param>
    /// <param name="AGame">the other entities</param>
    /// <param name="AClip">the game's clip</param>
    /// <param name="ASelf">the entity the body moves</param>
    /// <summary>Creates the object</summary>
    constructor Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
      const ASelf: TD3Entity);
    destructor Destroy; override;
    /// <summary>
    ///   idPhysics_RigidBody::SetClipModel: takes the trace model (and frees the one before), links it and takes the
    ///   mass properties from it
    /// </summary>
    procedure SetBody(const AModel: TD3ClipModel; const ADensity: Single);
    /// <summary>idPhysics_RigidBody::SetMass</summary>
    procedure SetMass(const AMass: Single);
    /// <summary>The mass of the body</summary>
    function GetMass: Single;
    /// <summary>idPhysics_RigidBody::SetFriction: ignored if a value is not between 0 and 1</summary>
    procedure SetFriction(const ALinear, AAngular, AContact: Single);
    /// <summary>idPhysics_RigidBody::SetBouncyness: ignored if not between 0 and 1</summary>
    procedure SetBouncyness(const AValue: Single);
    /// <summary>idPhysics_Base::SetGravity</summary>
    procedure SetGravity(const AGravity: TIdVec3);
    /// <summary>The contents the body collides with</summary>
    procedure SetClipMask(const AMask: Integer);
    /// <summary>The contents the body collides with</summary>
    function GetClipMask: Integer;
    /// <summary>idPhysics_RigidBody::DropToFloor: the next evaluations put the body on the floor</summary>
    procedure DropToFloor;
    /// <summary>idPhysics_RigidBody::PutToRest: rests until something hits it</summary>
    procedure PutToRest;
    /// <summary>Stops the body and takes it out of the physics thinkers</summary>
    procedure Rest;
    /// <summary>No contacts are searched from now on</summary>
    procedure NoContact;
    /// <summary>Impulses move the body</summary>
    procedure EnableImpact;
    /// <summary>Impulses are ignored</summary>
    procedure DisableImpact;
    /// <summary>Impulses are accepted and there is no master</summary>
    function IsPushable: Boolean;
    /// <summary>The time the body came to rest, -1 while it moves</summary>
    function GetRestStartTime: Integer;
    /// <summary>Sets the momentum from a velocity and wakes the body</summary>
    procedure SetLinearVelocity(const AVelocity: TIdVec3);
    /// <summary>The velocity of the center of mass</summary>
    function GetLinearVelocity: TIdVec3;
    /// <summary>Sets the angular momentum from a velocity and wakes the body</summary>
    procedure SetAngularVelocity(const AVelocity: TIdVec3);
    /// <summary>The angular velocity in the world</summary>
    function GetAngularVelocity: TIdVec3;
    { ID3BodyVelocity: one body, the id is not looked at }
    /// <summary>SetLinearVelocity</summary>
    procedure SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>GetAngularVelocity</summary>
    function GetBodyAngularVelocity(const AId: Integer): TIdVec3;
    /// <summary>SetAngularVelocity</summary>
    procedure SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
    { ID3Physics }
    /// <summary>The origin of the body</summary>
    function GetOrigin: TIdVec3;
    /// <summary>Moves the body and wakes it</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>The lower corner of the clip model in the world</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The upper corner of the clip model in the world</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>idPhysics_RigidBody::Evaluate: one step of the simulation, false if the body did not move</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>Nothing for a rigid body</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>The time of the game</summary>
    function GetTime: Integer;
    /// <summary>0: there is no planned motion</summary>
    function GetLinearEndTime: Integer;
    /// <summary>0: there is no planned motion</summary>
    function GetAngularEndTime: Integer;
    /// <summary>The body is at rest</summary>
    function IsAtRest: Boolean;
    /// <summary>The orientation of the body</summary>
    function GetAxis: TIdMat3;
    /// <summary>Turns the body and wakes it</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>SetBody with density 1; nil frees the clip model</summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>The clip model, nil if none</summary>
    function GetClipModel: TD3ClipModel;
    /// <summary>1, or 0 with no clip model</summary>
    function GetNumClipModels: Integer;
    /// <summary>The contents of the clip model</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the clip model</summary>
    function GetContents: Integer;
    /// <summary>The queries skip the body</summary>
    procedure DisableClip;
    /// <summary>The queries see the body</summary>
    procedure EnableClip;
    /// <summary>Takes the clip model out of the sectors</summary>
    procedure UnlinkClip;
    /// <summary>Links the clip model at the body</summary>
    procedure LinkClip;
    /// <summary>The contents of the body against a clip model (nil: the world)</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>Wakes the body</summary>
    procedure Activate;
    /// <summary>Starts or stops following the master of the entity</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>False</summary>
    function IsParametric: Boolean;
    { ID3ImpactPhysics }
    /// <summary>The mass, inertia, arm and velocity of the body at the point</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>Adds the impulse at the point and wakes the body</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>Remembers an entity that rests on the body</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>Forgets it</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    /// <summary>The number of contacts of the last evaluation</summary>
    function GetNumContacts: Integer;
    /// <summary>
    ///   idPhysics_Base::HasGroundContacts: a contact of the last evaluation points against the gravity. Not the
    ///   interface <c>ID3GroundContacts</c>: the callers that ask it of any physics would change for every moveable
    /// </summary>
    function HasGroundContacts: Boolean;
    /// <summary>idPhysics_Base::GetGravity</summary>
    function GetGravity: TIdVec3;
    /// <summary>idPhysics_Base::GetGravityNormal</summary>
    function GetGravityNormal: TIdVec3;
    /// <summary>idPhysics_RigidBody::GetBounds: the bounds of the clip model in its own space (zero without)</summary>
    function GetBounds: TGeoBounds;
    { ID3PushBody }
    /// <summary>idPhysics_Base::IsGroundEntity: a contact with the entity whose normal points against the gravity</summary>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <summary>idPhysics_Base::IsGroundClipModel: the same for one clip model of the entity</summary>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <summary>idPhysics_RigidBody::Translate: moves the body and wakes it</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>idPhysics_RigidBody::Rotate: turns the body about the rotation and wakes it</summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>idPhysics_RigidBody::ClipTranslation</summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_RigidBody::ClipRotation</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_RigidBody::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics_RigidBody::RestoreState: back to the saved state, linked there, with its contacts</summary>
    procedure RestoreState;
    /// <summary>False: the body is not an idPhysics_Actor</summary>
    function IsActorPhysics: Boolean;
    /// <summary>idPhysics_RigidBody::SetPushed: the push velocities grow by the move since SaveState</summary>
    procedure SetPushed(const ADeltaTime: Integer);
    /// <summary>idPhysics_RigidBody::GetPushedLinearVelocity</summary>
    function GetPushedLinearVelocity: TIdVec3;
    /// <summary>idPhysics_RigidBody::GetPushedAngularVelocity</summary>
    function GetPushedAngularVelocity: TIdVec3;
    /// <summary>The origin relative to the master (the world origin with no master)</summary>
    function GetLocalOrigin: TIdVec3;
    /// <summary>The axis relative to the master</summary>
    function GetLocalAxis: TIdMat3;
    { the save game }
    /// <summary>
    ///   idPhysics_RigidBody::Save (T33): the current state (with the push velocities) and the state idPush saved,
    ///   the frictions, bouncyness, mass, center of mass and inertia, the gravity, the clip mask, the flags (drop to
    ///   floor, test solid, no impact, no contact, master, orientated) and the part of WriteClipModel that changes
    ///   (contents, enabled, linked). The trace model is the one of the spawn; the contacts are made again by the
    ///   next step.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>idPhysics_RigidBody::Restore over the body the spawn made; the clip model is linked where the body is</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Geometry.Winding, DelphiDoom.Geometry.TraceModel.Mass, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.PushClip;

const
  D3_STOP_SPEED: Single = 10.0;
  D3_CONTACT_EPSILON: Single = 0.25;
  D3_MAX_INERTIA_SCALE: Single = 10.0;
  D3_MAX_CONTACTS = 10;
  D3_USERCMD_MSEC = 16;
  D3_MS2SEC: Single = 0.001;
  D3_DROP_TO_FLOOR_DISTANCE: Single = 128.0;
  D3_WORLD_EXPAND: Single = 128.0;
  D3_INERTIA_FACTOR: Single = 1.0 / 6.0;

  SInvalidMass = 'idPhysics_RigidBody::SetClipModel: invalid mass for entity ''%s''' + #10;
  SOutsideWorld = 'rigid body outside world bounds for entity ''%s'' at (%s)' + #10;
  SMovedOutsideWorld = 'rigid body moved outside world bounds for entity ''%s'' at (%s)' + #10;
  SSaveClipModel: AnsiString = 'idPhysics_RigidBody::Restore: the clip model differs from the save';

constructor TD3PhysicsRigidBody.Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
  const ASelf: TD3Entity);
begin
  inherited Create;
  FHost := AHost;
  FGame := AGame;
  FClip := AClip;
  FSelf := ASelf;
  FContacts := TList<TContactInfo>.Create;
  FContactEntities := TList<TD3EntityPtr>.Create;

  // the default properties of a rigid body
  FClipMask := CONTENTS_SOLID;
  FBouncyness := 0.6;
  FLinearFriction := 0.6;
  FAngularFriction := 0.6;
  FContactFriction := 0.0;

  FCurrent := Default(TState);
  FCurrent.AtRest := -1;
  FCurrent.LastTimeStep := D3_USERCMD_MSEC;
  FCurrent.LocalAxis := TIdMat3.Identity;
  FCurrent.I.Orientation := TIdMat3.Identity;

  FMass := 1.0;
  FInverseMass := 1.0;
  FCenterOfMass.Zero;
  FInertiaTensor := TIdMat3.Identity;
  FInverseInertiaTensor := TIdMat3.Identity;
  FGravity.Zero;
  FGravityNormal.Zero;
  FSaved := FCurrent;
end;

destructor TD3PhysicsRigidBody.Destroy;
begin
  // the contact entities are weak references: there is nothing to take out of the others
  FClipModel.Free;
  FContactEntities.Free;
  FContacts.Free;
  inherited Destroy;
end;

procedure TD3PhysicsRigidBody.Warn(const AText: AnsiString);
begin
  FGame.Warning(AText);
end;

procedure TD3PhysicsRigidBody.Link;
begin
  FClip.Link(FClipModel, FSelf, FClipModel.Id, TD3ClipConvert.ToGeo(FCurrent.I.Position),
    TD3ClipConvert.ToGeo(FCurrent.I.Orientation));
end;

procedure TD3PhysicsRigidBody.SetBody(const AModel: TD3ClipModel; const ADensity: Single);
var
  LProperties: TTraceModelMassProperties;
  LMinIndex, LIndex, LFirst, LSecond: Integer;
  LInertiaScale: TIdMat3;
  LMinimum: Single;
begin
  if Assigned(FClipModel) and (FClipModel <> AModel) then
    FClipModel.Free;
  FClipModel := AModel;
  FClip.Link(FClipModel, FSelf, 0, TD3ClipConvert.ToGeo(FCurrent.I.Position),
    TD3ClipConvert.ToGeo(FCurrent.I.Orientation));

  // get mass properties from the trace model
  LProperties := FClipModel.GetMassProperties(ADensity);
  FMass := LProperties.Mass;
  FCenterOfMass := TD3ClipConvert.ToId(LProperties.CenterOfMass);
  FInertiaTensor := TD3ClipConvert.ToId(LProperties.InertiaTensor);

  // check whether or not the clip model has valid mass properties (a NaN fails the first test)
  if not (FMass > 0) then
  begin
    Warn(AnsiString(Format(SInvalidMass, [string(FSelf.GetName)])));
    FMass := 1.0;
    FCenterOfMass.Zero;
    FInertiaTensor := TIdMat3.Identity;
  end;

  // check whether or not the inertia tensor is balanced
  if FInertiaTensor.Rows[0].X < FInertiaTensor.Rows[1].Y then
  begin
    if FInertiaTensor.Rows[0].X < FInertiaTensor.Rows[2].Z then
      LMinIndex := 0
    else
      LMinIndex := 2;
  end
  else if FInertiaTensor.Rows[1].Y < FInertiaTensor.Rows[2].Z then
    LMinIndex := 1
  else
    LMinIndex := 2;

  LInertiaScale := TIdMat3.Identity;
  for LIndex := 0 to 2 do
    LInertiaScale.Rows[LIndex][LIndex] := FInertiaTensor.Rows[LIndex][LIndex] / FInertiaTensor.Rows[LMinIndex][LMinIndex];

  if (LInertiaScale.Rows[0].X > D3_MAX_INERTIA_SCALE) or (LInertiaScale.Rows[1].Y > D3_MAX_INERTIA_SCALE) or
    (LInertiaScale.Rows[2].Z > D3_MAX_INERTIA_SCALE) then
  begin
    LMinimum := FInertiaTensor.Rows[LMinIndex][LMinIndex] * D3_MAX_INERTIA_SCALE;
    LFirst := (LMinIndex + 1) mod 3;
    LSecond := (LMinIndex + 2) mod 3;
    LInertiaScale.Rows[LFirst][LFirst] := LMinimum / FInertiaTensor.Rows[LFirst][LFirst];
    LInertiaScale.Rows[LSecond][LSecond] := LMinimum / FInertiaTensor.Rows[LSecond][LSecond];
    FInertiaTensor := FInertiaTensor * LInertiaScale;
  end;

  FInverseMass := 1.0 / FMass;
  FInverseInertiaTensor := FInertiaTensor.Inverse * D3_INERTIA_FACTOR;

  FCurrent.I.LinearMomentum.Zero;
  FCurrent.I.AngularMomentum.Zero;
end;

procedure TD3PhysicsRigidBody.SetClipModel(const AModel: TD3ClipModel);
begin
  if Assigned(AModel) then
    SetBody(AModel, 1.0)
  else
    FreeAndNil(FClipModel);
end;

procedure TD3PhysicsRigidBody.SetMass(const AMass: Single);
var
  LScale: Single;
begin
  LScale := AMass / FMass;
  FInertiaTensor := FInertiaTensor * LScale;
  FInverseInertiaTensor := FInertiaTensor.Inverse * D3_INERTIA_FACTOR;
  FMass := AMass;
  FInverseMass := 1.0 / AMass;
end;

function TD3PhysicsRigidBody.GetMass: Single;
begin
  Result := FMass;
end;

procedure TD3PhysicsRigidBody.SetFriction(const ALinear, AAngular, AContact: Single);
begin
  if (ALinear < 0) or (ALinear > 1) or (AAngular < 0) or (AAngular > 1) or (AContact < 0) or (AContact > 1) then
    Exit;
  FLinearFriction := ALinear;
  FAngularFriction := AAngular;
  FContactFriction := AContact;
end;

procedure TD3PhysicsRigidBody.SetBouncyness(const AValue: Single);
begin
  if (AValue < 0) or (AValue > 1) then
    Exit;
  FBouncyness := AValue;
end;

procedure TD3PhysicsRigidBody.SetGravity(const AGravity: TIdVec3);
begin
  FGravity := AGravity;
  FGravityNormal := AGravity;
  FGravityNormal.Normalize;
end;

procedure TD3PhysicsRigidBody.SetClipMask(const AMask: Integer);
begin
  FClipMask := AMask;
end;

function TD3PhysicsRigidBody.GetClipMask: Integer;
begin
  Result := FClipMask;
end;

procedure TD3PhysicsRigidBody.DropToFloor;
begin
  FDropToFloor := True;
  FTestSolid := True;
end;

procedure TD3PhysicsRigidBody.PutToRest;
begin
  Rest;
end;

procedure TD3PhysicsRigidBody.Rest;
begin
  FCurrent.AtRest := FHost.GetTime();
  FCurrent.I.LinearMomentum.Zero;
  FCurrent.I.AngularMomentum.Zero;
  FHost.BecomeInactive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsRigidBody.NoContact;
begin
  FNoContact := True;
end;

procedure TD3PhysicsRigidBody.Activate;
begin
  FCurrent.AtRest := -1;
  FHost.BecomeActive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsRigidBody.EnableImpact;
begin
  FNoImpact := False;
end;

procedure TD3PhysicsRigidBody.DisableImpact;
begin
  FNoImpact := True;
end;

function TD3PhysicsRigidBody.IsPushable: Boolean;
begin
  Result := (not FNoImpact) and (not FHasMaster);
end;

function TD3PhysicsRigidBody.IsAtRest: Boolean;
begin
  Result := FCurrent.AtRest >= 0;
end;

function TD3PhysicsRigidBody.GetRestStartTime: Integer;
begin
  Result := FCurrent.AtRest;
end;

function TD3PhysicsRigidBody.IsParametric: Boolean;
begin
  Result := False;
end;

function TD3PhysicsRigidBody.GetOrigin: TIdVec3;
begin
  Result := FCurrent.I.Position;
end;

function TD3PhysicsRigidBody.GetAxis: TIdMat3;
begin
  Result := FCurrent.I.Orientation;
end;

procedure TD3PhysicsRigidBody.SetOrigin(const AOrigin: TIdVec3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FCurrent.LocalOrigin := AOrigin;
  if FHasMaster and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.I.Position := LMasterOrigin + AOrigin * LMasterAxis;
  end
  else
    FCurrent.I.Position := AOrigin;

  if Assigned(FClipModel) then
    FClip.Link(FClipModel, FSelf, FClipModel.Id, TD3ClipConvert.ToGeo(FCurrent.I.Position), FClipModel.Axis);

  Activate;
end;

procedure TD3PhysicsRigidBody.SetAxis(const AAxis: TIdMat3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FCurrent.LocalAxis := AAxis;
  if FHasMaster and FOrientated and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.I.Orientation := AAxis * LMasterAxis;
  end
  else
    FCurrent.I.Orientation := AAxis;

  if Assigned(FClipModel) then
    FClip.Link(FClipModel, FSelf, FClipModel.Id, FClipModel.Origin, TD3ClipConvert.ToGeo(FCurrent.I.Orientation));

  Activate;
end;

function TD3PhysicsRigidBody.WorldInverseInertia(const AOrientation: TIdMat3): TIdMat3;
begin
  Result := AOrientation.Transpose * FInverseInertiaTensor * AOrientation;
end;

function TD3PhysicsRigidBody.WorldCenterOfMass: TIdVec3;
begin
  Result := FCurrent.I.Position + FCenterOfMass * FCurrent.I.Orientation;
end;

function TD3PhysicsRigidBody.EntityByNumber(const ANumber: Integer): TD3Entity;
begin
  if (ANumber < 0) or (ANumber >= D3_MAX_GENTITIES) then
    Result := nil
  else
    Result := FGame.GetEntityByNumber(ANumber);
end;

// idPhysics_RigidBody::Integrate with idODE_Euler and RigidBodyDerivatives. The orientation is transposed while the
// derivatives are computed, as in the original
procedure TD3PhysicsRigidBody.Integrate(const ADeltaTime: Single; var ANext: TState);
var
  LPosition: TIdVec3;
  LOrientation: TIdMat3;
  LInverseWorldInertia: TIdMat3;
  LAngularVelocity: TIdVec3;
  LLinearVelocity: TIdVec3;
  LAngularMatrix: TIdMat3;
  LForce: TIdVec3;
  LTorque: TIdVec3;
begin
  LPosition := FCurrent.I.Position;
  FCurrent.I.Position := FCurrent.I.Position + FCenterOfMass * FCurrent.I.Orientation;

  FCurrent.I.Orientation.TransposeSelf;
  LOrientation := FCurrent.I.Orientation;

  LInverseWorldInertia := LOrientation * FInverseInertiaTensor * LOrientation.Transpose;
  LAngularVelocity := LInverseWorldInertia * FCurrent.I.AngularMomentum;
  LLinearVelocity := FInverseMass * FCurrent.I.LinearMomentum;
  LAngularMatrix := TIdMat3.SkewSymmetric(LAngularVelocity) * LOrientation;
  LForce := (-FLinearFriction) * FCurrent.I.LinearMomentum + FCurrent.ExternalForce;
  LTorque := (-FAngularFriction) * FCurrent.I.AngularMomentum + FCurrent.ExternalTorque;

  ANext.I.Position := FCurrent.I.Position + ADeltaTime * LLinearVelocity;
  ANext.I.Orientation := LOrientation + LAngularMatrix * ADeltaTime;
  ANext.I.LinearMomentum := FCurrent.I.LinearMomentum + ADeltaTime * LForce;
  ANext.I.AngularMomentum := FCurrent.I.AngularMomentum + ADeltaTime * LTorque;
  ANext.I.Orientation.OrthoNormalizeSelf;

  // apply gravity
  ANext.I.LinearMomentum := ANext.I.LinearMomentum + (ADeltaTime * FGravity) * FMass;

  FCurrent.I.Orientation.TransposeSelf;
  ANext.I.Orientation.TransposeSelf;

  FCurrent.I.Position := LPosition;
  ANext.I.Position := ANext.I.Position - FCenterOfMass * ANext.I.Orientation;

  ANext.AtRest := FCurrent.AtRest;
end;

function TD3PhysicsRigidBody.CheckForCollisions(var ANext: TState; out ACollision: TCollisionTrace): Boolean;
var
  LAxis: TIdMat3;
  LRotation: TIdRotation;
begin
  LAxis := FCurrent.I.Orientation.TransposeMultiply(ANext.I.Orientation);
  LRotation := TIdRotationConversions.MatToRotation(LAxis);
  LRotation.SetOrigin(FCurrent.I.Position);

  // if there was a collision the next state is the state at the moment of impact
  Result := FClip.Motion(ACollision, TD3ClipConvert.ToGeo(FCurrent.I.Position),
    TD3ClipConvert.ToGeo(ANext.I.Position), LRotation, FClipModel,
    TD3ClipConvert.ToGeo(FCurrent.I.Orientation), FClipMask, FSelf);
  if Result then
  begin
    ANext.I.Position := TD3ClipConvert.ToId(ACollision.EndPos);
    ANext.I.Orientation := TD3ClipConvert.ToId(ACollision.EndAxis);
    ANext.I.LinearMomentum := FCurrent.I.LinearMomentum;
    ANext.I.AngularMomentum := FCurrent.I.AngularMomentum;
  end;
end;

function TD3PhysicsRigidBody.CollisionImpulse(const ACollision: TCollisionTrace; out AImpulse: TIdVec3): Boolean;
var
  LR: TIdVec3;
  LVelocity: TIdVec3;
  LAngularVelocity: TIdVec3;
  LNormal: TIdVec3;
  LInverseWorldInertia: TIdMat3;
  LNumerator: Single;
  LDenominator: Single;
  LSpeed: Single;
  LInfo: TD3ImpactInfo;
  LOther: TD3Entity;
begin
  // get info from the other entity involved
  LInfo := Default(TD3ImpactInfo);
  LOther := EntityByNumber(ACollision.C.EntityNum);
  if Assigned(LOther) then
    LInfo := LOther.GetImpactInfo(ACollision.C.Id, TD3ClipConvert.ToId(ACollision.C.Point));

  LNormal := TD3ClipConvert.ToId(ACollision.C.Normal);
  // collision point relative to the body center of mass
  LR := TD3ClipConvert.ToId(ACollision.C.Point) - WorldCenterOfMass;
  // the velocity at the collision point
  LInverseWorldInertia := WorldInverseInertia(FCurrent.I.Orientation);
  LAngularVelocity := LInverseWorldInertia * FCurrent.I.AngularMomentum;
  LVelocity := FInverseMass * FCurrent.I.LinearMomentum + LAngularVelocity.Cross(LR);
  // subtract velocity of other entity
  LVelocity := LVelocity - LInfo.Velocity;

  // velocity in normal direction
  LSpeed := LVelocity * LNormal;

  if LSpeed > -D3_STOP_SPEED then
    LNumerator := D3_STOP_SPEED
  else
    LNumerator := -(1.0 + FBouncyness) * LSpeed;
  LDenominator := FInverseMass + ((LInverseWorldInertia * LR.Cross(LNormal)).Cross(LR) * LNormal);
  if LInfo.InvMass <> 0 then
    LDenominator := LDenominator + LInfo.InvMass +
      ((LInfo.InvInertiaTensor * LInfo.Position.Cross(LNormal)).Cross(LInfo.Position) * LNormal);
  AImpulse := (LNumerator / LDenominator) * LNormal;

  // update linear and angular momentum with impulse
  FCurrent.I.LinearMomentum := FCurrent.I.LinearMomentum + AImpulse;
  FCurrent.I.AngularMomentum := FCurrent.I.AngularMomentum + LR.Cross(AImpulse);

  // if no movement at all don't blow up
  if ACollision.Fraction < 0.0001 then
  begin
    FCurrent.I.LinearMomentum := FCurrent.I.LinearMomentum * 0.5;
    FCurrent.I.AngularMomentum := FCurrent.I.AngularMomentum * 0.5;
  end;

  // let the entity know about the collision
  Result := FSelf.Collide(ACollision, LVelocity);
end;

procedure TD3PhysicsRigidBody.ContactFriction;
var
  LIndex: Integer;
  LMagnitude: Single;
  LNumerator: Single;
  LDenominator: Single;
  LInverseWorldInertia: TIdMat3;
  LAngularVelocity: TIdVec3;
  LMassCenter: TIdVec3;
  LR: TIdVec3;
  LVelocity: TIdVec3;
  LContactNormal: TIdVec3;
  LNormal: TIdVec3;
  LImpulse: TIdVec3;
  LNormalVelocity: TIdVec3;
begin
  LInverseWorldInertia := WorldInverseInertia(FCurrent.I.Orientation);
  LMassCenter := WorldCenterOfMass;

  for LIndex := 0 to FContacts.Count - 1 do
  begin
    LContactNormal := TD3ClipConvert.ToId(FContacts[LIndex].Normal);
    LR := TD3ClipConvert.ToId(FContacts[LIndex].Point) - LMassCenter;

    // calculate velocity at contact point
    LAngularVelocity := LInverseWorldInertia * FCurrent.I.AngularMomentum;
    LVelocity := FInverseMass * FCurrent.I.LinearMomentum + LAngularVelocity.Cross(LR);

    // velocity along normal vector
    LNormalVelocity := (LVelocity * LContactNormal) * LContactNormal;

    // calculate friction impulse
    LNormal := -(LVelocity - LNormalVelocity);
    LMagnitude := LNormal.Normalize;
    LNumerator := FContactFriction * LMagnitude;
    LDenominator := FInverseMass + ((LInverseWorldInertia * LR.Cross(LNormal)).Cross(LR) * LNormal);
    LImpulse := (LNumerator / LDenominator) * LNormal;

    // apply friction impulse
    FCurrent.I.LinearMomentum := FCurrent.I.LinearMomentum + LImpulse;
    FCurrent.I.AngularMomentum := FCurrent.I.AngularMomentum + LR.Cross(LImpulse);

    // if moving towards the surface at the contact point
    if LNormalVelocity * LContactNormal < 0 then
    begin
      // calculate impulse
      LNormal := -LNormalVelocity;
      LNumerator := LNormal.Normalize;
      LDenominator := FInverseMass + ((LInverseWorldInertia * LR.Cross(LNormal)).Cross(LR) * LNormal);
      LImpulse := (LNumerator / LDenominator) * LNormal;

      // apply impulse
      FCurrent.I.LinearMomentum := FCurrent.I.LinearMomentum + LImpulse;
      FCurrent.I.AngularMomentum := FCurrent.I.AngularMomentum + LR.Cross(LImpulse);
    end;
  end;
end;

function TD3PhysicsRigidBody.TestIfAtRest: Boolean;
var
  LIndex: Integer;
  LGravitySpeed: Single;
  LVelocity: TIdVec3;
  LAngularVelocity: TIdVec3;
  LNormal: TIdVec3;
  LPoint: TIdVec3;
  LInverseWorldInertia: TIdMat3;
  LWinding: TGeoWinding;
  LGravityNormal: TGeoVec3;
begin
  if FCurrent.AtRest >= 0 then
    Exit(True);

  // need at least 3 contact points to come to rest
  if FContacts.Count < 3 then
    Exit(False);

  // get average contact plane normal
  LNormal.Zero;
  for LIndex := 0 to FContacts.Count - 1 do
    LNormal := LNormal + TD3ClipConvert.ToId(FContacts[LIndex].Normal);
  LNormal := LNormal / Single(FContacts.Count);
  LNormal.Normalize;

  // if on a too steep surface
  if (LNormal * FGravityNormal) > -0.7 then
    Exit(False);

  LGravityNormal := TD3ClipConvert.ToGeo(FGravityNormal);
  LWinding := TGeoWinding.Create;
  try
    for LIndex := 0 to FContacts.Count - 1 do
    begin
      // project the point onto the plane through the origin orthogonal to the gravity
      LPoint := TD3ClipConvert.ToId(FContacts[LIndex].Point);
      LPoint := LPoint - (LPoint * FGravityNormal) * FGravityNormal;
      LWinding.AddToConvexHull(TD3ClipConvert.ToGeo(LPoint), LGravityNormal);
    end;

    // need at least 3 contact points to come to rest
    if LWinding.NumPoints < 3 then
      Exit(False);

    // center of mass in world space
    LPoint := WorldCenterOfMass;
    LPoint := LPoint - (LPoint * FGravityNormal) * FGravityNormal;

    // if the point is not inside the winding
    if not LWinding.PointInside(LGravityNormal, TD3ClipConvert.ToGeo(LPoint), 0) then
      Exit(False);
  finally
    LWinding.Free;
  end;

  // linear velocity of the body, split along the gravity and orthogonal to it
  LVelocity := FInverseMass * FCurrent.I.LinearMomentum;
  LGravitySpeed := LVelocity * FGravityNormal;
  LVelocity := LVelocity - LGravitySpeed * FGravityNormal;

  // if too much velocity
  if LVelocity.Length > D3_STOP_SPEED then
    Exit(False);
  if (LGravitySpeed > 2.0 * D3_STOP_SPEED) or (LGravitySpeed < -2.0 * D3_STOP_SPEED) then
    Exit(False);

  // calculate rotational velocity (the orientation is not transposed here in the original)
  LInverseWorldInertia := FCurrent.I.Orientation * FInverseInertiaTensor * FCurrent.I.Orientation.Transpose;
  LAngularVelocity := LInverseWorldInertia * FCurrent.I.AngularMomentum;

  // if too much rotational velocity
  Result := not (LAngularVelocity.LengthSqr > D3_STOP_SPEED);
end;

procedure TD3PhysicsRigidBody.DropToFloorAndRest;
var
  LDown: TIdVec3;
  LTrace: TCollisionTrace;
begin
  if FTestSolid then
  begin
    FTestSolid := False;
    // in solid: rest where it is (the developer warning of the original is not printed)
    if FClip.Contents(TD3ClipConvert.ToGeo(FCurrent.I.Position), FClipModel,
      TD3ClipConvert.ToGeo(FCurrent.I.Orientation), FClipMask, FSelf) <> 0 then
    begin
      Rest;
      FDropToFloor := False;
      Exit;
    end;
  end;

  // put the body on the floor
  LDown := FCurrent.I.Position + FGravityNormal * D3_DROP_TO_FLOOR_DISTANCE;
  FClip.Translation(LTrace, TD3ClipConvert.ToGeo(FCurrent.I.Position), TD3ClipConvert.ToGeo(LDown), FClipModel,
    TD3ClipConvert.ToGeo(FCurrent.I.Orientation), FClipMask, FSelf);
  FCurrent.I.Position := TD3ClipConvert.ToId(LTrace.EndPos);
  FClip.Link(FClipModel, FSelf, FClipModel.Id, LTrace.EndPos, TD3ClipConvert.ToGeo(FCurrent.I.Orientation));

  // if on the floor already
  if LTrace.Fraction = 0 then
  begin
    EvaluateContacts;
    Rest;
    FDropToFloor := False;
  end
  else if IsOutsideWorld then
  begin
    Warn(AnsiString(Format(SOutsideWorld, [string(FSelf.GetName), string(FCurrent.I.Position.ToString(0))])));
    Rest;
    FDropToFloor := False;
  end;
end;

function TD3PhysicsRigidBody.EvaluateContacts: Boolean;
var
  LDirection: TIdVec3;
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  ClearContacts;

  // the contacts are searched along the momentum the body is about to have
  LDirection := FCurrent.I.LinearMomentum + (FCurrent.LastTimeStep * FGravity) * FMass;
  LDirection.Normalize;
  FClip.Contacts(FContacts, D3_MAX_CONTACTS, FClipModel.Origin, TD3ClipConvert.ToGeo(LDirection),
    D3_CONTACT_EPSILON, FClipModel, FClipModel.Axis, FClipMask, FSelf);

  // tell the entities in contact
  for LIndex := 0 to FContacts.Count - 1 do
  begin
    LEntity := EntityByNumber(FContacts[LIndex].EntityNum);
    if Assigned(LEntity) and (LEntity <> FSelf) then
      LEntity.AddContactEntity(FSelf);
  end;

  Result := FContacts.Count <> 0;
end;

procedure TD3PhysicsRigidBody.ClearContacts;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to FContacts.Count - 1 do
  begin
    LEntity := EntityByNumber(FContacts[LIndex].EntityNum);
    if Assigned(LEntity) then
      LEntity.RemoveContactEntity(FSelf);
  end;
  FContacts.Clear;
end;

procedure TD3PhysicsRigidBody.ActivateContactEntities;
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

procedure TD3PhysicsRigidBody.AddContactEntity(const AEntity: TObject);
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LFound: Boolean;
begin
  LFound := False;
  LIndex := 0;
  while LIndex < FContactEntities.Count do
  begin
    LEntity := FContactEntities[LIndex].GetEntity(FGame);
    if LEntity = AEntity then
      LFound := True;
    if Assigned(LEntity) then
      Inc(LIndex)
    else
      FContactEntities.Delete(LIndex);
  end;
  if not LFound then
    FContactEntities.Add(TD3EntityPtr.Make(FGame, TD3Entity(AEntity)));
end;

procedure TD3PhysicsRigidBody.RemoveContactEntity(const AEntity: TObject);
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  LIndex := 0;
  while LIndex < FContactEntities.Count do
  begin
    LEntity := FContactEntities[LIndex].GetEntity(FGame);
    if not Assigned(LEntity) then
    begin
      FContactEntities.Delete(LIndex);
      Continue;
    end;
    if LEntity = AEntity then
    begin
      FContactEntities.Delete(LIndex);
      Exit;
    end;
    Inc(LIndex);
  end;
end;

function TD3PhysicsRigidBody.IsOutsideWorld: Boolean;
var
  LWorld: TGeoBounds;
begin
  LWorld := FClip.WorldBounds.Expand(D3_WORLD_EXPAND);
  Result := not LWorld.IntersectsBounds(FClipModel.AbsBounds);
end;

// the branch of Evaluate for a body bound to a master: it follows the master and the momentum says how fast
function TD3PhysicsRigidBody.EvaluateOnMaster(const ATimeStep: Single): Boolean;
var
  LOldOrigin: TIdVec3;
  LOldAxis: TIdMat3;
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
  LDelta: TIdMat3;
  LAngularVelocity: TIdVec3;
begin
  LOldOrigin := FCurrent.I.Position;
  LOldAxis := FCurrent.I.Orientation;
  FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
  FCurrent.I.Position := LMasterOrigin + FCurrent.LocalOrigin * LMasterAxis;
  if FOrientated then
    FCurrent.I.Orientation := FCurrent.LocalAxis * LMasterAxis
  else
    FCurrent.I.Orientation := FCurrent.LocalAxis;
  Link;
  // a frame with no time gives no velocity (the original divides by zero)
  if ATimeStep > 0 then
  begin
    FCurrent.I.LinearMomentum := FMass * ((FCurrent.I.Position - LOldOrigin) / ATimeStep);
    LDelta := FCurrent.I.Orientation * LOldAxis.Transpose;
    LAngularVelocity := TIdRotationConversions.MatToAngularVelocity(LDelta) / ATimeStep;
    FCurrent.I.AngularMomentum := FInertiaTensor * LAngularVelocity;
  end;
  FCurrent.ExternalForce.Zero;
  FCurrent.ExternalTorque.Zero;

  Result := (FCurrent.I.Position <> LOldOrigin) or (FCurrent.I.Orientation <> LOldAxis);
end;

function TD3PhysicsRigidBody.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
var
  LNext: TState;
  LCollision: TCollisionTrace;
  LImpulse: TIdVec3;
  LOther: TD3Entity;
  LTimeStep: Single;
  LCollided: Boolean;
  LCameToRest: Boolean;
begin
  if not Assigned(FClipModel) then
    Exit(False);

  LCameToRest := False;
  LTimeStep := ATimeStepMSec * D3_MS2SEC;
  FCurrent.LastTimeStep := LTimeStep;

  if FHasMaster and Assigned(FHost.GetMasterPosition) then
    Exit(EvaluateOnMaster(LTimeStep));

  // if the body is at rest
  if (FCurrent.AtRest >= 0) or (LTimeStep <= 0) then
    Exit(False);

  // if putting the body to rest
  if FDropToFloor then
  begin
    DropToFloorAndRest;
    FCurrent.ExternalForce.Zero;
    FCurrent.ExternalTorque.Zero;
    Exit(True);
  end;

  FClipModel.Unlink;

  LNext := FCurrent;
  // calculate next position and orientation
  Integrate(LTimeStep, LNext);
  // check for collisions from the current to the next state
  LCollided := CheckForCollisions(LNext, LCollision);
  // set the new state
  FCurrent := LNext;

  LImpulse.Zero;
  if LCollided and CollisionImpulse(LCollision, LImpulse) then
    FCurrent.AtRest := FHost.GetTime();

  // update the position of the clip model
  Link;

  if not FNoContact then
  begin
    EvaluateContacts;
    if TestIfAtRest then
    begin
      Rest;
      LCameToRest := True;
    end
    else
      ContactFriction;
  end;

  if FCurrent.AtRest < 0 then
    ActivateContactEntities;

  if LCollided then
  begin
    // apply the impact to the other entity if the body did not come to rest or the other one is not at rest
    LOther := EntityByNumber(LCollision.C.EntityNum);
    if Assigned(LOther) and ((not LCameToRest) or (not LOther.IsAtRest)) then
      LOther.ApplyImpulse(LCollision.C.Id, TD3ClipConvert.ToId(LCollision.C.Point), -LImpulse);
  end;

  // the original moves the momentum into the frame of a pusher and back only in lines left commented out
  FCurrent.PushLinearVelocity.Zero;
  FCurrent.PushAngularVelocity.Zero;

  FCurrent.LastTimeStep := LTimeStep;
  FCurrent.ExternalForce.Zero;
  FCurrent.ExternalTorque.Zero;

  if IsOutsideWorld then
  begin
    Warn(AnsiString(Format(SMovedOutsideWorld, [string(FSelf.GetName), string(FCurrent.I.Position.ToString(0))])));
    Rest;
  end;

  Result := True;
end;

procedure TD3PhysicsRigidBody.UpdateTime(const AEndTimeMSec: Integer);
begin
end;

function TD3PhysicsRigidBody.GetTime: Integer;
begin
  Result := FHost.GetTime();
end;

function TD3PhysicsRigidBody.GetLinearEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsRigidBody.GetAngularEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsRigidBody.GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
var
  LAngularVelocity: TIdVec3;
begin
  Result.InvMass := FInverseMass;
  Result.InvInertiaTensor := WorldInverseInertia(FCurrent.I.Orientation);
  LAngularVelocity := Result.InvInertiaTensor * FCurrent.I.AngularMomentum;
  Result.Position := APoint - WorldCenterOfMass;
  Result.Velocity := FInverseMass * FCurrent.I.LinearMomentum + LAngularVelocity.Cross(Result.Position);
end;

procedure TD3PhysicsRigidBody.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
var
  LArm: TIdVec3;
begin
  if FNoImpact then
    Exit;
  LArm := APoint - WorldCenterOfMass;
  FCurrent.I.LinearMomentum := FCurrent.I.LinearMomentum + AImpulse;
  FCurrent.I.AngularMomentum := FCurrent.I.AngularMomentum + LArm.Cross(AImpulse);
  Activate;
end;

procedure TD3PhysicsRigidBody.SetLinearVelocity(const AVelocity: TIdVec3);
begin
  FCurrent.I.LinearMomentum := AVelocity * FMass;
  Activate;
end;

function TD3PhysicsRigidBody.GetLinearVelocity: TIdVec3;
begin
  Result := FCurrent.I.LinearMomentum * FInverseMass;
end;

procedure TD3PhysicsRigidBody.SetAngularVelocity(const AVelocity: TIdVec3);
begin
  FCurrent.I.AngularMomentum := AVelocity * FInertiaTensor;
  Activate;
end;

function TD3PhysicsRigidBody.GetAngularVelocity: TIdVec3;
begin
  Result := WorldInverseInertia(FCurrent.I.Orientation) * FCurrent.I.AngularMomentum;
end;

procedure TD3PhysicsRigidBody.SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  SetLinearVelocity(AVelocity);
end;

function TD3PhysicsRigidBody.GetBodyAngularVelocity(const AId: Integer): TIdVec3;
begin
  Result := GetAngularVelocity;
end;

procedure TD3PhysicsRigidBody.SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  SetAngularVelocity(AVelocity);
end;

procedure TD3PhysicsRigidBody.SetMaster(const AHasMaster, AOrientated: Boolean);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if AHasMaster then
  begin
    if FHasMaster or (not Assigned(FHost.GetMasterPosition)) then
      Exit;
    // transform from world space to master space
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.LocalOrigin := (FCurrent.I.Position - LMasterOrigin) * LMasterAxis.Transpose;
    if AOrientated then
      FCurrent.LocalAxis := FCurrent.I.Orientation * LMasterAxis.Transpose
    else
      FCurrent.LocalAxis := FCurrent.I.Orientation;
    FHasMaster := True;
    FOrientated := AOrientated;
    ClearContacts;
  end
  else if FHasMaster then
  begin
    FHasMaster := False;
    Activate;
  end;
end;

procedure TD3PhysicsRigidBody.SetContents(const AContents: Integer);
begin
  if Assigned(FClipModel) then
    FClipModel.Contents := AContents;
end;

function TD3PhysicsRigidBody.GetContents: Integer;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.Contents
  else
    Result := 0;
end;

function TD3PhysicsRigidBody.GetClipModel: TD3ClipModel;
begin
  Result := FClipModel;
end;

function TD3PhysicsRigidBody.GetNumClipModels: Integer;
begin
  Result := Ord(Assigned(FClipModel));
end;

function TD3PhysicsRigidBody.GetAbsBoundsMin: TIdVec3;
begin
  if Assigned(FClipModel) then
    Result := TD3ClipConvert.ToId(FClipModel.AbsBounds.Mins)
  else
    Result := FCurrent.I.Position;
end;

function TD3PhysicsRigidBody.GetAbsBoundsMax: TIdVec3;
begin
  if Assigned(FClipModel) then
    Result := TD3ClipConvert.ToId(FClipModel.AbsBounds.Maxs)
  else
    Result := FCurrent.I.Position;
end;

procedure TD3PhysicsRigidBody.DisableClip;
begin
  if Assigned(FClipModel) then
    FClipModel.Disable;
end;

procedure TD3PhysicsRigidBody.EnableClip;
begin
  if Assigned(FClipModel) then
    FClipModel.Enable;
end;

procedure TD3PhysicsRigidBody.UnlinkClip;
begin
  if Assigned(FClipModel) then
    FClipModel.Unlink;
end;

procedure TD3PhysicsRigidBody.LinkClip;
begin
  if Assigned(FClipModel) then
    Link;
end;

function TD3PhysicsRigidBody.ClipContents(const AModel: TD3ClipModel): Integer;
begin
  if not Assigned(FClipModel) then
    Result := 0
  else if Assigned(AModel) then
    Result := FClip.ContentsModel(FClipModel.Origin, FClipModel, FClipModel.Axis, -1, AModel.Handle, AModel.Origin,
      AModel.Axis)
  else
    Result := FClip.Contents(FClipModel.Origin, FClipModel, FClipModel.Axis, -1, nil);
end;

function TD3PhysicsRigidBody.GetNumContacts: Integer;
begin
  Result := FContacts.Count;
end;

function TD3PhysicsRigidBody.IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean;
  const AId: Integer): Boolean;
var
  LContact: TContactInfo;
begin
  for LContact in FContacts do
    if (LContact.EntityNum = AEntityNum) and ((not ACheckId) or (LContact.Id = AId)) and
      (TD3ClipConvert.ToId(LContact.Normal) * -FGravityNormal > 0.0) then
      Exit(True);
  Result := False;
end;

function TD3PhysicsRigidBody.HasGroundContacts: Boolean;
var
  LContact: TContactInfo;
begin
  for LContact in FContacts do
    if TD3ClipConvert.ToId(LContact.Normal) * -FGravityNormal > 0.0 then
      Exit(True);
  Result := False;
end;

function TD3PhysicsRigidBody.GetGravity: TIdVec3;
begin
  Result := FGravity;
end;

function TD3PhysicsRigidBody.GetGravityNormal: TIdVec3;
begin
  Result := FGravityNormal;
end;

function TD3PhysicsRigidBody.GetBounds: TGeoBounds;
begin
  if Assigned(FClipModel) then
    Result := FClipModel.Bounds
  else
    Result.Zero;
end;

function TD3PhysicsRigidBody.IsGroundEntity(const AEntityNum: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, False, 0);
end;

function TD3PhysicsRigidBody.IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, True, AId);
end;

procedure TD3PhysicsRigidBody.Translate(const ATranslation: TIdVec3);
begin
  FCurrent.LocalOrigin := FCurrent.LocalOrigin + ATranslation;
  FCurrent.I.Position := FCurrent.I.Position + ATranslation;
  if Assigned(FClipModel) then
    FClip.Link(FClipModel, FSelf, FClipModel.Id, TD3ClipConvert.ToGeo(FCurrent.I.Position), FClipModel.Axis);
  Activate;
end;

procedure TD3PhysicsRigidBody.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  LRotation := ARotation;
  FCurrent.I.Orientation := FCurrent.I.Orientation * LRotation.ToMat3;
  FCurrent.I.Position := LRotation * FCurrent.I.Position;

  if FHasMaster and Assigned(FHost.GetMasterPosition) then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FCurrent.LocalAxis := FCurrent.LocalAxis * LRotation.ToMat3;
    FCurrent.LocalOrigin := (FCurrent.I.Position - LMasterOrigin) * LMasterAxis.Transpose;
  end
  else
  begin
    FCurrent.LocalAxis := FCurrent.I.Orientation;
    FCurrent.LocalOrigin := FCurrent.I.Position;
  end;

  if Assigned(FClipModel) then
    Link;
  Activate;
end;

procedure TD3PhysicsRigidBody.ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
begin
  TD3PushClip.Translation(AResults, FClip, FClipModel, FClipMask, FSelf, ATranslation, AModel);
end;

procedure TD3PhysicsRigidBody.ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
  const AModel: ID3PushClipModel);
begin
  TD3PushClip.Rotation(AResults, FClip, FClipModel, FClipMask, FSelf, ARotation, AModel);
end;

procedure TD3PhysicsRigidBody.SaveState;
begin
  FSaved := FCurrent;
end;

procedure TD3PhysicsRigidBody.RestoreState;
begin
  FCurrent := FSaved;
  if not Assigned(FClipModel) then
    Exit;
  Link;
  EvaluateContacts;
end;

procedure TD3PhysicsRigidBody.PushEvaluateContacts;
begin
  if Assigned(FClipModel) then
    EvaluateContacts;
end;

function TD3PhysicsRigidBody.IsActorPhysics: Boolean;
begin
  Result := False;
end;

procedure TD3PhysicsRigidBody.SetPushed(const ADeltaTime: Integer);
var
  LRotation: TIdRotation;
begin
  // the original takes the rotation of the saved orientation times the current one (no transpose)
  LRotation := TIdRotationConversions.MatToRotation(FSaved.I.Orientation * FCurrent.I.Orientation);

  // velocity with which the body is pushed
  FCurrent.PushLinearVelocity := FCurrent.PushLinearVelocity +
    (FCurrent.I.Position - FSaved.I.Position) / (ADeltaTime * D3_MS2SEC);
  FCurrent.PushAngularVelocity := FCurrent.PushAngularVelocity +
    LRotation.Vector * -(LRotation.Angle * ID_DEG2RAD) / (ADeltaTime * D3_MS2SEC);
end;

function TD3PhysicsRigidBody.GetPushedLinearVelocity: TIdVec3;
begin
  Result := FCurrent.PushLinearVelocity;
end;

function TD3PhysicsRigidBody.GetPushedAngularVelocity: TIdVec3;
begin
  Result := FCurrent.PushAngularVelocity;
end;

function TD3PhysicsRigidBody.GetLocalOrigin: TIdVec3;
begin
  Result := FCurrent.LocalOrigin;
end;

function TD3PhysicsRigidBody.GetLocalAxis: TIdMat3;
begin
  Result := FCurrent.LocalAxis;
end;

class procedure TD3PhysicsRigidBody.WriteState(const ASave: ID3SaveGame; const AState: TState);
begin
  ASave.WriteInt(AState.AtRest);
  ASave.WriteFloat(AState.LastTimeStep);
  ASave.WriteVec3(AState.LocalOrigin);
  ASave.WriteMat3(AState.LocalAxis);
  ASave.WriteVec3(AState.ExternalForce);
  ASave.WriteVec3(AState.ExternalTorque);
  ASave.WriteVec3(AState.I.Position);
  ASave.WriteMat3(AState.I.Orientation);
  ASave.WriteVec3(AState.I.LinearMomentum);
  ASave.WriteVec3(AState.I.AngularMomentum);
  // pushVelocity (idVec6) of rigidBodyPState_t
  ASave.WriteVec3(AState.PushLinearVelocity);
  ASave.WriteVec3(AState.PushAngularVelocity);
end;

class procedure TD3PhysicsRigidBody.ReadState(const ARestore: ID3RestoreGame; var AState: TState);
begin
  AState.AtRest := ARestore.ReadInt;
  AState.LastTimeStep := ARestore.ReadFloat;
  AState.LocalOrigin := ARestore.ReadVec3;
  AState.LocalAxis := ARestore.ReadMat3;
  AState.ExternalForce := ARestore.ReadVec3;
  AState.ExternalTorque := ARestore.ReadVec3;
  AState.I.Position := ARestore.ReadVec3;
  AState.I.Orientation := ARestore.ReadMat3;
  AState.I.LinearMomentum := ARestore.ReadVec3;
  AState.I.AngularMomentum := ARestore.ReadVec3;
  AState.PushLinearVelocity := ARestore.ReadVec3;
  AState.PushAngularVelocity := ARestore.ReadVec3;
end;

procedure TD3PhysicsRigidBody.SaveTo(const ASave: ID3SaveGame);
begin
  // idPhysics_RigidBody_SavePState of current and saved
  WriteState(ASave, FCurrent);
  WriteState(ASave, FSaved);
  ASave.WriteInt(FClipMask);
  ASave.WriteFloat(FLinearFriction);
  ASave.WriteFloat(FAngularFriction);
  ASave.WriteFloat(FContactFriction);
  ASave.WriteFloat(FBouncyness);
  ASave.WriteFloat(FMass);
  ASave.WriteFloat(FInverseMass);
  ASave.WriteVec3(FCenterOfMass);
  ASave.WriteMat3(FInertiaTensor);
  ASave.WriteMat3(FInverseInertiaTensor);
  ASave.WriteVec3(FGravity);
  ASave.WriteVec3(FGravityNormal);
  ASave.WriteBool(FDropToFloor);
  ASave.WriteBool(FTestSolid);
  ASave.WriteBool(FNoImpact);
  ASave.WriteBool(FNoContact);
  ASave.WriteBool(FHasMaster);
  ASave.WriteBool(FOrientated);
  ASave.WriteBool(Assigned(FClipModel));
  if Assigned(FClipModel) then
  begin
    ASave.WriteInt(FClipModel.Contents);
    ASave.WriteBool(FClipModel.IsEnabled);
    ASave.WriteBool(FClipModel.IsLinked);
  end;
end;

procedure TD3PhysicsRigidBody.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LLinked: Boolean;
begin
  ReadState(ARestore, FCurrent);
  ReadState(ARestore, FSaved);
  FClipMask := ARestore.ReadInt;
  FLinearFriction := ARestore.ReadFloat;
  FAngularFriction := ARestore.ReadFloat;
  FContactFriction := ARestore.ReadFloat;
  FBouncyness := ARestore.ReadFloat;
  FMass := ARestore.ReadFloat;
  FInverseMass := ARestore.ReadFloat;
  FCenterOfMass := ARestore.ReadVec3;
  FInertiaTensor := ARestore.ReadMat3;
  FInverseInertiaTensor := ARestore.ReadMat3;
  FGravity := ARestore.ReadVec3;
  FGravityNormal := ARestore.ReadVec3;
  FDropToFloor := ARestore.ReadBool;
  FTestSolid := ARestore.ReadBool;
  FNoImpact := ARestore.ReadBool;
  FNoContact := ARestore.ReadBool;
  FHasMaster := ARestore.ReadBool;
  FOrientated := ARestore.ReadBool;
  if ARestore.ReadBool <> Assigned(FClipModel) then
    ARestore.Error(SSaveClipModel);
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
    Link
  else
    FClipModel.Unlink;
end;

end.
