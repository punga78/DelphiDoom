{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the shots (contract)                      }
{                                                                              }
{  What the attacks of Doom 3 (idAI::LaunchProjectile, GetAimDir,              }
{  PredictTrajectory, Event_LaunchMissile; idWeapon::Event_LaunchProjectiles)  }
{  ask of the game, of the one who shoots and of the projectile. Written for   }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Missile.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict;

type
  /// <summary>
  ///   What <c>gameLocal.clip.Translation</c> gives a shot: the fraction, the end position and
  ///   <c>gameLocal.GetTraceEntity( trace )</c> (the master of the entity hit, or the entity; nil for nothing)
  /// </summary>
  TD3ShotTrace = record
    Fraction: Single;
    EndPos: TIdVec3;
    Entity: TObject;
  end;

  /// <summary>
  ///   An entity aimed at: <c>IsActor</c> with the two points of idActor::GetAIAimTargets (from the origin of the
  ///   entity: the head and the chest), else the centre of its absolute bounds; the absolute bounds for
  ///   PredictTrajectory. <c>Origin</c>, <c>EyeOffset</c> and <c>BoundsCenter</c> give the two points from another
  ///   position (the last one where the enemy was seen); the player has its two points at the centre of its box.
  /// </summary>
  // stile-ok: S05 il record della traccia, il bersaglio e i tre contratti dei colpi sono un solo contratto
  TD3AimTarget = record
    Entity: TObject;
    IsActor: Boolean;
    IsPlayer: Boolean;
    HeadPos: TIdVec3;
    ChestPos: TIdVec3;
    AbsBounds: TGeoBounds;
    Origin: TIdVec3;
    EyeOffset: TIdVec3;
    BoundsCenter: TIdVec3;
  end;

  /// <summary>The enemy of the one who shoots (nil for none) and the last position where it was seen</summary>
  TD3EnemySightFunc = reference to function(out ALastVisiblePos: TIdVec3): TObject;

  /// <summary>An idProjectile as the one who launches it sees it</summary>
  ID3MissileProjectile = interface
    ['{5B8E2D41-7C93-4A06-B1F5-3E9A0C7D2486}']
    /// <summary>The projectile entity (nil if it is gone)</summary>
    function GetEntity: TObject;
    /// <summary>idProjectile::Create</summary>
    procedure CreateAt(const AOwner: TObject; const AStart, ADir: TIdVec3);
    /// <summary>idProjectile::Launch</summary>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire, ALaunchPower,
      ADamagePower: Single);
    /// <summary><c>GetPhysics()->GetClipModel()</c>, opaque (nil: none), for the translations of the world</summary>
    function GetClipModel: TObject;
    /// <summary><c>GetPhysics()->GetBounds()</c> (the bounds of the clip model, empty without one)</summary>
    function GetBounds: TGeoBounds;
    /// <summary><c>GetPhysics()->GetClipModel()->GetAxis()</c></summary>
    function GetClipModelAxis: TIdMat3;
    /// <summary><c>GetPhysics()->GetAxis()</c></summary>
    function GetAxis: TIdMat3;
    /// <summary><c>delete projectile</c>: the entity goes now</summary>
    procedure Delete;
    /// <summary><c>PostEventMS( &amp;EV_Remove, 0 )</c></summary>
    procedure PostRemove;
  end;

  /// <summary>What a shot asks of the game</summary>
  ID3ShotWorld = interface
    ['{C4A71E93-0D2B-4F68-9E35-81B6D7F2A0C9}']
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>gameLocal.random.RandomFloat</summary>
    function RandomFloat: Single;
    /// <summary>gameLocal.random.CRandomFloat</summary>
    function CRandomFloat: Single;
    /// <summary>
    ///   gameLocal.SpawnEntityDef of the entityDef of that name; an error of the game if it does not spawn
    ///   (<c>Could not spawn entityDef</c>) or if it is not an idProjectile
    /// </summary>
    function SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
    /// <summary>The entityDef of that name (<c>gameLocal.FindEntityDefDict</c>); nil if there is none</summary>
    function FindEntityDefDict(const ADefName: AnsiString): TIdDict;
    /// <summary>
    ///   gameLocal.clip.Translation of the model (nil: a point) with that axis, then gameLocal.GetTraceEntity
    /// </summary>
    function Translation(const AStart, AEnd: TIdVec3; const AModel: TObject; const AAxis: TIdMat3;
      const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
    /// <summary>
    ///   <c>new idClipModel( idTraceModel( bounds ) )</c>: a box model, owned by the caller (it frees it with
    ///   <c>Free</c>)
    /// </summary>
    function CreateBoxModel(const ABounds: TGeoBounds): TObject;
    /// <summary>The entity as an aim (idActor::GetAIAimTargets for an actor)</summary>
    function DescribeTarget(const AEntity: TObject): TD3AimTarget;
    /// <summary>gameLocal.Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>gameLocal.Error: raises</summary>
    procedure Error(const AText: AnsiString);
  end;

  /// <summary>The monster that shoots (the members of idAI that LaunchProjectile reads)</summary>
  ID3MissileShooter = interface
    ['{E19D6B05-3F47-4C2A-A8D0-6B5C92E1F734}']
    /// <summary>The entity (the owner of the projectile and the entity the traces pass)</summary>
    function GetEntity: TObject;
    /// <summary>entityNumber</summary>
    function GetEntityNumber: Integer;
    /// <summary>name</summary>
    function GetName: AnsiString;
    /// <summary>GetEntityDefName</summary>
    function GetEntityDefName: AnsiString;
    /// <summary>spawnArgs</summary>
    function GetSpawnArgs: TIdDict;
    /// <summary>physicsObj.GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>physicsObj.GetBounds</summary>
    function GetBounds: TGeoBounds;
    /// <summary>physicsObj.GetAbsBounds</summary>
    function GetAbsBounds: TGeoBounds;
    /// <summary>physicsObj.GetGravityNormal</summary>
    function GetGravityNormal: TIdVec3;
    /// <summary>physicsObj.GetGravityAxis</summary>
    function GetGravityAxis: TIdMat3;
    /// <summary>viewAxis</summary>
    function GetViewAxis: TIdMat3;
    /// <summary>current_yaw</summary>
    function GetCurrentYaw: Single;
    /// <summary>
    ///   animator.GetJointHandle and GetJointWorldTransform at gameLocal.time; false for no such joint
    /// </summary>
    function GetJointWorldTransform(const AJointName: AnsiString; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
    /// <summary>
    ///   The muzzle flash of idAI::TriggerWeaponEffects: <c>SHADERPARM_TIMEOFFSET</c> and
    ///   <c>SHADERPARM_DIVERSITY</c> (the light of the flash is not ported)
    /// </summary>
    procedure SetMuzzleFlashParms(const ATimeOffset, ADiversity: Single);
    /// <summary>The projectile bound to the shooter (<c>Bind( this, true )</c>; <c>BindToJoint</c> with a name)</summary>
    procedure BindProjectile(const AProjectile: TObject; const AJointName: AnsiString);
  end;

implementation

end.
