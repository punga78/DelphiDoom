//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_things;
{$I Doom32.inc}

interface

uses
  d_delphi,
  info_h,
  p_mobj_h;

const
  TranslateThingType: array[0..108] of mobjtype_t = (
    MT_MAPSPOT,           // T_NONE
    MT_CENTAUR,           // T_CENTAUR
    MT_CENTAURLEADER,     // T_CENTAURLEADER
    MT_DEMON,             // T_DEMON
    MT_ETTIN,             // T_ETTIN
    MT_FIREDEMON,         // T_FIREGARGOYLE
    MT_SERPENT,           // T_WATERLURKER
    MT_SERPENTLEADER,     // T_WATERLURKERLEADER
    MT_WRAITH,            // T_WRAITH
    MT_WRAITHB,           // T_WRAITHBURIED
    MT_FIREBALL1,         // T_FIREBALL1
    MT_MANA1,             // T_MANA1
    MT_MANA2,             // T_MANA2
    MT_SPEEDBOOTS,        // T_ITEMBOOTS
    MT_ARTIEGG,           // T_ITEMEGG
    MT_ARTIFLY,           // T_ITEMFLIGHT
    MT_SUMMONMAULATOR,    // T_ITEMSUMMON
    MT_TELEPORTOTHER,     // T_ITEMTPORTOTHER
    MT_ARTITELEPORT,      // T_ITEMTELEPORT
    MT_BISHOP,            // T_BISHOP
    MT_ICEGUY,            // T_ICEGOLEM
    MT_BRIDGE,            // T_BRIDGE
    MT_BOOSTARMOR,        // T_DRAGONSKINBRACERS
    MT_HEALINGBOTTLE,     // T_ITEMHEALTHPOTION
    MT_HEALTHFLASK,       // T_ITEMHEALTHFLASK
    MT_ARTISUPERHEAL,     // T_ITEMHEALTHFULL
    MT_BOOSTMANA,         // T_ITEMBOOSTMANA
    MT_FW_AXE,            // T_FIGHTERAXE
    MT_FW_HAMMER,         // T_FIGHTERHAMMER
    MT_FW_SWORD1,         // T_FIGHTERSWORD1
    MT_FW_SWORD2,         // T_FIGHTERSWORD2
    MT_FW_SWORD3,         // T_FIGHTERSWORD3
    MT_CW_SERPSTAFF,      // T_CLERICSTAFF
    MT_CW_HOLY1,          // T_CLERICHOLY1
    MT_CW_HOLY2,          // T_CLERICHOLY2
    MT_CW_HOLY3,          // T_CLERICHOLY3
    MT_MW_CONE,           // T_MAGESHARDS
    MT_MW_STAFF1,         // T_MAGESTAFF1
    MT_MW_STAFF2,         // T_MAGESTAFF2
    MT_MW_STAFF3,         // T_MAGESTAFF3
    MT_EGGFX,             // T_MORPHBLAST
    MT_ROCK1,             // T_ROCK1
    MT_ROCK2,             // T_ROCK2
    MT_ROCK3,             // T_ROCK3
    MT_DIRT1,             // T_DIRT1
    MT_DIRT2,             // T_DIRT2
    MT_DIRT3,             // T_DIRT3
    MT_DIRT4,             // T_DIRT4
    MT_DIRT5,             // T_DIRT5
    MT_DIRT6,             // T_DIRT6
    MT_ARROW,             // T_ARROW
    MT_DART,              // T_DART
    MT_POISONDART,        // T_POISONDART
    MT_RIPPERBALL,        // T_RIPPERBALL
    MT_SGSHARD1,          // T_STAINEDGLASS1
    MT_SGSHARD2,          // T_STAINEDGLASS2
    MT_SGSHARD3,          // T_STAINEDGLASS3
    MT_SGSHARD4,          // T_STAINEDGLASS4
    MT_SGSHARD5,          // T_STAINEDGLASS5
    MT_SGSHARD6,          // T_STAINEDGLASS6
    MT_SGSHARD7,          // T_STAINEDGLASS7
    MT_SGSHARD8,          // T_STAINEDGLASS8
    MT_SGSHARD9,          // T_STAINEDGLASS9
    MT_SGSHARD0,          // T_STAINEDGLASS0
    MT_PROJECTILE_BLADE,  // T_BLADE
    MT_ICESHARD,          // T_ICESHARD
    MT_FLAME_SMALL,       // T_FLAME_SMALL
    MT_FLAME_LARGE,       // T_FLAME_LARGE
    MT_ARMOR_1,           // T_MESHARMOR
    MT_ARMOR_2,           // T_FALCONSHIELD
    MT_ARMOR_3,           // T_PLATINUMHELM
    MT_ARMOR_4,           // T_AMULETOFWARDING
    MT_ARTIPOISONBAG,     // T_ITEMFLECHETTE
    MT_ARTITORCH,         // T_ITEMTORCH
    MT_BLASTRADIUS,       // T_ITEMREPULSION
    MT_MANA3,             // T_MANA3
    MT_ARTIPUZZSKULL,     // T_PUZZSKULL
    MT_ARTIPUZZGEMBIG,    // T_PUZZGEMBIG
    MT_ARTIPUZZGEMRED,    // T_PUZZGEMRED
    MT_ARTIPUZZGEMGREEN1, // T_PUZZGEMGREEN1
    MT_ARTIPUZZGEMGREEN2, // T_PUZZGEMGREEN2
    MT_ARTIPUZZGEMBLUE1,  // T_PUZZGEMBLUE1
    MT_ARTIPUZZGEMBLUE2,  // T_PUZZGEMBLUE2
    MT_ARTIPUZZBOOK1,     // T_PUZZBOOK1
    MT_ARTIPUZZBOOK2,     // T_PUZZBOOK2
    MT_KEY1,              // T_METALKEY
    MT_KEY2,              // T_SMALLMETALKEY
    MT_KEY3,              // T_AXEKEY
    MT_KEY4,              // T_FIREKEY
    MT_KEY5,              // T_GREENKEY
    MT_KEY6,              // T_MACEKEY
    MT_KEY7,              // T_SILVERKEY
    MT_KEY8,              // T_RUSTYKEY
    MT_KEY9,              // T_HORNKEY
    MT_KEYA,              // T_SERPENTKEY
    MT_WATER_DRIP,        // T_WATERDRIP
    MT_FLAME_SMALL_TEMP,  // T_TEMPSMALLFLAME
    MT_FLAME_SMALL,       // T_PERMSMALLFLAME
    MT_FLAME_LARGE_TEMP,  // T_TEMPLARGEFLAME
    MT_FLAME_LARGE,       // T_PERMLARGEFLAME
    MT_DEMON_MASH,        // T_DEMON_MASH
    MT_DEMON2_MASH,       // T_DEMON2_MASH
    MT_ETTIN_MASH,        // T_ETTIN_MASH
    MT_CENTAUR_MASH,      // T_CENTAUR_MASH
    MT_THRUSTFLOOR_UP,    // T_THRUSTSPIKEUP
    MT_THRUSTFLOOR_DOWN,  // T_THRUSTSPIKEDOWN
    MT_WRAITHFX4,         // T_FLESH_DRIP1
    MT_WRAITHFX5,         // T_FLESH_DRIP2
    MT_WRAITHFX2          // T_SPARK_DRIP
  );

