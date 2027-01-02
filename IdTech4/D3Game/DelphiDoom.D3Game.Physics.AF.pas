{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics of an articulated figure      }
{                                                                              }
{  Port of idPhysics_AF of Doom 3 (id Software): game\physics\Physics_AF.h     }
{  and Physics_AF.cpp, with the parts of Physics_Base.cpp it uses (contacts    }
{  and contact entities). The constraint forces are solved like the original: }
{  trees of primary constraints (idAFTree, linear time) and the auxiliary      }
{  constraints (limits, friction, contacts, loops) with an LCP on a mass       }
{  matrix adjusted for the primary constraints (idLCP_Symmetric of            }
{  Framework\Matematica\MathCore). Evaluate, EvaluateContacts, SetupContactConstraints, }
{  EvaluateConstraints, ApplyFriction, PrimaryFactor, PrimaryForces,           }
{  AuxiliaryForces, Evolve, VerifyContactConstraints, CheckForCollisions,      }
{  SetupCollisionForBody, CollisionImpulse, ApplyCollisions, TestIfAtRest,     }
{  Rest, Activate, BuildTrees, the time scale ramp and the friction dents;     }
{  what idPush asks of a pushed figure: SaveState, RestoreState, SetPushed,    }
{  the push velocity of Evaluate (AddPushVelocity), ClipTranslation,           }
{  ClipRotation, IsGroundEntity and IsGroundClipModel of idPhysics_Base; Save  }
{  and Restore of the changing part (T33); binding to a master (SetMaster,     }
{  masterBody, forcePushable).                                                 }
{  Not ported: ApplyContactForces, DeleteBody/DeleteConstraint, DebugDraw,     }
{  the timings and the snapshots.                                              }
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
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.MathCore.Float.Vec6, DelphiDoom.MathCore.Float.VecX,
  DelphiDoom.MathCore.Float.MatX, DelphiDoom.MathCore.Float.Lcp.Intf, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Physics.Impact.Intf,
  DelphiDoom.D3Game.Physics.Force.Intf, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Push.Intf,
  DelphiDoom.D3Game.AF.Types, DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint,
  DelphiDoom.D3Game.AF.Constraint.Host.Intf, DelphiDoom.D3Game.AF.Constraint.Contact, DelphiDoom.D3Game.AF.Tree,
  DelphiDoom.D3Game.AF.PushSweep.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idPhysics_AF: the bodies and the constraints of a figure. The first body is the base: the origin and the axis of
  ///   the physics are the ones of body 0. It owns the bodies (with their clip models), the constraints, the trees and
  ///   the pool of the contact constraints. idPush moves it as an <c>ID3PushBody</c>.
  /// </summary>
  TD3PhysicsAF = class(TInterfacedObject, ID3Physics, ID3ImpactPhysics, ID3AFConstraintHost, ID3PushBody,
    ID3BodyVelocity, ID3ForcePhysics)
  strict private
    type
      // AFCollision_t
      TCollision = record
        Trace: TCollisionTrace;
        Body: TD3AFBody;
      end;
      // the fields of AFPState_t that SaveState keeps (the current ones are FAtRest, FNoMoveTimeElapsed,
      // FActivateTime, FLastTimeStep, FPushVelocity)
      TSavedState = record
        AtRest: Integer;
        NoMoveTime: Single;
        ActivateTime: Single;
        LastTimeStep: Single;
        PushVelocity: TIdVec6;
      end;
    var
      FHost: TD3PhysicsHost;
      FGame: ID3EntityGame;
      FClip: TD3Clip;
      // the entity the figure moves; not owned (it owns the physics through an interface)
      FSelf: TD3Entity;
      FSettings: TD3AFSettings;
      FTrees: TObjectList<TD3AFTree>;
      FBodies: TObjectList<TD3AFBody>;
      FConstraints: TObjectList<TD3AFConstraint>;
      FPrimaryConstraints: TList<TD3AFConstraint>;
      FAuxiliaryConstraints: TList<TD3AFConstraint>;
      FFrameConstraints: TList<TD3AFConstraint>;
      // a pool: the first FNumContactConstraints are the contacts of this step
      FContactConstraints: TObjectList<TD3AFConstraintContact>;
      FNumContactConstraints: Integer;
      FContacts: TList<TContactInfo>;
      FContactBodies: TList<Integer>;
      FContactEntities: TList<TD3EntityPtr>;
      FCollisions: TList<TCollision>;
      FChangedAF: Boolean;
      FGravity: TIdVec3;
      FGravityNormal: TIdVec3;
      FClipMask: Integer;
      FLinearFriction: Single;
      FAngularFriction: Single;
      FContactFriction: Single;
      FBouncyness: Single;
      FTotalMass: Single;
      FForceTotalMass: Single;
      FSuspendVelocity: TIdVec2;
      FSuspendAcceleration: TIdVec2;
      FNoMoveTime: Single;
      FNoMoveTranslation: Single;
      FNoMoveRotation: Single;
      FMinMoveTime: Single;
      FMaxMoveTime: Single;
      FImpulseThreshold: Single;
      FTimeScale: Single;
      FTimeScaleRampStart: Single;
      FTimeScaleRampEnd: Single;
      FJointFrictionScale: Single;
      FJointFrictionDent: Single;
      FJointFrictionDentStart: Single;
      FJointFrictionDentEnd: Single;
      FJointFrictionDentScale: Single;
      FContactFrictionScale: Single;
      FContactFrictionDent: Single;
      FContactFrictionDentStart: Single;
      FContactFrictionDentEnd: Single;
      FContactFrictionDentScale: Single;
      FEnableCollision: Boolean;
      FSelfCollision: Boolean;
      FComeToRest: Boolean;
      FLinearTime: Boolean;
      FNoImpact: Boolean;
      FWorldConstraintsLocked: Boolean;
      FForcePushable: Boolean;
      // where the master of the bind is: the constraints with no body 2 are in its space; nil with no master
      FMasterBody: TD3AFBody;
      // AFPState_t
      FAtRest: Integer;
      FNoMoveTimeElapsed: Single;
      FActivateTime: Single;
      FLastTimeStep: Single;
      // the velocity with which the figure is pushed
      FPushVelocity: TIdVec6;
      FSaved: TSavedState;
      FSweep: ID3AFPushSweep;
      FMovedOutside: Boolean;
      FLcp: IIdLcp;
      // the work space of AuxiliaryForces
      FJmk: TIdMatX;
      FRhs: TIdVecX;
      FLow: TIdVecX;
      FHigh: TIdVecX;
      FLagrange: TIdVecX;
      FBoxIndex: TArray<Integer>;
      FDirection: TIdVecX;
    procedure Warn(const AText: AnsiString);
    function EntityByNumber(const ANumber: Integer): TD3Entity;
    function IsClosedLoop(const ABody1, ABody2: TD3AFBody): Boolean;
    procedure BuildTrees;
    procedure PrimaryFactor;
    procedure EvaluateBodies(const ATimeStep: Single);
    procedure EvaluateConstraints(const ATimeStep: Single);
    procedure AddFrameConstraints;
    procedure RemoveFrameConstraints;
    procedure ApplyFriction(const ATimeStep, AEndTimeMSec: Single);
    procedure PrimaryForces(const ATimeStep: Single);
    procedure AuxiliaryForces(const ATimeStep: Single);
    procedure VerifyContactConstraints;
    function EvaluateContacts: Boolean;
    procedure SetupContactConstraints;
    procedure Evolve(const ATimeStep: Single);
    function SetupCollisionForBody(const ABody: TD3AFBody): TObject;
    function CollisionImpulse(const ABody: TD3AFBody; const ACollision: TCollisionTrace): Boolean;
    function ApplyCollisions: Boolean;
    procedure CheckForCollisions;
    procedure ClearExternalForce;
    procedure AddGravity;
    procedure SwapStates;
    function TestIfAtRest(const ATimeStep: Single): Boolean;
    procedure ClearContacts;
    procedure AddContactEntitiesForContacts;
    procedure ActivateContactEntities;
    function IsOutsideWorld: Boolean;
    // the master block of Evaluate: the master moved, a figure at rest wakes
    procedure FollowMaster;
    procedure LinkBody(const ABody: TD3AFBody; const AState: PD3AFBodyState);
    function DentScale(const ADent, AStart, AEnd, ATime: Single): Single;
    procedure AddPushVelocity(const AVelocity: TIdVec6);
    function IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean; const AId: Integer): Boolean;
    procedure PushEvaluateContacts;
    procedure ID3PushBody.EvaluateContacts = PushEvaluateContacts;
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
    /// <summary>idPhysics_AF::SetDefaultFriction (nothing changes for a value out of range)</summary>
    procedure SetDefaultFriction(const ALinear, AAngular, AContact: Single);
    /// <summary>idPhysics_AF::SetSuspendSpeed</summary>
    procedure SetSuspendSpeed(const AVelocity, AAcceleration: TIdVec2);
    /// <summary>idPhysics_AF::SetSuspendTolerance</summary>
    procedure SetSuspendTolerance(const ANoMoveTime, ANoMoveTranslation, ANoMoveRotation: Single);
    /// <summary>idPhysics_AF::SetSuspendTime</summary>
    procedure SetSuspendTime(const AMinTime, AMaxTime: Single);
    /// <summary>idPhysics_AF::SetTimeScale</summary>
    procedure SetTimeScale(const AScale: Single);
    /// <summary>idPhysics_AF::SetTimeScaleRamp</summary>
    procedure SetTimeScaleRamp(const AStart, AEnd: Single);
    /// <summary>idPhysics_AF::SetJointFrictionScale</summary>
    procedure SetJointFrictionScale(const AScale: Single);
    /// <summary>idPhysics_AF::SetJointFrictionDent</summary>
    procedure SetJointFrictionDent(const ADent, AStart, AEnd: Single);
    /// <summary>idPhysics_AF::SetContactFrictionScale</summary>
    procedure SetContactFrictionScale(const AScale: Single);
    /// <summary>idPhysics_AF::SetContactFrictionDent</summary>
    procedure SetContactFrictionDent(const ADent, AStart, AEnd: Single);
    /// <summary>idPhysics_AF::SetCollision</summary>
    procedure SetCollision(const AEnable: Boolean);
    /// <summary>idPhysics_AF::SetSelfCollision</summary>
    procedure SetSelfCollision(const ASelfCollision: Boolean);
    /// <summary>idPhysics_AF::SetComeToRest</summary>
    procedure SetComeToRest(const AEnable: Boolean);
    /// <summary>idPhysics_AF::LockWorldConstraints</summary>
    procedure LockWorldConstraints(const ALock: Boolean);
    /// <summary>idPhysics_AF::SetForcePushable: a pusher moves the figure also when it is bound to a master</summary>
    procedure SetForcePushable(const AEnable: Boolean);
    /// <summary>idPhysics_AF::SetMass with no id: the total mass the bodies are scaled to (not positive: their own)</summary>
    procedure SetMass(const ATotalMass: Single);
    /// <summary>idPhysics_AF::GetMass with no id: the total mass</summary>
    function GetMass: Single;
    /// <summary>idPhysics_AF::AddBody: the physics owns the body; -1 with an error text for a duplicate</summary>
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
    /// <summary>The number of trees of primary constraints (built at the next evaluation after a change)</summary>
    function GetNumTrees: Integer;
    /// <summary>The number of primary constraints</summary>
    function GetNumPrimaryConstraints: Integer;
    /// <summary>The number of contacts of the last evaluation</summary>
    function GetNumContacts: Integer;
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
    /// <summary>idPhysics_AF::SetLinearVelocity: the velocity of one body (the base by default); wakes the figure</summary>
    procedure SetLinearVelocity(const AVelocity: TIdVec3; const AId: Integer = 0);
    /// <summary>idPhysics_AF::SetAngularVelocity: the velocity of one body (the base by default); wakes the figure</summary>
    procedure SetAngularVelocity(const AVelocity: TIdVec3; const AId: Integer = 0);
    /// <summary>ID3BodyVelocity: SetLinearVelocity</summary>
    procedure SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics_AF::GetAngularVelocity: of the body (the base for an id out of range)</summary>
    function GetBodyAngularVelocity(const AId: Integer): TIdVec3;
    /// <summary>ID3BodyVelocity: SetAngularVelocity</summary>
    procedure SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics_AF::AddForce: a force on a body for the next step; wakes the figure</summary>
    procedure AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
    /// <summary>idPhysics_AF::IsPushable</summary>
    function IsPushable: Boolean;
    /// <summary>The bounds of every body together, in the world</summary>
    function GetAbsBounds: TGeoBounds;
    /// <summary>The af_* cvars (the defaults of SysCvar.cpp until set)</summary>
    property Settings: TD3AFSettings read FSettings write FSettings;
    /// <summary>The clip queries of ClipTranslation and ClipRotation (the clip of the game until set)</summary>
    property PushSweep: ID3AFPushSweep read FSweep write FSweep;
    { ID3PushBody }
    /// <summary>idPhysics_Base::GetClipMask: the default mask of the bodies</summary>
    function GetClipMask: Integer;
    /// <summary>idPhysics_Base::IsGroundEntity: a contact of the last evaluation with that entity under the figure</summary>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <summary>idPhysics_Base::IsGroundClipModel, as IsGroundEntity for one clip model of the entity</summary>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <summary>
    ///   idPhysics_AF::ClipTranslation: every body that is a trace model swept by <c>ATranslation</c> against the clip
    ///   model of the pusher or, if nil, against everything but the figure; the nearest hit, its end at the base body
    /// </summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_AF::ClipRotation, as ClipTranslation</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_AF::SaveState: the state of the figure and of every body</summary>
    procedure SaveState;
    /// <summary>
    ///   idPhysics_AF::RestoreState: back to the saved state, then the contacts again. The clip models stay where they
    ///   are, as in the original.
    /// </summary>
    procedure RestoreState;
    /// <summary>False: the physics of a figure is not the one of an actor</summary>
    function IsActorPhysics: Boolean;
    /// <summary>idPhysics_AF::SetPushed: the push velocity grows by the move of the base body since SaveState</summary>
    procedure SetPushed(const ADeltaTime: Integer);
    /// <summary>idPhysics_AF::GetPushedLinearVelocity</summary>
    function GetPushedLinearVelocity: TIdVec3;
    /// <summary>idPhysics_AF::GetPushedAngularVelocity</summary>
    function GetPushedAngularVelocity: TIdVec3;
    /// <summary>The time since the last activation (AFPState_t::activateTime)</summary>
    function GetActivateTime: Single;
    /// <summary>The time the figure is hardly moving (AFPState_t::noMoveTime)</summary>
    function GetNoMoveTime: Single;
    /// <summary>The time step of the last evaluation (AFPState_t::lastTimeStep)</summary>
    function GetLastTimeStep: Single;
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
    /// <summary>Nothing: binding a figure to a master is not ported</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>False</summary>
    function IsParametric: Boolean;
    { ID3ImpactPhysics }
    /// <summary>idPhysics_AF::GetImpactInfo: the body of the clip model with that id (zero out of range)</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>idPhysics_AF::ApplyImpulse: ignored below the impulse threshold; wakes the figure</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>idPhysics_Base::AddContactEntity: an entity that rests on the figure</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    { ID3AFConstraintHost }
    /// <summary>idPhysics_AF::AddFrameConstraint</summary>
    procedure AddFrameConstraint(const AConstraint: TObject);
    /// <summary>idPhysics_AF::GetMasterBody: nil with no master</summary>
    function GetMasterBody: TD3AFBody;
    /// <summary>idPhysics_AF::GetJointFrictionScale</summary>
    function GetJointFrictionScale: Single;
    /// <summary>idPhysics_AF::GetContactFrictionScale</summary>
    function GetContactFrictionScale: Single;
    /// <summary>idPhysics_AF::SetChanged</summary>
    procedure SetChanged;
    /// <summary>The af_* cvars</summary>
    function GetSettings: TD3AFSettings;
    { the save game }
    /// <summary>
    ///   idPhysics_AF::Save (T33): the state of the figure (atRest, noMoveTime, activateTime, lastTimeStep), the
    ///   bodies, the number, names and multipliers of the constraints (the original does not save the multipliers,
    ///   that the joint friction of the next step reads) and the parameters of the figure (frictions, masses, the
    ///   rest and move thresholds, the time and friction scales, the flags). The structure (bodies, constraints,
    ///   trees) is the one of the figure loaded again with the map; the contacts and collisions are made again by the
    ///   next step, the entities at rest on the figure are saved. Of a constraint also the
    ///   steering and what is fixed to the world (or to the master); last the place of the master body.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>idPhysics_AF::Restore over the figure of the same declaration; the clip models are linked again</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.ContactEntitiesSave,
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Types, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.MathCore.Float.Lcp.Factory, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AF.PushSweep;

