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
// Game completion, final screen animation.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit f_finale;

interface

uses
  d_event;

{ Called by main loop. }

{ Called by main loop. }

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleRoutines = class sealed
  public
    const
      bgflatE1: string = 'FLOOR25';   // end of Heretic Episode 1
      bgflatE2: string = 'FLATHUH1';  // end of Heretic Episode 2
      bgflatE3: string = 'FLTWAWA2';  // end of Heretic Episode 3
      bgflatE4: string = 'FLOOR28';   // end of Heretic Episode 4
      bgflatE5: string = 'FLOOR08';   // end of Heretic Episode 5
  public
    //==============================================================================
    //
    // F_Responder
    //
    //==============================================================================
    /// <summary>Handles key presses during the finale: skips to the next stage or ends the finale.</summary>
    class function F_Responder(ev: Pevent_t): boolean; static;

    //==============================================================================
    //
    // F_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Advances the finale: counts tics for the text typing and moves to the picture stage after the text is fully
    ///   shown.
    /// </summary>
    class procedure F_Ticker; static;

    //==============================================================================
    //
    // F_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the finale: the typed text on its background for the first stage, then the end picture of the map info
    ///   or the Heretic final picture.
    /// </summary>
    class procedure F_Drawer; static;

    //==============================================================================
    //
    // F_StartFinale
    //
    //==============================================================================
    /// <summary>
    ///   Starts the finale: sets the game state, hides the view, closes the automap, selects the text and music and
    ///   resets the counters.
    /// </summary>
    class procedure F_StartFinale; static;
  end;


implementation

uses
  d_delphi,
  // no name of these units is used any more: they stay so that the order of initialization of
  // the units does not change (issue #252, slice 4)
{$IFDEF OPENGL}
  gl_main,
{$ELSE}
  i_video,
{$ENDIF}
  am_map,
  d_main,
  g_game,
  m_menu,
  p_umapinfo,
  DelphiDoom.Engine.MapInfo.Records,
  r_defs,
// Functions.
  z_zone,
  v_data,
  v_video,
  w_wad,
  s_sound,
// Data.
  h_strings,
  sounddata,
  doomdef,
  doomstat,
  hu_stuff;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TFinaleData = class sealed
  public
    const
      underwaterpic: integer = -2;
      underwaterpal: integer = -2;
    class var
      finaletext: string;
      finaleflat: string;
      // Stage of animation:
      //  0 = text, 1 = art screen, 2 = character cast
      finalestage: integer;
      finalecount: integer;
      using_FMI: boolean;
      yval: integer;
      nextscroll: integer;
  end;

const
  TEXTSPEED = 3;
  TEXTWAIT = 250;

