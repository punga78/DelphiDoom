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
//  DESCRIPTION:
//    Intermission screens.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit wi_stuff;

{$I Doom32.inc}

interface

uses
  d_player;

const
// States for the intermission
  NoState = -1;
  StatCount = 0;
  ShowNextLoc = 1;

type
  stateenum_t = integer;

type
  wi_replacementstart_t = procedure(wbstartstruct: Pwbstartstruct_t);
  wi_replacement_t = procedure;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TIntermissionRoutines = class sealed
  public
    //==============================================================================
    // WI_Ticker
    //
    // Called by main loop, animate the intermission.
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic intermission update: runs the installed replacement ticker if any, otherwise advances the counters and
    ///   the state of the animated tally screen.
    /// </summary>
    class procedure WI_Ticker; static;

    //==============================================================================
    // WI_Drawer
    //
    // Called by main loop,
    // draws the intermission directly into the screen buffer.
    //
    //==============================================================================
    /// <summary>
    ///   Draws the intermission screen (loading its graphics on first use) or calls the installed replacement drawer.
    /// </summary>
    class procedure WI_Drawer; static;

    //==============================================================================
    // WI_Start
    //
    // Setup for an intermission screen.
    //
    //==============================================================================
    /// <summary>
    ///   Starts the intermission with the given end of level data: calls the replacement start if installed, otherwise
    ///   initialises the variables, loads the data and starts the stats.
    /// </summary>
    class procedure WI_Start(AWbstartstruct: Pwbstartstruct_t); static;

    //==============================================================================
    // WI_ConfigureReplacement
    //
    // A game on the engine of Doom that has its own screen between two levels
    // (Radix: the debriefing) gives the three procedures that take the place of
    // WI_Start, WI_Ticker and WI_Drawer: the pictures of the intermission of Doom
    // are not loaded. The replacement ends by calling G_WorldDone. Doom does not
    // call it.
    //
    //==============================================================================
    /// <summary>
    ///   Installs the replacement start, ticker and drawer of the intermission used by the derived games.
    /// </summary>
    class procedure WI_ConfigureReplacement(const AStart: wi_replacementstart_t;
      const ATicker, ADrawer: wi_replacement_t); static;
  end;


implementation

uses
  d_delphi,
  doomdef,
  doomstat,
  d_event,
  i_system,
  m_rnd,
  m_menu,
  w_wad,
  g_game,
  p_umapinfo,
  r_defs,
  s_sound,
  sounddata,
  v_data,
  v_video,
  z_zone;

const
//
// Data needed to add patches to full screen intermission pics.
// Patches are statistics messages, and animations.
// Loads of by-pixel layout and placement, offsets etc.
//

//
// Different between registered DOOM (1994) and
//  Ultimate DOOM - Final edition (retail, 1995?).
// This is supposedly ignored for commercial
//  release (aka DOOM II), which had 34 maps
//  in one episode. So there.
  NUMEPISODES = 4;
  NUMMAPS = 9;

// in tics
//U #define PAUSELEN    (TICRATE*2)
//U #define SCORESTEP    100
//U #define ANIMPERIOD    32
// pixel distance from "(YOU)" to "PLAYER N"
//U #define STARDIST    10
//U #define WK 1

// GLOBAL LOCATIONS
  WI_TITLEY = 2;
  WI_SPACINGY = 33;

// SINGPLE-PLAYER STUFF
  SP_STATSX = 50;
  SP_STATSY = 50;

  SP_TIMEX = 16;
  SP_TIMEY = 200 - 32; // (SCREENHEIGHT - 32);

// NET GAME STUFF
  NG_STATSY = 50;

  NG_SPACINGX = 64;

// DEATHMATCH STUFF
  DM_MATRIXX = 42;
  DM_MATRIXY = 68;

  DM_SPACINGX = 40;

  DM_TOTALSX = 269;

  DM_KILLERSX = 10;
  DM_KILLERSY = 100;
  DM_VICTIMSX = 5;
  DM_VICTIMSY = 50;

type
  animenum_t = (
    ANIM_ALWAYS,
    ANIM_RANDOM,
    ANIM_LEVEL
  );

type
  point_t = record
    x: integer;
    y: integer;
  end;

//
// Animation.
// There is another anim_t used in p_spec.
//
type
  wianim_t = record // JVAL: renamed from anim_t -> wianim_t
    _type: animenum_t;

    // period in tics between animations
    period: integer;

    // number of animation frames
    nanims: integer;

    // location of animation
    loc: point_t;

    // ALWAYS: n/a,
    // RANDOM: period deviation (<256),
    // LEVEL: level
    data1: integer;

    // ALWAYS: n/a,
    // RANDOM: random base period,
    // LEVEL: n/a
    data2: integer;

    // actual graphics for frames of animations
    p: array[0..2] of Ppatch_t;

    // following must be initialized to zero before use!

    // next value of bcnt (used in conjunction with period)
    nexttic: integer;

    // last drawn animation frame
    lastdrawn: integer;

    // next frame number to animate
    ctr: integer;

    // used by RANDOM and LEVEL when animating
    state: integer;
  end;
  Pwianim_t = ^wianim_t;
  wianim_tArray = packed array[0..$FFFF] of wianim_t;
  Pwianim_tArray = ^wianim_tArray;

const
  NUMANIMS: array[0..NUMEPISODES - 1] of integer = (10, 9, 6, 0);

//
// GENERAL DATA
//

