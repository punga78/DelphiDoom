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

unit f_finale;

{$I Doom32.inc}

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
    class function F_Responder(AEv: Pevent_t): boolean; static;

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
    class procedure F_ConfigureReplacement(const AStart, ATicker, ADrawer: f_replacement_t); static;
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
    class function F_CastResponder(AEv: Pevent_t): boolean; static;
    class procedure F_CastPrint(const AText: string); static;
    class procedure F_CastDrawer; static;
    class procedure F_DrawPatchCol(AX: integer; APatch: Ppatch_t; ACol: integer); static;
    class procedure F_BunnyScroll; static;
  end;

//==============================================================================
//
// F_ConfigureReplacement
//
//==============================================================================
class procedure TFinaleRoutines.F_ConfigureReplacement(const AStart, ATicker, ADrawer: f_replacement_t);
begin
  TFinaleData.f_replacementstart := AStart;
  TFinaleData.f_replacementticker := ATicker;
  TFinaleData.f_replacementdrawer := ADrawer;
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
  LMus_changed: boolean;
begin
  TGameSession.GameAction := ga_nothing;
  TGameSession.GameState := GS_FINALE;
  TGameSession.viewactive := false;
  TAutomapRoutines.amstate := am_inactive;
  LMus_changed := false;

  if Assigned(TFinaleData.f_replacementstart) then
  begin
    TFinaleData.f_replacementstart();
    exit;
  end;

  TFinaleData.finaletext := '';
  TFinaleData.finaleflat := '';

  if (Assigned(TGameSession.GameMapInfo)) and (TGameSession.GameMapInfo.intermusicnum > 0) then
  begin
    TSoundRoutines.S_ChangeMusic(TGameSession.GameMapInfo.intermusicnum, true);
    LMus_changed := true;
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
        if not LMus_changed then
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
        if not LMus_changed then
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
      if not LMus_changed then
        TSoundRoutines.S_ChangeMusic(Ord(mus_read_m), true);
      TFinaleData.finaleflat := 'F_SKY1'; // Not used anywhere else.
      TFinaleData.finaletext := TDoomTexts.C1TEXT;   // FIXME - other text, music?
    end;
  end;

  TFinaleData.using_FMI := false;

  if Assigned(TGameSession.GameMapInfo) then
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
class function TFinaleRoutines.F_Responder(AEv: Pevent_t): boolean;
begin
  if TFinaleData.finalestage = 2 then
    result := TFinaleLocalRoutines.F_CastResponder(AEv)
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
  LI: integer;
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
    LI := 0;
    while LI < MAXPLAYERS do
    begin
      if TGameSession.Players[LI].cmd.buttons <> 0 then
        break;
      inc(LI);
    end;

    if LI < MAXPLAYERS then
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
  LBkok: boolean;
  LW: integer;
  LCount: integer;
  LCh: string;
  LC: char;
  LC1: integer;
  LI: integer;
  LLen: integer;
  LCx: integer;
  LCy: integer;
