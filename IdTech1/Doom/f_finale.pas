//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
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
// DESCRIPTION:
//  Game completion, final screen animation.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit f_finale;

interface

uses
  d_event,
  info_h;

{ Called by main loop. }

{ Called by main loop. }

type
  f_replacement_t = procedure;

//
// Final DOOM 2 animation
// Casting by id Software.
//   in order of appearance
//
type
  castinfo_t = record
    name: string;
    _type: mobjtype_t;
  end;

const
  NUM_CASTS = 18;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleRoutines = class sealed
  public
    class var
      // filled by the initialization of the unit; DEH changes the names
      castorder: array[0..NUM_CASTS - 1] of castinfo_t;
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start; DEH changes them
    const
      bgflatE1: string = 'FLOOR4_8';  // end of DOOM Episode 1
      bgflatE2: string = 'SFLR6_1';   // end of DOOM Episode 2
      bgflatE3: string = 'MFLR8_4';   // end of DOOM Episode 3
      bgflatE4: string = 'MFLR8_3';   // end of DOOM Episode 4
      bgflat06: string = 'SLIME16';   // DOOM2 after MAP06
      bgflat11: string = 'RROCK14';   // DOOM2 after MAP11
      bgflat20: string = 'RROCK07';   // DOOM2 after MAP20
      bgflat30: string = 'RROCK17';   // DOOM2 after MAP30
      bgflat15: string = 'RROCK13';   // DOOM2 going MAP15 to MAP31
      bgflat31: string = 'RROCK19';   // DOOM2 going MAP31 to MAP32
      bgcastcall: string = 'BOSSBACK';// Panel behind cast call
  public
    //==============================================================================
    //
    // F_Responder
    //
    //==============================================================================
    /// <summary>
    ///   Finale input handler: only the cast call screen takes input (the cast responder); returns False otherwise.
    /// </summary>
    class function F_Responder(ev: Pevent_t): boolean; static;

    //==============================================================================
    //
    // F_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic finale update: runs the installed replacement ticker if any, otherwise advances the text screen, the
    ///   bunny scroll or the cast animation.
    /// </summary>
    class procedure F_Ticker; static;

    //==============================================================================
    //
    // F_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the finale screen: runs the installed replacement drawer if any, otherwise draws the text, the bunny
    ///   scroll or the cast call.
    /// </summary>
    class procedure F_Drawer; static;

    //==============================================================================
    //
    // F_StartFinale
    //
    //==============================================================================
    /// <summary>
    ///   Starts the finale: switches the game state to finale, hides the automap, picks the music and text for the
    ///   episode or map and resets the finale counters.
    /// </summary>
    class procedure F_StartFinale; static;

    //==============================================================================
    // F_ConfigureReplacement
    //
    // A game on the engine of Doom that has its own end of an episode (Radix: the
    // text over the flight among the stars) gives the three procedures that take
    // the place of the body of F_StartFinale (after the game state is set),
    // F_Ticker and F_Drawer. Doom does not call it.
    //
    //==============================================================================
    /// <summary>Installs the replacement start, ticker and drawer of the finale used by the derived games.</summary>
    class procedure F_ConfigureReplacement(const start, ticker, drawer: f_replacement_t); static;
  end;


implementation

uses
  d_delphi,
  am_map,
  d_player,
  d_main,
  g_game,
  info,
  p_pspr,
  p_umapinfo,
  DelphiDoom.Engine.MapInfo.Records,
  r_data,
  r_defs,
  r_things,
// Functions.
  z_zone,
  v_data,
  v_video,
  w_wad,
  s_sound,
  d_englsh,
  sounddata,
  doomdef,
  doomstat,
  hu_stuff;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TFinaleData = class sealed
  public
    class var
      // Stage of animation:
      //  0 = text, 1 = art screen, 2 = character cast
      finalestage: integer;
      finalecount: integer;
      using_FMI: boolean;
      // the end of an episode of a game that does not have the one of Doom (F_ConfigureReplacement)
      f_replacementstart: f_replacement_t;
      f_replacementticker: f_replacement_t;
      f_replacementdrawer: f_replacement_t;
      castnum: integer;
      casttics: integer;
      caststate: Pstate_t;
      castdeath: boolean;
      castframes: integer;
      castonmelee: integer;
      castattacking: boolean;
      laststage: integer;
      finaletext: string;
      finaleflat: string;
  end;

