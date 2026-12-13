//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Radix: the weapons of the craft (radix_weapons.pas of Rad-X). The states of
//  the weapons come from GAMEDEF and name these codepointers; the Radix part of
//  the player is radixplayer_t (radix_playerstate) and the rules that need no
//  engine are TRadixWeaponRules (IdTech1\Radix).
//
//  The weapon code of Doom (p_pspr) is not touched: what P_CheckAmmo of Rad-X
//  knew (the energy of the gravity wave, the two seeking missiles) is asked by
//  the codepointers when they fire (RX_CheckAmmo).
//
//------------------------------------------------------------------------------

unit radix_weapons;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Radix.Weapon.Rules,
  m_fixed,
  d_player,
  p_mobj_h,
  p_pspr_h;

//==============================================================================
//
// A_RaiseRadixWeapon
//
//==============================================================================
procedure A_RaiseRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_LowerRadixWeapon
//
//==============================================================================
procedure A_LowerRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixPlasma
//
//==============================================================================
procedure A_FireRadixPlasma(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixStandardEPC
//
//==============================================================================
procedure A_FireRadixStandardEPC(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixEnhancedEPC
//
//==============================================================================
procedure A_FireRadixEnhancedEPC(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixSuperEPC1
//
//==============================================================================
procedure A_FireRadixSuperEPC1(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixSuperEPC2
//
//==============================================================================
procedure A_FireRadixSuperEPC2(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixPlasmaSpread
//
//==============================================================================
procedure A_FireRadixPlasmaSpread(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixSeekingMissiles
//
//==============================================================================
procedure A_FireRadixSeekingMissiles(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixNuke
//
//==============================================================================
procedure A_FireRadixNuke(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireRadixPhaseTorpedo
//
//==============================================================================
procedure A_FireRadixPhaseTorpedo(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_PhaseTorpedoSplit
//
//==============================================================================
procedure A_PhaseTorpedoSplit(AActor: Pmobj_t);

//==============================================================================
//
// A_FireRadixGravityWave
//
//==============================================================================
procedure A_FireRadixGravityWave(APlayer: Pplayer_t; APsp: Ppspdef_t);

//==============================================================================
//
// A_FireALDS
//
//==============================================================================
procedure A_FireALDS(const APlayer: Pplayer_t);

//==============================================================================
//
// RX_FirePlasmaBomb
//
//==============================================================================
procedure RX_FirePlasmaBomb(const APlayer: Pplayer_t);

//==============================================================================
//
// RX_PilotWeaponsTick
// A tic of the weapons of a craft that is alive: the target under the
// crosshair, the ALDS, the flash of the plasma bomb (RX_PlayerThink of Rad-X)
//
//==============================================================================
procedure RX_PilotWeaponsTick(const AP: Pplayer_t);

var
  // gameplay options of Rad-X (g_gameplay.pas)
  g_vanillalevel1neutroncannon: boolean = false;
  g_vanillalevel1plasmaspreader: boolean = false;
  g_fastweaponrefire: boolean = false;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixWeaponsRoutines = class sealed
  strict private
    class function RX_Sign(const AX: integer): integer; static;
    class function RX_CheckNextRefire(const AP: Pplayer_t): boolean; static;
    class procedure RX_BringUpWeapon(const APlayer: Pplayer_t); static;
    class function RX_CheckAmmo(const APlayer: Pplayer_t): boolean; static;
    class procedure RX_SpawnRadixPlayerMissile(ASource: Pmobj_t; A_type: integer); static;
    class procedure RX_SpawnPlayerMissileOffsZ(ASource: Pmobj_t; A_type: integer; const ADoffs, ADz: fixed_t); static;
    class procedure RX_WeaponFlash(const APlayer: Pplayer_t); static;
    class procedure RX_FireVolley(const APlayer: Pplayer_t; const AVolley: TRadixVolley; const AFlag: LongWord;
      const AId_standard, AId_left, AId_right: integer); static;
    class procedure RX_EPCFire(const APlayer: Pplayer_t; const ATbl: TRadixEpcTable); static;
    class procedure RX_FireAlternating(const APlayer: Pplayer_t; const AId: integer; const AFlag: LongWord; const AZ: fixed_t); static;
    class procedure RX_SplitTorpedo(const AActor: Pmobj_t; const ASide: integer); static;
    class function PIT_Plasmabomb(AThing: Pmobj_t): boolean; static;
    class procedure RX_PlasmaBombAttack(const AP: Pplayer_t); static;

  public
    /// <summary>Weapon state action: raises the weapon of the craft</summary>
    class procedure A_RaiseRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: lowers the weapon of the craft</summary>
    class procedure A_LowerRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the plasma</summary>
    class procedure A_FireRadixPlasma(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the standard EPC</summary>
    class procedure A_FireRadixStandardEPC(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the enhanced EPC</summary>
    class procedure A_FireRadixEnhancedEPC(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: first shot of the super EPC</summary>
    class procedure A_FireRadixSuperEPC1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: second shot of the super EPC</summary>
    class procedure A_FireRadixSuperEPC2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the plasma spreader</summary>
    class procedure A_FireRadixPlasmaSpread(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the seeking missiles</summary>
    class procedure A_FireRadixSeekingMissiles(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the nuke</summary>
    class procedure A_FireRadixNuke(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the phase torpedo</summary>
    class procedure A_FireRadixPhaseTorpedo(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>State action: splits the phase torpedo</summary>
    class procedure A_PhaseTorpedoSplit(AActor: Pmobj_t); static;

    /// <summary>Weapon state action: fires the gravity wave</summary>
    class procedure A_FireRadixGravityWave(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    /// <summary>Weapon state action: fires the ALDS</summary>
    class procedure A_FireALDS(const APlayer: Pplayer_t); static;

    /// <summary>Drops a plasma bomb from the craft of the player</summary>
    class procedure RX_FirePlasmaBomb(const APlayer: Pplayer_t); static;

    /// <summary>
    ///   A tic of the weapons of a craft that is alive: the target under the
    ///   crosshair, the ALDS, the flash of the plasma bomb (RX_PlayerThink of Rad-X)
    /// </summary>
    class procedure RX_PilotWeaponsTick(const AP: Pplayer_t); static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  doomstat,
  d_items,
  g_game,
  r_defs,
  r_main,
  info,
  info_h,
  info_common,
  m_rnd,
  tables,
  p_tick,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_inter,
  p_local,
  p_map,
  p_setup,
  p_mobj,
  p_maputl,
  p_sight,
  p_sounds,
  p_params,
  p_3dfloors,
  radix_playerstate,
  radix_codepointers;

const
  // the phase torpedo that has already split (MF3_EX_NOPHASETORPEDOSPLIT of Rad-X: the mobj_t of
  // Doom has no bit for it, a custom parameter of the mobj goes with it also in the savegames)
  S_PARAM_NOTORPEDOSPLIT = 'RADIXNOPHASETORPEDOSPLIT';

  // WEAPONBOTTOM of p_pspr (exported by p_pspr since step 2f-3; here a local copy of its value): a weapon that comes up starts from here
  WEAPONBOTTOM = (32 + 96) * FRACUNIT;

procedure A_RaiseRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_RaiseRadixWeapon(APlayer, APsp);
end;

procedure A_LowerRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_LowerRadixWeapon(APlayer, APsp);
end;

procedure A_FireRadixPlasma(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixPlasma(APlayer, APsp);
end;

procedure A_FireRadixStandardEPC(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixStandardEPC(APlayer, APsp);
end;

procedure A_FireRadixEnhancedEPC(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixEnhancedEPC(APlayer, APsp);
end;

procedure A_FireRadixSuperEPC1(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixSuperEPC1(APlayer, APsp);
end;

procedure A_FireRadixSuperEPC2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixSuperEPC2(APlayer, APsp);
end;

procedure A_FireRadixPlasmaSpread(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixPlasmaSpread(APlayer, APsp);
end;

procedure A_FireRadixSeekingMissiles(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixSeekingMissiles(APlayer, APsp);
end;

procedure A_FireRadixNuke(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixNuke(APlayer, APsp);
end;

procedure A_FireRadixPhaseTorpedo(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixPhaseTorpedo(APlayer, APsp);
end;

procedure A_PhaseTorpedoSplit(AActor: Pmobj_t);
begin
  TRadixWeaponsRoutines.A_PhaseTorpedoSplit(AActor);
end;

procedure A_FireRadixGravityWave(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TRadixWeaponsRoutines.A_FireRadixGravityWave(APlayer, APsp);
end;

procedure A_FireALDS(const APlayer: Pplayer_t);
begin
  TRadixWeaponsRoutines.A_FireALDS(APlayer);
end;

procedure RX_FirePlasmaBomb(const APlayer: Pplayer_t);
begin
  TRadixWeaponsRoutines.RX_FirePlasmaBomb(APlayer);
end;

procedure RX_PilotWeaponsTick(const AP: Pplayer_t);
begin
  TRadixWeaponsRoutines.RX_PilotWeaponsTick(AP);
end;

//==============================================================================
//
// RX_Sign
//
//==============================================================================
class function TRadixWeaponsRoutines.RX_Sign(const AX: integer): integer;
begin
  if AX < 0 then
    result := -1
  else if AX > 0 then
    result := 1
  else
    result := 0;
end;

//==============================================================================
//
// RX_CheckNextRefire
// JVAL: 20200401 - Check if weapon can refire
//
//==============================================================================
class function TRadixWeaponsRoutines.RX_CheckNextRefire(const AP: Pplayer_t): boolean;
var
  LRp: Pradixplayer_t;
  LW: integer;
begin
  LRp := RX_PlayerState(AP);
  LW := Ord(AP.readyweapon);
  if (LW < 0) or (LW >= NUMRADIXWEAPONS) then
  begin
    result := false;
    exit;
  end;

  if not TRadixWeaponRules.CanRefire(TTickState.LevelTime, LRp.lastfire[LW],
    TRadixWeaponRules.RefireTics(LW, g_fastweaponrefire)) then
  begin
    result := false;
    exit;
  end;

  LRp.lastfire[LW] := TTickState.LevelTime;
  result := true;
end;

//==============================================================================
//
// RX_BringUpWeapon
// P_BringUpWeapon of Rad-X (the one of Doom is not exported and plays the sound
// of the chainsaw for the slot of the enhanced EPC)
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_BringUpWeapon(const APlayer: Pplayer_t);
var
  LNewstate: statenum_t;
begin
  if APlayer.pendingweapon = wp_nochange then
    APlayer.pendingweapon := APlayer.readyweapon;

  LNewstate := statenum_t(weaponinfo[Ord(APlayer.pendingweapon)].upstate);

  APlayer.pendingweapon := wp_nochange;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
end;

//==============================================================================
//
// RX_CheckAmmo
// The part of P_CheckAmmo of Rad-X that the one of Doom does not know: returns
// true if the weapon can fire, if not selects the next weapon to use.
//
//==============================================================================
class function TRadixWeaponsRoutines.RX_CheckAmmo(const APlayer: Pplayer_t): boolean;
var
  LRp: Pradixplayer_t;
  LAmmotype: integer;
  LAmmo: integer;
  LOwned: array[0..NUMRADIXWEAPONS - 1] of boolean;
  LAmmos: array[0..Ord(NUMAMMO) - 1] of integer;
  LIndex: integer;
begin
  LRp := RX_PlayerState(APlayer);

  LAmmotype := Ord(weaponinfo[Ord(APlayer.readyweapon)].ammo);
  if (LAmmotype < 0) or (LAmmotype >= Ord(NUMAMMO)) then
  begin
    LAmmotype := TRadixWeaponRules.NO_AMMO;
    LAmmo := 0;
  end
  else
    LAmmo := APlayer.ammo[LAmmotype];

  if TRadixWeaponRules.CanFire(Ord(APlayer.readyweapon), LAmmotype, LAmmo, LRp.energy, GRAVITYWAVEENERGY) then
  begin
    result := true;
    exit;
  end;

  // Out of ammo, pick a weapon to change to.
  for LIndex := 0 to NUMRADIXWEAPONS - 1 do
    LOwned[LIndex] := APlayer.weaponowned[LIndex] <> 0;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    LAmmos[LIndex] := APlayer.ammo[LIndex];
  APlayer.pendingweapon := weapontype_t(
    TRadixWeaponRules.NextWeapon(LOwned, LAmmos, LRp.neutroncannonlevel, gamemode = shareware));

  // Now set appropriate weapon overlay.
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(weaponinfo[Ord(APlayer.readyweapon)].downstate));

  result := false;
end;

//==============================================================================
//
// A_RaiseRadixWeapon
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_RaiseRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LNewstate: statenum_t;
begin
  // The weapon has been raised all the way,
  //  so change to the ready state.
  LNewstate := statenum_t(weaponinfo[Ord(APlayer.readyweapon)].readystate);

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
end;

//==============================================================================
//
// A_LowerRadixWeapon
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_LowerRadixWeapon(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  // Player is dead.
  if APlayer.playerstate = PST_DEAD then
    // don't bring weapon back up
    exit;

  // The old weapon has been lowered off the screen,
  // so change the weapon and start raising it
  if APlayer.health = 0 then
  begin
    // Player is dead, so keep the weapon off screen.
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_NULL);
    exit;
  end;

  // Rad-X copied the pending weapon also when there was none
  if APlayer.pendingweapon <> wp_nochange then
    APlayer.readyweapon := APlayer.pendingweapon;

  RX_BringUpWeapon(APlayer);
end;

//==============================================================================
//
// RX_SpawnRadixPlayerMissile
// P_SpawnRadixPlayerMissile of Rad-X: the missile leaves from the place of the
// source, not from the height of the gun of the marine
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_SpawnRadixPlayerMissile(ASource: Pmobj_t; A_type: integer);
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LSlope: fixed_t;
  LSpeed: fixed_t;
begin
  // see which target is to be aimed at
  LAn := ASource.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

  if not Assigned(TMapAim.LineTarget) then
  begin
    LAn := LAn + $4000000;
    LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - $8000000;
      LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

      if not Assigned(TMapAim.LineTarget) then
      begin
        LAn := ASource.angle;
        LSlope := (Pplayer_t(ASource.player).lookdir16 * (FRACUNIT div 16)) div 173;
      end;

    end;
  end;

  LTh := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z, A_type);

  TMobjSoundRoutines.A_SeeSound(LTh, LTh);

  LTh.target := ASource;
  LTh.angle := LAn;
  LAn := LAn shr ANGLETOFINESHIFT;
  LSpeed := LTh.info.speed;
  LTh.momx := TEngineFixedRoutines.FixedMul(LSpeed, finecosine[LAn]);
  LTh.momy := TEngineFixedRoutines.FixedMul(LSpeed, finesine[LAn]);
  LTh.momz := TEngineFixedRoutines.FixedMul(LSpeed, LSlope);

  TMobjBaseRoutines.P_CheckMissileSpawn(LTh);
end;

//==============================================================================
//
// RX_SpawnPlayerMissileOffsZ
// P_SpawnPlayerMissileOffsZ of Rad-X: a missile of the player that leaves doffs
// to the side of the craft and dz above it, not beyond a wall
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_SpawnPlayerMissileOffsZ(ASource: Pmobj_t; A_type: integer; const ADoffs, ADz: fixed_t);
var
  LOldx, LOldy, LOldz: fixed_t;
  LSpawnx, LSpawny, LSpawnz: fixed_t;
  LNewx, LNewy, LNewz: fixed_t;
  LDx, LDy: fixed_t;
  LOffs: fixed_t;
  LOffsx, LOffsy: fixed_t;
  LStepx, LStepy: fixed_t;
  LSfloor, LSceiling: fixed_t;
  LAng: angle_t;
  LSec: Psector_t;
begin
  if A_type < 0 then
    exit; // the definitions of the actors do not have this missile

  LOldx := ASource.x;
  LOldy := ASource.y;
  LOldz := ASource.z;

  LAng := (ASource.angle - ANG90) shr ANGLETOFINESHIFT;

  LOffs := ADoffs + RX_Sign(ADoffs) * mobjinfo[A_type].radius;
  LDx := TEngineFixedRoutines.FixedMul(LOffs, finecosine[LAng]);
  LDy := TEngineFixedRoutines.FixedMul(LOffs, finesine[LAng]);

  // A little forward
  LStepx := TEngineFixedRoutines.FixedMul(ASource.radius div 2, finecosine[ASource.angle shr ANGLETOFINESHIFT]);
  LStepy := TEngineFixedRoutines.FixedMul(ASource.radius div 2, finesine[ASource.angle shr ANGLETOFINESHIFT]);

  LSpawnx := ASource.x + LDx + LStepx;
  LSpawny := ASource.y + LDy + LStepy;
  LSpawnz := ASource.z + ADz;

  TMapUtilRoutines.P_LineTrace(LOldx, LOldy, LOldz, LSpawnx, LSpawny, LSpawnz, LNewx, LNewy, LNewz);

  // JVAL: 20200502 - Limit z spawn height of missile
  if abs(LOldz - LNewz) > TRadixWeaponRules.MAX_WEAPON_Z_OFFSET then
    LNewz := LOldz + RX_Sign(LNewz - LOldz) * TRadixWeaponRules.MAX_WEAPON_Z_OFFSET;

  LOffsx := TEngineFixedRoutines.FixedMul(RX_Sign(ADoffs) * mobjinfo[A_type].radius, finecosine[LAng]);
  LOffsy := TEngineFixedRoutines.FixedMul(RX_Sign(ADoffs) * mobjinfo[A_type].radius, finesine[LAng]);

  ASource.x := LNewx - LOffsx;
  ASource.y := LNewy - LOffsy;

  LSec := TRendererMain.R_PointInSubsector(ASource.x, ASource.y).sector;

  LSfloor := T3dFloorRoutines.P_3dFloorHeight(LSec, ASource.x, ASource.y, LNewz);
  LSceiling := T3dFloorRoutines.P_3dCeilingHeight(LSec, ASource.x, ASource.y, LNewz);

  if LNewz - mobjinfo[A_type].height < LSfloor then
    LNewz := LNewz + mobjinfo[A_type].height;

  if LNewz + mobjinfo[A_type].height > LSceiling then
    LNewz := LNewz - mobjinfo[A_type].height;

  ASource.z := LNewz;
  RX_SpawnRadixPlayerMissile(ASource, A_type);

  ASource.x := LOldx;
  ASource.y := LOldy;
  ASource.z := LOldz;
end;

//==============================================================================
//
// RX_WeaponFlash
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_WeaponFlash(const APlayer: Pplayer_t);
begin
  TPspriteRoutines.P_SetPsprite(APlayer,
    Ord(ps_flash), statenum_t(weaponinfo[Ord(APlayer.readyweapon)].flashstate + (TEngineRandomRoutines.P_Random and 1)));
end;

//==============================================================================
//
// RX_FireVolley
// Fires what the rules decided for an energy weapon: drains the energy, spawns
// the missiles and keeps the left/right flag of the weapon
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_FireVolley(const APlayer: Pplayer_t; const AVolley: TRadixVolley; const AFlag: LongWord;
  const AId_standard, AId_left, AId_right: integer);
var
  LRp: Pradixplayer_t;
  LEnergy: TRadixWeaponEnergy;
  LIndex: integer;
  LId: integer;
begin
  LRp := RX_PlayerState(APlayer);

  if AVolley.Drain > 0 then
  begin
    LEnergy.Energy := LRp.energy;
    LEnergy.Reserve := LRp.energy_reserve;
    LEnergy.Countdown := LRp.plasmaenergycountdown;
    LEnergy.FireTics := LRp.energyweaponfiretics;
    TRadixWeaponRules.DrainPlasmaEnergy(LEnergy, AVolley.Drain);
    LRp.energy := LEnergy.Energy;
    LRp.energy_reserve := LEnergy.Reserve;
    LRp.plasmaenergycountdown := LEnergy.Countdown;
    LRp.energyweaponfiretics := LEnergy.FireTics;
  end;

  for LIndex := 0 to AVolley.Count - 1 do
  begin
    case AVolley.Shots[LIndex].Kind of
      TRadixShotKind.SpreadLeft: LId := AId_left;
      TRadixShotKind.SpreadRight: LId := AId_right;
    else
      LId := AId_standard;
    end;
    RX_SpawnPlayerMissileOffsZ(APlayer.mo, LId, AVolley.Shots[LIndex].Offset, AVolley.Shots[LIndex].Z);
  end;

  if AVolley.Alternate then
    LRp.weaponflags := LRp.weaponflags or AFlag
  else
    LRp.weaponflags := LRp.weaponflags and not AFlag;
end;

//
// A_FireRadixPlasma
//
var
  radixplasma_id: integer = -1;

//==============================================================================
//
// A_FireRadixPlasma
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixPlasma(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LRp: Pradixplayer_t;
  LVolley: TRadixVolley;
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  LRp := RX_PlayerState(APlayer);

  // JVAL: 20200412 -> Do not fire if low on energy
  if not TRadixWeaponRules.HasPlasmaEnergy(LRp.energy) then
    exit;

  RX_WeaponFlash(APlayer);

  if radixplasma_id < 0 then
    radixplasma_id := Info_GetMobjNumForName('MT_RADIXPLASMA');

  LVolley := TRadixWeaponRules.NeutronVolley(LRp.neutroncannonlevel, LRp.energy,
    LRp.weaponflags and PWF_NEURONCANNON <> 0,
    g_vanillalevel1neutroncannon and not TGameSession.DemoPlayback and not TGameSession.DemoRecording);
  RX_FireVolley(APlayer, LVolley, PWF_NEURONCANNON, radixplasma_id, radixplasma_id, radixplasma_id);
end;

//
// P_EPCFire
//
var
  radixepcshell_id: integer = -1;

//==============================================================================
//
// RX_EPCFire
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_EPCFire(const APlayer: Pplayer_t; const ATbl: TRadixEpcTable);
var
  LAmmoid: integer;
  LIndex, LActualammo: integer;
  LAccuracy: integer;
  LR1, LR2: integer;
  LDoffs, LDz: fixed_t;
  LShot: TRadixShot;
begin
  LAmmoid := Ord(weaponinfo[Ord(APlayer.readyweapon)].ammo);
  if (LAmmoid < 0) or (LAmmoid >= Ord(NUMAMMO)) then
    exit; // GAMEDEF gave no ammo to the weapon

  // Find the actual ammo
  LActualammo := TRadixWeaponRules.EpcShells(APlayer.ammo[LAmmoid], TRadixWeaponRules.EpcSize(ATbl));
  APlayer.ammo[LAmmoid] := APlayer.ammo[LAmmoid] - LActualammo;

  RX_WeaponFlash(APlayer);

  if radixepcshell_id < 0 then
    radixepcshell_id := Info_GetMobjNumForName('MT_RADIXEPCSHELL');

  LAccuracy := TRadixWeaponRules.EpcAccuracy(ATbl);
  for LIndex := 0 to LActualammo - 1 do
  begin
    // accuracy -> lower values, better accuracy
    if LAccuracy = 0 then
    begin
      LDoffs := 0;
      LDz := 0;
    end
    else
    begin
      // one random number for each statement: the order must be the same at 32 and at 64 bit
      LR1 := TEngineRandomRoutines.P_Random mod LAccuracy;
      LR2 := TEngineRandomRoutines.P_Random mod LAccuracy;
      LDoffs := LR1 * FRACUNIT - LR2 * FRACUNIT;
      LR1 := TEngineRandomRoutines.P_Random mod LAccuracy;
      LR2 := TEngineRandomRoutines.P_Random mod LAccuracy;
      LDz := LR1 * FRACUNIT - LR2 * FRACUNIT;
    end;

    LShot := TRadixWeaponRules.EpcShot(ATbl, LIndex);
    RX_SpawnPlayerMissileOffsZ(APlayer.mo, radixepcshell_id, LShot.Offset + LDoffs, LShot.Z + LDz);
  end;
end;

//==============================================================================
//
// A_FireRadixStandardEPC
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixStandardEPC(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  RX_EPCFire(APlayer, TRadixEpcTable.Standard);
end;

//==============================================================================
//
// A_FireRadixEnhancedEPC
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixEnhancedEPC(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  RX_EPCFire(APlayer, TRadixEpcTable.Enhanced);
end;

//==============================================================================
//
// A_FireRadixSuperEPC1
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixSuperEPC1(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  RX_EPCFire(APlayer, TRadixEpcTable.Super1);
end;

//==============================================================================
//
// A_FireRadixSuperEPC2
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixSuperEPC2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  RX_EPCFire(APlayer, TRadixEpcTable.Super2);
end;

//
// A_FireRadixPlasmaSpread
//
var
  radixplasmaspreadleft_id: integer = -1;
  radixplasmaspreadright_id: integer = -1;

//==============================================================================
//
// A_FireRadixPlasmaSpread
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixPlasmaSpread(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LRp: Pradixplayer_t;
  LVolley: TRadixVolley;
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  LRp := RX_PlayerState(APlayer);

  // JVAL: 20200412 -> Do not fire if low on energy
  if not TRadixWeaponRules.HasPlasmaEnergy(LRp.energy) then
    exit;

  RX_WeaponFlash(APlayer);

  if radixplasmaspreadleft_id < 0 then
    radixplasmaspreadleft_id := Info_GetMobjNumForName('MT_RADIXPLASMASPREADLEFT');

  if radixplasmaspreadright_id < 0 then
    radixplasmaspreadright_id := Info_GetMobjNumForName('MT_RADIXPLASMASPREADRIGHT');

  LVolley := TRadixWeaponRules.SpreaderVolley(LRp.neutronspreaderlevel, LRp.energy,
    LRp.weaponflags and PWF_NEURONSPREADER <> 0,
    g_vanillalevel1plasmaspreader and not TGameSession.DemoPlayback and not TGameSession.DemoRecording);
  RX_FireVolley(APlayer, LVolley, PWF_NEURONSPREADER, radixplasmaspreadleft_id,
    radixplasmaspreadleft_id, radixplasmaspreadright_id);
end;

//
// A_FireRadixTorpedos
//
var
  radixseekingmissile_id: integer = -1;

//==============================================================================
//
// A_FireRadixSeekingMissiles
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixSeekingMissiles(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAmmoid: integer;
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  // less than two missiles: change weapon (P_CheckAmmo of Rad-X did it before the attack state)
  if not RX_CheckAmmo(APlayer) then
    exit;

  RX_WeaponFlash(APlayer);

  if radixseekingmissile_id < 0 then
    radixseekingmissile_id := Info_GetMobjNumForName('MT_RADIXSEEKINGMISSILE');

  LAmmoid := Ord(weaponinfo[Ord(APlayer.readyweapon)].ammo);
  if (LAmmoid < 0) or (LAmmoid >= Ord(NUMAMMO)) then
    exit;

  if APlayer.ammo[LAmmoid] <= 0 then
    exit;
  dec(APlayer.ammo[LAmmoid]);

  RX_SpawnPlayerMissileOffsZ(
    APlayer.mo, radixseekingmissile_id,
      -32 * FRACUNIT, -8 * FRACUNIT + TRadixWeaponRules.WEAPON_Z_OFFSET
  );

  if APlayer.ammo[LAmmoid] <= 0 then
    exit;
  dec(APlayer.ammo[LAmmoid]);

  RX_SpawnPlayerMissileOffsZ(
    APlayer.mo, radixseekingmissile_id,
      32 * FRACUNIT, -8 * FRACUNIT + TRadixWeaponRules.WEAPON_Z_OFFSET
  );
end;

//==============================================================================
//
// RX_FireAlternating
// One missile that costs one unit of ammo, in turn from the left and from the
// right of the craft (the nuke and the phase torpedo)
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_FireAlternating(const APlayer: Pplayer_t; const AId: integer; const AFlag: LongWord; const AZ: fixed_t);
var
  LRp: Pradixplayer_t;
  LAmmoid: integer;
begin
  LAmmoid := Ord(weaponinfo[Ord(APlayer.readyweapon)].ammo);
  if (LAmmoid < 0) or (LAmmoid >= Ord(NUMAMMO)) then
    exit;

  if APlayer.ammo[LAmmoid] <= 0 then
    exit;
  dec(APlayer.ammo[LAmmoid]);

  LRp := RX_PlayerState(APlayer);
  if LRp.weaponflags and AFlag <> 0 then
  begin
    RX_SpawnPlayerMissileOffsZ(APlayer.mo, AId, -32 * FRACUNIT, AZ);
    LRp.weaponflags := LRp.weaponflags and not AFlag;
  end
  else
  begin
    RX_SpawnPlayerMissileOffsZ(APlayer.mo, AId, 32 * FRACUNIT, AZ);
    LRp.weaponflags := LRp.weaponflags or AFlag;
  end;
end;

//
// A_FireRadixNuke
//
var
  radixnuke_id: integer = -1;

//==============================================================================
//
// A_FireRadixNuke
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixNuke(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  RX_WeaponFlash(APlayer);

  if radixnuke_id < 0 then
    radixnuke_id := Info_GetMobjNumForName('MT_RADIXNUKE');

  RX_FireAlternating(APlayer, radixnuke_id, PWF_NUKE, -8 * FRACUNIT + TRadixWeaponRules.WEAPON_Z_OFFSET);
end;

//
// A_FireRadixPhaseTorpedo
//
var
  radixphasetorpedo_id: integer = -1;

//==============================================================================
//
// A_FireRadixPhaseTorpedo
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixPhaseTorpedo(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not RX_CheckNextRefire(APlayer) then
    exit;

  RX_WeaponFlash(APlayer);

  if radixphasetorpedo_id < 0 then
    radixphasetorpedo_id := Info_GetMobjNumForName('MT_RADIXPHASETORPEDO');

  RX_FireAlternating(APlayer, radixphasetorpedo_id, PWF_PHASETORPEDO,
    8 * FRACUNIT + TRadixWeaponRules.WEAPON_Z_OFFSET);
end;

//==============================================================================
//
// RX_SplitTorpedo
// One of the two torpedoes that leave a phase torpedo, side is -1 (left) or 1
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_SplitTorpedo(const AActor: Pmobj_t; const ASide: integer);
var
  LMo: Pmobj_t;
  LMv: fixed_t;
  LAng: angle_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x + AActor.momx, AActor.y + AActor.momy, AActor.z + AActor.momz, radixphasetorpedo_id);
  LMo.flags3_ex := AActor.flags3_ex;
  TMobjParamRoutines.P_SetMobjCustomParam(LMo, S_PARAM_NOTORPEDOSPLIT, 1);
  LMo.target := AActor.target;
  LMo.tracer := AActor.tracer;
  LMo.momx := AActor.momx;
  LMo.momy := AActor.momy;
  LMo.momz := AActor.momz;

  LMv := (4 + (TEngineRandomRoutines.P_Random and 1)) * FRACUNIT div 4;
  if ASide < 0 then
    LAng := (AActor.angle - ANG90 - ANG5) shr ANGLETOFINESHIFT
  else
    LAng := (AActor.angle + ANG90 + ANG5) shr ANGLETOFINESHIFT;
  LMo.momx := LMo.momx + TEngineFixedRoutines.FixedMul(LMv, finecosine[LAng]);
  LMo.momy := LMo.momy + TEngineFixedRoutines.FixedMul(LMv, finesine[LAng]);
  LMo.momz := LMo.momz - (4 + (TEngineRandomRoutines.P_Random and 1)) * FRACUNIT div 16;
end;

//==============================================================================
//
// A_PhaseTorpedoSplit
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_PhaseTorpedoSplit(AActor: Pmobj_t);
begin
  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, S_PARAM_NOTORPEDOSPLIT) <> 0 then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_PARAM_NOTORPEDOSPLIT, 1);

  if radixphasetorpedo_id < 0 then
    radixphasetorpedo_id := Info_GetMobjNumForName('MT_RADIXPHASETORPEDO');
  if radixphasetorpedo_id < 0 then
    exit;

  RX_SplitTorpedo(AActor, -1);
  RX_SplitTorpedo(AActor, 1);

  AActor.momz := AActor.momz + (4 + (TEngineRandomRoutines.P_Random and 1)) * FRACUNIT div 16;
end;

//
// A_FireRadixGravityWave
//
var
  radixgravitywave_id: integer = -1;

//==============================================================================
//
// A_FireRadixGravityWave
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireRadixGravityWave(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LRp: Pradixplayer_t;
  LOwned: array[0..NUMRADIXWEAPONS - 1] of boolean;
  LIndex: integer;
  LW: integer;
begin
  LRp := RX_PlayerState(APlayer);

  // not enough energy: change weapon (P_CheckAmmo of Rad-X did it before the attack state)
  if LRp.gravitywave > 0 then
    if not RX_CheckAmmo(APlayer) then
      exit;

  if RX_CheckNextRefire(APlayer) then
  begin

    if (LRp.gravitywave > 0) and (LRp.energy >= GRAVITYWAVEENERGY) then
    begin
      if radixgravitywave_id < 0 then
        radixgravitywave_id := Info_GetMobjNumForName('MT_RADIXGRAVITYWAVE');

      dec(LRp.gravitywave);
      LRp.energy := LRp.energy - GRAVITYWAVEENERGY;
      RX_SpawnPlayerMissileOffsZ(APlayer.mo, radixgravitywave_id, 0, 0 + TRadixWeaponRules.WEAPON_Z_OFFSET);
    end;
  end;

  if LRp.gravitywave = 0 then
  begin
    for LIndex := 0 to NUMRADIXWEAPONS - 1 do
      LOwned[LIndex] := APlayer.weaponowned[LIndex] <> 0;
    LW := TRadixWeaponRules.WeaponAfterGravityWave(LOwned);
    if LW >= 0 then
      APlayer.pendingweapon := weapontype_t(LW);
  end;
end;

//
// A_FireALDS
//
var
  radixaldslaser_id: integer = -1;

//==============================================================================
//
// A_FireALDS
//
//==============================================================================
class procedure TRadixWeaponsRoutines.A_FireALDS(const APlayer: Pplayer_t);
begin
  if radixaldslaser_id < 0 then
    radixaldslaser_id := Info_GetMobjNumForName('MT_ALDSLASER');

  if APlayer.extralight = 0 then
    APlayer.extralight := 1;

  RX_SpawnPlayerMissileOffsZ(APlayer.mo, radixaldslaser_id, 0, TRadixWeaponRules.WEAPON_Z_OFFSET);
end;

//
// Plasma bomb fire
//
var
  pbplayer: Pplayer_t;

//==============================================================================
//
// PIT_Plasmabomb
//
//==============================================================================
class function TRadixWeaponsRoutines.PIT_Plasmabomb(AThing: Pmobj_t): boolean;
var
  LDist: fixed_t;
begin
  result := true;

  if Assigned(AThing.player) then
    exit;

  LDist := TMapUtilRoutines.P_AproxDistance(AThing.x - pbplayer.mo.x, AThing.y - pbplayer.mo.y);

  if LDist >= TRadixWeaponRules.PLASMA_BOMB_RADIUS then
    exit; // out of range

  if TSightRoutines.P_CheckSight(AThing, pbplayer.mo) then
  begin
    // must be in direct path
    TInteractionRoutines.P_DamageMobj(AThing, pbplayer.mo, pbplayer.mo, TRadixWeaponRules.PLASMA_BOMB_DAMAGE);
  end;
end;

//==============================================================================
//
// RX_PlasmaBombAttack
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_PlasmaBombAttack(const AP: Pplayer_t);
var
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LDist: fixed_t;
begin
  LDist := TRadixWeaponRules.PLASMA_BOMB_RADIUS;
  LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(AP.mo.y) + int64(LDist) - int64(bmaporgy));
  LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(AP.mo.y) - int64(LDist) - int64(bmaporgy));
  LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(AP.mo.x) + int64(LDist) - int64(bmaporgx));
  LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(AP.mo.x) - int64(LDist) - int64(bmaporgx));
  pbplayer := AP;

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, PIT_Plasmabomb);
end;

//==============================================================================
//
// RX_FirePlasmaBomb
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_FirePlasmaBomb(const APlayer: Pplayer_t);
var
  LRp: Pradixplayer_t;
begin
  LRp := RX_PlayerState(APlayer);

  if not TRadixWeaponRules.CanFirePlasmaBomb(LRp.plasmabombs, LRp.plasmabombcount) then
    exit;

  LRp.plasmabombcount := TRadixWeaponRules.PLASMA_BOMB_TICS;

  RX_PlasmaBombAttack(APlayer);
  RX_AmbientSound(APlayer.mo.x, APlayer.mo.y, 'radix/SndPlasmaBomb');

  dec(LRp.plasmabombs);
end;

//==============================================================================
//
// RX_PilotWeaponsTick
//
//==============================================================================
class procedure TRadixWeaponsRoutines.RX_PilotWeaponsTick(const AP: Pplayer_t);
var
  LRp: Pradixplayer_t;
  LIndex: integer;
begin
  LRp := RX_PlayerState(AP);

  // a new level starts its time again (Rad-X cleared lastfire when the player was spawned)
  for LIndex := 0 to NUMRADIXWEAPONS - 1 do
    if LRp.lastfire[LIndex] > TTickState.LevelTime then
      LRp.lastfire[LIndex] := 0;

  // JVAL: 20200504 - Plasma bomb count down
  if LRp.plasmabombcount > 0 then
    dec(LRp.plasmabombcount);

  // JVAL: 20200507 - Slide to floors/ceilings
  if LRp.floorslidetics > 0 then
    dec(LRp.floorslidetics);

  // JVAL: 20200501 - Retrieve TMapAim.LineTarget
  TMapBaseRoutines.P_AimLineAttack(AP.mo, AP.mo.angle, 16 * 64 * FRACUNIT);
  if (not Assigned(LRp.plinetarget)) and (Assigned(TMapAim.LineTarget)) then
    LRp.pcrosstic := TTickState.LevelTime;
  LRp.plinetarget := TMapAim.LineTarget;

  // JVAL: 20200503 - ALDS
  if (LRp.radixpowers[Ord(rpu_alds)] > 0) and (TTickState.LevelTime and $3 = 0) then
  begin
    if not Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_AimLineAttack(AP.mo, AP.mo.angle + $4000000, 16 * 64 * FRACUNIT);
      if not Assigned(TMapAim.LineTarget) then
        TMapBaseRoutines.P_AimLineAttack(AP.mo, AP.mo.angle - $4000000, 16 * 64 * FRACUNIT);
    end;
    if Assigned(TMapAim.LineTarget) then
      A_FireALDS(AP);
  end;
end;

end.
