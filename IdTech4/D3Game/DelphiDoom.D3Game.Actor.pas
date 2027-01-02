{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idActor: spawn, script and animations    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.h, Actor.cpp (idActor: Spawn,      }
{  FinishSetup, SetupBody, SetupHead, Attach, Hide, Show, CheckBlink, the    }
{  script object with its thread, the destructor, LoadAF, StartRagdoll,       }
{  StopRagdoll, RemoveAttachments, Damage, SetState, the figure in            }
{  GetPhysicsToVisualTransform, UpdateAnimationControllers, Gib). The joints  }
{  copied to the head, the IK and the vision are not ported; the damage       }
{  groups are in Actor.DamageGroups, the pain in Actor.Pain, DropItems in      }
{  DeathDrops, the gibs in AFEntity.Gibbable and DropAFs in AFEntity.Base.    }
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
unit DelphiDoom.D3Game.Actor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.AFEntity.Gibbable, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.Actor.Anims, DelphiDoom.D3Game.Actor.Script,
  DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.AF, DelphiDoom.D3Game.DamageEffect.Intf, DelphiDoom.D3Game.Actor.Pain,
  DelphiDoom.D3Game.Actor.DamageGroups, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idActor: an animated creature. It has the state that <c>Spawn</c> reads from its arguments, spawns its head
  ///   (<c>def_head</c>) and its attachments (<c>def_attach</c>) and binds them to its joints, hides and shows what is
  ///   bound to it. With a script object it has the thread of the script and the three animation states, which
  ///   <c>idAI::Think</c> (or whoever owns the mind) runs. A script error stops the scripts of that actor with a
  ///   warning, where the original drops the map.
  /// </summary>
  TD3Actor = class(TD3AFEntityGibbable)
  strict private
    FRank: Integer;
    FTeam: Integer;
    FModelOffset: TIdVec3;
    FViewAxis: TIdMat3;
    FDeltaViewAngles: TIdAngles;
    FUseCombatBounds: Boolean;
    FFovDot: Single;
    FPainDelay: Integer;
    FPainThreshold: Integer;
    FFinalBoss: Boolean;
    FVisualFollowsView: Boolean;
    FHead: TD3EntityPtr;
    FAttachments: TArray<TD3EntityPtr>;
    FAnims: TD3ActorAnims;
    FScript: TD3ActorScript;
    FScriptFailed: Boolean;
    FBlinkAnim: Integer;
    FBlinkTime: Integer;
    FBlinkMinimum: Integer;
    FBlinkMaximum: Integer;
    FPainTime: Integer;
    FPain: TD3ActorPain;
    FDamageGroups: TD3ActorDamageGroups;
    function AnimSource: TD3ActorAnimSource;
    procedure ConstructScript;
    procedure SetupBody;
    function HasScriptFunction(const AName: AnsiString): Boolean;
    procedure MissingFunction(const AName: AnsiString);
    procedure FailScript(const AText: string);
    procedure DeconstructScript;
    function NextBlinkTime: Integer;
    procedure SpawnActor;
    procedure ReadSpawnState;
    procedure CheckSoundJoint;
    procedure SpawnAttachments;
    procedure SpawnAttachment(const AClassName: AnsiString);
    procedure Attach(const AEntity: TD3Entity);
    procedure SetupDamageGroups;
    procedure NoteZoneDamage(const ALocation, ABefore, AAfter: Integer);
    procedure SetupHead;
    procedure SetupHeadAnimations;
    function CurrentTime: Integer;
    procedure Warn(const AText: string);
    procedure FinishSetup;
    procedure ShowBound(const AShow: Boolean);
  protected
    /// <summary>idActor::team; idAI reads it again with another default</summary>
    procedure SetTeam(const ATeam: Integer);
    /// <summary>idActor::rank; idAI reads it again</summary>
    procedure SetRank(const ARank: Integer);
    /// <summary>
    ///   idActor::GetPhysicsToVisualTransform once <c>VisualFollowsView</c> is set: the model looks where the actor
    ///   looks
    /// </summary>
    function GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean; override;
    /// <summary>Set by the class that gives the actor a physics whose axis does not turn</summary>
    property VisualFollowsView: Boolean read FVisualFollowsView write FVisualFollowsView;
    /// <summary>The view axis of an upright actor facing that yaw, in degrees</summary>
    procedure SetViewYaw(const AYaw: Single);
    /// <summary>The view axis of those angles: an actor that flies leans with its whole body</summary>
    procedure SetViewAngles(const AAngles: TIdAngles);
    /// <summary>
    ///   idActor::Teleport: a clip epsilon above the point, still, looking along the angles (the axis of the physics
    ///   stays); what is there is telefragged unless the actor is hidden
    /// </summary>
    procedure Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity); override;
    /// <summary>idActor::UpdateScript: the state function of the script</summary>
    procedure UpdateScript;
    /// <summary>idActor::UpdateAnimState: the functions of the animation states</summary>
    procedure UpdateAnimState;
    /// <summary>idActor::CheckBlink</summary>
    procedure CheckBlink;
    /// <summary><c>blink_time = 0</c>: the next CheckBlink blinks (idAI::Pain forces a blink)</summary>
    procedure ForceBlink;
    /// <summary>
    ///   idActor::LoadAF: the figure of the <c>ragdoll</c> key, loaded and not started; false without the key or when
    ///   it does not load (a warning, not an error)
    /// </summary>
    function LoadAF: Boolean; override;
    /// <summary>idActor::UpdateAnimationControllers: the pose of the figure, or no pose of a figure</summary>
    function UpdateAnimationControllers: Boolean; override;
    /// <summary>
    ///   idActor::SetState( GetScriptFunction( name ) ): the thread calls that function of the object now. Without
    ///   the function the scripts of the actor stop (the original: an error of the thread).
    /// </summary>
    procedure SetState(const AName: AnsiString);
    /// <summary>
    ///   idThread::CurrentThread()->DoneProcessing() for an event of the script of the actor: its thread stops after
    ///   the running event
    /// </summary>
    procedure ScriptDoneProcessing;
  public
    /// <summary>idActor::Gib: idAFEntity_Gibbable::Gib once, then the head is hidden and the voice stops</summary>
    procedure Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString); override;
  protected
    /// <summary>The entity with its joints and the default surface type of idActor, flesh</summary>
    function DamageEffectTarget: TD3DamageEffectTarget; override;
  public
    /// <summary>IsType( idActor::Type )</summary>
    function IsActor: Boolean; override;
    /// <summary>An actor with idle animation states and no script</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AAnimation: ID3Animation);
    /// <summary>idActor::Spawn (the classes above it have run)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idActor::~idActor: the head and the attachments are removed, also the ones that are not bound</summary>
    destructor Destroy; override;
    /// <summary>The head of <c>def_head</c>; nil if there is none or it is gone</summary>
    function GetHead: TD3AFAttachment;
    /// <summary>idActor::SetAnimState: an error if the object has no such function or the channel is unknown</summary>
    procedure SetAnimState(const AChannel: Integer; const AName: AnsiString; const ABlendFrames: Integer);
    /// <summary><c>setState</c> (which stops the thread) and <c>setNextState</c>: an error for a missing one</summary>
    procedure SetNextState(const AName: AnsiString; const AStop: Boolean);
    /// <summary>The thread that runs an event handler, for the return values; may be nil</summary>
    function ScriptThreads: ID3ScriptThreads;
    /// <summary>The state function of the script; empty before the first one</summary>
    function ScriptState: AnsiString;
    /// <summary>An error of the game if the channel is not head, torso or legs</summary>
    procedure CheckAnimGroup(const AChannel: Integer);
    /// <summary>gameLocal.Error for the events of the actor</summary>
    procedure ScriptError(const AText: AnsiString);
    /// <summary>idActor::Event_EnableEyeFocus: draws the time of the next blink</summary>
    procedure EnableEyeFocus;
    /// <summary>idActor::Event_DisableEyeFocus: the eyelids are cleared</summary>
    procedure DisableEyeFocus;
    /// <summary>idActor::Event_PreventPain</summary>
    procedure PreventPain(const ASeconds: Single);
    /// <summary>
    ///   idActor::StartRagdoll: the figure of the <c>ragdoll</c> key starts from the current pose, with the slow
    ///   motion and the frictions of the <c>ragdoll_*</c> keys; false without a loaded figure, true if it already runs
    /// </summary>
    function StartRagdoll: Boolean;
    /// <summary>idActor::StopRagdoll</summary>
    procedure StopRagdoll;
    /// <summary>idActor::RemoveAttachments: the attached entities with the key <c>remove</c> go</summary>
    procedure RemoveAttachments;
    /// <summary>
    ///   idActor::Damage: the damage of the def times the scale, truncated, then scaled by the damage group of the
    ///   location (GetDamageForLocation); the attacker is told; at zero health the actor is killed (and gibbed below
    ///   -20 if both keys say so), else it feels pain; no damage puts the figure to rest. The final boss takes damage
    ///   only from the soul cube.
    /// </summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>
    ///   idActor::ProjectOverlay: on the actor, then on every entity bound to it that takes damage and bleeds (its
    ///   head, its attachments)
    /// </summary>
    procedure ProjectOverlay(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString); override;
    /// <summary>
    ///   idActor::Pain: the figure at rest, the pain sound at most once every <c>pain_delay</c>, and true if a pain
    ///   animation plays (<c>PainAnim</c>, by the damage group of the location)
    /// </summary>
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; override;
    /// <summary>idActor::painAnim: the animation of the last pain; '' before</summary>
    function PainAnim: AnsiString;
    /// <summary>idActor::pain_debounce_time: no pain sound before it</summary>
    function PainDebounceTime: Integer;
    /// <summary>The figure of the <c>ragdoll</c> key; nil without one</summary>
    function Ragdoll: TD3AF;
    /// <summary>The damage groups of the joints (<c>damage_zone</c>, <c>damage_scale</c>), read at the spawn</summary>
    property DamageGroups: TD3ActorDamageGroups read FDamageGroups;
    /// <summary>The animation states of head, torso and legs</summary>
    property Anims: TD3ActorAnims read FAnims;
    /// <summary>A script error has stopped the scripts of the actor</summary>
    property ScriptFailed: Boolean read FScriptFailed;
    /// <summary>idActor::painTime: no pain animation before it (the pain itself is not ported)</summary>
    property PainTime: Integer read FPainTime;
    /// <summary>The number of entities attached by <c>def_attach</c></summary>
    function NumAttachments: Integer;
    /// <summary>The attached entity of that place; nil if it is gone</summary>
    function GetAttachment(const AIndex: Integer): TD3Entity;
    /// <summary>idActor::Hide: the entity and what is bound to it, the lights off</summary>
    procedure Hide; override;
    /// <summary>idActor::Show</summary>
    procedure Show; override;
    /// <summary>The <c>rank</c> key</summary>
    property Rank: Integer read FRank;
    /// <summary>The <c>team</c> key</summary>
    property Team: Integer read FTeam;
    /// <summary>The <c>offsetModel</c> key</summary>
    property ModelOffset: TIdVec3 read FModelOffset;
    /// <summary>idActor::viewAxis: the axis of the physics at the spawn, then the one the mind turns</summary>
    property ViewAxis: TIdMat3 read FViewAxis;
    /// <summary>
    ///   idActor::deltaViewAngles: the turn a rotating pusher gave the actor (<c>idPush</c>), added by the mind to its
    ///   yaw and cleared (<c>idAI::Think</c>)
    /// </summary>
    property DeltaViewAngles: TIdAngles read FDeltaViewAngles write FDeltaViewAngles;
    /// <summary>idActor::GetDeltaViewAngles</summary>
    function GetDeltaViewAngles: TIdAngles; override;
    /// <summary>idActor::SetDeltaViewAngles</summary>
    procedure SetDeltaViewAngles(const AAngles: TIdAngles); override;
    /// <summary>The <c>use_combat_bbox</c> key</summary>
    property UseCombatBounds: Boolean read FUseCombatBounds;
    /// <summary>idActor::fovDot: the cosine of half the <c>fov</c></summary>
    property FovDot: Single read FFovDot;
    /// <summary>The <c>pain_delay</c> key, in milliseconds</summary>
    property PainDelay: Integer read FPainDelay;
    /// <summary>The <c>pain_threshold</c> key</summary>
    property PainThreshold: Integer read FPainThreshold;
    /// <summary>The <c>finalBoss</c> key</summary>
    property FinalBoss: Boolean read FFinalBoss;
    /// <summary>
    ///   idActor::Save (T33): team, rank, modelOffset, viewAxis, the combat bounds, fovDot, the pain values, finalBoss,
    ///   the visual that follows the view, the head and the attachments, the animations and the script with their
    ///   threads, the blink, the time of the pain and the warning of the gib. The combat model, the AAS location and
    ///   the damage groups that are not ported are not written.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idActor::Restore over the actor, its head and its attachments that the map spawned again</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    // RespawnsForRestore is the one of idAFEntity_Base (true): an actor born after the map makes its head,
    // attachments, script object and threads in its spawn, which the restore runs again (the head and the
    // attachments take the spawn ids that follow, as in the game that was saved); what it did after is in its save
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.Scanner.IdDict, DelphiDoom.Models.Anim.Animator,
  DelphiDoom.Models.Anim.Types, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AnimatedEntity,
  DelphiDoom.D3Game.AnimState, DelphiDoom.D3Game.Light, DelphiDoom.Models.Anim.Blend.Types,
  DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.DeathDrops, DelphiDoom.D3Game.DamageZoneStats.Intf,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.KillBox, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Push.Intf;

