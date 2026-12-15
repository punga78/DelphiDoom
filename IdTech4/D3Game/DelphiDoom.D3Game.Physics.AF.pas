{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics of an articulated figure      }
{                                                                              }
{  Structure of idPhysics_AF (game\physics\Physics_AF.h and Physics_AF.cpp of  }
{  Doom 3): the bodies and the constraints, the defaults of the figure, the    }
{  suspend rules (TestIfAtRest, Rest, Activate, PutToRest), Translate and      }
{  Rotate, the collision of every body with Motion (CheckForCollisions with    }
{  SetupCollisionForBody: a body held to the world does not collide with the   }
{  world model) and the impulse of CollisionImpulse.                           }
{                                                                              }
{  A MINIMAL SIMULATION, NOT THE ORIGINAL ONE. idPhysics_AF::Evaluate builds   }
{  the primary and auxiliary constraints of the trees (idAFTree), factorizes   }
{  them and solves the contacts and the limits with an LCP (idLCP, idMatX):     }
{  about 6000 lines that this repository does not have. Here the bodies are    }
{  integrated like the original does (gravity, the velocity of the next state, }
{  linear and angular friction, the orientation by the rotation of the angular }
{  velocity), the constraints are solved by sequential impulses (see           }
{  DelphiDoom.D3Game.AF.Constraint), and a collision gives an impulse to the   }
{  body and to the other entity (no contact constraints: a figure that lies    }
{  on the floor keeps hitting it and is put to rest by the rest test).         }
{  No parity with the C++. Not simulated: limits, joint friction, the slider    }
{  and the spring, self collision, contact friction scale/dent, the time       }
{  scale ramp, push velocities, binding to a master, Save, Restore, snapshots. }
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
unit DelphiDoom.D3Game.Physics.AF;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Physics.Impact.Intf, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint;

