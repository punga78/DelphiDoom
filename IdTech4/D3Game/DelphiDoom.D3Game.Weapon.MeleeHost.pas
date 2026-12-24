{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the game as the melee of a weapon sees it }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (the calls of Event_Melee to  }
{  gameLocal, the owner and the entity hit) and game\Game_local.cpp            }
{  (idGameLocal::GetTraceEntity).                                              }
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
unit DelphiDoom.D3Game.Weapon.MeleeHost;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.WeaponOwner.Intf, DelphiDoom.D3Game.Weapon.Melee.Intf;

type
  /// <summary>
  ///   ID3WeaponMeleeHost on the game: the clip of the game, the world entity, the weapon (the sounds, the
  ///   entity of the impulse) and its owner (the entity the trace passes, the attacker, the feedback). The weapon owns
  ///   the melee that owns the host: the weapon is a bare reference, the game is not counted (it outlives its
  ///   entities).
  /// </summary>
  TD3WeaponMeleeGameHost = class(TInterfacedObject, ID3WeaponMeleeHost)
  strict private
    FGame: ID3EntityGame;
    FWorld: ID3EntityWorld;
    FWeapon: TD3Entity;
    FOwner: TFunc<ID3WeaponOwner>;
    function OwnerEntity: TD3Entity;
  public
    /// <summary>
    ///   <c>AOwner</c> gives the owner of the weapon when it is asked (nil before SetOwner). EArgumentNilException
    ///   for a nil game, world, weapon or owner function.
    /// </summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld; const AWeapon: TD3Entity;
      const AOwner: TFunc<ID3WeaponOwner>);
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>The trace of the clip of the game that passes the owner, with the master of the entity hit</summary>
    function TracePoint(const AStart, AEnd: TIdVec3): TD3MeleeHit;
    /// <summary><c>no_Weapons</c> of the world entity</summary>
    function NoWeapons: Boolean;
    /// <summary>An idActor (the player too, an idActor in the original) or an idAFAttachment</summary>
    function IsActorOrAttachment(const AEntity: TObject): Boolean;
    /// <summary>idEntity::ApplyImpulse of the entity hit</summary>
    procedure ApplyImpulse(const AEntity: TObject; const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>fl.takedamage of the entity hit</summary>
    function TakesDamage(const AEntity: TObject): Boolean;
    /// <summary>idEntity::Damage of the entity hit, with the owner as inflictor and attacker and the scale 1</summary>
    procedure Damage(const AEntity: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const ALocation: Integer);
    /// <summary><c>bleed</c> of the entity hit</summary>
    function Bleeds(const AEntity: TObject): Boolean;
    /// <summary>idEntity::AddDamageEffect of the entity hit</summary>
    procedure AddDamageEffect(const AEntity: TObject; const ATrace: TCollisionTrace; const AImpulse: TIdVec3;
      const ADamageDefName: AnsiString);
    /// <summary>idGameLocal::ProjectDecal with the angle 0</summary>
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString);
    /// <summary>The sound on SND_CHANNEL_BODY2 of the weapon</summary>
    procedure StartBodySound(const AShaderName: AnsiString);
    /// <summary>idPlayer::WeaponFireFeedback of the owner (nothing without one)</summary>
    procedure WeaponFireFeedback(const AWeaponDef: TIdDict);
    /// <summary>idThread::ReturnInt to the thread that runs the event</summary>
    procedure ReturnInt(const AValue: Integer);
    /// <summary>gameLocal.Error</summary>
    procedure Error(const AText: AnsiString);
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.Player;

const
  // MASK_SHOT_RENDERMODEL of Game_local.h
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  SNoWeaponsKey = 'no_Weapons';
  SBleedKey = 'bleed';

constructor TD3WeaponMeleeGameHost.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
  const AWeapon: TD3Entity; const AOwner: TFunc<ID3WeaponOwner>);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AWeapon) then
    raise EArgumentNilException.Create('AWeapon');
  if not Assigned(AOwner) then
    raise EArgumentNilException.Create('AOwner');
  FGame := AGame;
  FWorld := AWorld;
  FWeapon := AWeapon;
  FOwner := AOwner;
end;

function TD3WeaponMeleeGameHost.OwnerEntity: TD3Entity;
var
  LOwner: ID3WeaponOwner;
begin
  Result := nil;
  LOwner := FOwner();
  if Assigned(LOwner) then
    Result := LOwner.GetOwnerEntity;