const
  SDeathDrops = 'death';
  SScriptObjectMissing = 'Script object ''%s'' not found on entity ''%s''.';
  SSaveAttachments = 'idActor::Restore: the attachments of ''%s'' differ from the save';
  SCannotSpawnAttachment = 'Couldn''t spawn ''%s'' to attach to entity ''%s''';
  SAttachJointNotFound = 'Joint ''%s'' not found for attaching ''%s'' on ''%s''';
  SHeadJointNotFound = 'Joint ''%s'' not found for ''head_joint'' on ''%s''';
  SCannotSpawnHead = 'idActor: the head class is not declared, no head on ''%s''';
  SCannotFindSoundJoint = 'idAnimated ''%s'': cannot find joint ''%s'' for sound playback';
  SHeadClassName = 'idAFAttachment';
  SHeadSuffix = '_head';
  SAttachPrefix = 'def_attach';
  SSoundPrefix = 'snd_';
  SPoseAnim = 'ik_pose';
  SBlinkAnim = 'blink';
  SHeadAnim = 'def_head';
  SIdleAnim = 'idle';
  SMissingConstructor = 'Missing constructor on ''%s'' for entity ''%s''';
  SMissingFunction = 'Can''t find function ''%s'' in object ''%s''';
  SUnknownAnimGroup = 'idActor: Unknown anim group';
  SScriptStopped = 'the scripts of ''%s'' are stopped by an error: %s';
  SDestructorFailed = 'the script destructor of ''%s'' failed: %s';
  SLockup = 'idActor::UpdateScript: exited loop to prevent lockup';
  SUnknownDamageDef = 'Unknown damageDef ''%s''' + #10;
  // idSoulCubeMissile::Type: the only inflictor that hurts the final boss
  SSoulCubeClass = 'idSoulCubeMissile';
  SUnknownFunction = 'Unknown function ''%s'' in the script object of ''%s''';
  DEGREES_TO_RADIANS = Pi / 180;