const
  SDuplicateBody = 'idPhysics_AF::AddBody: a body with the name ''%s'' already exists.';
  SNoClipModel = 'idPhysics_AF::AddBody: body ''%s'' has no clip model.';
  SMovedOutsideWorld = 'articulated figure moved outside world bounds for entity ''%s'' type ''%s'' at (%s)';
  SMultipleTrees = 'Articulated figure has multiple seperate tree structures for entity ''%s'' type ''%s''.';
  SNoRoot = 'Articulated figure tree has no root.';
  SBoxIndexPrimary = 'cannot reference primary constraints for the box index';
  SSaveStructure = 'idPhysics_AF::Restore: the figure of ''%s'' differs from the save';

  D3_MS2SEC: Single = 0.001;
  D3_USERCMD_MSEC = 1000 div 60;
  D3_WORLD_EXPAND: Single = 128.0;
  VERIFY_CONTACT_SCALE: Single = 1.0001;

constructor TD3PhysicsAF.Create(const AHost: TD3PhysicsHost; const AGame: ID3EntityGame; const AClip: TD3Clip;
  const ASelf: TD3Entity);
begin
  inherited Create;
  FHost := AHost;
  FGame := AGame;
  FClip := AClip;
  FSelf := ASelf;
  FSettings := TD3AFSettings.Defaults;
  FTrees := TObjectList<TD3AFTree>.Create(True);
  FBodies := TObjectList<TD3AFBody>.Create(True);
  FConstraints := TObjectList<TD3AFConstraint>.Create(True);
  FPrimaryConstraints := TList<TD3AFConstraint>.Create;
  FAuxiliaryConstraints := TList<TD3AFConstraint>.Create;
  FFrameConstraints := TList<TD3AFConstraint>.Create;
  FContactConstraints := TObjectList<TD3AFConstraintContact>.Create(True);
  FContacts := TList<TContactInfo>.Create;
  FContactBodies := TList<Integer>.Create;
  FContactEntities := TList<TD3EntityPtr>.Create;
  FCollisions := TList<TCollision>.Create;
  FChangedAF := True;
  FLcp := TIdLcpFactory.AllocSymmetric;
  FJmk := TIdMatX.Create;
  FRhs := TIdVecX.Create;
  FLow := TIdVecX.Create;
  FHigh := TIdVecX.Create;
  FLagrange := TIdVecX.Create;
  FDirection := TIdVecX.Create;
  FDirection.Zero(6);

  FAtRest := -1;
  FLastTimeStep := D3_USERCMD_MSEC;
  FPushVelocity.Zero;
  FGravity.Zero;
  FGravityNormal.Zero;
  if Assigned(AClip) then
    FSweep := TD3AFClipSweep.Create(AClip);

  FLinearFriction := 0.005;
  FAngularFriction := 0.005;
  FContactFriction := 0.8;
  FBouncyness := 0.4;
  FTotalMass := 0.0;
  FForceTotalMass := -1.0;

  FSuspendVelocity.SetValues(D3_AF_SUSPEND_LINEAR_VELOCITY, D3_AF_SUSPEND_ANGULAR_VELOCITY);
  FSuspendAcceleration.SetValues(D3_AF_SUSPEND_LINEAR_ACCELERATION, D3_AF_SUSPEND_LINEAR_ACCELERATION);
  FNoMoveTime := D3_AF_NO_MOVE_TIME;
  FNoMoveTranslation := D3_AF_NO_MOVE_TRANSLATION_TOLERANCE;
  FNoMoveRotation := D3_AF_NO_MOVE_ROTATION_TOLERANCE;
  FMinMoveTime := D3_AF_MIN_MOVE_TIME;
  FMaxMoveTime := D3_AF_MAX_MOVE_TIME;
  FImpulseThreshold := D3_AF_IMPULSE_THRESHOLD;

  FTimeScale := 1.0;
  FEnableCollision := True;
  FSelfCollision := True;
  FComeToRest := True;
  FLinearTime := True;
  // saved = current of the constructor of the original
  FSaved.AtRest := FAtRest;
  FSaved.NoMoveTime := FNoMoveTimeElapsed;
  FSaved.ActivateTime := FActivateTime;
  FSaved.LastTimeStep := FLastTimeStep;
  FSaved.PushVelocity := FPushVelocity;
end;

destructor TD3PhysicsAF.Destroy;
begin
  // the contacts and the constraints point to the bodies; the trees and the lists do not own them
  FSweep := nil;
  FDirection.Free;
  FLagrange.Free;
  FHigh.Free;
  FLow.Free;
  FRhs.Free;
  FJmk.Free;
  FLcp := nil;
  FCollisions.Free;
  FContactEntities.Free;
  FContactBodies.Free;
  FContacts.Free;
  FFrameConstraints.Free;
  FAuxiliaryConstraints.Free;
  FPrimaryConstraints.Free;
  FTrees.Free;
  FContactConstraints.Free;
  FConstraints.Free;
  FBodies.Free;
  FMasterBody.Free;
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

{ settings }

procedure TD3PhysicsAF.SetGravity(const AGravity: TIdVec3);
begin
  // idPhysics_Base::SetGravity
  FGravity := AGravity;
  FGravityNormal := AGravity;
  FGravityNormal.Normalize;
end;

procedure TD3PhysicsAF.SetClipMask(const AMask: Integer);
begin
  FClipMask := AMask;
end;

procedure TD3PhysicsAF.SetDefaultFriction(const ALinear, AAngular, AContact: Single);
begin
  if (ALinear < 0.0) or (ALinear > 1.0) or (AAngular < 0.0) or (AAngular > 1.0) or (AContact < 0.0) or
    (AContact > 1.0) then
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

procedure TD3PhysicsAF.SetTimeScale(const AScale: Single);
begin
  FTimeScale := AScale;
end;

procedure TD3PhysicsAF.SetTimeScaleRamp(const AStart, AEnd: Single);
begin
  FTimeScaleRampStart := AStart;
  FTimeScaleRampEnd := AEnd;
end;

procedure TD3PhysicsAF.SetJointFrictionScale(const AScale: Single);
begin
  FJointFrictionScale := AScale;
end;

procedure TD3PhysicsAF.SetJointFrictionDent(const ADent, AStart, AEnd: Single);
begin
  FJointFrictionDent := ADent;
  FJointFrictionDentStart := AStart;
  FJointFrictionDentEnd := AEnd;
end;

procedure TD3PhysicsAF.SetContactFrictionScale(const AScale: Single);
begin
  FContactFrictionScale := AScale;
end;

