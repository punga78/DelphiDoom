{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the game as the shots see it             }
{                                                                              }
{  ID3ShotWorld over the game of the entities: the time and the random numbers }
{  of gameLocal, the spawn of the projectiles, the translations of the clip    }
{  with idGameLocal::GetTraceEntity, the aim of idActor::GetAIAimTargets.      }
{  Port of Doom 3 (id Software): game\Game_local.cpp (GetTraceEntity),         }
{  game\Actor.cpp (GetAIAimTargets, EyeOffset).                                }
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
unit DelphiDoom.D3Game.ShotWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>
  ///   The game of the entities as the shots see it. An actor is aimed at its eyes (<c>eye_height</c>, else 6 below
  ///   the top of its box: the eyes of the idle animation of idActor::SetupBody are not ported) and between them and
  ///   its body; the player at the centre of its box (idPlayer::GetAIAimTargets reads joints that the reduced
  ///   player has not).
  /// </summary>
  TD3GameShotWorld = class(TInterfacedObject, ID3ShotWorld)
  strict private
    FGame: ID3EntityGame;
    FWorld: ID3EntityWorld;
    class function AbsBoundsOf(const AEntity: TD3Entity): TGeoBounds; static;
  public
    /// <summary>The shots of a game; both must be given</summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
    /// <inheritdoc/>
    function GetTime: Integer;
    /// <inheritdoc/>
    function RandomFloat: Single;
    /// <inheritdoc/>
    function CRandomFloat: Single;
    /// <inheritdoc/>
    function SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
    /// <inheritdoc/>
    function FindEntityDefDict(const ADefName: AnsiString): TIdDict;
    /// <inheritdoc/>
    function Translation(const AStart, AEnd: TIdVec3; const AModel: TObject; const AAxis: TIdMat3;
      const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
    /// <inheritdoc/>
    function CreateBoxModel(const ABounds: TGeoBounds): TObject;
    /// <inheritdoc/>
    function DescribeTarget(const AEntity: TObject): TD3AimTarget;
    /// <inheritdoc/>
    procedure Warning(const AText: AnsiString);
    /// <inheritdoc/>
    procedure Error(const AText: AnsiString);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.ProjectileHandle, DelphiDoom.D3Game.Actor,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Physics.Monster;

const
  SCouldNotSpawn = 'Could not spawn entityDef ''%s''';
  SNotAProjectile = '''%s'' is not an idProjectile';
  SClassName = 'classname';
  EYE_BELOW_TOP: Single = 6.0;
  HALF: Single = 0.5;

constructor TD3GameShotWorld.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FGame := AGame;
  FWorld := AWorld;
end;

function TD3GameShotWorld.GetTime: Integer;
begin
  Result := FGame.GetTime;
end;

function TD3GameShotWorld.RandomFloat: Single;
begin
  Result := FGame.RandomFloat;
end;

function TD3GameShotWorld.CRandomFloat: Single;
begin
  Result := FGame.CRandomFloat;
end;

function TD3GameShotWorld.SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  LEntity := nil;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue(SClassName, ADefName);
    FGame.SpawnEntityDef(LArgs, LEntity);
  finally
    LArgs.Free;
  end;
  if not Assigned(LEntity) then
    FWorld.Error(AnsiString(Format(SCouldNotSpawn, [string(ADefName)])));
  if not (LEntity is TD3Projectile) then
    FWorld.Error(AnsiString(Format(SNotAProjectile, [string(LEntity.SpawnArgs.GetString(SClassName))])));
  Result := TD3ProjectileHandle.Create(FGame, TD3Projectile(LEntity));
end;

function TD3GameShotWorld.FindEntityDefDict(const ADefName: AnsiString): TIdDict;
var
  LDef: ID3EntityDef;
begin
  LDef := FWorld.FindEntityDef(ADefName);
  if Assigned(LDef) then
    Result := LDef.GetDict
  else
    Result := nil;
end;

function TD3GameShotWorld.Translation(const AStart, AEnd: TIdVec3; const AModel: TObject; const AAxis: TIdMat3;
  const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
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
  LClip.Translation(LTrace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), TD3ClipModel(AModel),
    TD3ClipConvert.ToGeo(AAxis), AContentMask, APassEntity);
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

function TD3GameShotWorld.CreateBoxModel(const ABounds: TGeoBounds): TObject;
var
  LTraceModel: TTraceModel;
  LClip: TD3Clip;
begin
  LClip := FGame.GetClip;
  if not Assigned(LClip) then
    Exit(nil);
  LTraceModel := TTraceModel.CreateBox(ABounds);
  try
    Result := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
end;

class function TD3GameShotWorld.AbsBoundsOf(const AEntity: TD3Entity): TGeoBounds;
begin
  Result := TGeoBounds.Make(TD3ClipConvert.ToGeo(AEntity.GetPhysics.GetAbsBoundsMin),
    TD3ClipConvert.ToGeo(AEntity.GetPhysics.GetAbsBoundsMax));
end;

function TD3GameShotWorld.DescribeTarget(const AEntity: TObject): TD3AimTarget;
var
  LEntity: TD3Entity;
  LModel: TD3ClipModel;
  LOrigin, LGravityNormal, LBoundsCenter: TIdVec3;
  LEyeHeight: Single;
begin
  Result := Default(TD3AimTarget);
  Result.Entity := AEntity;
  if not (AEntity is TD3Entity) then
    Exit;
  LEntity := TD3Entity(AEntity);
  Result.AbsBounds := AbsBoundsOf(LEntity);
  if LEntity is TD3Player then
  begin
    // idPlayer is an idActor: its two points are the chest and head joints, here the centre of the box
    Result.IsActor := True;
    Result.HeadPos := TD3ClipConvert.ToId(Result.AbsBounds.GetCenter);
    Result.ChestPos := Result.HeadPos;
  end
  else if LEntity is TD3Actor then
  begin
    Result.IsActor := True;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LModel := LEntity.GetPhysics.GetClipModel;
    LBoundsCenter.Zero;
    if Assigned(LModel) then
      LBoundsCenter := TD3ClipConvert.ToId(LModel.Bounds.GetCenter);
    if not LEntity.SpawnArgs.GetFloat('eye_height', '0', LEyeHeight) then
    begin
      LEyeHeight := 0;
      if Assigned(LModel) then
        LEyeHeight := LModel.Bounds.Maxs.Z - EYE_BELOW_TOP;
    end;
    if (LEntity.GetPhysics as TObject) is TD3PhysicsMonster then
      LGravityNormal := TD3PhysicsMonster(LEntity.GetPhysics as TObject).GetGravityNormal
    else
      LGravityNormal := TIdVec3.Create(0, 0, -1);
    // idActor::GetAIAimTargets with idActor::EyeOffset
    Result.HeadPos := LOrigin + LGravityNormal * -LEyeHeight;
    Result.ChestPos := (Result.HeadPos + LOrigin + LBoundsCenter) * HALF;
  end;
end;

procedure TD3GameShotWorld.Warning(const AText: AnsiString);
begin
  FGame.Warning(AText);
end;

procedure TD3GameShotWorld.Error(const AText: AnsiString);
begin
  FWorld.Error(AText);
end;

end.
