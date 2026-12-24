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

unit in_stuff;

{$I Doom32.inc}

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
    class procedure IN_DrNumber(AVal: integer; AX, AY: integer; AWrapThresh: integer); static;
    class procedure IN_DrNumberBold(AVal: integer; AX, AY: integer; AWrapThresh: integer); static;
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
  LI: integer;
  LJ: integer;
  LOldCluster: integer;
  LSlaughterfrags: integer;
  LSlaughtercount: integer;
  LPlayercount: integer;
  LMsgLumpName: string;
  LMsgSize: integer;
begin
  if TGameSession.DeathMatch = 0 then
  begin
    TIntermissionData.gametype := gt_single;
    TIntermissionData.HubCount := 0;
    LOldCluster := TMapInfoRoutines.P_GetMapCluster(TGameSession.GameMap);
    if LOldCluster <> TMapInfoRoutines.P_GetMapCluster(TGameSession.LeaveMap) then
    begin
      if (LOldCluster >= 1) and (LOldCluster <= 5) then
      begin
        TDelphiRoutines.sprintf(LMsgLumpName, 'clus%dmsg', [LOldCluster]);
        TIntermissionData.HubText := TWadRoutines.W_TextLumpName(LMsgLumpName);
        LMsgSize := Length(TIntermissionData.HubText);
        if LMsgSize >= MAX_INTRMSN_MESSAGE_SIZE then
          I_Error('IN_InitStats(): Cluster message too long (%s)', [LMsgLumpName]);
        TIntermissionData.HubCount := LMsgSize * TEXTSPEED + TEXTWAIT;
        TSoundRoutines.S_ChangeMusic(Ord(mus_hub), true);
      end;
    end;
  end
  else
  begin
    TIntermissionData.gametype := gt_deathmatch;
    TIntermissionData.slaughterboy := 0;
    LSlaughterfrags := -9999;
    LPlayercount := 0;
    LSlaughtercount := 0;
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      TIntermissionData.totalFrags[LI] := 0;
      if TGameSession.PlayerInGame[LI] then
      begin
        inc(LPlayercount);
        for LJ := 0 to MAXPLAYERS - 1 do
        begin
          if TGameSession.PlayerInGame[LJ] then
          begin
            TIntermissionData.totalFrags[LI] := TIntermissionData.totalFrags[LI] + TGameSession.Players[LI].frags[LJ];
          end;
        end;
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
  LI: integer;
begin
  if (TIntermissionData.HubCount <> 0) or (TIntermissionData.gametype = gt_deathmatch) then
  begin
    TIntermissionData.patchINTERPIC := TWadRoutines.W_CacheLumpName('INTERPIC', PU_STATIC);
    TIntermissionData.FontBLumpBase := TWadRoutines.W_GetNumForName('FONTB16');
    for LI := 0 to 9 do
      TIntermissionData.FontBNumbers[LI] := TWadRoutines.W_CacheLumpNum(TIntermissionData.FontBLumpBase + LI, PU_STATIC);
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
  LI: integer;
begin
  if (TIntermissionData.HubCount <> 0) or (TIntermissionData.gametype = gt_deathmatch) then
  begin
    TZoneRoutines.Z_ChangeTag(TIntermissionData.patchINTERPIC, PU_CACHE);
    for LI := 0 to 9 do
      TZoneRoutines.Z_ChangeTag(TIntermissionData.FontBNumbers[LI], PU_CACHE);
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
  LI: integer;
  LPalette: PByteArray;
