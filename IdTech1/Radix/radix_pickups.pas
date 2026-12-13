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
//  Radix: what the craft carries. The pickups of Radix give what their INVENTORY
//  block says (the custom pickups of P_TouchSpecialThing of Rad-X) and shield and
//  energy come back with the time (RX_PlayerThink of Rad-X). The rules are
//  TRadixPilotRules (IdTech1\Radix); the Radix part of the actors was read by
//  TRadixActorProperties while the engine parsed ACTORDEF.
//
//  P_TouchSpecialThing of Doom knows its pickups by sprite and stops the game
//  for any other: the custom pickups lose MF_SPECIAL when a level starts and the
//  thinker of the crafts (radix_pilot) looks for them around each craft.
//
//------------------------------------------------------------------------------

unit radix_pickups;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Radix.Pilot.Rules,
  radix_playerstate,
  d_player,
  p_mobj_h,
  DelphiDoom.Radix.ActorProperties;

//==============================================================================
//
// RX_ConfigureActors
// The Radix part of the definitions of the actors (given by ComposeRadix)
//
//==============================================================================
procedure RX_ConfigureActors(const ATable: IRadixActorTable);

//==============================================================================
//
// RX_InitActors
// Binds the Radix part of the actors to the mobjinfo of the engine. A level
// that starts calls it: definitions can be added until then
//
//==============================================================================
procedure RX_InitActors;

//==============================================================================
//
// RX_PilotInventoryTick
// A tic of what the craft carries: regeneration, power ups, pickups
//
//==============================================================================
procedure RX_PilotInventoryTick(const AP: Pplayer_t);

//==============================================================================
//
// RX_ActorTouchDamage
// The touch damage of the definition of a kind of thing (touchdamage of the
// mobjinfo_t of Rad-X); 0 for a thing without a Radix part
//
//==============================================================================
function RX_ActorTouchDamage(const AMobjtype: integer): integer;

//==============================================================================
//
// RX_ActorCanDamageWalls
// MF3_EX_CANDAMAGEWALLS of Rad-X: the missile of this kind of thing damages the
// walls that it explodes against
//
//==============================================================================
function RX_ActorCanDamageWalls(const AMobjtype: integer): boolean;

//==============================================================================
//
// RX_ActorSkyFlight
// MF3_EX_THRUSKY and MF3_EX_PREVENTTHRYSKY of Rad-X: whether a thing of this kind
// flies through a sky (a missile always does, unless it has PREVENTTHRYSKY)
//
//==============================================================================
procedure RX_ActorSkyFlight(const AMobjtype: integer; out AThrusky, APreventthrusky: boolean);

//==============================================================================
//
// RX_ThingDamage
// P_GetThingDamage of Rad-X: the damage of a missile (or of a skull): the one of
// its definition, or its alternate one (MF3_EX_USEALTDAMAGE) with the option
// "vanilla player weapon damage" (-radixaltdamage), never in a demo
//
//==============================================================================
function RX_ThingDamage(const ATh: Pmobj_t): integer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixPickupsRoutines = class sealed
  strict private
    class procedure RX_ReadInventory(const AP: Pplayer_t; const ARp: Pradixplayer_t; out AInv: TRadixInventory); static;
    class procedure RX_WriteInventory(const AP: Pplayer_t; const ARp: Pradixplayer_t; const AInv: TRadixInventory); static;
    class function RX_PilotLimits: TRadixPilotLimits; static;
    class function PIT_FindRadixPickup(AThing: Pmobj_t): boolean; static;
    class procedure RX_PilotTouchPickups(const AP: Pplayer_t; const ARp: Pradixplayer_t); static;

  public
    /// <summary>The Radix part of the definitions of the actors (given by ComposeRadix)</summary>
    class procedure RX_ConfigureActors(const ATable: IRadixActorTable); static;

    /// <summary>
    ///   Binds the Radix part of the actors to the mobjinfo of the engine. A level
    ///   that starts calls it: definitions can be added until then
    /// </summary>
    class procedure RX_InitActors; static;

    /// <summary>A tic of what the craft carries: regeneration, power ups, pickups</summary>
    class procedure RX_PilotInventoryTick(const AP: Pplayer_t); static;

    /// <summary>
    ///   The touch damage of the definition of a kind of thing (touchdamage of the
    ///   mobjinfo_t of Rad-X); 0 for a thing without a Radix part
    /// </summary>
    class function RX_ActorTouchDamage(const AMobjtype: integer): integer; static;

    /// <summary>
    ///   MF3_EX_CANDAMAGEWALLS of Rad-X: the missile of this kind of thing damages the
    ///   walls that it explodes against
    /// </summary>
    class function RX_ActorCanDamageWalls(const AMobjtype: integer): boolean; static;

    /// <summary>
    ///   MF3_EX_THRUSKY and MF3_EX_PREVENTTHRYSKY of Rad-X: whether a thing of this kind
    ///   flies through a sky (a missile always does, unless it has PREVENTTHRYSKY)
    /// </summary>
    class procedure RX_ActorSkyFlight(const AMobjtype: integer; out AThrusky, APreventthrusky: boolean); static;

    /// <summary>
    ///   P_GetThingDamage of Rad-X: the damage of a missile (or of a skull): the one of
    ///   its definition, or its alternate one (MF3_EX_USEALTDAMAGE) with the option
    ///   "vanilla player weapon damage" (-radixaltdamage), never in a demo
    /// </summary>
    class function RX_ThingDamage(const ATh: Pmobj_t): integer; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  doomdef,
  g_game,
  info,
  info_h,
  info_common,
  i_system,
  m_argv,
  m_fixed,
  p_local,
  p_maputl,
  p_mobj,
  p_setup,
  p_tick,
  s_sound,
  DelphiDoom.Radix.Physics.Contact,
  DelphiDoom.Radix.Physics.Damage;