const
  TEXTSPEED = 3;
  TEXTWAIT = 250;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleLocalRoutines = class sealed
  public
    class procedure FMI_Ticker; static;
    class procedure F_TextWrite; static;
    class procedure F_StartCast; static;
    class procedure F_CastTicker; static;
    class function F_CastResponder(ev: Pevent_t): boolean; static;
    class procedure F_CastPrint(const text: string); static;
    class procedure F_CastDrawer; static;
    class procedure F_DrawPatchCol(x: integer; patch: Ppatch_t; col: integer); static;
    class procedure F_BunnyScroll; static;
  end;

//==============================================================================
//
// F_ConfigureReplacement
//
//==============================================================================
class procedure TFinaleRoutines.F_ConfigureReplacement(const start, ticker, drawer: f_replacement_t);
begin
  TFinaleData.f_replacementstart := start;
  TFinaleData.f_replacementticker := ticker;
  TFinaleData.f_replacementdrawer := drawer;
end;

//==============================================================================
//
// F_StartCast
//
//==============================================================================

//==============================================================================
//
// F_CastTicker
//
//==============================================================================

//==============================================================================
//
// F_CastResponder
//
//==============================================================================

//==============================================================================
//
// F_CastDrawer
//
//==============================================================================

//==============================================================================
//
// F_StartFinale
//
//==============================================================================
class procedure TFinaleRoutines.F_StartFinale;
var
  mus_changed: boolean;