type
  /// <summary>
  ///   idPhysics_AF: the bodies and the constraints of a figure. The first body is the base: the origin and the axis of
  ///   the physics are the ones of body 0. It owns the bodies, their clip models and the constraints.
  /// </summary>
  TD3PhysicsAF = class(TInterfacedObject, ID3Physics, ID3ImpactPhysics)
  strict private
    FHost: TD3PhysicsHost;
    FGame: ID3EntityGame;
    FClip: TD3Clip;
    // the entity the figure moves; not owned (it owns the physics through an interface)
    FSelf: TD3Entity;
    FBodies: TObjectList<TD3AFBody>;
    FConstraints: TObjectList<TD3AFConstraint>;
    FGravity: TIdVec3;
    FLinearFriction: Single;
    FAngularFriction: Single;
    FContactFriction: Single;
    FBouncyness: Single;
    FClipMask: Integer;
    FSuspendVelocity: TIdVec2;
    FSuspendAcceleration: TIdVec2;
    FNoMoveTime: Single;
    FNoMoveTranslation: Single;
    FNoMoveRotation: Single;
    FMinMoveTime: Single;
    FMaxMoveTime: Single;
    FTotalMass: Single;
    FSelfCollision: Boolean;
    FNoImpact: Boolean;
    FAtRest: Integer;
    FActivateTime: Single;
    FLastTimeStep: Single;
    FClipEnabled: Boolean;
    FMovedOutside: Boolean;
    procedure Warn(const AText: AnsiString);
    procedure LinkBody(const ABody: TD3AFBody);
    function BodyOfId(const AId: Integer): TD3AFBody;
    function PassEntity(const ABody: TD3AFBody): TObject;
    procedure Integrate(const ABody: TD3AFBody; const ATimeStep: Single; out AOrigin: TIdVec3; out AAxis: TIdMat3);
    function MoveBody(const ABody: TD3AFBody; const AOrigin: TIdVec3; const AAxis: TIdMat3;
      out ACollision: TCollisionTrace): Boolean;
    function CollisionImpulse(const ABody: TD3AFBody; const ACollision: TCollisionTrace): Boolean;
    function TestIfAtRest(const ATimeStep: Single): Boolean;
    function IsOutsideWorld: Boolean;
    procedure SolveConstraints(const ATimeStep: Single);
    function EntityByNumber(const ANumber: Integer): TD3Entity;
  public
    /// <summary>Creates the physics of the figure of an entity</summary>
    /// <param name="AHost">the time and the think flags of the entity</param>
    /// <param name="AGame">the other entities</param>
    /// <param name="AClip">the game's clip</param>
    /// <param name="ASelf">the entity the figure moves</param>
    constructor Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
      const ASelf: TD3Entity);
    destructor Destroy; override;
    /// <summary>idPhysics_AF::SetGravity</summary>
    procedure SetGravity(const AGravity: TIdVec3);
    /// <summary>idPhysics_AF::SetClipMask: the default of the bodies that do not have their own</summary>
    procedure SetClipMask(const AMask: Integer);
    /// <summary>idPhysics_AF::SetDefaultFriction</summary>
    procedure SetDefaultFriction(const ALinear, AAngular, AContact: Single);
    /// <summary>idPhysics_AF::SetSuspendSpeed</summary>
    procedure SetSuspendSpeed(const AVelocity, AAcceleration: TIdVec2);
    /// <summary>idPhysics_AF::SetSuspendTolerance</summary>
    procedure SetSuspendTolerance(const ANoMoveTime, ANoMoveTranslation, ANoMoveRotation: Single);
    /// <summary>idPhysics_AF::SetSuspendTime</summary>
    procedure SetSuspendTime(const AMinTime, AMaxTime: Single);
    /// <summary>idPhysics_AF::SetSelfCollision (kept: self collision is not simulated)</summary>
    procedure SetSelfCollision(const ASelfCollision: Boolean);
    /// <summary>idPhysics_AF::SetMass (kept: the masses are the ones of the densities)</summary>
    procedure SetMass(const ATotalMass: Single);
    /// <summary>idPhysics_AF::AddBody: the physics owns the body; an error text for a duplicate</summary>
    function AddBody(const ABody: TD3AFBody; out AError: AnsiString): Integer;
    /// <summary>idPhysics_AF::ForceBodyId: the body takes that place, the one that had it takes the old one</summary>
    procedure ForceBodyId(const ABody: TD3AFBody; const ANewId: Integer);
    /// <summary>idPhysics_AF::AddConstraint: the physics owns the constraint</summary>
    procedure AddConstraint(const AConstraint: TD3AFConstraint);
    /// <summary>idPhysics_AF::GetBody by name (ignoring case); nil if there is none</summary>
    function FindBody(const AName: AnsiString): TD3AFBody;
    /// <summary>idPhysics_AF::GetBody by id; nil if out of range</summary>
    function GetBody(const AId: Integer): TD3AFBody;
    /// <summary>idPhysics_AF::GetBodyId</summary>
    function GetBodyId(const ABody: TD3AFBody): Integer;
    /// <summary>idPhysics_AF::GetNumBodies</summary>
    function GetNumBodies: Integer;
    /// <summary>idPhysics_AF::GetConstraint by name (ignoring case); nil if there is none</summary>
    function FindConstraint(const AName: AnsiString): TD3AFConstraint;
    /// <summary>idPhysics_AF::GetNumConstraints</summary>
    function GetNumConstraints: Integer;
    /// <summary>idPhysics_AF::UpdateClipModels: every clip model goes to its body</summary>
    procedure UpdateClipModels;
    /// <summary>idPhysics_AF::Translate: the bodies and what is held to the world move; wakes the figure</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>idPhysics_AF::Rotate: the bodies and what is held to the world turn about the rotation; wakes it</summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>idPhysics_AF::Rest: the figure stops and leaves the physics thinkers</summary>
    procedure Rest;
    /// <summary>idPhysics_AF::PutToRest</summary>
    procedure PutToRest;
    /// <summary>idPhysics_AF::EnableImpact</summary>
    procedure EnableImpact;
    /// <summary>idPhysics_AF::DisableImpact</summary>
    procedure DisableImpact;
    /// <summary>The time the figure came to rest, -1 while it moves (idPhysics_AF::GetRestStartTime)</summary>
    function GetRestStartTime: Integer;
    /// <summary>idPhysics_AF::SetLinearVelocity of every body</summary>
    procedure SetLinearVelocity(const AVelocity: TIdVec3);
    /// <summary>idPhysics_AF::SetAngularVelocity of every body</summary>
    procedure SetAngularVelocity(const AVelocity: TIdVec3);
    /// <summary>The bounds of every body together, in the world</summary>
    function GetAbsBounds: TGeoBounds;
    { ID3Physics }
    /// <summary>The origin of the base body</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idPhysics_AF::SetOrigin: the figure moves so that the base body is there</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>The lower corner of the bounds of the bodies</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The upper corner of the bounds of the bodies</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>idPhysics_AF::Evaluate: one step; false if the figure is at rest</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>Nothing</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>The time of the game</summary>
    function GetTime: Integer;
    /// <summary>0: there is no planned motion</summary>
    function GetLinearEndTime: Integer;
    /// <summary>0: there is no planned motion</summary>
    function GetAngularEndTime: Integer;
    /// <summary>The figure is at rest</summary>
    function IsAtRest: Boolean;
    /// <summary>The axis of the base body</summary>
    function GetAxis: TIdMat3;
    /// <summary>idPhysics_AF::SetAxis: the figure turns about the base body</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>Ignored: the clip models are the ones of the bodies</summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>The clip model of the base body</summary>
    function GetClipModel: TD3ClipModel;
    /// <summary>The number of bodies</summary>
    function GetNumClipModels: Integer;
    /// <summary>The contents of every clip model</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the clip models together</summary>
    function GetContents: Integer;
    /// <summary>The queries skip the bodies</summary>
    procedure DisableClip;
    /// <summary>The queries see the bodies</summary>
    procedure EnableClip;
    /// <summary>Takes the clip models out of the sectors</summary>
    procedure UnlinkClip;
    /// <summary>Links the clip models at the bodies</summary>
    procedure LinkClip;
    /// <summary>The contents of the bodies against a clip model (nil: the world)</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>idPhysics_AF::Activate</summary>
    procedure Activate;
    /// <summary>Nothing: a figure does not follow a master</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>False</summary>
    function IsParametric: Boolean;
    { ID3ImpactPhysics }
    /// <summary>idPhysics_AF::GetImpactInfo: the body of the clip model with that id</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>idPhysics_AF::ApplyImpulse: the body of the clip model with that id; wakes the figure</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>Nothing: no contact entities</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>Nothing</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert;