//
// Locally used stuff.
//
const
// in seconds
  SHOWNEXTLOCDELAY = 4;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TIntermissionData = class sealed
  public
    class var
      // used to accelerate or skip a stage
      acceleratestage: integer;
      // wbs->pnum
      me: integer;
      // specifies current state
      state: stateenum_t;
      // contains information passed into intermission
      wbs: Pwbstartstruct_t;
      plrs: Pwbplayerstruct_tArray;  // wbs->plyr[]
      // used for general timing
      cnt: integer;
      // used for timing of background animation
      bcnt: integer;
      // signals to refresh everything for one frame
      firstrefresh: integer;
      cnt_kills: array[0..MAXPLAYERS - 1] of integer;
      cnt_items: array[0..MAXPLAYERS - 1] of integer;
      cnt_secret: array[0..MAXPLAYERS - 1] of integer;
      cnt_time: integer;
      cnt_par: integer;
      cnt_pause: integer;
      // # of commercial levels
      NUMCMAPS: integer;
      // You Are Here graphic
      yah: array[0..1] of Ppatch_t;
      // splat
      splat: Ppatch_t;
      // %, : graphics
      percent: Ppatch_t;
      colon: Ppatch_t;
      // 0-9 graphic
      num: array[0..9] of Ppatch_t;
      // minus sign
      wiminus: Ppatch_t;
      // "Finished!" graphics
      finished: Ppatch_t;
      // "Entering" graphic
      entering: Ppatch_t;
      // "secret"
      sp_secret: Ppatch_t;
      // "Kills", "Scrt", "Items", "Frags"
      kills: Ppatch_t;
      secret: Ppatch_t;
      items: Ppatch_t;
      frags: Ppatch_t;
      // Time sucks.
      time: Ppatch_t;
      par: Ppatch_t;
      sucks: Ppatch_t;
      // "killers", "victims"
      killers: Ppatch_t;
      victims: Ppatch_t;
      // "Total", your face, your dead face
      total: Ppatch_t;
      star: Ppatch_t;
      bstar: Ppatch_t;
      // "red P[1..MAXPLAYERS]"
      p: array[0..MAXPLAYERS - 1] of Ppatch_t;
      // "gray P[1..MAXPLAYERS]"
      bp: array[0..MAXPLAYERS - 1] of Ppatch_t;
      // Name graphics of each level (centered)
      lnames: Ppatch_tPArray;
      lnamessize: integer;
      // the screen of a game that does not have the intermission of Doom (WI_ConfigureReplacement)
      wi_replacementstart: wi_replacementstart_t;
      wi_replacementticker: wi_replacement_t;
      wi_replacementdrawer: wi_replacement_t;
      snl_pointeron: boolean;
      dm_state: integer;
      dm_frags: array[0..MAXPLAYERS - 1, 0..MAXPLAYERS - 1] of integer;
      dm_totals: array[0..MAXPLAYERS - 1] of integer;
      cnt_frags: array[0..MAXPLAYERS - 1] of integer;
      dofrags: integer;
      ng_state: integer;
      sp_state: integer;
      wi_loaded: boolean;
      // filled by the initialization of the unit
      anims: array[0..NUMEPISODES - 1] of Pwianim_tArray;
      //
      //  GRAPHICS
      //
      wibackground: string;
      exitpic, enterpic: string; // UMAPINFO
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      lnodes: array[0..NUMEPISODES - 1, 0..NUMMAPS - 1] of point_t = (
      // Episode 0 World Map
        (
        (x: 185; y: 164),  // location of level 0 (CJ)
        (x: 148; y: 143),  // location of level 1 (CJ)
        (x:  69; y: 122),  // location of level 2 (CJ)
        (x: 209; y: 102),  // location of level 3 (CJ)
        (x: 116; y:  89),  // location of level 4 (CJ)
        (x: 166; y:  55),  // location of level 5 (CJ)
        (x:  71; y:  56),  // location of level 6 (CJ)
        (x: 135; y:  29),  // location of level 7 (CJ)
        (x:  71; y:  24)   // location of level 8 (CJ)
        ),

      // Episode 1 World Map should go here
        (
        (x: 254; y:  25),  // location of level 0 (CJ)
        (x:  97; y:  50),  // location of level 1 (CJ)
        (x: 188; y:  64),  // location of level 2 (CJ)
        (x: 128; y:  78),  // location of level 3 (CJ)
        (x: 214; y:  92),  // location of level 4 (CJ)
        (x: 133; y: 130),  // location of level 5 (CJ)
        (x: 208; y: 136),  // location of level 6 (CJ)
        (x: 148; y: 140),  // location of level 7 (CJ)
        (x: 235; y: 158)   // location of level 8 (CJ)
        ),

      // Episode 2 World Map should go here
        (
        (x: 156; y: 168),  // location of level 0 (CJ)
        (x:  48; y: 154),  // location of level 1 (CJ)
        (x: 174; y:  95),  // location of level 2 (CJ)
        (x: 265; y:  75),  // location of level 3 (CJ)
        (x: 130; y:  48),  // location of level 4 (CJ)
        (x: 279; y:  23),  // location of level 5 (CJ)
        (x: 198; y:  48),  // location of level 6 (CJ)
        (x: 140; y:  25),  // location of level 7 (CJ)
        (x: 281; y: 136)   // location of level 8 (CJ)
        ),
      ////////////////////////////////////////////////
        (
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0),
        (x: 0; y: 0)
        )
      );

    //
    // Animation locations for episode 0 (1).
    // Using patches saves a lot of space,
    //  as they replace 320x200 full screen frames.
    //
      epsd0animinfo: array[0..9] of wianim_t = (
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 224; y: 104)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 184; y: 160)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 112; y: 136)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x:  72; y: 112)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x:  88; y:  96)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x:  64; y:  48)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 192; y:  40)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 136; y:  16)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x:  80; y:  16)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x:  64; y:  24))
      );

      epsd1animinfo: array[0..8] of wianim_t = (
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 1),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 2),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 3),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 4),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 5),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 6),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 7),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 3; loc: (x: 192; y: 144); data1: 8),
        (_type: ANIM_LEVEL; period: TICRATE div 3; nanims: 1; loc: (x: 128; y: 136); data1: 8)
      );

      epsd2animinfo: array[0..5] of wianim_t = (
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 104; y: 168)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x:  40; y: 136)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 160; y:  96)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 104; y:  80)),
        (_type: ANIM_ALWAYS; period: TICRATE div 3; nanims: 3; loc: (x: 120; y:  32)),
        (_type: ANIM_ALWAYS; period: TICRATE div 4; nanims: 3; loc: (x:  40; y:   0))
      );
      wide_inter: integer = 320;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TIntermissionLocalRoutines = class sealed
  public
    class procedure WI_DrawPatch(const AX, AY: Integer; const AP: Ppatch_t); static;
    class procedure WI_SlamBackground; static;
    class procedure WI_DrawLF; static;
    class procedure WI_DrawEL; static;
    class procedure WI_DrawOnLnode(AN: integer; AC: Ppatch_tPArray); static;
    class procedure WI_InitAnimatedBack; static;
    class procedure WI_UpdateAnimatedBack; static;
    class procedure WI_DrawAnimatedBack; static;
    class function WI_DrawNum(AX, AY: integer; AN: integer; ADigits: integer): integer; static;
    class procedure WI_DrawPercent(AX, AY: integer; AP: integer); static;
    class procedure WI_DrawTime(AX, AY: integer; AT: integer); static;
    class procedure WI_End; static;
    class procedure WI_InitNoState; static;
    class procedure WI_UpdateNoState; static;
    class procedure WI_InitShowNextLoc; static;
    class procedure WI_UpdateShowNextLoc; static;
    class procedure WI_DrawShowNextLoc; static;
    class procedure WI_DrawNoState; static;
    class function WI_FragSum(APlayernum: integer): integer; static;
    class procedure WI_InitDeathmatchStats; static;
    class procedure WI_UpdateDeathmatchStats; static;
    class procedure WI_DrawDeathmatchStats; static;
    class function NG_STATSX: integer; static;
    class procedure WI_InitNetgameStats; static;
    class procedure WI_UpdateNetgameStats; static;
    class procedure WI_DrawNetgameStats; static;
    class procedure WI_InitStats; static;
    class procedure WI_UpdateStats; static;
    class procedure WI_DrawStats; static;
    class procedure WI_checkForAccelerate; static;
    class procedure WI_LoadData; static;
    class procedure WI_UnloadData; static;
    class procedure WI_InitVariables(AWbstartstruct: Pwbstartstruct_t); static;
  end;

//==============================================================================
//
// WI_DrawPatch
//  Draws intermission patches, depending on 426x200 or 320x200 background
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawPatch(const AX, AY: Integer; const AP: Ppatch_t);
begin
  if TIntermissionData.wide_inter = 426 then
    TVideoRoutines.V_DrawPatch(AX + (426 - 320) div 2, AY, SCN_TMP426, AP, false)
  else
    TVideoRoutines.V_DrawPatch(AX, AY, SCN_TMP, AP, false);
end;

//
// CODE
//

//==============================================================================
// WI_SlamBackground
//
// slam background
// UNUSED static unsigned char *background=0;
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_SlamBackground;
var
  LName: string;
begin
  if (Assigned(TGameSession.GameMapInfo)) or (TUMapInfoState.u_mapinfo.mapcount > 0) then
  begin
    if (TIntermissionData.state <> StatCount) and (TIntermissionData.enterpic <> '') then
      LName := TIntermissionData.enterpic
    else if TIntermissionData.exitpic <> '' then
      LName := TIntermissionData.exitpic
    // with UMAPINFO it is possible that wbs->epsd > 3
    else if (TGameStatState.gamemode = commercial) or (TIntermissionData.wbs.epsd >= 3) then
      LName := 'INTERPIC'
    else
      TDelphiRoutines.sprintf(LName, 'WIMAP%d', [TIntermissionData.wbs.epsd]);
  end
  else
    LName := TIntermissionData.wibackground;

  if TIntermissionData.wide_inter = 426 then
    TVideoRoutines.V_DrawPatchFullScreenTMP426x200(LName)
  else
    TVideoRoutines.V_DrawPatchFullScreenTMP320x200(LName);
end;

//==============================================================================
// WI_DrawLF
//
// Draws "<Levelname> Finished!"
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawLF;
var
  LY: integer;
  LLpic: Ppatch_t;
begin
  LY := WI_TITLEY;

  // The level defines a new name but no texture for the name.
  if (Assigned(TIntermissionData.wbs.lastmapinfo)) and (TIntermissionData.wbs.lastmapinfo.levelname <> '') and (TIntermissionData.wbs.lastmapinfo.levelpic = '') then
  begin
    TMenuRoutines.M_WriteText(160 - TMenuRoutines.M_StringWidth(TIntermissionData.wbs.lastmapinfo.levelname), LY, TIntermissionData.wbs.lastmapinfo.levelname);

    LY := LY + (5 * TMenuRoutines.M_StringHeight(TIntermissionData.wbs.lastmapinfo.levelname) div 4);
  end
  else if (Assigned(TIntermissionData.wbs.lastmapinfo)) and (TIntermissionData.wbs.lastmapinfo.levelpic <> '') then
  begin
    LLpic := TWadRoutines.W_CacheLumpName(string(TIntermissionData.wbs.lastmapinfo.levelpic), PU_CACHE);

    WI_DrawPatch((320 - LLpic.width) div 2, LY, LLpic);

    LY := LY + (5 * LLpic.height) div 4;
  end
  else
  // draw <LevelName>
  if TIntermissionData.wbs.last < TIntermissionData.lnamessize then // JVAL: 20170826 Avoid crash when missing levelname patches
  begin
    WI_DrawPatch((320 - TIntermissionData.lnames[TIntermissionData.wbs.last].width) div 2, LY, TIntermissionData.lnames[TIntermissionData.wbs.last]);
    LY := LY + (5 * TIntermissionData.lnames[TIntermissionData.wbs.last].height) div 4;
    if LY + TIntermissionData.finished.height > 200 then
      LY := 200 - TIntermissionData.finished.height;
  end;

  WI_DrawPatch((320 - TIntermissionData.finished.width) div 2, LY, TIntermissionData.finished);
