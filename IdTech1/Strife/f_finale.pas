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

//
// Final DOOM 2 animation
// Casting by id Software.
//   in order of appearance
//
type
  castinfo_t = record
    isindemo: boolean;
    _type: mobjtype_t;
  end;

const
  NUM_CASTS = 18;

const
  F_STAGE_TEXT = 0;
  F_STAGE_ARTSCREEN = 1;
  F_STAGE_CAST = 2;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleRoutines = class sealed
  public
{$WRITEABLECONST ON}
    const
      castorder: array[0..NUM_CASTS - 1] of castinfo_t = (
        ( isindemo: true;  _type: MT_PLAYER),
        ( isindemo: true;  _type: MT_BEGGAR1),
        ( isindemo: true;  _type: MT_PEASANT2_A),
        ( isindemo: true;  _type: MT_REBEL1),
        ( isindemo: true;  _type: MT_GUARD1),
        ( isindemo: true;  _type: MT_CRUSADER),
        ( isindemo: true;  _type: MT_RLEADER2),
        ( isindemo: false; _type: MT_SENTINEL),
        ( isindemo: false; _type: MT_STALKER),
        ( isindemo: false; _type: MT_PROGRAMMER),
        ( isindemo: false; _type: MT_REAVER),
        ( isindemo: false; _type: MT_PGUARD),
        ( isindemo: false; _type: MT_INQUISITOR),
        ( isindemo: false; _type: MT_PRIEST),
        ( isindemo: false; _type: MT_SPECTRE_A),
        ( isindemo: false; _type: MT_BISHOP),
        ( isindemo: false; _type: MT_ENTITY),
        ( isindemo: true;  _type: DO_NUMMOBJTYPES)
      );

      bgcastcall: string = 'BOSSBACK';// Panel behind cast call
{$WRITEABLECONST OFF}
  public
    //==============================================================================
    //
    // F_Responder
    //
    //==============================================================================
    /// <summary>
    ///   Finale event handler: passes input to the cast responder only during the cast stage, otherwise ignores it.
    /// </summary>
    class function F_Responder(ev: Pevent_t): boolean; static;

    //==============================================================================
    //
    // F_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Finale tick: lets a player button skip ahead after 50 tics, then advances the text, cast or slideshow state.
    /// </summary>
    class procedure F_Ticker; static;

    //==============================================================================
    //
    // F_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Finale drawing: shows the slideshow text, the cast, or the panel patch of the current slide stretched to the
    ///   screen.
    /// </summary>
    class procedure F_Drawer; static;

    //==============================================================================
    //
    // F_StartFinale
    //
    //==============================================================================
    /// <summary>
    ///   Starts the finale: sets game state and clears the automap, then picks the slide panel and slideshow state from
    ///   the current map (Macil, Sigil or Programmer endings).
    /// </summary>
    class procedure F_StartFinale; static;

    //==============================================================================
    //
    // F_Init
    //
    //==============================================================================
    /// <summary>Registers the startcast console command that starts the cast sequence.</summary>
    class procedure F_Init; static;
  end;


implementation

uses
  d_delphi,
  c_cmds,
  d_check,
  deh_main,
  am_map,
  d_player,
  d_main,
  g_game,
  info,
  p_pspr,
  p_dialog,
  m_menu,
  r_data,
  r_defs,
  r_things,
// Functions.
  z_zone,
  v_data,
  v_video,
  w_wad,
  s_sound,
// Data.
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
      slideshow_state: integer;
      slideshow_tics: integer;
      castnum: integer;
      casttics: integer;
      caststate: Pstate_t;
      castdeath: boolean;
      castframes: integer;
      castonmelee: integer;
      castattacking: boolean;
      laststage: integer;
      slideshow_panel: string;
  end;

const
  TEXTSPEED = 3;
  TEXTWAIT = 250;