const
  SDuplicateBody = 'idPhysics_AF::AddBody: a body with the name ''%s'' already exists.';
  SNoClipModel = 'idPhysics_AF::AddBody: body ''%s'' has no clip model.';
  SMovedOutsideWorld = 'articulated figure moved outside world bounds for entity ''%s'' at (%s)' + #10;

  D3_MS2SEC: Single = 0.001;
  D3_USERCMD_MSEC = 1000 div 60;
  D3_WORLD_EXPAND: Single = 128.0;
  // an impact slower than this many steps of gravity is a contact, not a bounce
  STOP_STEPS: Single = 2.0;
  // the part of the angular velocity a contact leaves
  CONTACT_SPIN_KEPT: Single = 0.7;
  SOLVER_ITERATIONS = 16;
  // the defaults of idPhysics_AF::idPhysics_AF
  SUSPEND_LINEAR_VELOCITY: Single = 10.0;
  SUSPEND_ANGULAR_VELOCITY: Single = 15.0;
  SUSPEND_LINEAR_ACCELERATION: Single = 20.0;
  NO_MOVE_TIME: Single = 1.0;
  NO_MOVE_TRANSLATION_TOLERANCE: Single = 10.0;
  NO_MOVE_ROTATION_TOLERANCE: Single = 10.0;

constructor TD3PhysicsAF.Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
  const ASelf: TD3Entity);
begin
  inherited Create;
  FHost := AHost;
  FGame := AGame;
  FClip := AClip;
  FSelf := ASelf;
  FBodies := TObjectList<TD3AFBody>.Create(True);
  FConstraints := TObjectList<TD3AFConstraint>.Create(True);
  FGravity.Zero;
  FLinearFriction := 0.005;
  FAngularFriction := 0.005;
  FContactFriction := 0.8;
  FBouncyness := 0.4;
  FTotalMass := 0.0;
  FSuspendVelocity.SetValues(SUSPEND_LINEAR_VELOCITY, SUSPEND_ANGULAR_VELOCITY);
  FSuspendAcceleration.SetValues(SUSPEND_LINEAR_ACCELERATION, SUSPEND_LINEAR_ACCELERATION);
  FNoMoveTime := NO_MOVE_TIME;
  FNoMoveTranslation := NO_MOVE_TRANSLATION_TOLERANCE;
  FNoMoveRotation := NO_MOVE_ROTATION_TOLERANCE;
  FMinMoveTime := -1.0;
  FMaxMoveTime := -1.0;
  FSelfCollision := True;
  FAtRest := -1;
  FLastTimeStep := D3_USERCMD_MSEC * D3_MS2SEC;
  FClipEnabled := True;
end;

destructor TD3PhysicsAF.Destroy;
begin
  // the constraints point to the bodies
  FConstraints.Free;
  FBodies.Free;
  inherited Destroy;
end;

procedure TD3PhysicsAF.Warn(const AText: AnsiString);
begin
  FGame.Warning(AText);
end;

function TD3PhysicsAF.EntityByNumber(const ANumber: Integer): TD3Entity;
begin
  if (ANumber < 0) or (ANumber >= D3_MAX_GENTITIES) then
    Result := nil
  else
    Result := FGame.GetEntityByNumber(ANumber);
end;

procedure TD3PhysicsAF.SetGravity(const AGravity: TIdVec3);
begin
  FGravity := AGravity;
end;

procedure TD3PhysicsAF.SetClipMask(const AMask: Integer);
begin
  FClipMask := AMask;
end;

procedure TD3PhysicsAF.SetDefaultFriction(const ALinear, AAngular, AContact: Single);
begin
  if (ALinear < 0.0) or (ALinear > 1.0) or (AAngular < 0.0) or (AAngular > 1.0) or (AContact < 0.0) then
    Exit;
  FLinearFriction := ALinear;
  FAngularFriction := AAngular;
  FContactFriction := AContact;
end;

procedure TD3PhysicsAF.SetSuspendSpeed(const AVelocity, AAcceleration: TIdVec2);
begin
  FSuspendVelocity := AVelocity;
  FSuspendAcceleration := AAcceleration;
end;