class procedure TD3Actor.SpawnClass(const AInstance: TD3Class);
begin
  TD3Actor(AInstance).SpawnActor;
end;

function TD3Actor.IsActor: Boolean;
begin
  Result := True;
end;

constructor TD3Actor.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AAnimation: ID3Animation);
begin
  inherited Create(AWorld, AEventCanceller, AAnimation);
  FAnims := TD3ActorAnims.Create(AnimSource);
  FScript := TD3ActorScript.Create;
  FPain := TD3ActorPain.Create;
  FDamageGroups := TD3ActorDamageGroups.Create;
end;

procedure TD3Actor.SpawnActor;
begin
  ReadSpawnState;
  LoadAF;
  // the parts bind to the joints in the pose of the IK
  Animator.ClearAllAnims(CurrentTime, 0);
  Animator.SetFrame(ANIMCHANNEL_ALL, FindAnim(SPoseAnim), 0, 0, 0);
  SpawnAttachments;
  SetupDamageGroups;
  SetupHead;
  // clear the bind anim
  Animator.ClearAllAnims(CurrentTime, 0);
  SetupHeadAnimations;
  CheckSoundJoint;
  FFinalBoss := SpawnArgs.GetBool('finalBoss');
  FinishSetup;
  SetupBody;
end;

function TD3Actor.CurrentTime: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

procedure TD3Actor.Warn(const AText: string);
begin
  if Assigned(Game) then
    Game.Warning(AnsiString(AText));
end;

procedure TD3Actor.ReadSpawnState;
var
  LFieldOfView: Single;
begin
  FRank := SpawnArgs.GetInt('rank', '0');
  FTeam := SpawnArgs.GetInt('team', '0');
  SpawnArgs.GetVector('offsetModel', '0 0 0', FModelOffset);
  FUseCombatBounds := SpawnArgs.GetBool('use_combat_bbox', '0');
  FViewAxis := GetPhysics.GetAxis;
  LFieldOfView := SpawnArgs.GetFloat('fov', '90');
  FFovDot := Cos(LFieldOfView * 0.5 * DEGREES_TO_RADIANS);
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  FPainDelay := Round(SpawnArgs.GetFloat('pain_delay') * D3_SEC2MS);
  FPainThreshold := SpawnArgs.GetInt('pain_threshold');
end;

procedure TD3Actor.SpawnAttachments;
var
  LIndex: Integer;
  LClassNames: TArray<AnsiString>;
  LClassName: AnsiString;
  LPair: TIdKeyValue;
begin
  if not Assigned(Game) then
    Exit;
  LClassNames := nil;
  LIndex := SpawnArgs.MatchPrefix(SAttachPrefix);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LPair) then
      LClassNames := LClassNames + [LPair.Value];
    LIndex := SpawnArgs.MatchPrefix(SAttachPrefix, LIndex);
  end;
  for LClassName in LClassNames do
    SpawnAttachment(LClassName);
end;

procedure TD3Actor.SpawnAttachment(const AClassName: AnsiString);
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    // make items non-touchable so the player can't take them out of the character's hands
    LArgs.SetValue('no_touch', '1');
    // don't let them drop to the floor
    LArgs.SetValue('dropToFloor', '0');
    // an error in the original; a warning here: the class of the attachment may be one that is not ported
    if Game.SpawnEntityDef(LArgs, LEntity) and Assigned(LEntity) then
      Attach(LEntity)
    else
      Warn(Format(SCannotSpawnAttachment, [string(AClassName), string(GetName)]));
  finally
    LArgs.Free;
  end;
