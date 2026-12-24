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
// DESCRIPTION:
//    Intermission stuff
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit in_stuff;

{$I Doom32.inc}

interface

uses
  d_player;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TIntermissionRoutines = class sealed
  public
    const
      intertime: integer = -1;
  public
    //==============================================================================
    //
    // IN_Start
    //
    //==============================================================================
    /// <summary>
    ///   Starts the intermission screen: loads and sets the palette, stores the level results and initializes the
    ///   custom pictures and music.
    /// </summary>
    class procedure IN_Start(const AWbstartstruct: Pwbstartstruct_t); static;

    //==============================================================================
    //
    // IN_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic update of the intermission: advances its states and handles waiting for the player to continue.
    /// </summary>
    class procedure IN_Ticker; static;

    //==============================================================================
    //
    // IN_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the intermission screens for the current interstate: background, level name and the kill, item and
    ///   secret counts.
    /// </summary>
    class procedure IN_Drawer; static;
  end;


implementation

uses
  d_delphi,
  doomdef,
  doomstat,
  am_map,
  d_event,
  g_game,
  mt_utils,
  hu_stuff,
  i_system,
  m_fixed,
  m_menu,
  p_tick,
  p_setup,
  r_defs,
  sb_bar,
  s_sound,
  sounddata,
  v_data,
  v_video,
  w_wad,
  z_zone;

type
  gametype_t = (
    gt_single,
    gt_cooperative,
    gt_deathmatch
  );

// Public functions

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TIntermissionData = class sealed
  public
    class var
      exitpic: string; // UMAPINFO
      enterpic: string; // UMAPINFO
      intermission: boolean;
      skipintermission: boolean;
      interstate: integer;
      oldintertime: integer;
      gametype: gametype_t;
      cnt: integer;
      time: integer;
      hours: integer;
      minutes: integer;
      seconds: integer;
      slaughterboy: integer; // in DM, the player with the most kills
      killPercent: array[0..MAXPLAYERS - 1] of integer;
      bonusPercent: array[0..MAXPLAYERS - 1] of integer;
      secretPercent: array[0..MAXPLAYERS - 1] of integer;
      patchINTERPIC: Ppatch_t;
      patchBEENTHERE: Ppatch_t;
      patchGOINGTHERE: Ppatch_t;
      FontBNumbers: array[0..9] of Ppatch_t;
      FontBNegative: Ppatch_t;
      FontBSlash: Ppatch_t;
      FontBPercent: Ppatch_t;
      FontBLump: integer;
      FontBLumpBase: integer;
      patchFaceOkayBase: integer;
      patchFaceDeadBase: integer;
      totalFrags: array[0..MAXPLAYERS - 1] of integer;
      dSlideX: array[0..MAXPLAYERS - 1] of fixed_t;
      dSlideY: array[0..MAXPLAYERS - 1] of fixed_t;
      wbs: Pwbstartstruct_t;
      in_sounds: integer;
      in_sounds2: integer;
      in_sounds3: integer;
      oldinterstate: integer;
  end;

const
  KillersText: array[0..6] of AnsiChar = ('K', 'I', 'L', 'L', 'E', 'R', 'S');

type
  yahpt_t = record
    x, y: integer;
  end;

const
  YAHspot: array[0..2, 0..8] of yahpt_t = (
  (
    (x: 172; y:  78),
    (x:  86; y:  90),
    (x:  73; y:  66),
    (x: 159; y:  95),
    (x: 148; y: 126),
    (x: 132; y:  54),
    (x: 131; y:  74),
    (x: 208; y: 138),
    (x:  52; y: 101 )
 ),
  (
    (x: 218; y:  57),
    (x: 137; y:  81),
    (x: 155; y: 124),
    (x: 171; y:  68),
    (x: 250; y:  86),
    (x: 136; y:  98),
    (x: 203; y:  90),
    (x: 220; y: 140),
    (x: 279; y: 106)
 ),
  (
    (x:  86; y:  99),
    (x: 124; y: 103),
    (x: 154; y:  79),
    (x: 202; y:  83),
    (x: 178; y:  59),
    (x: 142; y:  58),
    (x: 219; y:  66),
    (x: 247; y:  57),
    (x: 107; y:  80)
  ));

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TIntermissionLocalRoutines = class sealed
  public
    class procedure IN_LoadPics; static;
    class procedure IN_CheckCustomPics; static;
    class procedure IN_InitStats; static;
    class procedure IN_UnloadPics; static;
    class procedure IN_Stop; static;
    class procedure IN_WaitStop; static;
    class procedure IN_CheckForSkip; static;
    class procedure IN_DrawStatBack; static;
    class procedure IN_DrTextB(const ATxt: string; AX, AY: integer); static;
    class procedure IN_DrawNumber(AVal: integer; AX, AY: integer; ADigits: integer); static;
    class procedure IN_DrawTime(AX, AY: integer; AH, AM, ASeconds: integer); static;
    class procedure IN_DrawFinished; static;
    class procedure IN_DrawEntering(const AY: Integer); static;
    class procedure IN_DrawSingleStats; static;
    class procedure IN_DrawCoopStats; static;
    class procedure IN_DrawDMStats; static;
    class procedure IN_DrawOldLevel; static;
    class procedure IN_DrawYAH; static;
  end;