procedure TD3PhysicsAF.SetSuspendTolerance(const ANoMoveTime, ANoMoveTranslation, ANoMoveRotation: Single);
begin
  FNoMoveTime := ANoMoveTime;
  FNoMoveTranslation := ANoMoveTranslation;
  FNoMoveRotation := ANoMoveRotation;
end;

procedure TD3PhysicsAF.SetSuspendTime(const AMinTime, AMaxTime: Single);
begin
  FMinMoveTime := AMinTime;
  FMaxMoveTime := AMaxTime;
end;

procedure TD3PhysicsAF.SetSelfCollision(const ASelfCollision: Boolean);
begin
  FSelfCollision := ASelfCollision;
end;

procedure TD3PhysicsAF.SetMass(const ATotalMass: Single);
begin
  FTotalMass := ATotalMass;
end;

function TD3PhysicsAF.AddBody(const ABody: TD3AFBody; out AError: AnsiString): Integer;
begin
  AError := '';
  Result := -1;
  if not Assigned(ABody.ClipModel) then
  begin
    AError := AnsiString(Format(SNoClipModel, [string(ABody.Name)]));
    Exit;
  end;
  if Assigned(FindBody(ABody.Name)) then
  begin
    AError := AnsiString(Format(SDuplicateBody, [string(ABody.Name)]));
    Exit;
  end;
  Result := FBodies.Count;
  ABody.ClipModel.Id := Result;
  if ABody.LinearFriction < 0.0 then
  begin
    ABody.LinearFriction := FLinearFriction;
    ABody.AngularFriction := FAngularFriction;
    ABody.ContactFriction := FContactFriction;
  end;
  if ABody.Bouncyness < 0.0 then
    ABody.Bouncyness := FBouncyness;
  if not ABody.ClipMaskSet then
    ABody.ClipMask := FClipMask;
  FBodies.Add(ABody);
end;

procedure TD3PhysicsAF.ForceBodyId(const ABody: TD3AFBody; const ANewId: Integer);
var
  LOldId: Integer;
  LOther: TD3AFBody;
begin
  LOldId := GetBodyId(ABody);
  if (LOldId < 0) or (LOldId = ANewId) or (ANewId < 0) or (ANewId >= FBodies.Count) then
    Exit;
  LOther := FBodies[ANewId];
  // the list owns the bodies: the swap must not free them
  FBodies.OwnsObjects := False;
  try
    FBodies[ANewId] := ABody;
    FBodies[LOldId] := LOther;
  finally
    FBodies.OwnsObjects := True;
  end;
  ABody.ClipModel.Id := ANewId;
  LOther.ClipModel.Id := LOldId;
end;

procedure TD3PhysicsAF.AddConstraint(const AConstraint: TD3AFConstraint);
begin
  FConstraints.Add(AConstraint);
end;

function TD3PhysicsAF.FindBody(const AName: AnsiString): TD3AFBody;
var
  LBody: TD3AFBody;
begin
  Result := nil;
  for LBody in FBodies do
    if SameText(string(LBody.Name), string(AName)) then
      Exit(LBody);
end;

function TD3PhysicsAF.GetBody(const AId: Integer): TD3AFBody;
begin
  if (AId < 0) or (AId >= FBodies.Count) then
    Result := nil
  else
    Result := FBodies[AId];
end;

function TD3PhysicsAF.GetBodyId(const ABody: TD3AFBody): Integer;
begin
  Result := FBodies.IndexOf(ABody);
end;

function TD3PhysicsAF.GetNumBodies: Integer;
begin
  Result := FBodies.Count;
end;

function TD3PhysicsAF.FindConstraint(const AName: AnsiString): TD3AFConstraint;
var
  LConstraint: TD3AFConstraint;
begin
  Result := nil;
  for LConstraint in FConstraints do
    if SameText(string(LConstraint.Name), string(AName)) then
      Exit(LConstraint);
end;

function TD3PhysicsAF.GetNumConstraints: Integer;
begin
  Result := FConstraints.Count;
end;

function TD3PhysicsAF.BodyOfId(const AId: Integer): TD3AFBody;
begin
  Result := GetBody(AId);
  if (not Assigned(Result)) and (FBodies.Count > 0) then
    Result := FBodies[0];
end;

procedure TD3PhysicsAF.LinkBody(const ABody: TD3AFBody);
begin
  FClip.Link(ABody.ClipModel, FSelf, ABody.ClipModel.Id, TD3ClipConvert.ToGeo(ABody.WorldOrigin),
    TD3ClipConvert.ToGeo(ABody.WorldAxis));
end;

procedure TD3PhysicsAF.UpdateClipModels;
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    LinkBody(LBody);
end;

procedure TD3PhysicsAF.Translate(const ATranslation: TIdVec3);
var
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
begin
  for LConstraint in FConstraints do
    LConstraint.Translate(ATranslation);
  for LBody in FBodies do
    LBody.WorldOrigin := LBody.WorldOrigin + ATranslation;
  Activate;
  UpdateClipModels;
end;

procedure TD3PhysicsAF.Rotate(const ARotation: TIdRotation);
var
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
  LMatrix: TIdMat3;
  LRotation: TIdRotation;
