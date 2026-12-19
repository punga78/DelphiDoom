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

unit sv_save;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Platform.Intf,
  d_delphi,
  d_think,
  p_acs,
  p_mobj_h,
  p_spec_h,
  psi_globals,
  r_defs,
  w_wad;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface. The callers name the class: no delegate is left (issue #273).
  /// </summary>
  THexenSaveRoutines = class sealed
  public
    const
      // Typed constants the unit writes (DeHackEd): the same data as the old variables with a value (issue #277)
      SAVEGAMENAME: string = '%s\hex%d00.hxs';
      SAVEGAMEMAP: string = '%s\hex%d%s.hxs';
      SAVEGAMENAMEDD: string = '%s\hexdd%d00.hxs';
      SAVEGAMEMAPDD: string = '%s\hexdd%d%s.hxs';
      SAVEPATH: string = 'HEXNDATA';
  strict private type
    // stile-ok: S06 historic record name
    ssthinker_t = record
      thinker: thinker_t;
      sector: Psector_t;
    end;
    Pssthinker_t = ^ssthinker_t;
  strict private
    class function SV_Files: IEngineFiles; static;
    class function _SAVEGAMENAME: string; static;
    class function _SAVEGAMEMAP: string; static;
    class function _SAVEGLOBALSNAME: string; static;
    class function GET_BYTE: byte; overload; static;
    class function GET_BYTE(AB: PByte): byte; overload; static;
    class function GET_BOOLEAN: boolean; static;
    class function GET_WORD: word; static;
    class function GET_LONG: integer; static;
    class function GET_LONGWORD: Cardinal; static;
    class function GET_STRING: string; static;
    class function GET_CHAR8T: char8_t; static;
    class function GET_FLOAT: float; static;
    class procedure StreamOutBuffer(ABuffer: pointer; ASize: integer); static;
    class procedure StreamOutRecord(const ATyp: pointer; const ARec: pointer); static;
    class procedure StreamOutByte(AVal: byte); static;
    class procedure StreamOutBoolean(AVal: boolean); static;
    class procedure StreamOutWord(AVal: word); static;
    class procedure StreamOutLong(AVal: integer); static;
    class procedure StreamOutString(const AText: string); static;
    class procedure StreamOutChar8t(const AText: char8_t); static;
    class function GetMobjNum(AMobj: Pmobj_t): integer; static;
    class procedure SetMobjPtr(AArchiveNum: PNativeInt); static;
    class procedure RestoreMobj(AMobj: Pmobj_t); static;
    class procedure MangleSSThinker(ASst: Pssthinker_t); static;
    class procedure RestoreSSThinker(ASst: Pssthinker_t); static;
    class procedure RestoreSSThinkerNoSD(ASst: Pssthinker_t); static;
    class procedure MangleScript(AScript: Pacs_t); static;
    class procedure RestoreScript(AScript: Pacs_t); static;
    class procedure RestorePlatRaise(APlat: Pplat_t); static;
    class procedure RestoreMoveCeiling(ACeiling: Pceiling_t); static;
    class procedure OpenStreamOut(const AFileName: string); static;
    class procedure CloseStreamOut; static;
    class procedure ArchivePlayers; static;
    class procedure AssertSegment(ASegType: integer); static;
    class procedure UnarchivePlayers; static;
    class procedure ArchiveWorld; static;
    class procedure UnarchiveWorld206; static;
    class procedure UnarchiveWorld; static;
    class procedure SetMobjArchiveNums; static;
    class procedure MangleMobj(AMobj: Pmobj_t); static;
    class procedure ArchiveMobjs; static;
    class procedure UnarchiveMobjs; static;
    class procedure ArchiveThinkers; static;
    class procedure UnarchiveThinkers; static;
    class procedure SV_ArchiveGlobalVariables(const AVars: TGlobalVariablesList); static;
    class procedure SV_UnArchiveGlobalVariables(const AVars: TGlobalVariablesList); static;
    class procedure SV_ArchivePSMapScript; static;
    class procedure SV_UnArchivePSMapScript; static;
    class procedure SV_ArchiveOverlay; static;
    class procedure SV_UnArchiveOverlay; static;
    class procedure ArchiveScripts; static;
    class procedure UnarchiveScripts; static;
    class procedure ArchiveMisc; static;
    class procedure UnarchiveMisc; static;
    class procedure RemoveAllThinkers; static;
    class procedure ArchiveSounds; static;
    class procedure UnarchiveSounds; static;
    class procedure ArchivePolyobjs; static;
    class procedure UnarchivePolyobjs; static;
    class procedure ClearSaveSlot(ASlot: integer); static;
    class procedure CopySaveSlot(ASourceSlot: integer; ADestSlot: integer); static;
    class procedure SV_SaveMap(ASavePlayers: boolean); static;
    class procedure SV_LoadMap; static;
  public
    /// <summary>Fills the table of the thinkers that a saved game keeps.</summary>
    class procedure SV_Init; static;
    /// <summary>Empties the base slot of the hub.</summary>
    class procedure SV_InitBaseSlot; static;
    /// <summary>Deletes the files of the reborn slot.</summary>
    class procedure SV_ClearRebornSlot; static;
    /// <summary>Tells whether the reborn slot holds a saved game.</summary>
    class function SV_RebornSlotAvailable: boolean; static;
    /// <summary>Saves the map being left and loads or enters the destination map of the hub.</summary>
    class procedure SV_MapTeleport(AMap: integer; APosition: integer); static;
    /// <summary>Loads the saved game of a slot.</summary>
    class procedure SV_LoadGame(ASlot: integer); static;
    /// <summary>The number of the reborn slot.</summary>
    class function SV_GetRebornSlot: integer; static;
    /// <summary>Writes the picture of the saved game.</summary>
    class procedure P_ArchiveScreenShot; static;
    /// <summary>Skips the picture of the saved game in the save buffer.</summary>
    class procedure P_UnArchiveScreenShot; static;
    /// <summary>The file name of the saved game of a slot.</summary>
    class function SV_GetSaveGameName(const ASlot: integer): string; static;
    /// <summary>The description stored in the saved game of a slot.</summary>
    class function SV_GetSaveGameDescription(const ASlot: integer): string; static;
    /// <summary>Copies the base slot to the reborn slot.</summary>
    class procedure SV_UpdateRebornSlot; static;
    /// <summary>Saves the game in a slot.</summary>
    class procedure SV_SaveGame(ASlot: integer; const ADescription: string); static;
    /// <summary>Sets the file services used by the saved games (composition root).</summary>
    class procedure SV_ConfigureFiles(const AFiles: IEngineFiles); static;
    /// <summary>Declares the records that a saved game keeps whole, with their layout on disk.</summary>
    class procedure P_DeclareSaveRecords; static;
  end;

implementation

uses
  DelphiDoom.Serializer.Intf,
  DelphiDoom.Serializer.DiskLayouts.Intf,
  p_serializer,
  d_ticcmd,
  d_player,
  d_main,
  g_game,
  m_fixed,
  mn_screenshot,
  info_h,
  info,
  i_system,
  i_tmp,
  tables,
  m_argv,
  a_action,
  p_3dfloors,
  p_local,
  p_playertrace,
  udmf_floor,
  p_mapinfo,
  p_setup,
  DelphiDoom.Acs.Machine.Types,
  p_maputl,
  udmf_plats,
  udmf_ceilng,
  udmf_lights,
  udmf_doors,
  p_pspr_h,
  DelphiDoom.Engine.World.InterRules,
  p_tick,
  p_mobj,
  p_mobjlist,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  p_params,
  p_levelinfo,
  po_man,
  ps_main,
  psi_overlay,
  r_main,
  r_translations,
  s_sndseq,
  sb_bar,
  sv_hexen,
  doomdef,
  r_data,
  z_zone;

type
  /// <summary>Data of the unit only (issue #277): the files given by the composition root and the names of the globals</summary>
  THexenSaveLocalData = class sealed
  public
    class var
      // given by the composition root
      sv_files_ref: IEngineFiles;
    const
      SAVEGLOBALSNAME: string = '%s\HEX%d00.HXW';
      SAVEGLOBALSNAMEDD: string = '%s\HEXDD%d00.HXW';
  end;

const
  MAX_TARGET_PLAYERS = 4096;
  MOBJ_NULL = -1;
  MOBJ_XX_PLAYER = -2;
  MAX_MAPS = 99;
  BASE_SLOT = 8;
  REBORN_SLOT = 9;
  REBORN_DESCRIPTION = 'TEMP GAME';
  MAX_THINKER_SIZE = 512;

const
  ASEG_GAME_HEADER = 101;
  ASEG_MAP_HEADER = 102;
  ASEG_WORLD = 103;
  ASEG_POLYOBJS = 104;
  ASEG_MOBJS = 105;
  ASEG_THINKERS = 106;
  ASEG_SCRIPTS = 107;
  ASEG_PLAYERS = 108;
  ASEG_SOUNDS = 109;
  ASEG_MISC = 110;
  ASEG_END = 111;

type
  thinkClass_t = (
    TC_NULL,
    TC_MOVE_CEILING,
    TC_VERTICAL_DOOR,
    TC_MOVE_FLOOR,
    TC_PLAT_RAISE,
    TC_INTERPRET_ACS,
    TC_FLOOR_WAGGLE,
    TC_LIGHT,
    TC_PHASE,
    TC_BUILD_PILLAR,
    TC_ROTATE_POLY,
    TC_MOVE_POLY,
    TC_POLY_DOOR
  );

type
  PArchieveFunc = procedure(p: pointer);

type
  // stile-ok: S06 historic record name
  thinkInfo_t = record
    tClass: thinkClass_t;
    thinkerFunc: think_t;
    mangleFunc: PArchieveFunc;
    restoreFunc: PArchieveFunc;
    size: integer;
    typ: pointer; // TypeInfo of the record: its layout in a saved game (P_ConfigureSaveRecords)
  end;
  PthinkInfo_t = ^thinkInfo_t;

type
  TargetPlayerAddrs_t = array[0..$FFFF] of PNativeInt;
  PTargetPlayerAddrs_t = ^TargetPlayerAddrs_t;

const
  SVNUMTHINKINFO = 13;

//==============================================================================
//
// P_DeclareSaveRecords
//
// The records that a saved game keeps whole. On disk they have the layout of the
// 32 bit program (a pointer is 4 bytes): see P_ConfigureSaveRecords. A field whose
// type has no name and holds pointers, or comes before a pointer, is described here.
//
//==============================================================================
class procedure THexenSaveRoutines.P_DeclareSaveRecords;
var
  LRecs: IDiskLayouts;
begin
  LRecs := TSerializer.P_SaveRecords;
  LRecs.DescribeArray(TypeInfo(acs_t), 'vars', TypeInfo(integer), Length(Pacs_t(nil).vars));
  LRecs.DescribeArray(TypeInfo(player_t), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t141), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t142), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t205), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t206), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(mobj_t), 'translationname', TypeInfo(byte), 9);

  LRecs.Declare(TypeInfo(acs_t));
  LRecs.Declare(TypeInfo(ceiling_t));
  LRecs.Declare(TypeInfo(floormove_t));
  LRecs.Declare(TypeInfo(floorWaggle_t));
  LRecs.Declare(TypeInfo(light_t));
  LRecs.Declare(TypeInfo(mobj_t));
  LRecs.Declare(TypeInfo(mobj_t140));
  LRecs.Declare(TypeInfo(mobj_t141));
  LRecs.Declare(TypeInfo(mobj_t204));
  LRecs.Declare(TypeInfo(mobj_t205));
  LRecs.Declare(TypeInfo(mobj_t206));
  LRecs.Declare(TypeInfo(mobjcustomparam_t));
  LRecs.Declare(TypeInfo(phase_t));
  LRecs.Declare(TypeInfo(pillar_t));
  LRecs.Declare(TypeInfo(plat_t));
  LRecs.Declare(TypeInfo(player_t));
  LRecs.Declare(TypeInfo(player_t141));
  LRecs.Declare(TypeInfo(player_t142));
  LRecs.Declare(TypeInfo(player_t205));
  LRecs.Declare(TypeInfo(player_t206));
  LRecs.Declare(TypeInfo(playertracehistory_t));
  LRecs.Declare(TypeInfo(polydoor_t));
  LRecs.Declare(TypeInfo(polyevent_t));
  LRecs.Declare(TypeInfo(vldoor_t));
end;

//==============================================================================
//
// SV_ConfigureFiles
//
//==============================================================================
class procedure THexenSaveRoutines.SV_ConfigureFiles(const AFiles: IEngineFiles);
begin
  THexenSaveLocalData.sv_files_ref := AFiles;
end;

//==============================================================================
//
// SV_Files
//
//==============================================================================
class function THexenSaveRoutines.SV_Files: IEngineFiles;
begin
  if not Assigned(THexenSaveLocalData.sv_files_ref) then
    I_Error('SV_ConfigureFiles() was not called: the files are missing');
  result := THexenSaveLocalData.sv_files_ref;
end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  THexenSaveData = class sealed
  public
    class var
      saveptr: pointer;
      LOADVERSION: integer;
      SavingFP: TFile;
      MapMobjCount: integer;
      MapMobjList: Pmobj_tPArray;
      TargetPlayerAddrs: PTargetPlayerAddrs_t;
      TargetPlayerCount: integer;
      SaveBuffer: PByteArray;
      SavingPlayers: boolean;
      ThinkerInfo: array[0..SVNUMTHINKINFO - 1] of thinkInfo_t;
  end;