const
// [STRIFE] - Slideshow states enumeration
    // Exit states
    SLIDE_EXITHACK    = -99; // Hacky exit - start a new dialog
    SLIDE_HACKHACK    =  -9; // Bizarre unused state
    SLIDE_EXIT        =  -1; // Exit to next finale state
    SLIDE_CHOCO       =  -2; // haleyjd: This state is Choco-specific... see below.

    // Unknown
    SLIDE_UNKNOWN     =   0; // Dunno what it's for, possibly unused

    // MAP03 - Macil's Programmer exposition
    SLIDE_PROGRAMMER1 =   1;
    SLIDE_PROGRAMMER2 =   2;
    SLIDE_PROGRAMMER3 =   3;
    SLIDE_PROGRAMMER4 =   4; // Next state = -99

    // MAP10 - Macil's Sigil exposition
    SLIDE_SIGIL1      =   5;
    SLIDE_SIGIL2      =   6;
    SLIDE_SIGIL3      =   7;
    SLIDE_SIGIL4      =   8; // Next state = -99

    // MAP29 - Endings
    // Good Ending
    SLIDE_GOODEND1    =  10;
    SLIDE_GOODEND2    =  11;
    SLIDE_GOODEND3    =  12;
    SLIDE_GOODEND4    =  13; // Next state = -1

    // Bad Ending
    SLIDE_BADEND1     =  14;
    SLIDE_BADEND2     =  15;
    SLIDE_BADEND3     =  16; // Next state = -1

    // Blah Ending
    SLIDE_BLAHEND1    =  17;
    SLIDE_BLAHEND2    =  18;
    SLIDE_BLAHEND3    =  19; // Next state = -1

    // Demo Ending - haleyjd 20130301: v1.31 only
    SLIDE_DEMOEND1    =  25;
    SLIDE_DEMOEND2    =  26; // Next state = -1

    // JVAL: Teaser demo textdrawer
    SLIDE_TEXT        =  50;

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

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleLocalRoutines = class sealed
  public
    class procedure F_TextWrite; static;
    class procedure F_DoSlideShow; static;
    class procedure F_StartCast; static;
    class procedure F_CastTicker; static;
    class function F_CastResponder(ev: Pevent_t): boolean; static;
    class procedure F_CastPrint(const text: string); static;
    class procedure F_CastDrawer; static;
    class procedure F_DrawPatchCol(x: integer; patch: Ppatch_t; col: integer); static;
    class procedure F_DrawMap34End; static;
    class procedure F_CmdStartCast(const parm: string); static;
  end;

//==============================================================================
//
// F_TextWrite
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_TextWrite;
var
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

  TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TWadCheckRoutines.D_Help0Lump);

  // draw some of the text onto the screen
  cx := 20;
  cy := 20;

  ch := TMenuRoutines.M_DialogDimMsg(cx, cy, TWadRoutines.W_TextLumpName('T1TEXT'), false);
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

  if TFinaleData.finalecount > 700 then
    TMainRoutines.D_StartTitle;
end;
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
  TMainRoutines.wipegamestate := -1;

  TFinaleData.slideshow_panel := TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(TWadCheckRoutines.D_Panel0Lump));

  case TGameSession.GameMap of
    3:  // Macil's exposition on the Programmer
      begin
        TFinaleData.slideshow_state := SLIDE_PROGRAMMER1;
      end;
    9:  // Super hack for death of Programmer
      begin
        TFinaleData.slideshow_state := SLIDE_EXITHACK;
      end;
    10: // Macil's exposition on the Sigil
      begin
        TFinaleData.slideshow_state := SLIDE_SIGIL1;
      end;
    29: // Endings
      begin
        if not TGameSession.NetGame then
        begin
          if TGameSession.Players[0].health <= 0 then      // Bad ending
            TFinaleData.slideshow_state := SLIDE_BADEND1  // - Humanity goes extinct
          else
          begin
            if (TGameSession.Players[0].questflags and QF_QUEST25 <> 0) and   // Converter destroyed
               (TGameSession.Players[0].questflags and QF_QUEST27 <> 0) then  // Computer destroyed (wtf?!)
            // Good ending - You get the hot babe.
              TFinaleData.slideshow_state := SLIDE_GOODEND1
            else
              // Blah ending - You win the battle, but fail at life.
              TFinaleData.slideshow_state := SLIDE_BLAHEND1;
           end;
         end;
      end;
    34: // For the demo version ending
      begin
        if TWadCheckRoutines.teaser > 0 then
        begin
          TFinaleData.slideshow_state := SLIDE_TEXT
        end
        else
        begin
          TFinaleData.slideshow_state := SLIDE_EXIT;

          // haleyjd 20130301: Somebody noticed the demo levels were missing the
          // ending they used to have in the demo version EXE, I guess. But the
          // weird thing is, this will only trigger if you run with strife0.wad,
          // and no released version thereof actually works with the 1.31 EXE
          // due to differing dialog formats... was there to be an updated demo
          // that never got released?!
          if (TGameStatState.gameversion = exe_strife_1_31) and TMainRoutines.isdemoversion then
            TFinaleData.slideshow_state := SLIDE_DEMOEND1;
        end;
      end;
  end;

  if TWadCheckRoutines.teaser > 0 then
    TSoundRoutines.S_ChangeMusic(Ord(mus_drone), true)
  else
    TSoundRoutines.S_ChangeMusic(Ord(mus_dark), true);
  TFinaleData.slideshow_tics := 7;
  TFinaleData.finalestage := F_STAGE_TEXT;
  TFinaleData.finalecount := 0;