//==============================================================================
//
// EVH_ThingActivate
//
//==============================================================================
function EVH_ThingActivate(ATid: integer): boolean;

//==============================================================================
//
// EVH_ThingDeactivate
//
//==============================================================================
function EVH_ThingDeactivate(ATid: integer): boolean;

//==============================================================================
//
// EVH_ThingRemove
//
//==============================================================================
function EVH_ThingRemove(ATid: integer): boolean;

//==============================================================================
//
// EVH_ThingDestroy
//
//==============================================================================
function EVH_ThingDestroy(ATid: integer): boolean;

//==============================================================================
//
// EVH_ThingProjectile
//
//==============================================================================
function EVH_ThingProjectile(AArgs: PByteArray; AGravity: boolean): boolean;

//==============================================================================
//
// EVH_ThingSpawn
//
//==============================================================================
function EVH_ThingSpawn(AArgs: PByteArray; AFog: boolean): boolean;

type
  /// <summary>
  ///   The thing specials of Hexen as static methods with the names of the old free routines (issue #266): no virtual call
  ///   and no interface. The old names stay in the interface as delegates
  /// </summary>
  THexenThingRoutines = class sealed
  strict private
    /// <summary>Activates a single thing</summary>
    class function P_ActivateThing(AMobj: Pmobj_t): boolean; static;
    /// <summary>Deactivates a single thing</summary>
    class function P_DeactivateThing(AMobj: Pmobj_t): boolean; static;
  public
    /// <summary>Fires a missile from every thing with the given TID</summary>
    class function EVH_ThingProjectile(AArgs: PByteArray; AGravity: boolean): boolean; static;
    /// <summary>Spawns a thing at every thing with the given TID</summary>
    class function EVH_ThingSpawn(AArgs: PByteArray; AFog: boolean): boolean; static;
    /// <summary>Activates the things with the given TID</summary>
    class function EVH_ThingActivate(ATid: integer): boolean; static;
    /// <summary>Deactivates the things with the given TID</summary>
    class function EVH_ThingDeactivate(ATid: integer): boolean; static;
    /// <summary>Removes the things with the given TID</summary>
    class function EVH_ThingRemove(ATid: integer): boolean; static;
    /// <summary>Destroys the shootable things with the given TID</summary>
    class function EVH_ThingDestroy(ATid: integer): boolean; static;
  end;