end;

//==============================================================================
// WI_DrawEL
//
// Draws "Entering <LevelName>"
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawEL;
var
  LY: integer;
  LLpic: Ppatch_t;
begin
  LY := WI_TITLEY;

  // draw "Entering"
  WI_DrawPatch((320 - TIntermissionData.entering.width) div 2, LY, TIntermissionData.entering);

  // The level defines a new name but no texture for the name
  if (Assigned(TIntermissionData.wbs.nextmapinfo)) and (TIntermissionData.wbs.nextmapinfo.levelname <> '') and (TIntermissionData.wbs.nextmapinfo.levelpic = '') then
  begin
    LY := LY + (5 * TIntermissionData.entering.height) div 4;

    TMenuRoutines.M_WriteText(160 - TMenuRoutines.M_StringWidth(TIntermissionData.wbs.nextmapinfo.levelname), LY, TIntermissionData.wbs.nextmapinfo.levelname);
  end
  else if (Assigned(TIntermissionData.wbs.nextmapinfo)) and (TIntermissionData.wbs.nextmapinfo.levelpic <> '') then
  begin
    LLpic := TWadRoutines.W_CacheLumpName(string(TIntermissionData.wbs.nextmapinfo.levelpic), PU_CACHE);

    LY := LY + (5 * LLpic.height) div 4;

    WI_DrawPatch((320 - LLpic.width) div 2, LY, LLpic);
  end
  else
  // draw level
  if TIntermissionData.wbs.next < TIntermissionData.lnamessize then // JVAL: 20170826 Avoid crash when missing levelname patches
  begin
    LY := LY + (5 * TIntermissionData.lnames[TIntermissionData.wbs.next].height) div 4;
    if LY + TIntermissionData.lnames[TIntermissionData.wbs.next].height > 200 then
      LY := 200 - TIntermissionData.lnames[TIntermissionData.wbs.next].height;

    WI_DrawPatch((320 - TIntermissionData.lnames[TIntermissionData.wbs.next].width) div 2, LY, TIntermissionData.lnames[TIntermissionData.wbs.next]);
  end;
end;

//==============================================================================
//
// WI_DrawOnLnode
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawOnLnode(AN: integer; AC: Ppatch_tPArray);
var
  LI: integer;
  LLeft: integer;
  LTop: integer;
  LRight: integer;
  LBottom: integer;
  LFits: boolean;