procedure TD3PhysicsAF.SetContactFrictionDent(const ADent, AStart, AEnd: Single);
begin
  FContactFrictionDent := ADent;
  FContactFrictionDentStart := AStart;
  FContactFrictionDentEnd := AEnd;
end;

procedure TD3PhysicsAF.SetCollision(const AEnable: Boolean);
begin
  FEnableCollision := AEnable;
end;

procedure TD3PhysicsAF.SetSelfCollision(const ASelfCollision: Boolean);
begin
  FSelfCollision := ASelfCollision;
end;

procedure TD3PhysicsAF.SetComeToRest(const AEnable: Boolean);
begin
  FComeToRest := AEnable;
end;

procedure TD3PhysicsAF.LockWorldConstraints(const ALock: Boolean);
begin
  FWorldConstraintsLocked := ALock;
end;

procedure TD3PhysicsAF.SetForcePushable(const AEnable: Boolean);
begin
  FForcePushable := AEnable;
end;

procedure TD3PhysicsAF.SetMass(const ATotalMass: Single);
begin
  FForceTotalMass := ATotalMass;
  SetChanged;
end;

function TD3PhysicsAF.GetMass: Single;
begin
  Result := FTotalMass;
end;

{ ID3AFConstraintHost }

procedure TD3PhysicsAF.AddFrameConstraint(const AConstraint: TObject);
begin
  FFrameConstraints.Add(TD3AFConstraint(AConstraint));
end;

function TD3PhysicsAF.GetMasterBody: TD3AFBody;
begin
  Result := FMasterBody;
end;

function TD3PhysicsAF.GetJointFrictionScale: Single;
begin
  if FJointFrictionDentScale > 0.0 then
    Result := FJointFrictionDentScale
  else if FJointFrictionScale > 0.0 then
    Result := FJointFrictionScale
  else if FSettings.JointFrictionScale > 0.0 then
    Result := FSettings.JointFrictionScale
  else
    Result := 1.0;
end;

function TD3PhysicsAF.GetContactFrictionScale: Single;
begin
  if FContactFrictionDentScale > 0.0 then
    Result := FContactFrictionDentScale
  else if FContactFrictionScale > 0.0 then
    Result := FContactFrictionScale
  else if FSettings.ContactFrictionScale > 0.0 then
    Result := FSettings.ContactFrictionScale
  else
    Result := 1.0;
end;

procedure TD3PhysicsAF.SetChanged;
begin
  FChangedAF := True;
end;

function TD3PhysicsAF.GetSettings: TD3AFSettings;
begin
  Result := FSettings;
end;

{ bodies and constraints }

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
  FChangedAF := True;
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
  // the original does not renumber the clip models: the id of a clip model is the place of its body here
  ABody.ClipModel.Id := ANewId;
  LOther.ClipModel.Id := LOldId;
  FChangedAF := True;
end;

procedure TD3PhysicsAF.AddConstraint(const AConstraint: TD3AFConstraint);
begin
  FConstraints.Add(AConstraint);
  AConstraint.SetPhysics(Self);
  FChangedAF := True;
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

function TD3PhysicsAF.GetNumTrees: Integer;
begin
  Result := FTrees.Count;
end;

function TD3PhysicsAF.GetNumPrimaryConstraints: Integer;
begin
  Result := FPrimaryConstraints.Count;
end;

function TD3PhysicsAF.GetNumContacts: Integer;
begin
  Result := FContacts.Count;
end;

{ trees }

function TD3PhysicsAF.IsClosedLoop(const ABody1, ABody2: TD3AFBody): Boolean;
var
  LRoot1: TD3AFBody;
  LRoot2: TD3AFBody;
begin
  LRoot1 := ABody1;
  while Assigned(LRoot1.Parent) do
    LRoot1 := LRoot1.Parent;
  LRoot2 := ABody2;
  while Assigned(LRoot2.Parent) do
    LRoot2 := LRoot2.Parent;
  Result := LRoot1 = LRoot2;
end;

procedure TD3PhysicsAF.BuildTrees;
var
  LIndex: Integer;
  LScale: Single;
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
  LTree: TD3AFTree;
  LGame: ID3EntityGame;
  LWarning: TD3AFWarningProc;
begin
  FPrimaryConstraints.Clear;
  FAuxiliaryConstraints.Clear;
  FTrees.Clear;

  FTotalMass := 0.0;
  for LBody in FBodies do
  begin
    LBody.Parent := nil;
    LBody.PrimaryConstraint := nil;
    LBody.Constraints.Clear;
    LBody.Children.Clear;
    LBody.Tree := nil;
    FTotalMass := FTotalMass + LBody.Mass;
  end;

  if FForceTotalMass > 0.0 then
  begin
    LScale := FForceTotalMass / FTotalMass;
    for LBody in FBodies do
      LBody.ScaleMass(LScale);
    FTotalMass := FForceTotalMass;
  end;

  LGame := FGame;
  LWarning :=
    procedure(const AText: AnsiString)
    begin
      LGame.Warning(AText);
    end;

  if FSettings.UseLinearTime then
  begin
    for LConstraint in FConstraints do
    begin
      LConstraint.Body1.Constraints.Add(LConstraint);
      if Assigned(LConstraint.Body2) then
        LConstraint.Body2.Constraints.Add(LConstraint);

      // only bilateral constraints between two non-world bodies that do not create loops can be used as primary
      // constraints
      if (not Assigned(LConstraint.Body1.PrimaryConstraint)) and LConstraint.AllowPrimary and
        Assigned(LConstraint.Body2) and (not IsClosedLoop(LConstraint.Body1, LConstraint.Body2)) then
      begin
        LConstraint.Body1.PrimaryConstraint := LConstraint;
        LConstraint.Body1.Parent := LConstraint.Body2;
        LConstraint.Body2.Children.Add(LConstraint.Body1);
        LConstraint.IsPrimary := True;
        LConstraint.FirstIndex := 0;
        FPrimaryConstraints.Add(LConstraint);
      end
      else
      begin
        LConstraint.IsPrimary := False;
        FAuxiliaryConstraints.Add(LConstraint);
      end;
    end;

    // create trees for all parent bodies
    for LBody in FBodies do
      if not Assigned(LBody.Parent) then
      begin
        LTree := TD3AFTree.Create(LWarning);
        LTree.SortedBodies.Add(LBody);
        LBody.Tree := LTree;
        FTrees.Add(LTree);
      end;

    // add each child body to the appropriate tree
    for LIndex := 0 to FBodies.Count - 1 do
      if Assigned(FBodies[LIndex].Parent) then
      begin
        LBody := FBodies[LIndex].Parent;
        while not Assigned(LBody.Tree) do
          LBody := LBody.Parent;
        TD3AFTree(LBody.Tree).SortedBodies.Add(FBodies[LIndex]);
        FBodies[LIndex].Tree := LBody.Tree;
      end;

    if FTrees.Count > 1 then
      Warn(AnsiString(Format(SMultipleTrees, [string(FSelf.GetName), string(FSelf.GetClassname)])));

    // sort bodies in each tree to make sure parents come first
    for LTree in FTrees do
      if not LTree.SortBodies then
        raise ED3GameException.Create(SNoRoot);
  end
  else
  begin
    // create a tree for each body
    for LBody in FBodies do
    begin
      LTree := TD3AFTree.Create(LWarning);
      LTree.SortedBodies.Add(LBody);
      LBody.Tree := LTree;
      FTrees.Add(LTree);
    end;

    for LConstraint in FConstraints do
    begin
      LConstraint.Body1.Constraints.Add(LConstraint);
      if Assigned(LConstraint.Body2) then
        LConstraint.Body2.Constraints.Add(LConstraint);
      LConstraint.IsPrimary := False;
      FAuxiliaryConstraints.Add(LConstraint);
    end;
  end;
end;

{ the simulation }

procedure TD3PhysicsAF.EvaluateConstraints(const ATimeStep: Single);
var
  LIndex: Integer;
  LInvTimeStep: Single;
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
  LTranspose: TIdMatX;
begin
  LInvTimeStep := 1.0 / ATimeStep;

  // setup the constraint equations for the current position and orientation of the bodies
  for LConstraint in FPrimaryConstraints do
  begin
    LConstraint.Evaluate(LInvTimeStep);
    LConstraint.J.Assign(LConstraint.J2);
  end;
  for LIndex := 0 to FAuxiliaryConstraints.Count - 1 do
    FAuxiliaryConstraints[LIndex].Evaluate(LInvTimeStep);

  // add contact constraints to the list with frame constraints
  for LIndex := 0 to FNumContactConstraints - 1 do
    AddFrameConstraint(FContactConstraints[LIndex]);

  // setup body primary constraint matrix
  for LBody in FBodies do
    if Assigned(LBody.PrimaryConstraint) then
    begin
      LTranspose := TD3AFConstraint(LBody.PrimaryConstraint).J1.Transpose;
      try
        LBody.J.Assign(LTranspose);
      finally
        LTranspose.Free;
      end;
    end;
end;

procedure TD3PhysicsAF.EvaluateBodies(const ATimeStep: Single);
var
  LBody: TD3AFBody;
  LAxis: TIdMat3;
  LMassMoment: TIdMat3;
  LInverse: TIdMatX;
begin
  for LBody in FBodies do
  begin
    // we transpose the axis before using it because idMat3 is column-major
    LAxis := LBody.WorldAxis.Transpose;

    // if the center of mass is at the body point of reference
    if LBody.CenterOfMass.Compare(TIdVec3.Create(0.0, 0.0, 0.0), D3_AF_CENTER_OF_MASS_EPSILON) then
    begin
      // spatial inertia in world space
      LBody.SpatialInertia.SetValues(LBody.Mass * TIdMat3.Identity, Default(TIdMat3), Default(TIdMat3),
        LAxis * LBody.InertiaTensor * LAxis.Transpose);
      // inverse spatial inertia in world space
      LBody.InverseWorldSpatialInertia.SetValues(LBody.InverseMass * TIdMat3.Identity, Default(TIdMat3),
        Default(TIdMat3), LAxis * LBody.InverseInertiaTensor * LAxis.Transpose);
      LBody.SpatialInertiaSparse := True;
    end
    else
    begin
      LMassMoment := LBody.Mass * TIdMat3.SkewSymmetric(LBody.CenterOfMass);
      // spatial inertia in world space
      LBody.SpatialInertia.SetValues(LBody.Mass * TIdMat3.Identity, LMassMoment, LMassMoment.Transpose,
        LAxis * LBody.InertiaTensor * LAxis.Transpose);
      // inverse spatial inertia in world space
      LInverse := LBody.SpatialInertia.InverseFast;
      try
        LBody.InverseWorldSpatialInertia.Assign(LInverse);
      finally
        LInverse.Free;
      end;
      LBody.SpatialInertiaSparse := False;
    end;

    // initialize auxiliary constraint force to zero
    LBody.AuxiliaryForce.Zero;
  end;
end;

procedure TD3PhysicsAF.AddFrameConstraints;
var
  LConstraint: TD3AFConstraint;
begin
  // add frame constraints to auxiliary constraints
  for LConstraint in FFrameConstraints do
    FAuxiliaryConstraints.Add(LConstraint);
end;

procedure TD3PhysicsAF.RemoveFrameConstraints;
begin
  // remove all the frame constraints from the auxiliary constraints
  FAuxiliaryConstraints.Count := FAuxiliaryConstraints.Count - FFrameConstraints.Count;
  FFrameConstraints.Clear;
end;

function TD3PhysicsAF.DentScale(const ADent, AStart, AEnd, ATime: Single): Single;
var
  LHalfTime: Single;
