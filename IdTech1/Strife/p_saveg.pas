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
//    Savegame I/O, archiving, persistence.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_saveg;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Platform.Intf,
  d_delphi,
  d_player,
  p_mobj_h,
  psi_globals;

//==============================================================================
// P_ArchivePlayers
//
// Persistent storage/archiving.
// These are the load / save game routines.
//
//==============================================================================
procedure P_ArchivePlayers;

//==============================================================================
//
// P_UnArchivePlayers
//
//==============================================================================
procedure P_UnArchivePlayers(AUserload: boolean);

//==============================================================================
//
// P_ArchiveWorld
//
//==============================================================================
procedure P_ArchiveWorld;

//==============================================================================
//
// P_UnArchiveWorld
//
//==============================================================================
procedure P_UnArchiveWorld;

//==============================================================================
//
// P_ArchiveThinkers
//
//==============================================================================
procedure P_ArchiveThinkers;

//==============================================================================
//
// P_UnArchiveThinkers
//
//==============================================================================
procedure P_UnArchiveThinkers;

//==============================================================================
//
// P_ArchiveSpecials
//
//==============================================================================
procedure P_ArchiveSpecials;

//==============================================================================
//
// P_UnArchiveSpecials
//
//==============================================================================
procedure P_UnArchiveSpecials;

//==============================================================================
//
// P_ArchiveMapVariables
//
//==============================================================================
procedure P_ArchiveMapVariables;

//==============================================================================
//
// P_ArchiveWorldVariables
//
//==============================================================================
procedure P_ArchiveWorldVariables(const AFname: string);

//==============================================================================
//
// P_UnArchiveMapVariables
//
//==============================================================================
procedure P_UnArchiveMapVariables;

//==============================================================================
//
// P_UnArchiveWorldVariables
//
//==============================================================================
procedure P_UnArchiveWorldVariables(const AFname: string);

//==============================================================================
//
// P_ArchivePSMapScript
//
//==============================================================================
procedure P_ArchivePSMapScript;

//==============================================================================
//
// P_UnArchivePSMapScript
//
//==============================================================================
procedure P_UnArchivePSMapScript;

//==============================================================================
//
// P_ArchiveOverlay
//
//==============================================================================
procedure P_ArchiveOverlay;

//==============================================================================
//
// P_UnArchiveOverlay
//
//==============================================================================
procedure P_UnArchiveOverlay;

//==============================================================================
//
// P_ArchiveScreenShot
//
//==============================================================================
procedure P_ArchiveScreenShot(const AFname: string);

//==============================================================================
//
// P_DeclareSaveRecords
//
//==============================================================================
procedure P_DeclareSaveRecords;

var
  save_p: PByteArray;
  savegameversion: integer;
  savegameversionhack: integer;

//==============================================================================
//
// P_ConfigureFiles
// The files, given by the composition root
//
//==============================================================================
procedure P_ConfigureFiles(const AFiles: IEngineFiles);

type
  /// <summary>
  ///   The routines of this unit as static methods with the text of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface. The old names stay in the interface as one line delegates.
  /// </summary>
  TSaveGameRoutines = class sealed
  strict private
    class function P_Files: IEngineFiles; static;
    class procedure PADSAVEP; static;
    class procedure P_UnArchiveWorld206; static;
    class function P_UnArchiveOldPmobj(const AMobj: Pmobj_t): boolean; static;
    class procedure P_ArchiveGlobalVariables(const AVars: TGlobalVariablesList; var ASp: PBytearray); static;
    class procedure P_UnArchiveGlobalVariables(const AVars: TGlobalVariablesList; var ASp: PBytearray); static;
  public
    /// <summary>Writes the players in the game to the save buffer.</summary>
    class procedure P_ArchivePlayers; static;
    /// <summary>Reads the players back from the save buffer.</summary>
    class procedure P_UnArchivePlayers(AUserload: boolean); static;
    /// <summary>Writes the sectors, lines and sides of the map to the save buffer.</summary>
    class procedure P_ArchiveWorld; static;
    /// <summary>Reads the sectors, lines and sides of the map back from the save buffer.</summary>
    class procedure P_UnArchiveWorld; static;
    /// <summary>Writes the map objects to the save buffer.</summary>
    class procedure P_ArchiveThinkers; static;
    /// <summary>Removes the current thinkers and reads the saved map objects.</summary>
    class procedure P_UnArchiveThinkers; static;
    /// <summary>Writes the thinkers of the sector specials to the save buffer.</summary>
    class procedure P_ArchiveSpecials; static;
    /// <summary>Reads the thinkers of the sector specials back from the save buffer.</summary>
    class procedure P_UnArchiveSpecials; static;
    /// <summary>Writes the map variables to the save buffer.</summary>
    class procedure P_ArchiveMapVariables; static;
    /// <summary>Writes the world variables to the file of the saved game.</summary>
    class procedure P_ArchiveWorldVariables(const AFname: string); static;
    /// <summary>Reads the map variables back from the save buffer.</summary>
    class procedure P_UnArchiveMapVariables; static;
    /// <summary>Reads the world variables from the file of the saved game.</summary>
    class procedure P_UnArchiveWorldVariables(const AFname: string); static;
    /// <summary>Writes the state of the map script to the save buffer.</summary>
    class procedure P_ArchivePSMapScript; static;
    /// <summary>Reads the state of the map script back from the save buffer.</summary>
    class procedure P_UnArchivePSMapScript; static;
    /// <summary>Writes the script overlay to the save buffer.</summary>
    class procedure P_ArchiveOverlay; static;
    /// <summary>Reads the script overlay back from the save buffer.</summary>
    class procedure P_UnArchiveOverlay; static;
    /// <summary>Writes the picture of the saved game.</summary>
    class procedure P_ArchiveScreenShot(const AFname: string); static;
    /// <summary>Declares the records that a saved game keeps whole, with their layout on disk.</summary>
    class procedure P_DeclareSaveRecords; static;
    /// <summary>Sets the file services used by the saved games (composition root).</summary>
    class procedure P_ConfigureFiles(const AFiles: IEngineFiles); static;
  end;

implementation

uses
  doomdef,
  d_ticcmd,
  d_think,
  g_game,
  m_fixed,
  m_misc,
  mn_screenshot,
  info_h,
  info,
  i_system,
  i_tmp,
  p_3dfloors,
  p_acs,
  p_local,    // JVAL: sector gravity (VERSION 204)
  p_playertrace,
  p_pspr_h,
  DelphiDoom.Serializer.Intf,
  p_serializer,
  p_setup,
  p_mobj,
  p_mobjlist,
  p_tick,
  p_maputl,
  DelphiDoom.Engine.World.FrictionPushers,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_ceilng,
  p_doors,
  p_floor,
  p_plats,
  p_lights,
  p_scroll,
  p_params,
  p_levelinfo,
  p_udmf,
  po_man,
  ps_main,
  psi_overlay,
  r_defs,
  r_data,
  r_colormaps,
  r_translations,
  sv_strife,
  udmf_ceilng,
  udmf_doors,
  udmf_floor,
  udmf_lights,
  udmf_plats,
  w_wad,
  z_zone;

var
  // given by the composition root
  p_files_ref: IEngineFiles = nil;

type
  thinkerclass_t = (tc_end, tc_mobj);

type
  specials_e = (
    tc_ceiling,
    tc_door,
    tc_slidingdoor,
    tc_floor,
    tc_plat,
    tc_flash,
    tc_strobe,
    tc_glow,
    tc_scroll,
    tc_friction,    // phares 3/18/98:  new friction effect thinker
    tc_pusher,      // phares 3/22/98:  new push/pull effect thinker
    tc_fireflicker, // JVAL 20171211
    tc_elevator,    //jff 2/22/98 new elevator type thinker
    tc_endspecials206,
    tch_movefloor,
    tch_platraise,
    tch_moveceiling,
    tch_light,
    tch_verticaldoor,
    tch_phase,
    tch_interpretacs,
    tch_rotatepoly,
    tch_buildpillar,
    tch_movepoly,
    tch_polydoor,
    tch_floorwaggle,
    tc_endspecials
  );

procedure P_ArchivePlayers;
begin
  TSaveGameRoutines.P_ArchivePlayers;
end;

procedure P_UnArchivePlayers(AUserload: boolean);
begin
  TSaveGameRoutines.P_UnArchivePlayers(AUserload);
end;

procedure P_ArchiveWorld;
begin
  TSaveGameRoutines.P_ArchiveWorld;
end;

procedure P_UnArchiveWorld;
begin
  TSaveGameRoutines.P_UnArchiveWorld;
end;

procedure P_ArchiveThinkers;
begin
  TSaveGameRoutines.P_ArchiveThinkers;
end;

procedure P_UnArchiveThinkers;
begin
  TSaveGameRoutines.P_UnArchiveThinkers;
end;

procedure P_ArchiveSpecials;
begin
  TSaveGameRoutines.P_ArchiveSpecials;
end;

procedure P_UnArchiveSpecials;
begin
  TSaveGameRoutines.P_UnArchiveSpecials;
end;

procedure P_ArchiveMapVariables;
begin
  TSaveGameRoutines.P_ArchiveMapVariables;
end;

procedure P_ArchiveWorldVariables(const AFname: string);
begin
  TSaveGameRoutines.P_ArchiveWorldVariables(AFname);
end;

procedure P_UnArchiveMapVariables;
begin
  TSaveGameRoutines.P_UnArchiveMapVariables;
end;

procedure P_UnArchiveWorldVariables(const AFname: string);
begin
  TSaveGameRoutines.P_UnArchiveWorldVariables(AFname);
end;

procedure P_ArchivePSMapScript;
begin
  TSaveGameRoutines.P_ArchivePSMapScript;
end;

procedure P_UnArchivePSMapScript;
begin
  TSaveGameRoutines.P_UnArchivePSMapScript;
end;

procedure P_ArchiveOverlay;
begin
  TSaveGameRoutines.P_ArchiveOverlay;
end;

procedure P_UnArchiveOverlay;
begin
  TSaveGameRoutines.P_UnArchiveOverlay;
end;

procedure P_ArchiveScreenShot(const AFname: string);
begin
  TSaveGameRoutines.P_ArchiveScreenShot(AFname);
end;

procedure P_DeclareSaveRecords;
begin
  TSaveGameRoutines.P_DeclareSaveRecords;
end;