begin
  LFits := false;

  LI := 0;
  repeat
    LLeft := TIntermissionData.lnodes[TIntermissionData.wbs.epsd][AN].x - AC[LI].leftoffset;
    LTop := TIntermissionData.lnodes[TIntermissionData.wbs.epsd][AN].y - AC[LI].topoffset;
    LRight := LLeft + AC[LI].width;
    LBottom := LTop + AC[LI].height;

    if (LLeft >= 0) and
       (LRight < 320) and
       (LTop >= 0) and
       (LBottom < 200) then
      LFits := true
    else
      inc(LI);
  until not ((not LFits) and (LI <> 2));

  if LFits and (LI < 2) then
    WI_DrawPatch(TIntermissionData.lnodes[TIntermissionData.wbs.epsd][AN].x, TIntermissionData.lnodes[TIntermissionData.wbs.epsd][AN].y, AC[LI])
  else
    // DEBUG
    I_Warning('WI_DrawOnLnode(): Could not place patch on level %d'#13#10, [AN + 1]);
end;

//==============================================================================
//
// WI_InitAnimatedBack
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitAnimatedBack;
var
  LI: integer;
  LA: Pwianim_t;
begin
  if TIntermissionData.exitpic <> '' then
    exit;

  if (TIntermissionData.enterpic <> '') and (Assigned(TIntermissionData.entering)) then
    exit;

  if TGameStatState.gamemode = commercial then
    exit;

  if TIntermissionData.wbs.epsd > 2 then
    exit;

  for LI := 0 to NUMANIMS[TIntermissionData.wbs.epsd] - 1 do
  begin
    LA := @TIntermissionData.anims[TIntermissionData.wbs.epsd, LI];

    // init variables
    LA.ctr := -1;

    // specify the next time to draw it
    if LA._type = ANIM_ALWAYS then
      LA.nexttic := TIntermissionData.bcnt + 1 + (TEngineRandomRoutines.M_Random mod LA.period)
    else if LA._type = ANIM_RANDOM then
      LA.nexttic := TIntermissionData.bcnt + 1 + LA.data2 + (TEngineRandomRoutines.M_Random mod LA.data1)
    else if LA._type = ANIM_LEVEL then
      LA.nexttic := TIntermissionData.bcnt + 1;
  end;
end;

//==============================================================================
//
// WI_UpdateAnimatedBack
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UpdateAnimatedBack;
var
  LI: integer;
  LA: Pwianim_t;
begin
  if TIntermissionData.exitpic <> '' then
    exit;

  if (TIntermissionData.enterpic <> '') and (TIntermissionData.state <> StatCount) then
    exit;

  if TGameStatState.gamemode = commercial then
    exit;

  if TIntermissionData.wbs.epsd > 2 then
    exit;

  for LI := 0 to NUMANIMS[TIntermissionData.wbs.epsd] - 1 do
  begin
    LA := @TIntermissionData.anims[TIntermissionData.wbs.epsd, LI];

    if TIntermissionData.bcnt = LA.nexttic then
    begin
      case LA._type of
        ANIM_ALWAYS:
          begin
            LA.ctr := LA.ctr + 1;
            if LA.ctr >= LA.nanims then
              LA.ctr := 0;
            LA.nexttic := TIntermissionData.bcnt + LA.period;
          end;
        ANIM_RANDOM:
          begin
            LA.ctr := LA.ctr + 1;
            if LA.ctr = LA.nanims then
            begin
              LA.ctr := -1;
              LA.nexttic := TIntermissionData.bcnt + LA.data2 + (TEngineRandomRoutines.M_Random mod LA.data1);
            end
            else
              LA.nexttic := TIntermissionData.bcnt + LA.period;
          end;
        ANIM_LEVEL:
          begin
            // gawd-awful hack for level anims
            if (not ((TIntermissionData.state = StatCount) and (LI = 7))) and
               (TIntermissionData.wbs.next = LA.data1) then
            begin
              LA.ctr := LA.ctr + 1;
              if LA.ctr = LA.nanims then
                LA.ctr := LA.ctr - 1;
              LA.nexttic := TIntermissionData.bcnt + LA.period;
            end;
          end;
      end;
    end;
  end;
end;

//==============================================================================
//
// WI_DrawAnimatedBack
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawAnimatedBack;
var
  LI: integer;
  LA: Pwianim_t;
begin
  if TIntermissionData.exitpic <> '' then
    exit;

  if (TIntermissionData.enterpic <> '') and (TIntermissionData.state <> StatCount) then
    exit;

  if TGameStatState.gamemode = commercial then
    exit;

  if TIntermissionData.wbs.epsd > 2 then
    exit;

  for LI := 0 to NUMANIMS[TIntermissionData.wbs.epsd] - 1 do
  begin
    LA := @TIntermissionData.anims[TIntermissionData.wbs.epsd, LI];

    if LA.ctr >= 0 then
      WI_DrawPatch(LA.loc.x, LA.loc.y, LA.p[LA.ctr]);
  end;
end;

//==============================================================================
// WI_DrawNum
//
// Draws a number.
// If digits > 0, then use that many digits minimum,
//  otherwise only use as many as necessary.
// Returns new x position.
//
//==============================================================================
class function TIntermissionLocalRoutines.WI_DrawNum(AX, AY: integer; AN: integer; ADigits: integer): integer;
var
  LFontwidth: integer;
  LNeg: boolean;
  LTemp: integer;
begin
  LFontwidth := TIntermissionData.num[0].width;
  if ADigits < 0 then
  begin
    if AN = 0 then
      // make variable-length zeros 1 digit long
      ADigits := 1
    else
    begin
      // figure out # of digits in #
      ADigits := 0;
      LTemp := AN;

      while LTemp <> 0 do
      begin
        LTemp := LTemp div 10;
        inc(ADigits);
      end;

    end;
  end;

  LNeg := AN < 0;
  if LNeg then
    AN := -AN;

  // if non-number, do not draw it
  if AN = 1994 then
  begin
    result := 0;
    exit;
  end;

  // draw the new number
  while ADigits > 0 do
  begin
    AX := AX - LFontwidth;
    WI_DrawPatch(AX, AY, TIntermissionData.num[AN mod 10]);
    AN := AN div 10;
    dec(ADigits);
  end;

  // draw a minus sign if necessary
  if LNeg then
  begin
    AX := AX - 8;
    WI_DrawPatch(AX, AY, TIntermissionData.wiminus);
  end;

  result := AX;
end;

//==============================================================================
//
// WI_DrawPercent
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawPercent(AX, AY: integer; AP: integer);
begin
  if AP < 0 then
    exit;

  WI_DrawPatch(AX, AY, TIntermissionData.percent);
  WI_DrawNum(AX, AY, AP, -1);
end;

//==============================================================================
// WI_DrawTime
//
// Display level completion time and par,
//  or "sucks" message if overflow.
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawTime(AX, AY: integer; AT: integer);
var
  L_div: integer;
  LN: integer;
begin
  if AT < 0 then
    exit;

  if AT <= 61 * 59 then
  begin
    L_div := 1;

    repeat
      LN := (AT div L_div) mod 60;
      AX := WI_DrawNum(AX, AY, LN, 2) - TIntermissionData.colon.width;
      L_div := L_div * 60;

      // draw
      if (L_div = 60) or (AT div L_div <> 0) then
        WI_DrawPatch(AX, AY, TIntermissionData.colon);
    until AT div L_div = 0;
  end
  else
    // "sucks"
    WI_DrawPatch(AX - TIntermissionData.sucks.width, AY, TIntermissionData.sucks);
end;

//==============================================================================
//
// WI_UnloadData
//
//==============================================================================

//==============================================================================
//
// WI_End
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_End;
begin
  WI_UnloadData;
end;

//==============================================================================
//
// WI_InitNoState
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitNoState;
begin
  TIntermissionData.state := NoState;
  TIntermissionData.acceleratestage := 0;
  TIntermissionData.cnt := 10;
end;

//==============================================================================
//
// WI_UpdateNoState
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UpdateNoState;
begin
  WI_UpdateAnimatedBack;

  dec(TIntermissionData.cnt);
  if TIntermissionData.cnt = 0 then
  begin
    WI_End;
    TGameRoutines.G_WorldDone;
  end;
end;

//==============================================================================
//
// WI_LoadData
//
//==============================================================================

//==============================================================================
//
// WI_InitShowNextLoc
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitShowNextLoc;
begin
  if Assigned(TGameSession.GameMapInfo) then
  begin
    if TGameSession.GameMapInfo.endpic[0] <> '' then
    begin
      TGameRoutines.G_WorldDone;
      exit;
    end;
    TIntermissionData.state := ShowNextLoc;

    // episode change
    if TIntermissionData.wbs.epsd <> TIntermissionData.wbs.nextep then
    begin
      TIntermissionData.wbs.epsd := TIntermissionData.wbs.nextep;
      TIntermissionData.wbs.last := TIntermissionData.wbs.next - 1;
      WI_loadData;
    end;
  end;

  TIntermissionData.state := ShowNextLoc;
  TIntermissionData.acceleratestage := 0;
  TIntermissionData.cnt := SHOWNEXTLOCDELAY * TICRATE;

  WI_InitAnimatedBack;
end;

//==============================================================================
//
// WI_UpdateShowNextLoc
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UpdateShowNextLoc;
begin
  WI_UpdateAnimatedBack;

  dec(TIntermissionData.cnt);
  if (TIntermissionData.cnt = 0) or (TIntermissionData.acceleratestage <> 0) then
    WI_InitNoState
  else
    TIntermissionData.snl_pointeron := (TIntermissionData.cnt and 31) < 20;
end;

//==============================================================================
//
// WI_DrawShowNextLoc
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawShowNextLoc;
var
  LI: integer;
  LLast: integer;
begin
  if (Assigned(TGameSession.GameMapInfo)) and
     (TGameSession.GameMapInfo.endpic <> '') and
     (TGameSession.GameMapInfo.endpic <> '-') then
    exit;

  WI_SlamBackground;

  // draw animated background
  WI_DrawAnimatedBack;

  // custom interpic.
  if (TIntermissionData.exitpic <> '') or ((TIntermissionData.enterpic <> '') and (TIntermissionData.state <> StatCount)) then
  begin
    WI_drawEL;
    exit;
  end;

  if TGameStatState.gamemode <> commercial then
  begin
    if TIntermissionData.wbs.epsd > 2 then
    begin
      WI_DrawEL;
      exit;
    end;

    if TIntermissionData.wbs.last = 8 then
      LLast := TIntermissionData.wbs.next - 1
    else
      LLast := TIntermissionData.wbs.last;

    // draw a splat on taken cities.
    for LI := 0 to LLast do
      WI_DrawOnLnode(LI, @TIntermissionData.splat);

    // splat the secret level?
    if TIntermissionData.wbs.didsecret then
      WI_DrawOnLnode(8, @TIntermissionData.splat);

    // draw flashing ptr
    if TIntermissionData.snl_pointeron then
      WI_DrawOnLnode(TIntermissionData.wbs.next, @TIntermissionData.yah);
  end;

  // draws which level you are entering..
  if (TGameStatState.gamemode <> commercial) or
     (TIntermissionData.wbs.next <> 30) then
    WI_DrawEL;
end;

//==============================================================================
//
// WI_DrawNoState
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawNoState;
begin
  TIntermissionData.snl_pointeron := true;
  WI_DrawShowNextLoc;
end;

//==============================================================================
//
// WI_FragSum
//
//==============================================================================
class function TIntermissionLocalRoutines.WI_FragSum(APlayernum: integer): integer;
var
  LI: integer;
begin
  result := 0;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] and (LI <> APlayernum) then
      result := result + TIntermissionData.plrs[APlayernum].frags[LI];
  end;

  // JDC hack - negative frags.
  result := result - TIntermissionData.plrs[APlayernum].frags[APlayernum];
    // UNUSED if (result < 0)
    //   result = 0;
end;

//==============================================================================
//
// WI_InitDeathmatchStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitDeathmatchStats;
var
  LI: integer;
  LJ: integer;
begin
  TIntermissionData.state := StatCount;
  TIntermissionData.acceleratestage := 0;
  TIntermissionData.dm_state := 1;

  TIntermissionData.cnt_pause := TICRATE;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] then
    begin
      for LJ := 0 to MAXPLAYERS - 1 do
        if TGameSession.PlayerInGame[LJ] then
          TIntermissionData.dm_frags[LI, LJ] := 0;

      TIntermissionData.dm_totals[LI] := 0;
    end;
  end;

  WI_InitAnimatedBack;
end;

//==============================================================================
//
// WI_UpdateDeathmatchStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UpdateDeathmatchStats;
var
  LI: integer;
  LJ: integer;
  LStillticking: boolean;
begin
  WI_UpdateAnimatedBack;

  if (TIntermissionData.acceleratestage <> 0) and (TIntermissionData.dm_state <> 4) then
  begin
    TIntermissionData.acceleratestage := 0;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
      begin
        for LJ := 0 to MAXPLAYERS - 1 do
          if TGameSession.PlayerInGame[LJ] then
            TIntermissionData.dm_frags[LI, LJ] := TIntermissionData.plrs[LI].frags[LJ];

        TIntermissionData.dm_totals[LI] := WI_FragSum(LI);
      end;
    end;

    TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
    TIntermissionData.dm_state := 4;
  end;

  if TIntermissionData.dm_state = 2 then
  begin
    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    LStillticking := false;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
      begin
        for LJ := 0 to MAXPLAYERS - 1 do
        begin
          if TGameSession.PlayerInGame[LJ] and (TIntermissionData.dm_frags[LI, LJ] <> TIntermissionData.plrs[LI].frags[LJ]) then
          begin
            if TIntermissionData.plrs[LI].frags[LJ] < 0 then
              TIntermissionData.dm_frags[LI, LJ] := TIntermissionData.dm_frags[LI, LJ] - 1
            else
              TIntermissionData.dm_frags[LI, LJ] := TIntermissionData.dm_frags[LI, LJ] + 1;

            if TIntermissionData.dm_frags[LI, LJ] > 99 then
              TIntermissionData.dm_frags[LI, LJ] := 99
            else if TIntermissionData.dm_frags[LI, LJ] < -99 then
              TIntermissionData.dm_frags[LI, LJ] := -99;
            LStillticking := true;
          end;
        end;
        TIntermissionData.dm_totals[LI] := WI_FragSum(LI);

        if TIntermissionData.dm_totals[LI] > 99 then
          TIntermissionData.dm_totals[LI] := 99
        else if TIntermissionData.dm_totals[LI] < -99 then
          TIntermissionData.dm_totals[LI] := -99;
      end;
    end;
    if not LStillticking then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      inc(TIntermissionData.dm_state);
    end;
  end
  else if TIntermissionData.dm_state = 4 then
  begin
    if TIntermissionData.acceleratestage <> 0 then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_slop));

      if TGameStatState.gamemode = commercial then
        WI_InitNoState
      else
        WI_InitShowNextLoc;
    end;
  end
  else if TIntermissionData.dm_state and 1 <> 0 then
  begin
    dec(TIntermissionData.cnt_pause);
    if TIntermissionData.cnt_pause = 0 then
    begin
      inc(TIntermissionData.dm_state);
      TIntermissionData.cnt_pause := TICRATE;
    end;
  end;
