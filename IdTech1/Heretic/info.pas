//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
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
//  DESCRIPTION:
//   Thing frame/state LUT
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit info;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  info_h,
  DelphiDoom.Heretic.InfoData;

type
  statesArray_t = packed array[0..$FFFF] of state_t;
  PstatesArray_t = ^statesArray_t;

  mobjinfoArray_t = packed array[0..Ord(DO_NUMMOBJTYPES) - 1] of mobjinfo_t;
  PmobjinfoArray_t = ^mobjinfoArray_t;

  sprnamesArray_t = packed array[0..$FFFF] of string[4];
  PsprnamesArray_t = ^sprnamesArray_t;

const
  DEFPUSHFACTOR = FRACUNIT div 4;

const
  // The sprite names that the game was built with, from the generated unit (issue #272, slice 5); the
  // old name stays for DEHACKED and the exports
  DO_sprnames: PsprnamesArray_t = @DG_sprnames;

type
  /// <summary>
  ///   The start up routines of the info tables of the game, as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TInfoRoutines = class sealed
  public
    const
      numstates: integer = Ord(DO_NUMSTATES);
      numrealstates: integer = Ord(DO_NUMSTATES);
      numsprites: integer = Ord(DO_NUMSPRITES);
      nummobjtypes: integer = Ord(DO_NUMMOBJTYPES);
      numrealmobjtypes: integer = Ord(DO_NUMMOBJTYPES);
    class var
      states: PstatesArray_t;
      sprnames: PIntegerArray;
      mobjinfo: PmobjinfoArray_t;
      pDO_mobjinfo: PmobjinfoArray_t;
      pDO_states: Pstate_t;
  public
    /// <summary>
    ///   Builds the tables of states, sprites and things from the built in ones
    /// </summary>
    class procedure Info_Init(const AUseThinkers: boolean); static;
    /// <summary>
    ///   Finds the things that the engine looks up by name; after the ACTORDEF lumps
    /// </summary>
    class procedure Info_ResolveActordefActors; static;
  end;

implementation

uses
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_gender,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_mobj_h,
  DelphiDoom.Engine.World.SpecialRespawn,
  p_common,
  p_spec_h,
  info_common,
  info_export,
  r_renderstyle,
  sounddata;

// The tables come from the generated unit (issue #272, slice 5): Info_Init copies them by the counts of the
// enums of info_h and the initialization of this unit copies the sounds and the songs by the counts of sounddata
// (slice 7), so a unit generated from another data file must not compile. The order of every value of the enums
// is checked by the generated unit itself
{$IF (DG_NUMSTATES <> Ord(DO_NUMSTATES)) or (DG_NUMMOBJTYPES <> Ord(DO_NUMMOBJTYPES)) or
  (DG_NUMSPRITES <> Ord(DO_NUMSPRITES)) or (DG_NUMSFX <> Ord(DO_NUMSFX)) or (DG_NUMMUSIC <> Ord(DO_NUMMUSIC))}
{$MESSAGE FATAL 'DelphiDoom.Heretic.InfoData does not have the states, things, sprites, sounds and songs of the game'}
{$IFEND}

// The generated unit has the flags of the things and of the states as numbers (slice 7): every flag that its data
// uses must keep the bit that the DEHACKED tables give it (the index in the list of the names of the flags), or
// the number would mean another flag
{$IF (MF_SPECIAL <> $1) or (MF_SOLID <> $2) or (MF_SHOOTABLE <> $4) or (MF_NOSECTOR <> $8) or
  (MF_NOBLOCKMAP <> $10) or (MF_SPAWNCEILING <> $100) or (MF_NOGRAVITY <> $200) or (MF_DROPOFF <> $400) or
  (MF_PICKUP <> $800) or (MF_FLOAT <> $4000) or (MF_MISSILE <> $10000) or (MF_SHADOW <> $40000) or
  (MF_NOBLOOD <> $80000) or (MF_COUNTKILL <> $400000) or (MF_COUNTITEM <> $800000) or (MF_NOTDMATCH <> $2000000) or
  (MF2_LOGRAV <> $1) or (MF2_WINDTHRUST <> $2) or (MF2_FLOORBOUNCE <> $4) or (MF2_THRUGHOST <> $8) or
  (MF2_FOOTCLIP <> $20) or (MF2_SPAWNFLOAT <> $40) or (MF2_NOTELEPORT <> $80) or (MF2_RIP <> $100) or
  (MF2_PUSHABLE <> $200) or (MF2_SLIDE <> $400) or (MF2_PASSMOBJ <> $1000) or (MF2_CANNOTPUSH <> $2000) or
  (MF2_BOSS <> $8000) or (MF2_FIREDAMAGE <> $10000) or (MF2_TELESTOMP <> $40000) or (MF2_FLOATBOB <> $80000) or
  (MF2_EX_DONOTRENDERSHADOW <> $2000) or (MF2_EX_NOHITFLOOR <> $10000) or (MF4_EX_RANGEHALF <> $200) or
  (MF5_EX_PUSHWALL <> $1) or (MF5_EX_MCROSS <> $2) or (MF5_EX_PCROSS <> $4) or (MF5_EX_IMPACT <> $8)}
{$MESSAGE FATAL 'a flag that the data of DelphiDoom.Heretic.InfoData uses has another value'}
{$IFEND}