procedure P_ConfigureFiles(const AFiles: IEngineFiles);
begin
  TSaveGameRoutines.P_ConfigureFiles(AFiles);
end;

//==============================================================================
//
// P_DeclareSaveRecords
//
// The records that a saved game keeps whole. On disk they have the layout of the
// 32 bit program (a pointer is 4 bytes): see P_ConfigureSaveRecords. A field whose
// type has no name and holds pointers, or comes before a pointer, is described here.
//
//==============================================================================
class procedure TSaveGameRoutines.P_DeclareSaveRecords;
var
  LRecs: IDiskLayouts;
begin
  LRecs := P_SaveRecords;
  LRecs.DescribeArray(TypeInfo(acs_t), 'vars', TypeInfo(integer), Length(Pacs_t(nil).vars));
  LRecs.DescribeArray(TypeInfo(player_t), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t121), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t122), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t203), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t205), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t206), 'psprites', TypeInfo(pspdef_t), Ord(NUMPSPRITES));
  LRecs.DescribeArray(TypeInfo(player_t121), 'mapstate', TypeInfo(boolean), 40);

  LRecs.Declare(TypeInfo(acs_t));
  LRecs.Declare(TypeInfo(ceiling_t));
  LRecs.Declare(TypeInfo(elevator_t));
  LRecs.Declare(TypeInfo(fireflicker_t));
  LRecs.Declare(TypeInfo(floormove_t));
  LRecs.Declare(TypeInfo(floormove_t206));
  LRecs.Declare(TypeInfo(floorWaggle_t));
  LRecs.Declare(TypeInfo(friction_t));
  LRecs.Declare(TypeInfo(glow_t));
  LRecs.Declare(TypeInfo(light_t));
  LRecs.Declare(TypeInfo(lightflash_t));
  LRecs.Declare(TypeInfo(mobj_t120));
  LRecs.Declare(TypeInfo(mobj_t121));
  LRecs.Declare(TypeInfo(mobj_t204));
  LRecs.Declare(TypeInfo(mobj_t205));
  LRecs.Declare(TypeInfo(mobj_t206));
  LRecs.Declare(TypeInfo(mobjcustomparam_t));
  LRecs.Declare(TypeInfo(phase_t));
  LRecs.Declare(TypeInfo(pillar_t));
  LRecs.Declare(TypeInfo(plat_t));
  LRecs.Declare(TypeInfo(player_t));
  LRecs.Declare(TypeInfo(player_t121));
  LRecs.Declare(TypeInfo(player_t122));
  LRecs.Declare(TypeInfo(player_t203));
  LRecs.Declare(TypeInfo(player_t205));
  LRecs.Declare(TypeInfo(player_t206));
  LRecs.Declare(TypeInfo(playertracehistory_t));
  LRecs.Declare(TypeInfo(polydoor_t));
  LRecs.Declare(TypeInfo(polyevent_t));
  LRecs.Declare(TypeInfo(pusher_t));
  LRecs.Declare(TypeInfo(scroll_t));
  LRecs.Declare(TypeInfo(slidedoor_t));
  LRecs.Declare(TypeInfo(strobe_t));
  LRecs.Declare(TypeInfo(vldoor_t));
end;

//==============================================================================
//
// P_ConfigureFiles
//
//==============================================================================
class procedure TSaveGameRoutines.P_ConfigureFiles(const AFiles: IEngineFiles);
begin
  p_files_ref := AFiles;
end;

//==============================================================================
//
// P_Files
//
//==============================================================================
class function TSaveGameRoutines.P_Files: IEngineFiles;
begin
  if not Assigned(p_files_ref) then
    I_Error('P_ConfigureFiles() was not called: the files are missing');
  result := p_files_ref;
end;

//==============================================================================
// PADSAVEP
//
// Pads save_p to a 4-byte boundary
//  so that the load/save works on SGI&Gecko.
//
//==============================================================================
class procedure TSaveGameRoutines.PADSAVEP;
begin
  if savegameversion < VERSION122 then
    save_p := PByteArray(NativeInt(save_p) + ((4 - (NativeInt(save_p) and 3) and 3)));
end;

//==============================================================================
//
// P_ArchivePlayers
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchivePlayers;
var
  LI: integer;
  LJ: integer;
  LDest: Pplayer_t;
begin
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
      continue;

    TSaveGameRoutines.PADSAVEP;

    LDest := P_ReserveRecord(pointer(save_p), TypeInfo(player_t), @TGameSession.Players[LI]);
    for LJ := 0 to Ord(NUMPSPRITES) - 1 do
      if Assigned(LDest.psprites[LJ].state) then
        LDest.psprites[LJ].state := Pstate_t(TDelphiRoutines.pDiff(LDest.psprites[LJ].state, @states[0], SizeOf(LDest.psprites[LJ].state^)));
    if Assigned(LDest.lastdialogtalker) then
      LDest.lastdialogtalker := Pmobj_t(LDest.lastdialogtalker.key);
    if Assigned(LDest.plinetarget) then
      LDest.plinetarget := Pmobj_t(LDest.plinetarget.key);

    // JVAL: 20211224 - Save player history
    P_PutRecord(pointer(save_p), TypeInfo(playertracehistory_t), @playerhistory[LI]);
  end;

  // the copies of the records go to their places in the buffer
  P_CommitRecords;
end;

//==============================================================================
//
// P_UnArchivePlayers
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchivePlayers(AUserload: boolean);
var
  LI: integer;
  LJ: integer;
begin
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
      continue;

    TSaveGameRoutines.PADSAVEP;

    if savegameversion >= VERSION207 then
    begin
      if AUserload then
        P_UnpackRecord(TypeInfo(player_t), save_p, @TGameSession.Players[LI]);
      TDelphiRoutines.incp(pointer(save_p), P_RecordDiskSize(TypeInfo(player_t)));
    end
    else if savegameversion >= VERSION206 then
    begin
      if AUserload then
      begin
        P_UnpackRecordPrefix(TypeInfo(player_t), save_p, @TGameSession.Players[LI], TypeInfo(player_t206));

        // version 207
        TGameSession.Players[LI].oldcrouch := 0;
        TGameSession.Players[LI].lastongroundtime := 0;
        TGameSession.Players[LI].lastautocrouchtime := 0;
        TGameSession.Players[LI].crouchheight := 0;
        TGameSession.Players[LI].plinetarget := nil;
        TGameSession.Players[LI].pcrosstic := 0;
        TGameSession.Players[LI].nextfire := 0;
      end;
      TDelphiRoutines.incp(pointer(save_p), P_RecordDiskSize(TypeInfo(player_t206)));
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
    end
    else if savegameversion >= VERSION204 then
    begin
      if AUserload then
      begin
        P_UnpackRecordPrefix(TypeInfo(player_t), save_p, @TGameSession.Players[LI], TypeInfo(player_t205));

        TGameSession.Players[LI].nextoof := 0;
        TGameSession.Players[LI].lastdialogtalker := nil;
        if TGameSession.Players[LI].quaketics > 0 then
          TGameSession.Players[LI].quakeintensity := FRACUNIT
        else
          TGameSession.Players[LI].quakeintensity := 0;

        // version 207
        TGameSession.Players[LI].oldcrouch := 0;
        TGameSession.Players[LI].lastongroundtime := 0;
        TGameSession.Players[LI].lastautocrouchtime := 0;
        TGameSession.Players[LI].crouchheight := 0;
        TGameSession.Players[LI].plinetarget := nil;
        TGameSession.Players[LI].pcrosstic := 0;
        TGameSession.Players[LI].nextfire := 0;
      end;
      TDelphiRoutines.incp(pointer(save_p), P_RecordDiskSize(TypeInfo(player_t205)));
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
    end
    else if savegameversion = VERSION203 then
    begin
      if AUserload then
      begin
        P_UnpackRecordPrefix(TypeInfo(player_t), save_p, @TGameSession.Players[LI], TypeInfo(player_t203));

        TGameSession.Players[LI].nextoof := 0;
        TGameSession.Players[LI].lastdialogtalker := nil;
        if TGameSession.Players[LI].quaketics > 0 then
          TGameSession.Players[LI].quakeintensity := FRACUNIT
        else
          TGameSession.Players[LI].quakeintensity := 0;

        // version 207
        TGameSession.Players[LI].oldcrouch := 0;
        TGameSession.Players[LI].lastongroundtime := 0;
        TGameSession.Players[LI].lastautocrouchtime := 0;
        TGameSession.Players[LI].crouchheight := 0;
        TGameSession.Players[LI].plinetarget := nil;
        TGameSession.Players[LI].pcrosstic := 0;
        TGameSession.Players[LI].nextfire := 0;
      end;
      TDelphiRoutines.incp(pointer(save_p), P_RecordDiskSize(TypeInfo(player_t203)));
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
    end
    else if savegameversion = VERSION122 then
    begin
      if AUserload then
      begin
        P_UnpackRecordPrefix(TypeInfo(player_t), save_p, @TGameSession.Players[LI], TypeInfo(player_t122));
        TGameSession.Players[LI].laddertics := 0;
        TGameSession.Players[LI].viewbob := TGameSession.Players[LI].bob;
        TGameSession.Players[LI].slopetics := 0; // JVAL: Slopes
        TGameSession.Players[LI].oldviewz := TGameSession.Players[LI].viewz;
        TGameSession.Players[LI].teleporttics := 0;
        TGameSession.Players[LI].quaketics := 0;
        TGameSession.Players[LI].lookdir16 := TGameSession.Players[LI].lookdir * 16;
        Pticcmd_t202(@TGameSession.Players[LI].cmd)^ := TGameSession.Players[LI].cmd202;
        TGameSession.Players[LI].cmd.lookupdown16 := TGameSession.Players[LI].cmd.lookupdown * 256;
        TGameSession.Players[LI].nextoof := 0;
        TGameSession.Players[LI].lastdialogtalker := nil;
        TGameSession.Players[LI].quakeintensity := 0;

        // version 207
        TGameSession.Players[LI].oldcrouch := 0;
        TGameSession.Players[LI].lastongroundtime := 0;
        TGameSession.Players[LI].lastautocrouchtime := 0;
        TGameSession.Players[LI].crouchheight := 0;
        TGameSession.Players[LI].plinetarget := nil;
        TGameSession.Players[LI].pcrosstic := 0;
        TGameSession.Players[LI].nextfire := 0;
      end;
      TDelphiRoutines.incp(pointer(save_p), P_RecordDiskSize(TypeInfo(player_t122)));
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
    end
    else if savegameversion <= VERSION121 then
    begin
      if AUserload then
      begin
        P_UnpackRecordPrefix(TypeInfo(player_t), save_p, @TGameSession.Players[LI], TypeInfo(player_t121));
        TGameSession.Players[LI].laddertics := 0;
        TGameSession.Players[LI].viewbob := TGameSession.Players[LI].bob;
        TGameSession.Players[LI].slopetics := 0; // JVAL: Slopes
        TGameSession.Players[LI].oldviewz := TGameSession.Players[LI].viewz;
        TGameSession.Players[LI].teleporttics := 0;
        TGameSession.Players[LI].quaketics := 0;
        TGameSession.Players[LI].lookdir16 := TGameSession.Players[LI].lookdir * 16;
        Pticcmd_t202(@TGameSession.Players[LI].cmd)^ := TGameSession.Players[LI].cmd202;
        TGameSession.Players[LI].cmd.lookupdown16 := TGameSession.Players[LI].cmd.lookupdown * 256;
        TGameSession.Players[LI].nextoof := 0;
        TGameSession.Players[LI].lastdialogtalker := nil;
        TGameSession.Players[LI].quakeintensity := 0;

        // version 207
        TGameSession.Players[LI].oldcrouch := 0;
        TGameSession.Players[LI].lastongroundtime := 0;
        TGameSession.Players[LI].lastautocrouchtime := 0;
        TGameSession.Players[LI].crouchheight := 0;
        TGameSession.Players[LI].plinetarget := nil;
        TGameSession.Players[LI].pcrosstic := 0;
        TGameSession.Players[LI].nextfire := 0;
      end;
      TDelphiRoutines.incp(pointer(save_p), P_RecordDiskSize(TypeInfo(player_t121)));
      TPlayerTraceRoutines.P_ClearPlayerHistory(@TGameSession.Players[LI]);
    end
    else
      I_Error('P_UnArchivePlayers(): Unsupported saved game version: %d', [savegameversion]);

    // will be set when unarc thinker
    TGameSession.Players[LI].mo := nil;
    TGameSession.Players[LI]._message := '';
    TGameSession.Players[LI].attacker := nil;

    if AUserload then
      for LJ := 0 to Ord(NUMPSPRITES) - 1 do
        if Assigned(TGameSession.Players[LI].psprites[LJ].state) then
          TGameSession.Players[LI].psprites[LJ].state := @states[NativeInt(TGameSession.Players[LI].psprites[LJ].state)];

    // JVAL: 202111224 - Load player history
    if savegameversion >= VERSION207 then
    begin
      P_GetRecord(pointer(save_p), TypeInfo(playertracehistory_t), @playerhistory[LI]);
    end;
  end;