begin
  TGameSession.GameAction := ga_nothing;
  TGameSession.GameState := GS_FINALE;
  TGameSession.viewactive := false;
  TAutomapRoutines.amstate := am_inactive;
  mus_changed := false;

  if Assigned(TFinaleData.f_replacementstart) then
  begin
    TFinaleData.f_replacementstart();
    exit;
  end;

  TFinaleData.finaletext := '';
  TFinaleData.finaleflat := '';

  if (TGameSession.GameMapInfo <> nil) and (TGameSession.GameMapInfo.intermusicnum > 0) then
  begin
    TSoundRoutines.S_ChangeMusic(TGameSession.GameMapInfo.intermusicnum, true);
    mus_changed := true;
  end;

  // Okay - IWAD dependend stuff.
  // This has been changed severly, and
  //  some stuff might have changed in the process.
  case TGameStatState.gamemode of
    // DOOM 1 - E1, E3 or E4, but each nine missions
    shareware,
    registered,
    retail:
      begin
        if not mus_changed then
          TSoundRoutines.S_ChangeMusic(Ord(mus_victor), true);
        case TGameSession.GameEpisode of
          1:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflatE1;
              TFinaleData.finaletext := TDoomTexts.E1TEXT;
            end;
          2:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflatE2;
              TFinaleData.finaletext := TDoomTexts.E2TEXT;
            end;
          3:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflatE3;
              TFinaleData.finaletext := TDoomTexts.E3TEXT;
            end;
          4:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflatE4;
              TFinaleData.finaletext := TDoomTexts.E4TEXT;
            end;
        else
          // Ouch.
        end;
      end;
    // DOOM II and missions packs with E1, M34
    commercial:
      begin
        if not mus_changed then
          TSoundRoutines.S_ChangeMusic(Ord(mus_read_m), true);
        case TGameSession.GameMap of
          6:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflat06;
              case TGameStatState.gamemission of
                pack_tnt: TFinaleData.finaletext := TDoomTexts.T1TEXT;
                pack_plutonia: TFinaleData.finaletext := TDoomTexts.P1TEXT;
              else
                TFinaleData.finaletext := TDoomTexts.C1TEXT;
              end;
            end;
         11:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflat11;
              case TGameStatState.gamemission of
                pack_tnt: TFinaleData.finaletext := TDoomTexts.T2TEXT;
                pack_plutonia: TFinaleData.finaletext := TDoomTexts.P2TEXT;
              else
                TFinaleData.finaletext := TDoomTexts.C2TEXT;
              end;
            end;
         20:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflat20;
              case TGameStatState.gamemission of
                pack_tnt: TFinaleData.finaletext := TDoomTexts.T3TEXT;
                pack_plutonia: TFinaleData.finaletext := TDoomTexts.P3TEXT;
              else
                TFinaleData.finaletext := TDoomTexts.C3TEXT;
              end;
            end;
         30:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflat30;
              case TGameStatState.gamemission of
                pack_tnt: TFinaleData.finaletext := TDoomTexts.T4TEXT;
                pack_plutonia: TFinaleData.finaletext := TDoomTexts.P4TEXT;
              else
                TFinaleData.finaletext := TDoomTexts.C4TEXT;
              end;
            end;
         15:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflat15;
              case TGameStatState.gamemission of
                pack_tnt: TFinaleData.finaletext := TDoomTexts.T5TEXT;
                pack_plutonia: TFinaleData.finaletext := TDoomTexts.P5TEXT;
              else
                TFinaleData.finaletext := TDoomTexts.C5TEXT;
              end;
            end;
         31:
            begin
              TFinaleData.finaleflat := TFinaleRoutines.bgflat31;
              case TGameStatState.gamemission of
                pack_tnt: TFinaleData.finaletext := TDoomTexts.T6TEXT;
                pack_plutonia: TFinaleData.finaletext := TDoomTexts.P6TEXT;
              else
                TFinaleData.finaletext := TDoomTexts.C6TEXT;
              end;
            end;
        else
        // Ouch.
        end;
      end;
  else
    begin
      if not mus_changed then
        TSoundRoutines.S_ChangeMusic(Ord(mus_read_m), true);
      TFinaleData.finaleflat := 'F_SKY1'; // Not used anywhere else.
      TFinaleData.finaletext := TDoomTexts.C1TEXT;   // FIXME - other text, music?
    end;
  end;

  TFinaleData.using_FMI := false;

  if TGameSession.GameMapInfo <> nil then
  begin
    if (TGameSession.GameMapInfo.intertextsecret[0] <> #0) and TGameSession.SecretExit and (TGameSession.GameMapInfo.intertextsecret[0] <> '-') then // '-' means that any default intermission was cleared.
      TFinaleData.finaletext := TEngineMapInfoRecords.BigStringToString(TGameSession.GameMapInfo.intertextsecret)
    else if (TGameSession.GameMapInfo.intertext[0] <> #0) and  not TGameSession.SecretExit and (TGameSession.GameMapInfo.intertext[0] <> '-') then // '-' means that any default intermission was cleared.
      TFinaleData.finaletext := TEngineMapInfoRecords.BigStringToString(TGameSession.GameMapInfo.intertext);

    if TFinaleData.finaletext = '' then
      TFinaleData.finaletext := 'The End';  // this is to avoid a crash on a missing text in the last map.

    if TGameSession.GameMapInfo.interbackdrop <> '' then
      TFinaleData.finaleflat := string(TGameSession.GameMapInfo.interbackdrop);

    if TFinaleData.finaleflat = '' then
      TFinaleData.finaleflat := 'FLOOR4_8'; // use a single fallback for all maps.

    TFinaleData.using_FMI := true;
  end;

  TFinaleData.finalestage := 0;
  TFinaleData.finalecount := 0;
end;

//==============================================================================
//
// F_Responder
//
//==============================================================================
class function TFinaleRoutines.F_Responder(ev: Pevent_t): boolean;
begin
  if TFinaleData.finalestage = 2 then
    result := TFinaleLocalRoutines.F_CastResponder(ev)
  else
    result := false;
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
    if TGameSession.GameMapInfo.endpic = '$CAST' then
    begin
      F_StartCast;
      TFinaleData.using_FMI := false;
    end
    else
    begin
      TFinaleData.finalecount := 0;
      TFinaleData.finalestage := 1;
      TMainRoutines.wipegamestate := -1;  // force a wipe
      if TGameSession.GameMapInfo.endpic = '$BUNNY' then
        TSoundRoutines.S_StartMusic(Ord(mus_bunny))
      else if TGameSession.GameMapInfo.endpic = '!' then
        TFinaleData.using_FMI := false;
    end;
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
var
  i: integer;
begin
  if Assigned(TFinaleData.f_replacementticker) then
  begin
    TFinaleData.f_replacementticker();
    exit;
  end;

  // check for skipping
  if (TGameStatState.gamemode = commercial) and (TFinaleData.finalecount > 50) then
  begin
    // go on to the next level
    i := 0;
    while i < MAXPLAYERS do
    begin
      if TGameSession.Players[i].cmd.buttons <> 0 then
        break;
      inc(i);
    end;

    if i < MAXPLAYERS then
    begin
      if TFinaleData.using_FMI then
        TFinaleLocalRoutines.FMI_Ticker
      else if TGameSession.GameMap = 30 then
        TFinaleLocalRoutines.F_StartCast
      else
        TGameSession.GameAction := ga_worlddone;
    end;
  end;

  // advance animation
  inc(TFinaleData.finalecount);

  if TFinaleData.finalestage = 2 then
  begin
    TFinaleLocalRoutines.F_CastTicker;
    exit;
  end;

  if (TFinaleData.finalestage = 0) and (TFinaleData.finalecount > Length(TFinaleData.finaletext) * TEXTSPEED + TEXTWAIT) then
  begin
    if TFinaleData.using_FMI then
      TFinaleLocalRoutines.FMI_Ticker
    else if TGameStatState.gamemode <> commercial then
    begin
      TFinaleData.finalecount := 0;
      TFinaleData.finalestage := 1;
      TMainRoutines.wipegamestate := -1;    // force a wipe
      if TGameSession.GameEpisode = 3 then
        TSoundRoutines.S_StartMusic(Ord(mus_bunny));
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
  cx := 10;
  cy := 10;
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
      cy := cy + 11;
      continue;
    end;
    if c = #10 then
    begin
      cx := 10;
      continue;
    end;

    c1 := Ord(TDelphiRoutines.toupper(c)) - Ord(HU_FONTSTART);
    if (c1 < 0) or (c1 > HU_FONTSIZE) then
    begin
      cx := cx + 4;
      continue;
    end;

    w := THudRoutines.hu_font[c1].width;
    if cx + w > 320 then
      break;
    TVideoRoutines.V_DrawPatch(cx, cy, SCN_TMP, THudRoutines.hu_font[c1], false);
    cx := cx + w;
    dec(count);
  end;
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_StartCast
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_StartCast;
begin
  if TFinaleData.finalestage = 2 then
    exit;
  TMainRoutines.wipegamestate := -1;    // force a screen wipe
  TFinaleData.castnum := 0;
  TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
  TFinaleData.casttics := TFinaleData.caststate.tics;
  TFinaleData.castdeath := false;
  TFinaleData.finalestage := 2;
  TFinaleData.castframes := 0;
  TFinaleData.castonmelee := 0;
  TFinaleData.castattacking := false;
  TSoundRoutines.S_ChangeMusic(Ord(mus_evil), true);
end;

//==============================================================================
//
// F_CastTicker
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_CastTicker;
var
  st: integer;
  sfx: integer;
begin
  dec(TFinaleData.casttics);
  if TFinaleData.casttics > 0 then
    exit; // not time to change state yet

  if (TFinaleData.caststate.tics = -1) or (TFinaleData.caststate.nextstate = S_NULL) then
  begin
    // switch from deathstate to next monster
    inc(TFinaleData.castnum);
    TFinaleData.castdeath := false;
    if TFinaleRoutines.castorder[TFinaleData.castnum].name = '' then
      TFinaleData.castnum := 0;
    if TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seesound <> 0 then
      TSoundRoutines.S_StartSound(nil, TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seesound);
    TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
    TFinaleData.castframes := 0;
  end
  else
  begin
  // just advance to next state in animation
    if TFinaleData.caststate = @TInfoRoutines.states[Ord(S_PLAY_ATK1)] then
    begin
      TFinaleData.castattacking := false;
      TFinaleData.castframes := 0;
      TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
      TFinaleData.casttics := TFinaleData.caststate.tics;
      if TFinaleData.casttics = -1 then
        TFinaleData.casttics := 15;
      exit;
    end;
    st := Ord(TFinaleData.caststate.nextstate);
    TFinaleData.caststate := @TInfoRoutines.states[st];
    inc(TFinaleData.castframes);

    // sound hacks....
    case statenum_t(st) of
      S_PLAY_ATK1:  sfx := Ord(sfx_dshtgn);
      S_POSS_ATK2:  sfx := Ord(sfx_pistol);
      S_SPOS_ATK2:  sfx := Ord(sfx_shotgn);
      S_VILE_ATK2:  sfx := Ord(sfx_vilatk);
      S_SKEL_FIST2: sfx := Ord(sfx_skeswg);
      S_SKEL_FIST4: sfx := Ord(sfx_skepch);
      S_SKEL_MISS2: sfx := Ord(sfx_skeatk);
      S_FATT_ATK8,
      S_FATT_ATK5,
      S_FATT_ATK2:  sfx := Ord(sfx_firsht);
      S_CPOS_ATK2,
      S_CPOS_ATK3,
      S_CPOS_ATK4:  sfx := Ord(sfx_shotgn);
      S_TROO_ATK3:  sfx := Ord(sfx_claw);
      S_SARG_ATK2:  sfx := Ord(sfx_sgtatk);
      S_BOSS_ATK2,
      S_BOS2_ATK2,
      S_HEAD_ATK2:  sfx := Ord(sfx_firsht);
      S_SKULL_ATK2: sfx := Ord(sfx_sklatk);
      S_SPID_ATK2,
      S_SPID_ATK3:  sfx := Ord(sfx_shotgn);
      S_BSPI_ATK2:  sfx := Ord(sfx_plasma);
      S_CYBER_ATK2,
      S_CYBER_ATK4,
      S_CYBER_ATK6: sfx := Ord(sfx_rlaunc);
      S_PAIN_ATK3:  sfx := Ord(sfx_sklatk);
    else
      sfx := 0;
    end;
    if sfx <> 0 then
      TSoundRoutines.S_StartSound(nil, sfx);
  end;

  if TFinaleData.castframes = 12 then
  begin
    // go into attack frame
    TFinaleData.castattacking := true;
    if TFinaleData.castonmelee <> 0 then
      TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].meleestate]
    else
      TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].missilestate];
    TFinaleData.castonmelee := TFinaleData.castonmelee xor 1;
    if TFinaleData.caststate = @TInfoRoutines.states[Ord(S_NULL)] then
    begin
      if TFinaleData.castonmelee <> 0 then
        TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].meleestate]
      else
        TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].missilestate];
    end;
  end;

  if TFinaleData.castattacking then
  begin
    if (TFinaleData.castframes = 24) or
       (TFinaleData.caststate = @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate]) then
    begin
      TFinaleData.castattacking := false;
      TFinaleData.castframes := 0;
      TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
    end;
  end;

  TFinaleData.casttics := TFinaleData.caststate.tics;
  if TFinaleData.casttics = -1 then
    TFinaleData.casttics := 15;