const
  BONUSADD = 6;
  // "-radixblockspecies": the actors with MF3_EX_DONTBLOCKSPECIES do not get MF3_EX_THRUSPECIES of the
  // engine (they do by default)
  THRUSPECIES_OPTION = '-radixblockspecies';
  // "-radixaltdamage": the option "Player weapon damage" of Rad-X (g_vanillaplayerweapondamage): the
  // missiles with USEALTDAMAGE do their alternate damage. The menu of Radix has no variable for it yet
  ALTDAMAGE_OPTION = '-radixaltdamage';

  neutronlevelmessages: array[0..MAXNEUTRONCANNONLEVEL - 1] of string = (
    '',
    'Level 2 %s Acquired',
    '1 Powerup required for next level',
    'Level 3 %s Acquired',
    '2 Powerups required for next level',
    '1 Powerup required for next level',
    'Level 4 %s Acquired'
  );
  S_NEUTRONCANNONS = 'Neutron Cannons';
  S_NEUTRONSPREADER = 'Neutron Spreader';
  S_ENHANCEDEPC = 'Enchanced EPC aquired';
  S_SUPEREPC = 'Super EPC aquired';

var
  radix_actors: IRadixActorTable = nil;
  // the Radix part of each mobjinfo; hasinfo tells the ones that have one
  radixmobjinfo: array of TRadixActorInfo;
  radixmobjhasinfo: array of boolean;
  altdamageoption: boolean = false;

procedure RX_ConfigureActors(const ATable: IRadixActorTable);
begin
  TRadixPickupsRoutines.RX_ConfigureActors(ATable);
end;

procedure RX_InitActors;
begin
  TRadixPickupsRoutines.RX_InitActors;
end;

procedure RX_PilotInventoryTick(const AP: Pplayer_t);
begin
  TRadixPickupsRoutines.RX_PilotInventoryTick(AP);
end;

function RX_ActorTouchDamage(const AMobjtype: integer): integer;
begin
  Result := TRadixPickupsRoutines.RX_ActorTouchDamage(AMobjtype);
end;

function RX_ActorCanDamageWalls(const AMobjtype: integer): boolean;
begin
  Result := TRadixPickupsRoutines.RX_ActorCanDamageWalls(AMobjtype);
end;

procedure RX_ActorSkyFlight(const AMobjtype: integer; out AThrusky, APreventthrusky: boolean);
begin
  TRadixPickupsRoutines.RX_ActorSkyFlight(AMobjtype, AThrusky, APreventthrusky);
end;

function RX_ThingDamage(const ATh: Pmobj_t): integer;
begin
  Result := TRadixPickupsRoutines.RX_ThingDamage(ATh);
end;

//==============================================================================
//
// RX_ConfigureActors
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_ConfigureActors(const ATable: IRadixActorTable);
begin
  radix_actors := ATable;
end;

//==============================================================================
//
// RX_InitActors
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_InitActors;
var
  LIndex: integer;
  LThruspecies: boolean;
  LPatrol: integer;
