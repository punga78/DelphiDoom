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

{$I Doom32.inc}

unit in_stuff;

// Intermission stuff

interface

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TIntermissionRoutines = class sealed
  public
    //==============================================================================
    //
    // IN_Start
    //
    //==============================================================================
    /// <summary>
    ///   Starts the intermission: sets the palette, loads the pictures and statistics and resets its state
    /// </summary>
    class procedure IN_Start; static;

    //==============================================================================
    //
    // IN_Ticker
    //
    //==============================================================================
    /// <summary>Per-tic update of the intermission: waits at the end, checks for skip and advances its clock</summary>
    class procedure IN_Ticker; static;

    //==============================================================================
    //
    // IN_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the intermission background and statistics; returns False when no intermission is active or it is in the
    ///   wait state
    /// </summary>
    class function IN_Drawer: boolean; static;
  end;


implementation

uses
  d_delphi,
  i_system,
  am_map,
  d_player,
  d_event,
  g_game,
  m_menu,
  m_fixed,
  p_mapinfo,
  r_defs,
  v_data,
  v_video,
  s_sound,
  sounddata,
  s_sndseq,
  doomdef,
  w_wad,
  z_zone;

type
  gametype_t = (
    gt_single,
    gt_cooperative,
    gt_deathmatch
  );

const
  TEXTSPEED = 3;
  TEXTWAIT = 140;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TIntermissionData = class sealed
  public
    class var
      intermission: boolean;
      skipintermission: boolean;
      interstate: integer;
      gametype: gametype_t;
      cnt: integer;
      slaughterboy: integer; // in DM, the player with the most kills
      patchINTERPIC: Ppatch_t;
      FontBNumbers: array[0..9] of Ppatch_t;
      FontBNegative: Ppatch_t;
      FontBSlash: Ppatch_t;
      FontBPercent: Ppatch_t;
      FontABaseLump: integer;
      FontBLump: integer;
      FontBLumpBase: integer;
      totalFrags: array[0..MAXPLAYERS - 1] of integer;
      HubCount: integer;
      triedToSkip: boolean;
      showTotals: boolean;
      HubText: string;
    const
      // Typed constants the unit writes: the same data as the old variables with a value (issue #277)
      intertime: integer = -1;
      travelpic: integer = -2;
      travelpal: integer = -2;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TIntermissionLocalRoutines = class sealed
  public
    class procedure IN_InitStats; static;
    class procedure IN_LoadPics; static;
    class procedure IN_UnloadPics; static;
    class procedure IN_Stop; static;
    class procedure IN_WaitStop; static;
    class procedure IN_CheckForSkip; static;
    class procedure IN_DrawHubText; static;
    class procedure IN_DrNumber(val: integer; x, y: integer; wrapThresh: integer); static;
    class procedure IN_DrNumberBold(val: integer; x, y: integer; wrapThresh: integer); static;
    class procedure IN_DrDeathTally; static;
    class procedure IN_DrawTravel; static;
  end;

//==============================================================================
//
// IN_InitStats
//
//   Initializes the stats for single player mode
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_InitStats;
var
  i: integer;
  j: integer;
  oldCluster: integer;
  slaughterfrags: integer;
  slaughtercount: integer;
  playercount: integer;
  msgLumpName: string;
  msgSize: integer;