implementation

uses
  g_game,
  a_action,
  info,
  m_fixed,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_sounds,
  p_map,
  p_inter,
  tables,
  sounddata,
  udmf_telept,
  s_sound;

//==============================================================================
//
// EVH_ThingProjectile
//
//==============================================================================
class function THexenThingRoutines.EVH_ThingProjectile(AArgs: PByteArray; AGravity: boolean): boolean;
var
  LTid: integer;
  LAngle: angle_t;
  LFineAngle: integer;
  LSpeed: fixed_t;
  LVerticalSpeed: fixed_t;
  LMobjType: mobjtype_t;
  LMobj: Pmobj_t;
  LNewMobj: Pmobj_t;
  LSearcher: integer;
begin
  Result := false;
  LSearcher := -1;
  LTid := AArgs[0];
  LMobjType := TranslateThingType[AArgs[1]];
  if TGameSession.NoMonsters and (mobjinfo[Ord(LMobjType)].flags and MF_COUNTKILL <> 0) then
  begin // Don't spawn monsters if -nomonsters
    exit;
  end;

  LAngle := AArgs[2] * $1000000;
  LFineAngle := LAngle shr ANGLETOFINESHIFT;
  LSpeed := AArgs[3] * 8192;
  LVerticalSpeed := AArgs[4] * 8192;
  while P_FindMobjFromTID(LTid, @LSearcher, LMobj) <> nil do // stile-ok: S14 Assigned vuole una variabile, qui c'e' una chiamata
  begin
    LNewMobj := TMobjBaseRoutines.P_SpawnMobj(LMobj.x, LMobj.y, LMobj.z, Ord(LMobjType));
    TMobjSoundRoutines.A_SeeSound(LNewMobj, LNewMobj);
    LNewMobj.target := LMobj; // Originator
    LNewMobj.angle := LAngle;
    LNewMobj.momx := TEngineFixedRoutines.FixedMul(LSpeed, finecosine[LFineAngle]);
    LNewMobj.momy := TEngineFixedRoutines.FixedMul(LSpeed, finesine[LFineAngle]);
    LNewMobj.momz := LVerticalSpeed;
    LNewMobj.flags2 := LNewMobj.flags2 or MF2_DROPPED; // Don't respawn
    if AGravity then
    begin
      LNewMobj.flags := LNewMobj.flags and not MF_NOGRAVITY;
      LNewMobj.flags2 := LNewMobj.flags2 or MF2_LOGRAV;
      LNewMobj.flags_ex := LNewMobj.flags_ex or MF_EX_LOWGRAVITY;
    end;
    if TMobjBaseRoutines.P_CheckMissileSpawn(LNewMobj) then
      Result := true;
  end;
