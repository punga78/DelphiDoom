{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the senses of the AIs (contract)          }
{                                                                              }
{  What the sight of Doom 3 (idActor::CanSee, CheckFOV; idAI::ReactionTo,      }
{  Event_FindEnemy, Event_FindEnemyAI, UpdateEnemyPosition) asks of the game   }
{  and of the one who looks. Written for the repository.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AI.Sight.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Missile.Intf;

const
  /// <summary>attackReaction of idAI::ReactionTo: ignore</summary>
  D3_ATTACK_IGNORE = 0;
  /// <summary>attackReaction: fight back when damaged</summary>
  D3_ATTACK_ON_DAMAGE = 1;
  /// <summary>attackReaction: fight when activated</summary>
  D3_ATTACK_ON_ACTIVATE = 2;
  /// <summary>attackReaction: fight on sight</summary>
  D3_ATTACK_ON_SIGHT = 4;
  /// <summary>AI_HEARING_RANGE of AI.h</summary>
  D3_AI_HEARING_RANGE: Single = 2048.0;

type
  /// <summary>What an AI sees of another entity</summary>
  TD3SightActor = record
    /// <summary>The entity; nil for none</summary>
    Entity: TObject;
    /// <summary>An idActor: the player is one in the original</summary>
    IsActor: Boolean;
    /// <summary>An idPlayer</summary>
    IsPlayer: Boolean;
    /// <summary>fl.hidden</summary>
    Hidden: Boolean;
    /// <summary>fl.isDormant</summary>
    Dormant: Boolean;
    /// <summary>health</summary>
    Health: Integer;
    /// <summary>idActor::team</summary>
    Team: Integer;
    /// <summary>idActor::rank</summary>
    Rank: Integer;
    /// <summary>idPlayer::noclip</summary>
    NoClip: Boolean;
    /// <summary>fl.notarget</summary>
    NoTarget: Boolean;
    /// <summary>GetPhysics()->GetOrigin()</summary>
    Origin: TIdVec3;
    /// <summary>idActor::GetEyePosition; the origin for an entity that is not an actor</summary>
    EyePosition: TIdVec3;
    /// <summary>idActor::EyeOffset</summary>
    EyeOffset: TIdVec3;
  end;

  /// <summary>The one who looks: where its eyes are and what it faces</summary>
  // stile-ok: S05 i due record e il mondo dei sensi sono un solo contratto
  TD3SightEye = record
    /// <summary>The entity that looks (it does not block its own traces)</summary>
    Entity: TObject;
    /// <summary>GetPhysics()->GetOrigin()</summary>
    Origin: TIdVec3;
    /// <summary>idActor::GetEyePosition</summary>
    EyePosition: TIdVec3;
    /// <summary>viewAxis[ 0 ]</summary>
    Forward: TIdVec3;
    /// <summary>GetPhysics()->GetGravityNormal()</summary>
    GravityNormal: TIdVec3;
    /// <summary>idActor::fovDot</summary>
    FovDot: Single;
    /// <summary>idActor::team</summary>
    Team: Integer;
    /// <summary>idActor::rank</summary>
    Rank: Integer;
  end;

  /// <summary>The game as the senses of the AIs see it</summary>
  // stile-ok: S05 i due record e il mondo dei sensi sono un solo contratto
  ID3SightWorld = interface
    ['{6E2B9D14-A7C3-4F58-B0E1-93D4C5A8F217}']
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>gameLocal.clip.TracePoint, with the entity of gameLocal.GetTraceEntity</summary>
    function TracePoint(const AStart, AEnd: TIdVec3; const AContentMask: Integer;
      const APassEntity: TObject): TD3ShotTrace;
    /// <summary>What can be seen of that entity; a nil entity is not an actor</summary>
    function Describe(const AEntity: TObject): TD3SightActor;
    /// <summary>gameLocal.entities[ 0 .. numClients - 1 ], nil where there is none</summary>
    function GetClients: TArray<TObject>;
    /// <summary>gameLocal.activeEntities, in their order</summary>
    function GetActiveEntities: TArray<TObject>;
    /// <summary>gameLocal.InPlayerPVS( entity )</summary>
    function InPlayerPVS(const AEntity: TObject): Boolean;
    /// <summary>The areas of the second entity are in the PVS of the areas of the first</summary>
    function InPVSOf(const AFrom, ATo: TObject): Boolean;
    /// <summary>idEntity::GetFloorPos</summary>
    function GetFloorPos(const AEntity: TObject; const AMaxDistance: Single; out AFloorPos: TIdVec3): Boolean;
    /// <summary>idActor::OnLadder</summary>
    function OnLadder(const AEntity: TObject): Boolean;
    /// <summary>idEntityPtr::operator=: a reference that dies with the entity; 0 for nil</summary>
    function TrackEntity(const AEntity: TObject): Integer;
    /// <summary>idEntityPtr::GetEntity: nil for 0 or for an entity that is gone</summary>
    function ResolveEntity(const AReference: Integer): TObject;
    /// <summary>gameLocal.AlertAI( entity ): the actor is heard until the next frame</summary>
    procedure AlertAI(const AEntity: TObject);
    /// <summary>gameLocal.GetAlertEntity: the actor heard in this frame, nil if none</summary>
    function GetAlertEntity: TObject;
  end;

implementation

end.
