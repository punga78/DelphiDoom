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
  DelphiDoom.Hexen.InfoData;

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
    /// <summary>
    ///   Builds the tables of states, sprites and things from the built in ones
    /// </summary>
    class procedure Info_Init(const AUseThinkers: boolean); static;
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
  a_action,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_gender,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_mobj_h,
  DelphiDoom.Engine.World.SpecialRespawn,
  p_extra,
  DelphiDoom.Engine.World.UserRules,
  p_spec_h,
  p_common,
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
{$MESSAGE FATAL 'DelphiDoom.Hexen.InfoData does not have the states, things, sprites, sounds and songs of the game'}
{$IFEND}

// The generated unit has the flags of the things and of the states as numbers (slice 7): every flag that its data
// uses must keep the bit that the DEHACKED tables give it (the index in the list of the names of the flags), or
// the number would mean another flag
{$IF (MF_SPECIAL <> $1) or (MF_SOLID <> $2) or (MF_SHOOTABLE <> $4) or (MF_NOSECTOR <> $8) or
  (MF_NOBLOCKMAP <> $10) or (MF_SPAWNCEILING <> $100) or (MF_NOGRAVITY <> $200) or (MF_DROPOFF <> $400) or
  (MF_PICKUP <> $800) or (MF_NOCLIP <> $1000) or (MF_FLOAT <> $4000) or (MF_MISSILE <> $10000) or
  (MF_ALTSHADOW <> $20000) or (MF_SHADOW <> $40000) or (MF_NOBLOOD <> $80000) or (MF_CORPSE <> $100000) or
  (MF_COUNTKILL <> $400000) or (MF_NOTDMATCH <> $2000000) or (MF2_LOGRAV <> $1) or (MF2_WINDTHRUST <> $2) or
  (MF2_FLOORBOUNCE <> $4) or (MF2_BLASTED <> $8) or (MF2_FLOORCLIP <> $20) or (MF2_NOTELEPORT <> $80) or
  (MF2_RIP <> $100) or (MF2_PUSHABLE <> $200) or (MF2_SLIDE <> $400) or (MF2_PASSMOBJ <> $1000) or
  (MF2_CANNOTPUSH <> $2000) or (MF2_BOSS <> $8000) or (MF2_FIREDAMAGE <> $10000) or (MF2_NODMGTHRUST <> $20000) or
  (MF2_TELESTOMP <> $40000) or (MF2_FLOATBOB <> $80000) or (MF2_DONTDRAW <> $100000) or (MF2_IMPACT <> $200000) or
  (MF2_PUSHWALL <> $400000) or (MF2_MCROSS <> $800000) or (MF2_PCROSS <> $1000000) or
  (MF2_CANTLEAVEFLOORPIC <> $2000000) or (MF2_NONSHOOTABLE <> $4000000) or (MF2_INVULNERABLE <> $8000000) or
  (MF2_ICEDAMAGE <> $20000000) or (MF2_SEEKERMISSILE <> $40000000) or (MF2_EX_DONOTRENDERSHADOW <> $2000)}
{$MESSAGE FATAL 'a flag that the data of DelphiDoom.Hexen.InfoData uses has another value'}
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

  TInfoRoutines.states[Ord(S_FREETARGMOBJ)].action.acp1 := @THexenMonsterActions.A_FreeTargMobj;
  TInfoRoutines.states[Ord(S_FLAME_TSMALL3)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TSMALL6)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE2)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE4)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE6)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE8)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE10)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE12)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE14)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_TLARGE16)].action.acp1 := @THexenActions.A_FlameCheck;
  TInfoRoutines.states[Ord(S_FLAME_SDORM2)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_FLAME_SMALL2)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_FLAME_LDORM4)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_FLAME_LARGE2)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_HIDESPECIAL2)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreSpecialThing1;
  TInfoRoutines.states[Ord(S_HIDESPECIAL11)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreSpecialThing2;
  TInfoRoutines.states[Ord(S_DORMANTARTI1_11)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI1_12)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI1_21)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreArtifact;
  TInfoRoutines.states[Ord(S_DORMANTARTI2_11)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI2_12)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI2_21)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreArtifact;
  TInfoRoutines.states[Ord(S_DORMANTARTI3_11)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI3_12)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_DORMANTARTI3_21)].action.acp1 := @TSpecialRespawnRoutines.A_RestoreArtifact;
  TInfoRoutines.states[Ord(S_SUMMON_FX2_3)].action.acp1 := @THexenActions.A_Summon;
  TInfoRoutines.states[Ord(S_THRUSTINIT2_2)].action.acp1 := @THexenActions.A_ThrustInitUp;
  TInfoRoutines.states[Ord(S_BTHRUSTINIT2_2)].action.acp1 := @THexenActions.A_ThrustInitUp;
  TInfoRoutines.states[Ord(S_THRUSTINIT1_2)].action.acp1 := @THexenActions.A_ThrustInitDn;
  TInfoRoutines.states[Ord(S_BTHRUSTINIT1_2)].action.acp1 := @THexenActions.A_ThrustInitDn;
  TInfoRoutines.states[Ord(S_THRUSTRAISE1)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_THRUSTRAISE2)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_THRUSTRAISE3)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_THRUSTRAISE4)].action.acp1 := @THexenActions.A_ThrustBlock;
  TInfoRoutines.states[Ord(S_BTHRUSTRAISE1)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_BTHRUSTRAISE2)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_BTHRUSTRAISE3)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_BTHRUSTRAISE4)].action.acp1 := @THexenActions.A_ThrustBlock;
  TInfoRoutines.states[Ord(S_THRUSTIMPALE)].action.acp1 := @THexenActions.A_ThrustImpale;
  TInfoRoutines.states[Ord(S_BTHRUSTIMPALE)].action.acp1 := @THexenActions.A_ThrustImpale;
  TInfoRoutines.states[Ord(S_THRUSTRAISE)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_BTHRUSTRAISE)].action.acp1 := @THexenActions.A_ThrustRaise;
  TInfoRoutines.states[Ord(S_THRUSTLOWER)].action.acp1 := @THexenActions.A_ThrustLower;
  TInfoRoutines.states[Ord(S_BTHRUSTLOWER)].action.acp1 := @THexenActions.A_ThrustLower;
  TInfoRoutines.states[Ord(S_TELO_FX3)].action.acp1 := @THexenActions.A_TeloSpawnC;
  TInfoRoutines.states[Ord(S_TELO_FX4)].action.acp1 := @THexenActions.A_TeloSpawnB;
  TInfoRoutines.states[Ord(S_TELO_FX5)].action.acp1 := @THexenActions.A_TeloSpawnA;
  TInfoRoutines.states[Ord(S_TELO_FX6)].action.acp1 := @THexenActions.A_TeloSpawnB;
  TInfoRoutines.states[Ord(S_TELO_FX7)].action.acp1 := @THexenActions.A_TeloSpawnC;
  TInfoRoutines.states[Ord(S_TELO_FX8)].action.acp1 := @THexenActions.A_TeloSpawnD;
  TInfoRoutines.states[Ord(S_TELO_FX2_6)].action.acp1 := @THexenActions.A_CheckTeleRing;
  TInfoRoutines.states[Ord(S_TELO_FX3_6)].action.acp1 := @THexenActions.A_CheckTeleRing;
  TInfoRoutines.states[Ord(S_TELO_FX4_6)].action.acp1 := @THexenActions.A_CheckTeleRing;
  TInfoRoutines.states[Ord(S_TELO_FX5_6)].action.acp1 := @THexenActions.A_CheckTeleRing;
  TInfoRoutines.states[Ord(S_SPAWNFOG1)].action.acp1 := @THexenActions.A_FogSpawn;
  TInfoRoutines.states[Ord(S_FOGPATCHS1)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHS2)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHS3)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHS4)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHS5)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHM1)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHM2)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHM3)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHM4)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHM5)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHL1)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHL2)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHL3)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHL4)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_FOGPATCHL5)].action.acp1 := @THexenActions.A_FogMove;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE1)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE2)].action.acp1 := @THexenActions.A_ContMobjSound;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE3)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE4)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE5)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE6)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE7)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE8)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE9)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVE0)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEA)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEB)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEC)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVED)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEE)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEF)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEG)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEH)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEI)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEJ)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEK)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEL)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEM)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEN)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEO)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEP)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEQ)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVER)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVES)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVET)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEU)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEV)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEW)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEX)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEY)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACTIVEZ)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT1)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT2)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT3)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT4)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT5)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT6)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT7)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT8)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT9)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_QUAKE_ACT0)].action.acp1 := @THexenActions.A_Quake;
  TInfoRoutines.states[Ord(S_FIREBOMB5)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FIREBOMB6)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_POISONBAG4)].action.acp1 := @THexenActions.A_PoisonBagInit;
  TInfoRoutines.states[Ord(S_POISONCLOUD2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_POISONCLOUD3)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD4)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD5)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD6)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD7)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD8)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD9)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD10)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD11)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD12)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD13)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD14)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD15)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD16)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD17)].action.acp1 := @THexenActions.A_PoisonBagDamage;
  TInfoRoutines.states[Ord(S_POISONCLOUD18)].action.acp1 := @THexenActions.A_PoisonBagCheck;
  TInfoRoutines.states[Ord(S_THROWINGBOMB1)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB2)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB3)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB4)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB5)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB6)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB7)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB8)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB9)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB10)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB11)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB12)].action.acp1 := @THexenActions.A_CheckThrowBomb;
  TInfoRoutines.states[Ord(S_THROWINGBOMB_X1)].action.acp1 := @TExtraRoutines.A_NoGravity;
  TInfoRoutines.states[Ord(S_THROWINGBOMB_X2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_THROWINGBOMB_X3)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_ZTREEDES_D2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZTREEDES_X6)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_ZPOTTERY_EXPLODE)].action.acp1 := @THexenActions.A_PotteryExplode;
  TInfoRoutines.states[Ord(S_POTTERYBIT_EX0)].action.acp1 := @THexenActions.A_PotteryChooseBit;
  TInfoRoutines.states[Ord(S_POTTERYBIT_EX1_2)].action.acp1 := @THexenActions.A_PotteryCheck;
  TInfoRoutines.states[Ord(S_POTTERYBIT_EX2_2)].action.acp1 := @THexenActions.A_PotteryCheck;
  TInfoRoutines.states[Ord(S_POTTERYBIT_EX3_2)].action.acp1 := @THexenActions.A_PotteryCheck;
  TInfoRoutines.states[Ord(S_POTTERYBIT_EX4_2)].action.acp1 := @THexenActions.A_PotteryCheck;
  TInfoRoutines.states[Ord(S_POTTERYBIT_EX5_2)].action.acp1 := @THexenActions.A_PotteryCheck;
  TInfoRoutines.states[Ord(S_ZCORPSELYNCHED2)].action.acp1 := @THexenActions.A_CorpseBloodDrip;
  TInfoRoutines.states[Ord(S_ZCORPSESITTING_X)].action.acp1 := @THexenActions.A_CorpseExplode;
  TInfoRoutines.states[Ord(S_ZLEAFSPAWNER)].action.acp1 := @THexenActions.A_LeafSpawn;
  TInfoRoutines.states[Ord(S_LEAF1_4)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF1_8)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF1_12)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF1_16)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF_X1)].action.acp1 := @THexenActions.A_LeafCheck;
  TInfoRoutines.states[Ord(S_LEAF2_4)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF2_8)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF2_12)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_LEAF2_16)].action.acp1 := @THexenActions.A_LeafThrust;
  TInfoRoutines.states[Ord(S_BRIDGE2)].action.acp1 := @THexenActions.A_BridgeInit;
  TInfoRoutines.states[Ord(S_BBALL2)].action.acp1 := @THexenActions.A_BridgeOrbit;
  TInfoRoutines.states[Ord(S_ZSHRUB1_DIE)].action.acp1 := @THexenActions.A_TreeDeath;
  TInfoRoutines.states[Ord(S_ZSHRUB1_X2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZSHRUB2_DIE)].action.acp1 := @THexenActions.A_TreeDeath;
  TInfoRoutines.states[Ord(S_ZSHRUB2_X2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZSHRUB2_X3)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_ZPOISONSHROOM1)].action.acp1 := @THexenActions.A_PoisonShroom;
  TInfoRoutines.states[Ord(S_ZPOISONSHROOM_P2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_ZPOISONSHROOM_X3)].action.acp1 := @THexenActions.A_PoisonBagInit;
  TInfoRoutines.states[Ord(S_ZSUITOFARMOR_X1)].action.acp1 := @THexenActions.A_SoAExplode;
  TInfoRoutines.states[Ord(S_ZBELL_X1)].action.acp1 := @THexenActions.A_BellReset1;
  TInfoRoutines.states[Ord(S_ZBELL_X4)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZBELL_X10)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZBELL_X16)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZBELL_X22)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZBELL_X28)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZBELL_X34)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZBELL_X47)].action.acp1 := @THexenActions.A_BellReset2;
  TInfoRoutines.states[Ord(S_ZXMAS_TREE_DIE)].action.acp1 := @THexenActions.A_TreeDeath;
  TInfoRoutines.states[Ord(S_ZXMAS_TREE_X2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ZXMAS_TREE_X4)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_ZXMAS_TREE_X8)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_LIGHTDONE)].action.acp1 := @TPspriteRoutines.A_Light0;
  TInfoRoutines.states[Ord(S_PUNCHREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_PUNCHDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_PUNCHUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_PUNCHATK1_3)].action.acp1 := @THexenWeaponActions.A_FPunchAttack;
  TInfoRoutines.states[Ord(S_PUNCHATK1_5)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_FAXEREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_FAXEUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_FAXEATK_4)].action.acp1 := @THexenWeaponActions.A_FAxeAttack;
  TInfoRoutines.states[Ord(S_FAXEATK_9)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_FAXEREADY_G)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEREADY_G1)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEREADY_G2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEREADY_G3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEREADY_G4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEREADY_G5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FAXEDOWN_G)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_FAXEUP_G)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_FAXEATK_G4)].action.acp1 := @THexenWeaponActions.A_FAxeAttack;
  TInfoRoutines.states[Ord(S_FAXEATK_G9)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_FHAMMERREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FHAMMERDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_FHAMMERUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_FHAMMERATK_2)].action.acp1 := @THexenWeaponActions.A_FHammerAttack;
  TInfoRoutines.states[Ord(S_FHAMMERATK_5)].action.acp1 := @THexenWeaponActions.A_FHammerThrow;
  TInfoRoutines.states[Ord(S_HAMMER_MISSILE_2)].action.acp1 := @THexenActions.A_ContMobjSound;
  TInfoRoutines.states[Ord(S_HAMMER_MISSILE_X3)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_FSWORDREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY1)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY6)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY7)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY8)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY9)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY10)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDREADY11)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_FSWORDDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_FSWORDUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_FSWORDATK_4)].action.acp1 := @THexenWeaponActions.A_FSwordAttack;
  TInfoRoutines.states[Ord(S_FSWORD_MISSILE_X2)].action.acp1 := @THexenWeaponActions.A_FSwordFlames;
  TInfoRoutines.states[Ord(S_FSWORD_MISSILE_X3)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_CMACEREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CMACEDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_CMACEUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_CMACEATK_7)].action.acp1 := @THexenWeaponActions.A_CMaceAttack;
  TInfoRoutines.states[Ord(S_CMACEATK_12)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_CSTAFFREADY1)].action.acp1 := @THexenWeaponActions.A_CStaffInitBlink;
  TInfoRoutines.states[Ord(S_CSTAFFREADY2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY6)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY7)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY8)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFREADY9)].action.acp1 := @THexenWeaponActions.A_CStaffCheckBlink;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK1)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK6)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK7)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK8)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK9)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK10)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFBLINK11)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CSTAFFDOWN3)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_CSTAFFUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_CSTAFFATK_1)].action.acp1 := @THexenWeaponActions.A_CStaffCheck;
  TInfoRoutines.states[Ord(S_CSTAFFATK_2)].action.acp1 := @THexenWeaponActions.A_CStaffAttack;
  TInfoRoutines.states[Ord(S_CSTAFF_MISSILE1)].action.acp1 := @TCommonGameDependentActions.A_CStaffMissileSlither;
  TInfoRoutines.states[Ord(S_CSTAFF_MISSILE2)].action.acp1 := @TCommonGameDependentActions.A_CStaffMissileSlither;
  TInfoRoutines.states[Ord(S_CSTAFF_MISSILE3)].action.acp1 := @TCommonGameDependentActions.A_CStaffMissileSlither;
  TInfoRoutines.states[Ord(S_CSTAFF_MISSILE4)].action.acp1 := @TCommonGameDependentActions.A_CStaffMissileSlither;
  TInfoRoutines.states[Ord(S_CFLAMEREADY1)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY6)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY7)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY8)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY9)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY10)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY11)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEREADY12)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CFLAMEDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_CFLAMEUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_CFLAMEATK_5)].action.acp1 := @THexenWeaponActions.A_CFlameAttack;
  TInfoRoutines.states[Ord(S_CIRCLE_FLAME2)].action.acp1 := @THexenWeaponActions.A_CFlameRotate;
  TInfoRoutines.states[Ord(S_CIRCLE_FLAME6)].action.acp1 := @THexenWeaponActions.A_CFlameRotate;
  TInfoRoutines.states[Ord(S_CIRCLE_FLAME10)].action.acp1 := @THexenWeaponActions.A_CFlameRotate;
  TInfoRoutines.states[Ord(S_CIRCLE_FLAME14)].action.acp1 := @THexenWeaponActions.A_CFlameRotate;
  TInfoRoutines.states[Ord(S_CIRCLE_FLAME_X3)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_CFLAME_MISSILE2)].action.acp1 := @THexenWeaponActions.A_CFlamePuff;
  TInfoRoutines.states[Ord(S_CFLAME_MISSILE_X)].action.acp1 := @THexenWeaponActions.A_CFlameMissile;
  TInfoRoutines.states[Ord(S_CHOLYREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CHOLYDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_CHOLYUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_CHOLYATK_6)].action.acp1 := @THexenWeaponActions.A_CHolyAttack;
  TInfoRoutines.states[Ord(S_CHOLYATK_7)].action.acp1 := @THexenWeaponActions.A_CHolyPalette;
  TInfoRoutines.states[Ord(S_CHOLYATK_8)].action.acp1 := @THexenWeaponActions.A_CHolyPalette;
  TInfoRoutines.states[Ord(S_CHOLYATK_9)].action.acp1 := @THexenWeaponActions.A_CHolyPalette;
  TInfoRoutines.states[Ord(S_HOLY_FX1)].action.acp1 := @THexenWeaponActions.A_CHolySeek;
  TInfoRoutines.states[Ord(S_HOLY_FX2)].action.acp1 := @THexenWeaponActions.A_CHolySeek;
  TInfoRoutines.states[Ord(S_HOLY_FX3)].action.acp1 := @THexenWeaponActions.A_CHolySeek;
  TInfoRoutines.states[Ord(S_HOLY_FX4)].action.acp1 := @THexenWeaponActions.A_CHolyCheckScream;
  TInfoRoutines.states[Ord(S_HOLY_FX_X2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_HOLY_TAIL1)].action.acp1 := @THexenWeaponActions.A_CHolyTail;
  TInfoRoutines.states[Ord(S_HOLY_MISSILE1)].action.acp1 := @THexenWeaponActions.A_CHolySpawnPuff;
  TInfoRoutines.states[Ord(S_HOLY_MISSILE2)].action.acp1 := @THexenWeaponActions.A_CHolySpawnPuff;
  TInfoRoutines.states[Ord(S_HOLY_MISSILE3)].action.acp1 := @THexenWeaponActions.A_CHolySpawnPuff;
  TInfoRoutines.states[Ord(S_HOLY_MISSILE4)].action.acp1 := @THexenWeaponActions.A_CHolySpawnPuff;
  TInfoRoutines.states[Ord(S_HOLY_MISSILE_X)].action.acp1 := @THexenWeaponActions.A_CHolyAttack2;
  TInfoRoutines.states[Ord(S_MWANDREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MWANDDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_MWANDUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_MWANDATK_2)].action.acp1 := @THexenWeaponActions.A_MWandAttack;
  TInfoRoutines.states[Ord(S_MWANDATK_4)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY6)].action.acp1 := @THexenWeaponActions.A_LightningReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY7)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY8)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY9)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY10)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY11)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY12)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY13)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY14)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY15)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY16)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY17)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY18)].action.acp1 := @THexenWeaponActions.A_LightningReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY19)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY20)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY21)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY22)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY23)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGREADY24)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MLIGHTNINGDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_MLIGHTNINGUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_MLIGHTNINGATK_3)].action.acp1 := @THexenWeaponActions.A_MLightningAttack;
  TInfoRoutines.states[Ord(S_LIGHTNING_CEILING1)].action.acp1 := @THexenWeaponActions.A_LightningZap;
  TInfoRoutines.states[Ord(S_LIGHTNING_CEILING2)].action.acp1 := @THexenWeaponActions.A_LightningClip;
  TInfoRoutines.states[Ord(S_LIGHTNING_CEILING3)].action.acp1 := @THexenWeaponActions.A_LightningClip;
  TInfoRoutines.states[Ord(S_LIGHTNING_CEILING4)].action.acp1 := @THexenWeaponActions.A_LightningClip;
  TInfoRoutines.states[Ord(S_LIGHTNING_C_X1)].action.acp1 := @THexenWeaponActions.A_LightningRemove;
  TInfoRoutines.states[Ord(S_LIGHTNING_C_X19)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_LIGHTNING_FLOOR1)].action.acp1 := @THexenWeaponActions.A_LightningZap;
  TInfoRoutines.states[Ord(S_LIGHTNING_FLOOR2)].action.acp1 := @THexenWeaponActions.A_LightningClip;
  TInfoRoutines.states[Ord(S_LIGHTNING_FLOOR3)].action.acp1 := @THexenWeaponActions.A_LightningClip;
  TInfoRoutines.states[Ord(S_LIGHTNING_FLOOR4)].action.acp1 := @THexenWeaponActions.A_LightningClip;
  TInfoRoutines.states[Ord(S_LIGHTNING_F_X1)].action.acp1 := @THexenWeaponActions.A_LightningRemove;
  TInfoRoutines.states[Ord(S_LIGHTNING_F_X15)].action.acp1 := @THexenWeaponActions.A_LastZap;
  TInfoRoutines.states[Ord(S_LIGHTNING_F_X19)].action.acp1 := @THexenActions.A_HideThing;
  TInfoRoutines.states[Ord(S_LIGHTNING_ZAP1)].action.acp1 := @THexenWeaponActions.A_ZapMimic;
  TInfoRoutines.states[Ord(S_LIGHTNING_ZAP2)].action.acp1 := @THexenWeaponActions.A_ZapMimic;
  TInfoRoutines.states[Ord(S_LIGHTNING_ZAP3)].action.acp1 := @THexenWeaponActions.A_ZapMimic;
  TInfoRoutines.states[Ord(S_LIGHTNING_ZAP4)].action.acp1 := @THexenWeaponActions.A_ZapMimic;
  TInfoRoutines.states[Ord(S_LIGHTNING_ZAP5)].action.acp1 := @THexenWeaponActions.A_ZapMimic;
  TInfoRoutines.states[Ord(S_MSTAFFREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY2)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY3)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY4)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY5)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY6)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY7)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY8)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY9)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY10)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY11)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY12)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY13)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY14)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY15)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY16)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY17)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY18)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY19)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY20)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY21)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY22)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY23)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY24)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY25)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY26)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY27)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY28)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY29)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY30)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY31)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY32)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY33)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY34)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFREADY35)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_MSTAFFDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_MSTAFFUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_MSTAFFATK_2)].action.acp1 := @THexenWeaponActions.A_MStaffAttack;
  TInfoRoutines.states[Ord(S_MSTAFFATK_3)].action.acp1 := @THexenWeaponActions.A_MStaffPalette;
  TInfoRoutines.states[Ord(S_MSTAFFATK_4)].action.acp1 := @THexenWeaponActions.A_MStaffPalette;
  TInfoRoutines.states[Ord(S_MSTAFFATK_5)].action.acp1 := @THexenWeaponActions.A_MStaffPalette;
  TInfoRoutines.states[Ord(S_MSTAFF_FX1_1)].action.acp1 := @THexenWeaponActions.A_MStaffWeave;
  TInfoRoutines.states[Ord(S_MSTAFF_FX1_2)].action.acp1 := @THexenWeaponActions.A_MStaffWeave;
  TInfoRoutines.states[Ord(S_MSTAFF_FX1_3)].action.acp1 := @THexenWeaponActions.A_MStaffWeave;
  TInfoRoutines.states[Ord(S_MSTAFF_FX1_4)].action.acp1 := @THexenWeaponActions.A_MStaffWeave;
  TInfoRoutines.states[Ord(S_MSTAFF_FX1_5)].action.acp1 := @THexenWeaponActions.A_MStaffWeave;
  TInfoRoutines.states[Ord(S_MSTAFF_FX1_6)].action.acp1 := @THexenWeaponActions.A_MStaffWeave;
  TInfoRoutines.states[Ord(S_MSTAFF_FX_X2)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_MSTAFF_FX2_1)].action.acp1 := @THexenWeaponActions.A_MStaffTrack;
  TInfoRoutines.states[Ord(S_MSTAFF_FX2_2)].action.acp1 := @THexenWeaponActions.A_MStaffTrack;
  TInfoRoutines.states[Ord(S_MSTAFF_FX2_3)].action.acp1 := @THexenWeaponActions.A_MStaffTrack;
  TInfoRoutines.states[Ord(S_MSTAFF_FX2_4)].action.acp1 := @THexenWeaponActions.A_MStaffTrack;
  TInfoRoutines.states[Ord(S_MSTAFF_FX2_X2)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SNOUTREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_SNOUTDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_SNOUTUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_SNOUTATK1)].action.acp1 := @THexenWeaponActions.A_SnoutAttack;
  TInfoRoutines.states[Ord(S_SNOUTATK2)].action.acp1 := @THexenWeaponActions.A_SnoutAttack;
  TInfoRoutines.states[Ord(S_CONEREADY)].action.acp1 := @THexenWeaponActions.A_WeaponReady;
  TInfoRoutines.states[Ord(S_CONEDOWN)].action.acp1 := @TPspriteRoutines.A_Lower;
  TInfoRoutines.states[Ord(S_CONEUP)].action.acp1 := @TPspriteRoutines.A_Raise;
  TInfoRoutines.states[Ord(S_CONEATK1_5)].action.acp1 := @THexenWeaponActions.A_FireConePL1;
  TInfoRoutines.states[Ord(S_CONEATK1_8)].action.acp1 := @TPspriteRoutines.A_ReFire;
  TInfoRoutines.states[Ord(S_SHARDFX1_2)].action.acp1 := @THexenWeaponActions.A_ShedShard;
  TInfoRoutines.states[Ord(S_FPLAY_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_FPLAY_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FPLAY_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_FPLAY_DIE7)].action.acp1 := @THexenMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_FPLAY_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FPLAY_XDIE2)].action.acp1 := @THexenMonsterActions.A_SkullPop;
  TInfoRoutines.states[Ord(S_FPLAY_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_FPLAY_XDIE8)].action.acp1 := @THexenMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_FPLAY_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_FPLAY_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_PLAY_FDTH4)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_PLAY_FDTH15)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_PLAY_FDTH19)].action.acp1 := @THexenMonsterActions.A_CheckBurnGone;
  TInfoRoutines.states[Ord(S_BLOODYSKULL1)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL2)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL3)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL4)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL5)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL6)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULL7)].action.acp1 := @THexenMonsterActions.A_CheckSkullFloor;
  TInfoRoutines.states[Ord(S_BLOODYSKULLX1)].action.acp1 := @THexenMonsterActions.A_CheckSkullDone;
  TInfoRoutines.states[Ord(S_PLAYER_SPEED2)].action.acp1 := @TUserRoutines.A_SpeedFade;
  TInfoRoutines.states[Ord(S_ICECHUNK2)].action.acp1 := @THexenMonsterActions.A_IceSetTics;
  TInfoRoutines.states[Ord(S_ICECHUNK3)].action.acp1 := @THexenMonsterActions.A_IceSetTics;
  TInfoRoutines.states[Ord(S_ICECHUNK4)].action.acp1 := @THexenMonsterActions.A_IceSetTics;
  TInfoRoutines.states[Ord(S_ICECHUNK_HEAD)].action.acp1 := @THexenMonsterActions.A_IceCheckHeadDone;
  TInfoRoutines.states[Ord(S_CPLAY_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_CPLAY_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CPLAY_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_CPLAY_DIE9)].action.acp1 := @THexenMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_CPLAY_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CPLAY_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_CPLAY_XDIE10)].action.acp1 := @THexenMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_CPLAY_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_CPLAY_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_MPLAY_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_MPLAY_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MPLAY_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MPLAY_DIE7)].action.acp1 := @THexenMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_MPLAY_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MPLAY_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MPLAY_XDIE9)].action.acp1 := @THexenMonsterActions.A_AddPlayerCorpse;
  TInfoRoutines.states[Ord(S_MPLAY_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_MPLAY_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_PIGPLAY_PAIN)].action.acp1 := @THexenMonsterActions.A_PigPain;
  TInfoRoutines.states[Ord(S_PIG_LOOK1)].action.acp1 := @THexenMonsterActions.A_PigLook;
  TInfoRoutines.states[Ord(S_PIG_WALK1)].action.acp1 := @THexenMonsterActions.A_PigChase;
  TInfoRoutines.states[Ord(S_PIG_WALK2)].action.acp1 := @THexenMonsterActions.A_PigChase;
  TInfoRoutines.states[Ord(S_PIG_WALK3)].action.acp1 := @THexenMonsterActions.A_PigChase;
  TInfoRoutines.states[Ord(S_PIG_WALK4)].action.acp1 := @THexenMonsterActions.A_PigChase;
  TInfoRoutines.states[Ord(S_PIG_PAIN)].action.acp1 := @THexenMonsterActions.A_PigPain;
  TInfoRoutines.states[Ord(S_PIG_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_PIG_ATK2)].action.acp1 := @THexenMonsterActions.A_PigAttack;
  TInfoRoutines.states[Ord(S_PIG_DIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_PIG_DIE2)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_PIG_DIE3)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_PIG_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_PIG_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_CENTAUR_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_CENTAUR_LOOK2)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_CENTAUR_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CENTAUR_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CENTAUR_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CENTAUR_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_CENTAUR_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CENTAUR_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CENTAUR_ATK3)].action.acp1 := @THexenMonsterActions.A_CentaurAttack;
  TInfoRoutines.states[Ord(S_CENTAUR_MISSILE1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CENTAUR_MISSILE2)].action.acp1 := @THexenMonsterActions.A_CentaurAttack2;
  TInfoRoutines.states[Ord(S_CENTAUR_MISSILE3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CENTAUR_MISSILE4)].action.acp1 := @THexenMonsterActions.A_CentaurAttack2;
  TInfoRoutines.states[Ord(S_CENTAUR_PAIN1)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_CENTAUR_PAIN2)].action.acp1 := @THexenMonsterActions.A_SetReflective;
  TInfoRoutines.states[Ord(S_CENTAUR_PAIN3)].action.acp1 := @THexenMonsterActions.A_CentaurDefend;
  TInfoRoutines.states[Ord(S_CENTAUR_PAIN4)].action.acp1 := @THexenMonsterActions.A_CentaurDefend;
  TInfoRoutines.states[Ord(S_CENTAUR_PAIN5)].action.acp1 := @THexenMonsterActions.A_CentaurDefend;
  TInfoRoutines.states[Ord(S_CENTAUR_PAIN6)].action.acp1 := @THexenMonsterActions.A_UnSetReflective;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH8)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH_X2)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH_X3)].action.acp1 := @THexenMonsterActions.A_CentaurDropStuff;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH_X4)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CENTAUR_DEATH_X5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_CENTAUR_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_CENTAUR_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD1)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD2)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD3)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD4)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD5)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD6)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SHIELD_X2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD1)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD2)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD3)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD4)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD5)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD6)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD7)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_CENTAUR_SWORD_X2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMN_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_DEMN_LOOK2)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_DEMN_CHASE1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN_CHASE2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN_CHASE3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN_CHASE4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN_ATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN_ATK1_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN_ATK1_3)].action.acp1 := @THexenMonsterActions.A_DemonAttack1;
  TInfoRoutines.states[Ord(S_DEMN_ATK2_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN_ATK2_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN_ATK2_3)].action.acp1 := @THexenMonsterActions.A_DemonAttack2;
  TInfoRoutines.states[Ord(S_DEMN_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_DEMN_DEATH3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_DEMN_DEATH4)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_DEMN_DEATH5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMN_XDEATH2)].action.acp1 := @THexenMonsterActions.A_DemonDeath;
  TInfoRoutines.states[Ord(S_DEMN_XDEATH3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_DEMN_XDEATH4)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_DEMN_XDEATH5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMON_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_DEMON_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_DEMONCHUNK1_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMONCHUNK2_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMONCHUNK3_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMONCHUNK4_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMONCHUNK5_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMN2_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_DEMN2_LOOK2)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_DEMN2_CHASE1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN2_CHASE2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN2_CHASE3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN2_CHASE4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_DEMN2_ATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN2_ATK1_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN2_ATK1_3)].action.acp1 := @THexenMonsterActions.A_DemonAttack1;
  TInfoRoutines.states[Ord(S_DEMN2_ATK2_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN2_ATK2_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_DEMN2_ATK2_3)].action.acp1 := @THexenMonsterActions.A_DemonAttack2;
  TInfoRoutines.states[Ord(S_DEMN2_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_DEMN2_DEATH3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_DEMN2_DEATH4)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_DEMN2_DEATH5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMN2_XDEATH2)].action.acp1 := @THexenMonsterActions.A_Demon2Death;
  TInfoRoutines.states[Ord(S_DEMN2_XDEATH3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_DEMN2_XDEATH4)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_DEMN2_XDEATH5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMON2CHUNK1_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMON2CHUNK2_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMON2CHUNK3_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_DEMON2CHUNK4_2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_WRAITH_RAISE1)].action.acp1 := @THexenMonsterActions.A_WraithRaiseInit;
  TInfoRoutines.states[Ord(S_WRAITH_RAISE2)].action.acp1 := @THexenMonsterActions.A_WraithRaise;
  TInfoRoutines.states[Ord(S_WRAITH_RAISE3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_WRAITH_RAISE4)].action.acp1 := @THexenMonsterActions.A_WraithRaise;
  TInfoRoutines.states[Ord(S_WRAITH_RAISE5)].action.acp1 := @THexenMonsterActions.A_WraithRaise;
  TInfoRoutines.states[Ord(S_WRAITH_INIT2)].action.acp1 := @THexenMonsterActions.A_WraithInit;
  TInfoRoutines.states[Ord(S_WRAITH_LOOK1)].action.acp1 := @THexenMonsterActions.A_WraithLook;
  TInfoRoutines.states[Ord(S_WRAITH_LOOK2)].action.acp1 := @THexenMonsterActions.A_WraithLook;
  TInfoRoutines.states[Ord(S_WRAITH_CHASE1)].action.acp1 := @THexenMonsterActions.A_WraithChase;
  TInfoRoutines.states[Ord(S_WRAITH_CHASE2)].action.acp1 := @THexenMonsterActions.A_WraithChase;
  TInfoRoutines.states[Ord(S_WRAITH_CHASE3)].action.acp1 := @THexenMonsterActions.A_WraithChase;
  TInfoRoutines.states[Ord(S_WRAITH_CHASE4)].action.acp1 := @THexenMonsterActions.A_WraithChase;
  TInfoRoutines.states[Ord(S_WRAITH_ATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_WRAITH_ATK1_2)].action.acp1 := @THexenMonsterActions.A_WraithFX3;
  TInfoRoutines.states[Ord(S_WRAITH_ATK1_3)].action.acp1 := @THexenMonsterActions.A_WraithMelee;
  TInfoRoutines.states[Ord(S_WRAITH_ATK2_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_WRAITH_ATK2_3)].action.acp1 := @THexenMonsterActions.A_WraithMissile;
  TInfoRoutines.states[Ord(S_WRAITH_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_WRAITH_DEATH1_2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_WRAITH_DEATH1_5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_WRAITH_DEATH1_6)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_WRAITH_DEATH2_2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_WRAITH_DEATH2_5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_WRAITH_DEATH2_6)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_WRAITH_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_WRAITH_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_WRTHFX_MOVE2)].action.acp1 := @THexenMonsterActions.A_WraithFX2;
  TInfoRoutines.states[Ord(S_WRTHFX_BOOM2)].action.acp1 := @THexenMonsterActions.A_WraithFX2;
  TInfoRoutines.states[Ord(S_WRTHFX_BOOM4)].action.acp1 := @THexenMonsterActions.A_WraithFX2;
  TInfoRoutines.states[Ord(S_WRTHFX_BOOM5)].action.acp1 := @THexenMonsterActions.A_WraithFX2;
  TInfoRoutines.states[Ord(S_MNTR_SPAWN2)].action.acp1 := @THexenMonsterActions.A_MinotaurFade1;
  TInfoRoutines.states[Ord(S_MNTR_SPAWN3)].action.acp1 := @THexenMonsterActions.A_MinotaurFade2;
  TInfoRoutines.states[Ord(S_MNTR_LOOK1)].action.acp1 := @THexenMonsterActions.A_MinotaurLook;
  TInfoRoutines.states[Ord(S_MNTR_LOOK2)].action.acp1 := @THexenMonsterActions.A_MinotaurLook;
  TInfoRoutines.states[Ord(S_MNTR_WALK1)].action.acp1 := @THexenMonsterActions.A_MinotaurChase;
  TInfoRoutines.states[Ord(S_MNTR_WALK2)].action.acp1 := @THexenMonsterActions.A_MinotaurChase;
  TInfoRoutines.states[Ord(S_MNTR_WALK3)].action.acp1 := @THexenMonsterActions.A_MinotaurChase;
  TInfoRoutines.states[Ord(S_MNTR_WALK4)].action.acp1 := @THexenMonsterActions.A_MinotaurChase;
  TInfoRoutines.states[Ord(S_MNTR_ROAM1)].action.acp1 := @THexenMonsterActions.A_MinotaurRoam;
  TInfoRoutines.states[Ord(S_MNTR_ROAM2)].action.acp1 := @THexenMonsterActions.A_MinotaurRoam;
  TInfoRoutines.states[Ord(S_MNTR_ROAM3)].action.acp1 := @THexenMonsterActions.A_MinotaurRoam;
  TInfoRoutines.states[Ord(S_MNTR_ROAM4)].action.acp1 := @THexenMonsterActions.A_MinotaurRoam;
  TInfoRoutines.states[Ord(S_MNTR_ATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK1_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK1_3)].action.acp1 := @THexenMonsterActions.A_MinotaurAtk1;
  TInfoRoutines.states[Ord(S_MNTR_ATK2_1)].action.acp1 := @THexenMonsterActions.A_MinotaurDecide;
  TInfoRoutines.states[Ord(S_MNTR_ATK2_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK2_3)].action.acp1 := @THexenMonsterActions.A_MinotaurAtk2;
  TInfoRoutines.states[Ord(S_MNTR_ATK3_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK3_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MNTR_ATK3_3)].action.acp1 := @THexenMonsterActions.A_MinotaurAtk3;
  TInfoRoutines.states[Ord(S_MNTR_ATK4_1)].action.acp1 := @THexenMonsterActions.A_MinotaurCharge;
  TInfoRoutines.states[Ord(S_MNTR_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_MNTR_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MNTR_DIE3)].action.acp1 := @THexenMonsterActions.A_SmokePuffExit;
  TInfoRoutines.states[Ord(S_MNTR_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MNTR_DIE7)].action.acp1 := @THexenMonsterActions.A_MinotaurFade1;
  TInfoRoutines.states[Ord(S_MNTR_DIE8)].action.acp1 := @THexenMonsterActions.A_MinotaurFade0;
  TInfoRoutines.states[Ord(S_MNTRFX2_1)].action.acp1 := @THexenMonsterActions.A_MntrFloorFire;
  TInfoRoutines.states[Ord(S_MNTRFXI2_1)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SERPENT_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SERPENT_SWIM1)].action.acp1 := @THexenMonsterActions.A_SerpentChase;
  TInfoRoutines.states[Ord(S_SERPENT_SWIM2)].action.acp1 := @THexenMonsterActions.A_SerpentChase;
  TInfoRoutines.states[Ord(S_SERPENT_SWIM3)].action.acp1 := @THexenMonsterActions.A_SerpentHumpDecide;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP1)].action.acp1 := @THexenMonsterActions.A_SerpentUnHide;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP2)].action.acp1 := @THexenMonsterActions.A_SerpentRaiseHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP3)].action.acp1 := @THexenMonsterActions.A_SerpentRaiseHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP4)].action.acp1 := @THexenMonsterActions.A_SerpentRaiseHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP5)].action.acp1 := @THexenMonsterActions.A_SerpentRaiseHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP6)].action.acp1 := @THexenMonsterActions.A_SerpentRaiseHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP10)].action.acp1 := @THexenMonsterActions.A_SerpentLowerHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP11)].action.acp1 := @THexenMonsterActions.A_SerpentLowerHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP12)].action.acp1 := @THexenMonsterActions.A_SerpentLowerHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP13)].action.acp1 := @THexenMonsterActions.A_SerpentLowerHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP14)].action.acp1 := @THexenMonsterActions.A_SerpentLowerHump;
  TInfoRoutines.states[Ord(S_SERPENT_HUMP15)].action.acp1 := @THexenMonsterActions.A_SerpentHide;
  TInfoRoutines.states[Ord(S_SERPENT_SURFACE1)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_SERPENT_SURFACE2)].action.acp1 := @THexenMonsterActions.A_SerpentBirthScream;
  TInfoRoutines.states[Ord(S_SERPENT_SURFACE3)].action.acp1 := @THexenActions.A_SetShootable;
  TInfoRoutines.states[Ord(S_SERPENT_SURFACE5)].action.acp1 := @THexenMonsterActions.A_SerpentCheckForAttack;
  TInfoRoutines.states[Ord(S_SERPENT_DIVE4)].action.acp1 := @THexenActions.A_UnSetShootable;
  TInfoRoutines.states[Ord(S_SERPENT_DIVE5)].action.acp1 := @THexenMonsterActions.A_SerpentDiveSound;
  TInfoRoutines.states[Ord(S_SERPENT_DIVE10)].action.acp1 := @THexenMonsterActions.A_SerpentHide;
  TInfoRoutines.states[Ord(S_SERPENT_WALK1)].action.acp1 := @THexenMonsterActions.A_SerpentWalk;
  TInfoRoutines.states[Ord(S_SERPENT_WALK2)].action.acp1 := @THexenMonsterActions.A_SerpentWalk;
  TInfoRoutines.states[Ord(S_SERPENT_WALK3)].action.acp1 := @THexenMonsterActions.A_SerpentWalk;
  TInfoRoutines.states[Ord(S_SERPENT_WALK4)].action.acp1 := @THexenMonsterActions.A_SerpentCheckForAttack;
  TInfoRoutines.states[Ord(S_SERPENT_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_SERPENT_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SERPENT_ATK2)].action.acp1 := @THexenMonsterActions.A_SerpentChooseAttack;
  TInfoRoutines.states[Ord(S_SERPENT_MELEE1)].action.acp1 := @THexenMonsterActions.A_SerpentMeleeAttack;
  TInfoRoutines.states[Ord(S_SERPENT_MISSILE1)].action.acp1 := @THexenMonsterActions.A_SerpentMissileAttack;
  TInfoRoutines.states[Ord(S_SERPENT_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_SERPENT_DIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_SERPENT_XDIE2)].action.acp1 := @THexenMonsterActions.A_SerpentHeadPop;
  TInfoRoutines.states[Ord(S_SERPENT_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_SERPENT_XDIE8)].action.acp1 := @THexenMonsterActions.A_SerpentSpawnGibs;
  TInfoRoutines.states[Ord(S_SERPENT_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_SERPENT_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_SERPENT_FX1)].action.acp1 := @THexenActions.A_ContMobjSound;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD1)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD2)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD3)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD4)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD5)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD6)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD7)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_HEAD8)].action.acp1 := @THexenMonsterActions.A_SerpentHeadCheck;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_2)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_3)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_4)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_5)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_6)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_7)].action.acp1 := @THexenMonsterActions.A_DelayGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_8)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_9)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_10)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_11)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB1_12)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_2)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_3)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_4)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_5)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_6)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_7)].action.acp1 := @THexenMonsterActions.A_DelayGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_8)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_9)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_10)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_11)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB2_12)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_2)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_3)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_4)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_5)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_6)].action.acp1 := @THexenMonsterActions.A_FloatGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_7)].action.acp1 := @THexenMonsterActions.A_DelayGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_8)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_9)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_10)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_11)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_SERPENT_GIB3_12)].action.acp1 := @THexenMonsterActions.A_SinkGib;
  TInfoRoutines.states[Ord(S_BISHOP_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_BISHOP_DECIDE)].action.acp1 := @THexenMonsterActions.A_BishopDecide;
  TInfoRoutines.states[Ord(S_BISHOP_BLUR1)].action.acp1 := @THexenMonsterActions.A_BishopDoBlur;
  TInfoRoutines.states[Ord(S_BISHOP_BLUR2)].action.acp1 := @THexenMonsterActions.A_BishopSpawnBlur;
  TInfoRoutines.states[Ord(S_BISHOP_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BISHOP_WALK2)].action.acp1 := @THexenMonsterActions.A_BishopChase;
  TInfoRoutines.states[Ord(S_BISHOP_WALK4)].action.acp1 := @THexenMonsterActions.A_BishopChase;
  TInfoRoutines.states[Ord(S_BISHOP_WALK5)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_BISHOP_WALK6)].action.acp1 := @THexenMonsterActions.A_BishopChase;
  TInfoRoutines.states[Ord(S_BISHOP_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_BISHOP_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_BISHOP_ATK3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_BISHOP_ATK4)].action.acp1 := @THexenMonsterActions.A_BishopAttack;
  TInfoRoutines.states[Ord(S_BISHOP_ATK5)].action.acp1 := @THexenMonsterActions.A_BishopAttack2;
  TInfoRoutines.states[Ord(S_BISHOP_PAIN1)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_BISHOP_PAIN2)].action.acp1 := @THexenMonsterActions.A_BishopPainBlur;
  TInfoRoutines.states[Ord(S_BISHOP_PAIN3)].action.acp1 := @THexenMonsterActions.A_BishopPainBlur;
  TInfoRoutines.states[Ord(S_BISHOP_PAIN4)].action.acp1 := @THexenMonsterActions.A_BishopPainBlur;
  TInfoRoutines.states[Ord(S_BISHOP_DEATH2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_BISHOP_DEATH3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_BISHOP_DEATH4)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_BISHOP_DEATH8)].action.acp1 := @THexenMonsterActions.A_BishopPuff;
  TInfoRoutines.states[Ord(S_BISHOP_DEATH9)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_BISHOP_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_BISHOP_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_BISHOPBLUR2)].action.acp1 := @THexenActions.A_SetAltShadow;
  TInfoRoutines.states[Ord(S_BISHFX1_1)].action.acp1 := @THexenMonsterActions.A_BishopMissileWeave;
  TInfoRoutines.states[Ord(S_BISHFX1_2)].action.acp1 := @THexenMonsterActions.A_BishopMissileWeave;
  TInfoRoutines.states[Ord(S_BISHFX1_3)].action.acp1 := @THexenMonsterActions.A_BishopMissileWeave;
  TInfoRoutines.states[Ord(S_BISHFX1_4)].action.acp1 := @THexenMonsterActions.A_BishopMissileWeave;
  TInfoRoutines.states[Ord(S_BISHFX1_5)].action.acp1 := @THexenMonsterActions.A_BishopMissileSeek;
  TInfoRoutines.states[Ord(S_DRAGON_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_DRAGON_INIT3)].action.acp1 := @THexenMonsterActions.A_DragonInitFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK1)].action.acp1 := @THexenMonsterActions.A_DragonFlap;
  TInfoRoutines.states[Ord(S_DRAGON_WALK2)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK3)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK4)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK5)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK6)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK7)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK8)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK9)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK10)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK11)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_WALK12)].action.acp1 := @THexenMonsterActions.A_DragonFlight;
  TInfoRoutines.states[Ord(S_DRAGON_ATK1)].action.acp1 := @THexenMonsterActions.A_DragonAttack;
  TInfoRoutines.states[Ord(S_DRAGON_PAIN1)].action.acp1 := @THexenMonsterActions.A_DragonPain;
  TInfoRoutines.states[Ord(S_DRAGON_DEATH1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_DRAGON_DEATH2)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_DRAGON_DEATH4)].action.acp1 := @THexenMonsterActions.A_DragonCheckCrash;
  TInfoRoutines.states[Ord(S_DRAGON_FX1_X4)].action.acp1 := @THexenMonsterActions.A_DragonFX2;
  TInfoRoutines.states[Ord(S_DRAGON_FX2_2)].action.acp1 := @THexenActions.A_UnHideThing;
  TInfoRoutines.states[Ord(S_DRAGON_FX2_3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_DRAGON_FX2_5)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SND_WIND2)].action.acp1 := @THexenActions.A_ESound;
  TInfoRoutines.states[Ord(S_SND_WATERFALL)].action.acp1 := @THexenActions.A_ESound;
  TInfoRoutines.states[Ord(S_ETTIN_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_ETTIN_LOOK2)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_ETTIN_CHASE1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ETTIN_CHASE2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ETTIN_CHASE3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ETTIN_CHASE4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ETTIN_PAIN1)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_ETTIN_ATK1_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_ETTIN_ATK1_2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_ETTIN_ATK1_3)].action.acp1 := @THexenMonsterActions.A_EttinAttack;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH1_3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH1_4)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH1_5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH2_2)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH2_3)].action.acp1 := @THexenMonsterActions.A_DropMace;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH2_4)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_ETTIN_DEATH2_5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_ETTIN_ICE1)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_ETTIN_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_ETTIN_MACE1)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_ETTIN_MACE2)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_ETTIN_MACE3)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_ETTIN_MACE4)].action.acp1 := @TCommonSearchActions.A_CheckFloor;
  TInfoRoutines.states[Ord(S_ETTIN_MACE6)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_FIRED_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_FIRED_LOOK2)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_FIRED_LOOK3)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_FIRED_LOOK9)].action.acp1 := @THexenMonsterActions.A_FiredRocks;
  TInfoRoutines.states[Ord(S_FIRED_LOOKB)].action.acp1 := @TExtraRoutines.A_UnSetInvulnerable;
  TInfoRoutines.states[Ord(S_FIRED_WALK1)].action.acp1 := @THexenMonsterActions.A_FiredChase;
  TInfoRoutines.states[Ord(S_FIRED_WALK2)].action.acp1 := @THexenMonsterActions.A_FiredChase;
  TInfoRoutines.states[Ord(S_FIRED_WALK3)].action.acp1 := @THexenMonsterActions.A_FiredChase;
  TInfoRoutines.states[Ord(S_FIRED_PAIN1)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_FIRED_ATTACK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_FIRED_ATTACK2)].action.acp1 := @THexenMonsterActions.A_FiredAttack;
  TInfoRoutines.states[Ord(S_FIRED_ATTACK3)].action.acp1 := @THexenMonsterActions.A_FiredAttack;
  TInfoRoutines.states[Ord(S_FIRED_ATTACK4)].action.acp1 := @THexenMonsterActions.A_FiredAttack;
  TInfoRoutines.states[Ord(S_FIRED_DEATH1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_FIRED_DEATH2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FIRED_DEATH3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_FIRED_XDEATH1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_FIRED_XDEATH2)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_FIRED_XDEATH3)].action.acp1 := @THexenMonsterActions.A_FiredSplotch;
  TInfoRoutines.states[Ord(S_FIRED_ICE1)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_FIRED_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_FIRED_CORPSE2)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_FIRED_CORPSE5)].action.acp1 := @THexenMonsterActions.A_QueueCorpse;
  TInfoRoutines.states[Ord(S_FIRED_RDEAD1_1)].action.acp1 := @THexenMonsterActions.A_SmBounce;
  TInfoRoutines.states[Ord(S_FIRED_RDEAD2_1)].action.acp1 := @THexenMonsterActions.A_SmBounce;
  TInfoRoutines.states[Ord(S_FIRED_RDEAD3_1)].action.acp1 := @THexenMonsterActions.A_SmBounce;
  TInfoRoutines.states[Ord(S_FIRED_RDEAD4_1)].action.acp1 := @THexenMonsterActions.A_SmBounce;
  TInfoRoutines.states[Ord(S_FIRED_RDEAD5_1)].action.acp1 := @THexenMonsterActions.A_SmBounce;
  TInfoRoutines.states[Ord(S_ICEGUY_LOOK)].action.acp1 := @THexenMonsterActions.A_IceGuyLook;
  TInfoRoutines.states[Ord(S_ICEGUY_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ICEGUY_WALK2)].action.acp1 := @THexenMonsterActions.A_IceGuyChase;
  TInfoRoutines.states[Ord(S_ICEGUY_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ICEGUY_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_ICEGUY_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_ICEGUY_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_ICEGUY_ATK3)].action.acp1 := @THexenMonsterActions.A_IceGuyAttack;
  TInfoRoutines.states[Ord(S_ICEGUY_ATK4)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_ICEGUY_PAIN1)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_ICEGUY_DEATH)].action.acp1 := @THexenMonsterActions.A_IceGuyDie;
  TInfoRoutines.states[Ord(S_ICEGUY_FX1)].action.acp1 := @THexenMonsterActions.A_IceGuyMissilePuff;
  TInfoRoutines.states[Ord(S_ICEGUY_FX2)].action.acp1 := @THexenMonsterActions.A_IceGuyMissilePuff;
  TInfoRoutines.states[Ord(S_ICEGUY_FX3)].action.acp1 := @THexenMonsterActions.A_IceGuyMissilePuff;
  TInfoRoutines.states[Ord(S_ICEGUY_FX_X2)].action.acp1 := @THexenMonsterActions.A_IceGuyMissileExplode;
  TInfoRoutines.states[Ord(S_FIGHTER2)].action.acp1 := @THexenMonsterActions.A_ClassBossHealth;
  TInfoRoutines.states[Ord(S_FIGHTERLOOK)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_FIGHTER_RUN1)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_FIGHTER_RUN2)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_FIGHTER_RUN3)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_FIGHTER_RUN4)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_FIGHTER_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_FIGHTER_ATK2)].action.acp1 := @THexenMonsterActions.A_FighterAttack;
  TInfoRoutines.states[Ord(S_FIGHTER_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_FIGHTER_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FIGHTER_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_FIGHTER_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_FIGHTER_XDIE2)].action.acp1 := @THexenMonsterActions.A_SkullPop;
  TInfoRoutines.states[Ord(S_FIGHTER_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_FIGHTER_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_FIGHTER_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_CLERIC2)].action.acp1 := @THexenMonsterActions.A_ClassBossHealth;
  TInfoRoutines.states[Ord(S_CLERICLOOK)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_CLERIC_RUN1)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_CLERIC_RUN2)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_CLERIC_RUN3)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_CLERIC_RUN4)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_CLERIC_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CLERIC_ATK2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_CLERIC_ATK3)].action.acp1 := @THexenMonsterActions.A_ClericAttack;
  TInfoRoutines.states[Ord(S_CLERIC_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_CLERIC_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CLERIC_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_CLERIC_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_CLERIC_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_CLERIC_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_CLERIC_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_MAGE2)].action.acp1 := @THexenMonsterActions.A_ClassBossHealth;
  TInfoRoutines.states[Ord(S_MAGELOOK)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_MAGE_RUN1)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_MAGE_RUN2)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_MAGE_RUN3)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_MAGE_RUN4)].action.acp1 := @THexenMonsterActions.A_FastChase;
  TInfoRoutines.states[Ord(S_MAGE_ATK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_MAGE_ATK2)].action.acp1 := @THexenMonsterActions.A_MageAttack;
  TInfoRoutines.states[Ord(S_MAGE_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_MAGE_DIE2)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MAGE_DIE5)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MAGE_XDIE1)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_MAGE_XDIE3)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_MAGE_ICE)].action.acp1 := @THexenMonsterActions.A_FreezeDeath;
  TInfoRoutines.states[Ord(S_MAGE_ICE2)].action.acp1 := @THexenMonsterActions.A_FreezeDeathChunks;
  TInfoRoutines.states[Ord(S_SORC_SPAWN2)].action.acp1 := @THexenMonsterActions.A_SorcSpinBalls;
  TInfoRoutines.states[Ord(S_SORC_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_SORC_WALK1)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SORC_WALK2)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SORC_WALK3)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SORC_WALK4)].action.acp1 := @TMonsterBaseActions.A_Chase;
  TInfoRoutines.states[Ord(S_SORC_PAIN2)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_SORC_ATK2_1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SORC_ATK2_2)].action.acp1 := @THexenMonsterActions.A_SpeedBalls;
  TInfoRoutines.states[Ord(S_SORC_ATK2_3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SORC_ATTACK2)].action.acp1 := @THexenMonsterActions.A_SpawnFizzle;
  TInfoRoutines.states[Ord(S_SORC_ATTACK3)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SORC_ATTACK5)].action.acp1 := @THexenMonsterActions.A_SorcBossAttack;
  TInfoRoutines.states[Ord(S_SORC_DIE2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_SORC_DIE3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_SORC_DIED)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_SORCBALL1_1)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_2)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_3)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_4)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_5)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_6)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_7)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_8)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_9)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_0)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_A)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_B)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_C)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_D)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_E)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_F)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL1_D1)].action.acp1 := @THexenMonsterActions.A_SorcBallPop;
  TInfoRoutines.states[Ord(S_SORCBALL1_D2)].action.acp1 := @THexenMonsterActions.A_BounceCheck;
  TInfoRoutines.states[Ord(S_SORCBALL1_D5)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SORCBALL2_1)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_2)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_3)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_4)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_5)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_6)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_7)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_8)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_9)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_0)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_A)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_B)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_C)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_D)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_E)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_F)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL2_D1)].action.acp1 := @THexenMonsterActions.A_SorcBallPop;
  TInfoRoutines.states[Ord(S_SORCBALL2_D2)].action.acp1 := @THexenMonsterActions.A_BounceCheck;
  TInfoRoutines.states[Ord(S_SORCBALL2_D5)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SORCBALL3_1)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_2)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_3)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_4)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_5)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_6)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_7)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_8)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_9)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_0)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_A)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_B)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_C)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_D)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_E)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_F)].action.acp1 := @THexenMonsterActions.A_SorcBallOrbit;
  TInfoRoutines.states[Ord(S_SORCBALL3_D1)].action.acp1 := @THexenMonsterActions.A_SorcBallPop;
  TInfoRoutines.states[Ord(S_SORCBALL3_D2)].action.acp1 := @THexenMonsterActions.A_BounceCheck;
  TInfoRoutines.states[Ord(S_SORCBALL3_D5)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SORCFX1_2)].action.acp1 := @THexenMonsterActions.A_SorcFX1Seek;
  TInfoRoutines.states[Ord(S_SORCFX1_3)].action.acp1 := @THexenMonsterActions.A_SorcFX1Seek;
  TInfoRoutines.states[Ord(S_SORCFX1_4)].action.acp1 := @THexenMonsterActions.A_SorcFX1Seek;
  TInfoRoutines.states[Ord(S_SORCFX1_D1)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_SORCFX2_SPLIT1)].action.acp1 := @THexenMonsterActions.A_SorcFX2Split;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT1)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT2)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT3)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT4)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT5)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT6)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT7)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT8)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT9)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBIT0)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBITA)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBITB)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBITC)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBITD)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBITE)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_SORCFX2_ORBITF)].action.acp1 := @THexenMonsterActions.A_SorcFX2Orbit;
  TInfoRoutines.states[Ord(S_BISHMORPHA)].action.acp1 := @THexenMonsterActions.A_SorcererBishopEntry;
  TInfoRoutines.states[Ord(S_BISHMORPHJ)].action.acp1 := @THexenMonsterActions.A_SpawnBishop;
  TInfoRoutines.states[Ord(S_SORCFX4_1)].action.acp1 := @THexenMonsterActions.A_SorcFX4Check;
  TInfoRoutines.states[Ord(S_SORCFX4_2)].action.acp1 := @THexenMonsterActions.A_SorcFX4Check;
  TInfoRoutines.states[Ord(S_SORCFX4_3)].action.acp1 := @THexenMonsterActions.A_SorcFX4Check;
  TInfoRoutines.states[Ord(S_SORCFX4_D2)].action.acp1 := @THexenMonsterActions.A_Explode;
  TInfoRoutines.states[Ord(S_KORAX_LOOK1)].action.acp1 := @THexenMonsterActions.A_Look;
  TInfoRoutines.states[Ord(S_KORAX_CHASE1)].action.acp1 := @THexenMonsterActions.A_KoraxStep2;
  TInfoRoutines.states[Ord(S_KORAX_CHASE2)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASE3)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASE4)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASE5)].action.acp1 := @THexenMonsterActions.A_KoraxStep;
  TInfoRoutines.states[Ord(S_KORAX_CHASE6)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASE7)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASE8)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASE9)].action.acp1 := @THexenMonsterActions.A_KoraxStep2;
  TInfoRoutines.states[Ord(S_KORAX_CHASE0)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASEA)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASEB)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASEC)].action.acp1 := @THexenMonsterActions.A_KoraxStep;
  TInfoRoutines.states[Ord(S_KORAX_CHASED)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASEE)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_CHASEF)].action.acp1 := @THexenMonsterActions.A_KoraxChase;
  TInfoRoutines.states[Ord(S_KORAX_PAIN1)].action.acp1 := @THexenMonsterActions.A_Pain;
  TInfoRoutines.states[Ord(S_KORAX_ATTACK1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KORAX_ATTACK2)].action.acp1 := @THexenMonsterActions.A_KoraxDecide;
  TInfoRoutines.states[Ord(S_KORAX_MISSILE1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KORAX_MISSILE2)].action.acp1 := @THexenMonsterActions.A_KoraxMissile;
  TInfoRoutines.states[Ord(S_KORAX_COMMAND1)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KORAX_COMMAND2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KORAX_COMMAND3)].action.acp1 := @THexenMonsterActions.A_KoraxCommand;
  TInfoRoutines.states[Ord(S_KORAX_DEATH2)].action.acp1 := @TEnemyBaseRoutines.A_FaceTarget;
  TInfoRoutines.states[Ord(S_KORAX_DEATH3)].action.acp1 := @TMonsterBaseActions.A_Scream;
  TInfoRoutines.states[Ord(S_KORAX_DEATH0)].action.acp1 := @THexenMonsterActions.A_KoraxBonePop;
  TInfoRoutines.states[Ord(S_KORAX_DEATHA)].action.acp1 := @TExtraRoutines.A_NoBlocking;
  TInfoRoutines.states[Ord(S_KSPIRIT_ROAM1)].action.acp1 := @THexenMonsterActions.A_KSpiritRoam;
  TInfoRoutines.states[Ord(S_KSPIRIT_ROAM2)].action.acp1 := @THexenMonsterActions.A_KSpiritRoam;
  TInfoRoutines.states[Ord(S_KBOLT2)].action.acp1 := @THexenMonsterActions.A_KBoltRaise;
  TInfoRoutines.states[Ord(S_KBOLT3)].action.acp1 := @THexenMonsterActions.A_KBolt;
  TInfoRoutines.states[Ord(S_KBOLT4)].action.acp1 := @THexenMonsterActions.A_KBolt;
  TInfoRoutines.states[Ord(S_KBOLT5)].action.acp1 := @THexenMonsterActions.A_KBolt;
  TInfoRoutines.states[Ord(S_KBOLT6)].action.acp1 := @THexenMonsterActions.A_KBolt;
  TInfoRoutines.states[Ord(S_KBOLT7)].action.acp1 := @THexenMonsterActions.A_KBolt;
  TInfoRoutines.states[Ord(S_SPAWNBATS2)].action.acp1 := @THexenActions.A_BatSpawnInit;
  TInfoRoutines.states[Ord(S_SPAWNBATS3)].action.acp1 := @THexenActions.A_BatSpawn;
  TInfoRoutines.states[Ord(S_BAT1)].action.acp1 := @THexenActions.A_BatMove;
  TInfoRoutines.states[Ord(S_BAT2)].action.acp1 := @THexenActions.A_BatMove;
  TInfoRoutines.states[Ord(S_BAT3)].action.acp1 := @THexenActions.A_BatMove;

  TInfoExportRoutines.Info_InitExportCommands;
end;

initialization
  // The sounds and the songs of the game come from the generated unit (issue #272, slice 7): copied here, before
  // any code of the game, as the typed constants that sounddata had before
  TSoundDataState.LoadTables(DG_sfx, DG_music);

end.