end;

//==============================================================================
//
// F_CastResponder
//
//==============================================================================
class function TFinaleLocalRoutines.F_CastResponder(ev: Pevent_t): boolean;
begin
  if ev._type <> ev_keydown then
  begin
    result := false;
    exit;
  end;

  if TFinaleData.castdeath then
  begin
    result := true; // already in dying frames
    exit;
  end;

  // go into death frame
  TFinaleData.castdeath := true;
  TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].deathstate];
  TFinaleData.casttics := TFinaleData.caststate.tics;
  TFinaleData.castframes := 0;
  TFinaleData.castattacking := false;
  if TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].deathsound <> 0 then
    TSoundRoutines.S_StartSound(nil, TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].deathsound);

  result := true;
end;

//==============================================================================
//
// F_CastPrint
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_CastPrint(const text: string);
var
  ch: string;
  i: integer;
  c: char;
  c1: integer;
  len: integer;
  cx: integer;
  w: integer;
  width: integer;
begin
  // find width
  ch := text;
  width := 0;

  len := Length(ch);
  for i := 1 to len do
  begin
    c := ch[i];
    if c = #0 then
      break;
    c1 := Ord(TDelphiRoutines.toupper(c)) - Ord(HU_FONTSTART);
    if (c1 < 0) or (c1 > HU_FONTSIZE) then
      width := width + 4
    else
    begin
      w := THudRoutines.hu_font[c1].width;
      width := width + w;
    end;
  end;

  // draw it
  cx := (320 - width) div 2;
  for i := 1 to len do
  begin
    c := ch[i];
    if c = #0 then
      break;
    c1 := Ord(TDelphiRoutines.toupper(c)) - Ord(HU_FONTSTART);
    if (c1 < 0) or (c1 > HU_FONTSIZE) then
      cx := cx + 4
    else
    begin
      w := THudRoutines.hu_font[c1].width;
      TVideoRoutines.V_DrawPatch(cx, 180, SCN_TMP, THudRoutines.hu_font[c1], false);
      cx := cx + w;
    end;
  end;