end;

//==============================================================================
//
// WI_DrawDeathmatchStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawDeathmatchStats;
var
  LI: integer;
  LJ: integer;
  LX: integer;
  LY: integer;
  LW: integer;
begin

  WI_DrawLF;

  // draw stat titles (top line)
  WI_DrawPatch(DM_TOTALSX - TIntermissionData.total.width div 2, DM_MATRIXY - WI_SPACINGY + 10, TIntermissionData.total);

  WI_DrawPatch(DM_KILLERSX, DM_KILLERSY, TIntermissionData.killers);
  WI_DrawPatch(DM_VICTIMSX, DM_VICTIMSY, TIntermissionData.victims);

  // draw P?
  LX := DM_MATRIXX + DM_SPACINGX;
  LY := DM_MATRIXY;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LI] then
    begin
      WI_DrawPatch(LX - TIntermissionData.p[LI].width div 2, DM_MATRIXY - WI_SPACINGY, TIntermissionData.p[LI]);
      WI_DrawPatch(DM_MATRIXX - TIntermissionData.p[LI].width div 2, LY, TIntermissionData.p[LI]);

      if LI = TIntermissionData.me then
      begin
        WI_DrawPatch(LX - TIntermissionData.p[LI].width div 2, DM_MATRIXY - WI_SPACINGY, TIntermissionData.bstar);
        WI_DrawPatch(DM_MATRIXX - TIntermissionData.p[LI].width div 2, LY, TIntermissionData.star);
      end;
    end
    else
    begin
      // V_DrawPatch(x-SHORT(bp[i]->width)/2,
      //   DM_MATRIXY - WI_SPACINGY, FB, bp[i]);
      // V_DrawPatch(DM_MATRIXX-SHORT(bp[i]->width)/2,
      //   y, FB, bp[i]);
    end;
    LX := LX + DM_SPACINGX;
    LY := LY + WI_SPACINGY;
  end;

  // draw stats
  LY := DM_MATRIXY + 10;
  LW := TIntermissionData.num[0].width;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    LX := DM_MATRIXX + DM_SPACINGX;

    if TGameSession.PlayerInGame[LI] then
    begin
      for LJ := 0 to MAXPLAYERS - 1 do
      begin
        if TGameSession.PlayerInGame[LJ] then
          WI_DrawNum(LX + LW, LY, TIntermissionData.dm_frags[LI, LJ], 2);
        LX := LX + DM_SPACINGX;
      end;
      WI_DrawNum(DM_TOTALSX + LW, LY, TIntermissionData.dm_totals[LI], 2);
    end;
    LY := LY + WI_SPACINGY;
  end;
end;

//==============================================================================
//
// NG_STATSX
//
//==============================================================================
class function TIntermissionLocalRoutines.NG_STATSX: integer;
begin
  result := 64 + TIntermissionData.star.width div 2 + 32 * (not TDelphiRoutines.intval(TIntermissionData.dofrags <> 0)); // JVAL ???
end;

//==============================================================================
//
// WI_InitNetgameStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitNetgameStats;
var
  LI: integer;
begin
  TIntermissionData.state := StatCount;
  TIntermissionData.acceleratestage := 0;
  TIntermissionData.ng_state := 1;

  TIntermissionData.cnt_pause := TICRATE;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
      continue;

    TIntermissionData.cnt_kills[LI] := 0;
    TIntermissionData.cnt_items[LI] := 0;
    TIntermissionData.cnt_secret[LI] := 0;
    TIntermissionData.cnt_frags[LI] := 0;

    TIntermissionData.dofrags := TIntermissionData.dofrags + WI_FragSum(LI);
  end;

  TIntermissionData.dofrags := TDelphiRoutines.intval(TIntermissionData.dofrags <> 0);

  WI_InitAnimatedBack;
end;

//==============================================================================
//
// WI_UpdateNetgameStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UpdateNetgameStats;
var
  LI: integer;
  LFsum: integer;
  LStillticking: boolean;
begin
  WI_UpdateAnimatedBack;

  if (TIntermissionData.acceleratestage <> 0) and (TIntermissionData.ng_state <> 10) then
  begin
    TIntermissionData.acceleratestage := 0;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
        continue;

      TIntermissionData.cnt_kills[LI] := (TIntermissionData.plrs[LI].skills * 100) div TIntermissionData.wbs.maxkills;
      TIntermissionData.cnt_items[LI] := (TIntermissionData.plrs[LI].sitems * 100) div TIntermissionData.wbs.maxitems;
      TIntermissionData.cnt_secret[LI] := (TIntermissionData.plrs[LI].ssecret * 100) div TIntermissionData.wbs.maxsecret;

      if TIntermissionData.dofrags <> 0 then
        TIntermissionData.cnt_frags[LI] := WI_FragSum(LI);
    end;
    TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
    TIntermissionData.ng_state := 10;
  end;

  if TIntermissionData.ng_state = 2 then
  begin
    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    LStillticking := false;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
        continue;

      TIntermissionData.cnt_kills[LI] := TIntermissionData.cnt_kills[LI] + 2;

      if TIntermissionData.cnt_kills[LI] >= (TIntermissionData.plrs[LI].skills * 100) div TIntermissionData.wbs.maxkills then
        TIntermissionData.cnt_kills[LI] := (TIntermissionData.plrs[LI].skills * 100) div TIntermissionData.wbs.maxkills
      else
        LStillticking := true;
    end;

    if not LStillticking then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      inc(TIntermissionData.ng_state);
    end;
  end
  else if TIntermissionData.ng_state = 4 then
  begin
    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    LStillticking := false;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
        continue;

      TIntermissionData.cnt_items[LI] := TIntermissionData.cnt_items[LI] + 2;
      if TIntermissionData.cnt_items[LI] >= (TIntermissionData.plrs[LI].sitems * 100) div TIntermissionData.wbs.maxitems then
        TIntermissionData.cnt_items[LI] := (TIntermissionData.plrs[LI].sitems * 100) div TIntermissionData.wbs.maxitems
      else
        LStillticking := true;
    end;
    if not LStillticking then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      inc(TIntermissionData.ng_state);
    end;
  end
  else if TIntermissionData.ng_state = 6 then
  begin
    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    LStillticking := false;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
        continue;

      TIntermissionData.cnt_secret[LI] := TIntermissionData.cnt_secret[LI] + 2;

      if TIntermissionData.cnt_secret[LI] >= (TIntermissionData.plrs[LI].ssecret * 100) div TIntermissionData.wbs.maxsecret then
        TIntermissionData.cnt_secret[LI] := (TIntermissionData.plrs[LI].ssecret * 100) div TIntermissionData.wbs.maxsecret
      else
        LStillticking := true;
    end;
    if not LStillticking then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      TIntermissionData.ng_state := TIntermissionData.ng_state + 1 + 2 * TDelphiRoutines.intval(TIntermissionData.dofrags <> 0);
    end;
  end
  else if TIntermissionData.ng_state = 8 then
  begin
    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    LStillticking := false;

    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
        continue;

      TIntermissionData.cnt_frags[LI] := TIntermissionData.cnt_frags[LI] + 1;

      LFsum := WI_FragSum(LI);
      if TIntermissionData.cnt_frags[LI] >= LFsum then
        TIntermissionData.cnt_frags[LI] := LFsum
      else
        LStillticking := true;
    end;
    if not LStillticking then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pldeth));
      inc(TIntermissionData.ng_state);
    end;
  end
  else if TIntermissionData.ng_state = 10 then
  begin
    if TIntermissionData.acceleratestage <> 0 then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_sgcock));
      if TGameStatState.gamemode = commercial then
        WI_InitNoState
      else
        WI_InitShowNextLoc;
    end;
  end
  else if TIntermissionData.ng_state and 1 <> 0 then
  begin
    dec(TIntermissionData.cnt_pause);
    if TIntermissionData.cnt_pause = 0 then
    begin
      inc(TIntermissionData.ng_state);
      TIntermissionData.cnt_pause := TICRATE;
    end;
  end;