begin
  if (AStart < ATime) and (AEnd > ATime) then
  begin
    LHalfTime := (AEnd - AStart) * 0.5;
    if AStart + LHalfTime > ATime then
      Result := 1.0 - (1.0 - ADent) * (ATime - AStart) / LHalfTime
    else
      Result := ADent + (1.0 - ADent) * (ATime - AStart - LHalfTime) / LHalfTime;
  end
  else
    Result := 0.0;
end;

procedure TD3PhysicsAF.ApplyFriction(const ATimeStep, AEndTimeMSec: Single);
var
  LIndex: Integer;
  LInvTimeStep: Single;
  LTime: Single;
begin
  if FSettings.SkipFriction then
    Exit;

  LTime := AEndTimeMSec * D3_MS2SEC;
  FJointFrictionDentScale := DentScale(FJointFrictionDent, FJointFrictionDentStart, FJointFrictionDentEnd, LTime);
  FContactFrictionDentScale := DentScale(FContactFrictionDent, FContactFrictionDentStart, FContactFrictionDentEnd,
    LTime);

  LInvTimeStep := 1.0 / ATimeStep;

  for LIndex := 0 to FPrimaryConstraints.Count - 1 do
    FPrimaryConstraints[LIndex].ApplyFriction(LInvTimeStep);
  for LIndex := 0 to FAuxiliaryConstraints.Count - 1 do
    FAuxiliaryConstraints[LIndex].ApplyFriction(LInvTimeStep);
  // the friction of the contacts adds frame constraints while the list is walked, like the original
  LIndex := 0;
  while LIndex < FFrameConstraints.Count do
  begin
    FFrameConstraints[LIndex].ApplyFriction(LInvTimeStep);
    Inc(LIndex);
  end;
end;

procedure TD3PhysicsAF.PrimaryFactor;
var
  LTree: TD3AFTree;
begin
  for LTree in FTrees do
    LTree.Factor;
end;

procedure TD3PhysicsAF.PrimaryForces(const ATimeStep: Single);
var
  LTree: TD3AFTree;
begin
  for LTree in FTrees do
    LTree.CalculateForces(ATimeStep);
end;

procedure TD3PhysicsAF.AuxiliaryForces(const ATimeStep: Single);
var
  LIndex: Integer;
  LRow: Integer;
  LRowIndex: Integer;
  LColumn: Integer;
  LResponse: Integer;
  LNumAux: Integer;
  LLimit: Integer;
  LNumColumns: Integer;
  LValue: Integer;
  LInvStep: Single;
  LForce: Single;
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
  LTree: TD3AFTree;
  LTemp: array[0..5] of Single;
  LJ1: PIdSingleArray;
  LJ2: PIdSingleArray;
  LDestination: PIdSingleArray;
  LData: PIdSingleArray;
  LAcceleration: PIdSingleArray;
  LSum: Single;
begin
  // get the number of one dimensional auxiliary constraints
  LNumAux := 0;
  for LConstraint in FAuxiliaryConstraints do
    Inc(LNumAux, LConstraint.J1.NumRows);

  if LNumAux = 0 then
    Exit;

  // allocate memory to store the body response to auxiliary constraint forces
  for LBody in FBodies do
  begin
    if Length(LBody.Response) < LNumAux * 8 then
      SetLength(LBody.Response, LNumAux * 8);
    if Length(LBody.ResponseIndex) < LNumAux then
      SetLength(LBody.ResponseIndex, LNumAux);
    LBody.NumResponses := 0;
    LBody.MaxAuxiliaryIndex := 0;
  end;

  for LTree in FTrees do
    LTree.UseSymmetry := FSettings.UseSymmetry;

  // set on each body the largest index of an auxiliary constraint constraining the body
  if FSettings.UseSymmetry then
  begin
    LRowIndex := 0;
    for LConstraint in FAuxiliaryConstraints do
      for LRow := 0 to LConstraint.J1.NumRows - 1 do
      begin
        if LRowIndex > LConstraint.Body1.MaxAuxiliaryIndex then
          LConstraint.Body1.MaxAuxiliaryIndex := LRowIndex;
        if Assigned(LConstraint.Body2) and (LRowIndex > LConstraint.Body2.MaxAuxiliaryIndex) then
          LConstraint.Body2.MaxAuxiliaryIndex := LRowIndex;
        Inc(LRowIndex);
      end;
    for LTree in FTrees do
      LTree.SetMaxSubTreeAuxiliaryIndex;
  end;

  // calculate forces of primary constraints in response to the auxiliary constraint forces
  LRowIndex := 0;
  for LConstraint in FAuxiliaryConstraints do
    for LRow := 0 to LConstraint.J1.NumRows - 1 do
    begin
      // calculate body forces in the tree in response to the constraint force
      TD3AFTree(LConstraint.Body1.Tree).Response(LConstraint, LRow, LRowIndex);
      // if there is a second body which is part of a different tree
      if Assigned(LConstraint.Body2) and (LConstraint.Body2.Tree <> LConstraint.Body1.Tree) then
        // calculate body forces in the second tree in response to the constraint force
        TD3AFTree(LConstraint.Body2.Tree).Response(LConstraint, LRow, LRowIndex);
      Inc(LRowIndex);
    end;

  // NOTE: the rows are 16 byte padded
  LNumColumns := (LNumAux + 3) and not 3;
  FJmk.Zero(LNumAux, LNumColumns);

  // create constraint matrix for auxiliary constraints using a mass matrix adjusted for the primary constraints
  LRowIndex := 0;
  for LConstraint in FAuxiliaryConstraints do
    for LRow := 0 to LConstraint.J1.NumRows - 1 do
    begin
      LConstraint.Body1.InverseWorldSpatialInertiaMultiply(PIdSingleArray(@LTemp), LConstraint.J1.Row(LRow));
      LDestination := FJmk.Row(LRowIndex);
      if FSettings.UseSymmetry then
        LLimit := LRowIndex + 1
      else
        LLimit := LNumAux;
      LBody := LConstraint.Body1;
      LColumn := 0;
      LResponse := 0;
      while (LResponse < LBody.NumResponses) and (LBody.ResponseIndex[LResponse] < LLimit) do
      begin
        while LColumn < LBody.ResponseIndex[LResponse] do
        begin
          LDestination^[LColumn] := 0.0;
          Inc(LColumn);
        end;
        LData := PIdSingleArray(@LBody.Response[LResponse * 8]);
        LDestination^[LColumn] := LTemp[0] * LData^[0] + LTemp[1] * LData^[1] + LTemp[2] * LData^[2] +
          LTemp[3] * LData^[3] + LTemp[4] * LData^[4] + LTemp[5] * LData^[5];
        Inc(LColumn);
        Inc(LResponse);
      end;

      while LColumn < LLimit do
      begin
        LDestination^[LColumn] := 0.0;
        Inc(LColumn);
      end;

      if Assigned(LConstraint.Body2) then
      begin
        LBody := LConstraint.Body2;
        LBody.InverseWorldSpatialInertiaMultiply(PIdSingleArray(@LTemp), LConstraint.J2.Row(LRow));
        LResponse := 0;
        while (LResponse < LBody.NumResponses) and (LBody.ResponseIndex[LResponse] < LLimit) do
        begin
          LData := PIdSingleArray(@LBody.Response[LResponse * 8]);
          LColumn := LBody.ResponseIndex[LResponse];
          LDestination^[LColumn] := LDestination^[LColumn] + LTemp[0] * LData^[0] + LTemp[1] * LData^[1] +
            LTemp[2] * LData^[2] + LTemp[3] * LData^[3] + LTemp[4] * LData^[4] + LTemp[5] * LData^[5];
          Inc(LResponse);
        end;
      end;
      Inc(LRowIndex);
    end;

  if FSettings.UseSymmetry then
  begin
    // the lower triangle to the upper one
    LData := FJmk.Data;
    for LIndex := 0 to LNumAux - 1 do
      for LRow := LIndex + 1 to LNumAux - 1 do
        LData^[LIndex * LNumColumns + LRow] := LData^[LRow * LNumColumns + LIndex];
  end;

  LInvStep := 1.0 / ATimeStep;

  // calculate body acceleration
  for LBody in FBodies do
  begin
    LBody.InverseWorldSpatialInertiaMultiply(LBody.Acceleration.Data, LBody.TotalForce.Data);
    for LValue := 0 to 5 do
      LBody.Acceleration[LValue] := LBody.Acceleration[LValue] + LBody.Current^.SpatialVelocity.P[LValue] * LInvStep;
  end;

  FRhs.SetSize(LNumAux);
  FLow.SetSize(LNumAux);
  FHigh.SetSize(LNumAux);
  FLagrange.Zero(LNumAux);
  SetLength(FBoxIndex, LNumAux);

  // set first index for special box constrained variables
  LRowIndex := 0;
  for LConstraint in FAuxiliaryConstraints do
  begin
    LConstraint.FirstIndex := LRowIndex;
    Inc(LRowIndex, LConstraint.J1.NumRows);
  end;

  // initialize right hand side and low and high bounds for auxiliary constraints
  LRowIndex := 0;
  for LConstraint in FAuxiliaryConstraints do
    for LRow := 0 to LConstraint.J1.NumRows - 1 do
    begin
      LJ1 := LConstraint.J1.Row(LRow);
      LAcceleration := LConstraint.Body1.Acceleration.Data;
      LSum := LJ1^[0] * LAcceleration^[0] + LJ1^[1] * LAcceleration^[1] + LJ1^[2] * LAcceleration^[2] +
        LJ1^[3] * LAcceleration^[3] + LJ1^[4] * LAcceleration^[4] + LJ1^[5] * LAcceleration^[5];
      LSum := LSum + LConstraint.C1[LRow] * LInvStep;

      if Assigned(LConstraint.Body2) then
      begin
        LJ2 := LConstraint.J2.Row(LRow);
        LAcceleration := LConstraint.Body2.Acceleration.Data;
        LSum := LSum + (LJ2^[0] * LAcceleration^[0] + LJ2^[1] * LAcceleration^[1] + LJ2^[2] * LAcceleration^[2] +
          LJ2^[3] * LAcceleration^[3] + LJ2^[4] * LAcceleration^[4] + LJ2^[5] * LAcceleration^[5]);
        LSum := LSum + LConstraint.C2[LRow] * LInvStep;
      end;

      FRhs[LRowIndex] := -LSum;
      FLow[LRowIndex] := LConstraint.Lo[LRow];
      FHigh[LRowIndex] := LConstraint.Hi[LRow];

      if LConstraint.BoxIndex[LRow] >= 0 then
      begin
        if LConstraint.BoxConstraint.IsPrimary then
          raise ED3GameException.Create(SBoxIndexPrimary);
        FBoxIndex[LRowIndex] := LConstraint.BoxConstraint.FirstIndex + LConstraint.BoxIndex[LRow];
      end
      else
        FBoxIndex[LRowIndex] := -1;
      FJmk[LRowIndex, LRowIndex] := FJmk[LRowIndex, LRowIndex] + LConstraint.Epsilon[LRow] * LInvStep;
      Inc(LRowIndex);
    end;

  // calculate lagrange multipliers for auxiliary constraints
  if not FLcp.Solve(FJmk, FLagrange, FRhs, FLow, FHigh, FBoxIndex) then
    // bad monkey!
    Exit;

  // calculate auxiliary constraint forces
  LRowIndex := 0;
  for LConstraint in FAuxiliaryConstraints do
    for LRow := 0 to LConstraint.J1.NumRows - 1 do
    begin
      LForce := FLagrange[LRowIndex];
      LConstraint.Multipliers[LRow] := LForce;

      LJ1 := LConstraint.J1.Row(LRow);
      LData := LConstraint.Body1.AuxiliaryForce.Data;
      for LValue := 0 to 5 do
        LData^[LValue] := LData^[LValue] + LJ1^[LValue] * LForce;

      if Assigned(LConstraint.Body2) then
      begin
        LJ2 := LConstraint.J2.Row(LRow);
        LData := LConstraint.Body2.AuxiliaryForce.Data;
        for LValue := 0 to 5 do
          LData^[LValue] := LData^[LValue] + LJ2^[LValue] * LForce;
      end;
      Inc(LRowIndex);
    end;

  // recalculate primary constraint forces in response to auxiliary constraint forces
  PrimaryForces(ATimeStep);
