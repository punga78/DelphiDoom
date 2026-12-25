{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics an entity asks of its body    }
{                                                                              }
{  The small part of game\physics\Physics.h that the entity classes of this    }
{  phase use (position, bounds, time, evaluation and the end of a motion).     }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Physics.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>idEntity::GetMasterPosition: false (and the identity) for an entity that is not bound</summary>
  TD3MasterPositionFunc = reference to function(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;

  /// <summary>
  ///   What a physics object asks of the game and of its entity: the time, the think flags and the position of the
  ///   master the entity is bound to (<c>self->GetMasterPosition</c>). <c>GetMasterPosition</c> may be nil: no master.
  ///   <c>ClipPush</c> (gameLocal.push for the entity) may be nil: a pusher pushes nothing and is never blocked.
  /// </summary>
  TD3PhysicsHost = record
    /// <summary>gameLocal.time</summary>
    GetTime: TFunc<Integer>;
    /// <summary>self->BecomeActive( flags )</summary>
    BecomeActive: TProc<Integer>;
    /// <summary>self->BecomeInactive( flags )</summary>
    BecomeInactive: TProc<Integer>;
    GetMasterPosition: TD3MasterPositionFunc;
    /// <summary><c>gameLocal.push.ClipPush</c> with the entity as the pusher</summary>
    ClipPush: TD3ClipPushFunc;
    /// <summary><c>gameLocal.push.ClipTranslationalPush</c> with the entity as the pusher (may be nil)</summary>
    ClipTranslationalPush: TD3ClipTranslationalPushFunc;
  end;

  /// <summary>idPhysics::HasGroundContacts, for a physics that looks for them</summary>
  // stile-ok: S05 le interfacce piccole della fisica stanno insieme nella unit Intf
  ID3GroundContacts = interface
    ['{4C9B2E71-3A8D-4F15-B6E0-91D7A52C4E08}']
    /// <summary>The body touched something under itself at its last evaluation</summary>
    function HasGroundContacts: Boolean;
  end;

  /// <summary>idPhysics::GetLinearVelocity, for a physics that moves by itself</summary>
  // stile-ok: S05 le interfacce piccole della fisica stanno insieme nella unit Intf
  ID3LinearVelocity = interface
    ['{8E3A6D17-5C42-4F9B-A1D8-37B0C2E94F65}']
    /// <summary>The velocity of the body at its last evaluation</summary>
    function GetLinearVelocity: TIdVec3;
  end;

  /// <summary>
  ///   idPhysics::SetLinearVelocity, GetAngularVelocity and SetAngularVelocity of a body of the physics (the id of its
  ///   clip model), as idForce_Field::Evaluate uses them. A physics without rotation (idPhysics_Actor) answers zero
  ///   and ignores the angular velocity, as idPhysics_Base.
  /// </summary>
  // stile-ok: S05 le interfacce piccole della fisica stanno insieme nella unit Intf
  ID3BodyVelocity = interface
    ['{4B7E2C91-0D3A-4E58-9F16-C2A85D07B3E4}']
    /// <summary>idPhysics::SetLinearVelocity( velocity, id )</summary>
    procedure SetBodyLinearVelocity(const AVelocity: TIdVec3; const AId: Integer);
    /// <summary>idPhysics::GetAngularVelocity( id )</summary>
    function GetBodyAngularVelocity(const AId: Integer): TIdVec3;
    /// <summary>idPhysics::SetAngularVelocity( velocity, id )</summary>
    procedure SetBodyAngularVelocity(const AVelocity: TIdVec3; const AId: Integer);
  end;

  /// <summary>
  ///   idPhysics reduced to what <c>idEntity::RunPhysics</c> and the movers use. There is no clipping, no team, no
  ///   pushing and no angle in this phase: <c>Evaluate</c> says if the body moved.
  /// </summary>
  // stile-ok: S05 il record e le interfacce della fisica stanno insieme nella unit Intf
  ID3Physics = interface
    ['{91D4E6B2-0A37-4C85-8F1D-6B3C2E9A57F0}']
    /// <summary>idPhysics::GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idPhysics::SetOrigin</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>The corners of the absolute bounds; both are the origin for a body that has no size</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The upper corner of the absolute bounds</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>idPhysics::Evaluate: false if the body did not move</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>idPhysics::UpdateTime</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>idPhysics::GetTime</summary>
    function GetTime: Integer;
    /// <summary>The end of the linear motion in ms of game time, 0 if there is none</summary>
    function GetLinearEndTime: Integer;
    /// <summary>The end of the angular motion in ms of game time, 0 if there is none</summary>
    function GetAngularEndTime: Integer;
    /// <summary>idPhysics::IsAtRest</summary>
    function IsAtRest: Boolean;
    /// <summary>idPhysics::GetAxis</summary>
    function GetAxis: TIdMat3;
    /// <summary>idPhysics::SetAxis: relinks the clip model</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>
    ///   idPhysics::SetClipModel: the physics owns the model and links it at its origin and axis. A game with no clip
    ///   gives the model back to nobody: the model is freed.
    /// </summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>
    ///   idPhysics::GetClipModel: nil if there is none (the original gives the default clip model; a caller checks
    ///   <c>GetNumClipModels</c> first, as <c>idClip::GetTraceClipModels</c> does)
    /// </summary>
    function GetClipModel: TD3ClipModel;
    /// <summary>idPhysics::GetNumClipModels</summary>
    function GetNumClipModels: Integer;
    /// <summary>idPhysics::SetContents</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>idPhysics::GetContents</summary>
    function GetContents: Integer;
    /// <summary>idPhysics::DisableClip</summary>
    procedure DisableClip;
    /// <summary>idPhysics::EnableClip</summary>
    procedure EnableClip;
    /// <summary>idPhysics::UnlinkClip</summary>
    procedure UnlinkClip;
    /// <summary>idPhysics::LinkClip</summary>
    procedure LinkClip;
    /// <summary>idPhysics::ClipContents: the contents of the clip model of the physics in a clip model (nil: in the world)</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>idPhysics::Activate (the parametric physics wakes up and thinks; the static one does nothing)</summary>
    procedure Activate;
    /// <summary>
    ///   idPhysics::SetMaster: the body follows (or stops following) the position of the master of its entity; the
    ///   position comes from the host's <c>GetMasterPosition</c>. The master itself is the entity's business.
    /// </summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>
    ///   <c>IsType( idPhysics_Parametric::Type )</c>: <c>idEntity::BecomeActive</c> and
    ///   <c>idGameLocal::SortActiveEntityList</c> put such an entity before the others
    /// </summary>
    function IsParametric: Boolean;
  end;

implementation

end.
