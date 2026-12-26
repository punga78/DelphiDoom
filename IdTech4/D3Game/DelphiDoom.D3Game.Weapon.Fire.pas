{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the fire and the ammo of idWeapon         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (the keys of GetWeaponDef     }
{  that the fire reads, GetGlobalJointTransform, SetPushVelocity, AmmoInClip,  }
{  ClipSize, Event_UseAmmo, Event_AddToClip, Event_AmmoInClip,                 }
{  Event_AmmoAvailable, Event_TotalAmmoCount, Event_ClipSize and               }
{  Event_LaunchProjectiles of a single player game, with the projectile of     }
{  Event_CreateProjectile that the host keeps). The view model, the script of  }
{  the weapon, the lights, the smoke and the brass are not here.               }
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
unit DelphiDoom.D3Game.Weapon.Fire;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.Weapon.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The fire of a weapon of the player: the ammo of the clip and of the inventory, the projectiles of
  ///   <c>launchProjectiles</c> from the view of the player (or from the barrel of the view model) with the spread
  ///   (two random numbers per projectile, after the one of the shader parms), the kick of the muzzle.
  ///   <para>The first projectile is the one of Event_CreateProjectile if the host holds one (a grenade in the
  ///   hand: no spawn, so no random numbers of a spawn), the others are spawned by the launch.</para>
  /// </summary>
  TD3WeaponFire = class
  strict private
    FWorld: ID3ShotWorld;
    FHost: ID3WeaponHost;
    FClassName: AnsiString;
    FProjectileDefName: AnsiString;
    FLaunchFromBarrel: Boolean;
    FAmmoType: Integer;
    FAmmoRequired: Integer;
    FClipSize: Integer;
    FAmmoClip: Integer;
    FLowAmmo: Integer;
    FPowerAmmo: Boolean;
    FSilentFire: Boolean;
    FMuzzleKickTime: Integer;
    FMuzzleKickMaxTime: Integer;
    FBrassDelay: Integer;
    FBarrelJointView: Integer;
    FKickEndTime: Integer;
    FLightOn: Boolean;
    FWeaponSmokeStartTime: Integer;
    FPushVelocity: TIdVec3;
    FMuzzleOrigin: TIdVec3;
    FMuzzleAxis: TIdMat3;
    FPlayerViewOrigin: TIdVec3;
    FPlayerViewAxis: TIdMat3;
    FViewWeaponOrigin: TIdVec3;
    FViewWeaponAxis: TIdMat3;
  public
    /// <summary>A weapon with no def: no projectile, no ammo</summary>
    constructor Create(const AWorld: ID3ShotWorld; const AHost: ID3WeaponHost);
    /// <summary>
    ///   The keys of idWeapon::GetWeaponDef that the fire reads: <c>ammoRequired</c>, <c>clipSize</c>,
    ///   <c>lowAmmo</c>, <c>silent_fire</c>, <c>powerAmmo</c>, <c>muzzle_kick_time</c>, <c>muzzle_kick_maxtime</c>,
    ///   <c>ejectBrassDelay</c>, <c>def_projectile</c> (with <c>launchFromBarrel</c> of its entityDef); the number of
    ///   the kind of ammo (idWeapon::GetAmmoNumForName of <c>ammoType</c>) and the joint <c>barrel</c> of the view
    ///   model come from the caller. The clip starts with <c>AAmmoInClip</c>.
    /// </summary>
    procedure ReadWeaponDef(const AClassName: AnsiString; const AWeaponDef: TIdDict; const AAmmoType,
      ABarrelJoint, AAmmoInClip: Integer);
    /// <summary>
    ///   The members of idWeapon::Save that change after GetWeaponDef (T33): the clip, the end of the kick, the light,
    ///   the smoke, the push and the places of the muzzle, the view of the player and the view weapon
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same members, over a fire that read the same def</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>
    ///   idWeapon::GetGlobalJointTransform: the joint of the view model (or of the world model) in world space;
    ///   false and the origin and the axis of the view weapon for no such joint
    /// </summary>
    function GetGlobalJointTransform(const AViewModel: Boolean; const AJoint: Integer; out AOffset: TIdVec3;
      out AAxis: TIdMat3): Boolean;
    /// <summary>
    ///   idWeapon::Event_LaunchProjectiles: nothing if the weapon is hidden, has no projectile (a warning), no ammo
    ///   or an empty clip; else it takes the ammo, wakes up the monsters, sets the shader parms of the gun, aims from
    ///   the view (or the barrel), kicks, and launches the projectiles with the spread, the first one started inside
    ///   the box of the player
    /// </summary>
    procedure LaunchProjectiles(const ANumProjectiles: Integer; const ASpread, AFuseOffset, ALaunchPower: Single;
      ADamagePower: Single);
    /// <summary>idWeapon::Event_UseAmmo</summary>
    procedure UseAmmo(const AAmount: Integer);
    /// <summary>idWeapon::Event_AddToClip</summary>
    procedure AddToClip(const AAmount: Integer);
    /// <summary>idWeapon::AmmoInClip</summary>
    function AmmoInClip: Integer;
    /// <summary>idWeapon::Event_AmmoAvailable</summary>
    function AmmoAvailable: Integer;
    /// <summary>idWeapon::Event_TotalAmmoCount</summary>
    function TotalAmmoCount: Integer;
    /// <summary>idWeapon::ClipSize</summary>
    function ClipSize: Integer;
    /// <summary>idWeapon::LowAmmo</summary>
    function LowAmmo: Integer;
    /// <summary>idWeapon::SetPushVelocity</summary>
    procedure SetPushVelocity(const APushVelocity: TIdVec3);
    /// <summary>playerViewOrigin and playerViewAxis (idPlayer::UpdateWeapon gives them before the script runs)</summary>
    procedure SetPlayerView(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>viewWeaponOrigin and viewWeaponAxis (the place of the view model)</summary>
    procedure SetViewWeapon(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>lightOn: the muzzle light is already on</summary>
    property LightOn: Boolean read FLightOn write FLightOn;
    /// <summary>kick_endtime</summary>
    property KickEndTime: Integer read FKickEndTime;
    /// <summary>muzzleOrigin</summary>
    property MuzzleOrigin: TIdVec3 read FMuzzleOrigin;
    /// <summary>muzzleAxis</summary>
    property MuzzleAxis: TIdMat3 read FMuzzleAxis;
    /// <summary>weaponSmokeStartTime</summary>
    property WeaponSmokeStartTime: Integer read FWeaponSmokeStartTime;
    /// <summary>The kind of ammo</summary>
    property AmmoType: Integer read FAmmoType;
    /// <summary>The entityDef of the projectile; empty with none</summary>
    property ProjectileDefName: AnsiString read FProjectileDefName;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipConvert;

const
  SNoProjectile = 'No projectile defined on ''%s''';
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  // MS2SEC
  MS_TO_SEC: Single = 0.001;
  // SEC2MS
  SEC_TO_MS: Single = 1000.0;
  FULL_CIRCLE: Single = 360.0;
  MUZZLE_FORWARD: Single = 2.0;
  INVALID_JOINT = -1;

// idBounds::operator-( idBounds )
function Shrink(const AOwner, AProjectile: TGeoBounds): TGeoBounds;
begin
  Result := TGeoBounds.Make(
    TGeoVec3.Make(AOwner.Mins.X + AProjectile.Maxs.X, AOwner.Mins.Y + AProjectile.Maxs.Y,
      AOwner.Mins.Z + AProjectile.Maxs.Z),
    TGeoVec3.Make(AOwner.Maxs.X + AProjectile.Mins.X, AOwner.Maxs.Y + AProjectile.Mins.Y,
      AOwner.Maxs.Z + AProjectile.Mins.Z));
end;

constructor TD3WeaponFire.Create(const AWorld: ID3ShotWorld; const AHost: ID3WeaponHost);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AHost) then
    raise EArgumentNilException.Create('AHost');
  FWorld := AWorld;
  FHost := AHost;
  FBarrelJointView := INVALID_JOINT;
  FMuzzleAxis := TIdMat3.Identity;
  FPlayerViewAxis := TIdMat3.Identity;
  FViewWeaponAxis := TIdMat3.Identity;
end;

procedure TD3WeaponFire.ReadWeaponDef(const AClassName: AnsiString; const AWeaponDef: TIdDict; const AAmmoType,
  ABarrelJoint, AAmmoInClip: Integer);
var
  LProjectileDef: TIdDict;
begin
  FClassName := AClassName;
  FAmmoType := AAmmoType;
  FAmmoRequired := AWeaponDef.GetInt('ammoRequired');
  FClipSize := AWeaponDef.GetInt('clipSize');
  FLowAmmo := AWeaponDef.GetInt('lowAmmo');
  FSilentFire := AWeaponDef.GetBool('silent_fire');
  FPowerAmmo := AWeaponDef.GetBool('powerAmmo');
  // SEC2MS is idMath::FtoiFast: round to nearest
  FMuzzleKickTime := TIdMath.FtoiFast(AWeaponDef.GetFloat('muzzle_kick_time') * SEC_TO_MS);
  FMuzzleKickMaxTime := TIdMath.FtoiFast(AWeaponDef.GetFloat('muzzle_kick_maxtime') * SEC_TO_MS);
  FBrassDelay := AWeaponDef.GetInt('ejectBrassDelay', '0');
  FBarrelJointView := ABarrelJoint;
  FProjectileDefName := AWeaponDef.GetString('def_projectile');
  FLaunchFromBarrel := False;
  if FProjectileDefName <> '' then
  begin
    LProjectileDef := FWorld.FindEntityDefDict(FProjectileDefName);
    if Assigned(LProjectileDef) then
      FLaunchFromBarrel := LProjectileDef.GetBool('launchFromBarrel')
    else
      FProjectileDefName := '';
  end;
  FAmmoClip := AAmmoInClip;
end;

function TD3WeaponFire.GetGlobalJointTransform(const AViewModel: Boolean; const AJoint: Integer;
  out AOffset: TIdVec3; out AAxis: TIdMat3): Boolean;
var
  LModelOrigin: TIdVec3;
  LModelAxis: TIdMat3;
begin
  AOffset.Zero;
  AAxis := TIdMat3.Identity;
  if AViewModel then
  begin
    // view model
    if FHost.GetViewJointTransform(AJoint, AOffset, AAxis) then
    begin
      AOffset := AOffset * FViewWeaponAxis + FViewWeaponOrigin;
      AAxis := AAxis * FViewWeaponAxis;
      Exit(True);
    end;
  end
  else if FHost.GetWorldJointTransform(AJoint, AOffset, AAxis, LModelOrigin, LModelAxis) then
  begin
    // world model
    AOffset := LModelOrigin + AOffset * LModelAxis;
    AAxis := AAxis * LModelAxis;
    Exit(True);
  end;
  AOffset := FViewWeaponOrigin;
  AAxis := FViewWeaponAxis;
  Result := False;
end;

procedure TD3WeaponFire.LaunchProjectiles(const ANumProjectiles: Integer; const ASpread, AFuseOffset,
  ALaunchPower: Single; ADamagePower: Single);
var
  LProjectile: ID3MissileProjectile;
  LIndex, LAmmoAvail, LAmount, LTime: Integer;
  LDir, LStart, LMuzzlePos: TIdVec3;
  LAngle, LSpin, LDistance, LSpreadRad, LRandom, LDiversity: Single;
  LTrace: TD3ShotTrace;
  LOwnerBounds, LProjectileBounds: TGeoBounds;
begin
  if FHost.IsHidden then
    Exit;

  if FProjectileDefName = '' then
  begin
    FWorld.Warning(AnsiString(Format(SNoProjectile, [string(FClassName)])));
    Exit;
  end;

  // check if we're out of ammo or the clip is empty
  LAmmoAvail := FHost.HasAmmo(FAmmoType, FAmmoRequired);
  if (LAmmoAvail = 0) or ((FClipSize <> 0) and (FAmmoClip <= 0)) then
    Exit;

  // if this is a power ammo weapon ( currently only the bfg ) then make sure
  // we only fire as much power as available in each clip
  if FPowerAmmo then
  begin
    // power comes in as a float from zero to max
    ADamagePower := Trunc(ADamagePower) + 1;
    if ADamagePower > FAmmoClip then
      ADamagePower := FAmmoClip;
  end;

  // the amount is a float converted to int, as in the original
  if FPowerAmmo then
    LAmount := Trunc(ADamagePower)
  else
    LAmount := FAmmoRequired;
  FHost.UseAmmo(FAmmoType, LAmount);
  if (FClipSize <> 0) and (FAmmoRequired <> 0) then
  begin
    if FPowerAmmo then
      FAmmoClip := Trunc(FAmmoClip - ADamagePower)
    else
      Dec(FAmmoClip);
  end;

  if not FSilentFire then
    // wake up nearby monsters
    FHost.AlertMonsters;

  // set the shader parm to the time of last projectile firing,
  // which the gun material shaders can reference for single shot barrel glows, etc
  LTime := FWorld.GetTime;
  LDiversity := FWorld.CRandomFloat;
  FHost.SetFireShaderParms(LDiversity, -(LTime * MS_TO_SEC));

  // calculate the muzzle position
  if (FBarrelJointView <> INVALID_JOINT) and FLaunchFromBarrel then
    // there is an explicit joint for the muzzle
    GetGlobalJointTransform(True, FBarrelJointView, FMuzzleOrigin, FMuzzleAxis)
  else
  begin
    // go straight out of the view
    FMuzzleOrigin := FPlayerViewOrigin;
    FMuzzleAxis := FPlayerViewAxis;
  end;

  // add some to the kick time, incrementally moving repeat firing weapons back
  if FKickEndTime < LTime then
    FKickEndTime := LTime;
  Inc(FKickEndTime, FMuzzleKickTime);
  if FKickEndTime > LTime + FMuzzleKickMaxTime then
    FKickEndTime := LTime + FMuzzleKickMaxTime;

  LOwnerBounds := FHost.GetOwnerAbsBounds;

  FHost.AddProjectilesFired(ANumProjectiles);

  LSpreadRad := ASpread * ID_DEG2RAD;
  LMuzzlePos.Zero;
  for LIndex := 0 to ANumProjectiles - 1 do
  begin
    // the two numbers in the order of the original
    LRandom := FWorld.RandomFloat;
    LAngle := TIdMath.Sin(LSpreadRad * LRandom);
    LRandom := FWorld.RandomFloat;
    LSpin := Single(FULL_CIRCLE * ID_DEG2RAD) * LRandom;
    LDir := FPlayerViewAxis.Rows[0] + FPlayerViewAxis.Rows[2] * (LAngle * TIdMath.Sin(LSpin)) -
      FPlayerViewAxis.Rows[1] * (LAngle * TIdMath.Cos(LSpin));
    LDir.Normalize;

    // the projectile of createProjectile (only the first one), else a new one
    LProjectile := FHost.TakeHeldProjectile;
    if not Assigned(LProjectile) then
      LProjectile := FWorld.SpawnProjectile(FProjectileDefName);
    LProjectile.CreateAt(FHost.GetOwner, FMuzzleOrigin, LDir);

    LProjectileBounds := LProjectile.GetBounds.Rotate(TD3ClipConvert.ToGeo(LProjectile.GetAxis));

    // make sure the projectile starts inside the bounding box of the owner
    if LIndex = 0 then
    begin
      LMuzzlePos := FMuzzleOrigin + FPlayerViewAxis.Rows[0] * MUZZLE_FORWARD;
      if Shrink(LOwnerBounds, LProjectileBounds).RayIntersection(TD3ClipConvert.ToGeo(LMuzzlePos),
        TD3ClipConvert.ToGeo(FPlayerViewAxis.Rows[0]), LDistance) then
        LStart := LMuzzlePos + LDistance * FPlayerViewAxis.Rows[0]
      else
        LStart := TD3ClipConvert.ToId(LOwnerBounds.GetCenter);
      LTrace := FWorld.Translation(LStart, LMuzzlePos, LProjectile.GetClipModel, LProjectile.GetClipModelAxis,
        MASK_SHOT_RENDERMODEL, FHost.GetOwner);
      LMuzzlePos := LTrace.EndPos;
    end;

    LProjectile.Launch(LMuzzlePos, LDir, FPushVelocity, AFuseOffset, ALaunchPower, ADamagePower);
  end;

  // toss the brass
  FHost.PostEjectBrass(FBrassDelay);

  // add the light for the muzzleflash
  if not FLightOn then
    FHost.MuzzleFlashLight;

  FHost.WeaponFireFeedback;

  // reset muzzle smoke
  FWeaponSmokeStartTime := LTime;
end;

procedure TD3WeaponFire.UseAmmo(const AAmount: Integer);
var
  LAmount: Integer;
begin
  if FPowerAmmo then
    LAmount := AAmount
  else
    LAmount := AAmount * FAmmoRequired;
  FHost.UseAmmo(FAmmoType, LAmount);
  if (FClipSize <> 0) and (FAmmoRequired <> 0) then
  begin
    Dec(FAmmoClip, LAmount);
    if FAmmoClip < 0 then
      FAmmoClip := 0;
  end;
end;

procedure TD3WeaponFire.AddToClip(const AAmount: Integer);
var
  LAmmoAvail: Integer;
begin
  Inc(FAmmoClip, AAmount);
  if FAmmoClip > FClipSize then
    FAmmoClip := FClipSize;

  LAmmoAvail := FHost.HasAmmo(FAmmoType, FAmmoRequired);
  if FAmmoClip > LAmmoAvail then
    FAmmoClip := LAmmoAvail;
end;

function TD3WeaponFire.AmmoInClip: Integer;
begin
  Result := FAmmoClip;
end;

function TD3WeaponFire.AmmoAvailable: Integer;
begin
  Result := FHost.HasAmmo(FAmmoType, FAmmoRequired);
end;

function TD3WeaponFire.TotalAmmoCount: Integer;
begin
  Result := FHost.HasAmmo(FAmmoType, 1);
end;

function TD3WeaponFire.ClipSize: Integer;
begin
  Result := FClipSize;
end;

function TD3WeaponFire.LowAmmo: Integer;
begin
  Result := FLowAmmo;
end;

procedure TD3WeaponFire.SetPushVelocity(const APushVelocity: TIdVec3);
begin
  FPushVelocity := APushVelocity;
end;

procedure TD3WeaponFire.SetPlayerView(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FPlayerViewOrigin := AOrigin;
  FPlayerViewAxis := AAxis;
end;

procedure TD3WeaponFire.SetViewWeapon(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FViewWeaponOrigin := AOrigin;
  FViewWeaponAxis := AAxis;
end;

procedure TD3WeaponFire.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteInt(FAmmoClip);
  ASave.WriteInt(FKickEndTime);
  ASave.WriteBool(FLightOn);
  ASave.WriteInt(FWeaponSmokeStartTime);
  ASave.WriteVec3(FPushVelocity);
  ASave.WriteVec3(FMuzzleOrigin);
  ASave.WriteMat3(FMuzzleAxis);
  ASave.WriteVec3(FPlayerViewOrigin);
  ASave.WriteMat3(FPlayerViewAxis);
  ASave.WriteVec3(FViewWeaponOrigin);
  ASave.WriteMat3(FViewWeaponAxis);
end;

procedure TD3WeaponFire.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FAmmoClip := ARestore.ReadInt;
  FKickEndTime := ARestore.ReadInt;
  FLightOn := ARestore.ReadBool;
  FWeaponSmokeStartTime := ARestore.ReadInt;
  FPushVelocity := ARestore.ReadVec3;
  FMuzzleOrigin := ARestore.ReadVec3;
  FMuzzleAxis := ARestore.ReadMat3;
  FPlayerViewOrigin := ARestore.ReadVec3;
  FPlayerViewAxis := ARestore.ReadMat3;
  FViewWeaponOrigin := ARestore.ReadVec3;
  FViewWeaponAxis := ARestore.ReadMat3;
end;

end.