end;

procedure TD3PhysicsAF.VerifyContactConstraints;
var
  LIndex: Integer;
  LBody: TD3AFBody;
  LNormal: TIdVec3;
  LVelocity: TIdVec3;
begin
  for LIndex := 0 to FNumContactConstraints - 1 do
  begin
    LBody := FContactConstraints[LIndex].Body1;
    LNormal := FContactConstraints[LIndex].Normal;
    LVelocity := LBody.Next^.SpatialVelocity.GetSubVec3(0);
    if LNormal * LVelocity <= 0.0 then
      LBody.Next^.SpatialVelocity.SetSubVec3(0, LVelocity - (VERIFY_CONTACT_SCALE * (LNormal * LVelocity)) * LNormal);
    LBody := FContactConstraints[LIndex].Body2;
    if not Assigned(LBody) then
      Continue;
    LNormal := -LNormal;
    LVelocity := LBody.Next^.SpatialVelocity.GetSubVec3(0);
    if LNormal * LVelocity <= 0.0 then
      LBody.Next^.SpatialVelocity.SetSubVec3(0, LVelocity - (VERIFY_CONTACT_SCALE * (LNormal * LVelocity)) * LNormal);
  end;
end;

procedure TD3PhysicsAF.Evolve(const ATimeStep: Single);
var
  LBody: TD3AFBody;
  LValue: Integer;
  LAngle: Single;
  LVector: TIdVec3;
  LRotation: TIdRotation;
  LSquare: Single;
  LMaxLinearVelocity: Single;
  LMaxAngularVelocity: Single;
begin
  LMaxLinearVelocity := FSettings.MaxLinearVelocity / ATimeStep;
  LMaxAngularVelocity := FSettings.MaxAngularVelocity / ATimeStep;

  for LBody in FBodies do
  begin
    // calculate the spatial velocity for the next physics state
    LBody.InverseWorldSpatialInertiaMultiply(LBody.Acceleration.Data, LBody.TotalForce.Data);
    for LValue := 0 to 5 do
      LBody.Next^.SpatialVelocity.P[LValue] := LBody.Current^.SpatialVelocity.P[LValue] +
        ATimeStep * LBody.Acceleration[LValue];

    if LMaxLinearVelocity > 0.0 then
    begin
      // cap the linear velocity
      LSquare := LBody.Next^.SpatialVelocity.GetSubVec3(0).LengthSqr;
      if LSquare > Sqr(LMaxLinearVelocity) then
        LBody.Next^.SpatialVelocity.SetSubVec3(0, LBody.Next^.SpatialVelocity.GetSubVec3(0) *
          (TIdMath.InvSqrt(LSquare) * LMaxLinearVelocity));
    end;

    if LMaxAngularVelocity > 0.0 then
    begin
      // cap the angular velocity
      LSquare := LBody.Next^.SpatialVelocity.GetSubVec3(1).LengthSqr;
      if LSquare > Sqr(LMaxAngularVelocity) then
        LBody.Next^.SpatialVelocity.SetSubVec3(1, LBody.Next^.SpatialVelocity.GetSubVec3(1) *
          (TIdMath.InvSqrt(LSquare) * LMaxAngularVelocity));
    end;
  end;

  // make absolutely sure all contact constraints are satisfied
  VerifyContactConstraints;

  // calculate the position of the bodies for the next physics state
  for LBody in FBodies do
  begin
    // translate world origin
    LBody.Next^.WorldOrigin := LBody.Current^.WorldOrigin + ATimeStep * LBody.Next^.SpatialVelocity.GetSubVec3(0);

    // convert angular velocity to a rotation matrix
    LVector := LBody.Next^.SpatialVelocity.GetSubVec3(1);
    LAngle := -ATimeStep * (ID_RAD2DEG * LVector.Normalize);
    LRotation := TIdRotation.Create(TIdVec3.Create(0.0, 0.0, 0.0), LVector, LAngle);
    LRotation.Normalize180;

    // rotate world axis
    LBody.Next^.WorldAxis := LBody.Current^.WorldAxis * LRotation.ToMat3;
    LBody.Next^.WorldAxis.OrthoNormalizeSelf;

    // linear and angular friction
    LBody.Next^.SpatialVelocity.SetSubVec3(0, LBody.Next^.SpatialVelocity.GetSubVec3(0) -
      LBody.LinearFriction * LBody.Next^.SpatialVelocity.GetSubVec3(0));
    LBody.Next^.SpatialVelocity.SetSubVec3(1, LBody.Next^.SpatialVelocity.GetSubVec3(1) -
      LBody.AngularFriction * LBody.Next^.SpatialVelocity.GetSubVec3(1));
  end;
end;

function TD3PhysicsAF.CollisionImpulse(const ABody: TD3AFBody; const ACollision: TCollisionTrace): Boolean;
var
  LOther: TD3Entity;
  LInfo: TD3ImpactInfo;
  LArm: TIdVec3;
  LVelocity: TIdVec3;
  LImpulse: TIdVec3;
  LNormal: TIdVec3;
  LPoint: TIdVec3;
  LInertia: TIdMat3;
  LNumerator: Single;
  LDenominator: Single;
begin
  LOther := EntityByNumber(ACollision.C.EntityNum);
  if LOther = FSelf then
    Exit(False);

  LNormal := ACollision.C.Normal;
  LPoint := ACollision.C.Point;

  // get info from other entity involved
  LInfo := Default(TD3ImpactInfo);
  if Assigned(LOther) then
    LInfo := LOther.GetImpactInfo(ACollision.C.Id, LPoint);
  // collision point relative to the body center of mass
  LArm := LPoint - (ABody.Current^.WorldOrigin + ABody.CenterOfMass * ABody.Current^.WorldAxis);
  // the velocity at the collision point
  LVelocity := ABody.Current^.SpatialVelocity.GetSubVec3(0) + ABody.Current^.SpatialVelocity.GetSubVec3(1).Cross(LArm);
  // subtract velocity of other entity
  LVelocity := LVelocity - LInfo.Velocity;
  // never stick
  if LVelocity * LNormal > 0.0 then
    LVelocity := LNormal;
  LInertia := ABody.GetInverseWorldInertia;
  LNumerator := -(1.0 + ABody.Bouncyness) * (LVelocity * LNormal);
  LDenominator := ABody.InverseMass + ((LInertia * LArm.Cross(LNormal)).Cross(LArm) * LNormal);
  if LInfo.InvMass <> 0.0 then
    LDenominator := LDenominator + LInfo.InvMass +
      ((LInfo.InvInertiaTensor * LInfo.Position.Cross(LNormal)).Cross(LInfo.Position) * LNormal);
  LImpulse := (LNumerator / LDenominator) * LNormal;

  // apply impact to other entity (the figure itself gets no impulse: the contacts of the next step stop it)
  if Assigned(LOther) then
    LOther.ApplyImpulse(ACollision.C.Id, LPoint, -LImpulse);

  // callback to self to let the entity know about the impact
  Result := FSelf.Collide(ACollision, LVelocity);
end;

function TD3PhysicsAF.ApplyCollisions: Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  for LIndex := 0 to FCollisions.Count - 1 do
    if CollisionImpulse(FCollisions[LIndex].Body, FCollisions[LIndex].Trace) then
      Exit(True);
end;

function TD3PhysicsAF.SetupCollisionForBody(const ABody: TD3AFBody): TObject;
var
  LBody: TD3AFBody;
  LOther: TD3AFBody;
  LObject: TObject;
  LConstraint: TD3AFConstraint;
begin
  Result := nil;

  if (not FSelfCollision) or (not ABody.SelfCollision) or FSettings.SkipSelfCollision then
  begin
    // disable all bodies
    for LBody in FBodies do
      LBody.ClipModel.Disable;

    // don't collide with world collision model if attached to the world
    for LObject in ABody.Constraints do
    begin
      LConstraint := TD3AFConstraint(LObject);
      if not LConstraint.NoCollision then
        Continue;
      // if this constraint attaches the body to the world
      if not Assigned(LConstraint.Body2) then
        // don't collide with the world collision model
        Result := EntityByNumber(D3_ENTITYNUM_WORLD);
    end;
  end
  else
  begin
    // enable all bodies that have self collision
    for LBody in FBodies do
      if LBody.SelfCollision then
        LBody.ClipModel.Enable
      else
        LBody.ClipModel.Disable;

    // don't let the body collide with itself
    ABody.ClipModel.Disable;

    // disable any bodies attached with constraints
    for LObject in ABody.Constraints do
    begin
      LConstraint := TD3AFConstraint(LObject);
      if not LConstraint.NoCollision then
        Continue;
      // if this constraint attaches the body to the world
      if not Assigned(LConstraint.Body2) then
        // don't collide with the world collision model
        Result := EntityByNumber(D3_ENTITYNUM_WORLD)
      else
      begin
        if LConstraint.Body1 = ABody then
          LOther := LConstraint.Body2
        else if LConstraint.Body2 = ABody then
          LOther := LConstraint.Body1
        else
          Continue;
        // don't collide with this body
        LOther.ClipModel.Disable;
      end;
    end;
  end;
end;

procedure TD3PhysicsAF.LinkBody(const ABody: TD3AFBody; const AState: PD3AFBodyState);
begin
  FClip.Link(ABody.ClipModel, FSelf, ABody.ClipModel.Id, AState^.WorldOrigin,
    AState^.WorldAxis);
end;

procedure TD3PhysicsAF.CheckForCollisions;
var
  LBody: TD3AFBody;
  LAxis: TIdMat3;
  LRotation: TIdRotation;
  LCollision: TCollision;
  LPass: TObject;
begin
  // clear list with collisions
  FCollisions.Clear;

  if not FEnableCollision then
    Exit;

  for LBody in FBodies do
  begin
    if LBody.ClipMask <> 0 then
    begin
      LPass := SetupCollisionForBody(LBody);

      LAxis := LBody.Current^.WorldAxis.TransposeMultiply(LBody.Next^.WorldAxis);
      LRotation := TIdRotationConversions.MatToRotation(LAxis);
      LRotation.SetOrigin(LBody.Current^.WorldOrigin);

      // if there was a collision
      LCollision.Trace := Default(TCollisionTrace);
      if FClip.Motion(LCollision.Trace, LBody.Current^.WorldOrigin,
        LBody.Next^.WorldOrigin, LRotation, LBody.ClipModel,
        LBody.Current^.WorldAxis, LBody.ClipMask, LPass) then
      begin
        // set the next state to the state at the moment of impact
        LBody.Next^.WorldOrigin := LCollision.Trace.EndPos;
        LBody.Next^.WorldAxis := LCollision.Trace.EndAxis;

        // add collision to the list
        LCollision.Body := LBody;
        FCollisions.Add(LCollision);
      end;
    end;

    LinkBody(LBody, LBody.Next);
  end;
end;

procedure TD3PhysicsAF.ClearContacts;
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

procedure TD3PhysicsAF.AddContactEntitiesForContacts;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to FContacts.Count - 1 do
  begin
    LEntity := EntityByNumber(FContacts[LIndex].EntityNum);
    if Assigned(LEntity) and (LEntity <> FSelf) then
      LEntity.AddContactEntity(FSelf);
  end;
end;

procedure TD3PhysicsAF.ActivateContactEntities;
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