//========================================================================
//
// IN_LoadPics
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_LoadPics;
var
  LI: integer;
begin
  case TGameSession.GameEpisode of
    1: TIntermissionData.patchINTERPIC := TWadRoutines.W_CacheLumpName('MAPE1', PU_STATIC);
    2: TIntermissionData.patchINTERPIC := TWadRoutines.W_CacheLumpName('MAPE2', PU_STATIC);
    3: TIntermissionData.patchINTERPIC := TWadRoutines.W_CacheLumpName('MAPE3', PU_STATIC);
  else
    TIntermissionData.patchINTERPIC := nil;
  end;

  TIntermissionData.patchBEENTHERE := TWadRoutines.W_CacheLumpName('IN_X', PU_STATIC);
  TIntermissionData.patchGOINGTHERE := TWadRoutines.W_CacheLumpName('IN_YAH', PU_STATIC);
  TIntermissionData.FontBLumpBase := TWadRoutines.W_GetNumForName('FONTB16');
  for LI := 0 to 9 do
    TIntermissionData.FontBNumbers[LI] := TWadRoutines.W_CacheLumpNum(TIntermissionData.FontBLumpBase + LI, PU_STATIC);

  TIntermissionData.FontBLump := TWadRoutines.W_GetNumForName('FONTB_S') + 1;
  TIntermissionData.FontBNegative := TWadRoutines.W_CacheLumpName('FONTB13', PU_STATIC);

  TIntermissionData.FontBSlash := TWadRoutines.W_CacheLumpName('FONTB15', PU_STATIC);
  TIntermissionData.FontBPercent := TWadRoutines.W_CacheLumpName('FONTB05', PU_STATIC);
  TIntermissionData.patchFaceOkayBase := TWadRoutines.W_GetNumForName('FACEA0');
  TIntermissionData.patchFaceDeadBase := TWadRoutines.W_GetNumForName('FACEB0');
end;

//==============================================================================
//
// IN_CheckCustomPics
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_CheckCustomPics;
begin
  if (Assigned(TIntermissionData.wbs.lastmapinfo)) and (TIntermissionData.wbs.lastmapinfo.exitpic <> '') then
  begin
    TIntermissionData.exitpic := string(TIntermissionData.wbs.lastmapinfo.exitpic);
    if TIntermissionData.exitpic = '-' then
      TIntermissionData.exitpic := ''
    else if TWadRoutines.W_CheckNumForName(TIntermissionData.exitpic) < 0 then
      TIntermissionData.exitpic := '';
  end
  else
    TIntermissionData.exitpic := '';

  if (Assigned(TIntermissionData.wbs.nextmapinfo)) and (TIntermissionData.wbs.nextmapinfo.enterpic <> '') then
  begin
    TIntermissionData.enterpic := string(TIntermissionData.wbs.nextmapinfo.enterpic);
    if TIntermissionData.enterpic = '-' then
      TIntermissionData.enterpic := ''
    else if TWadRoutines.W_CheckNumForName(TIntermissionData.enterpic) < 0 then
      TIntermissionData.enterpic := '';
  end
  else
    TIntermissionData.enterpic := '';
end;

//========================================================================
//
// IN_InitStats
//
//      Initializes the stats for single player mode
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_InitStats;
var
  LI: integer;
  LJ: integer;
  LSlaughterfrags: integer;
  LPosnum: integer;
  LSlaughtercount: integer;
  LPlayercount: integer;
