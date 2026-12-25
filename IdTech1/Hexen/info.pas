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
  i_system,
  deh_base,
  deh_main,
  p_gender,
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
  LAction: integer;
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

  // The actions of the states are names in the generated unit (issue #272, slice 6): the registry of the actions
  // gives their handlers, so it gets the actions now if DEH_Init has not given them yet (same numbers)
  TDehMainRoutines.DEH_RegisterActions;
  for LIndex := 0 to DG_NUMSTATEACTIONS - 1 do
  begin
    LAction := TDehBaseRoutines.DEH_FindActionByName(DG_stateactions[LIndex].Name);
    if LAction < 0 then
      I_Error('Info_Init(): the action "%s" of the state %d is not registered',
        [DG_stateactions[LIndex].Name, DG_stateactions[LIndex].State]);
    TInfoRoutines.states[DG_stateactions[LIndex].State].action.acp1 := TDehBaseRoutines.DEH_ActionProc(LAction);
  end;

  TInfoExportRoutines.Info_InitExportCommands;
end;

initialization
  // The sounds and the songs of the game come from the generated unit (issue #272, slice 7): copied here, before
  // any code of the game, as the typed constants that sounddata had before
  TSoundDataState.LoadTables(DG_sfx, DG_music);

end.