end;

//==============================================================================
//
// F_Responder
//
//==============================================================================
class function TFinaleRoutines.F_Responder(ev: Pevent_t): boolean;
begin
  if TFinaleData.finalestage = F_STAGE_CAST then
    result := TFinaleLocalRoutines.F_CastResponder(ev)
  else
    result := false;
end;

//==============================================================================
//
// F_DoSlideShow
//
// [STRIFE] New function
// haleyjd 09/13/10: Handles slideshow states. Begging to be tabulated!
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DoSlideShow;
var
  patch: Ppatch_t;
begin
  case TFinaleData.slideshow_state of
    SLIDE_UNKNOWN: // state #0, seems to be unused
      begin
        TFinaleData.slideshow_tics := 700;
        TFinaleData.slideshow_state := SLIDE_EXIT;
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS2F1');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC10'));
        TFinaleData.slideshow_state := SLIDE_PROGRAMMER2;
        TFinaleData.slideshow_tics := 315;
      end;
    SLIDE_PROGRAMMER1: // state #1
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS2F1');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC10'));
        TFinaleData.slideshow_state := SLIDE_PROGRAMMER2;
        TFinaleData.slideshow_tics := 315;
      end;
    SLIDE_PROGRAMMER2: // state #2
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS2F2');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC11'));
        TFinaleData.slideshow_state := SLIDE_PROGRAMMER3;
        TFinaleData.slideshow_tics := 350;
      end;
    SLIDE_PROGRAMMER3: // state #3
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS2F3');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC12'));
        TFinaleData.slideshow_state := SLIDE_PROGRAMMER4;
        TFinaleData.slideshow_tics := 420;
      end;
    SLIDE_PROGRAMMER4: // state #4
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS2F4');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC13'));
        TFinaleData.slideshow_state := SLIDE_EXITHACK; // End of slides
        TFinaleData.slideshow_tics := 595;
      end;

    SLIDE_SIGIL1: // state #5
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS3F1');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC16'));
        TFinaleData.slideshow_state := SLIDE_SIGIL2;
        TFinaleData.slideshow_tics := 350;
      end;
    SLIDE_SIGIL2: // state #6
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS3F2');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC17'));
        TFinaleData.slideshow_state := SLIDE_SIGIL3;
        TFinaleData.slideshow_tics := 420;
      end;
    SLIDE_SIGIL3: // state #7
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS3F3');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC18'));
        TFinaleData.slideshow_tics := 420;
        TFinaleData.slideshow_state := SLIDE_SIGIL4;
      end;
    SLIDE_SIGIL4: // state #8
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS3F4');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('MAC19'));
        TFinaleData.slideshow_tics := 385;
        TFinaleData.slideshow_state := SLIDE_EXITHACK; // End of slides
      end;

    SLIDE_GOODEND1: // state #10
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS4F1');
        TSoundRoutines.S_StartMusic(Ord(mus_happy));
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('RIE01'));
        TFinaleData.slideshow_state := SLIDE_GOODEND2;
        TFinaleData.slideshow_tics := 455;
      end;
    SLIDE_GOODEND2: // state #11
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS4F2');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('BBX01'));
        TFinaleData.slideshow_state := SLIDE_GOODEND3;
        TFinaleData.slideshow_tics := 385;
      end;
    SLIDE_GOODEND3: // state #12
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS4F3');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('BBX02'));
        TFinaleData.slideshow_state := SLIDE_GOODEND4;
        TFinaleData.slideshow_tics := 490;
      end;
    SLIDE_GOODEND4: // state #13
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS4F4');
        TFinaleData.slideshow_state := SLIDE_EXIT; // Go to end credits
        TFinaleData.slideshow_tics := 980;
      end;

    SLIDE_BADEND1: // state #14
      begin
        TSoundRoutines.S_StartMusic(Ord(mus_sad));
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS5F1');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('SS501b'));
        TFinaleData.slideshow_state := SLIDE_BADEND2;
        TFinaleData.slideshow_tics := 385;
      end;
    SLIDE_BADEND2: // state #15
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS5F2');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('SS502b'));
        TFinaleData.slideshow_state := SLIDE_BADEND3;
        TFinaleData.slideshow_tics := 350;
      end;
    SLIDE_BADEND3: // state #16
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS5F3');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('SS503b'));
        TFinaleData.slideshow_state := SLIDE_EXIT; // Go to end credits
        TFinaleData.slideshow_tics := 385;
      end;
    SLIDE_BLAHEND1: // state #17
      begin
        TSoundRoutines.S_StartMusic(Ord(mus_end));
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS6F1');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('SS601A'));
        TFinaleData.slideshow_state := SLIDE_BLAHEND2;
        TFinaleData.slideshow_tics := 280;
      end;
    SLIDE_BLAHEND2: // state #18
      begin
        TSoundRoutines.S_StartMusic(Ord(mus_end));
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS6F2');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('SS602A'));
        TFinaleData.slideshow_state := SLIDE_BLAHEND3;
        TFinaleData.slideshow_tics := 280;
      end;
    SLIDE_BLAHEND3: // state #19
      begin
        TSoundRoutines.S_StartMusic(Ord(mus_end));
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('SS6F3');
        TSoundRoutines.S_StartVoice(TDehMainRoutines.DEH_GetString('SS603A'));
        TFinaleData.slideshow_state := SLIDE_EXIT; // Go to credits
        TFinaleData.slideshow_tics := 315;
      end;
    SLIDE_DEMOEND1: // state #25 - only exists in 1.31
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('PANEL7');
        TFinaleData.slideshow_tics := 175;
        TFinaleData.slideshow_state := SLIDE_DEMOEND2;
      end;
    SLIDE_DEMOEND2: // state #26 - ditto
      begin
        TFinaleData.slideshow_panel := TDehMainRoutines.DEH_GetString('VELLOGO');
        TFinaleData.slideshow_tics := 175;
        TFinaleData.slideshow_state := SLIDE_EXIT; // Go to end credits
      end;
    SLIDE_EXITHACK: // state -99: super hack state
      begin
        TGameSession.GameState := GS_LEVEL;
        TDialogRoutines.P_DialogStartP1();
      end;
    SLIDE_HACKHACK: // state -9: unknown bizarre unused state
      begin
        TSoundRoutines.S_StartSound(nil, Ord(sfx_rifle));
        TFinaleData.slideshow_tics := 3150;
      end;
    SLIDE_EXIT: // state -1: proceed to next finale stage
      begin
        TFinaleData.finalecount := 0;
        TFinaleData.finalestage := F_STAGE_ARTSCREEN;
        TMainRoutines.wipegamestate := -1;
        TSoundRoutines.S_StartMusic(Ord(mus_fast));
        // haleyjd 20130301: The ONLY glitch fixed in 1.31 of Strife
        // *would* be something this insignificant, of course!
        if (TGameStatState.gameversion <> exe_strife_1_31) then
            TFinaleData.slideshow_state := SLIDE_CHOCO; // haleyjd: see below...
      end;
    SLIDE_CHOCO:
      begin
        // haleyjd 09/14/10: This wouldn't be necessary except that Choco
        // doesn't support the V_MarkRect dirty rectangles system. This
        // just so happens to have hidden the fact that the ending
        // does a screenfade every ~19 seconds due to remaining stuck in
        // SLIDE_EXIT state above, UNLESS the menus were active - the
        // V_MarkRect calls in the menu system cause it to be visible.
        // This means that in order to get the same behavior as the vanilla
        // EXE, I need different code. So, come to this state and only set
        // wipegamestate if menuactive is true.
        TFinaleData.finalecount := 0;
        TFinaleData.finalestage := F_STAGE_ARTSCREEN;
        if TMenuRoutines.menuactive then
          TMainRoutines.wipegamestate := -1;
        TSoundRoutines.S_StartMusic(Ord(mus_fast));
        TFinaleData.slideshow_state := SLIDE_CHOCO; // remain here.
      end;
  end;

  TFinaleData.finalecount := 0;
  if TGameStatState.gameversion <> exe_strife_1_31 then // See above. This was removed in 1.31.
  begin
    patch := TWadRoutines.W_CacheLumpNum(TWadCheckRoutines.D_Panel0Lump, PU_STATIC);
    TVideoRoutines.V_DrawPatchFullScreenTMP320x200(patch);
    TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);
  end;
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
  // check for skipping
  if TFinaleData.finalecount > 50 then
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
      TFinaleData.finalecount := TFinaleData.slideshow_tics;
  end;

  // advance animation
  inc(TFinaleData.finalecount);

  if TFinaleData.slideshow_state = SLIDE_TEXT then
    TFinaleLocalRoutines.F_TextWrite
  else if TFinaleData.finalestage = F_STAGE_CAST then
    TFinaleLocalRoutines.F_CastTicker
  else if TFinaleData.finalecount > TFinaleData.slideshow_tics then // [STRIFE] Advance slideshow
    TFinaleLocalRoutines.F_DoSlideShow;