end;

//==============================================================================
//
// F_CastDrawer
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_CastDrawer;
var
  sprdef: Pspritedef_t;
  sprframe: Pspriteframe_t;
  lump: integer;
  flip: boolean;
  patch: Ppatch_t;
begin
  // erase the entire screen to a background
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TFinaleRoutines.bgcastcall);

  F_CastPrint(TFinaleRoutines.castorder[TFinaleData.castnum].name);

  // draw the current frame in the middle of the screen
  sprdef := @TRendererThings.sprites[TFinaleData.caststate.sprite];
  sprframe := @sprdef.spriteframes[TFinaleData.caststate.frame and FF_FRAMEMASK];
  lump := sprframe.lump[0];
  flip := sprframe.flip[0];

  patch := TWadRoutines.W_CacheLumpNum(lump + TRendererData.firstspritelump, PU_STATIC);
  if flip then
    TVideoRoutines.V_DrawPatchFlipped(160, 170, SCN_TMP, patch)
  else
    TVideoRoutines.V_DrawPatch(160, 170, SCN_TMP, patch, false);
  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_DrawPatchCol
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DrawPatchCol(x: integer; patch: Ppatch_t; col: integer);
var
  column: Pcolumn_t;
  source: PByte;
  dest: PByte;
  desttop: PByte;
  count: integer;
  delta, prevdelta: integer;
  tallpatch: boolean;