//==============================================================================
//
// _SAVEGAMENAME
//
//==============================================================================
class function THexenSaveRoutines._SAVEGAMENAME: string;
begin
  if TMainRoutines.hexdd_pack then
    Result := THexenSaveRoutines.SAVEGAMENAMEDD
  else
    Result := THexenSaveRoutines.SAVEGAMENAME
end;

//==============================================================================
//
// _SAVEGAMEMAP
//
//==============================================================================
class function THexenSaveRoutines._SAVEGAMEMAP: string;
begin
  if TMainRoutines.hexdd_pack then
    Result := THexenSaveRoutines.SAVEGAMEMAPDD
  else
    Result := THexenSaveRoutines.SAVEGAMEMAP
end;

//==============================================================================
//
// _SAVEGLOBALSNAME
//
//==============================================================================
class function THexenSaveRoutines._SAVEGLOBALSNAME: string;
begin
  if TMainRoutines.hexdd_pack then
    Result := THexenSaveLocalData.SAVEGLOBALSNAMEDD
  else
    Result := THexenSaveLocalData.SAVEGLOBALSNAME
end;

//==============================================================================
//
// GET_BYTE
//
//==============================================================================
class function THexenSaveRoutines.GET_BYTE: byte;
begin
  result := PByte(THexenSaveData.saveptr)^;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(byte));
end;

//==============================================================================
//
// GET_BYTE
//
//==============================================================================
class function THexenSaveRoutines.GET_BYTE(AB: PByte): byte;
begin
  result := PByte(THexenSaveData.saveptr)^;
  AB^ := result;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(byte));
end;

//==============================================================================
//
// GET_BOOLEAN
//
//==============================================================================
class function THexenSaveRoutines.GET_BOOLEAN: boolean;
begin
  result := PBoolean(THexenSaveData.saveptr)^;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(boolean));
end;

//==============================================================================
//
// GET_WORD
//
//==============================================================================
class function THexenSaveRoutines.GET_WORD: word;
begin
  result := PWord(THexenSaveData.saveptr)^;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(word));
end;

//==============================================================================
//
// GET_LONG
//
//==============================================================================
class function THexenSaveRoutines.GET_LONG: integer;
begin
  result := PInteger(THexenSaveData.saveptr)^;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(integer));
end;

//==============================================================================
//
// GET_LONGWORD
//
//==============================================================================
class function THexenSaveRoutines.GET_LONGWORD: Cardinal;
begin
  result := PLongWord(THexenSaveData.saveptr)^;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(Cardinal));
end;

//==============================================================================
//
// GET_STRING
//
//==============================================================================
class function THexenSaveRoutines.GET_STRING: string;
var
  LB: byte;
begin
  result := '';
  LB := GET_BYTE;
  while LB <> 0 do
  begin
    result := result + Chr(LB);
    LB := GET_BYTE;
  end;
end;

//==============================================================================
//
// GET_CHAR8T
//
//==============================================================================
class function THexenSaveRoutines.GET_CHAR8T: char8_t;
var
  LI: integer;
  LCh: AnsiChar;
begin
  if THexenSaveData.LOADVERSION >= VERSION207 then
  begin
    for LI := 0 to 7 do
      result[LI] := #0;
    for LI := 0 to 7 do
    begin
      LCh := AnsiChar(GET_BYTE);
      result[LI] := LCh;
      if LCh = #0 then
        exit;
    end;
  end
  else
  begin
    for LI := 0 to 7 do
      result[LI] := AnsiChar(GET_BYTE);
  end;
end;

//==============================================================================
//
// GET_FLOAT
//
//==============================================================================
class function THexenSaveRoutines.GET_FLOAT: float;
begin
  result := Pfloat(THexenSaveData.saveptr)^;
  THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(float));
end;

//
// Saving to stream helpers
//

//==============================================================================
//
// StreamOutBuffer
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutBuffer(ABuffer: pointer; ASize: integer);
begin
  THexenSaveData.SavingFP.Write(ABuffer^, ASize);
end;

//==============================================================================
//
// StreamOutRecord
//
// A record that is saved whole: on disk it has the layout of the 32 bit program
// (typ is TypeInfo of the record, see P_ConfigureSaveRecords)
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutRecord(const ATyp: pointer; const ARec: pointer);
var
  LDisk: pointer;
  LSize: integer;
begin
  LSize := TSerializer.P_RecordDiskSize(ATyp);
  LDisk := TDelphiRoutines.malloc(LSize);
  TSerializer.P_PackRecord(ATyp, ARec, LDisk);
  THexenSaveData.SavingFP.Write(LDisk^, LSize);
  TDelphiRoutines.memfree(LDisk, LSize);
end;

//==============================================================================
//
// StreamOutByte
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutByte(AVal: byte);
begin
  THexenSaveData.SavingFP.Write(AVal, SizeOf(byte));
end;

//==============================================================================
// StreamOutBoolean
//
// StreamOutByte
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutBoolean(AVal: boolean);
begin
  THexenSaveData.SavingFP.Write(AVal, SizeOf(boolean));
end;

//==============================================================================
//
// StreamOutWord
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutWord(AVal: word);
begin
  THexenSaveData.SavingFP.Write(AVal, SizeOf(word));
end;

//==============================================================================
//
// StreamOutLong
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutLong(AVal: integer);
begin
  THexenSaveData.SavingFP.Write(AVal, SizeOf(integer));
end;

//==============================================================================
//
// StreamOutString
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutString(const AText: string);
var
  LB: byte;
  LI: integer;
begin
  for LI := 1 to length(AText) do
  begin
    LB := Ord(AText[LI]);
    THexenSaveData.SavingFP.Write(LB, SizeOf(byte));
  end;
  LB := 0;
  THexenSaveData.SavingFP.Write(LB, SizeOf(byte));
end;

//==============================================================================
//
// StreamOutChar8t
//
//==============================================================================
class procedure THexenSaveRoutines.StreamOutChar8t(const AText: char8_t);
var
  LB: byte;
  LI: integer;
begin
  for LI := 0 to 7 do
  begin
    LB := Ord(AText[LI]);
    THexenSaveData.SavingFP.Write(LB, SizeOf(byte));
    if LB = 0 then
      exit;
  end;
end;

//==============================================================================
//
// GetMobjNum
//
//==============================================================================
class function THexenSaveRoutines.GetMobjNum(AMobj: Pmobj_t): integer;
begin
  if not Assigned(AMobj) then
  begin
    result := MOBJ_NULL;
    exit;
  end;

  if (Assigned(AMobj.player)) and not THexenSaveData.SavingPlayers then
  begin
    result := MOBJ_XX_PLAYER;
    exit;
  end;

  result := AMobj.archiveNum;
end;

//==============================================================================
//
// SetMobjPtr
//
//==============================================================================
class procedure THexenSaveRoutines.SetMobjPtr(AArchiveNum: PNativeInt);
var
  LNumber: integer;
begin
  // the archive number was read into the low 32 bits of the field (a pointer is 8 bytes at 64 bit)
  LNumber := PInteger(AArchiveNum)^;
  if LNumber = MOBJ_NULL then
  begin
    AArchiveNum^ := 0;
    exit;
  end;

  if LNumber = MOBJ_XX_PLAYER then
  begin
    if THexenSaveData.TargetPlayerCount = MAX_TARGET_PLAYERS then
      I_Error('RestoreMobj(): exceeded MAX_TARGET_PLAYERS');

    THexenSaveData.TargetPlayerAddrs[THexenSaveData.TargetPlayerCount] := AArchiveNum;
    inc(THexenSaveData.TargetPlayerCount);
    AArchiveNum^ := 0;
    exit;
  end;
  if LNumber < THexenSaveData.MapMobjCount then
    AArchiveNum^ := NativeInt(THexenSaveData.MapMobjList[LNumber])
  else
    AArchiveNum^ := 0;
end;

//==============================================================================
//
// RestoreMobj
//
//==============================================================================
class procedure THexenSaveRoutines.RestoreMobj(AMobj: Pmobj_t);
begin
  AMobj.state := @TInfoRoutines.states[NativeInt(AMobj.state)];
  AMobj.validcount := 0;
  AMobj.lightvalidcount := 0;
  AMobj.rendervalidcount := 0;
  if Assigned(AMobj.player) then
  begin
    AMobj.player := @TGameSession.Players[NativeInt(AMobj.player) - 1];
    Pplayer_t(AMobj.player).mo := AMobj;
  end;
  TRendererTranslations.R_InitMobjTranslation(AMobj);
  TMapUtilRoutines.P_SetThingPosition(AMobj);
  AMobj.info := @TInfoRoutines.mobjinfo[AMobj._type];
  AMobj.floorz := T3dFloorRoutines.P_3dFloorHeight(AMobj);
  AMobj.ceilingz := T3dFloorRoutines.P_3dCeilingHeight(AMobj);
  SetMobjPtr(PNativeInt(@AMobj.target));
  SetMobjPtr(PNativeInt(@AMobj.tracer));
  SetMobjPtr(PNativeInt(@AMobj.master));
  case AMobj._type of
    Ord(MT_KORAX_SPIRIT1),
    Ord(MT_KORAX_SPIRIT2),
    Ord(MT_KORAX_SPIRIT3),
    Ord(MT_KORAX_SPIRIT4),
    Ord(MT_KORAX_SPIRIT5),
    Ord(MT_KORAX_SPIRIT6),
    // Just special1
    Ord(MT_BISH_FX),
    Ord(MT_HOLY_FX),
    Ord(MT_DRAGON),
    Ord(MT_THRUSTFLOOR_UP),
    Ord(MT_THRUSTFLOOR_DOWN),
    Ord(MT_MINOTAUR),
    Ord(MT_SORCFX1),
    // MangleMobj turns its special1 into an archive number: without this it stayed a number after the load
    Ord(MT_MSTAFF_FX2):
      begin
        SetMobjPtr(@AMobj.special1);
      end;

    // Just special2
    Ord(MT_LIGHTNING_FLOOR),
    Ord(MT_LIGHTNING_ZAP):
      begin
        SetMobjPtr(@AMobj.special2);
      end;

    // Both special1 and special2
    Ord(MT_HOLY_TAIL),
    Ord(MT_LIGHTNING_CEILING):
      begin
        SetMobjPtr(@AMobj.special1);
        SetMobjPtr(@AMobj.special2);
      end;
  end;
end;

//==============================================================================
//
// MangleSSThinker
//
//==============================================================================
class procedure THexenSaveRoutines.MangleSSThinker(ASst: Pssthinker_t);
begin
  ASst.sector := Psector_t((NativeUInt(ASst.sector) - NativeUInt(@TSetupBaseRoutines.sectors[0])) div SizeOf(sector_t));
end;

//==============================================================================
//
// RestoreSSThinker
//
//==============================================================================
class procedure THexenSaveRoutines.RestoreSSThinker(ASst: Pssthinker_t);
begin
  ASst.sector := @TSetupBaseRoutines.sectors[NativeInt(ASst.sector)];
  ASst.sector.specialdata := @ASst.thinker._function.acp1;
end;

//==============================================================================
//
// RestoreSSThinkerNoSD
//
//==============================================================================
class procedure THexenSaveRoutines.RestoreSSThinkerNoSD(ASst: Pssthinker_t);
begin
  ASst.sector := @TSetupBaseRoutines.sectors[NativeInt(ASst.sector)];
end;

//==============================================================================
//
// MangleScript
//
//==============================================================================
class procedure THexenSaveRoutines.MangleScript(AScript: Pacs_t);
begin
  AScript.ip := PInteger(NativeUInt(AScript.ip) - NativeUInt(TAcsScriptRoutines.ActionCodeBase));
  if Assigned(AScript.line) then
    AScript.line :=  Pline_t((NativeUInt(AScript.line) - NativeUInt(@TSetupBaseRoutines.lines[0])) div SizeOf(line_t))
  else
    AScript.line := Pline_t(-1);
  AScript.activator := Pmobj_t(GetMobjNum(AScript.activator));
end;

//==============================================================================
//
// RestoreScript
//
//==============================================================================
class procedure THexenSaveRoutines.RestoreScript(AScript: Pacs_t);
begin
  AScript.ip := @TAcsScriptRoutines.ActionCodeBase[NativeInt(AScript.ip)];
  if NativeInt(AScript.line) = -1 then
    AScript.line := nil
  else
    AScript.line := @TSetupBaseRoutines.lines[NativeInt(AScript.line)];
  SetMobjPtr(PNativeInt(@AScript.activator));
end;

//==============================================================================
//
// RestorePlatRaise
//
//==============================================================================
class procedure THexenSaveRoutines.RestorePlatRaise(APlat: Pplat_t);
begin
  APlat.sector := @TSetupBaseRoutines.sectors[NativeInt(APlat.sector)];
  APlat.sector.specialdata := @TUdmfPlatRoutines.TH_PlatRaise;
  TUdmfPlatRoutines.PH_AddActivePlat(APlat);
end;