end;

//==============================================================================
//
// WI_DrawNetgameStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawNetgameStats;
var
  LI: integer;
  LX: integer;
  LY: integer;
  LPwidth: integer;
begin
  LPwidth := TIntermissionData.percent.width;

  WI_DrawLF;

  // draw stat titles (top line)
  WI_DrawPatch(NG_STATSX + NG_SPACINGX - TIntermissionData.kills.width, NG_STATSY, TIntermissionData.kills);

  WI_DrawPatch(NG_STATSX + 2 * NG_SPACINGX - TIntermissionData.items.width, NG_STATSY, TIntermissionData.items);

  WI_DrawPatch(NG_STATSX + 3 * NG_SPACINGX - TIntermissionData.secret.width, NG_STATSY, TIntermissionData.secret);

  if TIntermissionData.dofrags <> 0 then
    WI_DrawPatch(NG_STATSX + 4 * NG_SPACINGX - TIntermissionData.frags.width, NG_STATSY, TIntermissionData.frags);

  // draw stats
  LY := NG_STATSY + TIntermissionData.kills.height;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if not TGameSession.PlayerInGame[LI] then
      continue;

    LX := NG_STATSX;
    WI_DrawPatch(LX - TIntermissionData.p[LI].width, LY, TIntermissionData.p[LI]);

    if LI = TIntermissionData.me then
      WI_DrawPatch(LX - TIntermissionData.p[LI].width, LY, TIntermissionData.star);

    LX := LX + NG_SPACINGX;
    WI_DrawPercent(LX - LPwidth, LY + 10, TIntermissionData.cnt_kills[LI]);
    LX := LX + NG_SPACINGX;
    WI_DrawPercent(LX - LPwidth, LY + 10, TIntermissionData.cnt_items[LI]);
    LX := LX + NG_SPACINGX;
    WI_DrawPercent(LX - LPwidth, LY + 10, TIntermissionData.cnt_secret[LI]);
    LX := LX + NG_SPACINGX;

    if TIntermissionData.dofrags <> 0 then
      WI_DrawNum(LX, LY + 10, TIntermissionData.cnt_frags[LI], -1);

    LY := LY + WI_SPACINGY;
  end;
end;

//==============================================================================
//
// WI_InitStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitStats;
begin
  TIntermissionData.state := StatCount;
  TIntermissionData.acceleratestage := 0;
  TIntermissionData.sp_state := 1;
  TIntermissionData.cnt_kills[0] := -1;
  TIntermissionData.cnt_items[0] := -1;
  TIntermissionData.cnt_secret[0] := -1;
  TIntermissionData.cnt_time := -1;
  TIntermissionData.cnt_par := -1;
  TIntermissionData.cnt_pause := TICRATE;

  WI_InitAnimatedBack;
end;

//==============================================================================
//
// WI_UpdateStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UpdateStats;
begin
  WI_UpdateAnimatedBack;

  if (TIntermissionData.acceleratestage <> 0) and (TIntermissionData.sp_state <> 10) then
  begin
    TIntermissionData.acceleratestage := 0;
    TIntermissionData.cnt_kills[0] := (TIntermissionData.plrs[TIntermissionData.me].skills * 100) div TIntermissionData.wbs.maxkills;
    TIntermissionData.cnt_items[0] := (TIntermissionData.plrs[TIntermissionData.me].sitems * 100) div TIntermissionData.wbs.maxitems;
    TIntermissionData.cnt_secret[0] := (TIntermissionData.plrs[TIntermissionData.me].ssecret * 100) div TIntermissionData.wbs.maxsecret;
    TIntermissionData.cnt_time := TIntermissionData.plrs[TIntermissionData.me].stime div TICRATE;
    TIntermissionData.cnt_par := TIntermissionData.wbs.partime div TICRATE;
    TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
    TIntermissionData.sp_state := 10;
  end;

  if TIntermissionData.sp_state = 2 then
  begin
    TIntermissionData.cnt_kills[0] := TIntermissionData.cnt_kills[0] + 2;

    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    if TIntermissionData.cnt_kills[0] >= (TIntermissionData.plrs[TIntermissionData.me].skills * 100) div TIntermissionData.wbs.maxkills then
    begin
      TIntermissionData.cnt_kills[0] := (TIntermissionData.plrs[TIntermissionData.me].skills * 100) div TIntermissionData.wbs.maxkills;
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      inc(TIntermissionData.sp_state);
    end;
  end
  else if TIntermissionData.sp_state = 4 then
  begin
    TIntermissionData.cnt_items[0] := TIntermissionData.cnt_items[0] + 2;

    if TIntermissionData.bcnt and 3 <> 0 then
      TSoundRoutines.S_StartSound(nil, OrD(sfx_pistol));

    if TIntermissionData.cnt_items[0] >= (TIntermissionData.plrs[TIntermissionData.me].sitems * 100) div TIntermissionData.wbs.maxitems then
    begin
      TIntermissionData.cnt_items[0] := (TIntermissionData.plrs[TIntermissionData.me].sitems * 100) div TIntermissionData.wbs.maxitems;
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      inc(TIntermissionData.sp_state);
    end;
  end
  else if TIntermissionData.sp_state = 6 then
  begin
    TIntermissionData.cnt_secret[0] := TIntermissionData.cnt_secret[0] + 2;

    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    if TIntermissionData.cnt_secret[0] >= (TIntermissionData.plrs[TIntermissionData.me].ssecret * 100) div TIntermissionData.wbs.maxsecret then
    begin
      TIntermissionData.cnt_secret[0] := (TIntermissionData.plrs[TIntermissionData.me].ssecret * 100) div TIntermissionData.wbs.maxsecret;
      TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
      inc(TIntermissionData.sp_state);
    end;
  end
  else if TIntermissionData.sp_state = 8 then
  begin
    if TIntermissionData.bcnt and 3 = 0 then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_pistol));

    TIntermissionData.cnt_time := TIntermissionData.cnt_time + 3;

    if TIntermissionData.cnt_time >= TIntermissionData.plrs[TIntermissionData.me].stime div TICRATE then
      TIntermissionData.cnt_time := TIntermissionData.plrs[TIntermissionData.me].stime div TICRATE;

    TIntermissionData.cnt_par := TIntermissionData.cnt_par + 3;

    if TIntermissionData.cnt_par >= TIntermissionData.wbs.partime div TICRATE then
    begin
      TIntermissionData.cnt_par := TIntermissionData.wbs.partime div TICRATE;

      if TIntermissionData.cnt_time >= TIntermissionData.plrs[TIntermissionData.me].stime div TICRATE then
      begin
        TSoundRoutines.S_StartSound(nil, Ord(sfx_barexp));
        inc(TIntermissionData.sp_state);
      end;
    end;
  end
  else if TIntermissionData.sp_state = 10 then
  begin
    if TIntermissionData.acceleratestage <> 0 then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(sfx_sgcock));

      if TGameStatState.gamemode = commercial then
        WI_InitNoState
      else
        WI_InitShowNextLoc;
    end;
  end
  else if TIntermissionData.sp_state and 1 <> 0 then
  begin
    dec(TIntermissionData.cnt_pause);
    if TIntermissionData.cnt_pause = 0 then
    begin
      inc(TIntermissionData.sp_state);
      TIntermissionData.cnt_pause := TICRATE;
    end;
  end;
end;

//==============================================================================
//
// WI_DrawStats
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_DrawStats;
var
  // line height
  LLh: integer;
begin
  LLh := (3 * TIntermissionData.num[0].height) div 2;

  WI_DrawLF;

  WI_DrawPatch(SP_STATSX, SP_STATSY, TIntermissionData.kills);
  WI_DrawPercent(320 - SP_STATSX, SP_STATSY, TIntermissionData.cnt_kills[0]);

  WI_DrawPatch(SP_STATSX, SP_STATSY + LLh, TIntermissionData.items);
  WI_DrawPercent(320 - SP_STATSX, SP_STATSY + LLh, TIntermissionData.cnt_items[0]);

  WI_DrawPatch(SP_STATSX, SP_STATSY + 2 * LLh, TIntermissionData.sp_secret);
  WI_DrawPercent(320 - SP_STATSX, SP_STATSY + 2 * LLh, TIntermissionData.cnt_secret[0]);

  WI_DrawPatch(SP_TIMEX, SP_TIMEY, TIntermissionData.time);
  WI_DrawTime(160 - SP_TIMEX, SP_TIMEY, TIntermissionData.cnt_time);

  if TIntermissionData.wbs.epsd < 3 then
  begin
    WI_DrawPatch(160 + SP_TIMEX, SP_TIMEY, TIntermissionData.par);
    WI_DrawTime(320 - SP_TIMEX, SP_TIMEY, TIntermissionData.cnt_par);
  end;