end;

procedure TD3Actor.Attach(const AEntity: TD3Entity);
var
  LJointName: AnsiString;
  LJoint: Integer;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  LJointName := AEntity.SpawnArgs.GetString('joint');
  LJoint := Animator.GetJointHandle(LJointName);
  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  if not GetJointWorldTransform(LJoint, LOrigin, LAxis) then
  begin
    // an error in the original; here the entity is left out: the model of the actor may not have been loaded
    Warn(Format(SAttachJointNotFound, [string(LJointName), string(AEntity.GetClassname), string(GetName)]));
    AEntity.PostEventMS(Game.GetEvents.Remove, 0);
    Exit;
  end;
  FAttachments := FAttachments + [TD3EntityPtr.Make(Game, AEntity)];
  AEntity.SetOrigin(LOrigin + AEntity.SpawnArgs.GetVector('origin') * RenderAxis);
  AEntity.SetAxis(TIdRotationConversions.AnglesToMat(AEntity.SpawnArgs.GetAngles('angles')) * LAxis);
  // the entity takes the cinematic flag of the actor as it binds
  AEntity.BindToJoint(Self, LJoint, True);
end;

procedure TD3Actor.SetupDamageGroups;
var
  LSelf: TD3Actor;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  FDamageGroups.Setup(SpawnArgs, Animator.NumJoints,
    function(AJointNames: AnsiString): TArray<Integer>
    begin
      Result := LSelf.Animator.GetJointList(AJointNames);
    end);
end;

procedure TD3Actor.NoteZoneDamage(const ALocation, ABefore, AAfter: Integer);
var
  LGroup: AnsiString;
  LStats: ID3DamageZoneStats;
begin
  // the counts of the summary of Doom3 -headless: the hits on a joint of a zone
  LGroup := FDamageGroups.GetDamageGroup(ALocation);
  if (LGroup <> '') and Assigned(Game) and Supports(Game.GetDamageStats, ID3DamageZoneStats, LStats) then
    LStats.NoteZoneDamage(LGroup, ABefore, AAfter);
end;

procedure TD3Actor.SetupHead;
var
  LModel, LJointName: AnsiString;
  LJoint, LIndex: Integer;
  LArgs: TIdDict;
  LHead: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LPair: TIdKeyValue;
begin
  LModel := SpawnArgs.GetString('def_head', '');
  if (Length(LModel) = 0) or not Assigned(Game) then
    Exit;
  LJointName := SpawnArgs.GetString('head_joint');
  LJoint := Animator.GetJointHandle(LJointName);
  if LJoint = D3_INVALID_JOINT then
  begin
    // an error in the original: the model of the actor may not have been loaded
    Warn(Format(SHeadJointNotFound, [string(LJointName), string(GetName)]));
    Exit;
  end;
  // copy any sounds in case we have frame commands on the head
  LArgs := TIdDict.Create;
  try
    LIndex := SpawnArgs.MatchPrefix(SSoundPrefix);
    while LIndex >= 0 do
    begin
      if SpawnArgs.TryGetKeyVal(LIndex, LPair) then
        LArgs.SetValue(LPair.Key, LPair.Value);
      LIndex := SpawnArgs.MatchPrefix(SSoundPrefix, LIndex);
    end;
    LHead := Game.SpawnEntityClass(SHeadClassName, LArgs);
  finally
    LArgs.Free;
  end;
  if not (LHead is TD3AFAttachment) then
  begin
    Warn(Format(SCannotSpawnHead, [string(GetName)]));
    Exit;
  end;
  LHead.SetName(GetName + SHeadSuffix);
  // the damage joint of the head is the first joint of the head damage group (head_joint if it has none)
  TD3AFAttachment(LHead).SetBody(Self, LModel, FDamageGroups.HeadDamageJoint(LJoint));
  FHead := TD3EntityPtr.Make(Game, LHead);

  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  Animator.GetJointTransform(LJoint, CurrentTime, LOrigin, LAxis);
  LHead.SetOrigin(RenderOrigin + (LOrigin + FModelOffset) * RenderAxis);
  LHead.SetAxis(RenderAxis);
  LHead.BindToJoint(Self, LJoint, True);
end;

procedure TD3Actor.SetupHeadAnimations;
var
  LHead: TD3AFAttachment;
  LTarget: TD3AnimatedEntity;
  LAnim: Integer;
begin
  LHead := GetHead;
  if Assigned(LHead) then
    LTarget := LHead
  else
    LTarget := Self;
  FBlinkAnim := LTarget.FindAnim(SBlinkAnim);
  // it is ok to blink right away
  FBlinkTime := 0;
  FBlinkMinimum := Round(SpawnArgs.GetFloat('blink_min', '0.5') * D3_SEC2MS);
  FBlinkMaximum := Round(SpawnArgs.GetFloat('blink_max', '8') * D3_SEC2MS);
  LAnim := LTarget.FindAnim(SHeadAnim);
  if LAnim = 0 then
    Exit;
  if Assigned(LHead) then
    LHead.Animator.CycleAnim(ANIMCHANNEL_ALL, LAnim, CurrentTime, 0)
  else
    Animator.CycleAnim(ANIMCHANNEL_HEAD, LAnim, CurrentTime, 0);
end;

procedure TD3Actor.CheckSoundJoint;
var
  LJoint: AnsiString;
begin
  if SpawnArgs.GetString('sound_bone', '', LJoint) and (Length(LJoint) > 0) and
    (Animator.GetJointHandle(LJoint) < 0) and Assigned(Game) then
    Game.Warning(AnsiString(Format(SCannotFindSoundJoint, [string(GetName), string(LJoint)])));
end;

procedure TD3Actor.FinishSetup;
var
  LType: AnsiString;
  LObjects: ID3ScriptObjects;
begin
  if not (SpawnArgs.GetString('scriptobject', '', LType) and (Length(LType) > 0) and Assigned(Game)) then
    Exit;
  LObjects := Game.GetScriptObjects;
  if Assigned(LObjects) and not LObjects.SetType(EntityNumber, LType) then
    World.Error(AnsiString(Format(SScriptObjectMissing, [string(LType), string(GetName)])));
  if Assigned(LObjects) then
    ConstructScript;
end;

procedure TD3Actor.ConstructScript;
var
  LScripts: ID3ActorScripts;