begin
  column := Pcolumn_t(NativeInt(patch) + patch.columnofs[col]);
  delta := 0;
  tallpatch := false;
  desttop := PByte(NativeInt(TVideoDataRoutines.screens[SCN_TMP]) + x);
  // step through the posts in a column
  while column.topdelta <> $ff do
  begin
    source := PByte(NativeInt(column) + 3);
    delta := delta + column.topdelta;
    dest := PByte(NativeInt(desttop) + delta * 320);
    count := column.length;

    while count > 0 do
    begin
      dest^ := source^;
      inc(source);
      inc(dest, 320);
      dec(count);
    end;
    if not tallpatch then
    begin
      prevdelta := column.topdelta;
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
      if column.topdelta > prevdelta then
        delta := 0
      else
        tallpatch := true;
    end
    else
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
  end;
end;

//
// F_BunnyScroll
//

//==============================================================================
//
// F_BunnyScroll
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_BunnyScroll;
var
  scrolled: integer;
  x: integer;
  p1: Ppatch_t;
  p2: Ppatch_t;
  name: string;
  stage: integer;
begin
  p1 := TWadRoutines.W_CacheLumpName('PFUB2', PU_LEVEL);
  p2 := TWadRoutines.W_CacheLumpName('PFUB1', PU_LEVEL);

  scrolled := 320 - (TFinaleData.finalecount - 230) div 2;
  if scrolled > p1.width then
    scrolled := p1.width
  else if scrolled < 0 then
    scrolled := 0;

  for x := 0 to 320 - 1 do
  begin
    if x + scrolled < p1.width then
      F_DrawPatchCol(x, p1, x + scrolled)
    else
      F_DrawPatchCol(x, p2, x + scrolled - p1.width);
  end;

  if TFinaleData.finalecount >= 1130 + p1.width - 320 then
  begin
    if TFinaleData.finalecount < 1180 + p1.width - 320 then
    begin
      TVideoRoutines.V_DrawPatch((320 - 13 * 8) div 2,
                  (200 - 8 * 8) div 2,
                   SCN_TMP, 'END0', false);
      TFinaleData.laststage := 0;
    end
    else
    begin
      stage := (TFinaleData.finalecount - (1180 + p1.width - 320)) div 5;
      if stage > 6 then
        stage := 6;
      if stage > TFinaleData.laststage then
      begin
        TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));
        TFinaleData.laststage := stage;
      end;

      TDelphiRoutines.sprintf(name,'END%d', [stage]);
      TVideoRoutines.V_DrawPatch((320 - 13 * 8) div 2,
                  (200 - 8 * 8) div 2,
                   SCN_TMP, name, false);
    end;
  end;

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_Drawer
//
//==============================================================================
class procedure TFinaleRoutines.F_Drawer;
begin
  if Assigned(TFinaleData.f_replacementdrawer) then
  begin
    TFinaleData.f_replacementdrawer();
    exit;
  end;

  if TFinaleData.using_FMI then
  begin
    if TFinaleData.finalestage = 0 then
    begin
      TFinaleLocalRoutines.F_TextWrite;
      if TGameSession.GameMapInfo.endpic = '' then
        TFinaleData.using_FMI := false;
    end
    else if TGameSession.GameMapInfo.endpic = '$BUNNY' then
      TFinaleLocalRoutines.F_BunnyScroll
    else
      TVideoRoutines.V_PageDrawer(string(TGameSession.GameMapInfo.endpic));
    exit;
  end;

  if TFinaleData.finalestage = 2 then
  begin
    TFinaleLocalRoutines.F_CastDrawer;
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
        if TGameStatState.gamemode = retail then
          TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_CREDIT)
        else
          TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP2);
      end;
    2:
      begin
        TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_VICTORY2);
      end;
    3:
      begin
        TFinaleLocalRoutines.F_BunnyScroll;
      end;
    4:
      begin
        TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_ENDPIC);
      end;
  end;