//==============================================================================
//
// RestoreMoveCeiling
//
//==============================================================================
class procedure THexenSaveRoutines.RestoreMoveCeiling(ACeiling: Pceiling_t);
begin
  ACeiling.sector := @TSetupBaseRoutines.sectors[NativeInt(ACeiling.sector)];
  ACeiling.sector.specialdata := @TUdmfCeilingRoutines.TH_MoveCeiling;
  TUdmfCeilingRoutines.PH_AddActiveCeiling(ACeiling);
end;

//==============================================================================
//
// SV_Init
//
//==============================================================================
class procedure THexenSaveRoutines.SV_Init;
var
  LPti: PthinkInfo_t;
begin
// This list has been prioritized using frequency estimates
  LPti := @THexenSaveData.ThinkerInfo[0];
  LPti.tClass := TC_MOVE_FLOOR;
  LPti.thinkerFunc.acp1 := @TUdmfFloorRoutines.TH_MoveFloor;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreSSThinker;
  LPti.size := SizeOf(floormove_t);
  LPti.typ := TypeInfo(floormove_t);

  inc(LPti);
  LPti.tClass := TC_PLAT_RAISE;
  LPti.thinkerFunc.acp1 := @TUdmfPlatRoutines.TH_PlatRaise;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestorePlatRaise;
  LPti.size := SizeOf(plat_t);
  LPti.typ := TypeInfo(plat_t);

  inc(LPti);
  LPti.tClass := TC_MOVE_CEILING;
  LPti.thinkerFunc.acp1 :=  @TUdmfCeilingRoutines.TH_MoveCeiling;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreMoveCeiling;
  LPti.size := SizeOf(ceiling_t);
  LPti.typ := TypeInfo(ceiling_t);

  inc(LPti);
  LPti.tClass := TC_LIGHT;
  LPti.thinkerFunc.acp1 := @TUdmfLightRoutines.TH_Light;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreSSThinkerNoSD;
  LPti.size := SizeOf(light_t);
  LPti.typ := TypeInfo(light_t);

  inc(LPti);
  LPti.tClass := TC_VERTICAL_DOOR;
  LPti.thinkerFunc.acp1 :=  @TUdmfDoorRoutines.TH_VerticalDoor;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreSSThinker;
  LPti.size := SizeOf(vldoor_t);
  LPti.typ := TypeInfo(vldoor_t);

  inc(LPti);
  LPti.tClass := TC_PHASE;
  LPti.thinkerFunc.acp1 := @TUdmfLightRoutines.TH_Phase;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreSSThinkerNoSD;
  LPti.size := SizeOf(phase_t);
  LPti.typ := TypeInfo(phase_t);

  inc(LPti);
  LPti.tClass := TC_INTERPRET_ACS;
  LPti.thinkerFunc.acp1 :=  @TH_InterpretACS;
  LPti.mangleFunc := @THexenSaveRoutines.MangleScript;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreScript;
  LPti.size := SizeOf(acs_t);
  LPti.typ := TypeInfo(acs_t);

  inc(LPti);
  LPti.tClass := TC_ROTATE_POLY;
  LPti.thinkerFunc.acp1 :=  @TPolyobjRoutines.TH_RotatePoly;
  LPti.mangleFunc := nil;
  LPti.restoreFunc := nil;
  LPti.size := SizeOf(polyevent_t);
  LPti.typ := TypeInfo(polyevent_t);

  inc(LPti);
  LPti.tClass := TC_BUILD_PILLAR;
  LPti.thinkerFunc.acp1 :=  @TUdmfFloorRoutines.TH_BuildPillar;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreSSThinker;
  LPti.size := SizeOf(pillar_t);
  LPti.typ := TypeInfo(pillar_t);

  inc(LPti);
  LPti.tClass := TC_MOVE_POLY;
  LPti.thinkerFunc.acp1 :=  @TPolyobjRoutines.TH_MovePoly;
  LPti.mangleFunc := nil;
  LPti.restoreFunc := nil;
  LPti.size := SizeOf(polyevent_t);
  LPti.typ := TypeInfo(polyevent_t);

  inc(LPti);
  LPti.tClass := TC_POLY_DOOR;
  LPti.thinkerFunc.acp1 :=  @TPolyobjRoutines.TH_PolyDoor;
  LPti.mangleFunc := nil;
  LPti.restoreFunc := nil;
  LPti.size := SizeOf(polydoor_t);
  LPti.typ := TypeInfo(polydoor_t);

  inc(LPti);
  LPti.tClass := TC_FLOOR_WAGGLE;
  LPti.thinkerFunc.acp1 :=  @TUdmfFloorRoutines.TH_FloorWaggle;
  LPti.mangleFunc := @THexenSaveRoutines.MangleSSThinker;
  LPti.restoreFunc := @THexenSaveRoutines.RestoreSSThinker;
  LPti.size := SizeOf(floorWaggle_t);
  LPti.typ := TypeInfo(floorWaggle_t);

  inc(LPti);
  LPti.tClass := TC_NULL;
  LPti.thinkerFunc.acp1 :=  nil;
  LPti.mangleFunc := nil;
  LPti.restoreFunc := nil;
  LPti.size := 0;
  LPti.typ := nil;

end;

//==============================================================================
//
// OpenStreamOut
//
//==============================================================================
class procedure THexenSaveRoutines.OpenStreamOut(const AFileName: string);
begin
  THexenSaveData.SavingFP := TFile.Create(AFileName, fCreate);
end;

//==============================================================================
//
// CloseStreamOut
//
//==============================================================================
class procedure THexenSaveRoutines.CloseStreamOut;
begin
  if Assigned(THexenSaveData.SavingFP) then
  begin
    THexenSaveData.SavingFP.Free;
    THexenSaveData.SavingFP := nil;
  end;
end;

//==============================================================================
//
// ArchivePlayers
//
//==============================================================================
class procedure THexenSaveRoutines.ArchivePlayers;
var
  LI: integer;
  LJ: integer;
  LTempPlayer: player_t;
begin
  StreamOutLong(ASEG_PLAYERS);
  for LI := 0 to MAXPLAYERS - 1 do
    StreamOutBoolean(TGameSession.PlayerInGame[LI]);
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
      continue;
    StreamOutByte(Ord(TGameSession.PlayerClass[LI]));
    LTempPlayer := TGameSession.Players[LI];
    for LJ := 0 to Ord(NUMPSPRITES) - 1 do
    begin
      if Assigned(LTempPlayer.psprites[LJ].state) then
      begin
        LTempPlayer.psprites[LJ].state := Pstate_t((NativeUInt(LTempPlayer.psprites[LJ].state) - NativeUInt(@TInfoRoutines.states[0])) div SizeOf(state_t));
      end;
    end;
    if Assigned(LTempPlayer.plinetarget) then
      LTempPlayer.plinetarget := Pmobj_t(LTempPlayer.plinetarget.key);
    StreamOutRecord(TypeInfo(player_t), @LTempPlayer);
    // JVAL: 20211224 - Save player history
    StreamOutRecord(TypeInfo(playertracehistory_t), @TPlayerTraceRoutines.playerhistory[LI]);
  end;
end;

//==============================================================================
//
// AssertSegment
//
//==============================================================================
class procedure THexenSaveRoutines.AssertSegment(ASegType: integer);
begin
  if GET_LONG <> ASegType then
    I_Error('AssertSegment(): Corrupted save game: Segment [%d] failed alignment check', [ASegType]);
end;

//==============================================================================
//
// UnarchivePlayers
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchivePlayers;
var
  LI, LJ: integer;
begin
  AssertSegment(ASEG_PLAYERS);
  for LI := 0 to MAXPLAYERS - 1 do
    TGameSession.PlayerInGame[LI] := GET_BOOLEAN;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
    begin
      continue;
    end;
    TGameSession.PlayerClass[LI] := pclass_t(GET_BYTE);
    if THexenSaveData.LOADVERSION <= VERSION141 then
    begin
      TDelphiRoutines.ZeroMemory(@TGameSession.Players[LI], SizeOf(player_t));
      TSerializer.P_UnpackRecordPrefix(TypeInfo(player_t), THexenSaveData.saveptr, @TGameSession.Players[LI], TypeInfo(player_t141));
      TGameSession.Players[LI].laddertics := 0;
      TGameSession.Players[LI].viewbob := TGameSession.Players[LI].bob;
      TGameSession.Players[LI].slopetics := 0; // JVAL: Slopes
      TGameSession.Players[LI].oldviewz := TGameSession.Players[LI].viewz;
      TGameSession.Players[LI].teleporttics := 0;
      TGameSession.Players[LI].quaketics := 0;
      TGameSession.Players[LI].quakeintensity := 0;
      TGameSession.Players[LI].lookdir16 := TGameSession.Players[LI].lookdir * 16; // JVAL Smooth Look Up/Down
      Pticcmd_t202(@TGameSession.Players[LI].cmd)^ := TGameSession.Players[LI].cmd202;
      TGameSession.Players[LI].cmd.lookupdown16 := (TGameSession.Players[LI].cmd.lookfly and 15) * 256;
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(player_t141)));
    end
    else if THexenSaveData.LOADVERSION <= VERSION142 then
    begin
      TDelphiRoutines.ZeroMemory(@TGameSession.Players[LI], SizeOf(player_t));
      TSerializer.P_UnpackRecordPrefix(TypeInfo(player_t), THexenSaveData.saveptr, @TGameSession.Players[LI], TypeInfo(player_t142));
      if TGameSession.Players[LI].quaketics > 0 then
        TGameSession.Players[LI].quakeintensity := FRACUNIT
      else
        TGameSession.Players[LI].quakeintensity := 0;
      TGameSession.Players[LI].lookdir16 := TGameSession.Players[LI].lookdir * 16; // JVAL Smooth Look Up/Down
      Pticcmd_t202(@TGameSession.Players[LI].cmd)^ := TGameSession.Players[LI].cmd202;
      TGameSession.Players[LI].cmd.lookupdown16 := (TGameSession.Players[LI].cmd.lookfly and 15) * 256;
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(player_t142)));
    end
    else if THexenSaveData.LOADVERSION <= VERSION205 then
    begin
      TDelphiRoutines.ZeroMemory(@TGameSession.Players[LI], SizeOf(player_t));
      TSerializer.P_UnpackRecordPrefix(TypeInfo(player_t), THexenSaveData.saveptr, @TGameSession.Players[LI], TypeInfo(player_t205));
      if TGameSession.Players[LI].quaketics > 0 then
        TGameSession.Players[LI].quakeintensity := FRACUNIT
      else
        TGameSession.Players[LI].quakeintensity := 0;
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(player_t205)));
    end
    else if THexenSaveData.LOADVERSION <= VERSION206 then
    begin
      TDelphiRoutines.ZeroMemory(@TGameSession.Players[LI], SizeOf(player_t));
      TSerializer.P_UnpackRecordPrefix(TypeInfo(player_t), THexenSaveData.saveptr, @TGameSession.Players[LI], TypeInfo(player_t206));
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(player_t206)));
    end
    else
    begin
      TSerializer.P_UnpackRecord(TypeInfo(player_t), THexenSaveData.saveptr, @TGameSession.Players[LI]);
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(player_t)));
    end;
    if THexenSaveData.LOADVERSION >= VERSION207 then
    begin
      TSerializer.P_UnpackRecord(TypeInfo(playertracehistory_t), THexenSaveData.saveptr, @TPlayerTraceRoutines.playerhistory[LI]);
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(playertracehistory_t)));
    end;
    TGameSession.Players[LI].mo := nil; // Will be set when unarc thinker
    TInterRoutines.P_ClearMessage(@TGameSession.Players[LI]);
    TGameSession.Players[LI].attacker := nil;
    TGameSession.Players[LI].poisoner := nil;
    for LJ := 0 to Ord(NUMPSPRITES) - 1 do
    begin
      if Assigned(TGameSession.Players[LI].psprites[LJ].state) then
      begin
        TGameSession.Players[LI].psprites[LJ].state := @TInfoRoutines.states[NativeInt(TGameSession.Players[LI].psprites[LJ].state)];
      end;
    end;
  end;
end;

//==============================================================================
//
// ArchiveWorld
//
//==============================================================================
class procedure THexenSaveRoutines.ArchiveWorld;
var
  LI: integer;
  LJ: integer;
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: Pside_t;
  LLevelinf: Plevelinfo_t;
  LBuf: pointer;
begin
  LBuf := TDelphiRoutines.malloc($10000);

  StreamOutLong(ASEG_WORLD);

  LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(TGameSession.GameMap));
  StreamOutChar8t(LLevelinf.musname);
  StreamOutChar8t(LLevelinf.skyflat);

  LSec := @TSetupBaseRoutines.sectors[0];
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    StreamOutBuffer(LBuf, TWorldSerializerRoutines.SectorSerializer.SaveToMem(LBuf, LSec, $FFFF));

    StreamOutChar8t(TRendererData.flats[LSec.floorpic].name);
    StreamOutChar8t(TRendererData.flats[LSec.ceilingpic].name);

    for LJ := 0 to LSec.num_saffectees - 1 do
      StreamOutLong(LSec.saffectees[LJ]);

    inc(LSec);
  end;

  LLi := @TSetupBaseRoutines.lines[0];
  for LI := 0 to TSetupBaseRoutines.numlines -  1 do
  begin
    StreamOutBuffer(LBuf, TWorldSerializerRoutines.LineSerializer.SaveToMem(LBuf, LLi, $FFFF));

    inc(LLi);
  end;

  LSi := @TSetupBaseRoutines.sides[0];
  for LI := 0 to TSetupBaseRoutines.numsides -  1 do
  begin
    StreamOutBuffer(LBuf, TWorldSerializerRoutines.SideSerializer.SaveToMem(LBuf, LSi, $FFFF));

    StreamOutChar8t(TRendererData.R_NameForSideTexture(LSi.toptexture));
    StreamOutChar8t(TRendererData.R_NameForSideTexture(LSi.bottomtexture));
    StreamOutChar8t(TRendererData.R_NameForSideTexture(LSi.midtexture));

    inc(LSi);
  end;

  TDelphiRoutines.memfree(LBuf, $10000);