begin
  if not TGameSession.NetGame then
  begin
    TIntermissionData.gametype := gt_single;
    TIntermissionData.time := TTickState.LevelTime div TICRATE;
    TIntermissionData.hours := TIntermissionData.time div 3600;
    TIntermissionData.time := TIntermissionData.time - TIntermissionData.hours * 3600;
    TIntermissionData.minutes := TIntermissionData.time div 60;
    TIntermissionData.time := TIntermissionData.time - TIntermissionData.minutes * 60;
    TIntermissionData.seconds := TIntermissionData.time;
  end
  else if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
  begin
    TIntermissionData.gametype := gt_cooperative;
    TDelphiRoutines.memset(@TIntermissionData.killPercent, 0, MAXPLAYERS * SizeOf(integer));
    TDelphiRoutines.memset(@TIntermissionData.bonusPercent, 0, MAXPLAYERS * SizeOf(integer));
    TDelphiRoutines.memset(@TIntermissionData.secretPercent, 0, MAXPLAYERS * SizeOf(integer));
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
      begin
        if TTickRoutines.P_World.Totals.Kills <> 0 then
          TIntermissionData.killPercent[LI] := TGameSession.Players[LI].killcount * 100 div TTickRoutines.P_World.Totals.Kills;
        if TTickRoutines.P_World.Totals.Items <> 0 then
          TIntermissionData.bonusPercent[LI] := TGameSession.Players[LI].itemcount* 100 div TTickRoutines.P_World.Totals.Items;
        if TTickRoutines.P_World.Totals.Secrets <> 0 then
          TIntermissionData.secretPercent[LI] := TGameSession.Players[LI].secretcount * 100 div TTickRoutines.P_World.Totals.Secrets;
      end;
    end;
  end
  else
  begin
    TIntermissionData.gametype := gt_deathmatch;
    TIntermissionData.slaughterboy := 0;
    LSlaughterfrags := -9999;
    LPosnum := 0;
    LPlayercount := 0;
    LSlaughtercount := 0;
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      TIntermissionData.totalFrags[LI] := 0;
      if TGameSession.PlayerInGame[LI] then
      begin
        inc(LPlayercount);
        for LJ := 0 to MAXPLAYERS - 1 do
          if TGameSession.PlayerInGame[LJ] then
            TIntermissionData.totalFrags[LI] := TIntermissionData.totalFrags[LI] + TGameSession.Players[LI].frags[LJ];
        TIntermissionData.dSlideX[LI] := (43 * LPosnum * FRACUNIT) div 20;
        TIntermissionData.dSlideY[LI] := (36 * LPosnum * FRACUNIT) div 20;
        inc(LPosnum);
      end;
      if TIntermissionData.totalFrags[LI] > LSlaughterfrags then
      begin
        TIntermissionData.slaughterboy := 1 shl LI;
        LSlaughterfrags := TIntermissionData.totalFrags[LI];
        LSlaughtercount := 1;
      end
      else if TIntermissionData.totalFrags[LI] = LSlaughterfrags then
      begin
        TIntermissionData.slaughterboy := TIntermissionData.slaughterboy or (1 shl LI);
        inc(LSlaughtercount);
      end;
    end;
    if LPlayercount = LSlaughtercount then
    begin // don't do the slaughter stuff if everyone is equal
      TIntermissionData.slaughterboy := 0;
    end;
  end;
end;

//========================================================================
//
// IN_Start
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionRoutines.IN_Start(const AWbstartstruct: Pwbstartstruct_t);
var
  LPalette: PByteArray;
begin
  LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  TVideoRoutines.V_SetDisplayPalette(LPalette);
  TVideoRoutines.V_SetPalette(LPalette);
  TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);

  TIntermissionData.wbs := AWbstartstruct;

  TIntermissionLocalRoutines.IN_CheckCustomPics;
  TIntermissionLocalRoutines.IN_LoadPics;
  TIntermissionLocalRoutines.IN_InitStats;
  TIntermissionData.intermission := true;
  TIntermissionData.interstate := -1;
  TIntermissionData.skipintermission := false;
  TIntermissionRoutines.intertime := 0;
  TIntermissionData.oldintertime := 0;
  TAutomapRoutines.AM_Stop;
  TSoundRoutines.S_ChangeMusic(Ord(mus_intr), true)
end;

//========================================================================
//
// IN_UnloadPics
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_UnloadPics;
var
  LI: integer;
begin
  if Assigned(TIntermissionData.patchINTERPIC) then
    TZoneRoutines.Z_ChangeTag(TIntermissionData.patchINTERPIC, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.patchBEENTHERE, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.patchGOINGTHERE, PU_CACHE);
  for LI := 0 to 9 do
    TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBNumbers[LI], PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBNegative, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBSlash, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBPercent, PU_CACHE);
end;

//========================================================================
//
// IN_Stop
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_Stop;
begin
  TIntermissionData.intermission := false;
  IN_UnloadPics;
  TStatusBarRoutines.SB_state := -1;
end;

//========================================================================
//
// IN_WaitStop
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_WaitStop;
begin
  dec(TIntermissionData.cnt);
  if TIntermissionData.cnt <= 0 then
  begin
    IN_Stop;
    TGameRoutines.G_WorldDone;
  end;
end;

//========================================================================
//
// IN_CheckForSkip
//
//      Check to see if any player hit a key
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_CheckForSkip;
var
  LI: integer;
  LPlayer: Pplayer_t;
begin
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] then
    begin
      LPlayer := @TGameSession.Players[LI];
      if LPlayer.cmd.buttons and BT_ATTACK <> 0 then
      begin
        if not LPlayer.attackdown then
          TIntermissionData.skipintermission := true;
        LPlayer.attackdown := true;
      end
      else
        LPlayer.attackdown := false;
      if LPlayer.cmd.buttons and BT_USE <> 0 then
      begin
        if not LPlayer.usedown then
          TIntermissionData.skipintermission := true;
        LPlayer.usedown := true;
      end
      else
        LPlayer.usedown := false;
    end;
  end;
end;