begin
  LScripts := Game.GetActorScripts;
  if not Assigned(LScripts) then
    Exit;
  if not LScripts.HasFunction(EntityNumber, 'init') then
    World.Error(AnsiString(Format(SMissingConstructor, [string(LScripts.GetTypeName(EntityNumber)),
      string(GetName)])));
  // init the data of the object; the constructor runs at the first update of the script
  LScripts.ClearObject(EntityNumber);
  FScript.Construct(EntityNumber, LScripts.CreateThread(GetName));
end;

function TD3Actor.AnimSource: TD3ActorAnimSource;
var
  LSelf: TD3Actor;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result.Body :=
    function: TAnimator
    begin
      Result := LSelf.Animator;
    end;
  Result.Head :=
    function: TAnimator
    var
      LHead: TD3AFAttachment;
    begin
      LHead := LSelf.GetHead;
      if Assigned(LHead) then
        Result := LHead.Animator
      else
        Result := nil;
    end;
  Result.FindBodyAnim :=
    function(AName: AnsiString): Integer
    begin
      Result := LSelf.FindAnim(AName);
    end;
  Result.FindHeadAnim :=
    function(AName: AnsiString): Integer
    var
      LHead: TD3AFAttachment;
    begin
      LHead := LSelf.GetHead;
      if Assigned(LHead) then
        Result := LHead.FindAnim(AName)
      else
        Result := 0;
    end;
  Result.Time :=
    function: Integer
    begin
      Result := LSelf.CurrentTime;
    end;
end;

procedure TD3Actor.SetupBody;
var
  LHead: TD3AFAttachment;
  LScripts: ID3ActorScripts;
  LSource: TD3ActorAnimSource;
  LEyeHeight: AnsiString;

  function NewThread: ID3ScriptThread;
  begin
    Result := nil;
    if Assigned(LScripts) then
      Result := LScripts.CreateThread('');
  end;

begin
  // the poses of the spawn are cleared
  Animator.ClearAllAnims(CurrentTime, 0);
  Animator.ClearAllJoints;
  LHead := GetHead;
  // without the key the original bases the eyes on the idle animation: the search draws a number of the game
  if not SpawnArgs.GetString('eye_height', '', LEyeHeight) then
    if Assigned(LHead) then
      LHead.FindAnim(SIdleAnim)
    else
      FindAnim(SIdleAnim);

  LScripts := nil;
  if Assigned(Game) then
    LScripts := Game.GetActorScripts;
  LSource := AnimSource;
  if Assigned(LHead) then
    FAnims.Head.Init(EntityNumber, ANIMCHANNEL_ALL, LSource.Head, LSource.Time, NewThread)
  else
    FAnims.Head.Init(EntityNumber, ANIMCHANNEL_HEAD, LSource.Body, LSource.Time, NewThread);
  FAnims.WaitState := '';
  FAnims.Torso.Init(EntityNumber, ANIMCHANNEL_TORSO, LSource.Body, LSource.Time, NewThread);
  FAnims.Legs.Init(EntityNumber, ANIMCHANNEL_LEGS, LSource.Body, LSource.Time, NewThread);
end;

procedure TD3Actor.FailScript(const AText: string);
begin
  FScriptFailed := True;
  Warn(Format(SScriptStopped, [string(GetName), Trim(AText)]));
  FScript.Stop;
  FAnims.Head.Disable;
  FAnims.Torso.Disable;
  FAnims.Legs.Disable;
end;

procedure TD3Actor.UpdateScript;
begin
  if FScriptFailed then
    Exit;
  try
    if not FScript.Update then
      FScript.Warning(SLockup);
  except
    on LError: EDoomScriptError do
      FailScript(LError.Message);
    on LError: ED3GameException do
      FailScript(LError.Message);
  end;
end;

procedure TD3Actor.UpdateAnimState;
begin
  if FScriptFailed then
    Exit;
  try
    FAnims.UpdateStates;
  except
    on LError: EDoomScriptError do
      FailScript(LError.Message);
    on LError: ED3GameException do
      FailScript(LError.Message);
  end;
end;

procedure TD3Actor.DeconstructScript;
var
  LScripts: ID3ActorScripts;
begin
  // the destructor of the script object does not run when the map goes
  LScripts := Game.GetActorScripts;
  if Game.IsShuttingDown or not Assigned(LScripts) or not FScript.IsActive then
    Exit;
  try
    LScripts.Deconstruct(EntityNumber);
  except
    // a destructor does not raise
    on LError: EDoomScriptError do
      Warn(Format(SDestructorFailed, [string(GetName), Trim(LError.Message)]));
    on LError: ED3GameException do
      Warn(Format(SDestructorFailed, [string(GetName), Trim(LError.Message)]));
  end;
end;

procedure TD3Actor.ForceBlink;
begin
  FBlinkTime := 0;
end;

function TD3Actor.NextBlinkTime: Integer;
begin
  Result := Trunc(CurrentTime + FBlinkMinimum + Game.RandomFloat * (FBlinkMaximum - FBlinkMinimum));
end;

procedure TD3Actor.CheckBlink;
var
  LHead: TD3AFAttachment;
  LAnimator: TAnimator;
begin
  if (FBlinkAnim = 0) or (Health <= 0) or not FAnims.AllowEyeFocus or (FBlinkTime > CurrentTime) then
    Exit;
  LHead := GetHead;
  if Assigned(LHead) then
    LAnimator := LHead.Animator
  else
    LAnimator := Animator;
  LAnimator.PlayAnim(ANIMCHANNEL_EYELIDS, FBlinkAnim, CurrentTime, 1);
  FBlinkTime := NextBlinkTime;
end;

procedure TD3Actor.EnableEyeFocus;
begin
  FAnims.AllowEyeFocus := True;
  if Assigned(Game) then
    FBlinkTime := NextBlinkTime;
end;

procedure TD3Actor.DisableEyeFocus;
var
  LHead: TD3AFAttachment;
  LAnimator: TAnimator;
begin
  FAnims.AllowEyeFocus := False;
  LHead := GetHead;
  if Assigned(LHead) then
    LAnimator := LHead.Animator
  else
    LAnimator := Animator;
  LAnimator.Clear(ANIMCHANNEL_EYELIDS, CurrentTime, AnimFrameToMilliseconds(2));
end;

procedure TD3Actor.PreventPain(const ASeconds: Single);
begin
  FPainTime := CurrentTime + Round(ASeconds * D3_SEC2MS);