begin
  if TGameSession.DeathMatch = 0 then
  begin
    TIntermissionData.gametype := gt_single;
    TIntermissionData.HubCount := 0;
    oldCluster := TMapInfoRoutines.P_GetMapCluster(TGameSession.GameMap);
    if oldCluster <> TMapInfoRoutines.P_GetMapCluster(TGameSession.LeaveMap) then
    begin
      if (oldCluster >= 1) and (oldCluster <= 5) then
      begin
        TDelphiRoutines.sprintf(msgLumpName, 'clus%dmsg', [oldCluster]);
        TIntermissionData.HubText := TWadRoutines.W_TextLumpName(msgLumpName);
        msgSize := Length(TIntermissionData.HubText);
        if msgSize >= MAX_INTRMSN_MESSAGE_SIZE then
          I_Error('IN_InitStats(): Cluster message too long (%s)', [msgLumpName]);
        TIntermissionData.HubCount := msgSize * TEXTSPEED + TEXTWAIT;
        TSoundRoutines.S_ChangeMusic(Ord(mus_hub), true);
      end;
    end;
  end
  else
  begin
    TIntermissionData.gametype := gt_deathmatch;
    TIntermissionData.slaughterboy := 0;
    slaughterfrags := -9999;
    playercount := 0;
    slaughtercount := 0;
    for i := 0 to MAXPLAYERS - 1 do
    begin
      TIntermissionData.totalFrags[i] := 0;
      if TGameSession.PlayerInGame[i] then
      begin
        inc(playercount);
        for j := 0 to MAXPLAYERS - 1 do
        begin
          if TGameSession.PlayerInGame[j] then
          begin
            TIntermissionData.totalFrags[i] := TIntermissionData.totalFrags[i] + TGameSession.Players[i].frags[j];
          end;
        end;
      end;
      if TIntermissionData.totalFrags[i] > slaughterfrags then
      begin
        TIntermissionData.slaughterboy := 1 shl i;
        slaughterfrags := TIntermissionData.totalFrags[i];
        slaughtercount := 1;
      end
      else if TIntermissionData.totalFrags[i] = slaughterfrags then
      begin
        TIntermissionData.slaughterboy := TIntermissionData.slaughterboy or (1 shl i);
        inc(slaughtercount);
      end;
    end;
    if playercount = slaughtercount then
    begin // don't do the slaughter stuff if everyone is equal
      TIntermissionData.slaughterboy := 0;
    end;
    TSoundRoutines.S_ChangeMusic(Ord(mus_hub), true);
  end;
end;

//==============================================================================
//
// IN_LoadPics
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_LoadPics;
var
  i: integer;
begin
  if (TIntermissionData.HubCount <> 0) or (TIntermissionData.gametype = gt_deathmatch) then
  begin
    TIntermissionData.patchINTERPIC := TWadRoutines.W_CacheLumpName('INTERPIC', PU_STATIC);
    TIntermissionData.FontBLumpBase := TWadRoutines.W_GetNumForName('FONTB16');
    for i := 0 to 9 do
      TIntermissionData.FontBNumbers[i] := TWadRoutines.W_CacheLumpNum(TIntermissionData.FontBLumpBase + i, PU_STATIC);
    TIntermissionData.FontBLump := TWadRoutines.W_GetNumForName('FONTB_S') + 1;
    TIntermissionData.FontBNegative := TWadRoutines.W_CacheLumpName('FONTB13', PU_STATIC);
    TIntermissionData.FontABaseLump := TWadRoutines.W_GetNumForName('FONTA_S') + 1;

    TIntermissionData.FontBSlash := TWadRoutines.W_CacheLumpName('FONTB15', PU_STATIC);
    TIntermissionData.FontBPercent := TWadRoutines.W_CacheLumpName('FONTB05', PU_STATIC);
  end;
end;

//==============================================================================
//
// IN_UnloadPics
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_UnloadPics;
var
  i: integer;
begin
  if (TIntermissionData.HubCount <> 0) or (TIntermissionData.gametype = gt_deathmatch) then
  begin
    TZoneRoutines.Z_ChangeTag(TIntermissionData.patchINTERPIC, PU_CACHE);
    for i := 0 to 9 do
      TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBNumbers[i], PU_CACHE);
    TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBNegative, PU_CACHE);
    TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBSlash, PU_CACHE);
    TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBPercent, PU_CACHE);
  end;
end;

//==============================================================================
//
// IN_Start
//
//==============================================================================
class procedure TIntermissionRoutines.IN_Start;
var
  i: integer;
  palette: PByteArray;