//========================================================================
//
// IN_Ticker
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionRoutines.IN_Ticker;
begin
  if not TIntermissionData.intermission then
    exit;

  if TIntermissionData.interstate = 3 then
  begin
    TIntermissionLocalRoutines.IN_WaitStop;
    exit;
  end;

  TIntermissionLocalRoutines.IN_CheckForSkip;

  inc(TIntermissionRoutines.intertime);
  if TIntermissionData.oldintertime < TIntermissionRoutines.intertime then
  begin
    inc(TIntermissionData.interstate);
    if (TGameSession.GameEpisode > 3) and (TIntermissionData.interstate >= 1) then
    begin // Extended Wad levels:  skip directly to the next level
      TIntermissionData.interstate := 3;
    end;
    case TIntermissionData.interstate of
      0:
        begin
          TIntermissionData.oldintertime := TIntermissionRoutines.intertime + 300;
          if TGameSession.GameEpisode > 3 then
            TIntermissionData.oldintertime := TIntermissionRoutines.intertime + 1200;
        end;
      1:
        begin
          TIntermissionData.oldintertime := TIntermissionRoutines.intertime + 200;
        end;
      2:
        begin
          TIntermissionData.oldintertime := MAXINT;
        end;
      3:
        begin
          TIntermissionData.cnt := 10;
        end;
    end;
  end;

  if TIntermissionData.skipintermission then
  begin
    if (TIntermissionData.interstate = 0) and (TIntermissionRoutines.intertime < 150) then
    begin
      TIntermissionRoutines.intertime := 150;
      TIntermissionData.skipintermission := false;
      exit;
    end
    else if (TIntermissionData.interstate < 2) and (TGameSession.GameEpisode < 4) then
    begin
      TIntermissionData.interstate := 2;
      TIntermissionData.skipintermission := false;
      TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
      exit;
    end;
    TIntermissionData.interstate := 3;
    TIntermissionData.cnt := 10;
    TIntermissionData.skipintermission := false;
    TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
  end;
end;

//========================================================================
//
// IN_DrawStatBack
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawStatBack;
var
  LX: integer;
  LY: integer;
  LSrc: PByteArray;
  LDest: integer;
begin
  if TIntermissionData.exitpic <> '' then
    TVideoRoutines.V_TileScreen8(TIntermissionData.exitpic, SCN_TMP)
  else
  begin
    LSrc := TWadRoutines.W_CacheLumpName ('FLOOR16', PU_STATIC);
    LDest := 0;

    for LY := 0 to 200 - 1 do
    begin
      for LX := 0 to (320 div 64) - 1 do
      begin
        TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP, LDest], @LSrc[TDelphiRoutines._SHL(LY and 63, 6)], 64);
        LDest := LDest + 64;
      end;

      if 320 and 63 <> 0 then
      begin
        TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP, LDest], @LSrc[TDelphiRoutines._SHL(LY and 63, 6)], 320 and 63);
        LDest := LDest + (320 and 63);
      end;
    end;
    TZoneRoutines.Z_ChangeTag(LSrc, PU_CACHE);
  end;
end;

//========================================================================
//
// IN_DrawSingleStats
//
//========================================================================

//========================================================================
//
// IN_DrTextB
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrTextB(const ATxt: string; AX, AY: integer);
var
  LI: integer;
  LC: char;
  LP: Ppatch_t;
begin
  LI := 1;
  while LI <= Length(ATxt) do
  begin
    LC := TDelphiRoutines.toupper(ATxt[LI]);
    inc(LI);
    if Ord(LC) < 33 then
      AX := AX + 8
    else
    begin
      LP := TWadRoutines.W_CacheLumpNum(TIntermissionData.FontBLump + Ord(LC) - 33, PU_CACHE);
      TVideoRoutines.V_DrawPatch(AX, AY, SCN_TMP, LP, false); // V_DrawShadowedPatch
      AX := AX + LP.width - 1;
    end;
  end;
end;

//========================================================================
//
// IN_DrawNumber
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawNumber(AVal: integer; AX, AY: integer; ADigits: integer);
var
  LPatch: Ppatch_t;
  LXpos: integer;
  LOldval: integer;
  LRealdigits: integer;
  LNeg: boolean;
