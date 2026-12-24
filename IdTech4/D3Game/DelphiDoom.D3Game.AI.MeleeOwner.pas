{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the monster of the melee in the game      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AI.MeleeOwner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Missile.Intf,
  DelphiDoom.D3Game.AI.Melee.Intf;

type
  /// <summary>What the melee changes of the monster that are not members of idActor (the attack of idAI)</summary>
  TD3AIMeleeLinks = record
    /// <summary>idAI::EndAttack</summary>
    EndAttack: TProc;
    /// <summary>lastAttackTime = value</summary>
    SetLastAttackTime: TProc<Integer>;
  end;

  /// <summary>
  ///   The actor that attacks in melee, in a game: its physics, its eyes (TD3ActorEyes), the gravity of the monster
  ///   physics (down without it), the skill of the game (1 without one), the sound on the damage channel, the damage
  ///   of idEntity and of idPlayer, the saving throw of the player and the traces of the clip
  /// </summary>
  // stile-ok: S05 i collegamenti sono l'ingresso della sola classe dell'unit
  TD3AIMeleeOwner = class(TInterfacedObject, ID3MeleeOwner)
  strict private
    FActor: TD3Actor;
    FGame: ID3EntityGame;
    FLinks: TD3AIMeleeLinks;
    class function BoundsOf(const AEntity: TD3Entity): TGeoBounds; static;
  public
    /// <summary>
    ///   The actor (not owned: it owns the melee that holds this object) in the game (both must be given)
    /// </summary>
    constructor Create(const AActor: TD3Actor; const AGame: ID3EntityGame; const ALinks: TD3AIMeleeLinks);
    /// <inheritdoc/>
    function GetEntity: TObject;
    /// <inheritdoc/>
    function GetName: AnsiString;
    /// <inheritdoc/>
    function GetOrigin: TIdVec3;
    /// <inheritdoc/>
    function GetBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetEyePosition: TIdVec3;
    /// <inheritdoc/>
    function GetViewAxis: TIdMat3;
    /// <inheritdoc/>
    function GetGravityAxis: TIdMat3;
    /// <inheritdoc/>
    function GetSkill: Integer;
    /// <inheritdoc/>
    procedure StartDamageSound(const AShaderName: AnsiString);
    /// <inheritdoc/>
    procedure EndAttack;
    /// <inheritdoc/>
    procedure SetLastAttackTime(const ATime: Integer);
    /// <inheritdoc/>
    function DescribeVictim(const AEntity: TObject): TD3MeleeVictim;
    /// <inheritdoc/>
    procedure CalcPlayerDamagePoints(const APlayer: TObject; const ADef: TIdDict; out ADamage, AArmor: Integer);
    /// <inheritdoc/>
    function GetSavingThrowTime(const APlayer: TObject): Integer;
    /// <inheritdoc/>
    procedure SetSavingThrowTime(const APlayer: TObject; const ATime: Integer);
    /// <inheritdoc/>
    procedure Damage(const AVictim: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString);
    /// <inheritdoc/>
    procedure Printf(const AText: AnsiString);
    /// <inheritdoc/>
    function TranslationEntities(const AStart, AEnd: TIdVec3; const AContentMask: Integer): TD3ShotTrace;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerGame.Intf, DelphiDoom.D3Game.Actor.Eyes, DelphiDoom.D3Game.ActorShooter;

const
  // SND_CHANNEL_DAMAGE of gameSoundChannel_t (Game_local.h)
  D3_SND_CHANNEL_DAMAGE = 13;
  DEFAULT_SKILL = 1;

constructor TD3AIMeleeOwner.Create(const AActor: TD3Actor; const AGame: ID3EntityGame; const ALinks: TD3AIMeleeLinks);
begin
  inherited Create;
  if not Assigned(AActor) then
    raise EArgumentNilException.Create('AActor');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FActor := AActor;
  FGame := AGame;
  FLinks := ALinks;
end;

class function TD3AIMeleeOwner.BoundsOf(const AEntity: TD3Entity): TGeoBounds;
var
  LModel: TD3ClipModel;
begin
  // GetPhysics()->GetBounds(): the bounds of the clip model, empty without one
  LModel := nil;
  if AEntity.GetPhysics.GetNumClipModels > 0 then
    LModel := AEntity.GetPhysics.GetClipModel;
  if Assigned(LModel) then
    Result := LModel.Bounds
  else
    Result := TGeoBounds.Make(TGeoVec3.Origin, TGeoVec3.Origin);
end;

function TD3AIMeleeOwner.GetEntity: TObject;
begin
  Result := FActor;
end;

function TD3AIMeleeOwner.GetName: AnsiString;
begin
  Result := FActor.GetName;
end;

function TD3AIMeleeOwner.GetOrigin: TIdVec3;
begin
  Result := FActor.GetPhysics.GetOrigin;
end;

function TD3AIMeleeOwner.GetBounds: TGeoBounds;
begin
  Result := BoundsOf(FActor);
end;

function TD3AIMeleeOwner.GetEyePosition: TIdVec3;
begin
  Result := TD3ActorEyes.EyePosition(FActor);
end;

function TD3AIMeleeOwner.GetViewAxis: TIdMat3;
begin
  Result := FActor.ViewAxis;
end;

function TD3AIMeleeOwner.GetGravityAxis: TIdMat3;
begin
  Result := TD3ActorShooter.GravityAxis(TD3ActorEyes.GravityNormal(FActor));
end;

function TD3AIMeleeOwner.GetSkill: Integer;
var
  LGame: ID3PlayerGame;
begin
  Result := DEFAULT_SKILL;
  if Supports(FGame, ID3PlayerGame, LGame) then
    Result := LGame.GetPlayerSkill;
end;

procedure TD3AIMeleeOwner.StartDamageSound(const AShaderName: AnsiString);
var
  LLength: Integer;
begin
  FActor.StartSoundShader(AShaderName, D3_SND_CHANNEL_DAMAGE, 0, LLength);
end;

procedure TD3AIMeleeOwner.EndAttack;
begin
  if Assigned(FLinks.EndAttack) then
    FLinks.EndAttack();
end;

procedure TD3AIMeleeOwner.SetLastAttackTime(const ATime: Integer);
begin
  if Assigned(FLinks.SetLastAttackTime) then
    FLinks.SetLastAttackTime(ATime);
end;

function TD3AIMeleeOwner.DescribeVictim(const AEntity: TObject): TD3MeleeVictim;
var
  LEntity: TD3Entity;
begin
  Result := Default(TD3MeleeVictim);
  Result.Entity := AEntity;
  if not (AEntity is TD3Entity) then
    Exit;
  LEntity := TD3Entity(AEntity);
  Result.Origin := LEntity.GetPhysics.GetOrigin;
  Result.Bounds := BoundsOf(LEntity);
  Result.EyePosition := TD3ActorEyes.EyePosition(LEntity);
  Result.IsActor := LEntity.IsActor;
  Result.IsPlayer := LEntity is TD3Player;
  Result.TakeDamage := LEntity.TakeDamage;
  Result.Health := LEntity.Health;
end;

procedure TD3AIMeleeOwner.CalcPlayerDamagePoints(const APlayer: TObject; const ADef: TIdDict; out ADamage,
  AArmor: Integer);
begin
  TD3Player(APlayer).CalcDamagePoints(FActor, FActor, ADef, ADamage, AArmor);
end;

function TD3AIMeleeOwner.GetSavingThrowTime(const APlayer: TObject): Integer;
begin
  Result := TD3Player(APlayer).LastSavingThrowTime;
end;

procedure TD3AIMeleeOwner.SetSavingThrowTime(const APlayer: TObject; const ATime: Integer);
begin
  TD3Player(APlayer).LastSavingThrowTime := ATime;
end;

procedure TD3AIMeleeOwner.Damage(const AVictim: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString);
begin
  if AVictim is TD3Entity then
    TD3Entity(AVictim).Damage(FActor, FActor, ADir, ADamageDefName, 1, D3_INVALID_JOINT);
end;

procedure TD3AIMeleeOwner.Printf(const AText: AnsiString);
begin
  FGame.Printf(AText);
end;

function TD3AIMeleeOwner.TranslationEntities(const AStart, AEnd: TIdVec3; const AContentMask: Integer): TD3ShotTrace;
var
  LClip: TD3Clip;
  LTrace: TCollisionTrace;
  LEntity, LMaster: TD3Entity;
begin
  Result.Fraction := 1;
  Result.EndPos := AEnd;
  Result.Entity := nil;
  LClip := FGame.GetClip;
  if not Assigned(LClip) then
    Exit;
  LTrace := Default(TCollisionTrace);
  LClip.TranslationEntities(LTrace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), nil,
    TD3ClipConvert.ToGeo(TIdMat3.Identity), AContentMask, FActor);
  Result.Fraction := LTrace.Fraction;
  Result.EndPos := TD3ClipConvert.ToId(LTrace.EndPos);
  if LTrace.Fraction >= 1 then
    Exit;
  // idGameLocal::GetTraceEntity
  LEntity := FGame.GetEntityByNumber(LTrace.C.EntityNum);
  if not Assigned(LEntity) then
    Exit;
  LMaster := LEntity.GetBindMaster;
  if Assigned(LMaster) then
    Result.Entity := LMaster
  else
    Result.Entity := LEntity;
end;

end.