end;

//==============================================================================
//
// UnarchiveWorld206
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveWorld206;
var
  LI: integer;
  LJ: integer;
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: Pside_t;
  LLevelinf: Plevelinfo_t;
begin
  AssertSegment(ASEG_WORLD);

  if THexenSaveData.LOADVERSION >= VERSION205 then
  begin
    LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(TGameSession.GameMap));
    LLevelinf.musname := GET_CHAR8T;
    LLevelinf.skyflat := GET_CHAR8T;
  end;

  LSec := @TSetupBaseRoutines.sectors[0];
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSec.floorheight := GET_LONG;
    LSec.ceilingheight := GET_LONG;
    if THexenSaveData.LOADVERSION <= VERSION141 then
    begin
      LSec.floorpic := GET_WORD;
      LSec.ceilingpic := GET_WORD;
    end
    else
    begin
      LSec.floorpic := TRendererData.R_FlatNumForName(string(GET_CHAR8T));
      LSec.ceilingpic := TRendererData.R_FlatNumForName(string(GET_CHAR8T));
    end;
    LSec.lightlevel := GET_WORD;
    LSec.special := GET_WORD;
    LSec.tag := GET_WORD;
    LSec.seqType := seqtype_t(GET_BYTE);
    if THexenSaveData.LOADVERSION >= VERSION142 then
    begin
      LSec.renderflags := GET_LONGWORD;
      LSec.flags := GET_LONGWORD;
      LSec.midsec := GET_LONGWORD;
      LSec.midline := GET_LONGWORD;
    end
    else
    begin
      LSec.midsec := -1;
      LSec.midline := -1;
    end;
    if THexenSaveData.LOADVERSION >= VERSION204 then
      LSec.gravity := GET_LONGWORD
    else
      LSec.gravity := GRAVITY;
    if THexenSaveData.LOADVERSION >= VERSION206 then
    begin
      LSec.floorangle := GET_LONGWORD;
      LSec.flooranglex := GET_LONG;
      LSec.floorangley := GET_LONG;
      LSec.ceilingangle := GET_LONGWORD;
      LSec.ceilinganglex := GET_LONG;
      LSec.ceilingangley := GET_LONG;

      // JVAL: 20200522 - Slope values
      LSec.fa := GET_FLOAT;
      LSec.fb := GET_FLOAT;
      LSec.fd := GET_FLOAT;
      LSec.fic := GET_FLOAT;
      LSec.ca := GET_FLOAT;
      LSec.cb := GET_FLOAT;
      LSec.cd := GET_FLOAT;
      LSec.cic := GET_FLOAT;
    end
    else
    begin
      LSec.floorangle := 0;
      LSec.flooranglex := 0;
      LSec.floorangley := 0;
      LSec.ceilingangle := 0;
      LSec.ceilinganglex := 0;
      LSec.ceilingangley := 0;
    end;

    if THexenSaveData.LOADVERSION >= VERSION142 then
    begin
      LSec.num_saffectees := GET_LONG;
      LSec.saffectees := TZoneRoutines.Z_Realloc(LSec.saffectees, LSec.num_saffectees * SizeOf(integer), PU_LEVEL, nil);
      for LJ := 0 to LSec.num_saffectees - 1 do
        LSec.saffectees[LJ] := GET_LONG;
    end;

    LSec.moreids := [];
    if TDelphiRoutines.IsIntegerInRange(LSec.tag, 0, 255) then
      Include(LSec.moreids, LSec.tag);
    LSec.windthrust := 0;
    LSec.windangle := 0;

    LSec.specialdata := nil;
    LSec.soundtarget := nil;
    LSec.iSectorID := LI;
    inc(LSec);
  end;

  LLi := @TSetupBaseRoutines.lines[0];
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LLi.flags := GET_WORD;
    LLi.special := GET_BYTE;
    LLi.arg1 := GET_BYTE;
    LLi.arg2 := GET_BYTE;
    LLi.arg3 := GET_BYTE;
    LLi.arg4 := GET_BYTE;
    LLi.arg5 := GET_BYTE;
    LLi.moreids := [];

    for LJ := 0 to 1 do
    begin
      if LLi.sidenum[LJ] = -1 then
        continue;

      LSi := @TSetupBaseRoutines.sides[LLi.sidenum[LJ]];
      LSi.textureoffset := GET_LONG;
      LSi.rowoffset := GET_LONG;

      if THexenSaveData.LOADVERSION <= VERSION141 then
      begin
        LSi.toptexture := GET_WORD;
        LSi.bottomtexture := GET_WORD;
        LSi.midtexture := GET_WORD;
      end
      else
      begin
        LSi.toptexture := TRendererData.R_SafeTextureNumForName(string(GET_CHAR8T));
        LSi.bottomtexture := TRendererData.R_SafeTextureNumForName(string(GET_CHAR8T));
        LSi.midtexture := TRendererData.R_SafeTextureNumForName(string(GET_CHAR8T));
      end;

      LSi.toptextureoffset := 0;
      LSi.bottomtextureoffset := 0;
      LSi.midtextureoffset := 0;
      LSi.toprowoffset := 0;
      LSi.bottomrowoffset := 0;
      LSi.midrowoffset := 0;
      LSi.flags := 0;
    end;
    inc(LLi);
  end;
end;

//==============================================================================
//
// UnarchiveWorld
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveWorld;
var
  LI: integer;
  LJ: integer;
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: Pside_t;
  LLevelinf: Plevelinfo_t;
begin
  if THexenSaveData.LOADVERSION <= VERSION206 then
  begin
    UnarchiveWorld206;
    exit;
  end;

  AssertSegment(ASEG_WORLD);

  LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(TGameSession.GameMap));
  LLevelinf.musname := GET_CHAR8T;
  LLevelinf.skyflat := GET_CHAR8T;

  LSec := @TSetupBaseRoutines.sectors[0];
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    TDelphiRoutines.incp(THexenSaveData.saveptr, TWorldSerializerRoutines.SectorSerializer.LoadFromMem(THexenSaveData.saveptr, LSec, $FFFF));

    LSec.floorpic := TRendererData.R_FlatNumForName(string(GET_CHAR8T));
    LSec.ceilingpic := TRendererData.R_FlatNumForName(string(GET_CHAR8T));

    LSec.saffectees := TZoneRoutines.Z_Realloc(LSec.saffectees, LSec.num_saffectees * SizeOf(integer), PU_LEVEL, nil);
    for LJ := 0 to LSec.num_saffectees - 1 do
      LSec.saffectees[LJ] := GET_LONG;

    LSec.specialdata := nil;
    LSec.soundtarget := nil;
    LSec.iSectorID := LI;

    inc(LSec);
  end;

  LLi := @TSetupBaseRoutines.lines[0];
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    TDelphiRoutines.incp(THexenSaveData.saveptr, TWorldSerializerRoutines.LineSerializer.LoadFromMem(THexenSaveData.saveptr, LLi, $FFFF));

    inc(LLi);
  end;

  LSi := @TSetupBaseRoutines.sides[0];
  for LI := 0 to TSetupBaseRoutines.numsides - 1 do
  begin
    TDelphiRoutines.incp(THexenSaveData.saveptr, TWorldSerializerRoutines.SideSerializer.LoadFromMem(THexenSaveData.saveptr, LSi, $FFFF));

    LSi.toptexture := TRendererData.R_SafeTextureNumForName(string(GET_CHAR8T));
    LSi.bottomtexture := TRendererData.R_SafeTextureNumForName(string(GET_CHAR8T));
    LSi.midtexture := TRendererData.R_SafeTextureNumForName(string(GET_CHAR8T));

    inc(LSi);
  end;
end;

//==============================================================================
//
// SetMobjArchiveNums
//
// Sets the archive numbers in all mobj structs.  Also sets the MobjCount
// global.  Ignores player mobjs if SavingPlayers is false.
//
//==============================================================================
class procedure THexenSaveRoutines.SetMobjArchiveNums;
var
  LMobj: Pmobj_t;
  LThinker: Pthinker_t;
begin
  THexenSaveData.MapMobjCount := 0;
  LThinker := TTickRoutines.P_ThinkerHead.next;
  while LThinker <> TTickRoutines.P_ThinkerHead do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMobj := Pmobj_t(LThinker);
      if (Assigned(LMobj.player)) and not THexenSaveData.SavingPlayers then
      begin // Skipping player mobjs
        LThinker := LThinker.next;
        continue;
      end;
      LMobj.archiveNum := THexenSaveData.MapMobjCount;
      inc(THexenSaveData.MapMobjCount);
    end;
    LThinker := LThinker.next;
  end;
end;

//==============================================================================
//
// MangleMobj
//
//==============================================================================
class procedure THexenSaveRoutines.MangleMobj(AMobj: Pmobj_t);
var
  LCorpse: boolean;
begin
  LCorpse := AMobj.flags and MF_CORPSE <> 0;
  AMobj.state := Pstate_t((NativeUInt(AMobj.state) - NativeUInt(@TInfoRoutines.states[0])) div SizeOf(state_t));
  if Assigned(AMobj.player) then
  begin
    AMobj.player := pointer((NativeUInt(AMobj.player) - NativeUInt(@TGameSession.Players[0])) div SizeOf(player_t) + 1);
  end;
  if LCorpse then
  begin
    AMobj.target := Pmobj_t(MOBJ_NULL);
    AMobj.tracer := Pmobj_t(MOBJ_NULL);
    AMobj.master := Pmobj_t(MOBJ_NULL);
  end
  else
  begin
    AMobj.target := Pmobj_t(GetMobjNum(AMobj.target));
    AMobj.tracer := Pmobj_t(GetMobjNum(AMobj.tracer));
    AMobj.master := Pmobj_t(GetMobjNum(AMobj.master));
  end;
  case AMobj._type of
    Ord(MT_KORAX_SPIRIT1),
    Ord(MT_KORAX_SPIRIT2),
    Ord(MT_KORAX_SPIRIT3),
    Ord(MT_KORAX_SPIRIT4),
    Ord(MT_KORAX_SPIRIT5),
    Ord(MT_KORAX_SPIRIT6),
    // Just special1
    Ord(MT_BISH_FX),
    Ord(MT_HOLY_FX),
    Ord(MT_DRAGON),
    Ord(MT_THRUSTFLOOR_UP),
    Ord(MT_THRUSTFLOOR_DOWN),
    Ord(MT_MINOTAUR),
    Ord(MT_SORCFX1),
    Ord(MT_MSTAFF_FX2):
      begin
        if LCorpse then
        begin
          AMobj.special1 := MOBJ_NULL;
        end
        else
        begin
          AMobj.special1 := GetMobjNum(Pmobj_t(AMobj.special1));
        end;
      end;

    // Just special2
    Ord(MT_LIGHTNING_FLOOR),
    Ord(MT_LIGHTNING_ZAP):
      begin
        if LCorpse then
        begin
          AMobj.special2 := MOBJ_NULL;
        end
        else
        begin
          AMobj.special2 := GetMobjNum(Pmobj_t(AMobj.special2));
        end;
      end;

    // Both special1 and special2
    Ord(MT_HOLY_TAIL),
    Ord(MT_LIGHTNING_CEILING):
      begin
        if LCorpse then
        begin
          AMobj.special1 := MOBJ_NULL;
          AMobj.special2 := MOBJ_NULL;
        end
        else
        begin
          AMobj.special1 := GetMobjNum(Pmobj_t(AMobj.special1));
          AMobj.special2 := GetMobjNum(Pmobj_t(AMobj.special2));
        end;
      end;

    // Miscellaneous
    Ord(MT_KORAX):
      begin
        AMobj.special1 := 0; // Searching index
      end;
  end;
end;

//==============================================================================
//
// ArchiveMobjs
//
//==============================================================================
class procedure THexenSaveRoutines.ArchiveMobjs;
var
  LCount: integer;
  LThinker: Pthinker_t;
  LTempMobj: mobj_t;
  LParm: Pmobjcustomparam_t;
  LM: TDMemoryStream;