begin
  LOldval := AVal;
  LXpos := AX;
  LNeg := false;
  LRealdigits := 1;

  if AVal < 0 then
  begin //...this should reflect negative frags
    AVal := -AVal;
    LNeg := true;
    if AVal > 99 then
      AVal := 99;
  end;
  if AVal > 9 then
  begin
    inc(LRealdigits);
    if ADigits < LRealdigits then
    begin
      LRealdigits := ADigits;
      AVal := 9;
    end;
  end;
  if AVal > 99 then
  begin
    inc(LRealdigits);
    if ADigits < LRealdigits then
    begin
      LRealdigits := ADigits;
      AVal := 99;
    end;
  end;
  if AVal > 999 then
  begin
    inc(LRealdigits);
    if ADigits < LRealdigits then
    begin
      LRealdigits := ADigits;
      AVal := 999;
    end;
  end;
  if ADigits = 4 then
  begin
    LPatch := TIntermissionData.FontBNumbers[AVal div 1000];
    TVideoRoutines.V_DrawPatch(LXpos + 6 - LPatch.width div 2 - 12, AY, SCN_TMP, LPatch, false); // V_DrawShadowedPatch
  end;
  if ADigits > 2 then
  begin
    if LRealdigits > 2 then
    begin
      LPatch := TIntermissionData.FontBNumbers[AVal div 100];
      TVideoRoutines.V_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, SCN_TMP, LPatch, false); // V_DrawShadowedPatch
    end;
    LXpos := LXpos + 12;
  end;
  AVal := AVal mod 100;
  if ADigits > 1 then
  begin
    if AVal > 9 then
    begin
      LPatch := TIntermissionData.FontBNumbers[AVal div 10];
      TVideoRoutines.V_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, SCN_TMP, LPatch, false); // V_DrawShadowedPatch
    end
    else if (ADigits = 2) or (LOldval > 99) then
      TVideoRoutines.V_DrawPatch(LXpos, AY, SCN_TMP, TIntermissionData.FontBNumbers[0], false); // V_DrawShadowedPatch
    LXpos := LXpos + 12;
  end;
  AVal := AVal mod 10;
  LPatch := TIntermissionData.FontBNumbers[AVal];
  TVideoRoutines.V_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, SCN_TMP, LPatch, false); // V_DrawShadowedPatch
  if LNeg then
  begin
    LPatch := TIntermissionData.FontBNegative;
    TVideoRoutines.V_DrawPatch(LXpos + 6 - LPatch.width div 2 - 12 * LRealdigits, AY, SCN_TMP, LPatch, false); // V_DrawShadowedPatch
  end;
end;

//========================================================================
//
// IN_DrawTime
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawTime(AX, AY: integer; AH, AM, ASeconds: integer);
begin
  if AH <> 0 then
  begin
    IN_DrawNumber(AH, AX, AY, 2);
    IN_DrTextB(':', AX + 26, AY);
  end;
  AX := AX + 34;
  if (AM <> 0) or (AH <> 0) then
    IN_DrawNumber(AM, AX, AY, 2);
  AX := AX + 34;
  if ASeconds <> 0 then
  begin
    IN_DrTextB(':', AX - 8, AY);
    IN_DrawNumber(ASeconds, AX, AY, 2);
  end;
end;

//==============================================================================
//
// IN_DrawFinished
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawFinished;
var
  LX, LY: integer;
  LLpic: Ppatch_t;
  LLeveltitle: string;
begin
  LY := 3;

  // The level defines a new name but no texture for the name.
  if (Assigned(TIntermissionData.wbs.lastmapinfo)) and (TIntermissionData.wbs.lastmapinfo.levelname <> '') and (TIntermissionData.wbs.lastmapinfo.levelpic = '') then
  begin
    LX := 160 - TMenuRoutines.M_StringWidth2(TIntermissionData.wbs.lastmapinfo.levelname) div 2;
    IN_DrTextB(TIntermissionData.wbs.lastmapinfo.levelname, LX, 3);

    LY := 25;
  end
  else if (Assigned(TIntermissionData.wbs.lastmapinfo)) and (TIntermissionData.wbs.lastmapinfo.levelpic <> '') then
  begin
    LLpic := TWadRoutines.W_CacheLumpName(string(TIntermissionData.wbs.lastmapinfo.levelpic), PU_CACHE);

    TVideoRoutines.V_DrawPatch((320 - LLpic.width) div 2, LY, SCN_TMP, LLpic, false);

    LY := LY + (5 * LLpic.height) div 4;
  end
  else
  begin
    LLeveltitle := TSetupBaseRoutines.P_GetMapTitle(TIntermissionData.wbs.epsd + 1, TIntermissionData.wbs.last + 1);
    LX := 160 - TMenuRoutines.M_StringWidth2(LLeveltitle) div 2;
    IN_DrTextB(LLeveltitle, LX, 3);
    LY := 25;
  end;

  LX := 160 - TMenuRoutines.M_StringWidth('FINISHED') div 2;
  TMenuRoutines.M_WriteText(LX, LY, 'FINISHED');
end;

//==============================================================================
//
// IN_DrawEntering
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawEntering(const AY: Integer);
var
  LX: integer;
  LLpic: Ppatch_t;
  LLeveltitle: string;