begin
  // the matrix is a cache of the rotation: it needs a variable
  LRotation := ARotation;
  LMatrix := LRotation.ToMat3;
  for LConstraint in FConstraints do
    LConstraint.Rotate(LRotation);
  for LBody in FBodies do
  begin
    LBody.WorldOrigin := LRotation * LBody.WorldOrigin;
    LBody.WorldAxis := LBody.WorldAxis * LMatrix;
  end;
  Activate;
  UpdateClipModels;
end;

procedure TD3PhysicsAF.Rest;
var
  LBody: TD3AFBody;
begin
  FAtRest := GetTime;
  for LBody in FBodies do
  begin
    LBody.LinearVelocity := TIdVec3.Create(0.0, 0.0, 0.0);
    LBody.AngularVelocity := TIdVec3.Create(0.0, 0.0, 0.0);
  end;
  if Assigned(FHost.BecomeInactive) then
    FHost.BecomeInactive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsAF.PutToRest;
begin
  Rest;
end;

procedure TD3PhysicsAF.EnableImpact;
begin
  FNoImpact := False;
end;

procedure TD3PhysicsAF.DisableImpact;
begin
  FNoImpact := True;
end;

function TD3PhysicsAF.GetRestStartTime: Integer;
begin
  Result := FAtRest;
end;

procedure TD3PhysicsAF.SetLinearVelocity(const AVelocity: TIdVec3);
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    LBody.LinearVelocity := AVelocity;
  Activate;
end;

procedure TD3PhysicsAF.SetAngularVelocity(const AVelocity: TIdVec3);
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    LBody.AngularVelocity := AVelocity;
  Activate;
end;

function TD3PhysicsAF.GetAbsBounds: TGeoBounds;
var
  LBody: TD3AFBody;
begin
  Result.Clear;
  for LBody in FBodies do
    Result.AddBounds(LBody.ClipModel.AbsBounds);
end;

function TD3PhysicsAF.PassEntity(const ABody: TD3AFBody): TObject;
begin
  // SetupCollisionForBody: a body held to the world by a constraint does not collide with the world model
  if ABody.AttachedToWorld then
    Result := EntityByNumber(D3_ENTITYNUM_WORLD)
  else
    Result := FSelf;
end;

procedure TD3PhysicsAF.Integrate(const ABody: TD3AFBody; const ATimeStep: Single; out AOrigin: TIdVec3;
  out AAxis: TIdMat3);
var
  LVector: TIdVec3;
  LAngle: Single;
  LRotation: TIdRotation;
begin
  // translate the world origin
  AOrigin := ABody.WorldOrigin + ATimeStep * ABody.LinearVelocity;
  // convert the angular velocity to a rotation matrix
  LVector := ABody.AngularVelocity;
  LAngle := -ATimeStep * ID_RAD2DEG * LVector.Normalize;
  LRotation := TIdRotation.Create(TIdVec3.Create(0.0, 0.0, 0.0), LVector, LAngle);
  LRotation.Normalize180;
  AAxis := ABody.WorldAxis * LRotation.ToMat3;
  AAxis.OrthoNormalizeSelf;
end;

function TD3PhysicsAF.MoveBody(const ABody: TD3AFBody; const AOrigin: TIdVec3; const AAxis: TIdMat3;
  out ACollision: TCollisionTrace): Boolean;
var
  LRelative: TIdMat3;
  LRotation: TIdRotation;
begin
  LRelative := ABody.WorldAxis.TransposeMultiply(AAxis);
  LRotation := TIdRotationConversions.MatToRotation(LRelative);
  LRotation.SetOrigin(ABody.WorldOrigin);
  Result := FClip.Motion(ACollision, TD3ClipConvert.ToGeo(ABody.WorldOrigin), TD3ClipConvert.ToGeo(AOrigin),
    LRotation, ABody.ClipModel, TD3ClipConvert.ToGeo(ABody.WorldAxis), ABody.ClipMask, PassEntity(ABody));
end;

function TD3PhysicsAF.CollisionImpulse(const ABody: TD3AFBody; const ACollision: TCollisionTrace): Boolean;
var
  LOther: TD3Entity;
  LInfo: TD3ImpactInfo;
  LNormal: TIdVec3;
  LPoint: TIdVec3;
  LArm: TIdVec3;
  LVelocity: TIdVec3;
  LTangent: TIdVec3;
  LInertia: TIdMat3;
  LSpeed: Single;
  LNumerator: Single;
  LDenominator: Single;
  LNormalDenominator: Single;
  LImpulse: TIdVec3;
  LFrictionImpulse: Single;
  LMaxFriction: Single;
  LTangentSpeed: Single;