begin
  palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  TVideoRoutines.V_SetDisplayPalette(palette);
  TVideoRoutines.V_SetPalette(palette);
  TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);

  TIntermissionLocalRoutines.IN_InitStats;
  TIntermissionLocalRoutines.IN_LoadPics;
  TIntermissionData.intermission := true;
  TIntermissionData.interstate := 0;
  TIntermissionData.skipintermission := false;
  TIntermissionData.intertime := 0;
  TAutomapRoutines.AM_Stop;
  for i := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[i].messageTics := 0;
    TGameSession.Players[i]._message := '';
  end;
  TSoundSequenceRoutines.S_StopAllSequences;
end;

//
// WaitStop
//

//==============================================================================
//
// IN_Stop
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_Stop;
begin
  TIntermissionData.intermission := false;
  IN_UnloadPics;
end;

//==============================================================================
//
// IN_WaitStop
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_WaitStop;
begin
  dec(TIntermissionData.cnt);
  if TIntermissionData.cnt <= 0 then
  begin
    IN_Stop;
    TGameSession.GameAction := ga_leavemap;
  end;
end;

//
// IN_CheckForSkip
//
//   Check to see if any player hit a key

//==============================================================================
//
// IN_CheckForSkip
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_CheckForSkip;
var
  i: integer;
  player: Pplayer_t;
begin
  for i := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[i] then
    begin
      player := @TGameSession.Players[i];
      if player.cmd.buttons and BT_ATTACK <> 0 then
      begin
        if not player.attackdown then
        begin
          TIntermissionData.skipintermission := true;
        end;
        player.attackdown := true;
      end
      else
      begin
        player.attackdown := false;
      end;
      if player.cmd.buttons and BT_USE <> 0 then
      begin
        if not player.usedown then
        begin
          TIntermissionData.skipintermission := true;
        end;
        player.usedown := true;
      end
      else
      begin
        player.usedown := false;
      end;
    end;
  end;
  if (TGameSession.DeathMatch <> 0) and (TIntermissionData.intertime < 140) then
  begin // wait for 4 seconds before allowing a skip
    if TIntermissionData.skipintermission then
    begin
      TIntermissionData.triedToSkip := true;
      TIntermissionData.skipintermission := false;
    end;
  end
  else
  begin
    if TIntermissionData.triedToSkip then
    begin
      TIntermissionData.skipintermission := true;
      TIntermissionData.triedToSkip := false;
    end;
  end;
end;

//==============================================================================
//
// IN_Ticker
//
//==============================================================================
class procedure TIntermissionRoutines.IN_Ticker;
begin
  if not TIntermissionData.intermission then
    exit;

  if TIntermissionData.interstate <> 0 then
  begin
    TIntermissionLocalRoutines.IN_WaitStop;
    exit;
  end;

  TIntermissionData.skipintermission := false;
  TIntermissionLocalRoutines.IN_CheckForSkip;
  inc(TIntermissionData.intertime);
  if TIntermissionData.skipintermission or ((TIntermissionData.gametype = gt_single) and (TIntermissionData.HubCount = 0)) then
  begin
    TIntermissionData.interstate := 1;
    TIntermissionData.cnt := 10;
    TIntermissionData.skipintermission := false;
  end;
end;

//==============================================================================
//
// IN_DrawHubText
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawHubText;
var
  i, count: integer;
  cx, cy: integer;
  w: Ppatch_t;
  c: char;
begin
  cy := 5;
  cx := 10;
  count := (TIntermissionData.intertime - 10) div TEXTSPEED;
  if count < 0 then
    exit;

  if count > Length(TIntermissionData.HubText) then
    count := Length(TIntermissionData.HubText);

  for i := 1 to count do
  begin
    c := TIntermissionData.HubText[i];

    if c = #10 then
    begin
      cx := 10;
      cy := cy + 9;
      continue;
    end;

    if Ord(c) < 32 then
    begin
      continue;
    end;

    c := TDelphiRoutines.toupper(c);
    if Ord(c) = 32 then
    begin
      cx := cx + 5;
      continue;
    end;

    w := TWadRoutines.W_CacheLumpNum(TIntermissionData.FontABaseLump + Ord(c) - 33, PU_CACHE);
    if cx + w.width > TGameDefState.SCREENWIDTH then
      break;
    TVideoRoutines.V_DrawPatch(cx, cy, SCN_TMP, w, false);
    cx := cx + w.width;
  end;