begin
  LX := 160 - TMenuRoutines.M_StringWidth('NOW ENTERING:') div 2;
  TMenuRoutines.M_WriteText(LX, AY, 'NOW ENTERING:');

  // The level defines a new name but no texture for the name.
  if (Assigned(TIntermissionData.wbs.nextmapinfo)) and (TIntermissionData.wbs.nextmapinfo.levelname <> '') and (TIntermissionData.wbs.nextmapinfo.levelpic = '') then
  begin
    LX := 160 - TMenuRoutines.M_StringWidth2(TIntermissionData.wbs.nextmapinfo.levelname) div 2;
    IN_DrTextB(TIntermissionData.wbs.nextmapinfo.levelname, LX, AY + 10);
  end
  else if (Assigned(TIntermissionData.wbs.nextmapinfo)) and (TIntermissionData.wbs.nextmapinfo.levelpic <> '') then
  begin
    LLpic := TWadRoutines.W_CacheLumpName(string(TIntermissionData.wbs.nextmapinfo.levelpic), PU_CACHE);

    TVideoRoutines.V_DrawPatch((320 - LLpic.width) div 2, AY + 10, SCN_TMP, LLpic, false);
  end
  else
  begin
    LLeveltitle := TSetupBaseRoutines.P_GetMapTitle(TIntermissionData.wbs.nextep + 1, TIntermissionData.wbs.next + 1);
    LX := 160 - TMenuRoutines.M_StringWidth2(LLeveltitle) div 2;
    IN_DrTextB(LLeveltitle, LX, AY + 10);
  end;
end;

//==============================================================================
//
// IN_DrawSingleStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawSingleStats;
begin
  IN_DrTextB('KILLS', 50, 65);
  IN_DrTextB('ITEMS', 50, 90);
  IN_DrTextB('SECRETS', 50, 115);

  IN_DrawFinished;

  if TIntermissionRoutines.intertime < 30 then
  begin
    TIntermissionData.in_sounds := 0;
    exit;
  end;

  if (TIntermissionData.in_sounds < 1) and (TIntermissionRoutines.intertime >= 30) then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
    inc(TIntermissionData.in_sounds);
  end;
  IN_DrawNumber(TGameSession.Players[TGameSession.ConsolePlayer].killcount, 200, 65, 3);
  TVideoRoutines.V_DrawPatch(237, 65, SCN_TMP, TIntermissionData.FontBSlash, false); // V_DrawShadowedPatch
  IN_DrawNumber(TTickRoutines.P_World.Totals.Kills, 248, 65, 3);

  if TIntermissionRoutines.intertime < 60 then
    exit;

  if (TIntermissionData.in_sounds < 2) and (TIntermissionRoutines.intertime >= 60) then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
    inc(TIntermissionData.in_sounds);
  end;

  IN_DrawNumber(TGameSession.Players[TGameSession.ConsolePlayer].itemcount, 200, 90, 3);
  TVideoRoutines.V_DrawPatch(237, 90, SCN_TMP, TIntermissionData.FontBSlash, false); // V_DrawShadowedPatch
  IN_DrawNumber(TTickRoutines.P_World.Totals.Items, 248, 90, 3);

  if TIntermissionRoutines.intertime < 90 then
    exit;

  if (TIntermissionData.in_sounds < 3) and (TIntermissionRoutines.intertime >= 90) then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
    inc(TIntermissionData.in_sounds);
  end;
  IN_DrawNumber(TGameSession.Players[TGameSession.ConsolePlayer].secretcount, 200, 115, 3);
  TVideoRoutines.V_DrawPatch(237, 115, SCN_TMP, TIntermissionData.FontBSlash, false); // V_DrawShadowedPatch
  IN_DrawNumber(TTickRoutines.P_World.Totals.Secrets, 248, 115, 3);

  if TIntermissionRoutines.intertime < 150 then
    exit;

  if (TIntermissionData.in_sounds < 4) and (TIntermissionRoutines.intertime >= 150) then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
    inc(TIntermissionData.in_sounds);
  end;

  if (TGameStatState.gamemode <> extendedwad) or (TGameSession.GameEpisode < 4) then
  begin
    IN_DrTextB('TIME', 85, 160);
    IN_DrawTime(155, 160, TIntermissionData.hours, TIntermissionData.minutes, TIntermissionData.seconds);
  end
  else
  begin
    IN_DrawEntering(160);
    TIntermissionData.skipintermission := false;
  end;
end;

//========================================================================
//
// IN_DrawCoopStats
//
//========================================================================

//==============================================================================
//
// IN_DrawCoopStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawCoopStats;
var
  LI: integer;
  LYpos: integer;
begin
  IN_DrTextB('KILLS', 95, 35);
  IN_DrTextB('BONUS', 155, 35);
  IN_DrTextB('SECRET', 232, 35);

  IN_DrawFinished;

  LYpos := 50;
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] then
    begin
      TVideoRoutines.V_DrawPatch(25, LYpos, SCN_TMP, TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceOkayBase + LI, PU_CACHE), false); // V_DrawShadowedPatch
      if TIntermissionRoutines.intertime < 40 then
      begin
        TIntermissionData.in_sounds2 := 0;
        LYpos := LYpos + 37;
        continue;
      end
      else if (TIntermissionRoutines.intertime >= 40) and (TIntermissionData.in_sounds2 < 1) then
      begin
        TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
        inc(TIntermissionData.in_sounds2);
      end;
      IN_DrawNumber(TIntermissionData.killPercent[LI], 85, LYpos + 10, 3);
      TVideoRoutines.V_DrawPatch(121, LYpos + 10, SCN_TMP, TIntermissionData.FontBPercent, false); // V_DrawShadowedPatch
      IN_DrawNumber(TIntermissionData.bonusPercent[LI], 160, LYpos+10, 3);
      TVideoRoutines.V_DrawPatch(196, LYpos + 10, SCN_TMP, TIntermissionData.FontBPercent, false);  // V_DrawShadowedPatch
      IN_DrawNumber(TIntermissionData.secretPercent[LI], 237, LYpos+10, 3);
      TVideoRoutines.V_DrawPatch(273, LYpos + 10, SCN_TMP, TIntermissionData.FontBPercent, false);  // V_DrawShadowedPatch
      LYpos := LYpos + 37;
    end;
  end;
