{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - an actor as the one who shoots           }
{                                                                              }
{  ID3MissileShooter over an idActor: what idAI::LaunchProjectile reads of the }
{  monster. Port of Doom 3 (id Software): game\physics\Physics_Actor.cpp       }
{  (idPhysics_Actor::SetClipModelAxis, the gravity axis).                      }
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
unit DelphiDoom.D3Game.ActorShooter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>
  ///   The actor that shoots. Its gravity is the one of the monster physics (down without it); its yaw comes from
  ///   the caller (the turning state of the AI).
  /// </summary>
  TD3ActorShooter = class(TInterfacedObject, ID3MissileShooter)
  strict private
    FActor: TD3Actor;
    FCurrentYaw: TFunc<Single>;
  public
    /// <summary>The actor (not owned: it owns the missiles that hold this object) and its yaw</summary>
    constructor Create(const AActor: TD3Actor; const ACurrentYaw: TFunc<Single>);
    /// <summary>idPhysics_Actor::GetGravityAxis for a gravity normal (SetClipModelAxis)</summary>
    class function GravityAxis(const AGravityNormal: TIdVec3): TIdMat3; static;
    /// <inheritdoc/>
    function GetEntity: TObject;
    /// <inheritdoc/>
    function GetEntityNumber: Integer;
    /// <inheritdoc/>
    function GetName: AnsiString;
    /// <inheritdoc/>
    function GetEntityDefName: AnsiString;
    /// <inheritdoc/>
    function GetSpawnArgs: TIdDict;
    /// <inheritdoc/>
    function GetOrigin: TIdVec3;
    /// <inheritdoc/>
    function GetBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetAbsBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetGravityNormal: TIdVec3;
    /// <inheritdoc/>
    function GetGravityAxis: TIdMat3;
    /// <inheritdoc/>
    function GetViewAxis: TIdMat3;
    /// <inheritdoc/>
    function GetCurrentYaw: Single;
    /// <inheritdoc/>
    function GetJointWorldTransform(const AJointName: AnsiString; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
    /// <inheritdoc/>
    procedure SetMuzzleFlashParms(const ATimeOffset, ADiversity: Single);
    /// <inheritdoc/>
    procedure BindProjectile(const AProjectile: TObject; const AJointName: AnsiString);
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Physics.Monster;

constructor TD3ActorShooter.Create(const AActor: TD3Actor; const ACurrentYaw: TFunc<Single>);
begin
  inherited Create;
  if not Assigned(AActor) then
    raise EArgumentNilException.Create('AActor');
  FActor := AActor;
  FCurrentYaw := ACurrentYaw;
end;

class function TD3ActorShooter.GravityAxis(const AGravityNormal: TIdVec3): TIdMat3;
var
  LUp, LLeft, LDown: TIdVec3;
begin
  // align clip model to gravity direction
  if (AGravityNormal.Z = -1) or ((AGravityNormal.X = 0) and (AGravityNormal.Y = 0) and (AGravityNormal.Z = 0)) then
    Exit(TIdMat3.Identity);
  LUp := -AGravityNormal;
  LUp.NormalVectors(LLeft, LDown);
  Result := TIdMat3.Create(LLeft, -LDown, LUp);
end;

function TD3ActorShooter.GetEntity: TObject;
begin
  Result := FActor;
end;

function TD3ActorShooter.GetEntityNumber: Integer;
begin
  Result := FActor.EntityNumber;
end;

function TD3ActorShooter.GetName: AnsiString;
begin
  Result := FActor.GetName;
end;

function TD3ActorShooter.GetEntityDefName: AnsiString;
begin
  Result := FActor.GetEntityDefName;
end;

function TD3ActorShooter.GetSpawnArgs: TIdDict;
begin
  Result := FActor.SpawnArgs;
end;

function TD3ActorShooter.GetOrigin: TIdVec3;
begin
  Result := FActor.GetPhysics.GetOrigin;
end;

function TD3ActorShooter.GetBounds: TGeoBounds;
var
  LModel: TD3ClipModel;
begin
  LModel := FActor.GetPhysics.GetClipModel;
  if Assigned(LModel) then
    Result := LModel.Bounds
  else
    Result := TGeoBounds.Make(TGeoVec3.Origin, TGeoVec3.Origin);
end;

function TD3ActorShooter.GetAbsBounds: TGeoBounds;
begin
  Result := TGeoBounds.Make(TD3ClipConvert.ToGeo(FActor.GetPhysics.GetAbsBoundsMin),
    TD3ClipConvert.ToGeo(FActor.GetPhysics.GetAbsBoundsMax));
end;

function TD3ActorShooter.GetGravityNormal: TIdVec3;
begin
  if (FActor.GetPhysics as TObject) is TD3PhysicsMonster then
    Result := TD3PhysicsMonster(FActor.GetPhysics as TObject).GetGravityNormal
  else
    Result := TIdVec3.Create(0, 0, -1);
end;

function TD3ActorShooter.GetGravityAxis: TIdMat3;
begin
  Result := GravityAxis(GetGravityNormal);
end;

function TD3ActorShooter.GetViewAxis: TIdMat3;
begin
  Result := FActor.ViewAxis;
end;

function TD3ActorShooter.GetCurrentYaw: Single;
begin
  Result := 0;
  if Assigned(FCurrentYaw) then
    Result := FCurrentYaw();
end;

function TD3ActorShooter.GetJointWorldTransform(const AJointName: AnsiString; out AOrigin: TIdVec3;
  out AAxis: TIdMat3): Boolean;
var
  LJoint: Integer;
begin
  AOrigin.Zero;
  AAxis := TIdMat3.Identity;
  LJoint := FActor.GetJointHandle(AJointName);
  if LJoint = D3_INVALID_JOINT then
    Exit(False);
  FActor.GetJointWorldTransform(LJoint, AOrigin, AAxis);
  Result := True;
end;

procedure TD3ActorShooter.SetMuzzleFlashParms(const ATimeOffset, ADiversity: Single);
begin
  FActor.SetShaderParm(D3_SHADERPARM_TIMEOFFSET, ATimeOffset);
  // SHADERPARM_DIVERSITY
  FActor.SetShaderParm(D3_SHADERPARM_ACTIVE, ADiversity);
end;

procedure TD3ActorShooter.BindProjectile(const AProjectile: TObject; const AJointName: AnsiString);
begin
  if not (AProjectile is TD3Entity) then
    Exit;
  if AJointName = '' then
    TD3Entity(AProjectile).Bind(FActor, True)
  else
    TD3Entity(AProjectile).BindToJoint(FActor, AJointName, True);
end;

end.