end;

//==============================================================================
//
// EVH_ThingSpawn
//
//==============================================================================
class function THexenThingRoutines.EVH_ThingSpawn(AArgs: PByteArray; AFog: boolean): boolean;
var
  LTid: integer;
  LAngle: angle_t;
  LMobj: Pmobj_t;
  LNewMobj: Pmobj_t;
  LFogMobj: Pmobj_t;
  LMobjType: mobjtype_t;
  LSearcher: integer;
  LZ: fixed_t;
begin
  Result := false;
  LSearcher := -1;
  LTid := AArgs[0];
  LMobjType := TranslateThingType[AArgs[1]];
  if TGameSession.NoMonsters and (mobjinfo[Ord(LMobjType)].flags and MF_COUNTKILL <> 0) then
  begin // Don't spawn monsters if -nomonsters
    exit;
  end;

  LAngle := AArgs[2] * $1000000;
  while P_FindMobjFromTID(LTid, @LSearcher, LMobj) <> nil do // stile-ok: S14 Assigned vuole una variabile, qui c'e' una chiamata
  begin
    if (mobjinfo[Ord(LMobjType)].flags2 and MF2_FLOATBOB <> 0) or (mobjinfo[Ord(LMobjType)].flags_ex and MF_EX_FLOATBOB <> 0) then
      LZ := LMobj.z - LMobj.floorz
    else
      LZ := LMobj.z;
    LNewMobj := TMobjBaseRoutines.P_SpawnMobj(LMobj.x, LMobj.y, LZ, Ord(LMobjType));
    if not TMapBaseRoutines.P_TestMobjLocation(LNewMobj) then
    begin // Didn't fit
      TMobjBaseRoutines.P_RemoveMobj(LNewMobj);
    end
    else
    begin
      LNewMobj.angle := LAngle;
      if AFog then
      begin
        LFogMobj := TMobjBaseRoutines.P_SpawnMobj(LMobj.x, LMobj.y, LMobj.z + TELEFOGHEIGHT, Ord(MT_TFOG));
        TSoundRoutines.S_StartSound(LFogMobj, Ord(SFX_TELEPORT));
      end;
      LNewMobj.flags2 := LNewMobj.flags2 or MF2_DROPPED; // Don't respawn
      if (LNewMobj.flags2 and MF2_FLOATBOB <> 0) or (LNewMobj.flags_ex and MF_EX_FLOATBOB <> 0) then
        LNewMobj.special1 := LNewMobj.z - LNewMobj.floorz;
      Result := true;
    end;
  end;
end;