//==============================================================================
//
// F_StartFinale
//
//==============================================================================
class procedure TFinaleRoutines.F_StartFinale;
begin
  TGameSession.GameAction := ga_nothing;
  TGameSession.GameState := GS_FINALE;
  TGameSession.viewactive := false;
  TAutomapRoutines.amstate := am_inactive;

  if (TGameSession.GameMapInfo <> nil) and (TGameSession.GameMapInfo.intermusicnum > 0) then
    TSoundRoutines.S_ChangeMusic(TGameSession.GameMapInfo.intermusicnum, true)
  else
    TSoundRoutines.S_ChangeMusic(Ord(mus_cptd), true);

  case TGameSession.GameEpisode of
    1:
      begin
        TFinaleData.finaleflat := TFinaleRoutines.bgflatE1;
        TFinaleData.finaletext := THereticTexts.E1TEXT;
      end;
    2:
      begin
        TFinaleData.finaleflat := TFinaleRoutines.bgflatE2;
        TFinaleData.finaletext := THereticTexts.E2TEXT;
      end;
    3:
      begin
        TFinaleData.finaleflat := TFinaleRoutines.bgflatE3;
        TFinaleData.finaletext := THereticTexts.E3TEXT;
      end;
    4:
      begin
        TFinaleData.finaleflat := TFinaleRoutines.bgflatE4;
        TFinaleData.finaletext := THereticTexts.E4TEXT;
      end;
    5:
      begin
        TFinaleData.finaleflat := TFinaleRoutines.bgflatE5;
        TFinaleData.finaletext := THereticTexts.E5TEXT;
      end;
  else
    // Ouch.
    TFinaleData.finaletext := '';
    TFinaleData.finaleflat := '';
    TFinaleData.finaletext := 'The End';  // this is to avoid a crash on a missing text in the last map.
  end;

  TFinaleData.using_FMI := false;

  if TGameSession.GameMapInfo <> nil then
  begin
    if (TGameSession.GameMapInfo.intertextsecret[0] <> #0) and TGameSession.SecretExit and (TGameSession.GameMapInfo.intertextsecret[0] <> '-') then // '-' means that any default intermission was cleared.
      TFinaleData.finaletext := TEngineMapInfoRecords.BigStringToString(TGameSession.GameMapInfo.intertextsecret)
    else if (TGameSession.GameMapInfo.intertext[0] <> #0) and  not TGameSession.SecretExit and (TGameSession.GameMapInfo.intertext[0] <> '-') then // '-' means that any default intermission was cleared.
      TFinaleData.finaletext := TEngineMapInfoRecords.BigStringToString(TGameSession.GameMapInfo.intertext);

    if TGameSession.GameMapInfo.interbackdrop <> '' then
      TFinaleData.finaleflat := string(TGameSession.GameMapInfo.interbackdrop);

    if TFinaleData.finaleflat = '' then
      TFinaleData.finaleflat := TFinaleRoutines.bgflatE1; // use a single fallback for all maps.

    TFinaleData.using_FMI := true;
  end;

  TFinaleData.finalestage := 0;
  TFinaleData.finalecount := 0;
  TFinaleData.yval := 0;
  TFinaleData.nextscroll := 0;
end;

//==============================================================================
//
// F_Responder
//
//==============================================================================
class function TFinaleRoutines.F_Responder(ev: Pevent_t): boolean;
begin
  if ev._type <> ev_keydown then
  begin
    result := false;
    exit;
  end;

  if TFinaleData.using_FMI then
  begin
    if TFinaleData.finalestage = 0 then
    begin
      TFinaleData.finalecount := TFinaleData.finalecount + 3 * TICRATE;
      if TFinaleData.finalecount > Length(TFinaleData.finaletext) * TEXTSPEED + TEXTWAIT then
      begin
        if TGameSession.GameMapInfo.endpic = '' then
          TGameSession.GameAction := ga_worlddone  // next level
        else
        begin
          TFinaleData.finalestage := 1;
          TFinaleData.finalecount := 0;
        end;
      end;
      result := true;
      exit;
    end;

    if TFinaleData.finalestage = 1 then
      if TFinaleData.finalecount > TICRATE then
        TGameSession.GameAction := ga_worlddone; // next level

    result := true;
    exit;
  end;

  if (TFinaleData.finalestage = 1) and (TGameSession.GameEpisode = 2) then
  begin // we're showing the water pic, make any key kick to demo mode
    inc(TFinaleData.finalestage);
    result := true;
  end
  else
    result := false;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleLocalRoutines = class sealed
  public
    class procedure FMI_Ticker; static;
    class procedure F_TextWrite; static;
    class procedure F_DemonScroll; static;
    class procedure F_DrawUnderwaterPic; static;
    class procedure F_DrawUnderwater; static;
  end;

//==============================================================================
//
// FMI_Ticker
//
//==============================================================================
class procedure TFinaleLocalRoutines.FMI_Ticker;
begin
  if (TGameSession.GameMapInfo.endpic <> '') and (TGameSession.GameMapInfo.endpic <> '-') then
  begin
    TFinaleData.finalecount := 0;
    TFinaleData.finalestage := 1;
    TMainRoutines.wipegamestate := -1;  // force a wipe
    if TGameSession.GameMapInfo.endpic = '!' then
      TFinaleData.using_FMI := false;
  end
  else
    TGameSession.GameAction := ga_worlddone; // next level, e.g. MAP07
end;

//==============================================================================
//
// F_Ticker
//
//==============================================================================
class procedure TFinaleRoutines.F_Ticker;
begin
  // advance animation
  inc(TFinaleData.finalecount);

  if (TFinaleData.finalestage = 0) and (TFinaleData.finalecount > Length(TFinaleData.finaletext) * TEXTSPEED + TEXTWAIT) then
  begin
    if TFinaleData.using_FMI then
      TFinaleLocalRoutines.FMI_Ticker
    else
    begin
      TFinaleData.finalecount := 0;
      TFinaleData.finalestage := 1;
      TMainRoutines.wipegamestate := -1;    // force a wipe
    end;
  end;
end;

//==============================================================================
//
// F_TextWrite
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_TextWrite;
var
  bkok: boolean;
  w: integer;
  count: integer;
  ch: string;
  c: char;
  c1: integer;
  i: integer;
  len: integer;
  cx: integer;
  cy: integer;
begin
  // erase the entire screen to a tiled background
  bkok := TVideoRoutines.V_TileScreen8(TFinaleData.finaleflat, SCN_TMP);

  if not bkok then
    TDelphiRoutines.ZeroMemory(@TVideoDataRoutines.screens[SCN_TMP, 0], TVideoRoutines.V_ScreensSize(SCN_TMP));

  // draw some of the text onto the screen
  cx := 20;
  cy := 5;
  ch := TFinaleData.finaletext;
  len := Length(ch);

  count := (TFinaleData.finalecount - 10) div TEXTSPEED;
  if count < 0 then
    count := 0;

  i := 1;
  while count > 0 do
  begin

    if i > len then
      break;

    c := ch[i];
    inc(i);
    if c = #13 then
    begin
      cy := cy + 9;
      continue;
    end;
    if c = #10 then
    begin
      cx := 20;
      continue;
    end;

    c1 := Ord(TDelphiRoutines.toupper(c)) - Ord(HU_FONTSTART);
    if (c1 < 0) or (c1 > HU_FONTSIZE) then
    begin
      cx := cx + 5;
      continue;
    end;

    w := THudRoutines.hu_font[c1].width;
    if cx + w < 320 then
      TVideoRoutines.V_DrawPatch(cx, cy, SCN_TMP, THudRoutines.hu_font[c1], false);
    cx := cx + w;
    dec(count);
  end;
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_DemonScroll
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DemonScroll;
var
  p1, p2: PByteArray;
begin
  if TFinaleData.finalecount < TFinaleData.nextscroll then
    exit;

  if TFinaleData.finalecount < 70 then
  begin
    p1 := TWadRoutines.W_CacheLumpName('FINAL1', PU_STATIC);
    TDelphiRoutines.memcpy(TVideoDataRoutines.screens[SCN_TMP], p1, 320 * 200);
    TZoneRoutines.Z_ChangeTag(p1, PU_CACHE);
    TFinaleData.nextscroll := TFinaleData.finalecount;
  end
  else if TFinaleData.yval < 64000 then
  begin
    p1 := TWadRoutines.W_CacheLumpName('FINAL1', PU_STATIC);
    p2 := TWadRoutines.W_CacheLumpName('FINAL2', PU_STATIC);
    TDelphiRoutines.memcpy(TVideoDataRoutines.screens[SCN_TMP], @p2[320 * 200 - TFinaleData.yval], TFinaleData.yval);
    TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][TFinaleData.yval], p1, 320 * 200 - TFinaleData.yval);
    TZoneRoutines.Z_ChangeTag(p1, PU_CACHE);
    TZoneRoutines.Z_ChangeTag(p2, PU_CACHE);
    TFinaleData.yval := TFinaleData.yval + 320;
    TFinaleData.nextscroll := TFinaleData.finalecount + 3;
  end
  else  //else, we'll just sit here and wait, for now
  begin
    p2 := TWadRoutines.W_CacheLumpName('FINAL2', PU_STATIC);
    TDelphiRoutines.memcpy(TVideoDataRoutines.screens[SCN_TMP], p2, 320 * 200);
    TZoneRoutines.Z_ChangeTag(p2, PU_CACHE);
  end;

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_DrawUnderwaterPic
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DrawUnderwaterPic;
var
  pal: PByteArray;