begin
  StreamOutLong(ASEG_MOBJS);
  StreamOutLong(THexenSaveData.MapMobjCount);
  LCount := 0;
  LThinker := TTickRoutines.P_ThinkerHead.next;
  while LThinker <> TTickRoutines.P_ThinkerHead do
  begin
    if @LThinker._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      LThinker := LThinker.next;
      continue;
    end;
    if (Assigned(Pmobj_t(LThinker).player)) and not THexenSaveData.SavingPlayers then
    begin // Skipping player mobjs
      LThinker := LThinker.next;
      continue;
    end;
    inc(LCount);
    TDelphiRoutines.memcpy(@LTempMobj, LThinker, SizeOf(mobj_t));
    MangleMobj(@LTempMobj);

    LM := TDMemoryStream.Create;
    TWorldSerializerRoutines.MobjSerializer.SaveToStream(LM, @LTempMobj, $FFFF);
    StreamOutBuffer(LM.Memory, LM.Size);
    LM.Free;

    LParm := LTempMobj.customparams;
    while Assigned(LParm) do
    begin
      StreamOutRecord(TypeInfo(mobjcustomparam_t), LParm);
      LParm := LParm.next;
    end;

    LThinker := LThinker.next;
  end;
  if LCount <> THexenSaveData.MapMobjCount then
  begin
    I_Error('ArchiveMobjs(): bad mobj count');
  end;
end;

//==============================================================================
//
// UnarchiveMobjs
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveMobjs;
var
  LI: integer;
  LMobj: Pmobj_t;
  LParm: mobjcustomparam_t;
begin
  AssertSegment(ASEG_MOBJS);
  THexenSaveData.TargetPlayerAddrs := TZoneRoutines.Z_Malloc(MAX_TARGET_PLAYERS * SizeOf(PNativeInt), PU_STATIC, nil);
  THexenSaveData.TargetPlayerCount := 0;
  THexenSaveData.MapMobjCount := GET_LONG;
  THexenSaveData.MapMobjList := TZoneRoutines.Z_Malloc(THexenSaveData.MapMobjCount * SizeOf(Pmobj_t), PU_STATIC, nil);
  for LI := 0 to THexenSaveData.MapMobjCount - 1 do
  begin
    THexenSaveData.MapMobjList[LI] := TZoneRoutines.Z_Malloc(SizeOf(mobj_t), PU_LEVEL, nil);
  end;
  for LI := 0 to THexenSaveData.MapMobjCount - 1 do
  begin
    LMobj := THexenSaveData.MapMobjList[LI];

    if THexenSaveData.LOADVERSION >= VERSION207 then
      TDelphiRoutines.incp(THexenSaveData.saveptr, TWorldSerializerRoutines.MobjSerializer.LoadFromMem(THexenSaveData.saveptr, LMobj, $FFFF))
    else if THexenSaveData.LOADVERSION = VERSION140 then
    begin
      TSerializer.P_UnpackRecordPrefix(TypeInfo(mobj_t), THexenSaveData.saveptr, LMobj, TypeInfo(mobj_t140));
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(mobj_t140)));
      LMobj.prevx := LMobj.x;
      LMobj.prevy := LMobj.y;
      LMobj.prevz := LMobj.z;
      LMobj.nextx := LMobj.x;
      LMobj.nexty := LMobj.y;
      LMobj.nextz := LMobj.z;
      LMobj.prevangle := LMobj.angle;
      LMobj.nextangle := LMobj.angle;
      LMobj.intrplcnt := 0;
      LMobj.key := 0;
      LMobj.customparams := nil;

      LMobj.dropitem := 0;

      LMobj.lightvalidcount := 0;
      LMobj.scale := FRACUNIT;
      LMobj.pushfactor := FRACUNIT div 4;
      LMobj.gravity := FRACUNIT;
      LMobj.flags3_ex := 0;
      LMobj.flags4_ex := 0;
      LMobj.rendervalidcount := 0;

      LMobj.mass := TInfoRoutines.mobjinfo[Ord(LMobj._type)].mass;
      LMobj.WeaveIndexXY := 0;
      LMobj.WeaveIndexZ := 0;
      LMobj.master := nil;

      LMobj.friction := ORIG_FRICTION;

      // version 207
      LMobj.painchance := TInfoRoutines.mobjinfo[Ord(LMobj._type)].painchance;
      LMobj.spriteDX := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDX;
      LMobj.spriteDY := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDY;
      LMobj.flags5_ex := 0;
      LMobj.flags6_ex := 0;
      LMobj.playerfollowtime := 0;
      LMobj.tracefollowtimestamp := 0;
      LMobj.tracex := 0;
      LMobj.tracey := 0;
      LMobj.tracez := 0;
      LMobj.infighting_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].infighting_group;
      LMobj.projectile_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].projectile_group;
      LMobj.splash_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].splash_group;
      LMobj.strafecount := 0;
      LMobj.bloodcolor := TInfoRoutines.mobjinfo[Ord(LMobj._type)].bloodcolor;
      LMobj.translationname := TInfoRoutines.mobjinfo[Ord(LMobj._type)].translationname;
      LMobj.translationtable := nil;
    end
    else if THexenSaveData.LOADVERSION = VERSION141 then
    begin
      TSerializer.P_UnpackRecordPrefix(TypeInfo(mobj_t), THexenSaveData.saveptr, LMobj, TypeInfo(mobj_t141));
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(mobj_t141)));

      LMobj.dropitem := 0;

      LMobj.lightvalidcount := 0;
      LMobj.scale := FRACUNIT;
      LMobj.pushfactor := FRACUNIT div 4;
      LMobj.gravity := FRACUNIT;
      LMobj.flags3_ex := 0;
      LMobj.flags4_ex := 0;
      LMobj.rendervalidcount := 0;

      LMobj.mass := TInfoRoutines.mobjinfo[Ord(LMobj._type)].mass;
      LMobj.WeaveIndexXY := 0;
      LMobj.WeaveIndexZ := 0;
      LMobj.master := nil;

      LMobj.friction := ORIG_FRICTION;

      // version 207
      LMobj.painchance := TInfoRoutines.mobjinfo[Ord(LMobj._type)].painchance;
      LMobj.spriteDX := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDX;
      LMobj.spriteDY := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDY;
      LMobj.flags5_ex := 0;
      LMobj.flags6_ex := 0;
      LMobj.playerfollowtime := 0;
      LMobj.tracefollowtimestamp := 0;
      LMobj.tracex := 0;
      LMobj.tracey := 0;
      LMobj.tracez := 0;
      LMobj.infighting_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].infighting_group;
      LMobj.projectile_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].projectile_group;
      LMobj.splash_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].splash_group;
      LMobj.strafecount := 0;
      LMobj.bloodcolor := TInfoRoutines.mobjinfo[Ord(LMobj._type)].bloodcolor;
      LMobj.translationname := TInfoRoutines.mobjinfo[Ord(LMobj._type)].translationname;
      LMobj.translationtable := nil;
    end
    else if THexenSaveData.LOADVERSION <= VERSION204 then
    begin
      TSerializer.P_UnpackRecordPrefix(TypeInfo(mobj_t), THexenSaveData.saveptr, LMobj, TypeInfo(mobj_t204));
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(mobj_t204)));

      LMobj.lightvalidcount := 0;
      LMobj.scale := FRACUNIT;
      LMobj.pushfactor := FRACUNIT div 4;
      LMobj.gravity := FRACUNIT;
      LMobj.flags3_ex := 0;
      LMobj.flags4_ex := 0;
      LMobj.rendervalidcount := 0;

      LMobj.mass := TInfoRoutines.mobjinfo[Ord(LMobj._type)].mass;
      LMobj.WeaveIndexXY := 0;
      LMobj.WeaveIndexZ := 0;
      LMobj.master := nil;

      LMobj.friction := ORIG_FRICTION;

      // version 207
      LMobj.painchance := TInfoRoutines.mobjinfo[Ord(LMobj._type)].painchance;
      LMobj.spriteDX := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDX;
      LMobj.spriteDY := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDY;
      LMobj.flags5_ex := 0;
      LMobj.flags6_ex := 0;
      LMobj.playerfollowtime := 0;
      LMobj.tracefollowtimestamp := 0;
      LMobj.tracex := 0;
      LMobj.tracey := 0;
      LMobj.tracez := 0;
      LMobj.infighting_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].infighting_group;
      LMobj.projectile_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].projectile_group;
      LMobj.splash_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].splash_group;
      LMobj.strafecount := 0;
      LMobj.bloodcolor := TInfoRoutines.mobjinfo[Ord(LMobj._type)].bloodcolor;
      LMobj.translationname := TInfoRoutines.mobjinfo[Ord(LMobj._type)].translationname;
      LMobj.translationtable := nil;
    end
    else if THexenSaveData.LOADVERSION <= VERSION205 then
    begin
      TSerializer.P_UnpackRecordPrefix(TypeInfo(mobj_t), THexenSaveData.saveptr, LMobj, TypeInfo(mobj_t205));
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(mobj_t205)));

      LMobj.mass := TInfoRoutines.mobjinfo[Ord(LMobj._type)].mass;
      LMobj.master := nil;

      LMobj.friction := ORIG_FRICTION;

      // version 207
      LMobj.painchance := TInfoRoutines.mobjinfo[Ord(LMobj._type)].painchance;
      LMobj.spriteDX := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDX;
      LMobj.spriteDY := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDY;
      LMobj.flags5_ex := 0;
      LMobj.flags6_ex := 0;
      LMobj.playerfollowtime := 0;
      LMobj.tracefollowtimestamp := 0;
      LMobj.tracex := 0;
      LMobj.tracey := 0;
      LMobj.tracez := 0;
      LMobj.infighting_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].infighting_group;
      LMobj.projectile_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].projectile_group;
      LMobj.splash_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].splash_group;
      LMobj.strafecount := 0;
      LMobj.bloodcolor := TInfoRoutines.mobjinfo[Ord(LMobj._type)].bloodcolor;
      LMobj.translationname := TInfoRoutines.mobjinfo[Ord(LMobj._type)].translationname;
      LMobj.translationtable := nil;
    end
    else if THexenSaveData.LOADVERSION <= VERSION206 then
    begin
      TSerializer.P_UnpackRecordPrefix(TypeInfo(mobj_t), THexenSaveData.saveptr, LMobj, TypeInfo(mobj_t206));
      TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(mobj_t206)));

      // version 207
      LMobj.painchance := TInfoRoutines.mobjinfo[Ord(LMobj._type)].painchance;
      LMobj.spriteDX := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDX;
      LMobj.spriteDY := TInfoRoutines.mobjinfo[Ord(LMobj._type)].spriteDY;
      LMobj.flags5_ex := 0;
      LMobj.flags6_ex := 0;
      LMobj.playerfollowtime := 0;
      LMobj.tracefollowtimestamp := 0;
      LMobj.tracex := 0;
      LMobj.tracey := 0;
      LMobj.tracez := 0;
      LMobj.infighting_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].infighting_group;
      LMobj.projectile_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].projectile_group;
      LMobj.splash_group := TInfoRoutines.mobjinfo[Ord(LMobj._type)].splash_group;
      LMobj.strafecount := 0;
      LMobj.bloodcolor := TInfoRoutines.mobjinfo[Ord(LMobj._type)].bloodcolor;
      LMobj.translationname := TInfoRoutines.mobjinfo[Ord(LMobj._type)].translationname;
      LMobj.translationtable := nil;
    end
    else // Unreachable code
      I_Error('UnarchiveMobjs(): Unsupported saved game version: %d', [THexenSaveData.LOADVERSION]);

    LMobj.thinker._function.acp1 := @TMobjBaseRoutines.P_MobjThinker;

    if LMobj.key < 1 then
      LMobj.key := TMobjList.P_GenGlobalMobjKey;
    TMobjList.P_NotifyMobjKey(LMobj);

    if Assigned(LMobj.customparams) then
    begin
      LMobj.customparams := nil;
      repeat
        TSerializer.P_UnpackRecord(TypeInfo(mobjcustomparam_t), THexenSaveData.saveptr, @LParm);
        TDelphiRoutines.incp(THexenSaveData.saveptr, TSerializer.P_RecordDiskSize(TypeInfo(mobjcustomparam_t)));
        TMobjParamRoutines.P_SetMobjCustomParam(LMobj, LParm.name, LParm.value);
      until not Assigned(LParm.next);
    end;

    RestoreMobj(LMobj);
    TTickRoutines.P_AddThinker(@LMobj.thinker);
  end;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      TGameSession.Players[LI].plinetarget := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(TGameSession.Players[LI].plinetarget));

  TMobjBaseRoutines.P_CreateTIDList;
  THexenMonsterActions.P_InitCreatureCorpseQueue(true); // true := scan for corpses
end;

//==============================================================================
//
// ArchiveThinkers
//
//==============================================================================
class procedure THexenSaveRoutines.ArchiveThinkers;
var
  LThinker: Pthinker_t;
  LInfo: PthinkInfo_t;
  LBuffer: array[0..MAX_THINKER_SIZE - 1] of byte;
begin
  StreamOutLong(ASEG_THINKERS);
  LThinker := TTickRoutines.P_ThinkerHead.next;
  while LThinker <> TTickRoutines.P_ThinkerHead do
  begin
    if @LThinker._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then // JVAL Speed up, leave out P_MobjThinker
    begin
      LInfo := @THexenSaveData.ThinkerInfo[0];
      while LInfo.tClass <> TC_NULL do
      begin
        if @LThinker._function.acp1 = @LInfo.thinkerFunc.acp1 then
        begin
          StreamOutByte(Ord(LInfo.tClass));
          TDelphiRoutines.memcpy(@LBuffer, LThinker, LInfo.size);
          if Assigned(LInfo.mangleFunc) then
          begin
            LInfo.mangleFunc(@LBuffer);
          end;
          StreamOutRecord(LInfo.typ, @LBuffer);
          break;
        end;
        inc(LInfo);
      end;
    end;
    LThinker := LThinker.next;
  end;
  // Add a termination marker
  StreamOutByte(Ord(TC_NULL));