function TD3PhysicsAF.EvaluateContacts: Boolean;
var
  LIndex: Integer;
  LContact: Integer;
  LKnown: Integer;
  LNumBodyContacts: Integer;
  LBody: TD3AFBody;
  LPass: TObject;
  LFound: TList<TContactInfo>;
  LInfo: TContactInfo;
  LOld: TContactInfo;
  LValue: Integer;
  LLinear: TIdVec3;
  LAngular: TIdVec3;
begin
  // evaluate bodies
  EvaluateBodies(FLastTimeStep);

  // remove all existing contacts
  ClearContacts;

  FContactBodies.Clear;

  if not FEnableCollision then
    Exit(False);

  LFound := TList<TContactInfo>.Create;
  try
    // find all the contacts
    for LIndex := 0 to FBodies.Count - 1 do
    begin
      LBody := FBodies[LIndex];

      if LBody.ClipMask = 0 then
        Continue;

      LPass := SetupCollisionForBody(LBody);

      LBody.InverseWorldSpatialInertiaMultiply(FDirection.Data, PIdSingleArray(@LBody.Current^.ExternalForce.P));
      for LValue := 0 to 5 do
        FDirection[LValue] := LBody.Current^.SpatialVelocity.P[LValue] + FLastTimeStep * FDirection[LValue];
      LLinear := FDirection.GetSubVec3(0);
      LLinear.Normalize;
      LAngular := FDirection.GetSubVec3(1);
      LAngular.Normalize;
      FDirection.SetSubVec3(0, LLinear);
      FDirection.SetSubVec3(1, LAngular);

      // only the linear part of the direction is used by the collision model (the rotational contacts are a FIXME of
      // the original)
      FClip.Contacts(LFound, D3_AF_MAX_BODY_CONTACTS, LBody.Current^.WorldOrigin,
        LLinear, D3_AF_CONTACT_DEPTH, LBody.ClipModel,
        LBody.Current^.WorldAxis, LBody.ClipMask, LPass);

      // merge nearby contacts between the same bodies and assure there are at most three planar contacts between any
      // pair of bodies
      for LContact := 0 to LFound.Count - 1 do
      begin
        LInfo := LFound[LContact];
        LNumBodyContacts := 0;
        LKnown := 0;
        while LKnown < FContacts.Count do
        begin
          LOld := FContacts[LKnown];
          if (LOld.EntityNum = LInfo.EntityNum) and
            (((LOld.Id = LIndex) and (LInfo.Id = FContactBodies[LKnown])) or
            ((FContactBodies[LKnown] = LIndex) and (LOld.Id = LInfo.Id))) then
          begin
            if (LOld.Point - LInfo.Point).LengthSqr < Sqr(2.0) then
              Break;
            if TIdMath.Fabs(LOld.Normal * LInfo.Normal) > 0.9 then
              Inc(LNumBodyContacts);
          end;
          Inc(LKnown);
        end;

        if (LKnown >= FContacts.Count) and (LNumBodyContacts < 3) then
        begin
          FContacts.Add(LInfo);
          FContactBodies.Add(LIndex);
        end;
      end;
    end;
  finally
    LFound.Free;
  end;

  AddContactEntitiesForContacts;

  Result := FContacts.Count <> 0;
end;

procedure TD3PhysicsAF.SetupContactConstraints;
var
  LIndex: Integer;
  LConstraint: TD3AFConstraintContact;
begin
  // make sure enough contact constraints are allocated
  while FContactConstraints.Count < FContacts.Count do
    FContactConstraints.Add(TD3AFConstraintContact.Create);
  FNumContactConstraints := FContacts.Count;

  // setup contact constraints
  for LIndex := 0 to FContacts.Count - 1 do
  begin
    // add contact constraint
    LConstraint := FContactConstraints[LIndex];
    LConstraint.SetPhysics(Self);
    if FContacts[LIndex].EntityNum = FSelf.EntityNumber then
      LConstraint.Setup(FBodies[FContactBodies[LIndex]], FBodies[FContacts[LIndex].Id], FContacts[LIndex])
    else
      LConstraint.Setup(FBodies[FContactBodies[LIndex]], nil, FContacts[LIndex]);
  end;
end;

procedure TD3PhysicsAF.ClearExternalForce;
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
  begin
    // clear external force
    LBody.Current^.ExternalForce.Zero;
    LBody.Next^.ExternalForce.Zero;
  end;
end;

procedure TD3PhysicsAF.AddGravity;
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    // add gravitational force
    LBody.Current^.ExternalForce.SetSubVec3(0, LBody.Current^.ExternalForce.GetSubVec3(0) + LBody.Mass * FGravity);
end;

procedure TD3PhysicsAF.SwapStates;
var
  LBody: TD3AFBody;
begin
  // swap the current and next state for next simulation step
  for LBody in FBodies do
    LBody.SwapStates;
end;

procedure TD3PhysicsAF.UpdateClipModels;
var
  LBody: TD3AFBody;
begin
  for LBody in FBodies do
    LinkBody(LBody, LBody.Current);
end;

function TD3PhysicsAF.TestIfAtRest(const ATimeStep: Single): Boolean;
var
  LBody: TD3AFBody;
  LTranslationSqr: Single;
  LMaxTranslationSqr: Single;
  LRotation: Single;
  LMaxRotation: Single;
begin
  if FAtRest >= 0 then
    Exit(True);

  FActivateTime := FActivateTime + ATimeStep;

  // if the simulation should never be suspended before a certaint amount of time passed
  if (FMinMoveTime > 0.0) and (FActivateTime < FMinMoveTime) then
    Exit(False);

  // if the simulation should always be suspended after a certain amount time passed
  if (FMaxMoveTime > 0.0) and (FActivateTime > FMaxMoveTime) then
    Exit(True);

  // test if all bodies hardly moved over a period of time
  if FNoMoveTimeElapsed = 0.0 then
  begin
    for LBody in FBodies do
    begin
      LBody.AtRestOrigin := LBody.WorldOrigin;
      LBody.AtRestAxis := LBody.WorldAxis;
    end;
    FNoMoveTimeElapsed := FNoMoveTimeElapsed + ATimeStep;
  end
  else if FNoMoveTimeElapsed > FNoMoveTime then
  begin
    FNoMoveTimeElapsed := 0.0;
    LMaxTranslationSqr := 0.0;
    LMaxRotation := 0.0;
    for LBody in FBodies do
    begin
      LTranslationSqr := (LBody.WorldOrigin - LBody.AtRestOrigin).LengthSqr;
      if LTranslationSqr > LMaxTranslationSqr then
        LMaxTranslationSqr := LTranslationSqr;
      LRotation := TIdRotationConversions.MatToRotation(LBody.AtRestAxis.Transpose * LBody.WorldAxis).Angle;
      if LRotation > LMaxRotation then
        LMaxRotation := LRotation;
    end;

    if (LMaxTranslationSqr < Sqr(FNoMoveTranslation)) and (LMaxRotation < FNoMoveRotation) then
      // hardly moved over a period of time so the articulated figure may come to rest
      Exit(True);
  end
  else
    FNoMoveTimeElapsed := FNoMoveTimeElapsed + ATimeStep;

  // test if the velocity or acceleration of any body is still too large to come to rest
  for LBody in FBodies do
  begin
    if LBody.LinearVelocity.LengthSqr > Sqr(FSuspendVelocity.X) then
      Exit(False);
    if LBody.AngularVelocity.LengthSqr > Sqr(FSuspendVelocity.Y) then
      Exit(False);
    if LBody.Acceleration.GetSubVec3(0).LengthSqr > Sqr(FSuspendAcceleration.X) then
      Exit(False);
    if LBody.Acceleration.GetSubVec3(1).LengthSqr > Sqr(FSuspendAcceleration.Y) then
      Exit(False);
  end;

  // all bodies have a velocity and acceleration small enough to come to rest
  Result := True;
end;

procedure TD3PhysicsAF.Rest;
var
  LBody: TD3AFBody;
begin
  FAtRest := GetTime;

  for LBody in FBodies do
  begin
    LBody.Current^.SpatialVelocity.Zero;
    LBody.Current^.ExternalForce.Zero;
  end;

  if Assigned(FHost.BecomeInactive) then
    FHost.BecomeInactive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsAF.Activate;
begin
  // if the articulated figure was at rest
  if FAtRest >= 0 then
  begin
    // normally gravity is added at the end of a simulation frame; if the figure was at rest add gravity here so it is
    // applied this simulation frame
    AddGravity;
    // reset the active time for the max move time
    FActivateTime := 0.0;
  end;
  FAtRest := -1;
  FNoMoveTimeElapsed := 0.0;
  if Assigned(FHost.BecomeActive) then
    FHost.BecomeActive(D3_TH_PHYSICS);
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

function TD3PhysicsAF.IsOutsideWorld: Boolean;
var
  LWorld: TGeoBounds;
begin
  // idPhysics_Base::IsOutsideWorld
  LWorld := FClip.WorldBounds.Expand(D3_WORLD_EXPAND);
  Result := not LWorld.IntersectsBounds(GetAbsBounds);
end;

procedure TD3PhysicsAF.FollowMaster;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not Assigned(FMasterBody) or not Assigned(FHost.GetMasterPosition) then
    Exit;
  // get the new master position
  FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
  if (FAtRest >= 0) and
    ((FMasterBody.WorldOrigin <> LMasterOrigin) or (FMasterBody.WorldAxis <> LMasterAxis)) then
    Activate;
  FMasterBody.WorldOrigin := LMasterOrigin;
  FMasterBody.WorldAxis := LMasterAxis;
end;

function TD3PhysicsAF.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
var
  LTimeStep: Single;
  LEndTime: Single;
begin
  LEndTime := AEndTimeMSec * D3_MS2SEC;
  if (FTimeScaleRampStart < LEndTime) and (FTimeScaleRampEnd > LEndTime) then
    LTimeStep := ATimeStepMSec * D3_MS2SEC * (LEndTime - FTimeScaleRampStart) /
      (FTimeScaleRampEnd - FTimeScaleRampStart)
  else if FSettings.TimeScale <> 1.0 then
    LTimeStep := ATimeStepMSec * D3_MS2SEC * FSettings.TimeScale
  else
    LTimeStep := ATimeStepMSec * D3_MS2SEC * FTimeScale;
  FLastTimeStep := LTimeStep;

  // if the articulated figure changed
  if FChangedAF or (FLinearTime <> FSettings.UseLinearTime) then
  begin
    BuildTrees;
    FChangedAF := False;
    FLinearTime := FSettings.UseLinearTime;
  end;

  FollowMaster;

  // if the simulation is suspended because the figure is at rest
  if (FAtRest >= 0) or (LTimeStep <= 0.0) or (FBodies.Count = 0) then
    Exit(False);

  // move the af velocity into the frame of a pusher
  AddPushVelocity(-FPushVelocity);

  // evaluate contacts
  EvaluateContacts;

  // setup contact constraints
  SetupContactConstraints;

  // evaluate constraint equations
  EvaluateConstraints(LTimeStep);

  // apply friction
  ApplyFriction(LTimeStep, AEndTimeMSec);

  // add frame constraints
  AddFrameConstraints;

  // factor matrices for primary constraints
  PrimaryFactor;

  // calculate forces on bodies after applying primary constraints
  PrimaryForces(LTimeStep);

  // calculate and apply auxiliary constraint forces
  AuxiliaryForces(LTimeStep);

  // evolve current state to next state
  Evolve(LTimeStep);

  // clear external forces on all bodies
  ClearExternalForce;

  // remove all frame constraints
  RemoveFrameConstraints;

  // check for collisions between current and next state
  CheckForCollisions;

  // swap the current and next state
  SwapStates;

  // make sure all clip models are disabled in case they were enabled for self collision
  if FSelfCollision and (not FSettings.SkipSelfCollision) then
    DisableClip;

  // apply collision impulses
  if ApplyCollisions then
  begin
    FAtRest := GetTime;
    FComeToRest := True;
  end;

  // test if the simulation can be suspended because the whole figure is at rest
  if FComeToRest and TestIfAtRest(LTimeStep) then
    Rest
  else
    ActivateContactEntities;

  // add gravitational force
  AddGravity;

  // move the af velocity back into the world frame
  AddPushVelocity(FPushVelocity);
  FPushVelocity.Zero;

  if IsOutsideWorld then
  begin
    // the original warns at every step; once is enough to know
    if not FMovedOutside then
      Warn(AnsiString(Format(SMovedOutsideWorld, [string(FSelf.GetName), string(FSelf.GetClassname),
        string(FBodies[0].WorldOrigin.ToString(0))])));
    FMovedOutside := True;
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