end;

//==============================================================================
//
// F_StartCast
//
// haleyjd 09/13/10: [STRIFE] Heavily modified, yet unused.
// Evidence suggests this was meant to be started from a menu item.
// See m_menu.c for more info.
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_StartCast;
begin
  if TFinaleData.finalestage = F_STAGE_CAST then
    exit;
  TMainRoutines.wipegamestate := -1;    // force a screen wipe
  TGameSession.GameAction := ga_nothing;
  TGameSession.viewactive := false;
  TAutomapRoutines.amstate := am_inactive;
  TFinaleData.castnum := 0;
  TGameSession.GameState := GS_FINALE;
  TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
  TFinaleData.casttics := TFinaleData.caststate.tics;
  if TFinaleData.casttics > 50 then
    TFinaleData.casttics := 50;
  TFinaleData.castdeath := false;
  TFinaleData.finalestage := F_STAGE_CAST;
  TFinaleData.castframes := 0;
  TFinaleData.castonmelee := 0;
  TFinaleData.castattacking := false;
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
    if TMainRoutines.isdemoversion then
    // [STRIFE] Demo version had a shorter cast
      if not TFinaleRoutines.castorder[TFinaleData.castnum].isindemo then
        TFinaleData.castnum := 0;
    if TFinaleRoutines.castorder[TFinaleData.castnum]._type = DO_NUMMOBJTYPES then
      TFinaleData.castnum := 0;
    if TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seesound <> 0 then
      TSoundRoutines.S_StartSound(nil, TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seesound);
    TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
    TFinaleData.castframes := 0;
  end
  else
  begin
  // just advance to next state in animation
    if TFinaleData.caststate = @TInfoRoutines.states[Ord(S_PLAY_05)] then   // villsa [STRIFE] - updated
    begin
      TFinaleData.castattacking := false;
      TFinaleData.castframes := 0;
      TFinaleData.caststate := @TInfoRoutines.states[TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].seestate];
      TFinaleData.casttics := TFinaleData.caststate.tics;
      if TFinaleData.casttics = -1 then
        TFinaleData.casttics := 15
      else if TFinaleData.casttics > 50 then
        TFinaleData.casttics := 50;
      exit;
    end;
    st := Ord(TFinaleData.caststate.nextstate);
    TFinaleData.caststate := @TInfoRoutines.states[st];
    inc(TFinaleData.castframes);

    if (st <> TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].meleestate) and
       (st <> TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].missilestate) then
    begin
      if st = Ord(S_PLAY_05) then
        sfx := Ord(sfx_rifle)
      else
        sfx := 0;
    end
    else
      sfx := TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].attacksound;
    if sfx <> 0 then
      TSoundRoutines.S_StartSound(nil, sfx);
  end;

  if (TFinaleData.castframes = 12) and not TFinaleData.castdeath then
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
  if TFinaleData.casttics > 50 then // [STRIFE] Cap tics
    TFinaleData.casttics := 50
  else if TFinaleData.casttics = -1 then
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
  if TFinaleData.casttics > 50 then
    TFinaleData.casttics := 50;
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
  castname: string;