end;

function TD3Actor.LoadAF: Boolean;
var
  LFileName: AnsiString;
begin
  if not (SpawnArgs.GetString('ragdoll', '*unknown*', LFileName) and (Length(LFileName) > 0)) then
    Exit(False);
  if not CanLoadFigure then
    Exit(False);
  Result := LoadFigure(LFileName);
end;

function TD3Actor.Ragdoll: TD3AF;
begin
  Result := AF;
end;

function TD3Actor.StartRagdoll: Boolean;
var
  LNow: Single;
  LSlomoStart, LSlomoEnd: Single;
  LJointDent, LJointStart, LJointEnd: Single;
  LContactDent, LContactStart, LContactEnd: Single;
begin
  // if no AF loaded
  if not (Assigned(AF) and AF.IsLoaded) then
    Exit(False);
  // if the AF is already active
  if AF.IsActive then
    Exit(True);
  // disable the monster bounding box
  GetPhysics.DisableClip;
  // the pose is placed where the entity is drawn now
  UpdateModelTransform;
  // start using the AF
  AF.StartFromCurrentPose(SpawnArgs.GetInt('velocityTime', '0'));
  // update the render entity origin and axis
  UpdateVisuals;
  Present;

  LNow := CurrentTime * D3_MS2SEC;
  LSlomoStart := LNow + SpawnArgs.GetFloat('ragdoll_slomoStart', '-1.6');
  LSlomoEnd := LNow + SpawnArgs.GetFloat('ragdoll_slomoEnd', '0.8');
  // do the first part of the death in slow motion
  AF.Physics.SetTimeScaleRamp(LSlomoStart, LSlomoEnd);

  LJointDent := SpawnArgs.GetFloat('ragdoll_jointFrictionDent', '0.1');
  LJointStart := LNow + SpawnArgs.GetFloat('ragdoll_jointFrictionStart', '0.2');
  LJointEnd := LNow + SpawnArgs.GetFloat('ragdoll_jointFrictionEnd', '1.2');
  AF.Physics.SetJointFrictionDent(LJointDent, LJointStart, LJointEnd);

  LContactDent := SpawnArgs.GetFloat('ragdoll_contactFrictionDent', '0.1');
  LContactStart := LNow + SpawnArgs.GetFloat('ragdoll_contactFrictionStart', '1.0');
  LContactEnd := LNow + SpawnArgs.GetFloat('ragdoll_contactFrictionEnd', '2.0');
  AF.Physics.SetContactFrictionDent(LContactDent, LContactStart, LContactEnd);

  // drop any items the actor is holding
  TD3DeathDrops.DropItems(Game, Self, SDeathDrops);
  // drop any articulated figures the actor is holding
  DropAFs(Game, Self, SDeathDrops, nil);
  RemoveAttachments;
  Result := True;
end;

procedure TD3Actor.StopRagdoll;
begin
  if Assigned(AF) and AF.IsActive then
    AF.Stop;
end;

procedure TD3Actor.RemoveAttachments;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  if not (Assigned(Game) and Assigned(Game.GetEvents)) then
    Exit;
  for LIndex := 0 to High(FAttachments) do
  begin
    LEntity := FAttachments[LIndex].GetEntity(Game);
    if Assigned(LEntity) and LEntity.SpawnArgs.GetBool('remove') then
      LEntity.PostEventMS(Game.GetEvents.Remove, 0);
  end;
end;

function TD3Actor.DamageEffectTarget: TD3DamageEffectTarget;
begin
  Result := inherited DamageEffectTarget;
  Result.DefaultSurfaceType := SURFTYPE_FLESH;
end;

procedure TD3Actor.ProjectOverlay(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString);
var
  LEntity, LNext: TD3Entity;
begin
  inherited ProjectOverlay(AOrigin, ADir, ASize, AMaterial);

  LEntity := GetNextTeamEntity;
  while Assigned(LEntity) do
  begin
    LNext := LEntity.GetNextTeamEntity;
    if (LEntity.GetBindMaster = Self) and LEntity.TakeDamage and LEntity.SpawnArgs.GetBool('bleed') then
      LEntity.ProjectOverlay(AOrigin, ADir, ASize, AMaterial);
    LEntity := LNext;
  end;
end;

procedure TD3Actor.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
var
  LInflictor, LAttacker: TD3Entity;
  LDef: ID3EntityDef;
  LDamage, LBefore: Integer;
  LScaled: Double;
  LWasAlive: Boolean;
begin
  if not TakeDamage then
    Exit;

  LInflictor := AInflictor;
  if not Assigned(LInflictor) then
    LInflictor := World.GetWorldEntity;
  LAttacker := AAttacker;
  if not Assigned(LAttacker) then
    LAttacker := World.GetWorldEntity;

  if FFinalBoss and not (Assigned(LInflictor) and (LInflictor.GetClassname = SSoulCubeClass)) then
    Exit;

  LDef := World.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
    World.Error(AnsiString(Format(SUnknownDamageDef, [string(ADamageDefName)])));

  // int * float, truncated: the product is exact in a Double, as in the x87 registers of the original
  LScaled := AScale;
  LScaled := LDef.GetDict.GetInt('damage') * LScaled;
  LDamage := Trunc(LScaled);
  LBefore := LDamage;
  LDamage := FDamageGroups.GetDamageForLocation(LDamage, ALocation);
  NoteZoneDamage(ALocation, LBefore, LDamage);

  // inform the attacker that they hit someone
  if Assigned(LAttacker) then
    LAttacker.DamageFeedback(Self, LInflictor, LDamage);
  if LDamage > 0 then
  begin
    LWasAlive := Health > 0;
    ChangeHealth(Health - LDamage);
    if Health <= 0 then
    begin
      if Health < -999 then
        ChangeHealth(-999);
      NoteDamage(LDamage, LWasAlive);
      Killed(LInflictor, LAttacker, LDamage, ADir, ALocation);
      if (Health < -20) and SpawnArgs.GetBool('gib') and LDef.GetDict.GetBool('gib') then
        Gib(ADir, ADamageDefName);
    end
    else
    begin
      NoteDamage(LDamage, False);
      Pain(LInflictor, LAttacker, LDamage, ADir, ALocation);
    end;
  end
  else if Assigned(AF) and AF.IsLoaded then
  begin
    // don't accumulate knockback: clear impacts; physics is turned off by calling af.Rest()
    AF.Rest;
    BecomeActive(D3_TH_PHYSICS);
  end;