begin
  if not Assigned(radix_actors) then
    I_Error('RX_InitActors(): RX_ConfigureActors() was not called');

  // On, as in Rad-X, now that the damage to the craft is the scale of P_DamageMobj of Rad-X (the
  // option turns it off, for the comparison)
  LThruspecies := M_CheckParm(THRUSPECIES_OPTION) = 0;
  altdamageoption := M_CheckParm(ALTDAMAGE_OPTION) > 0;

  SetLength(radixmobjinfo, nummobjtypes);
  SetLength(radixmobjhasinfo, nummobjtypes);
  for LIndex := 0 to nummobjtypes - 1 do
  begin
    radixmobjhasinfo[LIndex] := radix_actors.TryGet(Info_GetMobjName(LIndex), radixmobjinfo[LIndex]);
    // a thing that only a patch describes (the fields of Rad-X of a Thing block with a number)
    if not radixmobjhasinfo[LIndex] then
      radixmobjhasinfo[LIndex] := radix_actors.TryGetByNumber(LIndex, radixmobjinfo[LIndex]);
    if radixmobjhasinfo[LIndex] then
    begin
      if TRadixActorFlag.CustomPickup in radixmobjinfo[LIndex].Flags then
        mobjinfo[LIndex].flags := mobjinfo[LIndex].flags and not MF_SPECIAL;
      // MF3_EX_DONTBLOCKSPECIES of Rad-X is the "thru species" flag that the engine has now
      // (PIT_CheckThing): things of the same kind, or with the same ancestor, do not block each
      // other. Rad-X let any two things with the flag through (TRadixContactRules.PassesSpecies)
      if LThruspecies and (TRadixActorFlag.DontBlockSpecies in radixmobjinfo[LIndex].Flags) then
        mobjinfo[LIndex].flags3_ex := mobjinfo[LIndex].flags3_ex or MF3_EX_THRUSPECIES;
      // MF3_EX_LIMITPATROLRANGE / PatrolRange of Rad-X (P_LookForPlayers): a limit on the distance
      // of the pilot an enemy can pick is what "max target range" of the engine already is, so
      // P_LookForPlayers needs no change (TRadixContactRules.MaxTargetRange)
      LPatrol := TRadixContactRules.MaxTargetRange(TRadixActorFlag.LimitPatrolRange in radixmobjinfo[LIndex].Flags,
        radixmobjinfo[LIndex].PatrolRange);
      if LPatrol > 0 then
        mobjinfo[LIndex].maxtargetrange := LPatrol;
    end;
  end;
end;

//==============================================================================
//
// RX_ActorTouchDamage
//
//==============================================================================
class function TRadixPickupsRoutines.RX_ActorTouchDamage(const AMobjtype: integer): integer;
begin
  result := 0;
  if (AMobjtype < 0) or (AMobjtype >= Length(radixmobjhasinfo)) then
    exit;
  if radixmobjhasinfo[AMobjtype] then
    result := radixmobjinfo[AMobjtype].TouchDamage;
end;

//==============================================================================
//
// RX_ThingDamage
//
//==============================================================================
class function TRadixPickupsRoutines.RX_ThingDamage(const ATh: Pmobj_t): integer;
begin
  result := ATh.info.damage;
  if not altdamageoption then
    exit;
  if (ATh._type < 0) or (ATh._type >= Length(radixmobjhasinfo)) then
    exit;
  if radixmobjhasinfo[ATh._type] then
    result := TRadixDamageRules.ThingDamage(ATh.info.damage, radixmobjinfo[ATh._type].AltDamage,
      TRadixActorFlag.UseAltDamage in radixmobjinfo[ATh._type].Flags, true,
      TGameSession.DemoPlayback or TGameSession.DemoRecording);
end;

//==============================================================================
//
// RX_ActorSkyFlight
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_ActorSkyFlight(const AMobjtype: integer; out AThrusky, APreventthrusky: boolean);
begin
  AThrusky := false;
  APreventthrusky := false;
  if (AMobjtype < 0) or (AMobjtype >= Length(radixmobjhasinfo)) then
    exit;
  if radixmobjhasinfo[AMobjtype] then
  begin
    AThrusky := TRadixActorFlag.ThruSky in radixmobjinfo[AMobjtype].Flags;
    APreventthrusky := TRadixActorFlag.PreventThruSky in radixmobjinfo[AMobjtype].Flags;
  end;
end;

//==============================================================================
//
// RX_ActorCanDamageWalls
//
//==============================================================================
class function TRadixPickupsRoutines.RX_ActorCanDamageWalls(const AMobjtype: integer): boolean;
begin
  result := false;
  if (AMobjtype < 0) or (AMobjtype >= Length(radixmobjhasinfo)) then
    exit;
  if radixmobjhasinfo[AMobjtype] then
    result := TRadixActorFlag.CanDamageWalls in radixmobjinfo[AMobjtype].Flags;