end;

initialization
  TFinaleRoutines.castorder[0].name := CC_ZOMBIE;
  TFinaleRoutines.castorder[0]._type := MT_POSSESSED;

  TFinaleRoutines.castorder[1].name := CC_SHOTGUN;
  TFinaleRoutines.castorder[1]._type := MT_SHOTGUY;

  TFinaleRoutines.castorder[2].name := CC_HEAVY;
  TFinaleRoutines.castorder[2]._type := MT_CHAINGUY;

  TFinaleRoutines.castorder[3].name := CC_IMP;
  TFinaleRoutines.castorder[3]._type := MT_TROOP;

  TFinaleRoutines.castorder[4].name := CC_DEMON;
  TFinaleRoutines.castorder[4]._type := MT_SERGEANT;

  TFinaleRoutines.castorder[5].name := CC_LOST;
  TFinaleRoutines.castorder[5]._type := MT_SKULL;

  TFinaleRoutines.castorder[6].name := CC_CACO;
  TFinaleRoutines.castorder[6]._type := MT_HEAD;

  TFinaleRoutines.castorder[7].name := CC_HELL;
  TFinaleRoutines.castorder[7]._type := MT_KNIGHT;

  TFinaleRoutines.castorder[8].name := CC_BARON;
  TFinaleRoutines.castorder[8]._type := MT_BRUISER;

  TFinaleRoutines.castorder[9].name := CC_ARACH;
  TFinaleRoutines.castorder[9]._type := MT_BABY;

  TFinaleRoutines.castorder[10].name := CC_PAIN;
  TFinaleRoutines.castorder[10]._type := MT_PAIN;

  TFinaleRoutines.castorder[11].name := CC_REVEN;
  TFinaleRoutines.castorder[11]._type := MT_UNDEAD;

  TFinaleRoutines.castorder[12].name := CC_MANCU;
  TFinaleRoutines.castorder[12]._type := MT_FATSO;

  TFinaleRoutines.castorder[13].name := CC_ARCH;
  TFinaleRoutines.castorder[13]._type := MT_VILE;

  TFinaleRoutines.castorder[14].name := CC_SPIDER;
  TFinaleRoutines.castorder[14]._type := MT_SPIDER;

  TFinaleRoutines.castorder[15].name := CC_CYBER;
  TFinaleRoutines.castorder[15]._type := MT_CYBORG;

  TFinaleRoutines.castorder[16].name := CC_HERO;
  TFinaleRoutines.castorder[16]._type := MT_PLAYER;

  TFinaleRoutines.castorder[17].name := '';
  TFinaleRoutines.castorder[17]._type := mobjtype_t(0);

  TFinaleData.laststage := 0;

end.