begin
  Result := False;
  LOther := EntityByNumber(ACollision.C.EntityNum);
  if LOther = FSelf then
    Exit;
  LInfo := Default(TD3ImpactInfo);
  if Assigned(LOther) then
    LInfo := LOther.GetImpactInfo(ACollision.C.Id, TD3ClipConvert.ToId(ACollision.C.Point));

  LNormal := TD3ClipConvert.ToId(ACollision.C.Normal);
  LPoint := TD3ClipConvert.ToId(ACollision.C.Point);
  LArm := LPoint - ABody.WorldOrigin;
  LVelocity := ABody.GetPointVelocity(LPoint) - LInfo.Velocity;
  LInertia := ABody.GetInverseWorldInertia;
  LSpeed := LVelocity * LNormal;
  // never stick; and nothing to do when the body moves away
  if LSpeed >= 0.0 then
  begin
    Result := FSelf.Collide(ACollision, LNormal);
    Exit;
  end;

  // a slow impact is a contact: a body that lies on the floor is hit by its own gravity every step. Without contact
  // constraints the impulse goes to the center of mass (a corner of the box would make it rock) and the spin dies
  if LSpeed > -(STOP_STEPS * FGravity.Length * FLastTimeStep) then
  begin
    LPoint := ABody.WorldOrigin;
    LArm.Zero;
    LVelocity := ABody.LinearVelocity - LInfo.Velocity;
    LSpeed := LVelocity * LNormal;
    ABody.AngularVelocity := CONTACT_SPIN_KEPT * ABody.AngularVelocity;
    LNumerator := -LSpeed;
  end
  else
    LNumerator := -(1.0 + ABody.Bouncyness) * LSpeed;
  if LNumerator < 0.0 then
    LNumerator := 0.0;
  LDenominator := ABody.InverseMass + ((LInertia * LArm.Cross(LNormal)).Cross(LArm) * LNormal);
  if LInfo.InvMass <> 0 then
    LDenominator := LDenominator + LInfo.InvMass +
      ((LInfo.InvInertiaTensor * LInfo.Position.Cross(LNormal)).Cross(LInfo.Position) * LNormal);
  LNormalDenominator := LDenominator;
  LImpulse := (LNumerator / LDenominator) * LNormal;
  ABody.ApplyImpulse(LPoint, LImpulse);

  // the friction of the contact stops the sliding, up to the friction times the impulse
  LTangent := LVelocity - (LSpeed * LNormal);
  LTangentSpeed := LTangent.Normalize;
  if (LTangentSpeed > 0.0) and (ABody.ContactFriction > 0.0) then
  begin
    LMaxFriction := ABody.ContactFriction * LNumerator / LNormalDenominator;
    LDenominator := ABody.InverseMass + ((LInertia * LArm.Cross(LTangent)).Cross(LArm) * LTangent);
    LFrictionImpulse := LTangentSpeed / LDenominator;
    if LFrictionImpulse > LMaxFriction then
      LFrictionImpulse := LMaxFriction;
    ABody.ApplyImpulse(LPoint, (-LFrictionImpulse) * LTangent);
  end;

  // apply the impact to the other entity
  if Assigned(LOther) then
    LOther.ApplyImpulse(ACollision.C.Id, LPoint, -LImpulse);

  // let the entity know about the collision
  Result := FSelf.Collide(ACollision, LVelocity);
end;

procedure TD3PhysicsAF.SolveConstraints(const ATimeStep: Single);
var
  LIteration: Integer;
  LConstraint: TD3AFConstraint;
  LInvTimeStep: Single;
begin
  if FConstraints.Count = 0 then
    Exit;
  LInvTimeStep := 1.0 / ATimeStep;
  for LIteration := 1 to SOLVER_ITERATIONS do
    for LConstraint in FConstraints do
      LConstraint.Solve(LInvTimeStep);
end;

function TD3PhysicsAF.TestIfAtRest(const ATimeStep: Single): Boolean;
var
  LBody: TD3AFBody;
begin
  Result := False;
  if FAtRest >= 0 then
    Exit(True);
  FActivateTime := FActivateTime + ATimeStep;

  // never suspended before a certain time, always suspended after another
  if (FMinMoveTime > 0.0) and (FActivateTime < FMinMoveTime) then
    Exit;
  if (FMaxMoveTime > 0.0) and (FActivateTime > FMaxMoveTime) then
    Exit(True);

  // The original also rests when no body moved more than the tolerances over noMoveTime. Without the contact
  // constraints a body that bounces on the floor hardly moves too, so only the velocities and the accelerations
  // decide here (the tolerances are kept for the declaration)
  // the velocity or the acceleration of a body is still too large to come to rest
  for LBody in FBodies do
  begin
    if LBody.LinearVelocity.LengthSqr > FSuspendVelocity.X * FSuspendVelocity.X then
      Exit;
    if LBody.AngularVelocity.LengthSqr > FSuspendVelocity.Y * FSuspendVelocity.Y then
      Exit;
    if LBody.Acceleration.LengthSqr > FSuspendAcceleration.X * FSuspendAcceleration.X then
      Exit;
    if LBody.AngularAcceleration.LengthSqr > FSuspendAcceleration.Y * FSuspendAcceleration.Y then
      Exit;
  end;
  Result := True;