//==============================================================================
//
// Info_Init
//
//==============================================================================
class procedure TInfoRoutines.Info_Init(const AUseThinkers: boolean);
var
  LIndex: integer;
begin
  TInfoCommonRoutines.Info_InitDnLookUp;

  TInfoRoutines.pDO_mobjinfo := @DG_mobjinfo;
  TInfoRoutines.pDO_states := @DG_states[0];
  if not Assigned(TInfoRoutines.states) then
  begin
    TInfoRoutines.states := TDelphiRoutines.malloc(Ord(DO_NUMSTATES) * SizeOf(state_t));
    TDelphiRoutines.memcpy(TInfoRoutines.states, @DG_states, Ord(DO_NUMSTATES) * SizeOf(state_t));
  end;

  if not Assigned(TInfoRoutines.sprnames) then
  begin
    TInfoRoutines.sprnames := TDelphiRoutines.malloc(Ord(DO_NUMSPRITES) * 4 + 4);
    for LIndex := 0 to Ord(DO_NUMSPRITES) - 1 do
      TInfoRoutines.sprnames[LIndex] := Ord(DG_sprnames[LIndex][1]) +
                          Ord(DG_sprnames[LIndex][2]) shl 8 +
                          Ord(DG_sprnames[LIndex][3]) shl 16 +
                          Ord(DG_sprnames[LIndex][4]) shl 24;
    TInfoRoutines.sprnames[Ord(DO_NUMSPRITES)] := 0;
  end;

  if not Assigned(TInfoRoutines.mobjinfo) then
  begin
    TInfoRoutines.mobjinfo := TDelphiRoutines.malloc(Ord(DO_NUMMOBJTYPES) * SizeOf(mobjinfo_t));
    TDelphiRoutines.memcpy(TInfoRoutines.mobjinfo, @DG_mobjinfo, Ord(DO_NUMMOBJTYPES) * SizeOf(mobjinfo_t));
    for LIndex := 0 to Ord(DO_NUMMOBJTYPES) - 1 do
      if TInfoRoutines.mobjinfo[LIndex].normalspeed = 0 then
        TInfoRoutines.mobjinfo[LIndex].normalspeed := TInfoRoutines.mobjinfo[LIndex].speed;
  end;

  if not AUseThinkers then
  begin
    TInfoCommonRoutines.Info_SaveActions;
    for LIndex := 0 to Ord(DO_NUMSTATES) - 1 do
      TInfoRoutines.states[LIndex].action.acp1 := nil;
    TInfoExportRoutines.Info_InitExportCommands;
    exit;
  end;

  if TInfoCommonRoutines.Info_RestoreActions then
  begin
    TInfoExportRoutines.Info_InitExportCommands;
    exit;
  end;

  TInfoRoutines.states[Ord(S_FREETARGMOBJ)].action.acp1 := @THereticMonsterActions.A_FreeTargMobj;
  TInfoRoutines.states[Ord(S_HIDESPECIAL2)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreSpecialThing1;
  TInfoRoutines.states[Ord(S_HIDESPECIAL11)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreSpecialThing2;
  TInfoRoutines.states[Ord(S_DORMANTARTI11)].action.acp1 := @THereticMonsterActions.A_HideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI12)].action.acp1 := @THereticMonsterActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI21)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreArtifact;
  TInfoRoutines.states[Ord(S_FIREBOMB5)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FIREBOMB6)].action.acp1 := @THereticMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_POD_PAIN1)].action.acp1 := @THereticMonsterActions.A_PodPain;
  TInfoRoutines.states[Ord(S_POD_DIE1)].action.acp1 := @THereticMonsterActions.A_RemovePod;
  TInfoRoutines.states[Ord(S_POD_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_POD_DIE3)].action.acp1 := @THereticMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_PODGENERATOR)].action.acp1 := @THereticMonsterActions.A_MakePod;
  TInfoRoutines.states[Ord(S_KEYGIZMO2)].action.acp1 := @THereticMonsterActions.A_InitKeyGizmo;
  TInfoRoutines.states[Ord(S_VOLCANO2)].action.acp1 := @THereticMonsterActions.A_VolcanoSet;
  TInfoRoutines.states[Ord(S_VOLCANO9)].action.acp1 := @THereticMonsterActions.A_VolcanoBlast;
  TInfoRoutines.states[Ord(S_VOLCANOBALL1)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_VOLCANOBALL2)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_VOLCANOBALLX1)].action.acp1 := @THereticMonsterActions.A_VolcBallImpact;
  TInfoRoutines.states[Ord(S_TELEGLITGEN1)].action.acp1 := @THereticMonsterActions.A_SpawnTeleGlitter;
  TInfoRoutines.states[Ord(S_TELEGLITGEN2)].action.acp1 := @THereticMonsterActions.A_SpawnTeleGlitter2;
  TInfoRoutines.states[Ord(S_TELEGLITTER1_2)].action.acp1 := @THereticMonsterActions.A_AccTeleGlitter;
  TInfoRoutines.states[Ord(S_TELEGLITTER1_4)].action.acp1 := @THereticMonsterActions.A_AccTeleGlitter;
  TInfoRoutines.states[Ord(S_TELEGLITTER2_2)].action.acp1 := @THereticMonsterActions.A_AccTeleGlitter;
  TInfoRoutines.states[Ord(S_TELEGLITTER2_4)].action.acp1 := @THereticMonsterActions.A_AccTeleGlitter;
  TInfoRoutines.states[Ord(S_LIGHTDONE)].action.acp1 := @TPspriteRoutines.A_Light0;
  TInfoRoutines.states[Ord(S_STAFFREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_STAFFDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_STAFFUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_STAFFREADY2_1)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_STAFFREADY2_2)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_STAFFREADY2_3)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_STAFFDOWN2)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_STAFFUP2)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_STAFFATK1_2)].action.acp1 := @THereticWeaponActions.A_StaffAttackPL1;
  TInfoRoutines.states[Ord(S_STAFFATK1_3)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_STAFFATK2_2)].action.acp1 := @THereticWeaponActions.A_StaffAttackPL2;
  TInfoRoutines.states[Ord(S_STAFFATK2_3)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_BEAKREADY)].action.acp1 := @THereticWeaponActions.A_BeakReady;
  TInfoRoutines.states[Ord(S_BEAKDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_BEAKUP)].action.acp1 := @THereticWeaponActions.A_BeakRaise;
  TInfoRoutines.states[Ord(S_BEAKATK1_1)].action.acp1 := @THereticWeaponActions.A_BeakAttackPL1;
  TInfoRoutines.states[Ord(S_BEAKATK2_1)].action.acp1 := @THereticWeaponActions.A_BeakAttackPL2;
  TInfoRoutines.states[Ord(S_GAUNTLETREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_GAUNTLETDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_GAUNTLETUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_GAUNTLETREADY2_1)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_GAUNTLETREADY2_2)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_GAUNTLETREADY2_3)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_GAUNTLETDOWN2)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_GAUNTLETUP2)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_GAUNTLETATK1_3)].action.acp1 := @THereticWeaponActions.A_GauntletAttack;
  TInfoRoutines.states[Ord(S_GAUNTLETATK1_4)].action.acp1 := @THereticWeaponActions.A_GauntletAttack;
  TInfoRoutines.states[Ord(S_GAUNTLETATK1_5)].action.acp1 := @THereticWeaponActions.A_GauntletAttack;
  TInfoRoutines.states[Ord(S_GAUNTLETATK1_6)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_GAUNTLETATK1_7)].action.acp1 := @TPspriteRoutines.A_Light0;
  TInfoRoutines.states[Ord(S_GAUNTLETATK2_3)].action.acp1 := @THereticWeaponActions.A_GauntletAttack;
  TInfoRoutines.states[Ord(S_GAUNTLETATK2_4)].action.acp1 := @THereticWeaponActions.A_GauntletAttack;
  TInfoRoutines.states[Ord(S_GAUNTLETATK2_5)].action.acp1 := @THereticWeaponActions.A_GauntletAttack;
  TInfoRoutines.states[Ord(S_GAUNTLETATK2_6)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_GAUNTLETATK2_7)].action.acp1 := @TPspriteRoutines.A_Light0;
  TInfoRoutines.states[Ord(S_BLASTERREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_BLASTERDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_BLASTERUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_BLASTERATK1_3)].action.acp1 := @THereticWeaponActions.A_FireBlasterPL1;
  TInfoRoutines.states[Ord(S_BLASTERATK1_6)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_BLASTERATK2_3)].action.acp1 := @THereticWeaponActions.A_FireBlasterPL2;
  TInfoRoutines.states[Ord(S_BLASTERATK2_6)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_BLASTERFXI1_1)].action.acp1 := @THereticWeaponActions.A_SpawnRippers;
  TInfoRoutines.states[Ord(S_MACEREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MACEDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_MACEUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_MACEATK1_2)].action.acp1 := @THereticWeaponActions.A_FireMacePL1;
  TInfoRoutines.states[Ord(S_MACEATK1_3)].action.acp1 := @THereticWeaponActions.A_FireMacePL1;
  TInfoRoutines.states[Ord(S_MACEATK1_4)].action.acp1 := @THereticWeaponActions.A_FireMacePL1;
  TInfoRoutines.states[Ord(S_MACEATK1_5)].action.acp1 := @THereticWeaponActions.A_FireMacePL1;
  TInfoRoutines.states[Ord(S_MACEATK1_6)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_MACEATK2_2)].action.acp1 := @THereticWeaponActions.A_FireMacePL2;
  TInfoRoutines.states[Ord(S_MACEATK2_4)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_MACEFX1_1)].action.acp1 := @THereticWeaponActions.A_MacePL1Check;
  TInfoRoutines.states[Ord(S_MACEFX1_2)].action.acp1 := @THereticWeaponActions.A_MacePL1Check;
  TInfoRoutines.states[Ord(S_MACEFXI1_1)].action.acp1 := @THereticWeaponActions.A_MaceBallImpact;
  TInfoRoutines.states[Ord(S_MACEFXI2_1)].action.acp1 := @THereticWeaponActions.A_MaceBallImpact2;
  TInfoRoutines.states[Ord(S_MACEFXI4_1)].action.acp1 := @THereticWeaponActions.A_DeathBallImpact;
  TInfoRoutines.states[Ord(S_HORNRODREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_HORNRODDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_HORNRODUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_HORNRODATK1_1)].action.acp1 := @THereticWeaponActions.A_FireSkullRodPL1;
  TInfoRoutines.states[Ord(S_HORNRODATK1_2)].action.acp1 := @THereticWeaponActions.A_FireSkullRodPL1;
  TInfoRoutines.states[Ord(S_HORNRODATK1_3)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_HORNRODATK2_5)].action.acp1 := @THereticWeaponActions.A_FireSkullRodPL2;
  TInfoRoutines.states[Ord(S_HORNRODATK2_9)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_HRODFX2_2)].action.acp1 := @THereticWeaponActions.A_SkullRodPL2Seek;
  TInfoRoutines.states[Ord(S_HRODFX2_4)].action.acp1 := @THereticWeaponActions.A_SkullRodPL2Seek;
  TInfoRoutines.states[Ord(S_HRODFXI2_1)].action.acp1 := @THereticWeaponActions.A_AddPlayerRain;
  TInfoRoutines.states[Ord(S_HRODFXI2_7)].action.acp1 := @THereticWeaponActions.A_HideInCeiling;
  TInfoRoutines.states[Ord(S_HRODFXI2_8)].action.acp1 := @THereticWeaponActions.A_SkullRodStorm;
  TInfoRoutines.states[Ord(S_RAINPLR1X_1)].action.acp1 := @THereticWeaponActions.A_RainImpact;
  TInfoRoutines.states[Ord(S_RAINPLR2X_1)].action.acp1 := @THereticWeaponActions.A_RainImpact;
  TInfoRoutines.states[Ord(S_RAINPLR3X_1)].action.acp1 := @THereticWeaponActions.A_RainImpact;
  TInfoRoutines.states[Ord(S_RAINPLR4X_1)].action.acp1 := @THereticWeaponActions.A_RainImpact;
  TInfoRoutines.states[Ord(S_GOLDWANDREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_GOLDWANDDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_GOLDWANDUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_GOLDWANDATK1_2)].action.acp1 := @THereticWeaponActions.A_FireGoldWandPL1;
  TInfoRoutines.states[Ord(S_GOLDWANDATK1_4)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_GOLDWANDATK2_2)].action.acp1 := @THereticWeaponActions.A_FireGoldWandPL2;
  TInfoRoutines.states[Ord(S_GOLDWANDATK2_4)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_PHOENIXREADY)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_PHOENIXDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_PHOENIXUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_PHOENIXATK1_2)].action.acp1 := @THereticWeaponActions.A_FirePhoenixPL1;
  TInfoRoutines.states[Ord(S_PHOENIXATK1_5)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_PHOENIXATK2_1)].action.acp1 := @THereticWeaponActions.A_InitPhoenixPL2;
  TInfoRoutines.states[Ord(S_PHOENIXATK2_2)].action.acp1 := @THereticWeaponActions.A_FirePhoenixPL2;
  TInfoRoutines.states[Ord(S_PHOENIXATK2_3)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_PHOENIXATK2_4)].action.acp1 := @THereticWeaponActions.A_ShutdownPhoenixPL2;
  TInfoRoutines.states[Ord(S_PHOENIXFX1_1)].action.acp1 := @THereticWeaponActions.A_PhoenixPuff;
  TInfoRoutines.states[Ord(S_PHOENIXFXI1_1)].action.acp1 := @THereticMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_PHOENIXFX2_6)].action.acp1 := @THereticWeaponActions.A_FlameEnd;
  TInfoRoutines.states[Ord(S_PHOENIXFXI2_2)].action.acp1 := @THereticWeaponActions.A_FloatPuff;
  TInfoRoutines.states[Ord(S_CRBOW1)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW2)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW3)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW4)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW5)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW6)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW7)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW8)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW9)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW10)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW11)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW12)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW13)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW14)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW15)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW16)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW17)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOW18)].action.acp1 := @THereticWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CRBOWDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_CRBOWUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_CRBOWATK1_1)].action.acp1 := @THereticWeaponActions.A_FireCrossbowPL1;
  TInfoRoutines.states[Ord(S_CRBOWATK1_8)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_CRBOWATK2_1)].action.acp1 := @THereticWeaponActions.A_FireCrossbowPL2;
  TInfoRoutines.states[Ord(S_CRBOWATK2_8)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_CRBOWFX2)].action.acp1 := @THereticWeaponActions.A_BoltSpark;
  TInfoRoutines.states[Ord(S_PLAY_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_PLAY_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_PLAY_DIE5)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_PLAY_DIE9)].action.acp1 := @THereticMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_PLAY_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_PLAY_XDIE2)].action.acp1 := @THereticMonsterActions.A_SkullPop;
  TInfoRoutines.states[Ord(S_PLAY_XDIE3)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_PLAY_XDIE9)].action.acp1 := @THereticMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_PLAY_FDTH1)].action.acp1 := @THereticMonsterActions.A_FlameSnd;
  TInfoRoutines.states[Ord(S_PLAY_FDTH4)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_PLAY_FDTH7)].action.acp1 := @THereticMonsterActions.A_FlameSnd;
  TInfoRoutines.states[Ord(S_PLAY_FDTH15)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_PLAY_FDTH19)].action.acp1 := @THereticMonsterActions.A_CheckBurnGone;
  TInfoRoutines.states[Ord(S_BLOODYSKULL1)].action.acp1 := @THereticMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL2)].action.acp1 := @THereticMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL3)].action.acp1 := @THereticMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL4)].action.acp1 := @THereticMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL5)].action.acp1 := @THereticMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULLX1)].action.acp1 := @THereticMonsterActions.A_CheckSkullDone;
  TInfoRoutines.states[Ord(S_CHICPLAY_PAIN)].action.acp1 := @THereticMonsterActions.A_Feathers;
  TInfoRoutines.states[Ord(S_CHICPLAY_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_CHICKEN_LOOK1)].action.acp1 := @THereticMonsterActions.A_ChicLook;
  TInfoRoutines.states[Ord(S_CHICKEN_LOOK2)].action.acp1 := @THereticMonsterActions.A_ChicLook;
  TInfoRoutines.states[Ord(S_CHICKEN_WALK1)].action.acp1 := @THereticMonsterActions.A_ChicChase;
  TInfoRoutines.states[Ord(S_CHICKEN_WALK2)].action.acp1 := @THereticMonsterActions.A_ChicChase;
  TInfoRoutines.states[Ord(S_CHICKEN_PAIN1)].action.acp1 := @THereticMonsterActions.A_Feathers;
  TInfoRoutines.states[Ord(S_CHICKEN_PAIN2)].action.acp1 := @THereticMonsterActions.A_ChicPain;
  TInfoRoutines.states[Ord(S_CHICKEN_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CHICKEN_ATK2)].action.acp1 := @THereticMonsterActions.A_ChicAttack;
  TInfoRoutines.states[Ord(S_CHICKEN_DIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CHICKEN_DIE2)].action.acp1 := @THereticMonsterActions.A_Feathers;
  TInfoRoutines.states[Ord(S_CHICKEN_DIE4)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MUMMY_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_MUMMY_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_MUMMY_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MUMMY_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MUMMY_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MUMMY_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MUMMY_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMY_ATK2)].action.acp1 := @THereticMonsterActions.A_MummyAttack;
  TInfoRoutines.states[Ord(S_MUMMY_ATK3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMYL_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMYL_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMYL_ATK3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMYL_ATK4)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMYL_ATK5)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MUMMYL_ATK6)].action.acp1 := @THereticMonsterActions.A_MummyAttack2;
  TInfoRoutines.states[Ord(S_MUMMY_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_MUMMY_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MUMMY_DIE3)].action.acp1 := @THereticMonsterActions.A_MummySoul;
  TInfoRoutines.states[Ord(S_MUMMY_DIE5)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MUMMYFX1_1)].action.acp1 := @THereticMonsterActions.A_ContMobjSound;
  TInfoRoutines.states[Ord(S_MUMMYFX1_2)].action.acp1 := @THereticMonsterActions.A_MummyFX1Seek;
  TInfoRoutines.states[Ord(S_MUMMYFX1_4)].action.acp1 := @THereticMonsterActions.A_MummyFX1Seek;
  TInfoRoutines.states[Ord(S_BEAST_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_BEAST_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_BEAST_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BEAST_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BEAST_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BEAST_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BEAST_WALK5)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BEAST_WALK6)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BEAST_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_BEAST_ATK2)].action.acp1 := @THereticMonsterActions.A_BeastAttack;
  TInfoRoutines.states[Ord(S_BEAST_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_BEAST_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_BEAST_DIE6)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_BEAST_XDIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_BEAST_XDIE6)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_BEASTBALL1)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_BEASTBALL2)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_BEASTBALL3)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_BEASTBALL4)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_BEASTBALL5)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_BEASTBALL6)].action.acp1 := @THereticMonsterActions.A_BeastPuff;
  TInfoRoutines.states[Ord(S_SNAKE_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SNAKE_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SNAKE_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SNAKE_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SNAKE_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SNAKE_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SNAKE_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SNAKE_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SNAKE_ATK3)].action.acp1 := @THereticMonsterActions.A_SnakeAttack;
  TInfoRoutines.states[Ord(S_SNAKE_ATK4)].action.acp1 := @THereticMonsterActions.A_SnakeAttack;
  TInfoRoutines.states[Ord(S_SNAKE_ATK5)].action.acp1 := @THereticMonsterActions.A_SnakeAttack;
  TInfoRoutines.states[Ord(S_SNAKE_ATK6)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SNAKE_ATK7)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SNAKE_ATK8)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SNAKE_ATK9)].action.acp1 := @THereticMonsterActions.A_SnakeAttack2;
  TInfoRoutines.states[Ord(S_SNAKE_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_SNAKE_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_SNAKE_DIE7)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_HEAD_LOOK)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_HEAD_FLOAT)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_HEAD_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_HEAD_ATK2)].action.acp1 := @THereticMonsterActions.A_HeadAttack;
  TInfoRoutines.states[Ord(S_HEAD_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_HEAD_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_HEAD_DIE5)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_HEAD_DIE7)].action.acp1 := @THereticMonsterActions.A_BossDeath;
  TInfoRoutines.states[Ord(S_HEADFXI1_1)].action.acp1 := @THereticMonsterActions.A_HeadIceImpact;
  TInfoRoutines.states[Ord(S_HEADFX3_1)].action.acp1 := @THereticMonsterActions.A_HeadFireGrow;
  TInfoRoutines.states[Ord(S_HEADFX3_2)].action.acp1 := @THereticMonsterActions.A_HeadFireGrow;
  TInfoRoutines.states[Ord(S_HEADFX3_3)].action.acp1 := @THereticMonsterActions.A_HeadFireGrow;
  TInfoRoutines.states[Ord(S_HEADFX4_5)].action.acp1 := @THereticMonsterActions.A_WhirlwindSeek;
  TInfoRoutines.states[Ord(S_HEADFX4_6)].action.acp1 := @THereticMonsterActions.A_WhirlwindSeek;
  TInfoRoutines.states[Ord(S_HEADFX4_7)].action.acp1 := @THereticMonsterActions.A_WhirlwindSeek;
  TInfoRoutines.states[Ord(S_CLINK_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_CLINK_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_CLINK_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CLINK_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CLINK_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CLINK_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CLINK_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CLINK_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CLINK_ATK3)].action.acp1 := @THereticMonsterActions.A_ClinkAttack;
  TInfoRoutines.states[Ord(S_CLINK_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_CLINK_DIE3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CLINK_DIE4)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_WIZARD_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_WIZARD_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_WIZARD_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK5)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK6)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK7)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_WALK8)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_WIZARD_ATK1)].action.acp1 := @THereticMonsterActions.A_WizAtk1;
  TInfoRoutines.states[Ord(S_WIZARD_ATK2)].action.acp1 := @THereticMonsterActions.A_WizAtk2;
  TInfoRoutines.states[Ord(S_WIZARD_ATK3)].action.acp1 := @THereticMonsterActions.A_WizAtk1;
  TInfoRoutines.states[Ord(S_WIZARD_ATK4)].action.acp1 := @THereticMonsterActions.A_WizAtk2;
  TInfoRoutines.states[Ord(S_WIZARD_ATK5)].action.acp1 := @THereticMonsterActions.A_WizAtk1;
  TInfoRoutines.states[Ord(S_WIZARD_ATK6)].action.acp1 := @THereticMonsterActions.A_WizAtk2;
  TInfoRoutines.states[Ord(S_WIZARD_ATK7)].action.acp1 := @THereticMonsterActions.A_WizAtk1;
  TInfoRoutines.states[Ord(S_WIZARD_ATK8)].action.acp1 := @THereticMonsterActions.A_WizAtk2;
  TInfoRoutines.states[Ord(S_WIZARD_ATK9)].action.acp1 := @THereticMonsterActions.A_WizAtk3;
  TInfoRoutines.states[Ord(S_WIZARD_PAIN1)].action.acp1 := @TCommonAppearanceActions.A_GhostOff;
  TInfoRoutines.states[Ord(S_WIZARD_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_WIZARD_DIE1)].action.acp1 := @TCommonAppearanceActions.A_GhostOff;
  TInfoRoutines.states[Ord(S_WIZARD_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_WIZARD_DIE5)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_IMP_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_IMP_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_IMP_LOOK3)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_IMP_LOOK4)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_IMP_FLY1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY5)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY6)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY7)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_FLY8)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_IMP_MEATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_IMP_MEATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_IMP_MEATK3)].action.acp1 := @THereticMonsterActions.A_ImpMeAttack;
  TInfoRoutines.states[Ord(S_IMP_MSATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_IMP_MSATK1_2)].action.acp1 := @THereticMonsterActions.A_ImpMsAttack;
  TInfoRoutines.states[Ord(S_IMP_MSATK2_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_IMP_MSATK2_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_IMP_MSATK2_3)].action.acp1 := @THereticMonsterActions.A_ImpMsAttack2;
  TInfoRoutines.states[Ord(S_IMP_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_IMP_DIE1)].action.acp1 := @THereticMonsterActions.A_ImpDeath;
  TInfoRoutines.states[Ord(S_IMP_XDIE1)].action.acp1 := @THereticMonsterActions.A_ImpXDeath1;
  TInfoRoutines.states[Ord(S_IMP_XDIE4)].action.acp1 := @THereticMonsterActions.A_ImpXDeath2;
  TInfoRoutines.states[Ord(S_IMP_CRASH1)].action.acp1 := @THereticMonsterActions.A_ImpExplode;
  TInfoRoutines.states[Ord(S_IMP_CRASH2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_KNIGHT_STND1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_KNIGHT_STND2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_KNIGHT_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_KNIGHT_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_KNIGHT_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_KNIGHT_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_KNIGHT_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KNIGHT_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KNIGHT_ATK3)].action.acp1 := @THereticMonsterActions.A_KnightAttack;
  TInfoRoutines.states[Ord(S_KNIGHT_ATK4)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KNIGHT_ATK5)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KNIGHT_ATK6)].action.acp1 := @THereticMonsterActions.A_KnightAttack;
  TInfoRoutines.states[Ord(S_KNIGHT_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_KNIGHT_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_KNIGHT_DIE4)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_SPINAXE1)].action.acp1 := @THereticMonsterActions.A_ContMobjSound;
  TInfoRoutines.states[Ord(S_REDAXE1)].action.acp1 := @THereticMonsterActions.A_DripBlood;
  TInfoRoutines.states[Ord(S_REDAXE2)].action.acp1 := @THereticMonsterActions.A_DripBlood;
  TInfoRoutines.states[Ord(S_SRCR1_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SRCR1_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SRCR1_WALK1)].action.acp1 := @THereticMonsterActions.A_Sor1Chase;
  TInfoRoutines.states[Ord(S_SRCR1_WALK2)].action.acp1 := @THereticMonsterActions.A_Sor1Chase;
  TInfoRoutines.states[Ord(S_SRCR1_WALK3)].action.acp1 := @THereticMonsterActions.A_Sor1Chase;
  TInfoRoutines.states[Ord(S_SRCR1_WALK4)].action.acp1 := @THereticMonsterActions.A_Sor1Chase;
  TInfoRoutines.states[Ord(S_SRCR1_PAIN1)].action.acp1 := @THereticMonsterActions.A_Sor1Pain;
  TInfoRoutines.states[Ord(S_SRCR1_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SRCR1_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SRCR1_ATK3)].action.acp1 := @THereticMonsterActions.A_Srcr1Attack;
  TInfoRoutines.states[Ord(S_SRCR1_ATK4)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SRCR1_ATK5)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SRCR1_ATK6)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SRCR1_ATK7)].action.acp1 := @THereticMonsterActions.A_Srcr1Attack;
  TInfoRoutines.states[Ord(S_SRCR1_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_SRCR1_DIE8)].action.acp1 := @THereticMonsterActions.A_SorZap;
  TInfoRoutines.states[Ord(S_SRCR1_DIE12)].action.acp1 := @THereticMonsterActions.A_SorZap;
  TInfoRoutines.states[Ord(S_SRCR1_DIE17)].action.acp1 := @THereticMonsterActions.A_SorcererRise;
  TInfoRoutines.states[Ord(S_SOR2_RISE3)].action.acp1 := @THereticMonsterActions.A_SorRise;
  TInfoRoutines.states[Ord(S_SOR2_RISE7)].action.acp1 := @THereticMonsterActions.A_SorSightSnd;
  TInfoRoutines.states[Ord(S_SOR2_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SOR2_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SOR2_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SOR2_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SOR2_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SOR2_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SOR2_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_SOR2_ATK1)].action.acp1 := @THereticMonsterActions.A_Srcr2Decide;
  TInfoRoutines.states[Ord(S_SOR2_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SOR2_ATK3)].action.acp1 := @THereticMonsterActions.A_Srcr2Attack;
  TInfoRoutines.states[Ord(S_SOR2_DIE1)].action.acp1 := @THereticMonsterActions.A_Sor2DthInit;
  TInfoRoutines.states[Ord(S_SOR2_DIE3)].action.acp1 := @THereticMonsterActions.A_SorDSph;
  TInfoRoutines.states[Ord(S_SOR2_DIE6)].action.acp1 := @THereticMonsterActions.A_Sor2DthLoop;
  TInfoRoutines.states[Ord(S_SOR2_DIE7)].action.acp1 := @THereticMonsterActions.A_SorDExp;
  TInfoRoutines.states[Ord(S_SOR2_DIE10)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_SOR2_DIE11)].action.acp1 := @THereticMonsterActions.A_SorDBon;
  TInfoRoutines.states[Ord(S_SOR2_DIE15)].action.acp1 := @THereticMonsterActions.A_BossDeath;
  TInfoRoutines.states[Ord(S_SOR2FX1_1)].action.acp1 := @THereticMonsterActions.A_BlueSpark;
  TInfoRoutines.states[Ord(S_SOR2FX1_2)].action.acp1 := @THereticMonsterActions.A_BlueSpark;
  TInfoRoutines.states[Ord(S_SOR2FX1_3)].action.acp1 := @THereticMonsterActions.A_BlueSpark;
  TInfoRoutines.states[Ord(S_SOR2FXI1_1)].action.acp1 := @THereticMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SOR2FX2_2)].action.acp1 := @THereticMonsterActions.A_GenWizard;
  TInfoRoutines.states[Ord(S_MNTR_LOOK1)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_MNTR_LOOK2)].action.acp1 := @THereticMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_MNTR_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MNTR_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MNTR_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MNTR_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_MNTR_ATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK1_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK1_3)].action.acp1 := @THereticMonsterActions.A_MinotaurAtk1;
  TInfoRoutines.states[Ord(S_MNTR_ATK2_1)].action.acp1 := @THereticMonsterActions.A_MinotaurDecide;
  TInfoRoutines.states[Ord(S_MNTR_ATK2_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK2_3)].action.acp1 := @THereticMonsterActions.A_MinotaurAtk2;
  TInfoRoutines.states[Ord(S_MNTR_ATK3_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK3_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK3_3)].action.acp1 := @THereticMonsterActions.A_MinotaurAtk3;
  TInfoRoutines.states[Ord(S_MNTR_ATK4_1)].action.acp1 := @THereticMonsterActions.A_MinotaurCharge;
  TInfoRoutines.states[Ord(S_MNTR_PAIN2)].action.acp1 := @THereticMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_MNTR_DIE3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MNTR_DIE8)].action.acp1 := @THereticMonsterActions.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MNTR_DIE15)].action.acp1 := @THereticMonsterActions.A_BossDeath;
  TInfoRoutines.states[Ord(S_MNTRFX2_1)].action.acp1 := @THereticMonsterActions.A_MntrFloorFire;
  TInfoRoutines.states[Ord(S_MNTRFXI2_1)].action.acp1 := @THereticMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SND_WIND)].action.acp1 := @THereticMonsterActions.A_ESound;
  TInfoRoutines.states[Ord(S_SND_WATERFALL)].action.acp1 := @THereticMonsterActions.A_ESound;

  TInfoExportRoutines.Info_InitExportCommands;
end;

//==============================================================================
// Info_ResolveActordefActors
//
// Must be called after parsing ACTORDEF lumps
//
//==============================================================================
class procedure TInfoRoutines.Info_ResolveActordefActors;
begin
  if not TInfoCommonRoutines.Info_ResolveMobjType('MT_MAPSPOT', @TInfoHState.MT_MAPSPOT) then
    TInfoHState.MT_MAPSPOT := Ord(MT_NONE);
  if not TInfoCommonRoutines.Info_ResolveMobjType('MT_MAPSPOTGRAVITY', @TInfoHState.MT_MAPSPOTGRAVITY) then
    TInfoHState.MT_MAPSPOTGRAVITY := Ord(MT_NONE);
end;

initialization
  // The sounds and the songs of the game come from the generated unit (issue #272, slice 7): copied here, before
  // any code of the game, as the typed constants that sounddata had before
  TSoundDataState.LoadTables(DG_sfx, DG_music);

end.