end;

//==============================================================================
//
// UnarchiveThinkers
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveThinkers;
var
  LTClass: byte;
  LThinker: Pthinker_t;
  LInfo: PthinkInfo_t;
begin
  AssertSegment(ASEG_THINKERS);
  while GET_BYTE(@LTClass) <> byte(TC_NULL) do
  begin
    LInfo := @THexenSaveData.ThinkerInfo[0];
    while LInfo.tClass <> TC_NULL do
    begin
      if thinkClass_t(LTClass) = LInfo.tClass then
      begin
        LThinker := TZoneRoutines.Z_Malloc(LInfo.size, PU_LEVEL, nil);
        TSerializer.P_GetRecord(THexenSaveData.saveptr, LInfo.typ, LThinker);
        LThinker._function.acp1 := @LInfo.thinkerFunc.acp1;
        if Assigned(LInfo.restoreFunc) then
          LInfo.restoreFunc(LThinker);
        TTickRoutines.P_AddThinker(LThinker);
        break;
      end;
      inc(LInfo);
    end;
    if LInfo.tClass = TC_NULL then
      I_Error('UnarchiveThinkers: Unknown tClass %d in savegame', [LTClass]);
  end;
end;

//==============================================================================
//
// SV_ArchiveGlobalVariables
//
//==============================================================================
class procedure THexenSaveRoutines.SV_ArchiveGlobalVariables(const AVars: TGlobalVariablesList);
var
  LLen: integer;
  LPp: pointer;
  LPpt: pointer;
begin
  LLen := AVars.StructureSize;
  LPp := TDelphiRoutines.malloc(LLen + SizeOf(integer));
  PInteger(LPp)^ := LLen;
  LPpt := LPp;
  TDelphiRoutines.incp(pointer(LPpt), SizeOf(integer));
  AVars.SaveToBuffer(LPpt);
  StreamOutBuffer(LPp, LLen + SizeOf(integer));
  TDelphiRoutines.memfree(LPp, LLen + SizeOf(integer));
end;

//==============================================================================
//
// SV_UnArchiveGlobalVariables
//
//==============================================================================
class procedure THexenSaveRoutines.SV_UnArchiveGlobalVariables(const AVars: TGlobalVariablesList);
var
  LLen: integer;
begin
  if THexenSaveData.LOADVERSION < VERSION142 then
    Exit;

  LLen := PInteger(THexenSaveData.saveptr)^;
  TDelphiRoutines.incp(THexenSaveData.saveptr, SizeOf(integer));
  AVars.LoadFromBuffer(THexenSaveData.saveptr);
  TDelphiRoutines.incp(THexenSaveData.saveptr, LLen);
end;

//==============================================================================
//
// SV_ArchivePSMapScript
//
//==============================================================================
class procedure THexenSaveRoutines.SV_ArchivePSMapScript;
var
  LFname: string;
  LSz: Integer;
  LPp: pointer;
begin
  LFname := TTempFileRoutines.I_NewTempFile('mapscript' + TDelphiRoutines.itoa(Random(1000)));

  TScriptMainRoutines.PS_MapScriptSaveToFile(LFname);
  LSz := TDelphiRoutines.fsize(LFname);
  StreamOutLong(LSz);
  LPp := TDelphiRoutines.malloc(LSz);
  with TFile.Create(LFname, fOpenReadOnly) do
  try
    Read(LPp^, LSz);
  finally
    Free;
  end;
  TDelphiRoutines.fdelete(LFname);
  StreamOutBuffer(LPp, LSz);
  TDelphiRoutines.memfree(LPp, LSz);
end;

//==============================================================================
//
// SV_UnArchivePSMapScript
//
//==============================================================================
class procedure THexenSaveRoutines.SV_UnArchivePSMapScript;
var
  LFname: string;
  LSz: Integer;
begin
  if THexenSaveData.LOADVERSION < VERSION142 then
    Exit;

  LSz := PInteger(THexenSaveData.saveptr)^;
  TDelphiRoutines.incp(Pointer(THexenSaveData.saveptr), SizeOf(Integer));

  LFname := TTempFileRoutines.I_NewTempFile('mapscript' + TDelphiRoutines.itoa(Random(1000)));
  with TFile.Create(LFname, fCreate) do
  try
    Write(THexenSaveData.saveptr^, LSz);
  finally
    Free;
  end;
  TScriptMainRoutines.PS_MapScriptLoadFromFile(LFname);
  TDelphiRoutines.fdelete(LFname);
  TDelphiRoutines.incp(Pointer(THexenSaveData.saveptr), LSz);
end;

//==============================================================================
//
// SV_ArchiveOverlay
//
//==============================================================================
class procedure THexenSaveRoutines.SV_ArchiveOverlay;
var
  LBuf, LBuf1: pointer;
  LSz: integer;
begin
  LSz := TScriptOverlayImports.overlay.SaveSize;
  LBuf := TDelphiRoutines.malloc(LSz);
  LBuf1 := LBuf;
  TScriptOverlayImports.overlay.SaveToBuffer(Pointer(LBuf));
  StreamOutBuffer(LBuf1, LSz);
  TDelphiRoutines.memfree(LBuf1, LSz);
end;

//==============================================================================
//
// SV_UnArchiveOverlay
//
//==============================================================================
class procedure THexenSaveRoutines.SV_UnArchiveOverlay;
begin
  if THexenSaveData.LOADVERSION < VERSION142 then
    Exit;

  TScriptOverlayImports.overlay.LoadFromBuffer(Pointer(THexenSaveData.saveptr));
end;

//==============================================================================
//
// ArchiveScripts
//
//==============================================================================
class procedure THexenSaveRoutines.ArchiveScripts;
var
  LI: integer;
  LMapvars_buffer: TAcsMapVariables;
begin
  StreamOutLong(ASEG_SCRIPTS);
  for LI := 0 to TAcsScriptRoutines.P_ACSMachine.ScriptCount - 1 do
  begin
    StreamOutByte(Ord(TAcsScriptRoutines.P_ACSMachine.ScriptState[LI]));
    StreamOutWord(TAcsScriptRoutines.P_ACSMachine.ScriptWaitValue[LI]);
  end;
  LMapvars_buffer := TAcsScriptRoutines.P_ACSMachine.MapVariables;
  StreamOutBuffer(@LMapvars_buffer, SizeOf(LMapvars_buffer));
  SV_ArchiveGlobalVariables(TScriptGlobalImports.mapvars);
  SV_ArchivePSMapScript;
  SV_ArchiveOverlay;
end;

//==============================================================================
//
// UnarchiveScripts
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveScripts;
var
  LI: integer;
  LMapvars_buffer: TAcsMapVariables;
begin
  AssertSegment(ASEG_SCRIPTS);
  for LI := 0 to TAcsScriptRoutines.P_ACSMachine.ScriptCount - 1 do
  begin
    TAcsScriptRoutines.P_ACSMachine.ScriptState[LI] := TAcsScriptState(GET_BYTE);
    TAcsScriptRoutines.P_ACSMachine.ScriptWaitValue[LI] := GET_WORD;
  end;
  TDelphiRoutines.memcpy(@LMapvars_buffer, THexenSaveData.saveptr, SizeOf(LMapvars_buffer));
  TDelphiRoutines.incp(THexenSaveData.saveptr, SizeOf(LMapvars_buffer));
  TAcsScriptRoutines.P_ACSMachine.MapVariables := LMapvars_buffer;
  SV_UnArchiveGlobalVariables(TScriptGlobalImports.mapvars);
  SV_UnArchivePSMapScript;
  SV_UnArchiveOverlay;
end;

//==============================================================================
//
// ArchiveMisc
//
//==============================================================================
class procedure THexenSaveRoutines.ArchiveMisc;
var
  LIx: integer;
begin
  StreamOutLong(ASEG_MISC);
  for LIx := 0 to MAXPLAYERS - 1 do
    StreamOutLong(THexenActionState.localQuakeHappening[LIx]);
end;

//==============================================================================
//
// UnarchiveMisc
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveMisc;
var
  LIx: integer;
begin
  AssertSegment(ASEG_MISC);
  for LIx := 0 to MAXPLAYERS - 1 do
    THexenActionState.localQuakeHappening[LIx] := GET_LONG;
end;

//==============================================================================
//
// RemoveAllThinkers
//
//==============================================================================
class procedure THexenSaveRoutines.RemoveAllThinkers;
var
  LThinker: Pthinker_t;
  LNextThinker: Pthinker_t;
begin
  LThinker := TTickRoutines.P_ThinkerHead.next;
  while LThinker <> TTickRoutines.P_ThinkerHead do
  begin
    LNextThinker := LThinker.next;
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      TMobjBaseRoutines.P_RemoveMobj(Pmobj_t(LThinker));
    end
    else
    begin
      TZoneRoutines.Z_Free(LThinker);
    end;
    LThinker := LNextThinker;
  end;
  TTickRoutines.P_InitThinkers;
end;

//==============================================================================
//
// ArchiveSounds
//
//==============================================================================
class procedure THexenSaveRoutines.ArchiveSounds;
var
  LNode: Pseqnode_t;
  LSec: Psector_t;
  LDifference: integer;
  LI: integer;
begin
  StreamOutLong(ASEG_SOUNDS);

  // Save the sound sequences
  StreamOutLong(TSoundSequenceRoutines.ActiveSequences);
  LNode := TSoundSequenceRoutines.SequenceListHead;
  while Assigned(LNode) do
  begin
    StreamOutLong(LNode.sequence);
    StreamOutLong(LNode.delayTics);
    StreamOutLong(LNode.volume);
    StreamOutLong(TSoundSequenceRoutines.S_GetSequenceOffset(LNode.sequence, LNode.sequencePtr));
    StreamOutLong(LNode.currentSoundID);
    // not a for: with no polyobj the loop did not run and i was left with what the register had, so the
    // sound was saved as the one of a polyobj with a number at random (and the saved game did not load)
    LI := 0;
    while LI < TPolyobjRoutines.po_NumPolyobjs do
    begin
      if LNode.mobj = Pmobj_t(@TPolyobjRoutines.polyobjs[LI].startSpot) then
      begin
        break;
      end;
      inc(LI);
    end;
    if LI = TPolyobjRoutines.po_NumPolyobjs then
    begin // Sound is attached to a sector, not a polyobj
      LSec := TRendererMain.R_PointInSubsector(LNode.mobj.x, LNode.mobj.y).sector;
      LDifference := (NativeUInt(LSec) - NativeUInt(@TSetupBaseRoutines.sectors[0])) div SizeOf(sector_t);
      StreamOutLong(0); // 0 -- sector sound origin
    end
    else
    begin
      StreamOutLong(1); // 1 -- polyobj sound origin
      LDifference := LI;
    end;
    StreamOutLong(LDifference);
    LNode := LNode.next;
  end;
end;

//==============================================================================
//
// UnarchiveSounds
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchiveSounds;
var
  LI: integer;
  LNumSequences: integer;
  LSequence: integer;
  LDelayTics: integer;
  LVolume: integer;
  LSeqOffset: integer;
  LSoundID: integer;
  LPolySnd: integer;
  LSecNum: integer;
  LSndMobj: Pmobj_t;
  LStarted: integer;
