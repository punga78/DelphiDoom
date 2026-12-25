{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the melee of idWeapon                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (Event_Melee, the melee part  }
{  of Clear, InitWorldModel and GetWeaponDef, the strike members of Save and   }
{  Restore). The weapon stealing of multiplayer, the powerups (berserk: the    }
{  modifiers are 1) and g_debugWeapon are not ported.                          }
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
unit DelphiDoom.D3Game.Weapon.Melee;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.Weapon.Melee.Intf;

type
  /// <summary>
  ///   The melee of a weapon (the fists, the flashlight, the chainsaw): <c>Melee</c> traces <c>melee_distance</c>
  ///   along the view, pushes and hurts what it hits with <c>def_melee</c>, plays the sound of the surface and leaves
  ///   a decal at most every 200 ms, and keeps where the strike smoke starts.
  /// </summary>
  TD3WeaponMelee = class
  strict private
    FHost: ID3WeaponMeleeHost;
    FMeleeDef: TIdDict;
    FMeleeDefName: AnsiString;
    FMeleeDistance: Single;
    FStrikeSmokeStartTime: Integer;
    FStrikePos: TIdVec3;
    FStrikeAxis: TIdMat3;
    FNextStrikeFx: Integer;
    FSwings: Integer;
    FHits: Integer;
    FDamages: Integer;
    FStrikes: Integer;
    procedure StrikeSurface(const AHit: TD3MeleeHit; const AWeaponDef: TIdDict; var AHitSound: AnsiString);
  public
    /// <summary>EArgumentNilException when the host is nil</summary>
    constructor Create(const AHost: ID3WeaponMeleeHost);
    /// <summary>The part of idWeapon::Clear and InitWorldModel: no melee def, no strike</summary>
    procedure Clear;
    /// <summary>
    ///   The part of idWeapon::GetWeaponDef: <c>melee_distance</c> and <c>def_melee</c> of the weapon, with the dict
    ///   of the melee def (nil: the weapon has none; the caller has checked that a name has a def); the strike is
    ///   cleared
    /// </summary>
    procedure ReadWeaponDef(const AWeaponDef: TIdDict; const AMeleeDef: TIdDict);
    /// <summary>
    ///   idWeapon::Event_Melee: 1 when an entity that takes damage was hit, else 0 (also returned to the thread); a
    ///   weapon with no melee def is the error of the game. <c>AMuzzleAxis</c> turns the <c>kickDir</c> of the def.
    /// </summary>
    function Melee(const AViewOrigin: TIdVec3; const AViewAxis, AMuzzleAxis: TIdMat3; const AWeaponDef: TIdDict)
      : Integer;
    /// <summary>
    ///   The strike smoke of idWeapon::PresentWeapon has ended (EmitSmoke gave false): strikeSmokeStartTime = 0
    /// </summary>
    procedure EndStrikeSmoke;
    /// <summary>meleeDefName ('' for none)</summary>
    property MeleeDefName: AnsiString read FMeleeDefName;
    /// <summary>meleeDistance</summary>
    property MeleeDistance: Single read FMeleeDistance;
    /// <summary>strikeSmokeStartTime: 0 for no strike smoke</summary>
    property StrikeSmokeStartTime: Integer read FStrikeSmokeStartTime;
    /// <summary>strikePos</summary>
    property StrikePos: TIdVec3 read FStrikePos;
    /// <summary>strikeAxis</summary>
    property StrikeAxis: TIdMat3 read FStrikeAxis;
    /// <summary>nextStrikeFx: no decal and no sound of a surface before it</summary>
    property NextStrikeFx: Integer read FNextStrikeFx;
    /// <summary>The calls of Melee (a count for the summaries)</summary>
    property Swings: Integer read FSwings;
    /// <summary>The melees that hit an entity (a count for the summaries)</summary>
    property Hits: Integer read FHits;
    /// <summary>The melees that hit an entity that takes damage (a count for the summaries)</summary>
    property Damages: Integer read FDamages;
    /// <summary>The strikes on a surface that does not bleed (a count for the summaries)</summary>
    property Strikes: Integer read FStrikes;
    /// <summary>
    ///   The part of idWeapon::Save: meleeDistance, meleeDefName, strikeSmokeStartTime, strikePos, strikeAxis,
    ///   nextStrikeFx, then the four counts of the port
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The restore of <c>SaveTo</c> after <c>ReadWeaponDef</c> of the same weapon: a name of a melee def that is not
    ///   the one of the weapon is an error of the restore
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.SurfaceTypes;