end;

//==============================================================================
//
// IN_DrNumber
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrNumber(val: integer; x, y: integer; wrapThresh: integer);
var
  buff: string;
begin
  if not ((val < -9) and (wrapThresh < 1000)) then
  begin
    if val >= wrapThresh then
      TDelphiRoutines.sprintf(buff, '%d', [val mod wrapThresh])
    else
      TDelphiRoutines.sprintf(buff, '%d', [val]);
  end
  else
    buff := 'XX';
  TMenuRoutines.M_WriteText(x - TMenuRoutines.M_StringWidth(buff) div 2, y, buff);
end;

//==============================================================================
//
// IN_DrNumberBold
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrNumberBold(val: integer; x, y: integer; wrapThresh: integer);
var
  buff: string;
begin
  if not ((val < -9) and (wrapThresh < 1000)) then
  begin
    if val >= wrapThresh then
      TDelphiRoutines.sprintf(buff, '%d', [val mod wrapThresh])
    else
      TDelphiRoutines.sprintf(buff, '%d', [val]);
  end
  else
    buff := 'XX';
  TMenuRoutines.M_WriteTextYellow(x - TMenuRoutines.M_StringWidth(buff) div 2, y, buff);
end;

//
// IN_DrDeathTally
//

const
  TALLY_EFFECT_TICKS = 20;
  TALLY_FINAL_X_DELTA = (23 * FRACUNIT);
  TALLY_FINAL_Y_DELTA = (13 * FRACUNIT);
  TALLY_START_XPOS = (178 * FRACUNIT);
  TALLY_STOP_XPOS = (90 * FRACUNIT);
  TALLY_START_YPOS = (132 * FRACUNIT);
  TALLY_STOP_YPOS = (83 * FRACUNIT);
  TALLY_TOP_X = 85;
  TALLY_TOP_Y = 9;
  TALLY_LEFT_X = 7;
  TALLY_LEFT_Y = 71;
  TALLY_TOTALS_X = 291;

//==============================================================================
//
// IN_DrDeathTally
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrDeathTally;
var
  i, j: integer;
  xPos, yPos: fixed_t;
  xDelta, yDelta: fixed_t;
  xStart, scale: fixed_t;
  x, y: integer;
  bold: boolean;
  temp: integer;