end;

//==============================================================================
//
// P_ArchiveWorld
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveWorld;
var
  LI: integer;
  LJ: integer;
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: Pside_t;
  LLevelinf: Plevelinfo_t;

  procedure _put_char8(const AC8: char8_t);
  var
    LIi: integer;
    LB: byte;
  begin
    for LIi := 0 to 7 do
    begin
      LB := Ord(AC8[LIi]);
      save_p[0] := LB;
      save_p := @save_p[1];
      if LB = 0 then
        break;
    end;
  end;

begin
  LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(TGameSession.GameMap));
  _put_char8(LLevelinf.musname);
  _put_char8(LLevelinf.skyflat);

  // do sectors
  LI := 0;
  while LI < numsectors do
  begin
    LSec := Psector_t(@sectors[LI]);
    save_p := @save_p[SectorSerializer.SaveToMem(save_p, LSec, $FFFF)];

    _put_char8(flats[LSec.floorpic].name);
    _put_char8(flats[LSec.ceilingpic].name);

    for LJ := 0 to LSec.num_saffectees - 1 do
    begin
      PInteger(save_p)^ := LSec.saffectees[LJ];
      save_p := @save_p[4];
    end;

    inc(LI);
  end;

  // do lines
  LI := 0;
  while LI < numlines do
  begin
    LLi := Pline_t(@lines[LI]);

    save_p := @save_p[LineSerializer.SaveToMem(save_p, LLi, $FFFF)];

    inc(LI);
  end;

  // do sides
  LI := 0;
  while LI < numsides do
  begin
    LSi := @sides[LI];

    save_p := @save_p[SideSerializer.SaveToMem(save_p, LSi, $FFFF)];

    _put_char8(R_NameForSideTexture(LSi.toptexture));
    _put_char8(R_NameForSideTexture(LSi.bottomtexture));
    _put_char8(R_NameForSideTexture(LSi.midtexture));

    inc(LI);
  end;

  // JVAL: 20220216 - Polyobjs
  PInteger(save_p)^ := po_NumPolyobjs;
  save_p := @save_p[4];
  for LI := 0 to po_NumPolyobjs - 1 do
  begin
    PInteger(save_p)^ := polyobjs[LI].tag;
    save_p := @save_p[4];
    PLongWord(save_p)^ := polyobjs[LI].angle;
    save_p := @save_p[4];
    PInteger(save_p)^ := polyobjs[LI].startSpot.x;
    save_p := @save_p[4];
    PInteger(save_p)^ := polyobjs[LI].startSpot.y;
    save_p := @save_p[4];
  end;
end;

//==============================================================================
//
// P_UnArchiveWorld206
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveWorld206;
var
  LI: integer;
  LJ: integer;
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: Pside_t;
  LGet: PSmallIntArray;
  LLevelinf: Plevelinfo_t;
begin
  LGet := PSmallIntArray(save_p);

  if savegameversion >= VERSION205 then
  begin
    LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(TGameSession.GameMap));
    LLevelinf.musname := Pchar8_t(LGet)^;
    LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];
    LLevelinf.skyflat := Pchar8_t(LGet)^;
    LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];
  end;

  // do sectors
  LI := 0;
  while LI < numsectors do
  begin
    LSec := Psector_t(@sectors[LI]);

    if savegameversion <= VERSION121 then
    begin
      LSec.floorheight := LGet[0] * FRACUNIT;
      LGet := @LGet[1];
      LSec.ceilingheight := LGet[0] * FRACUNIT;
      LGet := @LGet[1];
      LSec.floorpic := LGet[0];
      LGet := @LGet[1];
      LSec.ceilingpic := LGet[0];
      LGet := @LGet[1];
    end
    else
    begin
      LSec.floorheight := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.ceilingheight := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.floorpic := R_FlatNumForName(Pchar8_t(LGet)^);
      LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];
      LSec.ceilingpic := R_FlatNumForName(Pchar8_t(LGet)^);
      LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];
    end;

    LSec.lightlevel := LGet[0];
    LGet := @LGet[1];
    LSec.special := LGet[0]; // needed?
    LGet := @LGet[1];
    LSec.tag := LGet[0]; // needed?
    LGet := @LGet[1];
    LSec.floordata := nil;
    LSec.ceilingdata := nil;
    LSec.lightingdata := nil;
    LSec.soundtarget := nil;

    if savegameversion <= VERSION121 then
    begin
      LSec.floor_xoffs := LGet[0] * FRACUNIT;
      LGet := @LGet[1];
      LSec.floor_yoffs := LGet[0] * FRACUNIT;
      LGet := @LGet[1];
      LSec.ceiling_xoffs := LGet[0] * FRACUNIT;
      LGet := @LGet[1];
      LSec.ceiling_yoffs := LGet[0] * FRACUNIT;
      LGet := @LGet[1];
      LSec.midsec := -1;
      LSec.midline := -1;
    end
    else
    begin
      LSec.floor_xoffs := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.floor_yoffs := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.ceiling_xoffs := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.ceiling_yoffs := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.renderflags := PLongWord(LGet)^;
      LGet := @LGet[2];
      LSec.flags := PLongWord(LGet)^;
      LGet := @LGet[2];
      LSec.midsec := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.midline := PInteger(LGet)^;
      LGet := @LGet[2];
    end;

    // JVAL: sector gravity (VERSION 204)
    if savegameversion >= VERSION204 then
    begin
      LSec.gravity := PInteger(LGet)^;
      LGet := @LGet[2];
    end
    else
      LSec.gravity := GRAVITY;

    // JVAL: 20200221 - Texture angle
    if savegameversion > VERSION205 then
    begin
      LSec.floorangle := PLongWord(LGet)^;
      LGet := @LGet[2];
      LSec.flooranglex := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.floorangley := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.ceilingangle := PLongWord(LGet)^;
      LGet := @LGet[2];
      LSec.ceilinganglex := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.ceilingangley := PInteger(LGet)^;
      LGet := @LGet[2];

      // JVAL: 20200522 - Slope values
      LSec.fa := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.fb := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.fd := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.fic := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.ca := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.cb := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.cd := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
      LSec.cic := Pfloat(LGet)^;
      LGet := @LGet[SizeOf(float) div 2];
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

    if savegameversion >= VERSION122 then
    begin
      LSec.num_saffectees := PInteger(LGet)^;
      LGet := @LGet[2];
      LSec.saffectees := Z_Realloc(LSec.saffectees, LSec.num_saffectees * SizeOf(integer), PU_LEVEL, nil);
      for LJ := 0 to LSec.num_saffectees - 1 do
      begin
        LSec.saffectees[LJ] := PInteger(LGet)^;
        LGet := @LGet[2];
      end;
    end;

    LSec.moreids := [];
    if TDelphiRoutines.IsIntegerInRange(LSec.tag, 0, 255) then
      Include(LSec.moreids, LSec.tag);
    LSec.seqType := 0;
    LSec.lightninglightlevel := 255;
    LSec.windthrust := 0;
    LSec.windangle := 0;

    LSec.touching_thinglist := nil;
    LSec.floordata := nil;
    LSec.ceilingdata := nil;
    LSec.lightingdata := nil;
    LSec.soundtarget := nil;
    LSec.specialdata := nil;
    LSec.iSectorID := LI; // JVAL: 3d Floors
    inc(LI);
  end;

  // do lines
  LI := 0;
  while LI < numlines do
  begin
    LLi := Pline_t(@lines[LI]);
    LLi.flags := LGet[0];
    LGet := @LGet[1];
    LLi.special := LGet[0];
    LGet := @LGet[1];
    LLi.tag := LGet[0];
    LGet := @LGet[1];
    if savegameversion >= VERSION122 then
    begin
      LLi.renderflags := PLongWord(LGet)^;
      LGet := @LGet[2];
    end;

    LLi.arg1 := 0;
    LLi.arg2 := 0;
    LLi.arg3 := 0;
    LLi.arg4 := 0;
    LLi.arg5 := 0;
    LLi.activators := 0;
    LLi.moreids := [];
    if TDelphiRoutines.IsIntegerInRange(LLi.tag, 0, 255) then
      Include(LLi.moreids, LLi.tag);

    for LJ := 0 to 1 do
    begin
      if LLi.sidenum[LJ] = -1 then
        continue;
      LSi := @sides[LLi.sidenum[LJ]];

      if savegameversion <= VERSION121 then
      begin
        LSi.textureoffset := LGet[0] * FRACUNIT;
        LGet := @LGet[1];
        LSi.rowoffset := LGet[0] * FRACUNIT;
        LGet := @LGet[1];
        LSi.toptexture := LGet[0];
        LGet := @LGet[1];
        LSi.bottomtexture := LGet[0];
        LGet := @LGet[1];
        LSi.midtexture := LGet[0];
        LGet := @LGet[1];
      end
      else
      begin
        LSi.textureoffset := PInteger(LGet)^;
        LGet := @LGet[2];
        LSi.rowoffset := PInteger(LGet)^;
        LGet := @LGet[2];

        LSi.toptexture := R_SafeTextureNumForName(Pchar8_t(LGet)^);
        if LSi.toptexture = 0 then
          LSi.toptexture := -1 - TRendererColormaps.R_CustomColorMapForName(Pchar8_t(LGet)^);
        LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];

        LSi.bottomtexture := R_SafeTextureNumForName(Pchar8_t(LGet)^);
        if LSi.bottomtexture = 0 then
          LSi.bottomtexture := -1 - TRendererColormaps.R_CustomColorMapForName(Pchar8_t(LGet)^);
        LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];

        LSi.midtexture := R_SafeTextureNumForName(Pchar8_t(LGet)^);
        if LSi.midtexture = 0 then
          LSi.midtexture := -1 - TRendererColormaps.R_CustomColorMapForName(Pchar8_t(LGet)^);
        LGet := @LGet[SizeOf(char8_t) div SizeOf(SmallInt)];
      end;

      LSi.toptextureoffset := 0;
      LSi.bottomtextureoffset := 0;
      LSi.midtextureoffset := 0;
      LSi.toprowoffset := 0;
      LSi.bottomrowoffset := 0;
      LSi.midrowoffset := 0;
      LSi.flags := 0;

    end;
    inc(LI);
  end;
  save_p := PByteArray(LGet);