begin
  LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  TVideoRoutines.V_SetDisplayPalette(LPalette);
  TVideoRoutines.V_SetPalette(LPalette);
  TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);

  TIntermissionLocalRoutines.IN_InitStats;
  TIntermissionLocalRoutines.IN_LoadPics;
  TIntermissionData.intermission := true;
  TIntermissionData.interstate := 0;
  TIntermissionData.skipintermission := false;
  TIntermissionData.intertime := 0;
  TAutomapRoutines.AM_Stop;
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[LI].messageTics := 0;
    TGameSession.Players[LI]._message := '';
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
        begin
          TIntermissionData.skipintermission := true;
        end;
        LPlayer.attackdown := true;
      end
      else
      begin
        LPlayer.attackdown := false;
      end;
      if LPlayer.cmd.buttons and BT_USE <> 0 then
      begin
        if not LPlayer.usedown then
        begin
          TIntermissionData.skipintermission := true;
        end;
        LPlayer.usedown := true;
      end
      else
      begin
        LPlayer.usedown := false;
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
  LI, LCount: integer;
  LCx, LCy: integer;
  LW: Ppatch_t;
  LC: char;
begin
  LCy := 5;
  LCx := 10;
  LCount := (TIntermissionData.intertime - 10) div TEXTSPEED;
  if LCount < 0 then
    exit;

  if LCount > Length(TIntermissionData.HubText) then
    LCount := Length(TIntermissionData.HubText);

  for LI := 1 to LCount do
  begin
    LC := TIntermissionData.HubText[LI];

    if LC = #10 then
    begin
      LCx := 10;
      LCy := LCy + 9;
      continue;
    end;

    if Ord(LC) < 32 then
    begin
      continue;
    end;

    LC := TDelphiRoutines.toupper(LC);
    if Ord(LC) = 32 then
    begin
      LCx := LCx + 5;
      continue;
    end;

    LW := TWadRoutines.W_CacheLumpNum(TIntermissionData.FontABaseLump + Ord(LC) - 33, PU_CACHE);
    if LCx + LW.width > TGameDefState.SCREENWIDTH then
      break;
    TVideoRoutines.V_DrawPatch(LCx, LCy, SCN_TMP, LW, false);
    LCx := LCx + LW.width;
  end;
end;

//==============================================================================
//
// IN_DrNumber
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrNumber(AVal: integer; AX, AY: integer; AWrapThresh: integer);
var
  LBuff: string;
begin
  if not ((AVal < -9) and (AWrapThresh < 1000)) then
  begin
    if AVal >= AWrapThresh then
      TDelphiRoutines.sprintf(LBuff, '%d', [AVal mod AWrapThresh])
    else
      TDelphiRoutines.sprintf(LBuff, '%d', [AVal]);
  end
  else
    LBuff := 'XX';
  TMenuRoutines.M_WriteText(AX - TMenuRoutines.M_StringWidth(LBuff) div 2, AY, LBuff);
end;

//==============================================================================
//
// IN_DrNumberBold
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrNumberBold(AVal: integer; AX, AY: integer; AWrapThresh: integer);
var
  LBuff: string;
begin
  if not ((AVal < -9) and (AWrapThresh < 1000)) then
  begin
    if AVal >= AWrapThresh then
      TDelphiRoutines.sprintf(LBuff, '%d', [AVal mod AWrapThresh])
    else
      TDelphiRoutines.sprintf(LBuff, '%d', [AVal]);
  end
  else
    LBuff := 'XX';
  TMenuRoutines.M_WriteTextYellow(AX - TMenuRoutines.M_StringWidth(LBuff) div 2, AY, LBuff);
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
  LI, LJ: integer;
  LXPos, LYPos: fixed_t;
  LXDelta, LYDelta: fixed_t;
  LXStart, LScale: fixed_t;
  LX, LY: integer;
  LBold: boolean;
  LTemp: integer;