begin
  // erase the entire screen to a tiled background
  LBkok := TVideoRoutines.V_TileScreen8(TFinaleData.finaleflat, SCN_TMP);

  if not LBkok then
    TDelphiRoutines.ZeroMemory(@TVideoDataRoutines.screens[SCN_TMP, 0], TVideoRoutines.V_ScreensSize(SCN_TMP));

  // draw some of the text onto the screen
  LCx := 10;
  LCy := 10;
  LCh := TFinaleData.finaletext;
  LLen := Length(LCh);

  LCount := (TFinaleData.finalecount - 10) div TEXTSPEED;
  if LCount < 0 then
    LCount := 0;

  LI := 1;
  while LCount > 0 do
  begin

    if LI > LLen then
      break;

    LC := LCh[LI];
    inc(LI);
    if LC = #13 then
    begin
      LCy := LCy + 11;
      continue;
    end;
    if LC = #10 then
    begin
      LCx := 10;
      continue;
    end;

    LC1 := Ord(TDelphiRoutines.toupper(LC)) - Ord(HU_FONTSTART);
    if (LC1 < 0) or (LC1 > HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := THudRoutines.hu_font[LC1].width;
    if LCx + LW > 320 then
      break;
    TVideoRoutines.V_DrawPatch(LCx, LCy, SCN_TMP, THudRoutines.hu_font[LC1], false);
    LCx := LCx + LW;
    dec(LCount);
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
  LSt: integer;
  LSfx: integer;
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
    LSt := Ord(TFinaleData.caststate.nextstate);
    TFinaleData.caststate := @TInfoRoutines.states[LSt];
    inc(TFinaleData.castframes);

    // sound hacks....
    case statenum_t(LSt) of
      S_PLAY_ATK1:  LSfx := Ord(sfx_dshtgn);
      S_POSS_ATK2:  LSfx := Ord(sfx_pistol);
      S_SPOS_ATK2:  LSfx := Ord(sfx_shotgn);
      S_VILE_ATK2:  LSfx := Ord(sfx_vilatk);
      S_SKEL_FIST2: LSfx := Ord(sfx_skeswg);
      S_SKEL_FIST4: LSfx := Ord(sfx_skepch);
      S_SKEL_MISS2: LSfx := Ord(sfx_skeatk);
      S_FATT_ATK8,
      S_FATT_ATK5,
      S_FATT_ATK2:  LSfx := Ord(sfx_firsht);
      S_CPOS_ATK2,
      S_CPOS_ATK3,
      S_CPOS_ATK4:  LSfx := Ord(sfx_shotgn);
      S_TROO_ATK3:  LSfx := Ord(sfx_claw);
      S_SARG_ATK2:  LSfx := Ord(sfx_sgtatk);
      S_BOSS_ATK2,
      S_BOS2_ATK2,
      S_HEAD_ATK2:  LSfx := Ord(sfx_firsht);
      S_SKULL_ATK2: LSfx := Ord(sfx_sklatk);
      S_SPID_ATK2,
      S_SPID_ATK3:  LSfx := Ord(sfx_shotgn);
      S_BSPI_ATK2:  LSfx := Ord(sfx_plasma);
      S_CYBER_ATK2,
      S_CYBER_ATK4,
      S_CYBER_ATK6: LSfx := Ord(sfx_rlaunc);
      S_PAIN_ATK3:  LSfx := Ord(sfx_sklatk);
    else
      LSfx := 0;
    end;
    if LSfx <> 0 then
      TSoundRoutines.S_StartSound(nil, LSfx);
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
class function TFinaleLocalRoutines.F_CastResponder(AEv: Pevent_t): boolean;
begin
  if AEv._type <> ev_keydown then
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
class procedure TFinaleLocalRoutines.F_CastPrint(const AText: string);
var
  LCh: string;
  LI: integer;
  LC: char;
  LC1: integer;
  LLen: integer;
  LCx: integer;
  LW: integer;
  LWidth: integer;
begin
  // find width
  LCh := AText;
  LWidth := 0;

  LLen := Length(LCh);
  for LI := 1 to LLen do
  begin
    LC := LCh[LI];
    if LC = #0 then
      break;
    LC1 := Ord(TDelphiRoutines.toupper(LC)) - Ord(HU_FONTSTART);
    if (LC1 < 0) or (LC1 > HU_FONTSIZE) then
      LWidth := LWidth + 4
    else
    begin
      LW := THudRoutines.hu_font[LC1].width;
      LWidth := LWidth + LW;
    end;
  end;

  // draw it
  LCx := (320 - LWidth) div 2;
  for LI := 1 to LLen do
  begin
    LC := LCh[LI];
    if LC = #0 then
      break;
    LC1 := Ord(TDelphiRoutines.toupper(LC)) - Ord(HU_FONTSTART);
    if (LC1 < 0) or (LC1 > HU_FONTSIZE) then
      LCx := LCx + 4
    else
    begin
      LW := THudRoutines.hu_font[LC1].width;
      TVideoRoutines.V_DrawPatch(LCx, 180, SCN_TMP, THudRoutines.hu_font[LC1], false);
      LCx := LCx + LW;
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
  LSprdef: Pspritedef_t;
  LSprframe: Pspriteframe_t;
  LLump: integer;
  LFlip: boolean;
  LPatch: Ppatch_t;
begin
  // erase the entire screen to a background
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TFinaleRoutines.bgcastcall);

  F_CastPrint(TFinaleRoutines.castorder[TFinaleData.castnum].name);

  // draw the current frame in the middle of the screen
  LSprdef := @TRendererThings.sprites[TFinaleData.caststate.sprite];
  LSprframe := @LSprdef.spriteframes[TFinaleData.caststate.frame and FF_FRAMEMASK];
  LLump := LSprframe.lump[0];
  LFlip := LSprframe.flip[0];

  LPatch := TWadRoutines.W_CacheLumpNum(LLump + TRendererData.firstspritelump, PU_STATIC);
  if LFlip then
    TVideoRoutines.V_DrawPatchFlipped(160, 170, SCN_TMP, LPatch)
  else
    TVideoRoutines.V_DrawPatch(160, 170, SCN_TMP, LPatch, false);
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_DrawPatchCol
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DrawPatchCol(AX: integer; APatch: Ppatch_t; ACol: integer);
var
  LColumn: Pcolumn_t;
  LSource: PByte;
  LDest: PByte;
  LDesttop: PByte;
  LCount: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