begin
  AssertSegment(ASEG_SOUNDS);
  LStarted := 0;

  // Reload and restart all sound sequences
  LNumSequences := GET_LONG;
  LI := 0;
  while LI < LNumSequences do
  begin
    LSequence := GET_LONG;
    LDelayTics := GET_LONG;
    LVolume := GET_LONG;
    LSeqOffset := GET_LONG;

    LSoundID := GET_LONG;
    LPolySnd := GET_LONG;
    LSecNum := GET_LONG;
    inc(LI);
    // a game saved before the fix of ArchiveSounds may have a polyobj number at random: that sound is lost,
    // the game is not
    if LPolySnd = 0 then
    begin
      if (LSecNum < 0) or (LSecNum >= TSetupBaseRoutines.numsectors) then
      begin
        I_Warning('UnarchiveSounds(): sound sequence of sector %d skipped'#13#10, [LSecNum]);
        continue;
      end;
      LSndMobj := Pmobj_t(@TSetupBaseRoutines.sectors[LSecNum].soundorg);
    end
    else
    begin
      if (LSecNum < 0) or (LSecNum >= TPolyobjRoutines.po_NumPolyobjs) then
      begin
        I_Warning('UnarchiveSounds(): sound sequence of polyobj %d skipped'#13#10, [LSecNum]);
        continue;
      end;
      LSndMobj := Pmobj_t(@TPolyobjRoutines.polyobjs[LSecNum].startSpot);
    end;
    TSoundSequenceRoutines.S_StartSequence(LSndMobj, LSequence);
    TSoundSequenceRoutines.S_ChangeNodeData(LStarted, LSeqOffset, LDelayTics, LVolume, LSoundID);
    inc(LStarted);
  end;
end;

//==============================================================================
//
// ArchivePolyobjs
//
//==============================================================================
class procedure THexenSaveRoutines.ArchivePolyobjs;
var
  LI: integer;
begin
  StreamOutLong(ASEG_POLYOBJS);
  StreamOutLong(TPolyobjRoutines.po_NumPolyobjs);
  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    StreamOutLong(TPolyobjRoutines.polyobjs[LI].tag);
    StreamOutLong(TPolyobjRoutines.polyobjs[LI].angle);
    StreamOutLong(TPolyobjRoutines.polyobjs[LI].startSpot.x);
    StreamOutLong(TPolyobjRoutines.polyobjs[LI].startSpot.y);
  end;
end;

//==============================================================================
//
// UnarchivePolyobjs
//
//==============================================================================
class procedure THexenSaveRoutines.UnarchivePolyobjs;
var
  LI: integer;
  LDeltaX: fixed_t;
  LDeltaY: fixed_t;
begin
  AssertSegment(ASEG_POLYOBJS);
  if GET_LONG <> TPolyobjRoutines.po_NumPolyobjs then
  begin
    I_Error('UnarchivePolyobjs(): Bad polyobj count');
  end;
  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if GET_LONG <> TPolyobjRoutines.polyobjs[LI].tag then
    begin
      I_Error('UnarchivePolyobjs(): Invalid polyobj tag');
    end;
    TPolyobjRoutines.PO_RotatePolyobj(TPolyobjRoutines.polyobjs[LI].tag, angle_t(GET_LONG));
    LDeltaX := GET_LONG - TPolyobjRoutines.polyobjs[LI].startSpot.x;
    LDeltaY := GET_LONG - TPolyobjRoutines.polyobjs[LI].startSpot.y;
    TPolyobjRoutines.PO_MovePolyobj(TPolyobjRoutines.polyobjs[LI].tag, LDeltaX, LDeltaY);
    TPolyobjRoutines.polyobjs[LI].prevangle := TPolyobjRoutines.polyobjs[LI].angle; // Interpolation
    TPolyobjRoutines.polyobjs[LI].prevx := TPolyobjRoutines.polyobjs[LI].startSpot.x;
    TPolyobjRoutines.polyobjs[LI].prevy := TPolyobjRoutines.polyobjs[LI].startSpot.y;
  end;
end;

//==============================================================================
//
// ClearSaveSlot
//
// Deletes all save game files associated with a slot number.
//
//==============================================================================
class procedure THexenSaveRoutines.ClearSaveSlot(ASlot: integer);
var
  LI: integer;
  LFileName: string;
begin
  for LI := 1 to MAX_MAPS do
  begin
    TDelphiRoutines.sprintf(LFileName, _SAVEGAMEMAP, [THexenSaveRoutines.SAVEPATH, ASlot, TDelphiRoutines.IntToStrZfill(2, LI)]);
    LFileName := TArgvRoutines.M_SaveFileName(LFileName);
    TDelphiRoutines.fdelete(LFileName);
  end;
  TDelphiRoutines.sprintf(LFileName, _SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, ASlot]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  TDelphiRoutines.fdelete(LFileName);
  TDelphiRoutines.sprintf(LFileName, _SAVEGLOBALSNAME, [THexenSaveRoutines.SAVEPATH, ASlot]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  TDelphiRoutines.fdelete(LFileName);
end;

//==============================================================================
//
// CopySaveSlot
//
// Copies all the save game files from one slot to another.
//
//==============================================================================
class procedure THexenSaveRoutines.CopySaveSlot(ASourceSlot: integer; ADestSlot: integer);
var
  LI: integer;
  LSourceName: string;
  LDestName: string;
begin
  for LI := 1 to MAX_MAPS do
  begin
    TDelphiRoutines.sprintf(LSourceName, _SAVEGAMEMAP, [THexenSaveRoutines.SAVEPATH, ASourceSlot, TDelphiRoutines.IntToStrZfill(2, LI)]);
    LSourceName := TArgvRoutines.M_SaveFileName(LSourceName);
    if TDelphiRoutines.fexists(LSourceName) then
    begin
      TDelphiRoutines.sprintf(LDestName, _SAVEGAMEMAP, [THexenSaveRoutines.SAVEPATH, ADestSlot, TDelphiRoutines.IntToStrZfill(2, LI)]);
      LDestName := TArgvRoutines.M_SaveFileName(LDestName);
      TDelphiRoutines.CopyFile(LSourceName, LDestName);
    end;
  end;
  TDelphiRoutines.sprintf(LSourceName, _SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, ASourceSlot]);
  LSourceName := TArgvRoutines.M_SaveFileName(LSourceName);
  if TDelphiRoutines.fexists(LSourceName) then
  begin
    TDelphiRoutines.sprintf(LDestName, _SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, ADestSlot]);
    LDestName := TArgvRoutines.M_SaveFileName(LDestName);
    TDelphiRoutines.CopyFile(LSourceName, LDestName);
  end;
  TDelphiRoutines.sprintf(LSourceName, _SAVEGLOBALSNAME, [THexenSaveRoutines.SAVEPATH, ASourceSlot]);
  LSourceName := TArgvRoutines.M_SaveFileName(LSourceName);
  if TDelphiRoutines.fexists(LSourceName) then
  begin
    TDelphiRoutines.sprintf(LDestName, _SAVEGLOBALSNAME, [THexenSaveRoutines.SAVEPATH, ADestSlot]);
    LDestName := TArgvRoutines.M_SaveFileName(LDestName);
    TDelphiRoutines.CopyFile(LSourceName, LDestName);
  end;
end;

//==============================================================================
//
// SV_SaveMap
//
//==============================================================================
class procedure THexenSaveRoutines.SV_SaveMap(ASavePlayers: boolean);
var
  LFileName: string;
begin
  THexenSaveData.SavingPlayers := ASavePlayers;

  // Open the output file
  TDelphiRoutines.sprintf(LFileName, _SAVEGAMEMAP, [THexenSaveRoutines.SAVEPATH, BASE_SLOT, TDelphiRoutines.IntToStrZfill(2, TGameSession.GameMap)]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  OpenStreamOut(LFileName);

  // Place a header marker
  StreamOutLong(VERSION);

  // Write the level timer
  StreamOutLong(TTickRoutines.P_World.Time.LevelTime^);

  // Set the mobj archive numbers
  SetMobjArchiveNums;

  ArchiveWorld;
  ArchivePolyobjs;
  ArchiveMobjs;
  ArchiveThinkers;
  ArchiveScripts;
  ArchiveSounds;
  ArchiveMisc;

  // Place a termination marker
  StreamOutLong(ASEG_END);

  // Close the output file
  CloseStreamOut;
end;

//==============================================================================
//
// SV_SaveGame
//
//==============================================================================
class procedure THexenSaveRoutines.SV_SaveGame(ASlot: integer; const ADescription: string);
var
  LFileName: string;
  LVersionText: string;
  LWorldvars_buffer: TAcsWorldVariables;
  LAcsstore_buffer: TAcsStore;
begin
  // Open the output file
  TDelphiRoutines.sprintf(LFileName, THexenSaveRoutines._SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, BASE_SLOT]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  THexenSaveRoutines.OpenStreamOut(LFileName);

  // Write game save description
  THexenSaveRoutines.StreamOutString(ADescription);

  // Write version info
  LVersionText := HXS_VERSION_TEXT;
  THexenSaveRoutines.StreamOutString(LVersionText);

  P_ArchiveScreenShot;

  // Place a header marker
  THexenSaveRoutines.StreamOutLong(ASEG_GAME_HEADER);

  // Write current map and difficulty
  THexenSaveRoutines.StreamOutByte(TGameSession.GameMap);
  THexenSaveRoutines.StreamOutByte(Ord(TGameSession.GameSkill));

  // Write global script info
  LWorldvars_buffer := TAcsScriptRoutines.P_ACSMachine.WorldVariables;
  LAcsstore_buffer := TAcsScriptRoutines.P_ACSMachine.Store;
  THexenSaveRoutines.StreamOutBuffer(@LWorldvars_buffer, SizeOf(LWorldvars_buffer));
  THexenSaveRoutines.StreamOutBuffer(@LAcsstore_buffer, SizeOf(LAcsstore_buffer));

  THexenSaveRoutines.ArchivePlayers;

  // Place a termination marker
  THexenSaveRoutines.StreamOutLong(ASEG_END);

  // Close the output file
  THexenSaveRoutines.CloseStreamOut;

  // Save out the current map
  THexenSaveRoutines.SV_SaveMap(true); // true := save player info

  TDelphiRoutines.sprintf(LFileName, THexenSaveRoutines._SAVEGLOBALSNAME, [THexenSaveRoutines.SAVEPATH, BASE_SLOT]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  TScriptGlobalImports.worldvars.SaveToFile(LFileName);

  // Clear all save files at destination slot
  THexenSaveRoutines.ClearSaveSlot(ASlot);

  // Copy base slot to destination slot
  THexenSaveRoutines.CopySaveSlot(BASE_SLOT, ASlot);
end;

//==============================================================================
//
// SV_LoadMap
//
//==============================================================================
class procedure THexenSaveRoutines.SV_LoadMap;
var
  LFileName: string;
  LVer: integer;
begin
  // Load a base level
  TGameRoutines.G_InitNew(TGameSession.GameSkill, TGameSession.GameEpisode, TGameSession.GameMap);

  TDelphiRoutines.sprintf(LFileName, _SAVEGLOBALSNAME, [THexenSaveRoutines.SAVEPATH, BASE_SLOT]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  if TDelphiRoutines.fexists(LFileName) then
    TScriptGlobalImports.worldvars.LoadFromFile(LFileName);

  // Remove all thinkers
  RemoveAllThinkers;

  // Create the name
  TDelphiRoutines.sprintf(LFileName, _SAVEGAMEMAP, [THexenSaveRoutines.SAVEPATH, BASE_SLOT, TDelphiRoutines.IntToStrZfill(2, TGameSession.GameMap)]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);

  // Load the file
  SV_Files.ReadFile(LFileName, pointer(THexenSaveData.SaveBuffer));
  THexenSaveData.saveptr := THexenSaveData.SaveBuffer;

  LVer := GET_LONG;
  if LVer <> ASEG_MAP_HEADER then
    THexenSaveData.LOADVERSION := LVer
  else if THexenSaveData.LOADVERSION >= VERSION142 then
    THexenSaveData.LOADVERSION := VERSION141;

  // Read the level timer
  TTickRoutines.P_World.Time.LevelTime^ := GET_LONG;

  UnarchiveWorld;
  UnarchivePolyobjs;
  UnarchiveMobjs;
  UnarchiveThinkers;
  UnarchiveScripts;
  UnarchiveSounds;
  UnarchiveMisc;

  AssertSegment(ASEG_END);

  // Free mobj list and save buffer
  TZoneRoutines.Z_Free(THexenSaveData.MapMobjList);
  TZoneRoutines.Z_Free(THexenSaveData.SaveBuffer);
end;

//==============================================================================
//
// SV_LoadGame
//
//==============================================================================
class procedure THexenSaveRoutines.SV_LoadGame(ASlot: integer);
var
  LI: integer;
  LFileName: string;
  LPlayerBackup: array[0..MAXPLAYERS - 1] of player_t;
  LMobj: Pmobj_t;
  LVstring: string;
  LWorldvars_buffer: TAcsWorldVariables;
  LAcsstore_buffer: TAcsStore;
begin
  // Copy all needed save files to the base slot
  if ASlot <> BASE_SLOT then
  begin
    THexenSaveRoutines.ClearSaveSlot(BASE_SLOT);
    THexenSaveRoutines.CopySaveSlot(ASlot, BASE_SLOT);
  end;

  // Create the name
  TDelphiRoutines.sprintf(LFileName, THexenSaveRoutines._SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, BASE_SLOT]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);

  // Load the file
  THexenSaveRoutines.SV_Files.ReadFile(LFileName, pointer(THexenSaveData.SaveBuffer));

  THexenSaveData.saveptr := THexenSaveData.SaveBuffer;
  // Set the save pointer and skip the description field
  THexenSaveRoutines.GET_STRING; // Description

  // Check the version text
  LVstring := THexenSaveRoutines.GET_STRING;
  if LVstring = HXS_VERSION_TEXT_140 then
    THexenSaveData.LOADVERSION := VERSION140
  else if LVstring = HXS_VERSION_TEXT_141 then
    THexenSaveData.LOADVERSION := VERSION141
  else if LVstring = HXS_VERSION_TEXT_142 then
    THexenSaveData.LOADVERSION := VERSION142
  else if LVstring = HXS_VERSION_TEXT_203 then
    THexenSaveData.LOADVERSION := VERSION203
  else if LVstring = HXS_VERSION_TEXT_204 then
    THexenSaveData.LOADVERSION := VERSION204
  else if LVstring = HXS_VERSION_TEXT_205 then
    THexenSaveData.LOADVERSION := VERSION205
  else if LVstring = HXS_VERSION_TEXT_206 then
    THexenSaveData.LOADVERSION := VERSION206
  else if LVstring = HXS_VERSION_TEXT_207 then
    THexenSaveData.LOADVERSION := VERSION207
  else
  begin // Bad version
    I_Warning('SV_LoadGame(): Game is from unsupported version'#13#10);
    exit;
  end;

  P_UnArchiveScreenShot;

  THexenSaveRoutines.AssertSegment(ASEG_GAME_HEADER);

  TGameSession.GameEpisode := 1;
  TGameSession.GameMap := THexenSaveRoutines.GET_BYTE;
  TGameSession.GameSkill := skill_t(THexenSaveRoutines.GET_BYTE);
  TMainRoutines.defaultskill := Ord(TGameSession.GameSkill);

  // Read global script info
  TDelphiRoutines.memcpy(@LWorldvars_buffer, THexenSaveData.saveptr, SizeOf(LWorldvars_buffer));
  TDelphiRoutines.incp(THexenSaveData.saveptr, SizeOf(LWorldvars_buffer));
  TDelphiRoutines.memcpy(@LAcsstore_buffer, THexenSaveData.saveptr, SizeOf(LAcsstore_buffer));
  TDelphiRoutines.incp(THexenSaveData.saveptr, SizeOf(LAcsstore_buffer));
  TAcsScriptRoutines.P_ACSMachine.WorldVariables := LWorldvars_buffer;
  TAcsScriptRoutines.P_ACSMachine.Store := LAcsstore_buffer;

  // Read the player structures
  THexenSaveRoutines.UnarchivePlayers;

  THexenSaveRoutines.AssertSegment(ASEG_END);

  TZoneRoutines.Z_Free(THexenSaveData.SaveBuffer);

  // Save player structs
  for LI := 0 to MAXPLAYERS - 1 do
    LPlayerBackup[LI] := TGameSession.Players[LI];

  // Load the current map
  THexenSaveRoutines.SV_LoadMap;

  // Don't need the player mobj relocation info for load game
  TZoneRoutines.Z_Free(THexenSaveData.TargetPlayerAddrs);

  // Restore player structs
  TStatusBarRoutines.inv_ptr := 0;
  TStatusBarRoutines.curpos := 0;
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    LMobj := TGameSession.Players[LI].mo;
    TGameSession.Players[LI] := LPlayerBackup[LI];
    TGameSession.Players[LI].mo := LMobj;
    if LI = TGameSession.ConsolePlayer then
      TGameSession.Players[LI].readyArtifact := artitype_t(TGameSession.Players[LI].inventory[TStatusBarRoutines.inv_ptr]._type);
  end;
end;

//==============================================================================
//
// SV_UpdateRebornSlot
//
// Copies the base slot to the reborn slot.
//
//==============================================================================
class procedure THexenSaveRoutines.SV_UpdateRebornSlot;
begin
  THexenSaveRoutines.ClearSaveSlot(REBORN_SLOT);
  THexenSaveRoutines.CopySaveSlot(BASE_SLOT, REBORN_SLOT);
end;

//==============================================================================
//
// SV_ClearRebornSlot
//
//==============================================================================
class procedure THexenSaveRoutines.SV_ClearRebornSlot;
begin
  THexenSaveRoutines.ClearSaveSlot(REBORN_SLOT);
end;

//==============================================================================
//
// SV_MapTeleport
//
//==============================================================================
class procedure THexenSaveRoutines.SV_MapTeleport(AMap: integer; APosition: integer);
var
  LI: integer;
  LJ: integer;
  LFileName: string;
  LPlayerBackup: array[0..MAXPLAYERS - 1] of player_t;
  LTargetPlayerMobj: Pmobj_t;
  LMobj: Pmobj_t;
  LInventoryPtr: integer;
  LCurrentInvPos: integer;
  LRClass: boolean;
  LPlayerWasReborn: boolean;
  LOldWeaponowned: array[0..Ord(NUMWEAPONS) - 1] of boolean;
  LOldKeys: integer;
  LOldPieces: integer;
  LBestWeapon: integer;
begin
  LOldKeys := 0;
  LOldPieces := 0;

  if TGameSession.DeathMatch = 0 then
  begin
    if TMapInfoRoutines.P_GetMapCluster(TGameSession.GameMap) = TMapInfoRoutines.P_GetMapCluster(AMap) then
    begin // Same cluster - save map without saving player mobjs
      THexenSaveRoutines.SV_SaveMap(false);
    end
    else
    begin // Entering new cluster - clear base slot
      THexenSaveRoutines.ClearSaveSlot(BASE_SLOT);
    end;
  end;

  // Store player structs for later
  LRClass := TMainRoutines.randomclass;
  TMainRoutines.randomclass := false;
  for LI := 0 to MAXPLAYERS - 1 do
    LPlayerBackup[LI] := TGameSession.Players[LI];

  // Save some globals that get trashed during the load
  LInventoryPtr := TStatusBarRoutines.inv_ptr;
  LCurrentInvPos := TStatusBarRoutines.curpos;

  // Only SV_LoadMap uses TargetPlayerAddrs, so it's niled here
  // for the following check (player mobj redirection)
  THexenSaveData.TargetPlayerAddrs := nil;

  TGameSession.GameMap := AMap;
  TDelphiRoutines.sprintf(LFileName, THexenSaveRoutines._SAVEGAMEMAP, [THexenSaveRoutines.SAVEPATH, BASE_SLOT, TDelphiRoutines.IntToStrZfill(2, TGameSession.GameMap)]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  if (TGameSession.DeathMatch = 0) and TDelphiRoutines.fexists(LFileName) then
  begin // Unarchive map
    THexenSaveRoutines.SV_LoadMap;
  end
  else
  begin // New map
    TGameRoutines.G_InitNew(TGameSession.GameSkill, TGameSession.GameEpisode, TGameSession.GameMap);

    TDelphiRoutines.sprintf(LFileName, THexenSaveRoutines._SAVEGLOBALSNAME, [THexenSaveRoutines.SAVEPATH, BASE_SLOT]);
    LFileName := TArgvRoutines.M_SaveFileName(LFileName);
    if TDelphiRoutines.fexists(LFileName) then
      TScriptGlobalImports.worldvars.LoadFromFile(LFileName);

    // Destroy all freshly spawned players
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
        TMobjBaseRoutines.P_RemoveMobj(TGameSession.Players[LI].mo);
    end;
  end;

  // Restore player structs
  LTargetPlayerMobj := nil;
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
      continue;
    TGameSession.Players[LI] := LPlayerBackup[LI];
    TInterRoutines.P_ClearMessage(@TGameSession.Players[LI]);
    TGameSession.Players[LI].attacker := nil;
    TGameSession.Players[LI].poisoner := nil;

    if TGameSession.NetGame then
    begin
      if TGameSession.Players[LI].playerstate = PST_DEAD then
      begin // In a network game, force all players to be alive
        TGameSession.Players[LI].playerstate := PST_REBORN;
      end;
      if TGameSession.DeathMatch = 0 then
      begin // Cooperative net-play, retain keys and weapons
        LOldKeys := TGameSession.Players[LI].keys;
        LOldPieces := TGameSession.Players[LI].pieces;
        for LJ := 0 to Ord(NUMWEAPONS) - 1 do
          LOldWeaponowned[LJ] := TGameSession.Players[LI].weaponowned[LJ];
      end;
    end;
    LPlayerWasReborn := (TGameSession.Players[LI].playerstate = PST_REBORN);
    if TGameSession.DeathMatch <> 0 then
    begin
      TDelphiRoutines.memset(@TGameSession.Players[LI].frags, 0, SizeOf(TGameSession.Players[LI].frags));
      LMobj := TMobjBaseRoutines.P_SpawnMobj(TSetupBaseRoutines.playerstarts[0, LI].x * FRACUNIT,
                          TSetupBaseRoutines.playerstarts[0][LI].y * FRACUNIT,
                          0,
                          Ord(MT_PLAYER_FIGHTER));
      TGameSession.Players[LI].mo := LMobj;
      TGameRoutines.G_DeathMatchSpawnPlayer(LI);
      TMobjBaseRoutines.P_RemoveMobj(LMobj);
    end
    else
    begin
      TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.playerstarts[APosition, LI], @TSetupBaseRoutines.uplayerstarts[APosition, LI]);
    end;

    if LPlayerWasReborn and TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
    begin // Restore keys and weapons when reborn in co-op
      TGameSession.Players[LI].keys := LOldKeys;
      TGameSession.Players[LI].pieces := LOldPieces;
      LBestWeapon := 0;
      for LJ := 0 to Ord(NUMWEAPONS) - 1 do
      begin
        if LOldWeaponowned[LJ] then
        begin
          LBestWeapon := LJ;
          TGameSession.Players[LI].weaponowned[LJ] := true;
        end;
      end;
      TGameSession.Players[LI].mana[Ord(MANA_1)] := 25;
      TGameSession.Players[LI].mana[Ord(MANA_2)] := 25;
      if LBestWeapon <> 0 then
      begin // Bring up the best weapon
        TGameSession.Players[LI].pendingweapon := weapontype_t(LBestWeapon);
      end;
    end;

    if not Assigned(LTargetPlayerMobj) then
    begin // The poor sap
      LTargetPlayerMobj := TGameSession.Players[LI].mo;
    end;
  end;
  TMainRoutines.randomclass := LRClass;

  // Redirect anything targeting a player mobj
  if Assigned(THexenSaveData.TargetPlayerAddrs) then
  begin
    for LI := 0 to THexenSaveData.TargetPlayerCount - 1 do
      THexenSaveData.TargetPlayerAddrs[LI]^ := NativeInt(LTargetPlayerMobj);
    TZoneRoutines.Z_Free(THexenSaveData.TargetPlayerAddrs);
  end;

  // Destroy all things touching players
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] then
    begin
      TMapBaseRoutines.P_TeleportMove(TGameSession.Players[LI].mo, TGameSession.Players[LI].mo.x, TGameSession.Players[LI].mo.y);
    end;
  end;

  // Restore trashed globals
  TStatusBarRoutines.inv_ptr := LInventoryPtr;
  TStatusBarRoutines.curpos := LCurrentInvPos;

  // Launch waiting scripts
  if TGameSession.DeathMatch = 0 then
  begin
    TAcsScriptRoutines.P_CheckACSStore;
  end;

  // For single play, save immediately into the reborn slot
  if not TGameSession.NetGame then
    SV_SaveGame(REBORN_SLOT, REBORN_DESCRIPTION);
end;

//==============================================================================
//
// SV_GetRebornSlot
//
//==============================================================================
class function THexenSaveRoutines.SV_GetRebornSlot: integer;
begin
  result := REBORN_SLOT;
end;

//==============================================================================
//
// SV_RebornSlotAvailable
//
// Returns true if the reborn slot is available.
//
//==============================================================================
class function THexenSaveRoutines.SV_RebornSlotAvailable: boolean;
var
  LFileName: string;
begin
  TDelphiRoutines.sprintf(LFileName, THexenSaveRoutines._SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, REBORN_SLOT]);
  LFileName := TArgvRoutines.M_SaveFileName(LFileName);
  result := TDelphiRoutines.fexists(LFileName);
end;

//==============================================================================
//
// SV_InitBaseSlot
//
//==============================================================================
class procedure THexenSaveRoutines.SV_InitBaseSlot;
begin
  THexenSaveRoutines.ClearSaveSlot(BASE_SLOT);
end;

//==============================================================================
//
// SV_GetSaveGameName
//
//==============================================================================
class function THexenSaveRoutines.SV_GetSaveGameName(const ASlot: integer): string;
begin
  TDelphiRoutines.sprintf(result, THexenSaveRoutines._SAVEGAMENAME, [THexenSaveRoutines.SAVEPATH, ASlot]);
  result := TArgvRoutines.M_SaveFileName(result);
end;

//==============================================================================
//
// SV_GetSaveGameDescription
//
//==============================================================================
class function THexenSaveRoutines.SV_GetSaveGameDescription(const ASlot: integer): string;
var
  LFilename: string;
  LF: file;
  LB: byte;
begin
  LFilename := SV_GetSaveGameName(ASlot);
  result := '';
  if TDelphiRoutines.fexists(LFilename) then
  begin
    AssignFile(LF, LFilename);
    reset(LF, 1);
    LB := 255;
    while LB <> 0 do
    begin
      BlockRead(LF, LB, SizeOf(byte));
      if LB <> 0 then
        result := result + Chr(LB);
    end;
  end;
end;

//==============================================================================
//
// P_ArchiveScreenShot
//
//==============================================================================
class procedure THexenSaveRoutines.P_ArchiveScreenShot;
var
  LI: integer;
begin
  for LI := 0 to MNSCREENSHOT_MAGIC_SIZE - 1 do
    THexenSaveRoutines.StreamOutByte(TScreenshotMenuState.mn_screenshotbuffer.header[LI]);
  for LI := 0 to MN_SCREENSHOTSIZE - 1 do
    THexenSaveRoutines.StreamOutByte(TScreenshotMenuState.mn_screenshotbuffer.data[LI]);
end;

//==============================================================================
//
// P_UnArchiveScreenShot
//
//==============================================================================
class procedure THexenSaveRoutines.P_UnArchiveScreenShot;
begin
  // Nothing to do, just inc the buffer
  if THexenSaveData.LOADVERSION >= VERSION206 then
    THexenSaveData.saveptr := pointer(NativeInt(THexenSaveData.saveptr) + SizeOf(menuscreenbuffer_t));
end;

end.