begin
  if TFinaleData.underwaterpic = -2 then
  begin
    TFinaleData.underwaterpic := TWadRoutines.W_CheckNumForName('E2END');
    TFinaleData.underwaterpal := TWadRoutines.W_CheckNumForName('E2PAL');
    if (TFinaleData.underwaterpic = -1) or (TFinaleData.underwaterpal = -1) then
    begin
      TFinaleData.underwaterpic := -1;
      TFinaleData.underwaterpal := -1;
    end;
  end;

  if TFinaleData.underwaterpic = -1 then
  begin
    TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_CREDIT);
  end
  else
  begin
    TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][0], TWadRoutines.W_CacheLumpNum(TFinaleData.underwaterpic, PU_CACHE), 320 * 200);
    pal := TWadRoutines.W_CacheLumpNum(TFinaleData.underwaterpal, PU_STATIC);
    TVideoRoutines.V_SetDisplayPalette(pal);
    TVideoRoutines.V_SetPalette(pal);
    TZoneRoutines.Z_ChangeTag(pal, PU_CACHE);
    TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
    TVideoRoutines.V_FullScreenStretch;
  end;
end;

//==============================================================================
//
// F_DrawUnderwater
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DrawUnderwater;
var
  pal: PByteArray;
begin
  case TFinaleData.finalestage of
    1:
      begin
        TMenuRoutines.menuactive := false;
        TGameSession.Paused := false;
        TMenuRoutines.messageToPrint := 0;
        F_DrawUnderwaterPic;
      end;
    2:
      begin
        pal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
        TVideoRoutines.V_SetPalette(pal);
        TVideoRoutines.V_SetDisplayPalette(pal);
        TZoneRoutines.Z_ChangeTag(pal, PU_CACHE);
        TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_CREDIT);
      end;
  end;
end;

//==============================================================================
//
// F_Drawer
//
//==============================================================================
class procedure TFinaleRoutines.F_Drawer;
begin
  if TFinaleData.using_FMI then
  begin
    if TFinaleData.finalestage = 0 then
      TFinaleLocalRoutines.F_TextWrite
    else
      TVideoRoutines.V_PageDrawer(string(TGameSession.GameMapInfo.endpic));
    exit;
  end;

  if TFinaleData.finalestage = 0 then
  begin
    TFinaleLocalRoutines.F_TextWrite;
    exit;
  end;

  case TGameSession.GameEpisode of
    1:
      begin
        if TGameStatState.gamemode = shareware then
          TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_ORDER)
        else
          TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_CREDIT);
      end;
    2: TFinaleLocalRoutines.F_DrawUnderwater;
    3: TFinaleLocalRoutines.F_DemonScroll;
    else
      begin
        TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_CREDIT);
      end;
  end;

end;

end.