end;

function TD3PhysicsAF.IsOutsideWorld: Boolean;
var
  LWorld: TGeoBounds;
begin
  LWorld := FClip.WorldBounds.Expand(D3_WORLD_EXPAND);
  Result := not LWorld.IntersectsBounds(GetAbsBounds);
end;

function TD3PhysicsAF.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
type
  TMove = record
    Origin: TIdVec3;
    Axis: TIdMat3;
    Collision: TCollisionTrace;
    Hit: Boolean;
  end;
var
  LTimeStep: Single;
  LBody: TD3AFBody;
  LIndex: Integer;
  LMoves: TArray<TMove>;
  LOldLinear: TArray<TIdVec3>;
  LOldAngular: TArray<TIdVec3>;
  LCameToRest: Boolean;
begin
  LTimeStep := ATimeStepMSec * D3_MS2SEC;
  FLastTimeStep := LTimeStep;
  if (FAtRest >= 0) or (LTimeStep <= 0.0) or (FBodies.Count = 0) then
    Exit(False);

  SetLength(LOldLinear, FBodies.Count);
  SetLength(LOldAngular, FBodies.Count);
  SetLength(LMoves, FBodies.Count);

  // gravity and the velocity of the next state; the bodies do not see each other
  for LIndex := 0 to FBodies.Count - 1 do
  begin
    LBody := FBodies[LIndex];
    LOldLinear[LIndex] := LBody.LinearVelocity;
    LOldAngular[LIndex] := LBody.AngularVelocity;
    LBody.LinearVelocity := LBody.LinearVelocity + LTimeStep * FGravity;
    LBody.ClipModel.Disable;
  end;

  SolveConstraints(LTimeStep);

  // the position of the next state, stopped by the first thing it hits
  for LIndex := 0 to FBodies.Count - 1 do
  begin
    LBody := FBodies[LIndex];
    Integrate(LBody, LTimeStep, LMoves[LIndex].Origin, LMoves[LIndex].Axis);
    LMoves[LIndex].Hit := False;
    if LBody.ClipMask <> 0 then
    begin
      LMoves[LIndex].Hit := MoveBody(LBody, LMoves[LIndex].Origin, LMoves[LIndex].Axis, LMoves[LIndex].Collision);
      if LMoves[LIndex].Hit then
      begin
        LMoves[LIndex].Origin := TD3ClipConvert.ToId(LMoves[LIndex].Collision.EndPos);
        LMoves[LIndex].Axis := TD3ClipConvert.ToId(LMoves[LIndex].Collision.EndAxis);
      end;
    end;
  end;
  for LIndex := 0 to FBodies.Count - 1 do
  begin
    LBody := FBodies[LIndex];
    LBody.WorldOrigin := LMoves[LIndex].Origin;
    LBody.WorldAxis := LMoves[LIndex].Axis;
    // linear and angular friction
    LBody.LinearVelocity := LBody.LinearVelocity - LBody.LinearFriction * LBody.LinearVelocity;
    LBody.AngularVelocity := LBody.AngularVelocity - LBody.AngularFriction * LBody.AngularVelocity;
  end;

  // apply the collision impulses
  LCameToRest := False;
  for LIndex := 0 to FBodies.Count - 1 do
    if LMoves[LIndex].Hit then
    begin
      if CollisionImpulse(FBodies[LIndex], LMoves[LIndex].Collision) then
        LCameToRest := True;
    end;

  for LIndex := 0 to FBodies.Count - 1 do
  begin
    LBody := FBodies[LIndex];
    LBody.Acceleration := (LBody.LinearVelocity - LOldLinear[LIndex]) / LTimeStep;
    LBody.AngularAcceleration := (LBody.AngularVelocity - LOldAngular[LIndex]) / LTimeStep;
    LBody.ClipModel.Enable;
    LinkBody(LBody);
    // the clip models are as the caller (RunPhysics) left them
    if not FClipEnabled then
      LBody.ClipModel.Disable;
  end;

  if LCameToRest then
    FAtRest := GetTime;
  // test if the simulation can be suspended because the whole figure is at rest
  if TestIfAtRest(LTimeStep) then
    Rest;

  if (not FMovedOutside) and IsOutsideWorld then
  begin
    FMovedOutside := True;
    Warn(AnsiString(Format(SMovedOutsideWorld, [string(FSelf.GetName), string(GetOrigin.ToString(0))])));
    Rest;
  end;
  Result := True;
end;

procedure TD3PhysicsAF.UpdateTime(const AEndTimeMSec: Integer);
begin
end;

function TD3PhysicsAF.GetTime: Integer;
begin
  if Assigned(FHost.GetTime) then
    Result := FHost.GetTime()
  else
    Result := FGame.GetTime;
end;

function TD3PhysicsAF.GetLinearEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsAF.GetAngularEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsAF.IsAtRest: Boolean;
begin
  Result := FAtRest >= 0;
end;