end;

//========================================================================
//
// IN_DrawDMStats
//
//========================================================================

//==============================================================================
//
// IN_DrawDMStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawDMStats;
var
  LI: integer;
  LJ: integer;
  LYpos: integer;
  LXpos: integer;
  LKpos: integer;
begin
  LXpos := 90;
  LYpos := 55;

  IN_DrTextB('TOTAL', 265, 30);
  TMenuRoutines.M_WriteText(140, 8, 'VICTIMS');
  for LI := 0 to 6 do
    TMenuRoutines.M_WriteText(10, 80 + 9 * LI, KillersText[LI]);
  if TIntermissionRoutines.intertime < 20 then
  begin
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
      begin
        TVideoRoutines.V_DrawPatch(40, ((LYpos * FRACUNIT) + TIntermissionData.dSlideY[LI] * TIntermissionRoutines.intertime) div FRACUNIT,
          SCN_TMP,
            TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceOkayBase + LI, PU_CACHE), false); // V_DrawShadowedPatch
        TVideoRoutines.V_DrawPatch(((LXpos * FRACUNIT) + TIntermissionData.dSlideX[LI] * TIntermissionRoutines.intertime) div FRACUNIT, 18,
          SCN_TMP,
            TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceDeadBase + LI, PU_CACHE), false);  // V_DrawShadowedPatch
      end;
    end;
    TIntermissionData.in_sounds3 := 0;
    exit;
  end;

  if (TIntermissionRoutines.intertime >= 20) and (TIntermissionData.in_sounds3 < 1) then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(sfx_dorcls));
    inc(TIntermissionData.in_sounds3);
  end;

  if (TIntermissionRoutines.intertime >= 100) and (TIntermissionData.slaughterboy <> 0) and (TIntermissionData.in_sounds3 < 2) then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(sfx_wpnup));
    inc(TIntermissionData.in_sounds3);
  end;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] then
    begin
      if (TIntermissionRoutines.intertime < 100) or (LI = TGameSession.ConsolePlayer) then
      begin
        TVideoRoutines.V_DrawPatch(40, LYpos, SCN_TMP, TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceOkayBase + LI, PU_CACHE), false); // V_DrawShadowedPatch
        TVideoRoutines.V_DrawPatch(LXpos, 18, SCN_TMP, TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceDeadBase + LI, PU_CACHE), false); // V_DrawShadowedPatch
      end
      else
      begin
        TVideoRoutines.V_DrawPatch(40, LYpos, SCN_TMP, TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceOkayBase + LI, PU_CACHE), false); // V_DrawFuzzPatch
        TVideoRoutines.V_DrawPatch(LXpos, 18, SCN_TMP, TWadRoutines.W_CacheLumpNum(TIntermissionData.patchFaceDeadBase + LI, PU_CACHE), false); // V_DrawFuzzPatch
      end;
      LKpos := 86;
      for LJ := 0 to MAXPLAYERS - 1 do
      begin
        if TGameSession.PlayerInGame[LJ] then
        begin
          IN_DrawNumber(TGameSession.Players[LI].frags[LJ], LKpos, LYpos + 10, 3);
          LKpos := LKpos + 43;
        end;
      end;
      if (TIntermissionData.slaughterboy and (1 shl LI)) <> 0 then
      begin
        if TIntermissionRoutines.intertime and 16 = 0 then
        begin
          IN_DrawNumber(TIntermissionData.totalFrags[LI], 263, LYpos + 10, 3);
        end;
      end
      else
      begin
        IN_DrawNumber(TIntermissionData.totalFrags[LI], 263, LYpos + 10, 3);
      end;
      LYpos := LYpos + 36;
      LXpos := LXpos + 43;
    end;
  end;
end;

//========================================================================
//
// IN_DrawOldLevel
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawOldLevel;
var
  LI: integer;