{ placement }

procedure TD3PhysicsAF.Translate(const ATranslation: TIdVec3);
var
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
begin
  if not FWorldConstraintsLocked then
    // translate constraints attached to the world
    for LConstraint in FConstraints do
      LConstraint.Translate(ATranslation);

  // translate all the bodies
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
  if not FWorldConstraintsLocked then
    // rotate constraints attached to the world
    for LConstraint in FConstraints do
      LConstraint.Rotate(ARotation);

  // the matrix is a cache of the rotation: it needs a variable
  LRotation := ARotation;
  LMatrix := LRotation.ToMat3;
  // rotate all the bodies
  for LBody in FBodies do
  begin
    LBody.WorldOrigin := LRotation * LBody.WorldOrigin;
    LBody.WorldAxis := LBody.WorldAxis * LMatrix;
  end;

  Activate;
  UpdateClipModels;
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
  if FBodies.Count = 0 then
    Exit;
  if Assigned(FMasterBody) then
    Translate(FMasterBody.WorldOrigin + FMasterBody.WorldAxis * AOrigin - FBodies[0].WorldOrigin)
  else
    Translate(AOrigin - FBodies[0].WorldOrigin);
end;

procedure TD3PhysicsAF.SetAxis(const AAxis: TIdMat3);
var
  LRelative: TIdMat3;
  LRotation: TIdRotation;
begin
  if FBodies.Count = 0 then
    Exit;
  if Assigned(FMasterBody) then
    LRelative := FBodies[0].WorldAxis.Transpose * (AAxis * FMasterBody.WorldAxis)
  else
    LRelative := FBodies[0].WorldAxis.Transpose * AAxis;
  LRotation := TIdRotationConversions.MatToRotation(LRelative);
  LRotation.SetOrigin(FBodies[0].WorldOrigin);
  Rotate(LRotation);
end;

procedure TD3PhysicsAF.SetLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  if (AId < 0) or (AId >= FBodies.Count) then
    Exit;
  FBodies[AId].LinearVelocity := AVelocity;
  Activate;
end;

procedure TD3PhysicsAF.SetAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  if (AId < 0) or (AId >= FBodies.Count) then
    Exit;
  FBodies[AId].AngularVelocity := AVelocity;
  Activate;
end;

procedure TD3PhysicsAF.SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  SetLinearVelocity(AVelocity, AId);
end;

function TD3PhysicsAF.GetBodyAngularVelocity(const AId: Integer): TIdVec3;
var
  LId: Integer;
begin
  Result.Zero;
  if FBodies.Count = 0 then
    Exit;
  LId := AId;
  if (LId < 0) or (LId >= FBodies.Count) then
    LId := 0;
  Result := FBodies[LId].AngularVelocity;
end;

procedure TD3PhysicsAF.SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
begin
  SetAngularVelocity(AVelocity, AId);
end;

procedure TD3PhysicsAF.AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
begin
  if FNoImpact then
    Exit;
  if (AId < 0) or (AId >= FBodies.Count) then
    Exit;
  FBodies[AId].AddForce(APoint, AForce);
  Activate;
end;

function TD3PhysicsAF.IsPushable: Boolean;
begin
  Result := (not FNoImpact) and ((not Assigned(FMasterBody)) or FForcePushable);
end;

function TD3PhysicsAF.GetAbsBounds: TGeoBounds;
var
  LBody: TD3AFBody;
begin
  Result.Clear;
  for LBody in FBodies do
    Result.AddBounds(LBody.ClipModel.AbsBounds);
end;

function TD3PhysicsAF.GetAbsBoundsMin: TIdVec3;
begin
  Result := GetAbsBounds.Mins;
end;

function TD3PhysicsAF.GetAbsBoundsMax: TIdVec3;
begin
  Result := GetAbsBounds.Maxs;
end;

{ clip models }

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
  for LBody in FBodies do
    LBody.ClipModel.Disable;
end;

procedure TD3PhysicsAF.EnableClip;
var
  LBody: TD3AFBody;
begin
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
    if not LModel.IsTraceModel then
      Continue;
    if Assigned(AModel) then
      Result := Result or FClip.ContentsModel(LBody.WorldOrigin, LModel,
        LBody.WorldAxis, -1, AModel.Handle, AModel.Origin, AModel.Axis)
    else
      Result := Result or FClip.Contents(LBody.WorldOrigin, LModel,
        LBody.WorldAxis, -1, nil);
  end;
end;

procedure TD3PhysicsAF.SetMaster(const AHasMaster, AOrientated: Boolean);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
  LRotation: TIdRotation;
  LConstraint: TD3AFConstraint;
begin
  if AHasMaster then
  begin
    if not Assigned(FHost.GetMasterPosition) then
      Exit;
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    if not Assigned(FMasterBody) then
    begin
      FMasterBody := TD3AFBody.Create('', nil, 0.0);
      // translate and rotate all the constraints with no body 2 from world space to master space
      LRotation := TIdRotationConversions.MatToRotation(LMasterAxis.Transpose);
      for LConstraint in FConstraints do
        if not Assigned(LConstraint.Body2) then
        begin
          LConstraint.Translate(-LMasterOrigin);
          LConstraint.Rotate(LRotation);
        end;
      Activate;
    end;
    FMasterBody.WorldOrigin := LMasterOrigin;
    FMasterBody.WorldAxis := LMasterAxis;
  end
  else if Assigned(FMasterBody) then
  begin
    // translate and rotate all the constraints with no body 2 from master space to world space
    LRotation := TIdRotationConversions.MatToRotation(FMasterBody.WorldAxis);
    for LConstraint in FConstraints do
      if not Assigned(LConstraint.Body2) then
      begin
        LConstraint.Rotate(LRotation);
        LConstraint.Translate(FMasterBody.WorldOrigin);
      end;
    FreeAndNil(FMasterBody);
    Activate;
  end;
end;

function TD3PhysicsAF.IsParametric: Boolean;
begin
  Result := False;
end;

{ impacts }

function TD3PhysicsAF.GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
var
  LBody: TD3AFBody;
begin
  Result := Default(TD3ImpactInfo);
  LBody := GetBody(AId);
  if not Assigned(LBody) then
    Exit;
  Result.InvMass := 1.0 / LBody.Mass;
  Result.InvInertiaTensor := LBody.GetInverseWorldInertia;
  Result.Position := APoint - LBody.WorldOrigin;
  Result.Velocity := LBody.LinearVelocity + LBody.AngularVelocity.Cross(Result.Position);
end;

procedure TD3PhysicsAF.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
var
  LBody: TD3AFBody;
begin
  LBody := GetBody(AId);
  if not Assigned(LBody) then
    Exit;
  if FNoImpact or (AImpulse.LengthSqr < Sqr(FImpulseThreshold)) then
    Exit;
  LBody.LinearVelocity := LBody.LinearVelocity + LBody.InverseMass * AImpulse;
  LBody.AngularVelocity := LBody.AngularVelocity +
    LBody.GetInverseWorldInertia * (APoint - LBody.WorldOrigin).Cross(AImpulse);
  Activate;
end;

procedure TD3PhysicsAF.AddContactEntity(const AEntity: TObject);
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

procedure TD3PhysicsAF.RemoveContactEntity(const AEntity: TObject);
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

procedure TD3PhysicsAF.SaveTo(const ASave: ID3SaveGame);
var
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
  LIndex: Integer;
begin
  TD3ContactEntitiesSave.SaveTo(FContacts, FContactEntities, ASave);
  // current and saved (the state idPush saved): atRest, noMoveTime, activateTime, lastTimeStep, pushVelocity
  ASave.WriteInt(FAtRest);
  ASave.WriteFloat(FNoMoveTimeElapsed);
  ASave.WriteFloat(FActivateTime);
  ASave.WriteFloat(FLastTimeStep);
  ASave.WriteVec6(FPushVelocity);
  ASave.WriteInt(FSaved.AtRest);
  ASave.WriteFloat(FSaved.NoMoveTime);
  ASave.WriteFloat(FSaved.ActivateTime);
  ASave.WriteFloat(FSaved.LastTimeStep);
  ASave.WriteVec6(FSaved.PushVelocity);
  ASave.WriteInt(FBodies.Count);
  for LBody in FBodies do
    LBody.SaveTo(ASave);
  ASave.WriteInt(FConstraints.Count);
  for LConstraint in FConstraints do
  begin
    ASave.WriteString(LConstraint.Name);
    // lm: the joint friction of the next step is the friction times the length of these (the original does not
    // save them, so a restored figure moves differently from the next step)
    ASave.WriteInt(LConstraint.Multipliers.Size);
    for LIndex := 0 to LConstraint.Multipliers.Size - 1 do
      ASave.WriteFloat(LConstraint.Multipliers[LIndex]);
    LConstraint.SaveTo(ASave);
  end;
  ASave.WriteBool(FChangedAF);
  ASave.WriteVec3(FGravity);
  ASave.WriteInt(FClipMask);
  ASave.WriteFloat(FLinearFriction);
  ASave.WriteFloat(FAngularFriction);
  ASave.WriteFloat(FContactFriction);
  ASave.WriteFloat(FBouncyness);
  ASave.WriteFloat(FTotalMass);
  ASave.WriteFloat(FForceTotalMass);
  ASave.WriteVec2(FSuspendVelocity);
  ASave.WriteVec2(FSuspendAcceleration);
  ASave.WriteFloat(FNoMoveTime);
  ASave.WriteFloat(FNoMoveTranslation);
  ASave.WriteFloat(FNoMoveRotation);
  ASave.WriteFloat(FMinMoveTime);
  ASave.WriteFloat(FMaxMoveTime);
  ASave.WriteFloat(FImpulseThreshold);
  ASave.WriteFloat(FTimeScale);
  ASave.WriteFloat(FTimeScaleRampStart);
  ASave.WriteFloat(FTimeScaleRampEnd);
  ASave.WriteFloat(FJointFrictionScale);
  ASave.WriteFloat(FJointFrictionDent);
  ASave.WriteFloat(FJointFrictionDentStart);
  ASave.WriteFloat(FJointFrictionDentEnd);
  ASave.WriteFloat(FJointFrictionDentScale);
  ASave.WriteFloat(FContactFrictionScale);
  ASave.WriteFloat(FContactFrictionDent);
  ASave.WriteFloat(FContactFrictionDentStart);
  ASave.WriteFloat(FContactFrictionDentEnd);
  ASave.WriteFloat(FContactFrictionDentScale);
  ASave.WriteBool(FEnableCollision);
  ASave.WriteBool(FSelfCollision);
  ASave.WriteBool(FComeToRest);
  ASave.WriteBool(FLinearTime);
  ASave.WriteBool(FNoImpact);
  ASave.WriteBool(FWorldConstraintsLocked);
  ASave.WriteBool(FMovedOutside);
  ASave.WriteBool(FForcePushable);
  // of masterBody only the place is ever used
  ASave.WriteBool(Assigned(FMasterBody));
  if Assigned(FMasterBody) then
  begin
    ASave.WriteVec3(FMasterBody.WorldOrigin);
    ASave.WriteMat3(FMasterBody.WorldAxis);
  end;