function TD3PhysicsAF.GetOrigin: TIdVec3;
begin
  if FBodies.Count > 0 then
    Result := FBodies[0].WorldOrigin
  else
    Result.Zero;
end;

function TD3PhysicsAF.GetAxis: TIdMat3;
begin
  if FBodies.Count > 0 then
    Result := FBodies[0].WorldAxis
  else
    Result := TIdMat3.Identity;
end;

procedure TD3PhysicsAF.SetOrigin(const AOrigin: TIdVec3);
begin
  if FBodies.Count > 0 then
    Translate(AOrigin - FBodies[0].WorldOrigin);
end;

procedure TD3PhysicsAF.SetAxis(const AAxis: TIdMat3);
var
  LRelative: TIdMat3;
  LRotation: TIdRotation;
begin
  if FBodies.Count = 0 then
    Exit;
  LRelative := FBodies[0].WorldAxis.Transpose * AAxis;
  LRotation := TIdRotationConversions.MatToRotation(LRelative);
  LRotation.SetOrigin(FBodies[0].WorldOrigin);
  Rotate(LRotation);
end;

function TD3PhysicsAF.GetAbsBoundsMin: TIdVec3;
begin
  Result := TD3ClipConvert.ToId(GetAbsBounds.Mins);
end;

function TD3PhysicsAF.GetAbsBoundsMax: TIdVec3;
begin
  Result := TD3ClipConvert.ToId(GetAbsBounds.Maxs);
end;

procedure TD3PhysicsAF.SetClipModel(const AModel: TD3ClipModel);
begin
  // the clip models are the ones of the bodies
end;

function TD3PhysicsAF.GetClipModel: TD3ClipModel;
begin
  if FBodies.Count > 0 then
    Result := FBodies[0].ClipModel
  else
    Result := nil;
end;

function TD3PhysicsAF.GetNumClipModels: Integer;
begin
  Result := FBodies.Count;
end;

procedure TD3PhysicsAF.SetContents(const AContents: Integer);
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    LBody.ClipModel.Contents := AContents;
end;

function TD3PhysicsAF.GetContents: Integer;
var
  LBody: TD3AFBody;
begin
  Result := 0;
  for LBody in FBodies do
    Result := Result or LBody.ClipModel.Contents;
end;

procedure TD3PhysicsAF.DisableClip;
var
  LBody: TD3AFBody;
begin
  FClipEnabled := False;
  for LBody in FBodies do
    LBody.ClipModel.Disable;
end;

procedure TD3PhysicsAF.EnableClip;
var
  LBody: TD3AFBody;
begin
  FClipEnabled := True;
  for LBody in FBodies do
    LBody.ClipModel.Enable;
end;

procedure TD3PhysicsAF.UnlinkClip;
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    LBody.ClipModel.Unlink;
end;

procedure TD3PhysicsAF.LinkClip;
begin
  UpdateClipModels;
end;

function TD3PhysicsAF.ClipContents(const AModel: TD3ClipModel): Integer;
var
  LBody: TD3AFBody;
  LModel: TD3ClipModel;
begin
  Result := 0;
  for LBody in FBodies do
  begin
    LModel := LBody.ClipModel;
    if Assigned(AModel) then
      Result := Result or FClip.ContentsModel(LModel.Origin, LModel, LModel.Axis, -1, AModel.Handle, AModel.Origin,
        AModel.Axis)
    else
      Result := Result or FClip.Contents(LModel.Origin, LModel, LModel.Axis, -1, nil);
  end;
end;

procedure TD3PhysicsAF.Activate;
begin
  // idPhysics_AF::Activate: gravity is added at the end of a step, here at the start
  if FAtRest >= 0 then
    FActivateTime := 0.0;
  FAtRest := -1;
  if Assigned(FHost.BecomeActive) then
    FHost.BecomeActive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsAF.SetMaster(const AHasMaster, AOrientated: Boolean);
begin
end;

function TD3PhysicsAF.IsParametric: Boolean;
begin
  Result := False;
end;

function TD3PhysicsAF.GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
var
  LBody: TD3AFBody;
begin
  Result := Default(TD3ImpactInfo);
  LBody := BodyOfId(AId);
  if not Assigned(LBody) then
    Exit;
  Result.InvMass := LBody.InverseMass;
  Result.InvInertiaTensor := LBody.GetInverseWorldInertia;
  Result.Position := APoint - LBody.WorldOrigin;
  Result.Velocity := LBody.GetPointVelocity(APoint);
end;

procedure TD3PhysicsAF.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
var
  LBody: TD3AFBody;
begin
  LBody := BodyOfId(AId);
  if FNoImpact or (not Assigned(LBody)) then
    Exit;
  LBody.ApplyImpulse(APoint, AImpulse);
  Activate;
end;

procedure TD3PhysicsAF.AddContactEntity(const AEntity: TObject);
begin
end;

procedure TD3PhysicsAF.RemoveContactEntity(const AEntity: TObject);
begin
end;

end.