begin
  TVideoRoutines.V_DrawPatch(TALLY_TOP_X, TALLY_TOP_Y, SCN_TMP, 'tallytop', false);
  TVideoRoutines.V_DrawPatch(TALLY_LEFT_X, TALLY_LEFT_Y, SCN_TMP, 'tallylft', false);
  if TIntermissionData.intertime < TALLY_EFFECT_TICKS then
  begin
    TIntermissionData.showTotals := false;
    LScale := (TIntermissionData.intertime * FRACUNIT) div TALLY_EFFECT_TICKS;
    LXDelta := TEngineFixedRoutines.FixedMul(LScale, TALLY_FINAL_X_DELTA);
    LYDelta := TEngineFixedRoutines.FixedMul(LScale, TALLY_FINAL_Y_DELTA);
    LXStart := TALLY_START_XPOS - TEngineFixedRoutines.FixedMul(LScale, TALLY_START_XPOS - TALLY_STOP_XPOS);
    LYPos := TALLY_START_YPOS - TEngineFixedRoutines.FixedMul(LScale, TALLY_START_YPOS - TALLY_STOP_YPOS);
  end
  else
  begin
    LXDelta := TALLY_FINAL_X_DELTA;
    LYDelta := TALLY_FINAL_Y_DELTA;
    LXStart := TALLY_STOP_XPOS;
    LYPos := TALLY_STOP_YPOS;
  end;
  if (TIntermissionData.intertime >= TALLY_EFFECT_TICKS) and not TIntermissionData.showTotals then
  begin
    TIntermissionData.showTotals := true;
    TSoundRoutines.S_StartSound(nil, Ord(SFX_PLATFORM_STOP));
  end;
  LY := TEngineFixedRoutines.FixedInt(LYPos);
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    LXPos := LXStart;
    for LJ := 0 to MAXPLAYERS - 1 do
    begin
      LX := TEngineFixedRoutines.FixedInt(LXPos);
      LBold := (LI = TGameSession.ConsolePlayer) or (LJ = TGameSession.ConsolePlayer);
      if TGameSession.PlayerInGame[LI] and TGameSession.PlayerInGame[LJ] then
      begin
        if LBold then
        begin
          IN_DrNumberBold(TGameSession.Players[LI].frags[LJ], LX, LY, 100);
        end
        else
        begin
          IN_DrNumber(TGameSession.Players[LI].frags[LJ], LX, LY, 100);
        end;
      end
      else
      begin
        LTemp := TMenuRoutines.M_StringWidth('--') div 2;
        if LBold then
        begin
          TMenuRoutines.M_WriteTextYellow(LX - LTemp, LY, '--');
        end
        else
        begin
          TMenuRoutines.M_WriteText(LX - LTemp, LY, '--');
        end;
      end;
      LXPos := LXPos + LXDelta
    end;
    if TIntermissionData.showTotals and
       TGameSession.PlayerInGame[LI] and
       not ( (TIntermissionData.slaughterboy and (1 shl LI) <> 0) and (TIntermissionData.intertime and 16 <> 0)) then
    begin
      IN_DrNumber(TIntermissionData.totalFrags[LI], TALLY_TOTALS_X, LY, 1000);
    end;
    LYPos := LYPos + LYDelta;
    LY := TEngineFixedRoutines.FixedInt(LYPos);
  end;
end;

//==============================================================================
//
// IN_DrawTravel
//
//==============================================================================
class procedure TIntermissionLocalRoutines.IN_DrawTravel;
var
  LR: integer;
  LPal: PByteArray;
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
    LR := TVideoRoutines.V_FindAproxColorIndex(@TVideoRoutines.curpal, $FF0000);
    TDelphiRoutines.memset(@TVideoDataRoutines.screens[SCN_TMP][0], LR, 320 * 200);
  end
  else
  begin
    TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][0], TWadRoutines.W_CacheLumpNum(TIntermissionData.travelpic, PU_CACHE), 320 * 200);
    LPal := TWadRoutines.W_CacheLumpNum(TIntermissionData.travelpal, PU_STATIC);
    TVideoRoutines.V_SetDisplayPalette(LPal);
    TVideoRoutines.V_SetPalette(LPal);
    TZoneRoutines.Z_ChangeTag(LPal, PU_CACHE);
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