end;

function TD3WeaponMeleeGameHost.GetTime: Integer;
begin
  Result := FGame.GetTime;
end;

function TD3WeaponMeleeGameHost.TracePoint(const AStart, AEnd: TIdVec3): TD3MeleeHit;
var
  LClip: TD3Clip;
  LEntity, LMaster: TD3Entity;
begin
  Result.Trace := Default(TCollisionTrace);
  Result.Trace.Fraction := 1.0;
  Result.Trace.EndPos := TD3ClipConvert.ToGeo(AEnd);
  Result.Entity := nil;
  LClip := FGame.GetClip;
  if not Assigned(LClip) then
    Exit;
  LClip.TracePoint(Result.Trace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), MASK_SHOT_RENDERMODEL,
    OwnerEntity);
  if Result.Trace.Fraction >= 1.0 then
    Exit;
  // idGameLocal::GetTraceEntity: the master of a bound entity
  LEntity := FGame.GetEntityByNumber(Result.Trace.C.EntityNum);
  if not Assigned(LEntity) then
    Exit;
  LMaster := LEntity.GetBindMaster;
  if Assigned(LMaster) then
    Result.Entity := LMaster
  else
    Result.Entity := LEntity;
end;

function TD3WeaponMeleeGameHost.NoWeapons: Boolean;
var
  LWorldEntity: TD3Entity;
begin
  LWorldEntity := FWorld.GetWorldEntity;
  Result := Assigned(LWorldEntity) and LWorldEntity.SpawnArgs.GetBool(SNoWeaponsKey);
end;

function TD3WeaponMeleeGameHost.IsActorOrAttachment(const AEntity: TObject): Boolean;
begin
  // idPlayer is an idActor in the original
  Result := (AEntity is TD3Actor) or (AEntity is TD3Player) or (AEntity is TD3AFAttachment);
end;

procedure TD3WeaponMeleeGameHost.ApplyImpulse(const AEntity: TObject; const AId: Integer;
  const APoint, AImpulse: TIdVec3);
begin
  TD3Entity(AEntity).ApplyImpulse(AId, APoint, AImpulse);
end;

function TD3WeaponMeleeGameHost.TakesDamage(const AEntity: TObject): Boolean;
begin
  Result := TD3Entity(AEntity).TakeDamage;
end;

procedure TD3WeaponMeleeGameHost.Damage(const AEntity: TObject; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const ALocation: Integer);
var
  LOwner: TD3Entity;
begin
  LOwner := OwnerEntity;
  TD3Entity(AEntity).Damage(LOwner, LOwner, ADir, ADamageDefName, 1.0, ALocation);
end;

function TD3WeaponMeleeGameHost.Bleeds(const AEntity: TObject): Boolean;
begin
  Result := TD3Entity(AEntity).SpawnArgs.GetBool(SBleedKey);
end;

procedure TD3WeaponMeleeGameHost.AddDamageEffect(const AEntity: TObject; const ATrace: TCollisionTrace;
  const AImpulse: TIdVec3; const ADamageDefName: AnsiString);
begin
  TD3Entity(AEntity).AddDamageEffect(ATrace, AImpulse, ADamageDefName);
end;

procedure TD3WeaponMeleeGameHost.ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single;
  const AParallel: Boolean; const ASize: Single; const AMaterial: AnsiString);
begin
  FGame.ProjectDecal(AOrigin, ADir, ADepth, AParallel, ASize, AMaterial, 0);
end;

procedure TD3WeaponMeleeGameHost.StartBodySound(const AShaderName: AnsiString);
var
  LLength: Integer;
begin
  FWeapon.StartSoundShader(AShaderName, D3_SND_CHANNEL_BODY2, 0, LLength);
end;

procedure TD3WeaponMeleeGameHost.WeaponFireFeedback(const AWeaponDef: TIdDict);
var
  LOwner: ID3WeaponOwner;
begin
  // the owner reads the def of its weapon itself
  LOwner := FOwner();
  if Assigned(LOwner) then
    LOwner.WeaponFireFeedback;
end;

procedure TD3WeaponMeleeGameHost.ReturnInt(const AValue: Integer);
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := FGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnInteger(AValue);
end;

procedure TD3WeaponMeleeGameHost.Error(const AText: AnsiString);
begin
  FWorld.Error(AText);
end;

end.