end;

function TD3Actor.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer): Boolean;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
  LLength: Integer;
  LSelf: TD3Actor;
begin
  if Assigned(AF) and AF.IsLoaded then
  begin
    // clear impacts; physics is turned off by calling af.Rest()
    AF.Rest;
    BecomeActive(D3_TH_PHYSICS);
  end;

  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  LInput := Default(TD3PainInput);
  LInput.Time := CurrentTime;
  LInput.Health := Health;
  LInput.Damage := ADamage;
  LInput.PainDelay := FPainDelay;
  LInput.PainThreshold := FPainThreshold;
  LInput.PainTime := FPainTime;
  LInput.AllowPain := FAnims.AllowPain;
  LInput.DamageGroup := FDamageGroups.GetDamageGroup(ALocation);
  LInput.AnimPrefix := FAnims.Prefix;
  LInput.HasAnim :=
    function(AName: AnsiString): Boolean
    begin
      Result := LSelf.Animator.HasAnim(AName);
    end;
  Result := FPain.Pain(LInput, LSound);
  if LSound <> '' then
    StartSound(LSound, D3_SND_CHANNEL_VOICE, 0, LLength);
end;

function TD3Actor.PainAnim: AnsiString;
begin
  Result := FPain.PainAnim;
end;

function TD3Actor.PainDebounceTime: Integer;
begin
  Result := FPain.DebounceTime;
end;

procedure TD3Actor.Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString);
var
  LHead: TD3AFAttachment;
begin
  // no gibbing in multiplayer (the port is single player); only gib once
  if Gibbed then
    Exit;
  inherited Gib(ADir, ADamageDefName);
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Hide;
  StopSound(D3_SND_CHANNEL_VOICE);
end;

procedure TD3Actor.SetState(const AName: AnsiString);
begin
  if FScriptFailed or not FScript.IsActive then
    Exit;
  if not HasScriptFunction(AName) then
  begin
    FailScript(Format(SUnknownFunction, [string(AName), string(GetName)]));
    Exit;
  end;
  FScript.SetState(AName);
end;

procedure TD3Actor.ScriptDoneProcessing;
begin
  FScript.DoneProcessing;
end;

function TD3Actor.UpdateAnimationControllers: Boolean;
begin
  if Assigned(AF) and AF.IsActive then
    Exit(inherited UpdateAnimationControllers);
  Animator.ClearAfPose;
  // the walk IK and the focus of the eyes are not ported
  Result := False;
end;

function TD3Actor.GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
begin
  if (Assigned(AF) and AF.IsActive) or not FVisualFollowsView then
    Exit(inherited GetPhysicsToVisualTransform(AOrigin, AAxis));
  AOrigin := FModelOffset;
  AAxis := FViewAxis;
  Result := True;
end;

procedure TD3Actor.SetViewYaw(const AYaw: Single);
begin
  SetViewAngles(TIdAngles.Create(0, AYaw, 0));
end;

procedure TD3Actor.SetViewAngles(const AAngles: TIdAngles);
begin
  FViewAxis := TIdRotationConversions.AnglesToMat(AAngles);
end;

procedure TD3Actor.Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity);
var
  LMoving: ID3BodyVelocity;
  LBody: ID3PushBody;
begin
  GetPhysics.SetOrigin(AOrigin + TIdVec3.Create(0, 0, CM_CLIP_EPSILON));
  if Supports(GetPhysics, ID3BodyVelocity, LMoving) then
    LMoving.SetBodyLinearVelocity(TIdVec3.Create(0, 0, 0), 0);
  FViewAxis := TIdRotationConversions.AnglesToMat(AAngles);
  UpdateModelTransform;
  // kill anything at the new position (a static physics has no clip mask: it touches nothing)
  if (not IsHidden) and Supports(GetPhysics, ID3PushBody, LBody) then
    TD3KillBox.Run(Game, Self, LBody.GetClipMask, False);
end;

function TD3Actor.GetDeltaViewAngles: TIdAngles;
begin
  Result := FDeltaViewAngles;
end;

procedure TD3Actor.SetDeltaViewAngles(const AAngles: TIdAngles);
begin
  FDeltaViewAngles := AAngles;
end;

procedure TD3Actor.ScriptError(const AText: AnsiString);
begin
  World.Error(AText);
end;

procedure TD3Actor.CheckAnimGroup(const AChannel: Integer);
begin
  if not Assigned(FAnims.StateOf(AChannel)) then
    World.Error(SUnknownAnimGroup);
end;

function TD3Actor.HasScriptFunction(const AName: AnsiString): Boolean;
var
  LScripts: ID3ActorScripts;
begin
  LScripts := nil;
  if Assigned(Game) then
    LScripts := Game.GetActorScripts;
  Result := Assigned(LScripts) and LScripts.HasFunction(EntityNumber, AName);
end;

procedure TD3Actor.MissingFunction(const AName: AnsiString);
var
  LScripts: ID3ActorScripts;
  LType: AnsiString;
begin
  LType := '';
  if Assigned(Game) then
  begin
    LScripts := Game.GetActorScripts;
    if Assigned(LScripts) then
      LType := LScripts.GetTypeName(EntityNumber);
  end;
  World.Error(AnsiString(Format(SMissingFunction, [string(AName), string(LType)])));
end;

procedure TD3Actor.SetAnimState(const AChannel: Integer; const AName: AnsiString; const ABlendFrames: Integer);
begin
  if not HasScriptFunction(AName) then
    MissingFunction(AName);
  CheckAnimGroup(AChannel);
  FAnims.SetAnimState(AChannel, AName, ABlendFrames);
end;

procedure TD3Actor.SetNextState(const AName: AnsiString; const AStop: Boolean);
begin
  if not HasScriptFunction(AName) then
    MissingFunction(AName);
  FScript.SetNextState(AName, AStop);
end;

function TD3Actor.ScriptThreads: ID3ScriptThreads;
begin
  Result := nil;
  if Assigned(Game) then
    Result := Game.GetScriptThreads;
end;

function TD3Actor.ScriptState: AnsiString;
begin
  Result := FScript.State;
end;

procedure TD3Actor.SetTeam(const ATeam: Integer);
begin
  FTeam := ATeam;
end;

procedure TD3Actor.SetRank(const ARank: Integer);
begin
  FRank := ARank;
end;