//==============================================================================
//
// P_ActivateThing
//
//==============================================================================
class function THexenThingRoutines.P_ActivateThing(AMobj: Pmobj_t): boolean;
begin
  if AMobj.flags and MF_COUNTKILL <> 0 then
  begin // Monster
    if AMobj.flags2 and MF2_DORMANT <> 0 then
    begin
      AMobj.flags2 := AMobj.flags2 and not MF2_DORMANT;
      AMobj.tics := 1;
      Result := true;
    end
    else
      Result := false;
    exit;
  end;

  case AMobj._type of

    Ord(MT_ZTWINEDTORCH),
    Ord(MT_ZTWINEDTORCH_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZTWINEDTORCH_1);
        TSoundRoutines.S_StartSound(AMobj, Ord(SFX_IGNITE));
      end;

    Ord(MT_ZWALLTORCH),
    Ord(MT_ZWALLTORCH_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZWALLTORCH1);
        TSoundRoutines.S_StartSound(AMobj, Ord(SFX_IGNITE));
      end;

    Ord(MT_ZGEMPEDESTAL):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZGEMPEDESTAL2);
      end;

    Ord(MT_ZWINGEDSTATUENOSKULL):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZWINGEDSTATUENOSKULL2);
      end;

    Ord(MT_THRUSTFLOOR_UP),
    Ord(MT_THRUSTFLOOR_DOWN):
      begin
        if AMobj.args[0] = 0 then
        begin
          TSoundRoutines.S_StartSound(AMobj, Ord(SFX_THRUSTSPIKE_LOWER));
          AMobj.flags2 := AMobj.flags2 and not MF2_DONTDRAW;
          if AMobj.args[1] <> 0 then
            TMobjBaseRoutines.P_SetMobjState(AMobj, S_BTHRUSTRAISE1)
          else
            TMobjBaseRoutines.P_SetMobjState(AMobj, S_THRUSTRAISE1);
        end;
      end;

    Ord(MT_ZFIREBULL),
    Ord(MT_ZFIREBULL_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZFIREBULL_BIRTH);
        TSoundRoutines.S_StartSound(AMobj, Ord(SFX_IGNITE));
      end;

    Ord(MT_ZBELL):
      begin
        if AMobj.health > 0 then
        begin
          TInteractionRoutines.P_DamageMobj(AMobj, nil, nil, 10); // 'ring' the bell
        end;
      end;

    Ord(MT_ZCAULDRON),
    Ord(MT_ZCAULDRON_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZCAULDRON1);
        TSoundRoutines.S_StartSound(AMobj, Ord(SFX_IGNITE));
      end;

    Ord(MT_FLAME_SMALL):
      begin
        TSoundRoutines.S_StartSound(AMobj, Ord(SFX_IGNITE));
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_FLAME_SMALL1);
      end;

    Ord(MT_FLAME_LARGE):
      begin
        TSoundRoutines.S_StartSound(AMobj, Ord(SFX_IGNITE));
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_FLAME_LARGE1);
      end;

    Ord(MT_BAT_SPAWNER):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_SPAWNBATS1);
      end;

  else
    begin
      Result := false;
      exit;
    end;

  end;
  Result := true;
end;

//==============================================================================
//
// EVH_ThingActivate
//
//==============================================================================
class function THexenThingRoutines.EVH_ThingActivate(ATid: integer): boolean;
var
  LMobj: Pmobj_t;
  LSearcher: integer;
begin
  Result := false;
  LSearcher := -1;
  while P_FindMobjFromTID(ATid, @LSearcher, LMobj) <> nil do // stile-ok: S14 Assigned vuole una variabile, qui c'e' una chiamata
    if P_ActivateThing(LMobj) then
      Result := true;
end;

//==============================================================================
//
// P_DeactivateThing
//
//==============================================================================
class function THexenThingRoutines.P_DeactivateThing(AMobj: Pmobj_t): boolean;
begin
  if AMobj.flags and MF_COUNTKILL <> 0 then
  begin // Monster
    if AMobj.flags2 and MF2_DORMANT = 0 then
    begin
      AMobj.flags2 := AMobj.flags2 or MF2_DORMANT;
      AMobj.tics := -1;
      Result := true;
    end
    else
      Result := false;
    exit;
  end;

  case AMobj._type of

    Ord(MT_ZTWINEDTORCH),
    Ord(MT_ZTWINEDTORCH_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZTWINEDTORCH_UNLIT);
      end;

    Ord(MT_ZWALLTORCH),
    Ord(MT_ZWALLTORCH_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZWALLTORCH_U);
      end;

    Ord(MT_THRUSTFLOOR_UP),
    Ord(MT_THRUSTFLOOR_DOWN):
      begin
        if AMobj.args[0] = 1 then
        begin
          TSoundRoutines.S_StartSound(AMobj, Ord(SFX_THRUSTSPIKE_RAISE));
          if AMobj.args[1] <> 0 then
            TMobjBaseRoutines.P_SetMobjState(AMobj, S_BTHRUSTLOWER)
          else
            TMobjBaseRoutines.P_SetMobjState(AMobj, S_THRUSTLOWER);
        end;
      end;

    Ord(MT_ZFIREBULL),
    Ord(MT_ZFIREBULL_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZFIREBULL_DEATH);
      end;

    Ord(MT_ZCAULDRON),
    Ord(MT_ZCAULDRON_UNLIT):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_ZCAULDRON_U);
      end;

    Ord(MT_FLAME_SMALL):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_FLAME_SDORM1);
      end;

    Ord(MT_FLAME_LARGE):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_FLAME_LDORM1);
      end;

    Ord(MT_BAT_SPAWNER):
      begin
        TMobjBaseRoutines.P_SetMobjState(AMobj, S_SPAWNBATS_OFF);
      end;

  else
    begin
      Result := false;
      exit;
    end;

  end;

  Result := true;