end;

//==============================================================================
//
// P_UnArchiveWorld
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveWorld;
var
  LI: integer;
  LJ: integer;
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: Pside_t;
  LLevelinf: Plevelinfo_t;
  LDeltaX: fixed_t;
  LDeltaY: fixed_t;
  LTex: char8_t;

  function _get_char8: char8_t;
  var
    LIi: integer;
    LCh: AnsiChar;
  begin
    for LIi := 0 to 7 do
      result[LIi] := #0;
    for LIi := 0 to 7 do
    begin
      LCh := AnsiChar(save_p[0]);
      result[LIi] := LCh;
      save_p := @save_p[1];
      if LCh = #0 then
        break;
    end;
  end;

begin
  if savegameversion <= VERSION206 then
  begin
    TSaveGameRoutines.P_UnArchiveWorld206;
    exit;
  end;

  LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(TGameSession.GameMap));
  LLevelinf.musname := _get_char8;
  LLevelinf.skyflat := _get_char8;

  // do sectors
  LI := 0;
  while LI < numsectors do
  begin
    LSec := Psector_t(@sectors[LI]);

    save_p := @save_p[SectorSerializer.LoadFromMem(save_p, LSec, $FFFF)];

    LSec.floorpic := R_FlatNumForName(string(_get_char8));
    LSec.ceilingpic := R_FlatNumForName(string(_get_char8));

    LSec.saffectees := Z_Realloc(LSec.saffectees, LSec.num_saffectees * SizeOf(integer), PU_LEVEL, nil);
    for LJ := 0 to LSec.num_saffectees - 1 do
    begin
      LSec.saffectees[LJ] := PInteger(save_p)^;
      save_p := @save_p[4];
    end;

    LSec.touching_thinglist := nil;
    LSec.floordata := nil;
    LSec.ceilingdata := nil;
    LSec.lightingdata := nil;
    LSec.specialdata := nil;
    LSec.soundtarget := nil;
    LSec.iSectorID := LI; // JVAL: 3d Floors

    inc(LI);
  end;

  // do lines
  LI := 0;
  while LI < numlines do
  begin
    LLi := Pline_t(@lines[LI]);

    save_p := @save_p[LineSerializer.LoadFromMem(save_p, LLi, $FFFF)];

    inc(LI);
  end;

  // do lines
  LI := 0;
  while LI < numsides do
  begin
    LSi := Pside_t(@sides[LI]);

    save_p := @save_p[SideSerializer.LoadFromMem(save_p, LSi, $FFFF)];

    LTex := _get_char8;
    LSi.toptexture := R_SafeTextureNumForName(string(LTex));
    if LSi.toptexture = 0 then
      LSi.toptexture := -1 - TRendererColormaps.R_CustomColorMapForName(string(LTex));

    LTex := _get_char8;
    LSi.bottomtexture := R_SafeTextureNumForName(string(LTex));
    if LSi.bottomtexture = 0 then
      LSi.bottomtexture := -1 - TRendererColormaps.R_CustomColorMapForName(string(LTex));

    LTex := _get_char8;
    LSi.midtexture := R_SafeTextureNumForName(string(LTex));
    if LSi.midtexture = 0 then
      LSi.midtexture := -1 - TRendererColormaps.R_CustomColorMapForName(string(LTex));

    inc(LI);
  end;

  // JVAL: 20220216 - Polyobjs
  if PInteger(save_p)^ <> po_NumPolyobjs then
    I_Error('P_UnArchiveWorld(): Invalid number of polyobjs (%d should be %d)', [PInteger(save_p)^, po_NumPolyobjs]);
  save_p := @save_p[4];
  for LI := 0 to po_NumPolyobjs - 1 do
  begin
    if PInteger(save_p)^ <> polyobjs[LI].tag then
      I_Error('P_UnArchiveWorld(): Invalid polyobj tag');
    save_p := @save_p[4];
    TPolyobjRoutines.PO_RotatePolyobj(polyobjs[LI].tag, PLongWord(save_p)^);
    save_p := @save_p[4];
    LDeltaX := PInteger(save_p)^ - polyobjs[LI].startSpot.x;
    save_p := @save_p[4];
    LDeltaY := PInteger(save_p)^ - polyobjs[LI].startSpot.y;
    save_p := @save_p[4];
    TPolyobjRoutines.PO_MovePolyobj(polyobjs[LI].tag, LDeltaX, LDeltaY);
    polyobjs[LI].prevangle := polyobjs[LI].angle; // Interpolation
    polyobjs[LI].prevx := polyobjs[LI].startSpot.x;
    polyobjs[LI].prevy := polyobjs[LI].startSpot.y;
  end;
end;

//
// Thinkers
//
//==============================================================================
//
// P_ArchiveThinkers
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveThinkers;
var
  LTh: Pthinker_t;
  LMobj: Pmobj_t;
  LParm: Pmobjcustomparam_t;
begin
  // save off the current thinkers
  LTh := TTickRoutines.P_ThinkerHead.next;
  while LTh <> TTickRoutines.P_ThinkerHead do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      save_p[0] := Ord(tc_mobj);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;

      LMobj := Pmobj_t(LTh);
      save_p := @save_p[MobjSerializer.SaveToMem(save_p, LMobj, $FFFF)];

      LParm := LMobj.customparams;
      while Assigned(LParm) do
      begin
        P_ReserveRecord(pointer(save_p), TypeInfo(mobjcustomparam_t), LParm);
        LParm := LParm.next;
      end;
    end;
    LTh := LTh.next;
  end;

  // add a terminating marker
  save_p[0] := Ord(tc_end);
  save_p := @save_p[1];

  // the copies of the records go to their places in the buffer
  P_CommitRecords;
end;

//==============================================================================
//
// P_UnArchiveOldPmobj
//
//==============================================================================
class function TSaveGameRoutines.P_UnArchiveOldPmobj(const AMobj: Pmobj_t): boolean;
var
  LMobj206: mobj_t206;
  LMobj: Pmobj_t206;
  LM: TDMemoryStream;