begin
  // erase the entire screen to a background
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200(TWadCheckRoutines.D_Help0Lump);

  castname := TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].name2;
  if castname = '' then
  begin
    castname := TInfoRoutines.mobjinfo[Ord(TFinaleRoutines.castorder[TFinaleData.castnum]._type)].name;
    if TDelphiRoutines.Pos1('MT_', castname) then
      Delete(castname, 1, 3);
  end;

  F_CastPrint(castname);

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
  desttop := PByte(NativeInt(TVideoDataRoutines.screens[SCN_TMP]) + x);

  delta := 0;
  tallpatch := false;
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
// F_DrawMap34End
//

//==============================================================================
//
// F_DrawMap34End
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DrawMap34End;
var
  scrolled: integer;
  x: integer;
  p1: Ppatch_t;
  p2: Ppatch_t;
  name: string;
  stage: integer;
begin
  p1 := TWadRoutines.W_CacheLumpName(TDehMainRoutines.DEH_GetString('credit'), PU_LEVEL);
  p2 := TWadRoutines.W_CacheLumpName(TDehMainRoutines.DEH_GetString('vellogo'), PU_LEVEL);

  scrolled := 320 - (TFinaleData.finalecount - 230) div 2;
  if scrolled > 320 then
    scrolled := 320
  else if scrolled < 0 then
    scrolled := 0;

  for x := 0 to 320 - 1 do
  begin
    if x + scrolled < 320 then
      F_DrawPatchCol(x, p1, x + scrolled)
    else
      F_DrawPatchCol(x, p2, x + scrolled - 320);
  end;

  if TFinaleData.finalecount >= 1130 then
  begin
    if TFinaleData.finalecount < 1180 then
    begin
      TVideoRoutines.V_DrawPatch((320 - 13 * 8) div 2,
                  (200 - 8 * 8) div 2,
                   SCN_TMP, 'END0', false);
      TFinaleData.laststage := 0;
    end
    else
    begin
      stage := (TFinaleData.finalecount - 1180) div 5;
      if stage > 6 then
        stage := 6;
      if stage > TFinaleData.laststage then
      begin
        TSoundRoutines.S_StartSound(nil, Ord(sfx_mtalht));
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
// [STRIFE]
// haleyjd 09/13/10: Modified for slideshow, demo version, etc.
//
//==============================================================================
class procedure TFinaleRoutines.F_Drawer;
var
  patch: Ppatch_t;