begin
  IN_DrawFinished;

  if TIntermissionData.enterpic = '' then
  begin
    if TIntermissionData.wbs.last + 1 = 9 then
    begin
      for LI := 0 to TGameSession.GameMap - 1 do
      begin
        TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][LI].x, YAHspot[TGameSession.GameEpisode - 1][LI].y,
          SCN_TMP,
            TIntermissionData.patchBEENTHERE, false);
      end;
      if TIntermissionRoutines.intertime and 16 = 0 then
      begin
        TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][8].x, YAHspot[TGameSession.GameEpisode - 1][8].y,
          SCN_TMP,
            TIntermissionData.patchBEENTHERE, false);
      end;
    end
    else
    begin
      for LI := 0 to TIntermissionData.wbs.last do
      begin
        TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][LI].x, YAHspot[TGameSession.GameEpisode - 1][LI].y,
          SCN_TMP,
            TIntermissionData.patchBEENTHERE, false);
      end;
      if TGameSession.Players[TGameSession.ConsolePlayer].didsecret then
      begin
        TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][8].x, YAHspot[TGameSession.GameEpisode - 1][8].y,
          SCN_TMP,
            TIntermissionData.patchBEENTHERE, false);
      end;
      if TIntermissionRoutines.intertime and 16 = 0 then
      begin
        TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][TIntermissionData.wbs.last].x, YAHspot[TGameSession.GameEpisode - 1][TIntermissionData.wbs.last].y,
          SCN_TMP,
            TIntermissionData.patchBEENTHERE, false);
      end;
    end;
  end;
end;

//========================================================================
//
// IN_DrawYAH
//
//========================================================================
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawYAH;
var
  LI: integer;
  LPrevmap: integer;
begin
  IN_DrawEntering(10);

  if (TIntermissionData.enterpic = '') or (Assigned(TIntermissionData.wbs.lastmapinfo)) then
  begin
    if TIntermissionData.wbs.last = 8 then
      LPrevmap := TGameSession.GameMap - 1
    else
      LPrevmap := TIntermissionData.wbs.last;

    for LI := 0 to LPrevmap - 1 do
      TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][LI].x, YAHspot[TGameSession.GameEpisode - 1][LI].y,
        SCN_TMP,
          TIntermissionData.patchBEENTHERE, false);

    if TGameSession.Players[TGameSession.ConsolePlayer].didsecret then
      TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][8].x, YAHspot[TGameSession.GameEpisode - 1][8].y,
        SCN_TMP,
          TIntermissionData.patchBEENTHERE, false);

    if (TIntermissionRoutines.intertime and 16 = 0) or (TIntermissionData.interstate = 3) then
    begin // draw the destination 'X'
      TVideoRoutines.V_DrawPatch(YAHspot[TGameSession.GameEpisode - 1][TGameSession.GameMap - 1].x, YAHspot[TGameSession.GameEpisode - 1][TGameSession.GameMap - 1].y,
        SCN_TMP,
          TIntermissionData.patchGOINGTHERE, false);
    end;
  end;
end;

//========================================================================
//
// IN_Drawer
//
//========================================================================

//==============================================================================
//
// IN_Drawer
//
//==============================================================================
class procedure TIntermissionRoutines.IN_Drawer;
begin
  if not TIntermissionData.intermission then
    exit;

  if TIntermissionData.interstate = 3 then
    exit;

  TWorkerRoutines.MT_ZeroMemory(TVideoDataRoutines.screens[SCN_TMP], 320 * 200);

  if (TIntermissionData.oldinterstate <> 2) and (TIntermissionData.interstate = 2) then
    TSoundRoutines.S_StartSound(nil, Ord(sfx_pstop));

  TIntermissionData.oldinterstate := TIntermissionData.interstate;
  case TIntermissionData.interstate of
    0: // draw stats
      begin
        TIntermissionLocalRoutines.IN_DrawStatBack;
        case TIntermissionData.gametype of
          gt_single:
            TIntermissionLocalRoutines.IN_DrawSingleStats;
          gt_cooperative:
            TIntermissionLocalRoutines.IN_DrawCoopStats;
          gt_deathmatch:
            TIntermissionLocalRoutines.IN_DrawDMStats;
        end;
      end;
    1: // leaving old level
      begin
        if TIntermissionData.enterpic <> '' then
        begin
          TVideoRoutines.V_TileScreen8(TIntermissionData.enterpic, SCN_TMP);
          TIntermissionLocalRoutines.IN_DrawFinished;
        end
        else if TGameSession.GameEpisode < 4 then
        begin
          TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TIntermissionData.patchINTERPIC);
          TIntermissionLocalRoutines.IN_DrawOldLevel;
        end;
      end;
    2: // going to the next level
      begin
        if TIntermissionData.enterpic <> '' then
        begin
          TVideoRoutines.V_TileScreen8(TIntermissionData.enterpic, SCN_TMP);
          TIntermissionLocalRoutines.IN_DrawEntering(10);
        end
        else if TGameSession.GameEpisode < 4 then
        begin
          TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TIntermissionData.patchINTERPIC);
          TIntermissionLocalRoutines.IN_DrawYAH;
        end;
      end;
    3: // waiting before going to the next level
      begin
        if TIntermissionData.enterpic <> '' then
          TVideoRoutines.V_TileScreen8(TIntermissionData.enterpic, SCN_TMP)
        else if TGameSession.GameEpisode < 4 then
          TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TIntermissionData.patchINTERPIC);
      end;
   else
     I_Error('IN_Drawer(): Intermission state (%d) out of range.', [TIntermissionData.interstate]);
  end;

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

end.