end;

//==============================================================================
//
// RX_ReadInventory
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_ReadInventory(const AP: Pplayer_t; const ARp: Pradixplayer_t; out AInv: TRadixInventory);
var
  LIndex: integer;
begin
  AInv.Shield := AP.health;
  AInv.Armor := AP.armorpoints;
  AInv.Energy := ARp.energy;
  AInv.EnergyReserve := ARp.energy_reserve;
  for LIndex := 0 to RADIX_AMMO_TYPES - 1 do
  begin
    AInv.Ammo[LIndex] := AP.ammo[LIndex];
    AInv.MaxAmmo[LIndex] := AP.maxammo[LIndex];
  end;
  for LIndex := 0 to RADIX_WEAPONS - 1 do
    AInv.WeaponOwned[LIndex] := AP.weaponowned[LIndex] <> 0;
  AInv.PendingWeapon := -1;
  AInv.Powers[TRadixPowerUp.RapidShield] := ARp.radixpowers[Ord(rpu_rapidshield)];
  AInv.Powers[TRadixPowerUp.RapidEnergy] := ARp.radixpowers[Ord(rpu_rapidenergy)];
  AInv.Powers[TRadixPowerUp.ManeuverJets] := ARp.radixpowers[Ord(rpu_maneuverjets)];
  AInv.Powers[TRadixPowerUp.NightVision] := ARp.radixpowers[Ord(rpu_nightvision)];
  AInv.Powers[TRadixPowerUp.Alds] := ARp.radixpowers[Ord(rpu_alds)];
  AInv.PlasmaBombs := ARp.plasmabombs;
  AInv.NeutronCannonLevel := ARp.neutroncannonlevel;
  AInv.NeutronSpreaderLevel := ARp.neutronspreaderlevel;
end;

//==============================================================================
//
// RX_WriteInventory
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_WriteInventory(const AP: Pplayer_t; const ARp: Pradixplayer_t; const AInv: TRadixInventory);
var
  LIndex: integer;
begin
  AP.health := AInv.Shield;
  if Assigned(AP.mo) then
    AP.mo.health := AInv.Shield;
  AP.armorpoints := AInv.Armor;
  AP.armortype := (AInv.Armor + 99) div 100;
  ARp.energy := AInv.Energy;
  ARp.energy_reserve := AInv.EnergyReserve;
  for LIndex := 0 to RADIX_AMMO_TYPES - 1 do
    AP.ammo[LIndex] := AInv.Ammo[LIndex];
  for LIndex := 0 to RADIX_WEAPONS - 1 do
    AP.weaponowned[LIndex] := Ord(AInv.WeaponOwned[LIndex]);
  if AInv.PendingWeapon >= 0 then
    AP.pendingweapon := weapontype_t(AInv.PendingWeapon);
  ARp.radixpowers[Ord(rpu_rapidshield)] := AInv.Powers[TRadixPowerUp.RapidShield];
  ARp.radixpowers[Ord(rpu_rapidenergy)] := AInv.Powers[TRadixPowerUp.RapidEnergy];
  ARp.radixpowers[Ord(rpu_maneuverjets)] := AInv.Powers[TRadixPowerUp.ManeuverJets];
  ARp.radixpowers[Ord(rpu_nightvision)] := AInv.Powers[TRadixPowerUp.NightVision];
  ARp.radixpowers[Ord(rpu_alds)] := AInv.Powers[TRadixPowerUp.Alds];
  ARp.plasmabombs := AInv.PlasmaBombs;
  ARp.neutroncannonlevel := AInv.NeutronCannonLevel;
  ARp.neutronspreaderlevel := AInv.NeutronSpreaderLevel;
end;

//==============================================================================
//
// RX_PilotLimits
//
//==============================================================================
class function TRadixPickupsRoutines.RX_PilotLimits: TRadixPilotLimits;
begin
  result := TRadixPilotLimits.Default;
  result.SpawnShield := PLAYERSPAWNSHIELD;
  result.SpawnEnergy := PLAYERSPAWNENERGY;
end;

var
  pickuptoucher: Pmobj_t;
  pickupfound: Pmobj_t;

//==============================================================================
//
// PIT_FindRadixPickup
// The first custom pickup that the craft touches
//
//==============================================================================
class function TRadixPickupsRoutines.PIT_FindRadixPickup(AThing: Pmobj_t): boolean;
var
  LBlockdist: fixed_t;
  LDelta: fixed_t;