begin
  if TFinaleData.slideshow_state = SLIDE_TEXT then
  begin
    TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
    TVideoRoutines.V_FullScreenStretch;
    exit;
  end;

  case TFinaleData.finalestage of
    F_STAGE_CAST:
      begin
        // Cast didn't have a drawer in any released version
        TFinaleLocalRoutines.F_CastDrawer();
      end;
    F_STAGE_TEXT:
      begin
        // Draw slideshow panel
        patch := TWadRoutines.W_CacheLumpName(TFinaleData.slideshow_panel, PU_STATIC);
        TVideoRoutines.V_DrawPatchFullScreenTMP320x200(patch);
        TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);
        TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
        TVideoRoutines.V_FullScreenStretch;
      end;
    F_STAGE_ARTSCREEN:
      begin
        if TGameSession.GameMap <= 29 then
        begin
          // draw credits
          patch := TWadRoutines.W_CacheLumpName(TDehMainRoutines.DEH_GetString('CREDIT'), PU_STATIC);
          TVideoRoutines.V_DrawPatchFullScreenTMP320x200(patch);
          TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);
          TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
          TVideoRoutines.V_FullScreenStretch;
        end
        else if TGameSession.GameMap = 34 then
        begin
          // demo version - does nothing meaningful in the final version
          TFinaleLocalRoutines.F_DrawMap34End;
        end;
      end;
  end;
end;

//==============================================================================
//
// F_CmdStartCast
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_CmdStartCast(const parm: string);
begin
  F_StartCast;
end;

//==============================================================================
//
// F_Init
//
//==============================================================================
class procedure TFinaleRoutines.F_Init;
begin
  TConsoleCommandRoutines.C_AddCmd('startcast', @TFinaleLocalRoutines.F_CmdStartCast);
end;

end.