end;

//==============================================================================
//
// EVH_ThingDeactivate
//
//==============================================================================
class function THexenThingRoutines.EVH_ThingDeactivate(ATid: integer): boolean;
var
  LMobj: Pmobj_t;
  LSearcher: integer;
begin
  Result := false;
  LSearcher := -1;
  while P_FindMobjFromTID(ATid, @LSearcher, LMobj) <> nil do // stile-ok: S14 Assigned vuole una variabile, qui c'e' una chiamata
    if P_DeactivateThing(LMobj) then
      Result := true;
end;

//==============================================================================
//
// EVH_ThingRemove
//
//==============================================================================
class function THexenThingRoutines.EVH_ThingRemove(ATid: integer): boolean;
var
  LMobj: Pmobj_t;
  LSearcher: integer;
begin
  Result := false;
  LSearcher := -1;
  while P_FindMobjFromTID(ATid, @LSearcher, LMobj) <> nil do // stile-ok: S14 Assigned vuole una variabile, qui c'e' una chiamata
  begin
    Result := true;
    if LMobj._type = Ord(MT_BRIDGE) then
    begin
      THexenActions.A_BridgeRemove(LMobj);
      exit;
    end;
    TMobjBaseRoutines.P_RemoveMobj(LMobj);
  end;
end;

//==============================================================================
//
// EVH_ThingDestroy
//
//==============================================================================
class function THexenThingRoutines.EVH_ThingDestroy(ATid: integer): boolean;
var
  LMobj: Pmobj_t;
  LSearcher: integer;
begin
  Result := false;
  LSearcher := -1;
  while P_FindMobjFromTID(ATid, @LSearcher, LMobj) <> nil do // stile-ok: S14 Assigned vuole una variabile, qui c'e' una chiamata
  begin
    if LMobj.flags and MF_SHOOTABLE <> 0 then
    begin
      TInteractionRoutines.P_DamageMobj(LMobj, nil, nil, 10000);
      Result := true;
    end;
  end;
end;

function EVH_ThingProjectile(AArgs: PByteArray; AGravity: boolean): boolean;
begin
  Result := THexenThingRoutines.EVH_ThingProjectile(AArgs, AGravity);
end;

function EVH_ThingSpawn(AArgs: PByteArray; AFog: boolean): boolean;
begin
  Result := THexenThingRoutines.EVH_ThingSpawn(AArgs, AFog);
end;

function EVH_ThingActivate(ATid: integer): boolean;
begin
  Result := THexenThingRoutines.EVH_ThingActivate(ATid);
end;

function EVH_ThingDeactivate(ATid: integer): boolean;
begin
  Result := THexenThingRoutines.EVH_ThingDeactivate(ATid);
end;

function EVH_ThingRemove(ATid: integer): boolean;
begin
  Result := THexenThingRoutines.EVH_ThingRemove(ATid);
end;

function EVH_ThingDestroy(ATid: integer): boolean;
begin
  Result := THexenThingRoutines.EVH_ThingDestroy(ATid);
end;

end.