begin
  result := true;
  if (AThing._type < 0) or (AThing._type >= Length(radixmobjhasinfo)) then
    exit;
  if not radixmobjhasinfo[AThing._type] then
    exit;
  if not (TRadixActorFlag.CustomPickup in radixmobjinfo[AThing._type].Flags) then
    exit;

  LBlockdist := AThing.radius + pickuptoucher.radius;
  if (abs(AThing.x - pickuptoucher.x) >= LBlockdist) or (abs(AThing.y - pickuptoucher.y) >= LBlockdist) then
    exit;

  LDelta := AThing.z - pickuptoucher.z;
  if (LDelta > pickuptoucher.height) or (LDelta < -AThing.height) then
    exit; // out of reach

  pickupfound := AThing;
  result := false;
end;

//==============================================================================
//
// RX_PilotTouchPickups
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_PilotTouchPickups(const AP: Pplayer_t; const ARp: Pradixplayer_t);
var
  LXl, LXh, LYl, LYh: integer;
  LBx, LBy: integer;
  LR: fixed_t;
  LInv: TRadixInventory;
  LInfo: TRadixActorInfo;
  LRes: TRadixPickupResult;
  LSpecial: Pmobj_t;
begin
  if ARp.lastbonustime = TTickState.LevelTime then
    exit;

  pickuptoucher := AP.mo;
  pickupfound := nil;
  LR := AP.mo.radius + MAXRADIUS;
  LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(AP.mo.x) - LR - int64(bmaporgx));
  LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(AP.mo.x) + LR - int64(bmaporgx));
  LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(AP.mo.y) - LR - int64(bmaporgy));
  LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(AP.mo.y) + LR - int64(bmaporgy));
  for LBx := LXl to LXh do
  begin
    for LBy := LYl to LYh do
      if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, PIT_FindRadixPickup) then
        break;
    if Assigned(pickupfound) then
      break;
  end;

  LSpecial := pickupfound;
  if not Assigned(LSpecial) then
    exit;

  LInfo := radixmobjinfo[LSpecial._type];
  RX_ReadInventory(AP, ARp, LInv);
  LRes := TRadixPilotRules.Pickup(LInfo, mobjinfo[LSpecial._type].doomednum, TGameSession.GameEpisode,
    TGameSession.GameSkill = sk_nightmare, RX_PilotLimits, LInv);
  if not LRes.Taken then
    exit;
  RX_WriteInventory(AP, ARp, LInv);

  ARp.lastbonustime := TTickState.LevelTime;
  case LRes.Message of
    TRadixPickupMessage.NeutronCannons:
      AP._message := ShortString(Format(neutronlevelmessages[ARp.neutroncannonlevel], [S_NEUTRONCANNONS]));
    TRadixPickupMessage.NeutronSpreader:
      AP._message := ShortString(Format(neutronlevelmessages[ARp.neutronspreaderlevel], [S_NEUTRONSPREADER]));
    TRadixPickupMessage.EnhancedEpc:
      AP._message := S_ENHANCEDEPC;
    TRadixPickupMessage.SuperEpc:
      AP._message := S_SUPEREPC;
  else
    AP._message := ShortString(LInfo.PickupMessage);
  end;

  if LSpecial.flags and MF_COUNTITEM <> 0 then
    AP.itemcount := AP.itemcount + 1;
  TMobjBaseRoutines.P_RemoveMobj(LSpecial);
  AP.bonuscount := AP.bonuscount + BONUSADD;
  if (AP = @TGameSession.Players[TGameSession.ConsolePlayer]) and (LInfo.PickupSound <> '') then
    TSoundRoutines.S_StartSound(nil, LInfo.PickupSound);
end;

//==============================================================================
//
// RX_PilotInventoryTick
//
//==============================================================================
class procedure TRadixPickupsRoutines.RX_PilotInventoryTick(const AP: Pplayer_t);
var
  LRp: Pradixplayer_t;
  LInv: TRadixInventory;
  LLimits: TRadixPilotLimits;
begin
  LRp := RX_PlayerState(AP);
  LLimits := RX_PilotLimits;

  if LRp.energyweaponfiretics > 0 then
    dec(LRp.energyweaponfiretics);

  RX_ReadInventory(AP, LRp, LInv);
  TRadixPilotRules.TickPowers(LInv);
  TRadixPilotRules.Regenerate(TTickState.LevelTime, AP.damagecount <> 0, LRp.energyweaponfiretics > 0, LLimits, LInv);
  RX_WriteInventory(AP, LRp, LInv);
  LRp.threat := TRadixPilotRules.Threat(AP.health, LLimits);

  RX_PilotTouchPickups(AP, LRp);
end;

end.
