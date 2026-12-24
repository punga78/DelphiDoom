//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
  DelphiDoom.Strife.InfoData;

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
    class var
      originalstates: PstatesArray_t;
      originalmobjinfo: PmobjinfoArray_t;
  public
    /// <summary>
    ///   Builds the tables of states, sprites and things from the built in ones
    /// </summary>
    class procedure Info_Init(const AUseThinkers: boolean); static;
    /// <summary>
    ///   Finds the things that the engine looks up by name; after the ACTORDEF lumps
    /// </summary>
    class procedure Info_ResolveActordefActors; static;
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      states: PstatesArray_t = nil;
      numstates: integer = Ord(DO_NUMSTATES);
      numrealstates: integer = Ord(DO_NUMSTATES);
      sprnames: PIntegerArray = nil;
      numsprites: integer = Ord(DO_NUMSPRITES);
      mobjinfo: PmobjinfoArray_t = nil;
      pDO_mobjinfo: PmobjinfoArray_t = nil;
      pDO_states: Pstate_t = nil;
      nummobjtypes: integer = Ord(DO_NUMMOBJTYPES);
      numrealmobjtypes: integer = Ord(DO_NUMMOBJTYPES);
  end;

implementation

uses
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_gender,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_mobj_h,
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
{$MESSAGE FATAL 'DelphiDoom.Strife.InfoData does not have the states, things, sprites, sounds and songs of the game'}
{$IFEND}