begin
  TDelphiRoutines.ZeroMemory(AMobj, SizeOf(mobj_t));
  TDelphiRoutines.ZeroMemory(@LMobj206, SizeOf(mobj_t206));
  LMobj := @LMobj206;
  if savegameversion = VERSION206 then
  begin
    if savegameversionhack = 0 then
    begin
      P_GetRecord(pointer(save_p), TypeInfo(mobj_t206), LMobj);
    end
    else
    begin
      P_GetRecordPrefix(pointer(save_p), TypeInfo(mobj_t206), LMobj, TypeInfo(mobj_t205));

      // version 206
      LMobj.mass := mobjinfo[Ord(LMobj._type)].mass;
      LMobj.args[0] := 0;
      LMobj.args[1] := 0;
      LMobj.args[2] := 0;
      LMobj.args[3] := 0;
      LMobj.args[4] := 0;
      LMobj.special := 0;
      LMobj.master := nil;
      LMobj.WeaveIndexXY := 0;
      LMobj.WeaveIndexZ := 0;
    end;

    result := true;
  end
  else if savegameversion >= VERSION205 then
  begin
    P_GetRecordPrefix(pointer(save_p), TypeInfo(mobj_t206), LMobj, TypeInfo(mobj_t205));

    // version 206
    LMobj.mass := mobjinfo[Ord(LMobj._type)].mass;
    LMobj.args[0] := 0;
    LMobj.args[1] := 0;
    LMobj.args[2] := 0;
    LMobj.args[3] := 0;
    LMobj.args[4] := 0;
    LMobj.special := 0;
    LMobj.master := nil;
    LMobj.WeaveIndexXY := 0;
    LMobj.WeaveIndexZ := 0;

    result := true;
  end
  else if savegameversion >= VERSION122 then
  begin
    P_GetRecordPrefix(pointer(save_p), TypeInfo(mobj_t206), LMobj, TypeInfo(mobj_t204));

    LMobj.lightvalidcount := 0;
    LMobj.scale := FRACUNIT;
    LMobj.pushfactor := FRACUNIT div 4;
    LMobj.gravity := FRACUNIT;
    LMobj.flags3_ex := 0;
    LMobj.flags4_ex := 0;
    LMobj.rendervalidcount := 0;

    // version 206
    LMobj.mass := mobjinfo[Ord(LMobj._type)].mass;
    LMobj.args[0] := 0;
    LMobj.args[1] := 0;
    LMobj.args[2] := 0;
    LMobj.args[3] := 0;
    LMobj.args[4] := 0;
    LMobj.special := 0;
    LMobj.master := nil;
    LMobj.WeaveIndexXY := 0;
    LMobj.WeaveIndexZ := 0;

    result := true;
  end
  else if savegameversion = VERSION121 then
  begin
    P_GetRecordPrefix(pointer(save_p), TypeInfo(mobj_t206), LMobj, TypeInfo(mobj_t121));

    LMobj.dropitem := 0;

    LMobj.lightvalidcount := 0;
    LMobj.scale := FRACUNIT;
    LMobj.pushfactor := FRACUNIT div 4;
    LMobj.gravity := FRACUNIT;
    LMobj.flags3_ex := 0;
    LMobj.flags4_ex := 0;
    LMobj.rendervalidcount := 0;

    // version 206
    LMobj.mass := mobjinfo[Ord(LMobj._type)].mass;
    LMobj.args[0] := 0;
    LMobj.args[1] := 0;
    LMobj.args[2] := 0;
    LMobj.args[3] := 0;
    LMobj.args[4] := 0;
    LMobj.special := 0;
    LMobj.master := nil;
    LMobj.WeaveIndexXY := 0;
    LMobj.WeaveIndexZ := 0;

    result := true;
  end
  else if savegameversion = VERSION120 then
  begin
    P_GetRecordPrefix(pointer(save_p), TypeInfo(mobj_t206), LMobj, TypeInfo(mobj_t120));

    LMobj.prevx := LMobj.x;
    LMobj.prevy := LMobj.y;
    LMobj.prevz := LMobj.z;
    LMobj.nextx := LMobj.x;
    LMobj.nexty := LMobj.y;
    LMobj.nextz := LMobj.z;
    LMobj.prevangle := LMobj.angle;
    LMobj.nextangle := LMobj.angle;
    LMobj.intrplcnt := 0;

    LMobj.dropitem := 0;

    LMobj.lightvalidcount := 0;
    LMobj.scale := FRACUNIT;
    LMobj.pushfactor := FRACUNIT div 4;
    LMobj.gravity := FRACUNIT;
    LMobj.flags3_ex := 0;
    LMobj.flags4_ex := 0;
    LMobj.rendervalidcount := 0;

    // version 206
    LMobj.mass := mobjinfo[Ord(LMobj._type)].mass;
    LMobj.args[0] := 0;
    LMobj.args[1] := 0;
    LMobj.args[2] := 0;
    LMobj.args[3] := 0;
    LMobj.args[4] := 0;
    LMobj.special := 0;
    LMobj.master := nil;
    LMobj.WeaveIndexXY := 0;
    LMobj.WeaveIndexZ := 0;

    result := true;
  end
  else
    result := false;
  if result then
  begin
    LM := TDMemoryStream.Create;
    MobjSerializer206.SaveToStream(LM, LMobj, $FFFF);
    MobjSerializer.LoadFromMem(LM.Memory, AMobj, LM.Size);
    LM.Free;
  end;
end;

//==============================================================================
//
// P_UnArchiveThinkers
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveThinkers;
var
  LI: integer;
  LTclass: byte;
  LCurrentthinker: Pthinker_t;
  LNext: Pthinker_t;
  LMobj: Pmobj_t;
  LParm: mobjcustomparam_t;
begin
  // remove all the current thinkers
  LCurrentthinker := TTickRoutines.P_ThinkerHead.next;
  while LCurrentthinker <> TTickRoutines.P_ThinkerHead do
  begin
    LNext := LCurrentthinker.next;

    if @LCurrentthinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      TMobjBaseRoutines.P_RemoveMobj(Pmobj_t(LCurrentthinker))
    else
      Z_Free(LCurrentthinker);

    LCurrentthinker := LNext;
  end;
  TTickRoutines.P_InitThinkers;

  // read in saved thinkers
  while true do
  begin
    LTclass := save_p[0];
    save_p := @save_p[1];
    case LTclass of
      Ord(tc_end):
        begin
          if savegameversion <> VERSION120 then
          begin
            LCurrentthinker := TTickRoutines.P_ThinkerHead.next;
            while LCurrentthinker <> TTickRoutines.P_ThinkerHead do
            begin
              LNext := LCurrentthinker.next;

              if @LCurrentthinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
              begin
                Pmobj_t(LCurrentthinker).target := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(Pmobj_t(LCurrentthinker).target));
                Pmobj_t(LCurrentthinker).tracer := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(Pmobj_t(LCurrentthinker).tracer));
                Pmobj_t(LCurrentthinker).master := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(Pmobj_t(LCurrentthinker).master));
              end;

              LCurrentthinker := LNext;
            end;

            for LI := 0 to MAXPLAYERS - 1 do
              if TGameSession.PlayerInGame[LI] then
              begin
                if Assigned(TGameSession.Players[LI].lastdialogtalker) then
                  TGameSession.Players[LI].lastdialogtalker := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(TGameSession.Players[LI].lastdialogtalker));
                if Assigned(TGameSession.Players[LI].plinetarget) then
                  TGameSession.Players[LI].plinetarget := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(TGameSession.Players[LI].plinetarget));
              end;
          end;
          exit; // end of list
        end;

      Ord(tc_mobj):
        begin
          TSaveGameRoutines.PADSAVEP;
          LMobj := Z_Malloc(SizeOf(mobj_t), PU_LEVEL, nil);

          if savegameversion >= VERSION207 then
            save_p := @save_p[MobjSerializer.LoadFromMem(save_p, LMobj, $FFFF)]
          else if not TSaveGameRoutines.P_UnArchiveOldPmobj(LMobj) then
            I_Error('P_UnArchiveThinkers(): Unsupported saved game version: %d', [savegameversion]);

          LMobj.validcount := 0;
          LMobj.lightvalidcount := 0;
          LMobj.rendervalidcount := 0;

          if LMobj.key < 1 then
            LMobj.key := TMobjList.P_GenGlobalMobjKey;
          TMobjList.P_NotifyMobjKey(LMobj);

          LMobj.state := @states[NativeInt(LMobj.state)];
          LMobj.prevstate := @states[NativeInt(LMobj.prevstate)];
          if savegameversion <= VERSION120 then
          begin
            LMobj.target := nil;
            LMobj.tracer := nil;
            LMobj.master := nil;
          end;
          LMobj.touching_sectorlist := nil;

          if Assigned(LMobj.customparams) then
          begin
            LMobj.customparams := nil;
            repeat
              P_GetRecord(pointer(save_p), TypeInfo(mobjcustomparam_t), @LParm);
              TMobjParamRoutines.P_SetMobjCustomParam(LMobj, LParm.name, LParm.value);
            until not Assigned(LParm.next);
          end;

          if Assigned(LMobj.player) then
          begin
            LMobj.player := @TGameSession.Players[NativeInt(LMobj.player) - 1];

            Pplayer_t(LMobj.player).mo := LMobj;
          end;

          R_InitMobjTranslation(LMobj);
          TMapUtilRoutines.P_SetThingPosition(LMobj);
          LMobj.info := @mobjinfo[Ord(LMobj._type)];
          LMobj.floorz := T3dFloorRoutines.P_3dFloorHeight(LMobj);
          LMobj.ceilingz := T3dFloorRoutines.P_3dCeilingHeight(LMobj);
          @LMobj.thinker._function.acp1 := @TMobjBaseRoutines.P_MobjThinker;
          TTickRoutines.P_AddThinker(@LMobj.thinker);
        end;
      else
        I_Error('P_UnArchiveThinkers(): Unknown tclass %d in savegame', [LTclass]);
    end;
  end;
end;

//
// P_ArchiveSpecials
//
//==============================================================================
// P_ArchiveSpecials
//
// Things to handle:
//
// T_MoveCeiling, (ceiling_t: sector_t * swizzle), - active list
// T_VerticalDoor, (vldoor_t: sector_t * swizzle),
// T_MoveFloor, (floormove_t: sector_t * swizzle),
// T_LightFlash, (lightflash_t: sector_t * swizzle),
// T_StrobeFlash, (strobe_t: sector_t *),
// T_Glow, (glow_t: sector_t *),
// T_PlatRaise, (plat_t: sector_t *), - active list
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveSpecials;
var
  LTh: Pthinker_t;
  LTh1: Pthinker_t;
  LCeiling: Pceiling_t;
  LDoor: Pvldoor_t;
  LSdoor: Pslidedoor_t;
  LFloor: Pfloormove_t;
  LPlat: Pplat_t;
  LFlash: Plightflash_t;
  LStrobe: Pstrobe_t;
  LGlow: Pglow_t;
  LFlicker: Pfireflicker_t;
  LElevator: Pelevator_t;
  LLight: Plight_t;
  LPhase: Pphase_t;
  LAcs: Pacs_t;
  LPillar: Ppillar_t;
  LFloorwaggle: PfloorWaggle_t;
  LI: integer;

  function _savesector(const ASec: Psector_t): Psector_t;
  begin
    if Assigned(ASec) then
      result := Psector_t(TDelphiRoutines.pDiff(LDoor.sector, sectors, SizeOf(sector_t)))
    else
      result := Psector_t(-1);
  end;