begin
  LColumn := Pcolumn_t(NativeInt(APatch) + APatch.columnofs[ACol]);
  LDelta := 0;
  LTallpatch := false;
  LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[SCN_TMP]) + AX);
  // step through the posts in a column
  while LColumn.topdelta <> $ff do
  begin
    LSource := PByte(NativeInt(LColumn) + 3);
    LDelta := LDelta + LColumn.topdelta;
    LDest := PByte(NativeInt(LDesttop) + LDelta * 320);
    LCount := LColumn.length;

    while LCount > 0 do
    begin
      LDest^ := LSource^;
      inc(LSource);
      inc(LDest, 320);
      dec(LCount);
    end;
    if not LTallpatch then
    begin
      LPrevdelta := LColumn.topdelta;
      LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
      if LColumn.topdelta > LPrevdelta then
        LDelta := 0
      else
        LTallpatch := true;
    end
    else
      LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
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
  LScrolled: integer;
  LX: integer;
  LP1: Ppatch_t;
  LP2: Ppatch_t;
  LName: string;
  LStage: integer;
begin
  LP1 := TWadRoutines.W_CacheLumpName('PFUB2', PU_LEVEL);
  LP2 := TWadRoutines.W_CacheLumpName('PFUB1', PU_LEVEL);

  LScrolled := 320 - (TFinaleData.finalecount - 230) div 2;
  if LScrolled > LP1.width then
    LScrolled := LP1.width
  else if LScrolled < 0 then
    LScrolled := 0;

  for LX := 0 to 320 - 1 do
  begin
    if LX + LScrolled < LP1.width then
      F_DrawPatchCol(LX, LP1, LX + LScrolled)
    else
      F_DrawPatchCol(LX, LP2, LX + LScrolled - LP1.width);
  end;

  if TFinaleData.finalecount >= 1130 + LP1.width - 320 then
  begin
    if TFinaleData.finalecount < 1180 + LP1.width - 320 then
    begin
      TVideoRoutines.V_DrawPatch((320 - 13 * 8) div 2,
                  (200 - 8 * 8) div 2,
                   SCN_TMP, 'END0', false);
      TFinaleData.laststage := 0;
    end
    else
    begin
      LStage := (TFinaleData.finalecount - (1180 + LP1.width - 320)) div 5;
      if LStage > 6 then
        LStage := 6;
      if LStage > TFinaleData.laststage then
      begin
        TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));
        TFinaleData.laststage := LStage;
      end;

      TDelphiRoutines.sprintf(LName,'END%d', [LStage]);
      TVideoRoutines.V_DrawPatch((320 - 13 * 8) div 2,
                  (200 - 8 * 8) div 2,
                   SCN_TMP, LName, false);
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