end;

procedure TD3PhysicsAF.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LBody: TD3AFBody;
  LConstraint: TD3AFConstraint;
  LName: AnsiString;
  LCount: Integer;
  LIndex: Integer;
begin
  LName := '';
  if Assigned(FSelf) then
    LName := FSelf.GetName;
  // the figure of the restored map has not run a step yet: its trees are built now, as the first step would (the
  // masses that BuildTrees scales are read from the save after)
  if FChangedAF then
  begin
    BuildTrees;
    FChangedAF := False;
  end;
  TD3ContactEntitiesSave.RestoreFrom(FContacts, FContactEntities, ARestore);
  FAtRest := ARestore.ReadInt;
  FNoMoveTimeElapsed := ARestore.ReadFloat;
  FActivateTime := ARestore.ReadFloat;
  FLastTimeStep := ARestore.ReadFloat;
  FPushVelocity := ARestore.ReadVec6;
  FSaved.AtRest := ARestore.ReadInt;
  FSaved.NoMoveTime := ARestore.ReadFloat;
  FSaved.ActivateTime := ARestore.ReadFloat;
  FSaved.LastTimeStep := ARestore.ReadFloat;
  FSaved.PushVelocity := ARestore.ReadVec6;
  if ARestore.ReadInt <> FBodies.Count then
    ARestore.Error(AnsiString(Format(SSaveStructure, [string(LName)])));
  for LBody in FBodies do
    LBody.RestoreFrom(ARestore);
  if ARestore.ReadInt <> FConstraints.Count then
    ARestore.Error(AnsiString(Format(SSaveStructure, [string(LName)])));
  for LConstraint in FConstraints do
  begin
    if ARestore.ReadString <> LConstraint.Name then
      ARestore.Error(AnsiString(Format(SSaveStructure, [string(LName)])));
    LCount := ARestore.ReadInt;
    // the rows of a constraint are at most 6
    if (LCount < 0) or (LCount > 6) then
      ARestore.Error(AnsiString(Format(SSaveStructure, [string(LName)])));
    LConstraint.Multipliers.SetSize(LCount);
    for LIndex := 0 to LCount - 1 do
      LConstraint.Multipliers[LIndex] := ARestore.ReadFloat;
    LConstraint.RestoreFrom(ARestore);
  end;
  FChangedAF := ARestore.ReadBool;
  FGravity := ARestore.ReadVec3;
  FClipMask := ARestore.ReadInt;
  FLinearFriction := ARestore.ReadFloat;
  FAngularFriction := ARestore.ReadFloat;
  FContactFriction := ARestore.ReadFloat;
  FBouncyness := ARestore.ReadFloat;
  FTotalMass := ARestore.ReadFloat;
  FForceTotalMass := ARestore.ReadFloat;
  FSuspendVelocity := ARestore.ReadVec2;
  FSuspendAcceleration := ARestore.ReadVec2;
  FNoMoveTime := ARestore.ReadFloat;
  FNoMoveTranslation := ARestore.ReadFloat;
  FNoMoveRotation := ARestore.ReadFloat;
  FMinMoveTime := ARestore.ReadFloat;
  FMaxMoveTime := ARestore.ReadFloat;
  FImpulseThreshold := ARestore.ReadFloat;
  FTimeScale := ARestore.ReadFloat;
  FTimeScaleRampStart := ARestore.ReadFloat;
  FTimeScaleRampEnd := ARestore.ReadFloat;
  FJointFrictionScale := ARestore.ReadFloat;
  FJointFrictionDent := ARestore.ReadFloat;
  FJointFrictionDentStart := ARestore.ReadFloat;
  FJointFrictionDentEnd := ARestore.ReadFloat;
  FJointFrictionDentScale := ARestore.ReadFloat;
  FContactFrictionScale := ARestore.ReadFloat;
  FContactFrictionDent := ARestore.ReadFloat;
  FContactFrictionDentStart := ARestore.ReadFloat;
  FContactFrictionDentEnd := ARestore.ReadFloat;
  FContactFrictionDentScale := ARestore.ReadFloat;
  FEnableCollision := ARestore.ReadBool;
  FSelfCollision := ARestore.ReadBool;
  FComeToRest := ARestore.ReadBool;
  FLinearTime := ARestore.ReadBool;
  FNoImpact := ARestore.ReadBool;
  FWorldConstraintsLocked := ARestore.ReadBool;
  FMovedOutside := ARestore.ReadBool;
  FForcePushable := ARestore.ReadBool;
  // the constraints were read in the space they were saved in: no SetMaster
  FreeAndNil(FMasterBody);
  if ARestore.ReadBool then
  begin
    FMasterBody := TD3AFBody.Create('', nil, 0.0);
    FMasterBody.WorldOrigin := ARestore.ReadVec3;
    FMasterBody.WorldAxis := ARestore.ReadMat3;
  end;
  // the clip models where the bodies are now (ReadClipModel links them where they were saved)
  for LBody in FBodies do
    if Assigned(LBody.ClipModel) then
    begin
      if LBody.RestoreLinked then
        LinkBody(LBody, LBody.Current)
      else
        LBody.ClipModel.Unlink;
    end;
end;

{ the push }

procedure TD3PhysicsAF.AddPushVelocity(const AVelocity: TIdVec6);
var
  LBody: TD3AFBody;
  LZero: TIdVec6;
begin
  LZero.Zero;
  if AVelocity = LZero then
    Exit;
  for LBody in FBodies do
    LBody.Current^.SpatialVelocity := LBody.Current^.SpatialVelocity + AVelocity;
end;

function TD3PhysicsAF.GetClipMask: Integer;
begin
  Result := FClipMask;
end;

function TD3PhysicsAF.IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean; const AId: Integer): Boolean;
var
  LContact: TContactInfo;
begin
  for LContact in FContacts do
    if (LContact.EntityNum = AEntityNum) and ((not ACheckId) or (LContact.Id = AId)) and
      (LContact.Normal * -FGravityNormal > 0.0) then
      Exit(True);
  Result := False;
end;

function TD3PhysicsAF.IsGroundEntity(const AEntityNum: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, False, 0);
end;

function TD3PhysicsAF.IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, True, AId);
end;

procedure TD3PhysicsAF.ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
var
  LBody: TD3AFBody;
  LBodyResults: TCollisionTrace;
begin
  // only the fraction is set before the bodies, as in the original
  AResults.Fraction := 1.0;
  for LBody in FBodies do
  begin
    if not LBody.ClipModel.IsTraceModel then
      Continue;
    LBodyResults := Default(TCollisionTrace);
    if Assigned(AModel) then
      FSweep.TranslationModel(LBodyResults, LBody.WorldOrigin, LBody.WorldOrigin + ATranslation, LBody.ClipModel,
        LBody.WorldAxis, LBody.ClipMask, AModel)
    else
      FSweep.Translation(LBodyResults, LBody.WorldOrigin, LBody.WorldOrigin + ATranslation, LBody.ClipModel,
        LBody.WorldAxis, LBody.ClipMask, FSelf);
    if LBodyResults.Fraction < AResults.Fraction then
      AResults := LBodyResults;
  end;
  // the original reads the base body of a figure that always has one
  if FBodies.Count = 0 then
    Exit;
  AResults.EndPos := FBodies[0].WorldOrigin + AResults.Fraction * ATranslation;
  AResults.EndAxis := FBodies[0].WorldAxis;
end;

procedure TD3PhysicsAF.ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
  const AModel: ID3PushClipModel);
var
  LBody: TD3AFBody;
  LBodyResults: TCollisionTrace;
  LPartial: TIdRotation;
begin
  AResults.Fraction := 1.0;
  for LBody in FBodies do
  begin
    if not LBody.ClipModel.IsTraceModel then
      Continue;
    LBodyResults := Default(TCollisionTrace);
    if Assigned(AModel) then
      FSweep.RotationModel(LBodyResults, LBody.WorldOrigin, ARotation, LBody.ClipModel, LBody.WorldAxis,
        LBody.ClipMask, AModel)
    else
      FSweep.Rotation(LBodyResults, LBody.WorldOrigin, ARotation, LBody.ClipModel, LBody.WorldAxis, LBody.ClipMask,
        FSelf);
    if LBodyResults.Fraction < AResults.Fraction then
      AResults := LBodyResults;
  end;
  if FBodies.Count = 0 then
    Exit;
  // the matrix is a cache of the rotation: it needs a variable
  LPartial := ARotation * AResults.Fraction;
  AResults.EndPos := LPartial * FBodies[0].WorldOrigin;
  AResults.EndAxis := FBodies[0].WorldAxis * LPartial.ToMat3;
end;

procedure TD3PhysicsAF.SaveState;
var
  LBody: TD3AFBody;
begin
  FSaved.AtRest := FAtRest;
  FSaved.NoMoveTime := FNoMoveTimeElapsed;
  FSaved.ActivateTime := FActivateTime;
  FSaved.LastTimeStep := FLastTimeStep;
  FSaved.PushVelocity := FPushVelocity;
  for LBody in FBodies do
    LBody.Saved := LBody.Current^;
end;

procedure TD3PhysicsAF.RestoreState;
var
  LBody: TD3AFBody;
begin
  FAtRest := FSaved.AtRest;
  FNoMoveTimeElapsed := FSaved.NoMoveTime;
  FActivateTime := FSaved.ActivateTime;
  FLastTimeStep := FSaved.LastTimeStep;
  FPushVelocity := FSaved.PushVelocity;
  for LBody in FBodies do
    LBody.Current^ := LBody.Saved;
  // the clip models are not linked again: they stay where the push put them, as in the original
  EvaluateContacts;
end;

procedure TD3PhysicsAF.PushEvaluateContacts;
begin
  EvaluateContacts;
end;

function TD3PhysicsAF.IsActorPhysics: Boolean;
begin
  Result := False;
end;

procedure TD3PhysicsAF.SetPushed(const ADeltaTime: Integer);
var
  LBody: TD3AFBody;
  LRotation: TIdRotation;
begin
  if FBodies.Count = 0 then
    Exit;
  LBody := FBodies[0];
  LRotation := TIdRotationConversions.MatToRotation(LBody.Saved.WorldAxis.Transpose * LBody.Current^.WorldAxis);

  // velocity with which the af is pushed
  FPushVelocity.SetSubVec3(0, FPushVelocity.GetSubVec3(0) +
    (LBody.Current^.WorldOrigin - LBody.Saved.WorldOrigin) / (ADeltaTime * D3_MS2SEC));
  FPushVelocity.SetSubVec3(1, FPushVelocity.GetSubVec3(1) +
    LRotation.Vector * -(LRotation.Angle * ID_DEG2RAD) / (ADeltaTime * D3_MS2SEC));
end;

function TD3PhysicsAF.GetPushedLinearVelocity: TIdVec3;
begin
  Result := FPushVelocity.GetSubVec3(0);
end;

function TD3PhysicsAF.GetPushedAngularVelocity: TIdVec3;
begin
  Result := FPushVelocity.GetSubVec3(1);
end;

function TD3PhysicsAF.GetActivateTime: Single;
begin
  Result := FActivateTime;
end;

function TD3PhysicsAF.GetNoMoveTime: Single;
begin
  Result := FNoMoveTimeElapsed;
end;

function TD3PhysicsAF.GetLastTimeStep: Single;
begin
  Result := FLastTimeStep;
end;

end.