begin
  // save off the current thinkers
  LTh1 := TTickRoutines.P_ThinkerHead.next;
  while LTh1 <> TTickRoutines.P_ThinkerHead do
  begin
    LTh := LTh1;
    LTh1 := LTh1.next;
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      continue;

    if not Assigned(LTh._function.acv) then
    begin
      if TTickRoutines.P_World.ActiveCeilings.Contains(LTh) then
      begin
        save_p[0] := Ord(tc_ceiling);
        save_p := @save_p[1];
        TSaveGameRoutines.PADSAVEP;
        LCeiling := P_ReserveRecord(pointer(save_p), TypeInfo(ceiling_t), LTh);
        LCeiling.sector := Psector_t(TDelphiRoutines.pDiff(LCeiling.sector, sectors, SizeOf(sector_t)));
        continue;
      end;

      // JVAL: 20220218 - Handle hactiveceilings
      if TTickRoutines.P_World.UdmfCeilings.Contains(LTh) then
      begin
        save_p[0] := Ord(tch_moveceiling);
        save_p := @save_p[1];
        TSaveGameRoutines.PADSAVEP;
        LCeiling := P_ReserveRecord(pointer(save_p), TypeInfo(ceiling_t), LTh);
        LCeiling.sector := _savesector(LCeiling.sector);
      end;

      continue;
    end;

    if @LTh._function.acp1 = @TCeilingRoutines.T_MoveCeiling then
    begin
      save_p[0] := Ord(tc_ceiling);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LCeiling := P_ReserveRecord(pointer(save_p), TypeInfo(ceiling_t), LTh);
      LCeiling.sector := Psector_t(TDelphiRoutines.pDiff(LCeiling.sector, sectors, SizeOf(sector_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TDoorRoutines.T_VerticalDoor then
    begin
      save_p[0] := Ord(tc_door);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LDoor := P_ReserveRecord(pointer(save_p), TypeInfo(vldoor_t), LTh);
      LDoor.sector := Psector_t(TDelphiRoutines.pDiff(LDoor.sector, sectors, SizeOf(sector_t)));
      if not Assigned(LDoor.line) then
        LDoor.line := Pline_t(-1)
      else
        LDoor.line := Pline_t(TDelphiRoutines.pDiff(LDoor.line, lines, SizeOf(line_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TDoorRoutines.T_SlidingDoor then
    begin
      save_p[0] := Ord(tc_slidingdoor);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LSdoor := P_ReserveRecord(pointer(save_p), TypeInfo(slidedoor_t), LTh);
      LSdoor.frontsector := Psector_t(TDelphiRoutines.pDiff(LSdoor.frontsector, sectors, SizeOf(sector_t)));
      if not Assigned(LSdoor.line1) then
        LSdoor.line1 := Pline_t(-1)
      else
        LSdoor.line1 := Pline_t(TDelphiRoutines.pDiff(LSdoor.line1, lines, SizeOf(line_t)));
      if not Assigned(LSdoor.line2) then
        LSdoor.line2 := Pline_t(-1)
      else
        LSdoor.line2 := Pline_t(TDelphiRoutines.pDiff(LSdoor.line2, lines, SizeOf(line_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TFloorRoutines.T_MoveFloor then
    begin
      save_p[0] := Ord(tc_floor);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LFloor := P_ReserveRecord(pointer(save_p), TypeInfo(floormove_t), LTh);
      LFloor.sector := Psector_t(TDelphiRoutines.pDiff(LFloor.sector, sectors, SizeOf(sector_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TPlatRoutines.T_PlatRaise then
    begin
      save_p[0] := Ord(tc_plat);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LPlat := P_ReserveRecord(pointer(save_p), TypeInfo(plat_t), LTh);
      LPlat.sector := Psector_t(TDelphiRoutines.pDiff(LPlat.sector, sectors, SizeOf(sector_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TLightRoutines.T_LightFlash then
    begin
      save_p[0] := Ord(tc_flash);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LFlash := P_ReserveRecord(pointer(save_p), TypeInfo(lightflash_t), LTh);
      LFlash.sector := Psector_t(TDelphiRoutines.pDiff(LFlash.sector, sectors, SizeOf(sector_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TLightRoutines.T_StrobeFlash then
    begin
      save_p[0] := Ord(tc_strobe);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LStrobe := P_ReserveRecord(pointer(save_p), TypeInfo(strobe_t), LTh);
      LStrobe.sector := Psector_t(TDelphiRoutines.pDiff(LStrobe.sector, sectors, SizeOf(sector_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TLightRoutines.T_Glow then
    begin
      save_p[0] := Ord(tc_glow);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LGlow := P_ReserveRecord(pointer(save_p), TypeInfo(glow_t), LTh);
      LGlow.sector := Psector_t(TDelphiRoutines.pDiff(LGlow.sector, sectors, SizeOf(sector_t)));
      continue;
    end;

    if @LTh._function.acp1 = @TScrollRoutines.T_Scroll then
    begin
      save_p[0] := Ord(tc_scroll);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      P_ReserveRecord(pointer(save_p), TypeInfo(scroll_t), LTh);
      continue;
    end;

    if @LTh._function.acp1 = @TFrictionPusherRoutines.T_Friction then
    begin
      save_p[0] := Ord(tc_friction);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      P_ReserveRecord(pointer(save_p), TypeInfo(friction_t), LTh);
      continue;
    end;

    if @LTh._function.acp1 = @TFrictionPusherRoutines.T_Pusher then
    begin
      save_p[0] := Ord(tc_pusher);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      P_ReserveRecord(pointer(save_p), TypeInfo(pusher_t), LTh);
      continue;
    end;

    if @LTh._function.acp1 = @TLightRoutines.T_FireFlicker then
    begin
      save_p[0] := Ord(tc_fireflicker);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LFlicker := P_ReserveRecord(pointer(save_p), TypeInfo(fireflicker_t), LTh);
      LFlicker.sector := Psector_t(LFlicker.sector.iSectorID);
      continue;
    end;

    if @LTh._function.acp1 = @TFloorRoutines.T_MoveElevator then
    begin
      save_p[0] := Ord(tc_elevator);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LElevator := P_ReserveRecord(pointer(save_p), TypeInfo(elevator_t), LTh);
      LElevator.sector := Psector_t(LElevator.sector.iSectorID);
      continue;
    end;

    // JVAL: 20220218 - Handle UDMF special effects
    if @LTh._function.acp1 = @TUdmfFloorRoutines.TH_MoveFloor then
    begin
      save_p[0] := Ord(tch_movefloor);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LFloor := P_ReserveRecord(pointer(save_p), TypeInfo(floormove_t), LTh);
      LFloor.sector := _savesector(LFloor.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfPlatRoutines.TH_PlatRaise then
    begin
      save_p[0] := Ord(tch_platraise);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LPlat := P_ReserveRecord(pointer(save_p), TypeInfo(plat_t), LTh);
      LPlat.sector := _savesector(LPlat.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfCeilingRoutines.TH_MoveCeiling then
    begin
      save_p[0] := Ord(tch_moveceiling);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LCeiling := P_ReserveRecord(pointer(save_p), TypeInfo(ceiling_t), LTh);
      LCeiling.sector := _savesector(LCeiling.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfLightRoutines.TH_Light then
    begin
      save_p[0] := Ord(tch_light);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LLight := P_ReserveRecord(pointer(save_p), TypeInfo(light_t), LTh);
      LLight.sector := _savesector(LLight.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfDoorRoutines.TH_VerticalDoor then
    begin
      save_p[0] := Ord(tch_verticaldoor);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LDoor := P_ReserveRecord(pointer(save_p), TypeInfo(vldoor_t), LTh);
      LDoor.sector := _savesector(LDoor.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfLightRoutines.TH_Phase then
    begin
      save_p[0] := Ord(tch_phase);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LPhase := P_ReserveRecord(pointer(save_p), TypeInfo(phase_t), LTh);
      LPhase.sector := _savesector(LPhase.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TH_InterpretACS then
    begin
      save_p[0] := Ord(tch_interpretacs);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LAcs := P_ReserveRecord(pointer(save_p), TypeInfo(acs_t), LTh);
      LAcs.ip := PInteger(NativeUInt(LAcs.ip) - NativeUInt(ActionCodeBase));
      if Assigned(LAcs.line) then
        LAcs.line := Pline_t(TDelphiRoutines.pDiff(LAcs.line, lines, SizeOf(line_t)))
      else
        LAcs.line := Pline_t(-1);
      if Assigned(LAcs.activator) then
        LAcs.activator := Pmobj_t(LAcs.activator.key);
      continue;
    end;

    if @LTh._function.acp1 = @TPolyobjRoutines.TH_RotatePoly then
    begin
      save_p[0] := Ord(tch_rotatepoly);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      P_ReserveRecord(pointer(save_p), TypeInfo(polyevent_t), LTh);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfFloorRoutines.TH_BuildPillar then
    begin
      save_p[0] := Ord(tch_buildpillar);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LPillar := P_ReserveRecord(pointer(save_p), TypeInfo(pillar_t), LTh);
      LPillar.sector := _savesector(LPillar.sector);
      continue;
    end;

    if @LTh._function.acp1 = @TPolyobjRoutines.TH_MovePoly then
    begin
      save_p[0] := Ord(tch_movepoly);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      P_ReserveRecord(pointer(save_p), TypeInfo(polyevent_t), LTh);
      continue;
    end;

    if @LTh._function.acp1 = @TPolyobjRoutines.TH_PolyDoor then
    begin
      save_p[0] := Ord(tch_polydoor);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      P_ReserveRecord(pointer(save_p), TypeInfo(polydoor_t), LTh);
      continue;
    end;

    if @LTh._function.acp1 = @TUdmfFloorRoutines.TH_FloorWaggle then
    begin
      save_p[0] := Ord(tch_floorwaggle);
      save_p := @save_p[1];
      TSaveGameRoutines.PADSAVEP;
      LFloorwaggle := P_ReserveRecord(pointer(save_p), TypeInfo(floorWaggle_t), LTh);
      LFloorwaggle.sector := _savesector(LFloorwaggle.sector);
      continue;
    end;

  end;
  // add a terminating marker
  save_p[0] := Ord(tc_endspecials);
  save_p := @save_p[1];

  // the copies of the records go to their places in the buffer
  P_CommitRecords;
end;

//==============================================================================
//
// P_UnArchiveSpecials
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveSpecials;
var
  LTclass: byte;
  LCeiling: Pceiling_t;
  LDoor: Pvldoor_t;
  LSdoor: Pslidedoor_t;
  LFloor: Pfloormove_t;
  LFloor206: Pfloormove_t206;
  LFloor206rec: floormove_t206;
  LPlat: Pplat_t;
  LFlash: Plightflash_t;
  LStrobe: Pstrobe_t;
  LGlow: Pglow_t;
  LScroll: Pscroll_t;
  LFriction: Pfriction_t;
  LPusher: Ppusher_t;
  LFlicker: Pfireflicker_t;
  LElevator: Pelevator_t;
  LLight: Plight_t;
  LPhase: Pphase_t;
  LAcs: Pacs_t;
  LPolyevent: Ppolyevent_t;
  LPillar: Ppillar_t;
  LPolydoor: Ppolydoor_t;
  LFloorwaggle: PfloorWaggle_t;

  function _restoresector(const ASec: Psector_t): Psector_t;
  begin
    if ASec = Psector_t(-1) then
      result := nil
    else
      result := @sectors[NativeInt(ASec)];
  end;

begin
  // read in saved thinkers
  while true do
  begin
    LTclass := save_p[0];
    save_p := @save_p[1];
    case LTclass of
      Ord(tc_endspecials):
        exit; // end of list
      Ord(tc_endspecials206):
        exit; // end of list (VERSION <= 206)

      Ord(tc_ceiling):
        begin
          TSaveGameRoutines.PADSAVEP;
          LCeiling := Z_Malloc(SizeOf(ceiling_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(ceiling_t), LCeiling);
          LCeiling.sector := @sectors[NativeInt(LCeiling.sector)];
          LCeiling.sector.ceilingdata := LCeiling;

          if Assigned(LCeiling.thinker._function.acp1) then // JVAL works ???
            @LCeiling.thinker._function.acp1 := @TCeilingRoutines.T_MoveCeiling;

          TTickRoutines.P_AddThinker(@LCeiling.thinker);
          TCeilingRoutines.P_AddActiveCeiling(LCeiling);
        end;

      Ord(tc_door):
        begin
          TSaveGameRoutines.PADSAVEP;
          LDoor := Z_Malloc(SizeOf(vldoor_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(vldoor_t), LDoor);
          LDoor.sector := @sectors[NativeInt(LDoor.sector)];
          LDoor.sector.ceilingdata := LDoor;
          if NativeInt(LDoor.line) = -1 then
            LDoor.line := nil
          else
            LDoor.line := @lines[NativeInt(LDoor.line)];

          @LDoor.thinker._function.acp1 := @TDoorRoutines.T_VerticalDoor;
          TTickRoutines.P_AddThinker(@LDoor.thinker);
        end;

      Ord(tc_slidingdoor):
        begin
          TSaveGameRoutines.PADSAVEP;
          LSdoor := Z_Malloc(SizeOf(slidedoor_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(slidedoor_t), LSdoor);
          LSdoor.frontsector := @sectors[NativeInt(LSdoor.frontsector)];
          LSdoor.frontsector.ceilingdata := LSdoor;
          if NativeInt(LSdoor.line1) = -1 then
            LSdoor.line1 := nil
          else
            LSdoor.line1 := @lines[NativeInt(LSdoor.line1)];
          if NativeInt(LSdoor.line2) = -1 then
            LSdoor.line2 := nil
          else
            LSdoor.line2 := @lines[NativeInt(LSdoor.line2)];

          // it was T_VerticalDoor: a sliding door read from a saved game ran as a vertical one
          @LSdoor.thinker._function.acp1 := @TDoorRoutines.T_SlidingDoor;
          TTickRoutines.P_AddThinker(@LSdoor.thinker);
        end;

      Ord(tc_floor):
        begin
          TSaveGameRoutines.PADSAVEP;
          LFloor := Z_Malloc(SizeOf(floormove_t), PU_LEVEL, nil);
          if savegameversion <= VERSION206 then // JVAL: tc_elevator = old value of tc_endspecials
          begin
            LFloor206 := @LFloor206rec;
            P_GetRecord(pointer(save_p), TypeInfo(floormove_t206), LFloor206);
            TDelphiRoutines.ZeroMemory(LFloor, SizeOf(floormove_t));
            LFloor.thinker := LFloor206.thinker;
            LFloor._type := LFloor206._type;
            LFloor.crush := LFloor206.crush;
            LFloor.sector := LFloor206.sector;
            LFloor.direction := LFloor206.direction;
            LFloor.newspecial := LFloor206.newspecial;
            LFloor.oldspecial := LFloor206.oldspecial;
            LFloor.texture := LFloor206.texture;
            LFloor.floordestheight := LFloor206.floordestheight;
            LFloor.speed := LFloor206.speed;
          end
          else
          begin
            P_GetRecord(pointer(save_p), TypeInfo(floormove_t), LFloor);
          end;
          LFloor.sector := @sectors[NativeInt(LFloor.sector)];
          LFloor.sector.floordata := LFloor;
          @LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
          TTickRoutines.P_AddThinker(@LFloor.thinker);
        end;

      Ord(tc_plat):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPlat := Z_Malloc(SizeOf(plat_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(plat_t), LPlat);
          LPlat.sector := @sectors[NativeInt(LPlat.sector)];
          LPlat.sector.floordata := LPlat;

          if Assigned(LPlat.thinker._function.acp1) then
            @LPlat.thinker._function.acp1 := @TPlatRoutines.T_PlatRaise;

          TTickRoutines.P_AddThinker(@LPlat.thinker);
          TPlatRoutines.P_AddActivePlat(LPlat);
        end;

      Ord(tc_flash):
        begin
          TSaveGameRoutines.PADSAVEP;
          LFlash := Z_Malloc(Sizeof(lightflash_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(lightflash_t), LFlash);
          LFlash.sector := @sectors[NativeInt(LFlash.sector)];
          @LFlash.thinker._function.acp1 := @TLightRoutines.T_LightFlash;
          TTickRoutines.P_AddThinker(@LFlash.thinker);
        end;

      Ord(tc_strobe):
        begin
          TSaveGameRoutines.PADSAVEP;
          LStrobe := Z_Malloc(SizeOf(strobe_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(strobe_t), LStrobe);
          LStrobe.sector := @sectors[NativeInt(LStrobe.sector)];
          @LStrobe.thinker._function.acp1 := @TLightRoutines.T_StrobeFlash;
          TTickRoutines.P_AddThinker(@LStrobe.thinker);
        end;

      Ord(tc_glow):
        begin
          TSaveGameRoutines.PADSAVEP;
          LGlow := Z_Malloc(SizeOf(glow_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(glow_t), LGlow);
          LGlow.sector := @sectors[NativeInt(LGlow.sector)];
          @LGlow.thinker._function.acp1 := @TLightRoutines.T_Glow;
          TTickRoutines.P_AddThinker(@LGlow.thinker);
        end;

      Ord(tc_scroll):
        begin
          TSaveGameRoutines.PADSAVEP;
          LScroll := Z_Malloc(SizeOf(scroll_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(scroll_t), LScroll);
          @LScroll.thinker._function.acp1 := @TScrollRoutines.T_Scroll;
          TTickRoutines.P_AddThinker(@LScroll.thinker);
        end;

      Ord(tc_friction):
        begin
          TSaveGameRoutines.PADSAVEP;
          LFriction := Z_Malloc(SizeOf(friction_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(friction_t), LFriction);
          @LFriction.thinker._function.acp1 := @TFrictionPusherRoutines.T_Friction;
          TTickRoutines.P_AddThinker(@LFriction.thinker);
        end;

      Ord(tc_pusher):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPusher := Z_Malloc(SizeOf(pusher_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(pusher_t), LPusher);
          @LPusher.thinker._function.acp1 := @TFrictionPusherRoutines.T_Pusher;
          LPusher.source := TFrictionPusherRoutines.P_GetPushThing(LPusher.affectee);
          TTickRoutines.P_AddThinker(@LPusher.thinker);
        end;

      Ord(tc_fireflicker):
        begin
          if savegameversion <= VERSION203 then // JVAL: old version's tc_endspecials value
            exit;

          TSaveGameRoutines.PADSAVEP;
          LFlicker := Z_Malloc(SizeOf(fireflicker_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(fireflicker_t), LFlicker);

          @LFlicker.thinker._function.acp1 := @TLightRoutines.T_FireFlicker;
          LFlicker.sector := @sectors[NativeInt(LFlicker.sector)];
          TTickRoutines.P_AddThinker(@LFlicker.thinker);
        end;

      Ord(tc_elevator):
        begin
          if savegameversion <= VERSION205 then // JVAL: tc_elevator = old value of tc_endspecials
            exit;

          if (savegameversion = VERSION206) and (savegameversionhack = 1) then // JVAL: tc_fireflicker = old value of tc_endspecials
            exit;

          TSaveGameRoutines.PADSAVEP;
          LElevator := Z_Malloc(SizeOf(elevator_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(elevator_t), LElevator);

          @LElevator.thinker._function.acp1 := @TFloorRoutines.T_MoveElevator;
          LElevator.sector := @sectors[NativeInt(LElevator.sector)];
          LElevator.sector.floordata := LElevator; //jff 2/22/98
          LElevator.sector.ceilingdata := LElevator; //jff 2/22/98
          TTickRoutines.P_AddThinker(@LElevator.thinker);
        end;

      // JVAL: 20220218 - Handle UDMF special effects
      Ord(tch_moveceiling):
        begin
          TSaveGameRoutines.PADSAVEP;
          LCeiling := Z_Malloc(SizeOf(ceiling_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(ceiling_t), LCeiling);
          LCeiling.sector := _restoresector(LCeiling.sector);
          if Assigned(LCeiling.sector) then
            LCeiling.sector.specialdata := LCeiling;

          if Assigned(LCeiling.thinker._function.acp1) then
            @LCeiling.thinker._function.acp1 := @TUdmfCeilingRoutines.TH_MoveCeiling;

          TTickRoutines.P_AddThinker(@LCeiling.thinker);
          TUdmfCeilingRoutines.PH_AddActiveCeiling(LCeiling);
        end;

      Ord(tch_movefloor):
        begin
          TSaveGameRoutines.PADSAVEP;
          LFloor := Z_Malloc(SizeOf(floormove_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(floormove_t), LFloor);
          LFloor.sector := _restoresector(LFloor.sector);
          if Assigned(LFloor.sector) then
            LFloor.sector.specialdata := LFloor;

          if Assigned(LFloor.thinker._function.acp1) then
            @LFloor.thinker._function.acp1 := @TUdmfFloorRoutines.TH_MoveFloor;

          TTickRoutines.P_AddThinker(@LFloor.thinker);
        end;

      Ord(tch_platraise):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPlat := Z_Malloc(SizeOf(plat_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(plat_t), LPlat);
          LPlat.sector := _restoresector(LPlat.sector);
          if Assigned(LPlat.sector) then
            LPlat.sector.specialdata := LPlat;

          if Assigned(LPlat.thinker._function.acp1) then
            @LPlat.thinker._function.acp1 := @TUdmfPlatRoutines.TH_PlatRaise;

          TTickRoutines.P_AddThinker(@LPlat.thinker);
          TUdmfPlatRoutines.PH_AddActivePlat(LPlat);
        end;

      Ord(tch_light):
        begin
          TSaveGameRoutines.PADSAVEP;
          LLight := Z_Malloc(SizeOf(light_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(light_t), LLight);
          LLight.sector := _restoresector(LLight.sector);
          {if light.sector <> nil then
            light.sector.specialdata := light;}

          if Assigned(LLight.thinker._function.acp1) then
            @LLight.thinker._function.acp1 := @TUdmfLightRoutines.TH_Light;

          TTickRoutines.P_AddThinker(@LLight.thinker);
        end;

      Ord(tch_verticaldoor):
        begin
          TSaveGameRoutines.PADSAVEP;
          LDoor := Z_Malloc(SizeOf(vldoor_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(vldoor_t), LDoor);
          LDoor.sector := _restoresector(LDoor.sector);
          if Assigned(LDoor.sector) then
            LDoor.sector.specialdata := LDoor;

          if Assigned(LDoor.thinker._function.acp1) then
            @LDoor.thinker._function.acp1 := @TUdmfDoorRoutines.TH_VerticalDoor;

          TTickRoutines.P_AddThinker(@LDoor.thinker);
        end;

      Ord(tch_phase):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPhase := Z_Malloc(SizeOf(phase_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(phase_t), LPhase);
          LPhase.sector := _restoresector(LPhase.sector);
          {if phase.sector <> nil then
            phase.sector.specialdata := phase;}

          if Assigned(LPhase.thinker._function.acp1) then
            @LPhase.thinker._function.acp1 := @TUdmfLightRoutines.TH_Phase;

          TTickRoutines.P_AddThinker(@LPhase.thinker);
        end;

      Ord(tch_interpretacs):
        begin
          TSaveGameRoutines.PADSAVEP;
          LAcs := Z_Malloc(SizeOf(acs_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(acs_t), LAcs);
          LAcs.ip := @ActionCodeBase[NativeInt(LAcs.ip)];
          if NativeInt(LAcs.line) = -1 then
            LAcs.line := nil
          else
            LAcs.line := @lines[NativeInt(LAcs.line)];
          if Assigned(LAcs.activator) then
            LAcs.activator := TMobjBaseRoutines.P_FindMobjFromKey(NativeInt(LAcs.activator));

          if Assigned(LAcs.thinker._function.acp1) then
            @LAcs.thinker._function.acp1 := @TH_InterpretACS;

          TTickRoutines.P_AddThinker(@LAcs.thinker);
        end;

      Ord(tch_rotatepoly):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPolyevent := Z_Malloc(SizeOf(polyevent_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(polyevent_t), LPolyevent);

          if Assigned(LPolyevent.thinker._function.acp1) then
            @LPolyevent.thinker._function.acp1 := @TPolyobjRoutines.TH_RotatePoly;

          TTickRoutines.P_AddThinker(@LPolyevent.thinker);
        end;

      Ord(tch_buildpillar):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPillar := Z_Malloc(SizeOf(pillar_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(pillar_t), LPillar);
          LPillar.sector := _restoresector(LPillar.sector);
          if Assigned(LPillar.sector) then
            LPillar.sector.specialdata := LPillar;

          if Assigned(LPillar.thinker._function.acp1) then
            @LPillar.thinker._function.acp1 := @TUdmfFloorRoutines.TH_BuildPillar;

          TTickRoutines.P_AddThinker(@LPillar.thinker);
        end;

      Ord(tch_movepoly):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPolyevent := Z_Malloc(SizeOf(polyevent_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(polyevent_t), LPolyevent);

          if Assigned(LPolyevent.thinker._function.acp1) then
            @LPolyevent.thinker._function.acp1 := @TPolyobjRoutines.TH_MovePoly;

          TTickRoutines.P_AddThinker(@LPolyevent.thinker);
        end;

      Ord(tch_polydoor):
        begin
          TSaveGameRoutines.PADSAVEP;
          LPolydoor := Z_Malloc(SizeOf(polydoor_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(polydoor_t), LPolydoor);

          if Assigned(LPolydoor.thinker._function.acp1) then
            @LPolydoor.thinker._function.acp1 := @TPolyobjRoutines.TH_PolyDoor;

          TTickRoutines.P_AddThinker(@LPolydoor.thinker);
        end;

      Ord(tch_floorwaggle):
        begin
          TSaveGameRoutines.PADSAVEP;
          LFloorwaggle := Z_Malloc(SizeOf(floorWaggle_t), PU_LEVEL, nil);
          P_GetRecord(pointer(save_p), TypeInfo(floorWaggle_t), LFloorwaggle);
          LFloorwaggle.sector := _restoresector(LFloorwaggle.sector);
          if Assigned(LFloorwaggle.sector) then
            LFloorwaggle.sector.specialdata := LFloorwaggle;

          if Assigned(LFloorwaggle.thinker._function.acp1) then
            @LFloorwaggle.thinker._function.acp1 := @TUdmfFloorRoutines.TH_FloorWaggle;

          TTickRoutines.P_AddThinker(@LFloorwaggle.thinker);
        end;

      else
        I_Error('P_UnarchiveSpecials(): Unknown tclass %d in savegame', [LTclass]);
    end;
  end;
end;

//==============================================================================
//
// P_ArchiveGlobalVariables
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveGlobalVariables(const AVars: TGlobalVariablesList; var ASp: PBytearray);
var
  LSz: integer;
begin
  LSz := AVars.StructureSize;
  PInteger(ASp)^ := LSz;
  TDelphiRoutines.incp(pointer(ASp), SizeOf(integer));
  AVars.SaveToBuffer(ASp);
  TDelphiRoutines.incp(pointer(ASp), LSz);
end;

//==============================================================================
//
// P_ArchiveMapVariables
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveMapVariables;
begin
  TSaveGameRoutines.P_ArchiveGlobalVariables(mapvars, save_p);
end;

//==============================================================================
//
// P_ArchiveWorldVariables
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveWorldVariables(const AFname: string);
var
  LLen: integer;
  LPp: pointer;
  LPpt: PByteArray;
begin
  LLen := worldvars.StructureSize + SizeOf(integer);
  LPp := malloc(LLen);
  LPpt := LPp;
  TSaveGameRoutines.P_ArchiveGlobalVariables(worldvars, LPpt);
  TSaveGameRoutines.P_Files.WriteFile(AFname, LPp, LLen);
  memfree(LPp, LLen);
end;

//==============================================================================
//
// P_UnArchiveGlobalVariables
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveGlobalVariables(const AVars: TGlobalVariablesList; var ASp: PBytearray);
var
  LSz: integer;
begin
  if savegameversion <= VERSION121 then
    Exit;

  LSz := PInteger(ASp)^;
  TDelphiRoutines.incp(pointer(ASp), SizeOf(integer));
  AVars.LoadFromBuffer(ASp);
  TDelphiRoutines.incp(pointer(ASp), LSz);
end;

//==============================================================================
//
// P_UnArchiveMapVariables
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveMapVariables;
begin
  TSaveGameRoutines.P_UnArchiveGlobalVariables(mapvars, save_p);
end;

//==============================================================================
//
// P_UnArchiveWorldVariables
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveWorldVariables(const AFname: string);
var
  LPp: pointer;
  LPpt: PByteArray;
begin
  if savegameversion <= VERSION121 then
    Exit;

  if fexists(AFname) then
  begin
    TSaveGameRoutines.P_Files.ReadFile(AFname, LPp);
    LPpt := LPp;
    TSaveGameRoutines.P_UnArchiveGlobalVariables(worldvars, LPpt);
    Z_Free(LPp);
  end;
end;

//==============================================================================
//
// P_ArchivePSMapScript
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchivePSMapScript;
var
  LFname: string;
  LSz: Integer;
begin
  LFname := I_NewTempFile('mapscript' + itoa(Random(1000)));
  PS_MapScriptSaveToFile(LFname);
  LSz := fsize(LFname);
  PInteger(save_p)^ := LSz;
  TDelphiRoutines.incp(pointer(save_p), SizeOf(integer));
  with TFile.Create(LFname, fOpenReadOnly) do
  try
    Read(save_p^, LSz);
  finally
    Free;
  end;
  TDelphiRoutines.fdelete(LFname);
  TDelphiRoutines.incp(Pointer(save_p), LSz);
end;

//==============================================================================
//
// P_UnArchivePSMapScript
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchivePSMapScript;
var
  LFname: string;
  LSz: Integer;
begin
  if savegameversion <= VERSION121 then
    Exit;

  LSz := PInteger(save_p)^;
  TDelphiRoutines.incp(pointer(save_p), SizeOf(integer));

  LFname := I_NewTempFile('mapscript' + itoa(Random(1000)));
  with TFile.Create(LFname, fCreate) do
  try
    Write(save_p^, LSz);
  finally
    Free;
  end;
  PS_MapScriptLoadFromFile(LFname);
  TDelphiRoutines.fdelete(LFname);
  TDelphiRoutines.incp(Pointer(save_p), LSz);
end;

//==============================================================================
//
// P_ArchiveOverlay
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveOverlay;
begin
  overlay.SaveToBuffer(Pointer(save_p));
end;

//==============================================================================
//
// P_UnArchiveOverlay
//
//==============================================================================
class procedure TSaveGameRoutines.P_UnArchiveOverlay;
begin
  if savegameversion <= VERSION121 then
    Exit;

  overlay.LoadFromBuffer(Pointer(save_p));
end;

//==============================================================================
//
// P_ArchiveScreenShot
//
//==============================================================================
class procedure TSaveGameRoutines.P_ArchiveScreenShot(const AFname: string);
begin
  TSaveGameRoutines.P_Files.WriteFile(AFname, @mn_screenshotbuffer, SizeOf(menuscreenbuffer_t));
end;

end.