end;

//==============================================================================
//
// WI_checkForAccelerate
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_checkForAccelerate;
var
  LI: integer;
  LPlayer: Pplayer_t;
begin
  // check for button presses to skip delays
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    LPlayer := @TGameSession.Players[LI];

    if TGameSession.PlayerInGame[LI] then
    begin

      if LPlayer.cmd.buttons and BT_ATTACK <> 0 then
      begin
        if not LPlayer.attackdown then
          TIntermissionData.acceleratestage := 1;
        LPlayer.attackdown := true;
      end
      else
        LPlayer.attackdown := false;

      if LPlayer.cmd.buttons and BT_USE <> 0 then
      begin
        if not LPlayer.usedown then
          TIntermissionData.acceleratestage := 1;
        LPlayer.usedown := true;
      end
      else
        LPlayer.usedown := false;
    end;
  end;
end;

//==============================================================================
// WI_Ticker
//
// Updates stuff each tick
//
//==============================================================================
class procedure TIntermissionRoutines.WI_Ticker;
begin
  if Assigned(TIntermissionData.wi_replacementticker) then
  begin
    TIntermissionData.wi_replacementticker();
    exit;
  end;

  // counter for general background animation
  inc(TIntermissionData.bcnt);

  if TIntermissionData.bcnt = 1 then
  begin
    // intermission music
    if TGameStatState.gamemode = commercial then
      TSoundRoutines.S_ChangeMusic(Ord(mus_dm2int), true)
    else
      TSoundRoutines.S_ChangeMusic(Ord(mus_inter), true);
  end;

  TIntermissionLocalRoutines.WI_checkForAccelerate;

  case TIntermissionData.state of
    StatCount:
      begin
        if TGameSession.DeathMatch <> 0 then
          TIntermissionLocalRoutines.WI_UpdateDeathmatchStats
        else if TGameSession.NetGame then
          TIntermissionLocalRoutines.WI_UpdateNetgameStats
        else
          TIntermissionLocalRoutines.WI_UpdateStats;
      end;

    ShowNextLoc:
      begin
        TIntermissionLocalRoutines.WI_UpdateShowNextLoc;
      end;

    NoState:
      begin
        TIntermissionLocalRoutines.WI_UpdateNoState;
      end;
  end;
end;

//==============================================================================
//
// WI_LoadData
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_LoadData;
var
  LI: integer;
  LJ: integer;
  LA: Pwianim_t;
  LName: string;
  LPtc: Ppatch_t;
begin
  if TIntermissionData.wi_loaded then
    exit;

  if TGameStatState.gamemode = commercial then
    TIntermissionData.wibackground := 'INTERPIC'
  else
    TDelphiRoutines.sprintf(TIntermissionData.wibackground, 'WIMAP%d', [TIntermissionData.wbs.epsd]);

  if TGameStatState.gamemode = retail then
    if TIntermissionData.wbs.epsd = 3 then
      TIntermissionData.wibackground := 'INTERPIC';

  LPtc := TWadRoutines.W_CacheLumpName(TIntermissionData.wibackground, PU_STATIC);
  TIntermissionData.wide_inter := LPtc.width;
  TZoneRoutines.Z_ChangeTag(LPtc, PU_CACHE);

  if TGameStatState.gamemode = commercial then
  begin
    TIntermissionData.NUMCMAPS := 32;
    TIntermissionData.lnamessize := TIntermissionData.NUMCMAPS; // JVAL: VERSION 204
    TIntermissionData.lnames :=
      Ppatch_tPArray(
        TZoneRoutines.Z_Malloc(SizeOf(Ppatch_t) * TIntermissionData.NUMCMAPS, PU_STATIC, nil));
    for LI := 0 to TIntermissionData.NUMCMAPS - 1 do
    begin
      LName := 'CWILV' + TDelphiRoutines.IntToStrZfill(2, LI); // JVAL: was sprintf(name, 'CWILV%2.2d', i);
      TIntermissionData.lnames[LI] := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);
    end;
  end
  else
  begin
    TIntermissionData.lnamessize := NUMMAPS; // JVAL: VERSION 204
    TIntermissionData.lnames :=
      Ppatch_tPArray(
        TZoneRoutines.Z_Malloc(SizeOf(Ppatch_t) * NUMMAPS, PU_STATIC, nil));
    for LI := 0 to NUMMAPS - 1 do
    begin
      TDelphiRoutines.sprintf(LName, 'WILV%d%d', [TIntermissionData.wbs.epsd, LI]);
      TIntermissionData.lnames[LI] := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);
    end;

    // you are here
    TIntermissionData.yah[0] := TWadRoutines.W_CacheLumpName('WIURH0', PU_STATIC);

    // you are here (alt.)
    TIntermissionData.yah[1] := TWadRoutines.W_CacheLumpName('WIURH1', PU_STATIC);

    // splat
    TIntermissionData.splat := TWadRoutines.W_CacheLumpName('WISPLAT', PU_STATIC);

    if TIntermissionData.wbs.epsd < 3 then
    begin
      for LJ := 0 to NUMANIMS[TIntermissionData.wbs.epsd] - 1 do
      begin
        LA := @TIntermissionData.anims[TIntermissionData.wbs.epsd, LJ];
        for LI := 0 to LA.nanims - 1 do
        begin
          // MONDO HACK!
          if (TIntermissionData.wbs.epsd <> 1) or (LJ <> 8) then
          begin
            // animations
            TDelphiRoutines.sprintf(LName, 'WIA%d%.2d%.2d', [TIntermissionData.wbs.epsd, LJ, LI]); // JVAL ????
            LA.p[LI] := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);
          end
          else
          begin
          // HACK ALERT!
            LA.p[LI] := TIntermissionData.anims[1, 4].p[LI];
          end;
        end;
      end;
    end;
  end;

  // More hacks on minus sign.
  if TGameDefState.oldsharewareversion or TGameDefState.oldversion then
    TIntermissionData.wiminus := TWadRoutines.W_CacheLumpName('STCFN046', PU_STATIC)
  else
    TIntermissionData.wiminus := TWadRoutines.W_CacheLumpName('WIMINUS', PU_STATIC);

  for LI := 0 to 9 do
  begin
    // numbers 0-9
    TDelphiRoutines.sprintf(LName, 'WINUM%d', [LI]);
    TIntermissionData.num[LI] := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);
  end;

  // percent sign
  TIntermissionData.percent := TWadRoutines.W_CacheLumpName('WIPCNT', PU_STATIC);

  // "finished"
  TIntermissionData.finished := TWadRoutines.W_CacheLumpName('WIF', PU_STATIC);

  // "entering"
  TIntermissionData.entering := TWadRoutines.W_CacheLumpName('WIENTER', PU_STATIC);

  // "kills"
  TIntermissionData.kills := TWadRoutines.W_CacheLumpName('WIOSTK', PU_STATIC);

  // "scrt"
  TIntermissionData.secret := TWadRoutines.W_CacheLumpName('WIOSTS', PU_STATIC);

  // "secret"
  TIntermissionData.sp_secret := TWadRoutines.W_CacheLumpName('WISCRT2', PU_STATIC);

  // Yuck.
  if TGameStatState.language = french then
  begin
    // "items"
    if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
      TIntermissionData.items := TWadRoutines.W_CacheLumpName('WIOBJ', PU_STATIC)
    else
      TIntermissionData.items := TWadRoutines.W_CacheLumpName('WIOSTI', PU_STATIC);
  end
  else
    TIntermissionData.items := TWadRoutines.W_CacheLumpName('WIOSTI', PU_STATIC);

  // "frgs"
  TIntermissionData.frags := TWadRoutines.W_CacheLumpName('WIFRGS', PU_STATIC);

  // ":"
  TIntermissionData.colon := TWadRoutines.W_CacheLumpName('WICOLON', PU_STATIC);

  // "time"
  TIntermissionData.time := TWadRoutines.W_CacheLumpName('WITIME', PU_STATIC);

  // "sucks"
  TIntermissionData.sucks := TWadRoutines.W_CacheLumpName('WISUCKS', PU_STATIC);

  // "par"
  TIntermissionData.par := TWadRoutines.W_CacheLumpName('WIPAR', PU_STATIC);

  // "killers" (vertical)
  TIntermissionData.killers := TWadRoutines.W_CacheLumpName('WIKILRS', PU_STATIC);

  // "victims" (horiz)
  TIntermissionData.victims := TWadRoutines.W_CacheLumpName('WIVCTMS', PU_STATIC);

  // "total"
  TIntermissionData.total := TWadRoutines.W_CacheLumpName('WIMSTT', PU_STATIC);

  // your face
  TIntermissionData.star := TWadRoutines.W_CacheLumpName('STFST01', PU_STATIC);

  // dead face
  TIntermissionData.bstar := TWadRoutines.W_CacheLumpName('STFDEAD0', PU_STATIC);

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    // "1,2,3,4"
    TDelphiRoutines.sprintf(LName, 'STPB%d', [LI]);
    TIntermissionData.p[LI] := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);

    // "1,2,3,4"
    TDelphiRoutines.sprintf(LName, 'WIBP%d', [LI + 1]);
    TIntermissionData.bp[LI] := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);
  end;

  TIntermissionData.wi_loaded := true;