const
  SNoMeleeDef = 'No meleeDef on ''%s''';
  SSaveMeleeDef = 'idWeapon::Restore: the melee def ''%s'' is not the one of the weapon (''%s'')';
  SMissSound = 'snd_miss';
  SHitSound = 'snd_hit';
  SMetalSound = 'snd_metal';
  SSoundPrefix = 'snd_';
  SStrikeDecal = 'mtr_strike';
  // the decal of a strike: depth 8, size 6, parallel; at most one every 200 ms
  STRIKE_DECAL_DEPTH: Single = 8.0;
  STRIKE_DECAL_SIZE: Single = 6.0;
  STRIKE_FX_DELAY = 200;
  // idAnimatedEntity::GetDefaultSurfaceType of the weapon
  SURFTYPE_NONE = 0;
  SURFTYPE_METAL = 1;

constructor TD3WeaponMelee.Create(const AHost: ID3WeaponMeleeHost);
begin
  inherited Create;
  if not Assigned(AHost) then
    raise EArgumentNilException.Create('AHost');
  FHost := AHost;
  Clear;
end;

procedure TD3WeaponMelee.Clear;
begin
  FMeleeDef := nil;
  FMeleeDefName := '';
  FMeleeDistance := 0.0;
  FStrikeSmokeStartTime := 0;
  FStrikePos.Zero;
  FStrikeAxis := TIdMat3.Identity;
  FNextStrikeFx := 0;
end;

procedure TD3WeaponMelee.ReadWeaponDef(const AWeaponDef: TIdDict; const AMeleeDef: TIdDict);
begin
  FStrikeSmokeStartTime := 0;
  FStrikePos.Zero;
  FStrikeAxis := TIdMat3.Identity;
  FNextStrikeFx := 0;
  FMeleeDistance := AWeaponDef.GetFloat('melee_distance');
  FMeleeDefName := AWeaponDef.GetString('def_melee');
  FMeleeDef := AMeleeDef;
end;

procedure TD3WeaponMelee.EndStrikeSmoke;
begin
  FStrikeSmokeStartTime := 0;
end;

procedure TD3WeaponMelee.StrikeSurface(const AHit: TD3MeleeHit; const AWeaponDef: TIdDict;
  var AHitSound: AnsiString);
var
  LType: Integer;
  LMaterialType, LDecal: AnsiString;
begin
  LType := TD3SurfaceTypes.OfMaterialOr(AHit.Trace.C.Material, SURFTYPE_NONE);
  if LType = SURFTYPE_NONE then
    LType := SURFTYPE_METAL;
  LMaterialType := TD3SurfaceTypes.Name(LType);

  // start impact sound based on material type
  AHitSound := FMeleeDef.GetString(SSoundPrefix + LMaterialType);
  if AHitSound = '' then
    AHitSound := FMeleeDef.GetString(SMetalSound);

  if FHost.GetTime > FNextStrikeFx then
  begin
    // project decal
    LDecal := AWeaponDef.GetString(SStrikeDecal);
    if LDecal <> '' then
      FHost.ProjectDecal(TD3ClipConvert.ToId(AHit.Trace.C.Point), -TD3ClipConvert.ToId(AHit.Trace.C.Normal),
        STRIKE_DECAL_DEPTH, True, STRIKE_DECAL_SIZE, LDecal);
    FNextStrikeFx := FHost.GetTime + STRIKE_FX_DELAY;
  end
  else
    AHitSound := '';

  Inc(FStrikes);
  FStrikeSmokeStartTime := FHost.GetTime;
  FStrikePos := TD3ClipConvert.ToId(AHit.Trace.C.Point);
  FStrikeAxis := -TD3ClipConvert.ToId(AHit.Trace.EndAxis);