begin
  TVideoRoutines.V_DrawPatch(TALLY_TOP_X, TALLY_TOP_Y, SCN_TMP, 'tallytop', false);
  TVideoRoutines.V_DrawPatch(TALLY_LEFT_X, TALLY_LEFT_Y, SCN_TMP, 'tallylft', false);
  if TIntermissionData.intertime < TALLY_EFFECT_TICKS then
  begin
    TIntermissionData.showTotals := false;
    scale := (TIntermissionData.intertime * FRACUNIT) div TALLY_EFFECT_TICKS;
    xDelta := TEngineFixedRoutines.FixedMul(scale, TALLY_FINAL_X_DELTA);
    yDelta := TEngineFixedRoutines.FixedMul(scale, TALLY_FINAL_Y_DELTA);
    xStart := TALLY_START_XPOS - TEngineFixedRoutines.FixedMul(scale, TALLY_START_XPOS - TALLY_STOP_XPOS);
    yPos := TALLY_START_YPOS - TEngineFixedRoutines.FixedMul(scale, TALLY_START_YPOS - TALLY_STOP_YPOS);
  end
  else
  begin
    xDelta := TALLY_FINAL_X_DELTA;
    yDelta := TALLY_FINAL_Y_DELTA;
    xStart := TALLY_STOP_XPOS;
    yPos := TALLY_STOP_YPOS;
  end;
  if (TIntermissionData.intertime >= TALLY_EFFECT_TICKS) and not TIntermissionData.showTotals then
  begin
    TIntermissionData.showTotals := true;
    TSoundRoutines.S_StartSound(nil, Ord(SFX_PLATFORM_STOP));
  end;
  y := TEngineFixedRoutines.FixedInt(yPos);
  for i := 0 to MAXPLAYERS - 1 do
  begin
    xPos := xStart;
    for j := 0 to MAXPLAYERS - 1 do
    begin
      x := TEngineFixedRoutines.FixedInt(xPos);
      bold := (i = TGameSession.ConsolePlayer) or (j = TGameSession.ConsolePlayer);
      if TGameSession.PlayerInGame[i] and TGameSession.PlayerInGame[j] then
      begin
        if bold then
        begin
          IN_DrNumberBold(TGameSession.Players[i].frags[j], x, y, 100);
        end
        else
        begin
          IN_DrNumber(TGameSession.Players[i].frags[j], x, y, 100);
        end;
      end
      else
      begin
        temp := TMenuRoutines.M_StringWidth('--') div 2;
        if bold then
        begin
          TMenuRoutines.M_WriteTextYellow(x - temp, y, '--');
        end
        else
        begin
          TMenuRoutines.M_WriteText(x - temp, y, '--');
        end;
      end;
      xPos := xPos + xDelta
    end;
    if TIntermissionData.showTotals and
       TGameSession.PlayerInGame[i] and
       not ( (TIntermissionData.slaughterboy and (1 shl i) <> 0) and (TIntermissionData.intertime and 16 <> 0)) then
    begin
      IN_DrNumber(TIntermissionData.totalFrags[i], TALLY_TOTALS_X, y, 1000);
    end;
    yPos := yPos + yDelta;
    y := TEngineFixedRoutines.FixedInt(yPos);
  end;
end;

//==============================================================================
//
// IN_DrawTravel
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawTravel;
var
  r: integer;
  pal: PByteArray;
begin
  if TIntermissionData.travelpic = -2 then
  begin
    TIntermissionData.travelpic := TWadRoutines.W_CheckNumForName('TRAVLPIC');
    TIntermissionData.travelpal := TWadRoutines.W_CheckNumForName('TRAVLPAL');
    if (TIntermissionData.travelpic = -1) or (TIntermissionData.travelpal = -1) then
    begin
      TIntermissionData.travelpic := -1;
      TIntermissionData.travelpal := -1;
    end;
  end
  else if TIntermissionData.travelpic = -1 then
  begin
    r := TVideoRoutines.V_FindAproxColorIndex(@TVideoRoutines.curpal, $FF0000);
    TDelphiRoutines.memset(@TVideoDataRoutines.screens[SCN_TMP][0], r, 320 * 200);
  end
  else
  begin
    TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][0], TWadRoutines.W_CacheLumpNum(TIntermissionData.travelpic, PU_CACHE), 320 * 200);
    pal := TWadRoutines.W_CacheLumpNum(TIntermissionData.travelpal, PU_STATIC);
    TVideoRoutines.V_SetDisplayPalette(pal);
    TVideoRoutines.V_SetPalette(pal);
    TZoneRoutines.Z_ChangeTag(pal, PU_CACHE);
  end;
end;

//==============================================================================
//
// IN_Drawer
//
//==============================================================================
class function TIntermissionRoutines.IN_Drawer: boolean;
begin
  if not TIntermissionData.intermission then
    result := false
  else if TIntermissionData.interstate <> 0 then
    result := false
  else
    result := true;

  if result then
  begin
    TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][0], TIntermissionData.patchINTERPIC, 320 * 200);
    if TIntermissionData.gametype = gt_single then
    begin
      if TIntermissionData.HubCount <> 0 then
        TIntermissionLocalRoutines.IN_DrawHubText;
    end
    else
      TIntermissionLocalRoutines.IN_DrDeathTally;
  end
  else
    TIntermissionLocalRoutines.IN_DrawTravel;

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

end.