end;

//==============================================================================
//
// WI_UnloadData
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_UnloadData;
var
  LI: integer;
  LJ: integer;
begin
  TZoneRoutines.Z_ChangeTag(TIntermissionData.wiminus, PU_CACHE);

  for LI := 0 to 9 do
    TZoneRoutines.Z_ChangeTag(TIntermissionData.num[LI], PU_CACHE);

  if TGameStatState.gamemode = commercial then
  begin
    for LI := 0 to TIntermissionData.NUMCMAPS - 1 do
      TZoneRoutines.Z_ChangeTag(TIntermissionData.lnames[LI], PU_CACHE);
  end
  else
  begin
    TZoneRoutines.Z_ChangeTag(TIntermissionData.yah[0], PU_CACHE);
    TZoneRoutines.Z_ChangeTag(TIntermissionData.yah[1], PU_CACHE);

    TZoneRoutines.Z_ChangeTag(TIntermissionData.splat, PU_CACHE);

    for LI := 0 to NUMMAPS - 1 do
      TZoneRoutines.Z_ChangeTag(TIntermissionData.lnames[LI], PU_CACHE);

    if TIntermissionData.wbs.epsd < 3 then
    begin
      for LJ := 0 to NUMANIMS[TIntermissionData.wbs.epsd] - 1 do
      begin
        if (TIntermissionData.wbs.epsd <> 1) or (LJ <> 8) then
          for LI := 0 to TIntermissionData.anims[TIntermissionData.wbs.epsd, LJ].nanims - 1 do
            TZoneRoutines.Z_ChangeTag(TIntermissionData.anims[TIntermissionData.wbs.epsd, LJ].p[LI], PU_CACHE);
      end;
    end;
  end;

  TZoneRoutines.Z_Free(TIntermissionData.lnames);

  TZoneRoutines.Z_ChangeTag(TIntermissionData.percent, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.colon, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.finished, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.entering, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.kills, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.secret, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.sp_secret, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.items, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.frags, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.time, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.sucks, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.par, PU_CACHE);

  TZoneRoutines.Z_ChangeTag(TIntermissionData.victims, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.killers, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.total, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.star, PU_CACHE);
  TZoneRoutines.Z_ChangeTag(TIntermissionData.bstar, PU_CACHE);

  for LI := 0 to MAXPLAYERS - 1 do
    TZoneRoutines.Z_ChangeTag(TIntermissionData.p[LI], PU_CACHE);

  for LI := 0 to MAXPLAYERS - 1 do
    TZoneRoutines.Z_ChangeTag(TIntermissionData.bp[LI], PU_CACHE);

  TIntermissionData.wi_loaded := false;
end;

//==============================================================================
//
// WI_Drawer
//
//==============================================================================
class procedure TIntermissionRoutines.WI_Drawer;
begin
  if Assigned(TIntermissionData.wi_replacementdrawer) then
  begin
    TIntermissionData.wi_replacementdrawer();
    exit;
  end;

  if not TIntermissionData.wi_loaded then
    TIntermissionLocalRoutines.WI_LoadData;

  TIntermissionLocalRoutines.WI_SlamBackground;

  // draw animated background
  TIntermissionLocalRoutines.WI_DrawAnimatedBack;

  case TIntermissionData.state of
    StatCount:
      begin
        if TGameSession.DeathMatch <> 0 then
          TIntermissionLocalRoutines.WI_DrawDeathmatchStats
        else if TGameSession.NetGame then
          TIntermissionLocalRoutines.WI_DrawNetgameStats
        else
          TIntermissionLocalRoutines.WI_DrawStats;
      end;

    ShowNextLoc:
      begin
        TIntermissionLocalRoutines.WI_DrawShowNextLoc;
      end;

    NoState:
      begin
        TIntermissionLocalRoutines.WI_DrawNoState;
      end;
  end;

  if TIntermissionData.wide_inter = 426 then
    TVideoRoutines.V_CopyRect(0, 0, SCN_TMP426, 426, 200, 0, 0, SCN_FG, true)
  else
  begin
    TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
    TVideoRoutines.V_FullScreenStretch;
  end;
end;

//==============================================================================
//
// WI_InitVariables
//
//==============================================================================
class procedure TIntermissionLocalRoutines.WI_InitVariables(AWbstartstruct: Pwbstartstruct_t);
begin
  TIntermissionData.wbs := AWbstartstruct;

  TIntermissionData.acceleratestage := 0;
  TIntermissionData.cnt := 0;
  TIntermissionData.bcnt := 0;
  TIntermissionData.firstrefresh := 1;
  TIntermissionData.me := TIntermissionData.wbs.pnum;
  TIntermissionData.plrs := @TIntermissionData.wbs.plyr;

  if TIntermissionData.wbs.maxkills = 0 then
    TIntermissionData.wbs.maxkills := 1;

  if TIntermissionData.wbs.maxitems = 0 then
    TIntermissionData.wbs.maxitems := 1;

  if TIntermissionData.wbs.maxsecret = 0 then
    TIntermissionData.wbs.maxsecret := 1;

  if TGameStatState.gamemode <> retail then
    if TIntermissionData.wbs.epsd > 2 then
      TIntermissionData.wbs.epsd := TIntermissionData.wbs.epsd - 3;
end;

//==============================================================================
//
// WI_Start
//
//==============================================================================
class procedure TIntermissionRoutines.WI_Start(AWbstartstruct: Pwbstartstruct_t);
begin
  if Assigned(TIntermissionData.wi_replacementstart) then
  begin
    TIntermissionData.wi_replacementstart(AWbstartstruct);
    exit;
  end;

  TIntermissionLocalRoutines.WI_InitVariables(AWbstartstruct);

  if (Assigned(TIntermissionData.wbs.lastmapinfo)) and (TIntermissionData.wbs.lastmapinfo.exitpic <> '') then
    TIntermissionData.exitpic := TIntermissionData.wbs.lastmapinfo.exitpic
  else
    TIntermissionData.exitpic := '';

  if (Assigned(TIntermissionData.wbs.nextmapinfo)) and (TIntermissionData.wbs.nextmapinfo.enterpic <> '') then
    TIntermissionData.enterpic := TIntermissionData.wbs.nextmapinfo.enterpic
  else
    TIntermissionData.enterpic := '';

  TIntermissionLocalRoutines.WI_LoadData;

  if TGameSession.DeathMatch <> 0 then
    TIntermissionLocalRoutines.WI_InitDeathmatchStats
  else if TGameSession.NetGame then
    TIntermissionLocalRoutines.WI_InitNetgameStats
  else
    TIntermissionLocalRoutines.WI_InitStats;
end;

//==============================================================================
//
// WI_ConfigureReplacement
//
//==============================================================================
class procedure TIntermissionRoutines.WI_ConfigureReplacement(const AStart: wi_replacementstart_t;
  const ATicker, ADrawer: wi_replacement_t);
begin
  TIntermissionData.wi_replacementstart := AStart;
  TIntermissionData.wi_replacementticker := ATicker;
  TIntermissionData.wi_replacementdrawer := ADrawer;
end;

initialization
  TIntermissionData.anims[0] := @TIntermissionData.epsd0animinfo;
  TIntermissionData.anims[1] := @TIntermissionData.epsd1animinfo;
  TIntermissionData.anims[2] := @TIntermissionData.epsd2animinfo;
  TIntermissionData.anims[3] := nil;

end.