// The generated unit has the flags of the things and of the states as numbers (slice 7): every flag that its data
// uses must keep the bit that the DEHACKED tables give it (the index in the list of the names of the flags), or
// the number would mean another flag
{$IF (MF_SPECIAL <> $1) or (MF_SOLID <> $2) or (MF_SHOOTABLE <> $4) or (MF_NOSECTOR <> $8) or
  (MF_NOBLOCKMAP <> $10) or (MF_STAND <> $20) or (MF_JUSTHIT <> $40) or (MF_SPAWNCEILING <> $100) or
  (MF_NOGRAVITY <> $200) or (MF_DROPOFF <> $400) or (MF_GIVEQUEST <> $800) or (MF_NOCLIP <> $1000) or
  (MF_FLOAT <> $4000) or (MF_NODIALOG <> $8000) or (MF_MISSILE <> $10000) or (MF_DROPPED <> $20000) or
  (MF_SHADOW <> $40000) or (MF_NOBLOOD <> $80000) or (MF_COUNTKILL <> $400000) or (MF_NOTDMATCH <> $2000000) or
  (MF_ALLY <> $4000000) or (MF_MVIS <> $8000000) or (MF_COLORSWAP1 <> $10000000) or (MF_COLORSWAP2 <> $20000000) or
  (MF_COLORSWAP3 <> $40000000) or (MF_SPECTRAL <> $80000000) or (MF_EX_TRANSPARENT <> $1) or
  (MF_EX_GREENLIGHT <> $8) or (MF_EX_BLUELIGHT <> $10) or (MF_EX_LOWGRAVITY <> $1000000) or
  (MF2_EX_NOHITFLOOR <> $2) or (MF2_EX_DONOTRENDERSHADOW <> $800000) or (MF4_EX_DMGIGNORED <> $80) or
  (MF4_EX_HIGHERMPROB <> $100) or (MF4_EX_RANGEHALF <> $200) or (MF4_EX_NOTHRESHOLD <> $400) or
  (MF5_EX_PUSHWALL <> $1) or (MF5_EX_MCROSS <> $2) or (MF5_EX_PCROSS <> $4) or (MF5_EX_IMPACT <> $8)}
{$MESSAGE FATAL 'a flag that the data of DelphiDoom.Strife.InfoData uses has another value'}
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
  originalstates := @DG_states;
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

  originalmobjinfo := @DG_mobjinfo;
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

  TInfoRoutines.states[Ord(S_PNCH_00)].action.acp1 := @TPspriteRoutines.A_Light0;                // S_PNCH_00
  TInfoRoutines.states[Ord(S_PNCH_01)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_PNCH_01
  TInfoRoutines.states[Ord(S_PNCH_02)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_PNCH_02
  TInfoRoutines.states[Ord(S_PNCH_03)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_PNCH_03
  TInfoRoutines.states[Ord(S_PNCH_05)].action.acp1 := @TStrifeWeaponActions.A_Punch;                 // S_PNCH_05
  TInfoRoutines.states[Ord(S_PNCH_08)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_PNCH_08
  TInfoRoutines.states[Ord(S_XBOW_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_XBOW_00
  TInfoRoutines.states[Ord(S_XBOW_01)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_XBOW_01
  TInfoRoutines.states[Ord(S_XBOW_02)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_XBOW_02
  TInfoRoutines.states[Ord(S_XBOW_03)].action.acp1 := @TStrifeWeaponActions.A_GunFlashThinker;       // S_XBOW_03
  TInfoRoutines.states[Ord(S_XBOW_04)].action.acp1 := @TStrifeWeaponActions.A_FireElectricBolt;      // S_XBOW_04
  TInfoRoutines.states[Ord(S_XBOW_09)].action.acp1 := @TStrifeWeaponActions.A_CheckReload;           // S_XBOW_09
  TInfoRoutines.states[Ord(S_XBOW_13)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_XBOW_13
  TInfoRoutines.states[Ord(S_XBOW_14)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_XBOW_14
  TInfoRoutines.states[Ord(S_XBOW_15)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_XBOW_15
  TInfoRoutines.states[Ord(S_XBOW_17)].action.acp1 := @TStrifeWeaponActions.A_FirePoisonBolt;        // S_XBOW_17
  TInfoRoutines.states[Ord(S_XBOW_22)].action.acp1 := @TStrifeWeaponActions.A_CheckReload;           // S_XBOW_22
  TInfoRoutines.states[Ord(S_MMIS_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_MMIS_00
  TInfoRoutines.states[Ord(S_MMIS_01)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_MMIS_01
  TInfoRoutines.states[Ord(S_MMIS_02)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_MMIS_02
  TInfoRoutines.states[Ord(S_MMIS_03)].action.acp1 := @TStrifeWeaponActions.A_FireMissile;           // S_MMIS_03
  TInfoRoutines.states[Ord(S_MMIS_04)].action.acp1 := @TStrifeWeaponActions.A_Light1;                // S_MMIS_04
  TInfoRoutines.states[Ord(S_MMIS_06)].action.acp1 := @TStrifeWeaponActions.A_Light2;                // S_MMIS_06
  TInfoRoutines.states[Ord(S_MMIS_08)].action.acp1 := @TPspriteRoutines.A_Light0;                // S_MMIS_08
  TInfoRoutines.states[Ord(S_MMIS_09)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_MMIS_09
  TInfoRoutines.states[Ord(S_RIFG_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_RIFG_00
  TInfoRoutines.states[Ord(S_RIFG_01)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_RIFG_01
  TInfoRoutines.states[Ord(S_RIFG_02)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_RIFG_02
  TInfoRoutines.states[Ord(S_RIFF_00)].action.acp1 := @TStrifeWeaponActions.A_FireRifle;             // S_RIFF_00
  TInfoRoutines.states[Ord(S_RIFF_01)].action.acp1 := @TStrifeWeaponActions.A_FireRifle;             // S_RIFF_01
  TInfoRoutines.states[Ord(S_RIFG_03)].action.acp1 := @TStrifeWeaponActions.A_FireRifle;             // S_RIFG_03
  TInfoRoutines.states[Ord(S_RIFG_04)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_RIFG_04
  TInfoRoutines.states[Ord(S_FLMT_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_FLMT_00
  TInfoRoutines.states[Ord(S_FLMT_01)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_FLMT_01
  TInfoRoutines.states[Ord(S_FLMT_02)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_FLMT_02
  TInfoRoutines.states[Ord(S_FLMT_03)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_FLMT_03
  TInfoRoutines.states[Ord(S_FLMF_00)].action.acp1 := @TStrifeWeaponActions.A_FireFlameThrower;      // S_FLMF_00
  TInfoRoutines.states[Ord(S_FLMF_01)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_FLMF_01
  TInfoRoutines.states[Ord(S_BLST_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_00
  TInfoRoutines.states[Ord(S_BLST_01)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_01
  TInfoRoutines.states[Ord(S_BLST_02)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_02
  TInfoRoutines.states[Ord(S_BLST_03)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_03
  TInfoRoutines.states[Ord(S_BLST_04)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_BLST_04
  TInfoRoutines.states[Ord(S_BLST_05)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_BLST_05
  TInfoRoutines.states[Ord(S_BLSF_00)].action.acp1 := @TStrifeWeaponActions.A_FireMauler1;           // S_BLSF_00
  TInfoRoutines.states[Ord(S_BLST_06)].action.acp1 := @TStrifeWeaponActions.A_Light1;                // S_BLST_06
  TInfoRoutines.states[Ord(S_BLST_07)].action.acp1 := @TStrifeWeaponActions.A_Light2;                // S_BLST_07
  TInfoRoutines.states[Ord(S_BLST_10)].action.acp1 := @TPspriteRoutines.A_Light0;                // S_BLST_10
  TInfoRoutines.states[Ord(S_BLST_12)].action.acp1 := @TStrifeWeaponActions.A_CheckReload;           // S_BLST_12
  TInfoRoutines.states[Ord(S_BLST_13)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_13
  TInfoRoutines.states[Ord(S_BLST_14)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_14
  TInfoRoutines.states[Ord(S_BLST_15)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_15
  TInfoRoutines.states[Ord(S_BLST_16)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_BLST_16
  TInfoRoutines.states[Ord(S_BLST_17)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_BLST_17
  TInfoRoutines.states[Ord(S_BLST_18)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_BLST_18
  TInfoRoutines.states[Ord(S_BLST_19)].action.acp1 := @TStrifeWeaponActions.A_MaulerSound;           // S_BLST_19
  TInfoRoutines.states[Ord(S_BLST_20)].action.acp1 := @TStrifeWeaponActions.A_Light1;                // S_BLST_20
  TInfoRoutines.states[Ord(S_BLSF_01)].action.acp1 := @TStrifeWeaponActions.A_FireMauler2;           // S_BLSF_01
  TInfoRoutines.states[Ord(S_BLST_21)].action.acp1 := @TStrifeWeaponActions.A_Light2;                // S_BLST_21
  TInfoRoutines.states[Ord(S_BLST_23)].action.acp1 := @TPspriteRoutines.A_Light0;                // S_BLST_23
  TInfoRoutines.states[Ord(S_BLST_24)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_BLST_24
  TInfoRoutines.states[Ord(S_GREN_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_GREN_00
  TInfoRoutines.states[Ord(S_GREN_01)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_GREN_01
  TInfoRoutines.states[Ord(S_GREN_02)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_GREN_02
  TInfoRoutines.states[Ord(S_GREN_03)].action.acp1 := @TStrifeWeaponActions.A_FireGrenade;           // S_GREN_03
  TInfoRoutines.states[Ord(S_GREN_05)].action.acp1 := @TStrifeWeaponActions.A_FireGrenade;           // S_GREN_05
  TInfoRoutines.states[Ord(S_GREN_07)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_GREN_07
  TInfoRoutines.states[Ord(S_GREF_00)].action.acp1 := @TStrifeWeaponActions.A_Light1;                // S_GREF_00
  TInfoRoutines.states[Ord(S_GREF_01)].action.acp1 := @TPspriteRoutines.A_Light0;                // S_GREF_01
  TInfoRoutines.states[Ord(S_GREF_02)].action.acp1 := @TStrifeWeaponActions.A_Light2;                // S_GREF_02
  TInfoRoutines.states[Ord(S_GREN_08)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_GREN_08
  TInfoRoutines.states[Ord(S_GREN_09)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_GREN_09
  TInfoRoutines.states[Ord(S_GREN_10)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_GREN_10
  TInfoRoutines.states[Ord(S_GREN_11)].action.acp1 := @TStrifeWeaponActions.A_FireGrenade;           // S_GREN_11
  TInfoRoutines.states[Ord(S_GREN_13)].action.acp1 := @TStrifeWeaponActions.A_FireGrenade;           // S_GREN_13
  TInfoRoutines.states[Ord(S_GREN_15)].action.acp1 := @TPspriteRoutines.A_ReFire;                // S_GREN_15
  TInfoRoutines.states[Ord(S_GREF_03)].action.acp1 := @TStrifeWeaponActions.A_Light1;                // S_GREF_03
  TInfoRoutines.states[Ord(S_GREF_04)].action.acp1 := @TPspriteRoutines.A_Light0;                // S_GREF_04
  TInfoRoutines.states[Ord(S_GREF_05)].action.acp1 := @TStrifeWeaponActions.A_Light2;                // S_GREF_05
  TInfoRoutines.states[Ord(S_SIGH_00)].action.acp1 := @TStrifeWeaponActions.A_WeaponReady;           // S_SIGH_00
  TInfoRoutines.states[Ord(S_SIGH_05)].action.acp1 := @TPspriteRoutines.A_Lower;                 // S_SIGH_05
  TInfoRoutines.states[Ord(S_SIGH_06)].action.acp1 := @TPspriteRoutines.A_Raise;                 // S_SIGH_06
  TInfoRoutines.states[Ord(S_SIGH_07)].action.acp1 := @TStrifeWeaponActions.A_SigilSound;            // S_SIGH_07
  TInfoRoutines.states[Ord(S_SIGH_08)].action.acp1 := @TStrifeWeaponActions.A_GunFlash;              // S_SIGH_08
  TInfoRoutines.states[Ord(S_SIGH_09)].action.acp1 := @TStrifeWeaponActions.A_FireSigil;             // S_SIGH_09
  TInfoRoutines.states[Ord(S_SIGH_10)].action.acp1 := @TStrifeWeaponActions.A_GunFlashThinker;       // S_SIGH_10
  TInfoRoutines.states[Ord(S_SIGF_00)].action.acp1 := @TStrifeWeaponActions.A_Light2;                // S_SIGF_00
  TInfoRoutines.states[Ord(S_SIGF_01)].action.acp1 := @TStrifeWeaponActions.A_SigilShock;            // S_SIGF_01
  TInfoRoutines.states[Ord(S_SIGF_02)].action.acp1 := @TStrifeWeaponActions.A_Light1;                // S_SIGF_02
  TInfoRoutines.states[Ord(S_ZAP1_00)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode3;         // S_ZAP1_00
  TInfoRoutines.states[Ord(S_ZAP1_01)].action.acp1 := @TStrifeMonsterActions.A_RaiseAlarm;            // S_ZAP1_01
  TInfoRoutines.states[Ord(S_GRIN_00)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_GRIN_00
  TInfoRoutines.states[Ord(S_GRIN_01)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_GRIN_01
  TInfoRoutines.states[Ord(S_GRAP_00)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_GRAP_00
  TInfoRoutines.states[Ord(S_GRAP_01)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_GRAP_01
  TInfoRoutines.states[Ord(S_UBAM_00)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_UBAM_00
  TInfoRoutines.states[Ord(S_UBAM_01)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_UBAM_01
  TInfoRoutines.states[Ord(S_BNG2_00)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode5;         // S_BNG2_00
  TInfoRoutines.states[Ord(S_BNG4_00)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode5;         // S_BNG4_00
  TInfoRoutines.states[Ord(S_BNG3_00)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode5;         // S_BNG3_00
  TInfoRoutines.states[Ord(S_BNG3_08)].action.acp1 := @TStrifeMonsterActions.A_SpawnGrenadeFire;      // S_BNG3_08
  TInfoRoutines.states[Ord(S_BNG3_09)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode1;         // S_BNG3_09
  TInfoRoutines.states[Ord(S_BNG3_10)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_BNG3_10
  TInfoRoutines.states[Ord(S_FLBE_00)].action.acp1 := @TStrifeMonsterActions.A_BurnSpread;            // S_FLBE_00
  TInfoRoutines.states[Ord(S_FLBE_01)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_FLBE_01
  TInfoRoutines.states[Ord(S_FLBE_02)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode1;         // S_FLBE_02
  TInfoRoutines.states[Ord(S_FLBE_03)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_FLBE_03
  TInfoRoutines.states[Ord(S_FLBE_04)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode1;         // S_FLBE_04
  TInfoRoutines.states[Ord(S_FLBE_05)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_FLBE_05
  TInfoRoutines.states[Ord(S_FLBE_06)].action.acp1 := @TStrifeMonsterActions.A_BurnSpread;            // S_FLBE_06
  TInfoRoutines.states[Ord(S_FLBE_08)].action.acp1 := @TStrifeMonsterActions.A_BurnSpread;            // S_FLBE_08
  TInfoRoutines.states[Ord(S_XPRK_00)].action.acp1 := @TStrifeMonsterActions.A_ClearForceField;       // S_XPRK_00
  TInfoRoutines.states[Ord(S_OCLW_00)].action.acp1 := @TStrifeMonsterActions.A_FireChainShot;         // S_OCLW_00
  TInfoRoutines.states[Ord(S_MICR_00)].action.acp1 := @TStrifeMonsterActions.A_MissileSmoke;          // S_MICR_00
  TInfoRoutines.states[Ord(S_MISS_00)].action.acp1 := @TStrifeMonsterActions.A_MissileSmoke;          // S_MISS_00
  TInfoRoutines.states[Ord(S_MISS_01)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_MISS_01
  TInfoRoutines.states[Ord(S_AROW_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_AROW_00
  TInfoRoutines.states[Ord(S_ARWP_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_ARWP_00
  TInfoRoutines.states[Ord(S_THIT_02)].action.acp1 := @TStrifeWeaponActions.A_TorpedoExplode;        // S_THIT_02
  TInfoRoutines.states[Ord(S_MISL_01)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode2;         // S_MISL_01
  TInfoRoutines.states[Ord(S_PLAY_07)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_PLAY_07
  TInfoRoutines.states[Ord(S_PLAY_10)].action.acp1 := @TStrifeMonsterActions.A_PlayerScream;          // S_PLAY_10
  TInfoRoutines.states[Ord(S_PLAY_11)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PLAY_11
  TInfoRoutines.states[Ord(S_RGIB_00)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_00
  TInfoRoutines.states[Ord(S_RGIB_01)].action.acp1 := @TStrifeMonsterActions.A_XScream;               // S_RGIB_01
  TInfoRoutines.states[Ord(S_RGIB_02)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_RGIB_02
  TInfoRoutines.states[Ord(S_RGIB_03)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_03
  TInfoRoutines.states[Ord(S_RGIB_04)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_04
  TInfoRoutines.states[Ord(S_RGIB_05)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_05
  TInfoRoutines.states[Ord(S_RGIB_06)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_06
  TInfoRoutines.states[Ord(S_MRST_00)].action.acp1 := @TStrifeMonsterActions.A_FriendLook;            // S_MRST_00
  TInfoRoutines.states[Ord(S_MRLK_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_MRLK_00
  TInfoRoutines.states[Ord(S_MRPN_01)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_MRPN_01
  TInfoRoutines.states[Ord(S_MRPN_03)].action.acp1 := @TStrifeMonsterActions.A_MerchantPain;          // S_MRPN_03
  TInfoRoutines.states[Ord(S_MRPN_06)].action.acp1 := @TStrifeMonsterActions.A_ClearSoundTarget;      // S_MRPN_06
  TInfoRoutines.states[Ord(S_BURN_00)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_BURN_00
  TInfoRoutines.states[Ord(S_BURN_01)].action.acp1 := @TStrifeMonsterActions.A_DropBurnFlesh;         // S_BURN_01
  TInfoRoutines.states[Ord(S_BURN_02)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_02
  TInfoRoutines.states[Ord(S_BURN_03)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_BURN_03
  TInfoRoutines.states[Ord(S_BURN_04)].action.acp1 := @TStrifeMonsterActions.A_DropBurnFlesh;         // S_BURN_04
  TInfoRoutines.states[Ord(S_BURN_05)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_05
  TInfoRoutines.states[Ord(S_BURN_06)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_06
  TInfoRoutines.states[Ord(S_BURN_07)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_07
  TInfoRoutines.states[Ord(S_BURN_08)].action.acp1 := @TStrifeMonsterActions.A_DropBurnFlesh;         // S_BURN_08
  TInfoRoutines.states[Ord(S_BURN_09)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_09
  TInfoRoutines.states[Ord(S_BURN_10)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_10
  TInfoRoutines.states[Ord(S_BURN_11)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BURN_11
  TInfoRoutines.states[Ord(S_BURN_12)].action.acp1 := @TStrifeMonsterActions.A_DropBurnFlesh;         // S_BURN_12
  TInfoRoutines.states[Ord(S_BURN_23)].action.acp1 := @TStrifeMonsterActions.A_PeasantCrash;          // S_BURN_23
  TInfoRoutines.states[Ord(S_DISR_03)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_DISR_03
  TInfoRoutines.states[Ord(S_PEAS_00)].action.acp1 := @TStrifeMonsterActions.A_FriendLook;            // S_PEAS_00
  TInfoRoutines.states[Ord(S_PEAS_01)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_01
  TInfoRoutines.states[Ord(S_PEAS_02)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_02
  TInfoRoutines.states[Ord(S_PEAS_03)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_03
  TInfoRoutines.states[Ord(S_PEAS_04)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_04
  TInfoRoutines.states[Ord(S_PEAS_05)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_05
  TInfoRoutines.states[Ord(S_PEAS_06)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_06
  TInfoRoutines.states[Ord(S_PEAS_07)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_07
  TInfoRoutines.states[Ord(S_PEAS_08)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PEAS_08
  TInfoRoutines.states[Ord(S_PEAS_09)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PEAS_09
  TInfoRoutines.states[Ord(S_PEAS_10)].action.acp1 := @TStrifeMonsterActions.A_PeasantPunch;          // S_PEAS_10
  TInfoRoutines.states[Ord(S_PEAS_13)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_PEAS_13
  TInfoRoutines.states[Ord(S_PEAS_15)].action.acp1 := @TStrifeMonsterActions.A_PeasantCrash;          // S_PEAS_15
  TInfoRoutines.states[Ord(S_PEAS_18)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_PEAS_18
  TInfoRoutines.states[Ord(S_PEAS_20)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PEAS_20
  TInfoRoutines.states[Ord(S_GIBS_00)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_00
  TInfoRoutines.states[Ord(S_GIBS_01)].action.acp1 := @TStrifeMonsterActions.A_XScream;               // S_GIBS_01
  TInfoRoutines.states[Ord(S_GIBS_02)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_GIBS_02
  TInfoRoutines.states[Ord(S_GIBS_03)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_03
  TInfoRoutines.states[Ord(S_GIBS_04)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_04
  TInfoRoutines.states[Ord(S_GIBS_05)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_05
  TInfoRoutines.states[Ord(S_GIBS_06)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_06
  TInfoRoutines.states[Ord(S_PEAS_25)].action.acp1 := @TStrifeMonsterActions.A_ZombieInSpecialSector; // S_PEAS_25
  TInfoRoutines.states[Ord(S_AGRD_00)].action.acp1 := @TStrifeMonsterActions.A_ZombieInSpecialSector; // S_AGRD_00
  TInfoRoutines.states[Ord(S_ARMR_01)].action.acp1 := @TStrifeMonsterActions.A_HideZombie;            // S_ARMR_01
  TInfoRoutines.states[Ord(S_PLAY_19)].action.acp1 := @TStrifeMonsterActions.A_SpawnZombie;           // S_PLAY_19
  TInfoRoutines.states[Ord(S_NEAL_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_NEAL_00
  TInfoRoutines.states[Ord(S_NEAL_01)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_NEAL_01
  TInfoRoutines.states[Ord(S_NEAL_02)].action.acp1 := @TStrifeMonsterActions.A_ShadowOn;              // S_NEAL_02
  TInfoRoutines.states[Ord(S_NEAL_03)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_NEAL_03
  TInfoRoutines.states[Ord(S_NEAL_04)].action.acp1 := @TStrifeMonsterActions.A_ShadowOff;             // S_NEAL_04
  TInfoRoutines.states[Ord(S_NEAL_06)].action.acp1 := @TStrifeMonsterActions.A_PeasantCrash;          // S_NEAL_06
  TInfoRoutines.states[Ord(S_NEAL_08)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_NEAL_08
  TInfoRoutines.states[Ord(S_NEAL_10)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_NEAL_10
  TInfoRoutines.states[Ord(S_BEGR_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_BEGR_00
  TInfoRoutines.states[Ord(S_BEGR_01)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BEGR_01
  TInfoRoutines.states[Ord(S_BEGR_02)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BEGR_02
  TInfoRoutines.states[Ord(S_BEGR_03)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BEGR_03
  TInfoRoutines.states[Ord(S_BEGR_04)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BEGR_04
  TInfoRoutines.states[Ord(S_BEGR_05)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BEGR_05
  TInfoRoutines.states[Ord(S_BEGR_06)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_BEGR_06
  TInfoRoutines.states[Ord(S_BEGR_08)].action.acp1 := @TStrifeMonsterActions.A_PeasantPunch;          // S_BEGR_08
  TInfoRoutines.states[Ord(S_BEGR_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_BEGR_09
  TInfoRoutines.states[Ord(S_BEGR_10)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible;    // S_BEGR_10
  TInfoRoutines.states[Ord(S_BEGR_11)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_BEGR_11
  TInfoRoutines.states[Ord(S_BEGR_12)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_BEGR_12
  TInfoRoutines.states[Ord(S_BEGR_14)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_BEGR_14
  TInfoRoutines.states[Ord(S_BEGR_16)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_BEGR_16
  TInfoRoutines.states[Ord(S_BEGR_22)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_BEGR_22
  TInfoRoutines.states[Ord(S_HMN1_00)].action.acp1 := @TStrifeMonsterActions.A_FriendLook;            // S_HMN1_00
  TInfoRoutines.states[Ord(S_HMN1_03)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_03
  TInfoRoutines.states[Ord(S_HMN1_04)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_04
  TInfoRoutines.states[Ord(S_HMN1_05)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_05
  TInfoRoutines.states[Ord(S_HMN1_06)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_06
  TInfoRoutines.states[Ord(S_HMN1_07)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_07
  TInfoRoutines.states[Ord(S_HMN1_08)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_08
  TInfoRoutines.states[Ord(S_HMN1_09)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_09
  TInfoRoutines.states[Ord(S_HMN1_10)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_HMN1_10
  TInfoRoutines.states[Ord(S_HMN1_11)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_11
  TInfoRoutines.states[Ord(S_HMN1_12)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_12
  TInfoRoutines.states[Ord(S_HMN1_13)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_13
  TInfoRoutines.states[Ord(S_HMN1_14)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_14
  TInfoRoutines.states[Ord(S_HMN1_15)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_15
  TInfoRoutines.states[Ord(S_HMN1_16)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_16
  TInfoRoutines.states[Ord(S_HMN1_17)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_17
  TInfoRoutines.states[Ord(S_HMN1_18)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_HMN1_18
  TInfoRoutines.states[Ord(S_HMN1_19)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_HMN1_19
  TInfoRoutines.states[Ord(S_HMN1_20)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_HMN1_20
  TInfoRoutines.states[Ord(S_HMN1_21)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_HMN1_21
  TInfoRoutines.states[Ord(S_HMN1_23)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_HMN1_23
  TInfoRoutines.states[Ord(S_HMN1_25)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_HMN1_25
  TInfoRoutines.states[Ord(S_HMN1_26)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_HMN1_26
  TInfoRoutines.states[Ord(S_RGIB_08)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_08
  TInfoRoutines.states[Ord(S_RGIB_09)].action.acp1 := @TStrifeMonsterActions.A_XScream;               // S_RGIB_09
  TInfoRoutines.states[Ord(S_RGIB_10)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_RGIB_10
  TInfoRoutines.states[Ord(S_RGIB_11)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_11
  TInfoRoutines.states[Ord(S_RGIB_12)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_12
  TInfoRoutines.states[Ord(S_RGIB_13)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RGIB_13
  TInfoRoutines.states[Ord(S_LEDR_00)].action.acp1 := @TStrifeMonsterActions.A_FriendLook;            // S_LEDR_00
  TInfoRoutines.states[Ord(S_LEAD_00)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_LEAD_00
  TInfoRoutines.states[Ord(S_LEAD_01)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_LEAD_01
  TInfoRoutines.states[Ord(S_LEAD_02)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_LEAD_02
  TInfoRoutines.states[Ord(S_LEAD_03)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_LEAD_03
  TInfoRoutines.states[Ord(S_LEAD_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_04
  TInfoRoutines.states[Ord(S_LEAD_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_05
  TInfoRoutines.states[Ord(S_LEAD_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_06
  TInfoRoutines.states[Ord(S_LEAD_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_07
  TInfoRoutines.states[Ord(S_LEAD_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_08
  TInfoRoutines.states[Ord(S_LEAD_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_09
  TInfoRoutines.states[Ord(S_LEAD_10)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_10
  TInfoRoutines.states[Ord(S_LEAD_11)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_LEAD_11
  TInfoRoutines.states[Ord(S_LEAD_12)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_LEAD_12
  TInfoRoutines.states[Ord(S_LEAD_13)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_LEAD_13
  TInfoRoutines.states[Ord(S_LEAD_14)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible;    // S_LEAD_14
  TInfoRoutines.states[Ord(S_LEAD_16)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_LEAD_16
  TInfoRoutines.states[Ord(S_LEAD_17)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_LEAD_17
  TInfoRoutines.states[Ord(S_LEAD_18)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_LEAD_18
  TInfoRoutines.states[Ord(S_LEAD_19)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible;    // S_LEAD_19
  TInfoRoutines.states[Ord(S_LEAD_21)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_LEAD_21
  TInfoRoutines.states[Ord(S_LEAD_25)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_LEAD_25
  TInfoRoutines.states[Ord(S_LEAD_36)].action.acp1 := @TStrifeMonsterActions.A_SpawnSpectreD;         // S_LEAD_36
  TInfoRoutines.states[Ord(S_MICR_01)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_MICR_01
  TInfoRoutines.states[Ord(S_MICR_02)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_MICR_02
  TInfoRoutines.states[Ord(S_ROB1_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_ROB1_00
  TInfoRoutines.states[Ord(S_ROB1_01)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_ROB1_01
  TInfoRoutines.states[Ord(S_ROB1_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_02
  TInfoRoutines.states[Ord(S_ROB1_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_03
  TInfoRoutines.states[Ord(S_ROB1_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_04
  TInfoRoutines.states[Ord(S_ROB1_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_05
  TInfoRoutines.states[Ord(S_ROB1_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_06
  TInfoRoutines.states[Ord(S_ROB1_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_07
  TInfoRoutines.states[Ord(S_ROB1_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_08
  TInfoRoutines.states[Ord(S_ROB1_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB1_09
  TInfoRoutines.states[Ord(S_ROB1_10)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ROB1_10
  TInfoRoutines.states[Ord(S_ROB1_11)].action.acp1 := @TStrifeMonsterActions.A_RobotMelee;            // S_ROB1_11
  TInfoRoutines.states[Ord(S_ROB1_13)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ROB1_13
  TInfoRoutines.states[Ord(S_ROB1_14)].action.acp1 := @TStrifeMonsterActions.A_ReaverAttack;          // S_ROB1_14
  TInfoRoutines.states[Ord(S_ROB1_16)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_ROB1_16
  TInfoRoutines.states[Ord(S_ROB1_18)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_ROB1_18
  TInfoRoutines.states[Ord(S_ROB1_20)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_ROB1_20
  TInfoRoutines.states[Ord(S_ROB1_24)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode3;         // S_ROB1_24
  TInfoRoutines.states[Ord(S_ROB1_26)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB1_26
  TInfoRoutines.states[Ord(S_ROB1_27)].action.acp1 := @TStrifeMonsterActions.A_XScream;               // S_ROB1_27
  TInfoRoutines.states[Ord(S_ROB1_28)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB1_28
  TInfoRoutines.states[Ord(S_ROB1_29)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_ROB1_29
  TInfoRoutines.states[Ord(S_ROB1_30)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB1_30
  TInfoRoutines.states[Ord(S_ROB1_31)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode3;         // S_ROB1_31
  TInfoRoutines.states[Ord(S_AGRD_01)].action.acp1 := @TStrifeMonsterActions.A_FriendLook;            // S_AGRD_01
  TInfoRoutines.states[Ord(S_AGRD_02)].action.acp1 := @TStrifeMonsterActions.A_ShadowOff;             // S_AGRD_02
  TInfoRoutines.states[Ord(S_AGRD_04)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_04
  TInfoRoutines.states[Ord(S_AGRD_05)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_05
  TInfoRoutines.states[Ord(S_AGRD_06)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_06
  TInfoRoutines.states[Ord(S_AGRD_07)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_07
  TInfoRoutines.states[Ord(S_AGRD_08)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_08
  TInfoRoutines.states[Ord(S_AGRD_09)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_09
  TInfoRoutines.states[Ord(S_AGRD_10)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_10
  TInfoRoutines.states[Ord(S_AGRD_11)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_AGRD_11
  TInfoRoutines.states[Ord(S_AGRD_12)].action.acp1 := @TStrifeMonsterActions.A_ModifyVisibility;      // S_AGRD_12
  TInfoRoutines.states[Ord(S_AGRD_13)].action.acp1 := @TStrifeMonsterActions.A_SetTLOptions;          // S_AGRD_13
  TInfoRoutines.states[Ord(S_AGRD_14)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_AGRD_14
  TInfoRoutines.states[Ord(S_AGRD_15)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_AGRD_15
  TInfoRoutines.states[Ord(S_AGRD_16)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_AGRD_16
  TInfoRoutines.states[Ord(S_AGRD_17)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_AGRD_17
  TInfoRoutines.states[Ord(S_AGRD_18)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_AGRD_18
  TInfoRoutines.states[Ord(S_AGRD_19)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_AGRD_19
  TInfoRoutines.states[Ord(S_AGRD_20)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_AGRD_20
  TInfoRoutines.states[Ord(S_AGRD_21)].action.acp1 := @TStrifeMonsterActions.A_ShadowOn;              // S_AGRD_21
  TInfoRoutines.states[Ord(S_AGRD_22)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_AGRD_22
  TInfoRoutines.states[Ord(S_AGRD_23)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_AGRD_23
  TInfoRoutines.states[Ord(S_AGRD_25)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_AGRD_25
  TInfoRoutines.states[Ord(S_AGRD_28)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_AGRD_28
  TInfoRoutines.states[Ord(S_AGRD_30)].action.acp1 := @TStrifeMonsterActions.A_AcolyteSpecial;        // S_AGRD_30
  TInfoRoutines.states[Ord(S_GIBS_10)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_GIBS_10
  TInfoRoutines.states[Ord(S_GIBS_11)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_11
  TInfoRoutines.states[Ord(S_GIBS_12)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_12
  TInfoRoutines.states[Ord(S_GIBS_13)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_13
  TInfoRoutines.states[Ord(S_GIBS_14)].action.acp1 := @TStrifeMonsterActions.A_XScream;               // S_GIBS_14
  TInfoRoutines.states[Ord(S_GIBS_15)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_GIBS_15
  TInfoRoutines.states[Ord(S_GIBS_19)].action.acp1 := @TStrifeMonsterActions.A_AcolyteSpecial;        // S_GIBS_19
  TInfoRoutines.states[Ord(S_PGRD_00)].action.acp1 := @TStrifeMonsterActions.A_FriendLook;            // S_PGRD_00
  TInfoRoutines.states[Ord(S_PGRD_03)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_PGRD_03
  TInfoRoutines.states[Ord(S_PGRD_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_04
  TInfoRoutines.states[Ord(S_PGRD_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_05
  TInfoRoutines.states[Ord(S_PGRD_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_06
  TInfoRoutines.states[Ord(S_PGRD_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_07
  TInfoRoutines.states[Ord(S_PGRD_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_08
  TInfoRoutines.states[Ord(S_PGRD_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_09
  TInfoRoutines.states[Ord(S_PGRD_10)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_10
  TInfoRoutines.states[Ord(S_PGRD_11)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PGRD_11
  TInfoRoutines.states[Ord(S_PGRD_12)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PGRD_12
  TInfoRoutines.states[Ord(S_PGRD_13)].action.acp1 := @TStrifeMonsterActions.A_RobotMelee;            // S_PGRD_13
  TInfoRoutines.states[Ord(S_PGRD_14)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PGRD_14
  TInfoRoutines.states[Ord(S_PGRD_15)].action.acp1 := @TStrifeMonsterActions.A_TemplarMauler;         // S_PGRD_15
  TInfoRoutines.states[Ord(S_PGRD_17)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_PGRD_17
  TInfoRoutines.states[Ord(S_PGRD_18)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PGRD_18
  TInfoRoutines.states[Ord(S_PGRD_19)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_PGRD_19
  TInfoRoutines.states[Ord(S_PGRD_20)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PGRD_20
  TInfoRoutines.states[Ord(S_PGRD_21)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PGRD_21
  TInfoRoutines.states[Ord(S_PGRD_24)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PGRD_24
  TInfoRoutines.states[Ord(S_ROB2_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_ROB2_00
  TInfoRoutines.states[Ord(S_ROB2_01)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_01
  TInfoRoutines.states[Ord(S_ROB2_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_02
  TInfoRoutines.states[Ord(S_ROB2_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_03
  TInfoRoutines.states[Ord(S_ROB2_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_04
  TInfoRoutines.states[Ord(S_ROB2_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_05
  TInfoRoutines.states[Ord(S_ROB2_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_06
  TInfoRoutines.states[Ord(S_ROB2_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_07
  TInfoRoutines.states[Ord(S_ROB2_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB2_08
  TInfoRoutines.states[Ord(S_ROB2_09)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ROB2_09
  TInfoRoutines.states[Ord(S_ROB2_10)].action.acp1 := @TStrifeMonsterActions.A_CrusaderAttack;        // S_ROB2_10
  TInfoRoutines.states[Ord(S_ROB2_11)].action.acp1 := @TStrifeMonsterActions.A_CrusaderLeft;          // S_ROB2_11
  TInfoRoutines.states[Ord(S_ROB2_12)].action.acp1 := @TStrifeMonsterActions.A_CrusaderLeft;          // S_ROB2_12
  TInfoRoutines.states[Ord(S_ROB2_13)].action.acp1 := @TStrifeMonsterActions.A_CrusaderLeft;          // S_ROB2_13
  TInfoRoutines.states[Ord(S_ROB2_14)].action.acp1 := @TStrifeMonsterActions.A_CrusaderLeft;          // S_ROB2_14
  TInfoRoutines.states[Ord(S_ROB2_15)].action.acp1 := @TStrifeMonsterActions.A_CrusaderRight;         // S_ROB2_15
  TInfoRoutines.states[Ord(S_ROB2_16)].action.acp1 := @TStrifeMonsterActions.A_CrusaderRight;         // S_ROB2_16
  TInfoRoutines.states[Ord(S_ROB2_17)].action.acp1 := @TStrifeMonsterActions.A_CrusaderRight;         // S_ROB2_17
  TInfoRoutines.states[Ord(S_ROB2_18)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible2;   // S_ROB2_18
  TInfoRoutines.states[Ord(S_ROB2_19)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_ROB2_19
  TInfoRoutines.states[Ord(S_ROB2_20)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_ROB2_20
  TInfoRoutines.states[Ord(S_ROB2_21)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB2_21
  TInfoRoutines.states[Ord(S_ROB2_22)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB2_22
  TInfoRoutines.states[Ord(S_ROB2_23)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode2;         // S_ROB2_23
  TInfoRoutines.states[Ord(S_ROB2_24)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_ROB2_24
  TInfoRoutines.states[Ord(S_ROB2_25)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode2;         // S_ROB2_25
  TInfoRoutines.states[Ord(S_ROB2_26)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB2_26
  TInfoRoutines.states[Ord(S_ROB2_27)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB2_27
  TInfoRoutines.states[Ord(S_ROB2_28)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode2;         // S_ROB2_28
  TInfoRoutines.states[Ord(S_ROB2_29)].action.acp1 := @TStrifeMonsterActions.A_BossDeath;             // S_ROB2_29
  TInfoRoutines.states[Ord(S_MLDR_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_MLDR_00
  TInfoRoutines.states[Ord(S_MLDR_01)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_01
  TInfoRoutines.states[Ord(S_MLDR_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_02
  TInfoRoutines.states[Ord(S_MLDR_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_03
  TInfoRoutines.states[Ord(S_MLDR_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_04
  TInfoRoutines.states[Ord(S_MLDR_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_05
  TInfoRoutines.states[Ord(S_MLDR_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_06
  TInfoRoutines.states[Ord(S_MLDR_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_07
  TInfoRoutines.states[Ord(S_MLDR_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MLDR_08
  TInfoRoutines.states[Ord(S_MLDR_09)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_MLDR_09
  TInfoRoutines.states[Ord(S_MLDR_10)].action.acp1 := @TStrifeMonsterActions.A_BishopAttack;          // S_MLDR_10
  TInfoRoutines.states[Ord(S_MLDR_11)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_MLDR_11
  TInfoRoutines.states[Ord(S_MLDR_13)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_MLDR_13
  TInfoRoutines.states[Ord(S_MLDR_14)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MLDR_14
  TInfoRoutines.states[Ord(S_MLDR_15)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode2;         // S_MLDR_15
  TInfoRoutines.states[Ord(S_MLDR_18)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_MLDR_18
  TInfoRoutines.states[Ord(S_MLDR_20)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MLDR_20
  TInfoRoutines.states[Ord(S_MLDR_22)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MLDR_22
  TInfoRoutines.states[Ord(S_MLDR_24)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MLDR_24
  TInfoRoutines.states[Ord(S_MLDR_26)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MLDR_26
  TInfoRoutines.states[Ord(S_MLDR_27)].action.acp1 := @TStrifeMonsterActions.A_SpawnSpectreB;         // S_MLDR_27
  TInfoRoutines.states[Ord(S_ORCL_11)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_ORCL_11
  TInfoRoutines.states[Ord(S_ORCL_13)].action.acp1 := @TStrifeMonsterActions.A_AlertSpectreC;         // S_ORCL_13
  TInfoRoutines.states[Ord(S_PRST_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_PRST_00
  TInfoRoutines.states[Ord(S_PRST_01)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_01
  TInfoRoutines.states[Ord(S_PRST_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PRST_02
  TInfoRoutines.states[Ord(S_PRST_03)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_03
  TInfoRoutines.states[Ord(S_PRST_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PRST_04
  TInfoRoutines.states[Ord(S_PRST_05)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_05
  TInfoRoutines.states[Ord(S_PRST_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PRST_06
  TInfoRoutines.states[Ord(S_PRST_07)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_07
  TInfoRoutines.states[Ord(S_PRST_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PRST_08
  TInfoRoutines.states[Ord(S_PRST_09)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_09
  TInfoRoutines.states[Ord(S_PRST_10)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PRST_10
  TInfoRoutines.states[Ord(S_PRST_11)].action.acp1 := @TStrifeMonsterActions.A_BossMeleeAtk;          // S_PRST_11
  TInfoRoutines.states[Ord(S_PRST_12)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_12
  TInfoRoutines.states[Ord(S_PRST_13)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PRST_13
  TInfoRoutines.states[Ord(S_PRST_14)].action.acp1 := @TStrifeMonsterActions.A_FireHookShot;          // S_PRST_14
  TInfoRoutines.states[Ord(S_PRST_15)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRST_15
  TInfoRoutines.states[Ord(S_PDED_01)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_PDED_01
  TInfoRoutines.states[Ord(S_PDED_03)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PDED_03
  TInfoRoutines.states[Ord(S_PDED_20)].action.acp1 := @TStrifeMonsterActions.A_SpawnSpectreE;         // S_PDED_20
  TInfoRoutines.states[Ord(S_ALN1_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_ALN1_00
  TInfoRoutines.states[Ord(S_ALN1_01)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_01
  TInfoRoutines.states[Ord(S_ALN1_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_02
  TInfoRoutines.states[Ord(S_ALN1_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_03
  TInfoRoutines.states[Ord(S_ALN1_04)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_04
  TInfoRoutines.states[Ord(S_ALN1_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_05
  TInfoRoutines.states[Ord(S_ALN1_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_06
  TInfoRoutines.states[Ord(S_ALN1_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_07
  TInfoRoutines.states[Ord(S_ALN1_08)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_08
  TInfoRoutines.states[Ord(S_ALN1_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_09
  TInfoRoutines.states[Ord(S_ALN1_10)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_10
  TInfoRoutines.states[Ord(S_ALN1_11)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_11
  TInfoRoutines.states[Ord(S_ALN1_12)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_12
  TInfoRoutines.states[Ord(S_ALN1_13)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_13
  TInfoRoutines.states[Ord(S_ALN1_14)].action.acp1 := @TStrifeMonsterActions.A_BossMeleeAtk;          // S_ALN1_14
  TInfoRoutines.states[Ord(S_ALN1_16)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_16
  TInfoRoutines.states[Ord(S_ALN1_17)].action.acp1 := @TStrifeMonsterActions.A_ProgrammerAttack;      // S_ALN1_17
  TInfoRoutines.states[Ord(S_ALN1_19)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_ALN1_19
  TInfoRoutines.states[Ord(S_AL1P_00)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_AL1P_00
  TInfoRoutines.states[Ord(S_AL1P_01)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_AL1P_01
  TInfoRoutines.states[Ord(S_AL1P_02)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_AL1P_02
  TInfoRoutines.states[Ord(S_AL1P_05)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_AL1P_05
  TInfoRoutines.states[Ord(S_AL1P_07)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_AL1P_07
  TInfoRoutines.states[Ord(S_AL1P_13)].action.acp1 := @TStrifeMonsterActions.A_HeadChunk;             // S_AL1P_13
  TInfoRoutines.states[Ord(S_AL1P_17)].action.acp1 := @TStrifeMonsterActions.A_BossDeath;             // S_AL1P_17
  TInfoRoutines.states[Ord(S_ALN1_20)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_20
  TInfoRoutines.states[Ord(S_ALN1_21)].action.acp1 := @TStrifeMonsterActions.A_FireSigilEOffshoot;    // S_ALN1_21
  TInfoRoutines.states[Ord(S_ALN1_23)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_23
  TInfoRoutines.states[Ord(S_ALN1_24)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_24
  TInfoRoutines.states[Ord(S_ALN1_25)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_25
  TInfoRoutines.states[Ord(S_ALN1_26)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_26
  TInfoRoutines.states[Ord(S_ALN1_27)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_27
  TInfoRoutines.states[Ord(S_ALN1_28)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_28
  TInfoRoutines.states[Ord(S_ALN1_29)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_29
  TInfoRoutines.states[Ord(S_ALN1_30)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_30
  TInfoRoutines.states[Ord(S_ALN1_31)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_31
  TInfoRoutines.states[Ord(S_ALN1_32)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_32
  TInfoRoutines.states[Ord(S_ALN1_33)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_33
  TInfoRoutines.states[Ord(S_ALN1_34)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_34
  TInfoRoutines.states[Ord(S_ALN1_35)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_35
  TInfoRoutines.states[Ord(S_ALN1_36)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_36
  TInfoRoutines.states[Ord(S_ALN1_37)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_37
  TInfoRoutines.states[Ord(S_ALN1_38)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_38
  TInfoRoutines.states[Ord(S_ALN1_39)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_39
  TInfoRoutines.states[Ord(S_ALN1_40)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_40
  TInfoRoutines.states[Ord(S_ALN1_41)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_41
  TInfoRoutines.states[Ord(S_ALN1_42)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_42
  TInfoRoutines.states[Ord(S_ALN1_43)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ALN1_43
  TInfoRoutines.states[Ord(S_ALN1_44)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_ALN1_44
  TInfoRoutines.states[Ord(S_ALN1_45)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_45
  TInfoRoutines.states[Ord(S_ALN1_46)].action.acp1 := @TStrifeMonsterActions.A_BossMeleeAtk;          // S_ALN1_46
  TInfoRoutines.states[Ord(S_ALN1_48)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_48
  TInfoRoutines.states[Ord(S_ALN1_49)].action.acp1 := @TStrifeMonsterActions.A_SpectreCAttack;        // S_ALN1_49
  TInfoRoutines.states[Ord(S_ALN1_51)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_ALN1_51
  TInfoRoutines.states[Ord(S_ALN1_52)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_52
  TInfoRoutines.states[Ord(S_ALN1_53)].action.acp1 := @TStrifeMonsterActions.A_SpectreDAttack;        // S_ALN1_53
  TInfoRoutines.states[Ord(S_ALN1_55)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ALN1_55
  TInfoRoutines.states[Ord(S_ALN1_56)].action.acp1 := @TStrifeMonsterActions.A_SpectreEAttack;        // S_ALN1_56
  TInfoRoutines.states[Ord(S_MNAM_00)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_00
  TInfoRoutines.states[Ord(S_MNAM_01)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_01
  TInfoRoutines.states[Ord(S_MNAM_02)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_02
  TInfoRoutines.states[Ord(S_MNAM_03)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_03
  TInfoRoutines.states[Ord(S_MNAM_04)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_04
  TInfoRoutines.states[Ord(S_MNAM_05)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_05
  TInfoRoutines.states[Ord(S_MNAM_06)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_06
  TInfoRoutines.states[Ord(S_MNAM_07)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_07
  TInfoRoutines.states[Ord(S_MNAM_08)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_08
  TInfoRoutines.states[Ord(S_MNAM_09)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_09
  TInfoRoutines.states[Ord(S_MNAM_10)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_10
  TInfoRoutines.states[Ord(S_MNAM_11)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAM_11
  TInfoRoutines.states[Ord(S_MNAL_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_MNAL_00
  TInfoRoutines.states[Ord(S_MNAL_01)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_01
  TInfoRoutines.states[Ord(S_MNAL_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_02
  TInfoRoutines.states[Ord(S_MNAL_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_03
  TInfoRoutines.states[Ord(S_MNAL_04)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_04
  TInfoRoutines.states[Ord(S_MNAL_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_05
  TInfoRoutines.states[Ord(S_MNAL_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_06
  TInfoRoutines.states[Ord(S_MNAL_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_07
  TInfoRoutines.states[Ord(S_MNAL_08)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_08
  TInfoRoutines.states[Ord(S_MNAL_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_09
  TInfoRoutines.states[Ord(S_MNAL_10)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_10
  TInfoRoutines.states[Ord(S_MNAL_11)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_11
  TInfoRoutines.states[Ord(S_MNAL_12)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_12
  TInfoRoutines.states[Ord(S_MNAL_13)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_MNAL_13
  TInfoRoutines.states[Ord(S_MNAL_14)].action.acp1 := @TStrifeMonsterActions.A_BossMeleeAtk;          // S_MNAL_14
  TInfoRoutines.states[Ord(S_MNAL_16)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_MNAL_16
  TInfoRoutines.states[Ord(S_MNAL_17)].action.acp1 := @TStrifeMonsterActions.A_FireSigilWeapon;       // S_MNAL_17
  TInfoRoutines.states[Ord(S_MNAL_19)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_MNAL_19
  TInfoRoutines.states[Ord(S_MNAL_20)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_MNAL_20
  TInfoRoutines.states[Ord(S_MNAL_21)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_MNAL_21
  TInfoRoutines.states[Ord(S_MNAL_22)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_MNAL_22
  TInfoRoutines.states[Ord(S_MNAL_23)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_MNAL_23
  TInfoRoutines.states[Ord(S_MNAL_24)].action.acp1 := @TStrifeMonsterActions.A_HeadChunk;             // S_MNAL_24
  TInfoRoutines.states[Ord(S_MNAL_25)].action.acp1 := @TStrifeMonsterActions.A_NodeChunk;             // S_MNAL_25
  TInfoRoutines.states[Ord(S_MNAL_26)].action.acp1 := @TStrifeMonsterActions.A_EntityDeath;           // S_MNAL_26
  TInfoRoutines.states[Ord(S_MNAL_27)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_MNAL_27
  TInfoRoutines.states[Ord(S_MNAL_28)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_28
  TInfoRoutines.states[Ord(S_MNAL_29)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_29
  TInfoRoutines.states[Ord(S_MNAL_30)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_30
  TInfoRoutines.states[Ord(S_MNAL_31)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_31
  TInfoRoutines.states[Ord(S_MNAL_32)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_MNAL_32
  TInfoRoutines.states[Ord(S_MNAL_33)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_33
  TInfoRoutines.states[Ord(S_MNAL_34)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_MNAL_34
  TInfoRoutines.states[Ord(S_MNAL_35)].action.acp1 := @TStrifeMonsterActions.A_BossMeleeAtk;          // S_MNAL_35
  TInfoRoutines.states[Ord(S_MNAL_36)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_36
  TInfoRoutines.states[Ord(S_MNAL_37)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_MNAL_37
  TInfoRoutines.states[Ord(S_MNAL_38)].action.acp1 := @TStrifeMonsterActions.A_FireSigilEOffshoot;    // S_MNAL_38
  TInfoRoutines.states[Ord(S_MNAL_39)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_MNAL_39
  TInfoRoutines.states[Ord(S_MNAL_40)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_MNAL_40
  TInfoRoutines.states[Ord(S_MDTH_00)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_MDTH_00
  TInfoRoutines.states[Ord(S_MDTH_01)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_01
  TInfoRoutines.states[Ord(S_MDTH_02)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_MDTH_02
  TInfoRoutines.states[Ord(S_MDTH_03)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_03
  TInfoRoutines.states[Ord(S_MDTH_04)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_04
  TInfoRoutines.states[Ord(S_MDTH_05)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_05
  TInfoRoutines.states[Ord(S_MDTH_06)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_06
  TInfoRoutines.states[Ord(S_MDTH_07)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_07
  TInfoRoutines.states[Ord(S_MDTH_08)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_08
  TInfoRoutines.states[Ord(S_MDTH_09)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_09
  TInfoRoutines.states[Ord(S_MDTH_10)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_10
  TInfoRoutines.states[Ord(S_MDTH_11)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_11
  TInfoRoutines.states[Ord(S_MDTH_12)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_12
  TInfoRoutines.states[Ord(S_MDTH_13)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_MDTH_13
  TInfoRoutines.states[Ord(S_MDTH_14)].action.acp1 := @TStrifeMonsterActions.A_BossDeath;             // S_MDTH_14
  TInfoRoutines.states[Ord(S_PODD_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_PODD_00
  TInfoRoutines.states[Ord(S_PODD_02)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PODD_02
  TInfoRoutines.states[Ord(S_PODD_04)].action.acp1 := @TStrifeMonsterActions.A_SpawnEntity;           // S_PODD_04
  TInfoRoutines.states[Ord(S_ZAP6_01)].action.acp1 := @TStrifeMonsterActions.A_SigilTrail;            // S_ZAP6_01
  TInfoRoutines.states[Ord(S_ZAP6_02)].action.acp1 := @TStrifeMonsterActions.A_SigilTrail;            // S_ZAP6_02
  TInfoRoutines.states[Ord(S_ZAP7_00)].action.acp1 := @TStrifeMonsterActions.A_Sigil_E_Action;        // S_ZAP7_00
  TInfoRoutines.states[Ord(S_ZAP7_01)].action.acp1 := @TStrifeMonsterActions.A_Sigil_E_Action;        // S_ZAP7_01
  TInfoRoutines.states[Ord(S_ZAP7_02)].action.acp1 := @TStrifeMonsterActions.A_Sigil_E_Action;        // S_ZAP7_02
  TInfoRoutines.states[Ord(S_ZAP7_03)].action.acp1 := @TStrifeMonsterActions.A_Sigil_E_Action;        // S_ZAP7_03
  TInfoRoutines.states[Ord(S_ZAP7_04)].action.acp1 := @TStrifeMonsterActions.A_Sigil_E_Action;        // S_ZAP7_04
  TInfoRoutines.states[Ord(S_ZAP5_00)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_ZAP5_00
  TInfoRoutines.states[Ord(S_ZAP5_01)].action.acp1 := @TStrifeMonsterActions.A_Sigil_A_Action;        // S_ZAP5_01
  TInfoRoutines.states[Ord(S_ZAP5_02)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_ZAP5_02
  TInfoRoutines.states[Ord(S_ZAP5_03)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_ZAP5_03
  TInfoRoutines.states[Ord(S_ZOT2_00)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_ZOT2_00
  TInfoRoutines.states[Ord(S_ZOT2_01)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_ZOT2_01
  TInfoRoutines.states[Ord(S_ZOT2_02)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_ZOT2_02
  TInfoRoutines.states[Ord(S_ZOT2_03)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_ZOT2_03
  TInfoRoutines.states[Ord(S_ZOT2_04)].action.acp1 := @TStrifeMonsterActions.A_Tracer;                // S_ZOT2_04
  TInfoRoutines.states[Ord(S_SEWR_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_SEWR_00
  TInfoRoutines.states[Ord(S_SEWR_01)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_SEWR_01
  TInfoRoutines.states[Ord(S_SEWR_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SEWR_02
  TInfoRoutines.states[Ord(S_SEWR_03)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_SEWR_03
  TInfoRoutines.states[Ord(S_SEWR_04)].action.acp1 := @TStrifeMonsterActions.A_SentinelAttack;        // S_SEWR_04
  TInfoRoutines.states[Ord(S_SEWR_05)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible;    // S_SEWR_05
  TInfoRoutines.states[Ord(S_SEWR_06)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_SEWR_06
  TInfoRoutines.states[Ord(S_SEWR_07)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_SEWR_07
  TInfoRoutines.states[Ord(S_SEWR_08)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_SEWR_08
  TInfoRoutines.states[Ord(S_SEWR_09)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_SEWR_09
  TInfoRoutines.states[Ord(S_SEWR_10)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_SEWR_10
  TInfoRoutines.states[Ord(S_SEWR_11)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_SEWR_11
  TInfoRoutines.states[Ord(S_SPID_00)].action.acp1 := @TStrifeMonsterActions.A_StalkerSetLook;        // S_SPID_00
  TInfoRoutines.states[Ord(S_SPID_01)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_SPID_01
  TInfoRoutines.states[Ord(S_SPID_02)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_SPID_02
  TInfoRoutines.states[Ord(S_SPID_03)].action.acp1 := @TStrifeMonsterActions.A_StalkerThink;          // S_SPID_03
  TInfoRoutines.states[Ord(S_SPID_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_04
  TInfoRoutines.states[Ord(S_SPID_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_05
  TInfoRoutines.states[Ord(S_SPID_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_06
  TInfoRoutines.states[Ord(S_SPID_07)].action.acp1 := @TStrifeMonsterActions.A_StalkerChase;          // S_SPID_07
  TInfoRoutines.states[Ord(S_SPID_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_08
  TInfoRoutines.states[Ord(S_SPID_09)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_SPID_09
  TInfoRoutines.states[Ord(S_SPID_10)].action.acp1 := @TStrifeMonsterActions.A_StalkerScratch;        // S_SPID_10
  TInfoRoutines.states[Ord(S_SPID_11)].action.acp1 := @TStrifeMonsterActions.A_StalkerDrop;           // S_SPID_11
  TInfoRoutines.states[Ord(S_SPID_18)].action.acp1 := @TStrifeMonsterActions.A_StalkerChase;          // S_SPID_18
  TInfoRoutines.states[Ord(S_SPID_19)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_19
  TInfoRoutines.states[Ord(S_SPID_20)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_20
  TInfoRoutines.states[Ord(S_SPID_21)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_21
  TInfoRoutines.states[Ord(S_SPID_22)].action.acp1 := @TStrifeMonsterActions.A_StalkerChase;          // S_SPID_22
  TInfoRoutines.states[Ord(S_SPID_23)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_SPID_23
  TInfoRoutines.states[Ord(S_SPID_24)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_SPID_24
  TInfoRoutines.states[Ord(S_SPID_26)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_SPID_26
  TInfoRoutines.states[Ord(S_SPID_31)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_SPID_31
  TInfoRoutines.states[Ord(S_ROB3_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_ROB3_00
  TInfoRoutines.states[Ord(S_ROB3_01)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_ROB3_01
  TInfoRoutines.states[Ord(S_ROB3_02)].action.acp1 := @TStrifeMonsterActions.A_InqChase;              // S_ROB3_02
  TInfoRoutines.states[Ord(S_ROB3_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB3_03
  TInfoRoutines.states[Ord(S_ROB3_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB3_04
  TInfoRoutines.states[Ord(S_ROB3_05)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB3_05
  TInfoRoutines.states[Ord(S_ROB3_06)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB3_06
  TInfoRoutines.states[Ord(S_ROB3_07)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_ROB3_07
  TInfoRoutines.states[Ord(S_ROB3_08)].action.acp1 := @TStrifeMonsterActions.A_InqChase;              // S_ROB3_08
  TInfoRoutines.states[Ord(S_ROB3_09)].action.acp1 := @TStrifeMonsterActions.A_InqFlyCheck;           // S_ROB3_09
  TInfoRoutines.states[Ord(S_ROB3_10)].action.acp1 := @TStrifeMonsterActions.A_InqFlyCheck;           // S_ROB3_10
  TInfoRoutines.states[Ord(S_ROB3_11)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ROB3_11
  TInfoRoutines.states[Ord(S_ROB3_12)].action.acp1 := @TStrifeMonsterActions.A_ReaverAttack;          // S_ROB3_12
  TInfoRoutines.states[Ord(S_ROB3_13)].action.acp1 := @TStrifeMonsterActions.A_ReaverAttack;          // S_ROB3_13
  TInfoRoutines.states[Ord(S_ROB3_14)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_ROB3_14
  TInfoRoutines.states[Ord(S_ROB3_15)].action.acp1 := @TStrifeMonsterActions.A_InqGrenade;            // S_ROB3_15
  TInfoRoutines.states[Ord(S_ROB3_17)].action.acp1 := @TStrifeMonsterActions.A_InqTakeOff;            // S_ROB3_17
  TInfoRoutines.states[Ord(S_ROB3_18)].action.acp1 := @TStrifeMonsterActions.A_InqFly;                // S_ROB3_18
  TInfoRoutines.states[Ord(S_ROB3_19)].action.acp1 := @TStrifeMonsterActions.A_InqFly;                // S_ROB3_19
  TInfoRoutines.states[Ord(S_ROB3_20)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_20
  TInfoRoutines.states[Ord(S_ROB3_21)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_ROB3_21
  TInfoRoutines.states[Ord(S_ROB3_22)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_22
  TInfoRoutines.states[Ord(S_ROB3_23)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode1;         // S_ROB3_23
  TInfoRoutines.states[Ord(S_ROB3_24)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_24
  TInfoRoutines.states[Ord(S_ROB3_25)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_ROB3_25
  TInfoRoutines.states[Ord(S_ROB3_26)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_26
  TInfoRoutines.states[Ord(S_ROB3_27)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_27
  TInfoRoutines.states[Ord(S_ROB3_28)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_28
  TInfoRoutines.states[Ord(S_ROB3_29)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_29
  TInfoRoutines.states[Ord(S_ROB3_30)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_30
  TInfoRoutines.states[Ord(S_ROB3_31)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode1;         // S_ROB3_31
  TInfoRoutines.states[Ord(S_ROB3_32)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_32
  TInfoRoutines.states[Ord(S_ROB3_33)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_33
  TInfoRoutines.states[Ord(S_ROB3_34)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_34
  TInfoRoutines.states[Ord(S_ROB3_35)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_35
  TInfoRoutines.states[Ord(S_ROB3_36)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_ROB3_36
  TInfoRoutines.states[Ord(S_ROB3_37)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode1;         // S_ROB3_37
  TInfoRoutines.states[Ord(S_RBB3_00)].action.acp1 := @TStrifeMonsterActions.A_InqTossArm;            // S_RBB3_00
  TInfoRoutines.states[Ord(S_RBB3_01)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RBB3_01
  TInfoRoutines.states[Ord(S_RBB3_02)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RBB3_02
  TInfoRoutines.states[Ord(S_RBB3_03)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_RBB3_03
  TInfoRoutines.states[Ord(S_RBB3_04)].action.acp1 := @TStrifeMonsterActions.A_BossDeath;             // S_RBB3_04
  TInfoRoutines.states[Ord(S_PRGR_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_PRGR_00
  TInfoRoutines.states[Ord(S_PRGR_01)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_01
  TInfoRoutines.states[Ord(S_PRGR_02)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_02
  TInfoRoutines.states[Ord(S_PRGR_03)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_03
  TInfoRoutines.states[Ord(S_PRGR_04)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_04
  TInfoRoutines.states[Ord(S_PRGR_05)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_05
  TInfoRoutines.states[Ord(S_PRGR_06)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_06
  TInfoRoutines.states[Ord(S_PRGR_07)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_07
  TInfoRoutines.states[Ord(S_PRGR_08)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PRGR_08
  TInfoRoutines.states[Ord(S_PRGR_09)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_PRGR_09
  TInfoRoutines.states[Ord(S_PRGR_10)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_10
  TInfoRoutines.states[Ord(S_PRGR_11)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_11
  TInfoRoutines.states[Ord(S_PRGR_12)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PRGR_12
  TInfoRoutines.states[Ord(S_PRGR_13)].action.acp1 := @TStrifeMonsterActions.A_ProgrammerMelee;       // S_PRGR_13
  TInfoRoutines.states[Ord(S_PRGR_14)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PRGR_14
  TInfoRoutines.states[Ord(S_PRGR_15)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_15
  TInfoRoutines.states[Ord(S_PRGR_16)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;            // S_PRGR_16
  TInfoRoutines.states[Ord(S_PRGR_17)].action.acp1 := @TStrifeMonsterActions.A_ProgrammerAttack;      // S_PRGR_17
  TInfoRoutines.states[Ord(S_PRGR_18)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_PRGR_18
  TInfoRoutines.states[Ord(S_PRGR_19)].action.acp1 := @TStrifeMonsterActions.A_FloatWeave;            // S_PRGR_19
  TInfoRoutines.states[Ord(S_PRGR_20)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PRGR_20
  TInfoRoutines.states[Ord(S_PRGR_21)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_PRGR_21
  TInfoRoutines.states[Ord(S_PRGR_22)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PRGR_22
  TInfoRoutines.states[Ord(S_PRGR_23)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PRGR_23
  TInfoRoutines.states[Ord(S_PRGR_24)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PRGR_24
  TInfoRoutines.states[Ord(S_PRGR_25)].action.acp1 := @TStrifeMonsterActions.A_ProgrammerDie;         // S_PRGR_25
  TInfoRoutines.states[Ord(S_PRGR_33)].action.acp1 := @TStrifeMonsterActions.A_BossDeath;             // S_PRGR_33
  TInfoRoutines.states[Ord(S_BASE_00)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode3;         // S_BASE_00
  TInfoRoutines.states[Ord(S_FRBL_02)].action.acp1 := @TStrifeMonsterActions.A_MissileTick;           // S_FRBL_02
  TInfoRoutines.states[Ord(S_FRBL_03)].action.acp1 := @TStrifeMonsterActions.A_FlameDeath;            // S_FRBL_03
  TInfoRoutines.states[Ord(S_KLAX_00)].action.acp1 := @TStrifeMonsterActions.A_Listen;                // S_KLAX_00
  TInfoRoutines.states[Ord(S_KLAX_01)].action.acp1 := @TStrifeMonsterActions.A_ClaxonBlare;           // S_KLAX_01
  TInfoRoutines.states[Ord(S_TURT_00)].action.acp1 := @TStrifeMonsterActions.A_Listen;                // S_TURT_00
  TInfoRoutines.states[Ord(S_TURT_01)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_TURT_01
  TInfoRoutines.states[Ord(S_TURT_02)].action.acp1 := @TStrifeMonsterActions.A_BulletAttack;          // S_TURT_02
  TInfoRoutines.states[Ord(S_TURT_03)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible;    // S_TURT_03
  TInfoRoutines.states[Ord(S_TURT_04)].action.acp1 := @TStrifeMonsterActions.A_CheckTargetVisible;    // S_TURT_04
  TInfoRoutines.states[Ord(S_PSTN_02)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_PSTN_02
  TInfoRoutines.states[Ord(S_PSTN_03)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_PSTN_03
  TInfoRoutines.states[Ord(S_PSTN_04)].action.acp1 := @TStrifeMonsterActions.A_QuestMsg;              // S_PSTN_04
  TInfoRoutines.states[Ord(S_PSTN_05)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_PSTN_05
  TInfoRoutines.states[Ord(S_PSTN_06)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_PSTN_06
  TInfoRoutines.states[Ord(S_PSTN_08)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_PSTN_08
  TInfoRoutines.states[Ord(S_SECR_04)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_SECR_04
  TInfoRoutines.states[Ord(S_SECR_05)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_SECR_05
  TInfoRoutines.states[Ord(S_SECR_06)].action.acp1 := @TStrifeMonsterActions.A_QuestMsg;              // S_SECR_06
  TInfoRoutines.states[Ord(S_SECR_07)].action.acp1 := @TStrifeMonsterActions.A_BodyParts;             // S_SECR_07
  TInfoRoutines.states[Ord(S_SECR_08)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_SECR_08
  TInfoRoutines.states[Ord(S_SECR_10)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_SECR_10
  TInfoRoutines.states[Ord(S_SECR_12)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_SECR_12
  TInfoRoutines.states[Ord(S_SECR_14)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_SECR_14
  TInfoRoutines.states[Ord(S_XPRK_02)].action.acp1 := @TStrifeMonsterActions.A_ClearForceField;       // S_XPRK_02
  TInfoRoutines.states[Ord(S_BOOM_00)].action.acp1 := @TStrifeMonsterActions.A_CrystalRadiusAtk;      // S_BOOM_00
  TInfoRoutines.states[Ord(S_BOOM_01)].action.acp1 := @TStrifeMonsterActions.A_QuestMsg;              // S_BOOM_01
  TInfoRoutines.states[Ord(S_BOOM_02)].action.acp1 := @TStrifeMonsterActions.A_CrystalExplode;        // S_BOOM_02
  TInfoRoutines.states[Ord(S_BOOM_03)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_BOOM_03
  TInfoRoutines.states[Ord(S_BOOM_06)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_BOOM_06
  TInfoRoutines.states[Ord(S_BOOM_07)].action.acp1 := @TStrifeMonsterActions.A_CrystalRadiusAtk;      // S_BOOM_07
  TInfoRoutines.states[Ord(S_BOOM_09)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_BOOM_09
  TInfoRoutines.states[Ord(S_BOOM_10)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_BOOM_10
  TInfoRoutines.states[Ord(S_BOOM_11)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_BOOM_11
  TInfoRoutines.states[Ord(S_BOOM_14)].action.acp1 := @TStrifeMonsterActions.A_SpawnSparkPuff;        // S_BOOM_14
  TInfoRoutines.states[Ord(S_BOOM_20)].action.acp1 := @TStrifeMonsterActions.A_ExtraLightOff;         // S_BOOM_20
  TInfoRoutines.states[Ord(S_RATT_00)].action.acp1 := @TStrifeMonsterActions.A_Look;                  // S_RATT_00
  TInfoRoutines.states[Ord(S_RATT_01)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_RATT_01
  TInfoRoutines.states[Ord(S_RATT_02)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_RATT_02
  TInfoRoutines.states[Ord(S_RATT_03)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_RATT_03
  TInfoRoutines.states[Ord(S_RATT_04)].action.acp1 := @TMonsterBaseActions.A_Chase;                 // S_RATT_04
  TInfoRoutines.states[Ord(S_RATT_05)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_RATT_05
  TInfoRoutines.states[Ord(S_RATT_06)].action.acp1 := @TStrifeMonsterActions.A_RandomWalk;            // S_RATT_06
  TInfoRoutines.states[Ord(S_HOGN_00)].action.acp1 := @TStrifeMonsterActions.A_ZombieInSpecialSector; // S_HOGN_00
  TInfoRoutines.states[Ord(S_HOGN_01)].action.acp1 := @TStrifeMonsterActions.A_ZombieInSpecialSector; // S_HOGN_01
  TInfoRoutines.states[Ord(S_HOGN_02)].action.acp1 := @TStrifeMonsterActions.A_Pain;                  // S_HOGN_02
  TInfoRoutines.states[Ord(S_BUBB_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_BUBB_00
  TInfoRoutines.states[Ord(S_BUBF_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_BUBF_00
  TInfoRoutines.states[Ord(S_BUBC_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_BUBC_00
  TInfoRoutines.states[Ord(S_ASPR_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_ASPR_00
  TInfoRoutines.states[Ord(S_SPDL_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_SPDL_00
  TInfoRoutines.states[Ord(S_SPDL_01)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_SPDL_01
  TInfoRoutines.states[Ord(S_SPDL_02)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_SPDL_02
  TInfoRoutines.states[Ord(S_BEAC_02)].action.acp1 := @TStrifeMonsterActions.A_TeleportBeacon;        // S_BEAC_02
  TInfoRoutines.states[Ord(S_BARW_01)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_BARW_01
  TInfoRoutines.states[Ord(S_BARW_03)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_BARW_03
  TInfoRoutines.states[Ord(S_BART_01)].action.acp1 := @TMonsterBaseActions.A_Scream;                // S_BART_01
  TInfoRoutines.states[Ord(S_BART_04)].action.acp1 := @TStrifeMonsterActions.A_Fall;                  // S_BART_04
  TInfoRoutines.states[Ord(S_BART_05)].action.acp1 := @TStrifeMonsterActions.A_DeathExplode2;         // S_BART_05
  TInfoRoutines.states[Ord(S_BOWL_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_BOWL_00
  TInfoRoutines.states[Ord(S_BRAZ_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_BRAZ_00
  TInfoRoutines.states[Ord(S_TRCH_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_TRCH_00
  TInfoRoutines.states[Ord(S_LMPC_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_LMPC_00
  TInfoRoutines.states[Ord(S_LOGS_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_LOGS_00
  TInfoRoutines.states[Ord(S_CRYS_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_CRYS_00
  TInfoRoutines.states[Ord(S_CRYS_01)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_CRYS_01
  TInfoRoutines.states[Ord(S_CRYS_02)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_CRYS_02
  TInfoRoutines.states[Ord(S_CRYS_03)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_CRYS_03
  TInfoRoutines.states[Ord(S_CRYS_04)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_CRYS_04
  TInfoRoutines.states[Ord(S_CRYS_05)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_CRYS_05
  TInfoRoutines.states[Ord(S_SHD1_00)].action.acp1 := @TStrifeMonsterActions.A_ShadowOff;             // S_SHD1_00
  TInfoRoutines.states[Ord(S_SHD1_01)].action.acp1 := @TStrifeMonsterActions.A_ModifyVisibility;      // S_SHD1_01
  TInfoRoutines.states[Ord(S_SHD1_02)].action.acp1 := @TStrifeMonsterActions.A_ShadowOn;              // S_SHD1_02
  TInfoRoutines.states[Ord(S_SHD1_03)].action.acp1 := @TStrifeMonsterActions.A_ModifyVisibility;      // S_SHD1_03
  TInfoRoutines.states[Ord(S_LOGG_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_LOGG_00
  TInfoRoutines.states[Ord(S_LOGG_01)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_LOGG_01
  TInfoRoutines.states[Ord(S_LOGG_02)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_LOGG_02
  TInfoRoutines.states[Ord(S_LOGG_03)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_LOGG_03
  TInfoRoutines.states[Ord(S_APOW_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_APOW_00
  TInfoRoutines.states[Ord(S_DRIP_00)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_DRIP_00
  TInfoRoutines.states[Ord(S_DRIP_03)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_DRIP_03
  TInfoRoutines.states[Ord(S_DRIP_06)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_DRIP_06
  TInfoRoutines.states[Ord(S_SPLH_07)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_SPLH_07
  TInfoRoutines.states[Ord(S_WTFT_03)].action.acp1 := @TStrifeMonsterActions.A_ActiveSoundSTRF;       // S_WTFT_03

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
  if not TInfoCommonRoutines.Info_ResolveMobjType('MT_MAPSPOT', @TInfoHeaderState.MT_MAPSPOT) then
    TInfoHeaderState.MT_MAPSPOT := Ord(MT_NONE);
  if not TInfoCommonRoutines.Info_ResolveMobjType('MT_MAPSPOTGRAVITY', @TInfoHeaderState.MT_MAPSPOTGRAVITY) then
    TInfoHeaderState.MT_MAPSPOTGRAVITY := Ord(MT_NONE);
end;

initialization
  // The sounds and the songs of the game come from the generated unit (issue #272, slice 7): copied here, before
  // any code of the game, as the typed constants that sounddata had before
  TSoundDataState.LoadTables(DG_sfx, DG_music);

end.
