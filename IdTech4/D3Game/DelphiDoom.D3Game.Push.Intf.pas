{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the geometric push asks of the game  }
{  (contract)                                                                  }
{                                                                              }
{  The PUSHFL_ flags of game\physics\Push.h and the parts of idEntity,         }
{  idPhysics, idClipModel and idClip that idPush uses, as interfaces. Written  }
{  for this repository; licensed under the GNU General Public License,         }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Push.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.ClipModel;

const
  /// <summary>PUSHFL_ONLYMOVEABLE: only push moveable entities</summary>
  D3_PUSHFL_ONLYMOVEABLE = 1;
  /// <summary>PUSHFL_NOGROUNDENTITIES: don't push entities the clip model rests upon</summary>
  D3_PUSHFL_NOGROUNDENTITIES = 2;
  /// <summary>PUSHFL_CLIP: also clip against all non-moveable entities</summary>
  D3_PUSHFL_CLIP = 4;
  /// <summary>PUSHFL_CRUSH: kill blocking entities</summary>
  D3_PUSHFL_CRUSH = 8;
  /// <summary>PUSHFL_APPLYIMPULSE: apply impulse to pushed entities</summary>
  D3_PUSHFL_APPLYIMPULSE = 16;

type
  /// <summary>The clip model of the pusher (<c>pusher->GetPhysics()->GetClipModel()</c>)</summary>
  ID3PushClipModel = interface
    ['{5D1E7A93-2C48-4B6F-9E03-A7B1D4C8E219}']
    /// <summary>idClipModel::GetBounds</summary>
    function GetBounds: TGeoBounds;
    /// <summary>idClipModel::GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idClipModel::GetAxis</summary>
    function GetAxis: TIdMat3;
    /// <summary>idClipModel::IsEnabled</summary>
    function IsEnabled: Boolean;
    /// <summary>idClipModel::Enable</summary>
    procedure Enable;
    /// <summary>idClipModel::Disable</summary>
    procedure Disable;
    /// <summary>idClipModel::Link( gameLocal.clip, its entity, its id, origin, axis )</summary>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>idClipModel::SetPosition (no link)</summary>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary><c>GetEntity()->entityNumber</c></summary>
    function GetEntityNumber: Integer;
    /// <summary>idClipModel::GetId</summary>
    function GetId: Integer;
    /// <summary>The clip model of the game (for the traces against it); nil for a fake</summary>
    function GetClipModel: TD3ClipModel;
  end;

  /// <summary>The physics of an entity as idPush moves it (idPhysics)</summary>
  // stile-ok: S05 le interfacce piccole della spinta stanno insieme nella unit Intf
  ID3PushBody = interface
    ['{5D1E7A93-2C48-4B6F-9E03-A7B1D4C8E21A}']
    /// <summary>idPhysics::IsPushable</summary>
    function IsPushable: Boolean;
    /// <summary>idPhysics::GetClipMask</summary>
    function GetClipMask: Integer;
    /// <summary>idPhysics::GetContents</summary>
    function GetContents: Integer;
    /// <summary>idPhysics::IsGroundEntity</summary>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <summary>idPhysics::IsGroundClipModel</summary>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <summary>idPhysics::GetMass</summary>
    function GetMass: Single;
    /// <summary>idPhysics::GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idPhysics::GetAxis</summary>
    function GetAxis: TIdMat3;
    /// <summary>idPhysics::SetOrigin</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>idPhysics::SetAxis</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>idPhysics::Translate</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>idPhysics::Rotate</summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>
    ///   idPhysics::ClipTranslation: against the clip model of the pusher only, or against everything else (nil)
    /// </summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics::ClipRotation, as ClipTranslation</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics::RestoreState</summary>
    procedure RestoreState;
    /// <summary>idPhysics::EvaluateContacts</summary>
    procedure EvaluateContacts;
    /// <summary>idPhysics::DisableClip</summary>
    procedure DisableClip;
    /// <summary>idPhysics::EnableClip</summary>
    procedure EnableClip;
    /// <summary><c>IsType( idPhysics_Actor::Type )</c></summary>
    function IsActorPhysics: Boolean;
    /// <summary>idPhysics::SetPushed: the entity was pushed for that many ms (idEntity::RunPhysics)</summary>
    procedure SetPushed(const ADeltaTime: Integer);
  end;

  /// <summary>idPhysics::SaveState and RestoreState of the parts of a team (idEntity::RunPhysics)</summary>
  // stile-ok: S05 le interfacce piccole della spinta stanno insieme nella unit Intf
  ID3PhysicsState = interface
    ['{5D1E7A93-2C48-4B6F-9E03-A7B1D4C8E21D}']
    /// <summary>idPhysics::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics::RestoreState: back to the saved state, the clip model linked there</summary>
    procedure RestoreState;
  end;

  /// <summary>idPhysics::GetBlockingEntity of a physics that pushes (idPhysics_Parametric)</summary>
  // stile-ok: S05 le interfacce piccole della spinta stanno insieme nella unit Intf
  ID3PushBlocking = interface
    ['{5D1E7A93-2C48-4B6F-9E03-A7B1D4C8E21C}']
    /// <summary>The number of the entity that blocked the last evaluation, -1 if it was not blocked</summary>
    function GetBlockingEntityNumber: Integer;
  end;

  /// <summary>
  ///   <c>gameLocal.push.ClipPush( results, self, flags, oldOrigin, oldAxis, newOrigin, newAxis )</c> asked by a physics
  ///   that pushes (the pusher is the entity of the physics); the total mass pushed
  /// </summary>
  TD3ClipPushFunc = reference to function(var AResults: TCollisionTrace; const AFlags: Integer;
    const AOldOrigin: TIdVec3; const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single;

  /// <summary>
  ///   <c>gameLocal.push.ClipTranslationalPush( results, self, flags, newOrigin, translation )</c> asked by a physics
  ///   that pushes when it moves (idPhysics_Player::SlideMove)
  /// </summary>
  TD3ClipTranslationalPushFunc = reference to function(var AResults: TCollisionTrace; const AFlags: Integer;
    const ANewOrigin, ATranslation: TIdVec3): Single;

  /// <summary>
  ///   The game as idPush sees it. The entities are objects of the game (an <c>idEntity</c> each); the world answers
  ///   their type, their physics and what happens to the ones that block.
  /// </summary>
  // stile-ok: S05 le interfacce piccole della spinta stanno insieme nella unit Intf
  ID3PushWorld = interface
    ['{5D1E7A93-2C48-4B6F-9E03-A7B1D4C8E21B}']
    /// <summary>gameLocal.clip.EntitiesTouchingBounds( bounds, -1, list, MAX_GENTITIES )</summary>
    function EntitiesTouchingBounds(const ABounds: TGeoBounds): TArray<TObject>;
    /// <summary>GetPhysics() of the entity</summary>
    function GetBody(const AEntity: TObject): ID3PushBody;
    /// <summary>entityNumber</summary>
    function GetEntityNumber(const AEntity: TObject): Integer;
    /// <summary><c>IsType( idActor::Type )</c> (the player is one)</summary>
    function IsActor(const AEntity: TObject): Boolean;
    /// <summary>An idPlayer in noclip mode</summary>
    function IsNoclipPlayer(const AEntity: TObject): Boolean;
    /// <summary><c>IsType( idMoveable::Type )</c></summary>
    function IsMoveable(const AEntity: TObject): Boolean;
    /// <summary><c>IsType( idProjectile::Type )</c></summary>
    function IsProjectile(const AEntity: TObject): Boolean;
    /// <summary>An idAFEntity_Base with the key <c>gib</c> whose figure is active</summary>
    function IsActiveGibbingFigure(const AEntity: TObject): Boolean;
    /// <summary>An idMoveableItem with the key <c>gib</c></summary>
    function IsGibbingMoveableItem(const AEntity: TObject): Boolean;
    /// <summary><c>ProcessEvent( &amp;EV_Explode )</c></summary>
    procedure Explode(const AEntity: TObject);
    /// <summary><c>ProcessEvent( &amp;EV_Gib, "damage_Gib" )</c></summary>
    procedure Gib(const AEntity: TObject);
    /// <summary>
    ///   <c>Damage( pusher, pusher, vec3_origin, "damage_crush", 1.0f, CLIPMODEL_ID_TO_JOINT_HANDLE( id ) )</c>
    /// </summary>
    procedure Crush(const AEntity, APusher: TObject; const AClipModelId: Integer);
    /// <summary>idEntity::ApplyImpulse( pusher entity, clip model id, point, impulse )</summary>
    procedure ApplyImpulse(const AEntity, APusher: TObject; const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>idActor::GetDeltaViewAngles</summary>
    function GetDeltaViewAngles(const AEntity: TObject): TIdAngles;
    /// <summary>idActor::SetDeltaViewAngles</summary>
    procedure SetDeltaViewAngles(const AEntity: TObject; const AAngles: TIdAngles);
    /// <summary>
    ///   gameLocal.clip.Translation( results, start, end, model, axis, mask, NULL ) with the clip model of the pusher
    /// </summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
      const AStart, AEnd: TIdVec3; const AAxis: TIdMat3; const AContentMask: Integer);
    /// <summary>gameLocal.clip.Rotation( results, start, rotation, model, axis, mask, NULL )</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel; const AStart: TIdVec3;
      const ARotation: TIdRotation; const AAxis: TIdMat3; const AContentMask: Integer);
    /// <summary>gameLocal.Error (it does not come back)</summary>
    procedure Error(const AText: AnsiString);
  end;

  /// <summary>The entity that pushes, its physics and the clip model of its physics</summary>
  // stile-ok: S05 le interfacce piccole della spinta stanno insieme nella unit Intf
  TD3Pusher = record
    /// <summary>The entity (<c>pusher</c>)</summary>
    Entity: TObject;
    /// <summary><c>pusher->GetPhysics()</c></summary>
    Body: ID3PushBody;
    /// <summary><c>pusher->GetPhysics()->GetClipModel()</c></summary>
    Model: ID3PushClipModel;
  end;

implementation

end.