end;

function TD3WeaponMelee.Melee(const AViewOrigin: TIdVec3; const AViewAxis, AMuzzleAxis: TIdMat3;
  const AWeaponDef: TIdDict): Integer;
var
  LHit: TD3MeleeHit;
  LEnd, LImpulse, LKickDir, LGlobalKickDir: TIdVec3;
  LHitSound: AnsiString;
  LPush: Single;
begin
  if not Assigned(FMeleeDef) then
    FHost.Error(AnsiString(Format(SNoMeleeDef, [string(AWeaponDef.GetString('classname'))])));

  Inc(FSwings);
  LEnd := AViewOrigin + AViewAxis.Rows[0] * FMeleeDistance;
  LHit := FHost.TracePoint(AViewOrigin, LEnd);
  if LHit.Trace.Fraction >= 1.0 then
    LHit.Entity := nil;

  Result := 0;
  LHitSound := FMeleeDef.GetString(SMissSound);

  if Assigned(LHit.Entity) then
  begin
    Inc(FHits);
    LPush := FMeleeDef.GetFloat('push');
    LImpulse := TD3ClipConvert.ToId(LHit.Trace.C.Normal) * (-LPush);

    if FHost.NoWeapons and FHost.IsActorOrAttachment(LHit.Entity) then
    begin
      // no sound and no feedback, as the original
      FHost.ReturnInt(0);
      Exit;
    end;

    FHost.ApplyImpulse(LHit.Entity, LHit.Trace.C.Id, TD3ClipConvert.ToId(LHit.Trace.C.Point), LImpulse);

    if FHost.TakesDamage(LHit.Entity) then
    begin
      LKickDir := FMeleeDef.GetVector('kickDir', '0 0 0');
      LGlobalKickDir := AMuzzleAxis * LKickDir;
      // the id of the contact as the location, as the original (not CLIPMODEL_ID_TO_JOINT_HANDLE)
      FHost.Damage(LHit.Entity, LGlobalKickDir, FMeleeDefName, LHit.Trace.C.Id);
      Inc(FDamages);
      Result := 1;
    end;

    if AWeaponDef.GetBool('impact_damage_effect') then
    begin
      if FHost.Bleeds(LHit.Entity) then
      begin
        LHitSound := FMeleeDef.GetString(SHitSound);
        FHost.AddDamageEffect(LHit.Entity, LHit.Trace, LImpulse, FMeleeDef.GetString('classname'));
      end
      else
        StrikeSurface(LHit, AWeaponDef, LHitSound);
    end;
  end;

  if LHitSound <> '' then
    FHost.StartBodySound(LHitSound);

  FHost.ReturnInt(Result);
  FHost.WeaponFireFeedback(AWeaponDef);
end;

procedure TD3WeaponMelee.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FMeleeDistance);
  ASave.WriteString(FMeleeDefName);
  ASave.WriteInt(FStrikeSmokeStartTime);
  ASave.WriteVec3(FStrikePos);
  ASave.WriteMat3(FStrikeAxis);
  ASave.WriteInt(FNextStrikeFx);
  ASave.WriteInt(FSwings);
  ASave.WriteInt(FHits);
  ASave.WriteInt(FDamages);
  ASave.WriteInt(FStrikes);
end;

procedure TD3WeaponMelee.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LName: AnsiString;
begin
  FMeleeDistance := ARestore.ReadFloat;
  LName := ARestore.ReadString;
  if LName <> FMeleeDefName then
    ARestore.Error(AnsiString(Format(SSaveMeleeDef, [string(LName), string(FMeleeDefName)])));
  FStrikeSmokeStartTime := ARestore.ReadInt;
  FStrikePos := ARestore.ReadVec3;
  FStrikeAxis := ARestore.ReadMat3;
  FNextStrikeFx := ARestore.ReadInt;
  FSwings := ARestore.ReadInt;
  FHits := ARestore.ReadInt;
  FDamages := ARestore.ReadInt;
  FStrikes := ARestore.ReadInt;
end;

end.