procedure TD3Actor.ShowBound(const AShow: Boolean);
var
  LEntity, LNext: TD3Entity;
begin
  LEntity := GetNextTeamEntity;
  while Assigned(LEntity) do
  begin
    LNext := LEntity.GetNextTeamEntity;
    if LEntity.GetBindMaster = Self then
    begin
      if AShow then
        LEntity.Show
      else
        LEntity.Hide;
      if LEntity is TD3Light then
        if AShow then
          TD3Light(LEntity).SwitchOn
        else
          TD3Light(LEntity).SwitchOff;
    end;
    LEntity := LNext;
  end;
end;

destructor TD3Actor.Destroy;
var
  LHead: TD3AFAttachment;
  LEntity: TD3Entity;
  LIndex: Integer;
begin
  if Assigned(Game) then
    DeconstructScript;
  if Assigned(Game) and Assigned(Game.GetEvents) then
  begin
    LHead := GetHead;
    if Assigned(LHead) then
    begin
      LHead.ClearBody;
      LHead.PostEventMS(Game.GetEvents.Remove, 0);
    end;
    // remove any attached entities
    for LIndex := 0 to High(FAttachments) do
    begin
      LEntity := FAttachments[LIndex].GetEntity(Game);
      if Assigned(LEntity) then
        LEntity.PostEventMS(Game.GetEvents.Remove, 0);
    end;
  end;
  // idActor::ShutdownThreads: the animation states, then the script
  FreeAndNil(FAnims);
  if Assigned(FScript) then
    FScript.Shutdown;
  FreeAndNil(FScript);
  FreeAndNil(FPain);
  FreeAndNil(FDamageGroups);
  inherited Destroy;
end;

function TD3Actor.GetHead: TD3AFAttachment;
begin
  Result := nil;
  if Assigned(Game) then
    Result := TD3AFAttachment(FHead.GetEntity(Game));
end;

function TD3Actor.NumAttachments: Integer;
begin
  Result := Length(FAttachments);
end;

function TD3Actor.GetAttachment(const AIndex: Integer): TD3Entity;
begin
  Result := nil;
  if Assigned(Game) and (AIndex >= 0) and (AIndex < Length(FAttachments)) then
    Result := FAttachments[AIndex].GetEntity(Game);
end;

procedure TD3Actor.Hide;
var
  LHead: TD3AFAttachment;
begin
  inherited Hide;
  // the head also when a script has unbound it
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Hide;
  ShowBound(False);
end;

procedure TD3Actor.Show;
var
  LHead: TD3AFAttachment;
begin
  inherited Show;
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Show;
  ShowBound(True);
end;

class procedure TD3Actor.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LActor: TD3Actor;
  LIndex: Integer;
begin
  LActor := TD3Actor(AInstance);
  ASave.WriteInt(LActor.FTeam);
  ASave.WriteInt(LActor.FRank);
  ASave.WriteVec3(LActor.FModelOffset);
  ASave.WriteMat3(LActor.FViewAxis);
  // deltaViewAngles: the turn a rotating pusher gave and the mind has not taken yet
  ASave.WriteAngles(LActor.FDeltaViewAngles);
  ASave.WriteBool(LActor.FUseCombatBounds);
  ASave.WriteFloat(LActor.FFovDot);
  ASave.WriteInt(LActor.FPainDelay);
  ASave.WriteInt(LActor.FPainThreshold);
  ASave.WriteBool(LActor.FFinalBoss);
  ASave.WriteBool(LActor.FVisualFollowsView);
  ASave.WriteInt(LActor.FHead.Value);
  ASave.WriteInt(Length(LActor.FAttachments));
  for LIndex := 0 to Length(LActor.FAttachments) - 1 do
    ASave.WriteInt(LActor.FAttachments[LIndex].Value);
  LActor.FAnims.SaveTo(ASave);
  LActor.FScript.SaveTo(ASave);
  ASave.WriteBool(LActor.FScriptFailed);
  ASave.WriteInt(LActor.FBlinkAnim);
  ASave.WriteInt(LActor.FBlinkTime);
  ASave.WriteInt(LActor.FBlinkMinimum);
  ASave.WriteInt(LActor.FBlinkMaximum);
  ASave.WriteInt(LActor.FPainTime);
  LActor.FPain.SaveTo(ASave);
  // damageGroups and damageScale of idActor::Save
  // the gib is of idAFEntity_Gibbable (gibbed): the warning of the gib that was not ported is gone
  LActor.FDamageGroups.SaveTo(ASave);
end;

class procedure TD3Actor.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LActor: TD3Actor;
  LIndex: Integer;
begin
  LActor := TD3Actor(AInstance);
  LActor.FTeam := ARestore.ReadInt;
  LActor.FRank := ARestore.ReadInt;
  LActor.FModelOffset := ARestore.ReadVec3;
  LActor.FViewAxis := ARestore.ReadMat3;
  LActor.FDeltaViewAngles := ARestore.ReadAngles;
  LActor.FUseCombatBounds := ARestore.ReadBool;
  LActor.FFovDot := ARestore.ReadFloat;
  LActor.FPainDelay := ARestore.ReadInt;
  LActor.FPainThreshold := ARestore.ReadInt;
  LActor.FFinalBoss := ARestore.ReadBool;
  LActor.FVisualFollowsView := ARestore.ReadBool;
  LActor.FHead := TD3EntityPtr.FromValue(ARestore.ReadInt);
  // the head and the attachments are spawned by the spawn of the actor: the same number on the same map
  if ARestore.ReadInt <> Length(LActor.FAttachments) then
    ARestore.Error(AnsiString(Format(SSaveAttachments, [string(LActor.GetName)])));
  for LIndex := 0 to Length(LActor.FAttachments) - 1 do
    LActor.FAttachments[LIndex] := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LActor.FAnims.RestoreFrom(ARestore);
  LActor.FScript.RestoreFrom(ARestore);
  LActor.FScriptFailed := ARestore.ReadBool;
  LActor.FBlinkAnim := ARestore.ReadInt;
  LActor.FBlinkTime := ARestore.ReadInt;
  LActor.FBlinkMinimum := ARestore.ReadInt;
  LActor.FBlinkMaximum := ARestore.ReadInt;
  LActor.FPainTime := ARestore.ReadInt;
  LActor.FPain.RestoreFrom(ARestore);
  LActor.FDamageGroups.RestoreFrom(ARestore);
end;

end.