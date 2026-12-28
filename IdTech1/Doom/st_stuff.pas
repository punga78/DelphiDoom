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
//  Status bar code.
//  Does the face/direction indicator animatin.
//  Does palette indicators as well (red pain/berserk, bright pickup)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit st_stuff;

{$I Doom32.inc}

interface

uses
  doomdef,
  d_event;

// Size of statusbar.
// Now sensitive for scaling.
const
{$IFDEF RADIX}
  ST_HEIGHT = 41; // the status bar of the craft
{$ELSE}
  ST_HEIGHT = 32;
{$ENDIF}
  ST_WIDTH = 320;
  ST_WIDTH426 = 426;
  ST_Y = 200 - ST_HEIGHT;

type
  stdrawoptions_t = (stdo_no, stdo_small, stdo_full);

type
  st_replacement_t = procedure;

// States for status bar code.
type
  st_stateenum_t = (
    st_automapstate,
    st_firstpersonstate
  );

// States for the chat code.
  st_chatstateenum_t = (
    StartChatState,
    WaitDestState,
    GetChatState
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusBarRoutines = class sealed
  public
    class var
      // lump number for PLAYPAL
      lu_palette: integer;
      st_drawoptions: stdrawoptions_t;
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      st_gamma: integer = -1;
      p_idfaarmor: integer = 200;
      p_idfaarmorclass: integer = 2;
      p_idkfaarmor: integer = 200;
      p_idkfaarmorclass: integer = 2;
  public
    //==============================================================================
    // ST_Responder
    //
    // STATUS BAR
    //
    // Called by main loop.
    //
    //==============================================================================
    /// <summary>
    ///   Status bar input handler: runs the cheat sequences (god mode, weapons, keys, level warp, music and others) on
    ///   the typed characters and returns True when a cheat consumed the event.
    /// </summary>
    class function ST_Responder(AEv: Pevent_t): boolean; static;

    //==============================================================================
    // ST_Ticker
    //
    // Called by main loop.
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic status bar update: advances the clock, refreshes the random number used by the face and updates the
    ///   widgets and the palette effects (damage, bonus, radiation suit).
    /// </summary>
    class procedure ST_Ticker; static;

    //==============================================================================
    // ST_Drawer
    //
    // Called by main loop.
    //
    //==============================================================================
    /// <summary>
    ///   Draws the status bar with the given option (full, small or none), refreshing the whole bar when requested and
    ///   handling the automap-only mode.
    /// </summary>
    class procedure ST_Drawer(ADopt: stdrawoptions_t; ARefresh: boolean); static;

    //==============================================================================
    // ST_Start
    //
    // Called when the console player is spawned on each level.
    //
    //==============================================================================
    /// <summary>
    ///   Starts the status bar for a new level: stops any previous instance and reinitialises the data and the widgets
    ///   (unless a replacement drawer is installed).
    /// </summary>
    class procedure ST_Start; static;

    //==============================================================================
    // ST_Init
    //
    // Called by startup code.
    //
    //==============================================================================
    /// <summary>
    ///   Initialises the status bar at startup: resets the counters and loads the cheat sequences and the graphics.
    /// </summary>
    class procedure ST_Init; static;

    //==============================================================================
    // ST_ConfigureReplacement
    //
    // A game on the engine of Doom that has its own display (Radix: the cockpit of
    // the craft) gives the procedure that draws it: the pictures and the widgets of
    // the status bar of Doom are not loaded and ST_OverlayDrawer calls the procedure
    // after the view. Cheats, palette effects and the rest stay. To call before
    // ST_Init; Doom does not call it.
    //
    //==============================================================================
    /// <summary>
    ///   Installs a replacement status bar drawer used by the derived games, which then replaces the standard drawing
    ///   and updating.
    /// </summary>
    class procedure ST_ConfigureReplacement(const ADrawer: st_replacement_t); static;
    /// <summary>
    ///   True when a game has given its own display (ST_ConfigureReplacement): it is drawn over the view at every
    ///   frame, also where the status bar of Doom is not
    /// </summary>
    class function ST_HasReplacement: boolean; static;

    //==============================================================================
    // ST_OverlayDrawer
    //
    // Called by the main loop after the view of a level has been drawn.
    //
    //==============================================================================
    /// <summary>Draws the overlay status bar by calling the installed replacement drawer when there is one.</summary>
    class procedure ST_OverlayDrawer; static;
  public
    class var
      // read by v_video in a line that Strife compiles too: Strife has the same class and name (issue #281)
      st_palette: integer;
  end;

implementation

uses
  d_delphi,
  d_net,
  m_menu,
  tables,
  c_cmds,
  d_items,
  z_zone,
  w_wad,
  info,
  info_h,
  g_game,
  st_lib,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_setup,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_umapinfo,
  d_player,
  r_defs,
  r_main,
  r_draw,
  am_map,
  m_cheat,
  m_rnd,
  m_fixed,
  s_sound,
// Needs access to LFB.
  v_data,
  v_video,
// State.
  doomstat,
// Data.
  d_englsh,
  sounddata,
// for mapnames
  hu_stuff;

//
// STATUS BAR DATA
//

const
// Palette indices.
// For damage/bonus red-/gold-shifts
  STARTREDPALS = 1;
  STARTBONUSPALS = 9;
  NUMREDPALS = 8;
  NUMBONUSPALS = 4;
// Radiation suit, green shift.
  RADIATIONPAL = 13;

// N/256*100% probability
//  that the normal face state will change
  ST_FACEPROBABILITY = 96;

// For Responder
  ST_TOGGLECHAT = KEY_ENTER;

// Location of status bar
  ST_X = 0;
  ST_X2 = 104;

  ST_FX = 143;
  ST_FY = ST_Y + 1; // JVAL was 169;

// Number of status faces.
  ST_NUMPAINFACES = 5;
  ST_NUMSTRAIGHTFACES = 3;
  ST_NUMTURNFACES = 2;
  ST_NUMSPECIALFACES = 3;

  ST_FACESTRIDE = ST_NUMSTRAIGHTFACES + ST_NUMTURNFACES + ST_NUMSPECIALFACES;

  ST_NUMEXTRAFACES = 2;

  ST_NUMFACES = ST_FACESTRIDE * ST_NUMPAINFACES + ST_NUMEXTRAFACES;

  ST_TURNOFFSET = ST_NUMSTRAIGHTFACES;
  ST_OUCHOFFSET = ST_TURNOFFSET + ST_NUMTURNFACES;
  ST_EVILGRINOFFSET = ST_OUCHOFFSET + 1;
  ST_RAMPAGEOFFSET = ST_EVILGRINOFFSET + 1;
  ST_GODFACE = ST_NUMPAINFACES * ST_FACESTRIDE;
  ST_DEADFACE = ST_GODFACE + 1;

  ST_FACESX = 143;
  ST_FACESY = ST_Y; // JVAL was 168;

  ST_EVILGRINCOUNT = 2 * TICRATE;
  ST_STRAIGHTFACECOUNT = TICRATE div 2;
  ST_TURNCOUNT = 1 * TICRATE;
  ST_OUCHCOUNT = 1 * TICRATE;
  ST_RAMPAGEDELAY = 2 * TICRATE;

  ST_MUCHPAIN = 20;

// Location and size of statistics,
//  justified according to widget type.
// Problem is, within which space? STbar? Screen?
// Note: this could be read in by a lump.
//       Problem is, is the stuff rendered
//       into a buffer,
//       or into the frame buffer?

// AMMO number pos.
  ST_AMMOWIDTH = 3;
  ST_AMMOX = 44;
  ST_AMMOY = ST_Y + 3; // JVAL was 171;

// HEALTH number pos.
  ST_HEALTHWIDTH = 3;
  ST_HEALTHX = 90;
  ST_HEALTHY = ST_Y + 3; // JVAL was 171;

// Weapon pos.
  ST_ARMSX = 111;
  ST_ARMSY = ST_Y + 4; // JVAL was 172;
  ST_ARMSBGX = 104;
  ST_ARMSBGY = ST_Y; // JVAL was 168;
  ST_ARMSXSPACE = 12;
  ST_ARMSYSPACE = 10;

// Frags pos.
  ST_FRAGSX = 138;
  ST_FRAGSY = ST_Y + 3; // JVAL was 171;
  ST_FRAGSWIDTH = 2;

// ARMOR number pos.
  ST_ARMORWIDTH = 3;
  ST_ARMORX = 221;
  ST_ARMORY = ST_Y + 3; // JVAL was 171;

// Key icon positions.
  ST_KEY0WIDTH = 8;
  ST_KEY0HEIGHT = 5;
  ST_KEY0X = 239;
  ST_KEY0Y = ST_Y + 3; // JVAL was 171;
  ST_KEY1WIDTH = ST_KEY0WIDTH;
  ST_KEY1X = 239;
  ST_KEY1Y = ST_Y + 13; // JVAL was 181;
  ST_KEY2WIDTH = ST_KEY0WIDTH;
  ST_KEY2X = 239;
  ST_KEY2Y = ST_Y + 23; // JVAL was 191;

// Ammunition counter.
  ST_AMMO0WIDTH = 3;
  ST_AMMO0HEIGHT = 6;
  ST_AMMO0X = 288;
  ST_AMMO0Y = ST_Y + 5; // JVAL was 173;
  ST_AMMO1WIDTH = ST_AMMO0WIDTH;
  ST_AMMO1X = 288;
  ST_AMMO1Y = ST_Y + 11; // JVAL was 179;
  ST_AMMO2WIDTH = ST_AMMO0WIDTH;
  ST_AMMO2X = 288;
  ST_AMMO2Y = ST_Y + 23; // JVAL was 191;
  ST_AMMO3WIDTH = ST_AMMO0WIDTH;
  ST_AMMO3X = 288;
  ST_AMMO3Y = ST_Y + 17; // JVAL was 185;

// Indicate maximum ammunition.
// Only needed because backpack exists.
  ST_MAXAMMO0WIDTH = 3;
  ST_MAXAMMO0HEIGHT = 5;
  ST_MAXAMMO0X = 314;
  ST_MAXAMMO0Y = ST_Y + 5; // JVAL was 173;
  ST_MAXAMMO1WIDTH = ST_MAXAMMO0WIDTH;
  ST_MAXAMMO1X = 314;
  ST_MAXAMMO1Y = ST_Y + 11; // JVAL was 179;
  ST_MAXAMMO2WIDTH = ST_MAXAMMO0WIDTH;
  ST_MAXAMMO2X = 314;
  ST_MAXAMMO2Y = ST_Y + 23; // JVAL was 191;
  ST_MAXAMMO3WIDTH = ST_MAXAMMO0WIDTH;
  ST_MAXAMMO3X = 314;
  ST_MAXAMMO3Y = ST_Y + 17; // JVAL was 185;

// pistol
  ST_WEAPON0X = 110;
  ST_WEAPON0Y = ST_Y + 4; // JVAL was 172;

// shotgun
  ST_WEAPON1X = 122;
  ST_WEAPON1Y = ST_Y + 4; // JVAL was 172;

// chain gun
  ST_WEAPON2X = 134;
  ST_WEAPON2Y = ST_Y + 4; // JVAL was 172;

// missile launcher
  ST_WEAPON3X = 110;
  ST_WEAPON3Y = ST_Y + 13; // JVAL was 181;

// plasma gun
  ST_WEAPON4X = 122;
  ST_WEAPON4Y = ST_Y + 13; // JVAL was 181;

 // bfg
  ST_WEAPON5X = 134;
  ST_WEAPON5Y = ST_Y + 13; // JVAL was 181;

// WPNS title
  ST_WPNSX = 109;
  ST_WPNSY = ST_Y + 23; // JVAL was 191;

 // DETH title
  ST_DETHX = 109;
  ST_DETHY = ST_Y + 23; // JVAL was 191;

//Incoming messages window location
//UNUSED
//   ST_MSGTEXTX     (viewwindowx)
//   ST_MSGTEXTY     (viewwindowy+viewheight-18)
  ST_MSGTEXTX = 0;
  ST_MSGTEXTY = 0;
// Dimensions given in characters.
  ST_MSGWIDTH = 52;
// Or shall I say, in lines?
  ST_MSGHEIGHT = 1;

  ST_OUTTEXTX = 0;
  ST_OUTTEXTY = 6;

// Width, in characters again.
  ST_OUTWIDTH = 52;
 // Height, in lines.
  ST_OUTHEIGHT = 1;

  ST_MAPTITLEY = 0;
  ST_MAPHEIGHT = 1;

// Minimum (small display constants)
// Location of medikit
  ST_MX = 8;
  ST_MY = 29;
// Location of health percentage
  ST_MHEALTHX = 60;
  ST_MHEALTHY = ST_Y + 14;
// Location of ammo number
  ST_MAMMOX = 298;
  ST_MAMMOY = ST_Y + 14;
  ST_MAMMOWIDTH = 3;
// Location of ammo patch
  ST_MWX = 308;
  ST_MWY = 29;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TStatusBarData = class sealed
  public
    class var
      // the display of a game that does not have the status bar of Doom (ST_ConfigureReplacement)
      st_replacement: st_replacement_t;
      // main player in game
      plyr: Pplayer_t;
      // ST_Start() has just been called
      st_firsttime: boolean;
      // used for timing
      st_clock: Cardinal;
      // used for making messages go away
      st_msgcounter: integer;
      // used when in chat
      st_chatstate: st_chatstateenum_t;
      // whether in automap or first-person
      st_gamestate: st_stateenum_t;
      // whether status bar chat is active
      st_chat: boolean;
      // value of st_chat before message popped up
      st_oldchat: boolean;
      // whether chat window has the cursor on
      st_cursoron: boolean;
      // main bar left
      sbar: Ppatch_t;
      // main bar right (for old shareware 0.99 version)
      sbar2: Ppatch_t;
      // medikit
      smedikit: integer;
      // Weapons ammo for small display
      sammo: array[0..3] of integer;
      // tall % sign
      tallpercent: Ppatch_t;
      // face background
      faceback: Ppatch_t;
      // main bar right
      armsbg: Ppatch_t;
      // ready-weapon widget
      w_ready: st_number_t;
      // in deathmatch only, summary of frags stats
      w_frags: st_number_t;
      // health widgets
      w_health: st_percent_t;
      w_health2: st_percent_t;
      // arms background
      w_armsbg: st_binicon_t;
      // weapon ownership widgets
      w_arms: array[0..5] of st_multicon_t;
      // face status widget
      w_faces: st_multicon_t;
      // keycard widgets
      w_keyboxes: array[0..2] of st_multicon_t;
      // armor widget
      w_armor: st_percent_t;
      // ammo widgets
      w_ammo: array[0..3] of st_number_t;
      w_ammo2: array[0..3] of st_number_t;
      // max ammo widgets
      w_maxammo: array[0..3] of st_number_t;
      // used to use appopriately pained face
      st_oldhealth: integer;
      // used for evil grin
      oldweaponsowned: array[0..Ord(NUMWEAPONS) - 1] of integer;
      // count until face changes
      st_facecount: integer;
      // a random number per tick
      st_randomnumber: integer;
      lastcalc: integer;
      oldhealth: integer;
      lastattackdown: integer;
      priority: integer;
      st_stopped: boolean;

      // !deathmatch && st_statusbaron
      st_armson: boolean;

      // !deathmatch
      st_fragson: boolean;

      // 0-9, tall numbers
      tallnum: array[0..9] of Ppatch_t;

      // 0-9, short, yellow (,different!) numbers
      shortnum: array[0..9] of Ppatch_t;

      // 3 key-cards, 3 skulls
      keys: array[0..Ord(NUMCARDS) - 1] of Ppatch_t;

      // face status patches
      faces: array[0..ST_NUMFACES - 1] of Ppatch_t;

      // weapon ownership patches
      arms: array[0..5, 0..1] of Ppatch_t;

      // number of frags so far in deathmatch
      st_fragscount: integer;

      // current face index, used by w_faces
      st_faceindex: integer;

      // holds key-type for each key box on bar
      keyboxes: array[0..2] of integer;

      // Now what?
      cheat_mus: cheatseq_t;
      cheat_god: cheatseq_t;
      cheat_ammo: cheatseq_t;
      cheat_ammonokey: cheatseq_t;
      cheat_keys: cheatseq_t;
      cheat_noclip: cheatseq_t;
      cheat_commercial_noclip: cheatseq_t;

      cheat_powerup: array[0..6] of cheatseq_t;

      cheat_choppers: cheatseq_t;
      cheat_clev: cheatseq_t;
      cheat_mypos: cheatseq_t;

      // whether left-side main status bar is active
      st_statusbaron: boolean;

      // !deathmatch
      st_notdeathmatch: boolean;
  end;

const
// Massive bunches of cheat shit
//  to keep it from being easy to figure them out.
// Yeah, right...
  cheat_mus_seq: array[0..8] of AnsiChar = (
    Chr($b2), Chr($26), Chr($b6), Chr($ae), Chr($ea),
    Chr($1),  Chr($0),  Chr($0),  Chr($ff)
  ); // idmus

  cheat_choppers_seq: array[0..10] of AnsiChar = (
    Chr($b2), Chr($26), Chr($e2), Chr($32), Chr($f6),
    Chr($2a), Chr($2a), Chr($a6), Chr($6a), Chr($ea),
    Chr($ff) // id...
  );

  cheat_god_seq: array[0..5] of AnsiChar = (
    Chr($b2), Chr($26), Chr($26), Chr($aa), Chr($26),
    Chr($ff)  // iddqd
  );

  cheat_ammo_seq: array[0..5] of AnsiChar = (
    Chr($b2), Chr($26), Chr($f2), Chr($66), Chr($a2),
    Chr($ff)  // idkfa
  );

  cheat_ammonokey_seq: array[0..4] of AnsiChar = (
    Chr($b2), Chr($26), Chr($66), Chr($a2), Chr($ff) // idfa
  );

// Smashing Pumpkins Into Samml Piles Of Putried Debris.
  cheat_noclip_seq: array[0..10] of AnsiChar = (
    Chr($b2), Chr($26), Chr($ea), Chr($2a), Chr($b2), // idspispopd
    Chr($ea), Chr($2a), Chr($f6), Chr($2a), Chr($26),
    Chr($ff)
  );

//
  cheat_commercial_noclip_seq: array[0..6] of AnsiChar = (
    Chr($b2), Chr($26), Chr($e2), Chr($36), Chr($b2),
    Chr($2a), Chr($ff)  // idclip
  );

  cheat_powerup_seq0: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($6e), Chr($ff)  // beholdv
  );

  cheat_powerup_seq1: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($ea), Chr($ff)  // beholds
  );

  cheat_powerup_seq2: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($b2), Chr($ff)  // beholdi
  );

  cheat_powerup_seq3: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($6a), Chr($ff)  // beholdr
  );

  cheat_powerup_seq4: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($a2), Chr($ff)  // beholda
  );

  cheat_powerup_seq5: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($36), Chr($ff)  // beholdl
  );

  cheat_powerup_seq6: array[0..8] of AnsiChar = (
    Chr($b2), Chr($26), Chr($62), Chr($a6), Chr($32),
    Chr($f6), Chr($36), Chr($26), Chr($ff)  // behold
  );

  cheat_clev_seq: array[0..9] of AnsiChar = (
    Chr($b2), Chr($26), Chr($e2), Chr($36), Chr($a6),
    Chr($6e), Chr($1),  Chr($0),  Chr($0),  Chr($ff)  // idclev
  );

// my position cheat
  cheat_mypos_seq: array[0..7] of AnsiChar = (
    Chr($b2), Chr($26), Chr($b6), Chr($ba), Chr($2a),
    Chr($f6), Chr($ea), Chr($ff) // idmypos
  );

// JVAL: Give All Keys cheat
  cheat_idkeys_seq: array[0..6] of AnsiChar = (
    Chr($b2), Chr($26), Chr($f2), Chr($a6), Chr($ba),
    Chr($ea), Chr($ff) // idkeys
  );

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusBarLocalRoutines = class sealed
  public
    class function ST_CmdCheckPlayerStatus: boolean; static;
    class procedure ST_CmdGod; static;
    class procedure ST_CmdMassacre; static;
    class procedure ST_CmdLowGravity; static;
    class procedure ST_CmdIDFA; static;
    class procedure ST_CmdIDKFA; static;
    class procedure ST_CmdIDKEYS; static;
    class procedure ST_CmdIDDT; static;
    class procedure ST_CmdIDNoClip; static;
    class procedure ST_CmdIDMyPos; static;
    class procedure ST_RefreshBackground; static;
    class procedure ST_FinishRefresh; static;
    class function ST_calcPainOffset: integer; static;
    class procedure ST_UpdateFaceWidget; static;
    class procedure ST_UpdateWidgets; static;
    class procedure ST_DoPaletteStuff; static;
    class procedure ST_DrawWidgets(ARefresh: boolean); static;
    class procedure ST_Refresh(ARefresh: boolean); static;
    class procedure ST_RefreshBackgroundSmall; static;
    class procedure ST_DrawWidgetsSmall; static;
    class procedure ST_FinishRefreshSmall; static;
    class procedure ST_RefreshSmall; static;
    class procedure ST_DoRefresh; static;
    class procedure ST_DiffDraw; static;
    class procedure ST_LoadGraphics; static;
    class procedure ST_LoadData; static;
    class procedure ST_InitData; static;
    class procedure ST_CreateWidgets; static;
    class procedure ST_Stop; static;
  end;

//==============================================================================
// ST_CmdCheckPlayerStatus
//
// Commands
//
//==============================================================================
class function TStatusBarLocalRoutines.ST_CmdCheckPlayerStatus: boolean;
begin
  if (not Assigned(TStatusBarData.plyr)) or (not Assigned(TStatusBarData.plyr.mo)) or (TGameSession.GameState <> GS_LEVEL) or TGameSession.DemoPlayback or TGameSession.NetGame then
  begin
    TConsolePrinter.Printf('You can''t specify the command at this time.'#13#10);
    result := false;
  end
  else
    result := true;
end;

//==============================================================================
//
// ST_CmdGod
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdGod;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  if TStatusBarData.plyr.playerstate <> PST_DEAD then
  begin
    TStatusBarData.plyr.cheats := TStatusBarData.plyr.cheats xor CF_GODMODE;
    if TStatusBarData.plyr.cheats and CF_GODMODE <> 0 then
    begin
      if Assigned(TStatusBarData.plyr.mo) then
        TStatusBarData.plyr.mo.health := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;

      TStatusBarData.plyr.health := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;
      TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_DQDON);
    end
    else
      TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_DQDOFF);
  end
  else
  begin
    TConsoleCommandRoutines.C_ExecuteCmd('closeconsole');
    TStatusBarData.plyr.playerstate := PST_REBORN;
  end;
end;

//==============================================================================
//
// ST_CmdMassacre
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdMassacre;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  if (TGameSession.GameState = GS_LEVEL) and (Assigned(TStatusBarData.plyr.mo)) then
  begin
    TDoomMonsterActions.P_Massacre;
    TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_MASSACRE);
  end;
end;

//==============================================================================
//
// ST_CmdLowGravity
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdLowGravity;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.plyr.cheats := TStatusBarData.plyr.cheats xor CF_LOWGRAVITY;
  if TStatusBarData.plyr.cheats and CF_LOWGRAVITY <> 0 then
    TStatusBarData.plyr._message := TDoomTexts.STSTR_LGON
  else
    TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_LGOFF);
end;

//==============================================================================
//
// ST_CmdIDFA
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDFA;
var
  LI: integer;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.plyr.armorpoints := TStatusBarRoutines.p_idfaarmor;
  TStatusBarData.plyr.armortype := TStatusBarRoutines.p_idfaarmorclass;

  if TGameStatState.gamemode = shareware then
  begin
    for LI := 0 to Ord(wp_missile) do
      TStatusBarData.plyr.weaponowned[LI] := 1;

    for LI := 0 to Ord(NUMAMMO) - 1 do
      if LI <> Ord(am_cell) then
        TStatusBarData.plyr.ammo[LI] := TStatusBarData.plyr.maxammo[LI];
  end
  else
  begin
    for LI := 0 to Ord(NUMWEAPONS) - 1 do
      TStatusBarData.plyr.weaponowned[LI] := 1;

    for LI := 0 to Ord(NUMAMMO) - 1 do
      TStatusBarData.plyr.ammo[LI] := TStatusBarData.plyr.maxammo[LI];
  end;

  TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_FAADDED);
end;

//==============================================================================
//
// ST_CmdIDKFA
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDKFA;
var
  LI: integer;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.plyr.armorpoints := TStatusBarRoutines.p_idkfaarmor;
  TStatusBarData.plyr.armortype := TStatusBarRoutines.p_idkfaarmorclass;

  if TGameStatState.gamemode = shareware then
  begin
    for LI := 0 to Ord(wp_missile) - 1 do
      TStatusBarData.plyr.weaponowned[LI] := 1;

    for LI := 0 to Ord(NUMAMMO) - 1 do
      if LI <> Ord(am_cell) then
        TStatusBarData.plyr.ammo[LI] := TStatusBarData.plyr.maxammo[LI];
  end
  else
  begin
    for LI := 0 to Ord(NUMWEAPONS) - 1 do
      TStatusBarData.plyr.weaponowned[LI] := 1;

    for LI := 0 to Ord(NUMAMMO) - 1 do
      TStatusBarData.plyr.ammo[LI] := TStatusBarData.plyr.maxammo[LI];
  end;

  for LI := 0 to Ord(NUMCARDS) - 1 do
    TStatusBarData.plyr.cards[LI] := true;

  TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_KFAADDED);
end;

//==============================================================================
//
// ST_CmdIDKEYS
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDKEYS;
var
  LI: integer;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  for LI := 0 to Ord(NUMCARDS) - 1 do
    TStatusBarData.plyr.cards[LI] := true;

  TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_KEYSADDED);
end;

//==============================================================================
//
// ST_CmdIDDT
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDDT;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  TAutomapRoutines.am_cheating := (TAutomapRoutines.am_cheating + 1) mod 3;
end;

//==============================================================================
//
// ST_CmdIDNoClip
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDNoClip;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.plyr.cheats := TStatusBarData.plyr.cheats xor CF_NOCLIP;

  if TStatusBarData.plyr.cheats and CF_NOCLIP <> 0 then
    TStatusBarData.plyr._message := TDoomTexts.STSTR_NCON
  else
    TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_NCOFF);
end;

//==============================================================================
//
// ST_CmdIDMyPos
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDMyPos;
var
  LBuf: string;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  TTextFormatter.Sprintf(LBuf, 'ang = %d, (x, y, z) = (%d, %d, %d)', [
          TStatusBarData.plyr.mo.angle div $B60B60,
          TStatusBarData.plyr.mo.x div FRACUNIT,
          TStatusBarData.plyr.mo.y div FRACUNIT,
          TStatusBarData.plyr.mo.z div FRACUNIT]);
  TStatusBarData.plyr._message := ShortString(LBuf);
end;

//==============================================================================
// ST_RefreshBackground
//
// STATUS BAR CODE
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_RefreshBackground;
begin
  if TStatusBarData.st_statusbaron then
  begin
    if TStatusLibRoutines.wide_stbar = 426 then
      TVideoRoutines.V_DrawPatch(ST_X, 0, SCN_ST426, TStatusBarData.sbar, false)
    else
    begin
      TVideoRoutines.V_DrawPatch(ST_X, 0, SCN_ST, TStatusBarData.sbar, false);
      if TGameDefState.oldsharewareversion then
        TVideoRoutines.V_DrawPatch(ST_X2, 0, SCN_ST, TStatusBarData.sbar2, false);
    end;
    if TGameSession.NetGame then
      TStatusLibRoutines.ST_DrawPatch(ST_FX, 0, TStatusBarData.faceback);
  end;
end;

//==============================================================================
//
// ST_FinishRefresh
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_FinishRefresh;
begin
  if TStatusLibRoutines.wide_stbar = 426 then
    TVideoRoutines.V_CopyRect(ST_X, 0, SCN_ST426, ST_WIDTH426, ST_HEIGHT, ST_X, ST_Y, SCN_FG, true)
  else
    TVideoRoutines.V_CopyRect(ST_X, 0, SCN_ST, ST_WIDTH, ST_HEIGHT, ST_X, ST_Y, SCN_FG, true);
end;

//==============================================================================
// ST_Responder
//
// Respond to keyboard input events,
//  intercept cheats.
//
//==============================================================================
class function TStatusBarRoutines.ST_Responder(AEv: Pevent_t): boolean;
var
  LI: integer;
  LBuf: string;
  LMusnum: integer;
  LEpsd: integer;
  LMap: integer;
  LAteit: boolean; // JVAL Cheats ate the event
  LEntry: Pmapentry_t;

  function check_cheat(ACht: Pcheatseq_t; AKey: char): boolean;
  var
    LCht_ret: cheatstatus_t;
  begin
    LCht_ret := TEngineCheatRoutines.cht_CheckCheat(ACht, AKey);
    result := LCht_ret = cht_acquired;
    if not LAteit then
      LAteit := (LCht_ret in [cht_pending, cht_acquired])
  end;

begin
  result := false;
  LAteit := false;
  // Filter automap on/off.
  if (AEv._type = ev_keyup) and
     ((AEv.data1 and $ffff0000) = AM_MSGHEADER) then
  begin
    case AEv.data1 of
      AM_MSGENTERED:
        begin
          TStatusBarData.st_gamestate := st_automapstate;
          TStatusBarData.st_firsttime := true;
        end;

      AM_MSGEXITED:
        begin
          //  fprintf(stderr, "AM exited\n");
          TStatusBarData.st_gamestate := st_firstpersonstate;
        end;
    end;
  end
  // if a user keypress...
  else if AEv._type = ev_keydown then
  begin
    if not Assigned(TStatusBarData.plyr) then
    begin
      result := false;
      exit;
    end;

    if not Assigned(TStatusBarData.plyr.mo) then
    begin
      result := false;
      exit;
    end;

    if not TGameSession.NetGame then
    begin
      // b. - enabled for more debug fun.
      // if (gameskill != sk_nightmare) {

      // 'dqd' cheat for toggleable god mode
      if check_cheat(@TStatusBarData.cheat_god, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdGod;
      end
      // 'fa' cheat for killer fucking arsenal
      else if check_cheat(@TStatusBarData.cheat_ammonokey, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDFA;
      end
      // JVAL: 'keys' cheat
      else if check_cheat(@TStatusBarData.cheat_keys, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDKEYS;
      end
      // 'kfa' cheat for key full ammo
      else if check_cheat(@TStatusBarData.cheat_ammo, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDKFA;
      end
      else if check_cheat(@TAutomapRoutines.cheat_amap, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDDT;
      end
      // 'mus' cheat for changing music
      else if check_cheat(@TStatusBarData.cheat_mus, Chr(AEv.data1)) then
      begin
        TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_MUS);
        TEngineCheatRoutines.cht_GetParam(@TStatusBarData.cheat_mus, LBuf);

        if TGameStatState.gamemode = commercial then
        begin
          LMusnum := Ord(mus_runnin) + (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0') - 1;

          if (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0') > 35 then
            TStatusBarData.plyr._message := TDoomTexts.STSTR_NOMUS
          else
            TSoundRoutines.S_ChangeMusic(LMusnum, true);
        end
        else
        begin
          LMusnum := Ord(mus_e1m1) + (Ord(LBuf[1]) - Ord('1')) * 9 + Ord(LBuf[2]) - Ord('1');

          if (LMusnum > 0) and (LBuf[2] <> '0') and
             ( ((LMusnum < 28) and (TGameStatState.gamemode <> shareware)) or
               ((LMusnum < 10) and (TGameStatState.gamemode = shareware))) then
            TSoundRoutines.S_ChangeMusic(LMusnum, true)
          else
            TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_NOMUS);
        end;
      end
      // Simplified, accepting both "noclip" and "idspispopd".
      // no clipping mode cheat
      else if check_cheat(@TStatusBarData.cheat_noclip, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_commercial_noclip, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDNoClip;
      end;
      // 'behold?' power-up cheats
      for LI := 0 to 5 do
      begin
        if check_cheat(@TStatusBarData.cheat_powerup[LI], Chr(AEv.data1)) then
        begin
          if TStatusBarData.plyr.powers[LI] = 0 then
            TInterRoutines.P_GivePower(TStatusBarData.plyr, LI)
          else if LI <> Ord(pw_strength) then
            TStatusBarData.plyr.powers[LI] := 1
          else
            TStatusBarData.plyr.powers[LI] := 0;

          TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_BEHOLDX);
        end;
      end;

      // 'behold' power-up menu
      if check_cheat(@TStatusBarData.cheat_powerup[6], Chr(AEv.data1)) then
      begin
        TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_BEHOLD);
      end
      // 'choppers' invulnerability & chainsaw
      else if check_cheat(@TStatusBarData.cheat_choppers, Chr(AEv.data1)) then
      begin
        TStatusBarData.plyr.weaponowned[Ord(wp_chainsaw)] := 1;
        TStatusBarData.plyr.powers[Ord(pw_invulnerability)] := INVULNTICS;
        TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_CHOPPERS);
      end
      // 'mypos' for player position
      else if check_cheat(@TStatusBarData.cheat_mypos, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDMyPos;
      end;
    end;

    // 'clev' change-level cheat
    if check_cheat(@TStatusBarData.cheat_clev, Chr(AEv.data1)) then
    begin
      TEngineCheatRoutines.cht_GetParam(@TStatusBarData.cheat_clev, LBuf);
      TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_WLEV);

      if TGameStatState.gamemode = commercial then
      begin
        LEpsd := 0;
        if (LBuf[1] = '0') and (LBuf[2] = '0') then
          LMap := TGameSession.GameMap
        else
          LMap := (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0');
      end
      else
      begin
        if (LBuf[1] = '0') and (LBuf[2] = '0') then
        begin
          LEpsd := TGameSession.GameEpisode;
          LMap := TGameSession.GameMap;
        end
        else
        begin
          LEpsd := Ord(LBuf[1]) - Ord('0');
          LMap := Ord(LBuf[2]) - Ord('0');
        end;
        
        // Catch invalid maps.
        if LEpsd < 1 then
          exit;
      end;

      if LMap < 1 then
        exit;

      // First check if we have a mapinfo entry for the requested level.
      // If this is present the remaining checks should be skipped.
      LEntry := TGameRoutines.G_LookupMapinfo(LEpsd, LMap);
      if Assigned(LEntry) then
        if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LEpsd, LMap)) > -1 then
        begin
          TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_CLEV);
          TGameRoutines.G_DeferedInitNew(TGameSession.GameSkill, LEpsd, LMap);
          result := result or LAteit;
          exit;
        end;

      // Ohmygod - this is not going to work.
      if (TGameStatState.gamemode = retail) and
         ((LEpsd > 4) or (LMap > 9)) then
        exit;

      if (TGameStatState.gamemode = registered) and
         ((LEpsd > 3) or (LMap > 9)) then
        exit;

      if (TGameStatState.gamemode = shareware) and
         ((LEpsd > 1) or (LMap > 9)) then
        exit;

      if (TGameStatState.gamemode = commercial) and
         ((LEpsd > 1) or (LMap > 34)) then
        exit;

      // JVAL: Chex Support
      if TGameStatState.customgame in [cg_chex, cg_chex2] then
      begin
        LEpsd := 1;
        if LMap > 5 then
          LMap := 5;
      end;

      // So be it.
      if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LEpsd, LMap)) > -1 then
      begin
        TStatusBarData.plyr._message := ShortString(TDoomTexts.STSTR_CLEV);
        TGameRoutines.G_DeferedInitNew(TGameSession.GameSkill, LEpsd, LMap);
      end;
    end;
  end;
  result := result or LAteit;
end;

//==============================================================================
//
// ST_calcPainOffset
//
//==============================================================================
class function TStatusBarLocalRoutines.ST_calcPainOffset: integer;
var
  LHealth: integer;
begin
  if TStatusBarData.plyr.health > 100 then
    LHealth := 100
  else
    LHealth := TStatusBarData.plyr.health;

  if LHealth <> TStatusBarData.oldhealth then
  begin
    TStatusBarData.lastcalc := ST_FACESTRIDE * (((100 - LHealth) * ST_NUMPAINFACES) div 101);
    TStatusBarData.oldhealth := LHealth;
  end;
  result := TStatusBarData.lastcalc;
end;

//
// This is a not-very-pretty routine which handles
//  the face states and their timing.
// the precedence of expressions is:
//  dead > evil grin > turned head > straight ahead
//

//==============================================================================
//
// ST_UpdateFaceWidget
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_UpdateFaceWidget;
var
  LI: integer;
  LTo_right: boolean;
  LBadguyangle: angle_t;
  LDiffang: angle_t;
  LDoevilgrin: boolean;
begin
  if TStatusBarData.priority < 10 then
  begin
    // dead
    if TStatusBarData.plyr.health = 0 then
    begin
      TStatusBarData.priority := 9;
      TStatusBarData.st_faceindex := ST_DEADFACE;
      TStatusBarData.st_facecount := 1;
    end;
  end;

  if TStatusBarData.priority < 9 then
  begin
    if TStatusBarData.plyr.bonuscount <> 0 then
    begin
      // picking up bonus
      LDoevilgrin := false;

      for LI := 0 to Ord(NUMWEAPONS) - 1 do
      begin
        if TStatusBarData.oldweaponsowned[LI] <> TStatusBarData.plyr.weaponowned[LI] then
        begin
          LDoevilgrin := true;
          TStatusBarData.oldweaponsowned[LI] := TStatusBarData.plyr.weaponowned[LI];
        end;
      end;
      if LDoevilgrin then
      begin
        // evil grin if just picked up weapon
        TStatusBarData.priority := 8;
        TStatusBarData.st_facecount := ST_EVILGRINCOUNT;
        TStatusBarData.st_faceindex := ST_calcPainOffset + ST_EVILGRINOFFSET;
      end;
    end;
  end;

  if TStatusBarData.priority < 8 then
  begin
    if (TStatusBarData.plyr.damagecount <> 0) and
       (Assigned(TStatusBarData.plyr.attacker)) and
       (TStatusBarData.plyr.attacker <> TStatusBarData.plyr.mo) then
    begin
      // being attacked
      TStatusBarData.priority := 7;

      if ((TGameRoutines.G_PlayingEngineVersion <= VERSION203) and (TStatusBarData.plyr.health - TStatusBarData.st_oldhealth > ST_MUCHPAIN)) or
         ((TGameRoutines.G_PlayingEngineVersion > VERSION203) and (TStatusBarData.st_oldhealth - TStatusBarData.plyr.health > ST_MUCHPAIN)) then
      begin
        if TGameRoutines.G_PlayingEngineVersion > VERSION203 then // JVAL: actually, I must check > VERSION204 :)
          TStatusBarData.priority := 8;
        TStatusBarData.st_facecount := ST_TURNCOUNT;
        TStatusBarData.st_faceindex := ST_calcPainOffset + ST_OUCHOFFSET;
      end
      else
      begin
        LBadguyangle :=
          TRendererMain.R_PointToAngle2(TStatusBarData.plyr.mo.x, TStatusBarData.plyr.mo.y, TStatusBarData.plyr.attacker.x, TStatusBarData.plyr.attacker.y);

        if LBadguyangle > TStatusBarData.plyr.mo.angle then
        begin
          // whether right or left
          LDiffang := LBadguyangle - TStatusBarData.plyr.mo.angle;
          LTo_right := LDiffang > ANG180;
        end
        else
        begin
          // whether left or right
          LDiffang := TStatusBarData.plyr.mo.angle - LBadguyangle;
          LTo_right := LDiffang <= ANG180;
        end; // confusing, aint it?

        TStatusBarData.st_facecount := ST_TURNCOUNT;
        TStatusBarData.st_faceindex := ST_calcPainOffset;

        if LDiffang < ANG45 then
        begin
          // head-on
          TStatusBarData.st_faceindex := TStatusBarData.st_faceindex + ST_RAMPAGEOFFSET;
        end
        else if LTo_right then
        begin
          // turn face right
          TStatusBarData.st_faceindex := TStatusBarData.st_faceindex + ST_TURNOFFSET;
        end
        else
        begin
          // turn face left
          TStatusBarData.st_faceindex := TStatusBarData.st_faceindex + ST_TURNOFFSET + 1;
        end;
      end;
    end;
  end;

  if TStatusBarData.priority < 7 then
  begin
    // getting hurt because of your own damn stupidity
    if TStatusBarData.plyr.damagecount <> 0 then
    begin
      if TStatusBarData.plyr.health - TStatusBarData.st_oldhealth > ST_MUCHPAIN then
      begin
        TStatusBarData.priority := 7;
        TStatusBarData.st_facecount := ST_TURNCOUNT;
        TStatusBarData.st_faceindex := ST_calcPainOffset + ST_OUCHOFFSET;
      end
      else
      begin
        TStatusBarData.priority := 6;
        TStatusBarData.st_facecount := ST_TURNCOUNT;
        TStatusBarData.st_faceindex := ST_calcPainOffset + ST_RAMPAGEOFFSET;
      end;
    end;
  end;

  if TStatusBarData.priority < 6 then
  begin
    // rapid firing
    if TStatusBarData.plyr.attackdown then
    begin
      if TStatusBarData.lastattackdown = -1 then
        TStatusBarData.lastattackdown := ST_RAMPAGEDELAY
      else
      begin
        dec(TStatusBarData.lastattackdown);
        if TStatusBarData.lastattackdown = 0 then
        begin
          TStatusBarData.priority := 5;
          TStatusBarData.st_faceindex := ST_calcPainOffset + ST_RAMPAGEOFFSET;
          TStatusBarData.st_facecount := 1;
          TStatusBarData.lastattackdown := 1;
        end;
      end;
    end
    else
      TStatusBarData.lastattackdown := -1;
  end;

  if TStatusBarData.priority < 5 then
  begin
    // invulnerability
    if (TStatusBarData.plyr.cheats and CF_GODMODE <> 0) or
       (TStatusBarData.plyr.powers[Ord(pw_invulnerability)] <> 0) then
    begin
      TStatusBarData.priority := 4;

      TStatusBarData.st_faceindex := ST_GODFACE;
      TStatusBarData.st_facecount := 1;
    end;
  end;

  // look left or look right if the facecount has timed out
  if TStatusBarData.st_facecount = 0 then
  begin
    TStatusBarData.st_faceindex := ST_calcPainOffset + (TStatusBarData.st_randomnumber mod 3);
    TStatusBarData.st_facecount := ST_STRAIGHTFACECOUNT;
    TStatusBarData.priority := 0;
  end;

  dec(TStatusBarData.st_facecount);
end;

var
  st_shotgun: integer;

//==============================================================================
//
// ST_UpdateWidgets
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_UpdateWidgets;
var
  LI: integer;
begin
  if not Assigned(TStatusBarData.plyr) then
    exit;

  // must redirect the pointer if the ready weapon has changed.
  if TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo = am_noammo then
    TStatusBarData.w_ready.num := @TStatusLibRoutines.largeammo
  else
    TStatusBarData.w_ready.num := @TStatusBarData.plyr.ammo[Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo)];

  TStatusBarData.w_ready.data := Ord(TStatusBarData.plyr.readyweapon);

  // update keycard multiple widgets
  for LI := 0 to 2 do
  begin
    if TStatusBarData.plyr.cards[LI] then
      TStatusBarData.keyboxes[LI] := LI
    else
      TStatusBarData.keyboxes[LI] := -1;

    if TStatusBarData.plyr.cards[LI + 3] then
      TStatusBarData.keyboxes[LI] := LI + 3;
  end;

  st_shotgun := TStatusBarData.plyr.weaponowned[Ord(wp_shotgun)] or TStatusBarData.plyr.weaponowned[Ord(wp_supershotgun)];

  // refresh everything if this is him coming back to life
  ST_UpdateFaceWidget;

  // used by the w_armsbg widget
  TStatusBarData.st_notdeathmatch := TGameSession.DeathMatch = 0;

  // {$B+}: no operand has side effects, and the complete evaluation keeps the branchless code of a tic (issue #277)
{$B+}
  // used by w_arms[] widgets
  TStatusBarData.st_armson := TStatusBarData.st_statusbaron and TStatusBarData.st_notdeathmatch;

  // used by w_frags widget
  TStatusBarData.st_fragson := (TGameSession.DeathMatch <> 0) and TStatusBarData.st_statusbaron;
{$B-}
  TStatusBarData.st_fragscount := 0;

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    if LI <> TGameSession.ConsolePlayer then
      TStatusBarData.st_fragscount := TStatusBarData.st_fragscount + TStatusBarData.plyr.frags[LI]
    else
      TStatusBarData.st_fragscount := TStatusBarData.st_fragscount - TStatusBarData.plyr.frags[LI];
  end;

  // get rid of chat window if up because of message
  dec(TStatusBarData.st_msgcounter);
  if TStatusBarData.st_msgcounter = 0 then
    TStatusBarData.st_chat := TStatusBarData.st_oldchat;
end;

//==============================================================================
//
// ST_Ticker
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Ticker;
begin
  inc(TStatusBarData.st_clock);
  TStatusBarData.st_randomnumber := TEngineRandomRoutines.M_Random;
{$IFNDEF SPEED}
  if not Assigned(TStatusBarData.st_replacement) then
    TStatusBarLocalRoutines.ST_UpdateWidgets;
{$ENDIF}
  if Assigned(TStatusBarData.plyr) then
    TStatusBarData.st_oldhealth := TStatusBarData.plyr.health;
end;

//==============================================================================
//
// ST_DoPaletteStuff
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_DoPaletteStuff;
var
  LPalette: integer;
  LPal: PByteArray;
  LCnt: integer;
  LBzc: integer;
  LP: pointer;
begin
  if not Assigned(TStatusBarData.plyr) then
    exit;

  LCnt := TStatusBarData.plyr.damagecount;

  if TStatusBarData.plyr.powers[Ord(pw_strength)] <> 0 then
  begin
    // slowly fade the berzerk out
    LBzc := 12 - TDelphiRoutines._SHR(TStatusBarData.plyr.powers[Ord(pw_strength)], 6);

    if LBzc > LCnt then
      LCnt := LBzc;
  end;

  if LCnt <> 0 then
  begin
    LPalette := TDelphiRoutines._SHR(LCnt + 7, 3);

    if LPalette >= NUMREDPALS then
      LPalette := NUMREDPALS - 1;

    LPalette := LPalette + STARTREDPALS;
  end
  else if TStatusBarData.plyr.bonuscount <> 0 then
  begin
    LPalette := TDelphiRoutines._SHR(TStatusBarData.plyr.bonuscount + 7, 3);

    if LPalette >= NUMBONUSPALS then
      LPalette := NUMBONUSPALS - 1;

    LPalette := LPalette + STARTBONUSPALS;
  end
  else if (TStatusBarData.plyr.powers[Ord(pw_ironfeet)] > 4 * 32) or
          (TStatusBarData.plyr.powers[Ord(pw_ironfeet)] and 8 <> 0) then
    LPalette := RADIATIONPAL
  else
    LPalette := 0;

  if TGameStatState.customgame in [cg_chex, cg_chex2] then
    if (LPalette >= STARTREDPALS) and (LPalette < STARTREDPALS + NUMREDPALS) then
      LPalette := RADIATIONPAL;

  if (LPalette <> TStatusBarRoutines.st_palette) or (TVideoRoutines.usegamma <> TStatusBarRoutines.st_gamma) then
  begin
    TStatusBarRoutines.st_palette := LPalette;
    TStatusBarRoutines.st_gamma := TVideoRoutines.usegamma;
    TVideoRoutines.V_SelectRendererPalette(LPalette);
    LP := TWadRoutines.W_CacheLumpNum(TStatusBarRoutines.lu_palette, PU_STATIC);
    LPal := PByteArray(NativeInt(LP) + LPalette * 768);
    TVideoRoutines.V_SetDisplayPalette(LPal);
    TVideoRoutines.V_SetPalette(LPal);
    TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
  end;
end;

//==============================================================================
//
// ST_DrawWidgets
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_DrawWidgets(ARefresh: boolean);
var
  LI: integer;
begin
  // used by w_arms[] widgets
  TStatusBarData.st_armson := TStatusBarData.st_statusbaron and (TGameSession.DeathMatch = 0);

  // used by w_frags widget
  // {$B+}: see ST_UpdateWidgets
{$B+}
  TStatusBarData.st_fragson := (TGameSession.DeathMatch <> 0) and TStatusBarData.st_statusbaron;
{$B-}

  TStatusLibRoutines.STlib_updateNum(@TStatusBarData.w_ready, ARefresh);

  for LI := 0 to 3 do
  begin
    TStatusLibRoutines.STlib_updateNum(@TStatusBarData.w_ammo[LI], ARefresh);
    TStatusLibRoutines.STlib_updateNum(@TStatusBarData.w_maxammo[LI], ARefresh);
  end;

  TStatusLibRoutines.STlib_updatePercent(@TStatusBarData.w_health, ARefresh, false);
  TStatusLibRoutines.STlib_updatePercent(@TStatusBarData.w_armor, ARefresh, false);

  TStatusLibRoutines.STlib_updateBinIcon(@TStatusBarData.w_armsbg, ARefresh);

  for LI := 0 to 5 do
    TStatusLibRoutines.STlib_updateMultIcon(@TStatusBarData.w_arms[LI], ARefresh);

  TStatusLibRoutines.STlib_updateMultIcon(@TStatusBarData.w_faces, ARefresh);

  for LI := 0 to 2 do
    TStatusLibRoutines.STlib_updateMultIcon(@TStatusBarData.w_keyboxes[LI], ARefresh);

  TStatusLibRoutines.STlib_updateNum(@TStatusBarData.w_frags, ARefresh);
end;

//==============================================================================
//
// ST_Refresh
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_Refresh(ARefresh: boolean);
begin
  // draw status bar background to off-screen buff
  ST_RefreshBackground;
  // and refresh all widgets
  ST_DrawWidgets(ARefresh);
  if ARefresh then
    ST_FinishRefresh;
end;

//==============================================================================
//
// ST_RefreshBackgroundSmall
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_RefreshBackgroundSmall;
begin
  if TStatusLibRoutines.wide_stbar = 426 then
    TRendererDraw.R_VideoBlanc(SCN_ST426, 0, ST_WIDTH426 * ST_HEIGHT)
  else
    TRendererDraw.R_VideoBlanc(SCN_ST, 0, ST_WIDTH * ST_HEIGHT);
end;

//==============================================================================
//
// ST_DrawWidgetsSmall
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_DrawWidgetsSmall;
var
  LAmmo: integer;
begin
  TStatusLibRoutines.STlib_updatePercent(@TStatusBarData.w_health2, true, true);
  LAmmo := Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo);
  if LAmmo <> Ord(am_noammo) then
  begin
    TStatusLibRoutines.STlib_updateNum(@TStatusBarData.w_ammo2[LAmmo], true);
    if TStatusBarData.sammo[LAmmo] >= 0 then
      TStatusLibRoutines.ST_DrawPatch(ST_MWX, ST_MWY, TStatusBarData.sammo[LAmmo]);
  end;
  TStatusLibRoutines.ST_DrawPatch(ST_MX, ST_MY, TStatusBarData.smedikit);
end;

//==============================================================================
//
// ST_FinishRefreshSmall
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_FinishRefreshSmall;
begin
  if TStatusLibRoutines.wide_stbar = 426 then
    TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_ST426, ST_WIDTH426, ST_HEIGHT, 0, ST_Y, SCN_FG, true)
  else
    TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_ST, ST_WIDTH, ST_HEIGHT, 0, ST_Y, SCN_FG, true);
end;

//==============================================================================
//
// ST_RefreshSmall
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_RefreshSmall;
begin
  // draw status bar background to off-screen buff
  ST_RefreshBackgroundSmall;
  // and refresh all widgets
  ST_DrawWidgetsSmall;
  ST_FinishRefreshSmall;
end;

//==============================================================================
//
// ST_DoRefresh
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_DoRefresh;
begin
  TStatusBarData.st_firsttime := false;
  ST_Refresh(true);
end;

//==============================================================================
//
// ST_DiffDraw
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_DiffDraw;
begin
  // update all widgets
  ST_DrawWidgets(true);

  ST_FinishRefresh;
end;

//==============================================================================
//
// ST_Drawer
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Drawer(ADopt: stdrawoptions_t; ARefresh: boolean);
begin
  TStatusBarRoutines.st_drawoptions := ADopt;
  TStatusBarData.st_statusbaron := (ADopt <> stdo_no) or (TAutomapRoutines.amstate = am_only);
{$IFDEF SPEED}
  // Speed Haste has no status bar (the old fork emptied this unit; the race has its own HUD,
  // speed_hud, not ported yet): only the palette is kept
  TStatusBarLocalRoutines.ST_DoPaletteStuff;
  exit;
{$ENDIF}
  if Assigned(TStatusBarData.st_replacement) then
  begin
    // the display of the game is drawn over the view (ST_OverlayDrawer)
    TStatusBarLocalRoutines.ST_DoPaletteStuff;
    exit;
  end;
  // with the bar off OpenGL only does the palette, the software goes on (issue #252): asked only then
  if not TStatusBarData.st_statusbaron and TVideoRoutines.V_StatusBarSkipsHidden then
  begin
    TStatusBarLocalRoutines.ST_DoPaletteStuff;
    exit;
  end;
  TStatusBarData.st_firsttime := TStatusBarData.st_firsttime or ARefresh;

  // Do red-/gold-shifts from damage/items
  TStatusBarLocalRoutines.ST_DoPaletteStuff;
  if ADopt <> stdo_small then
  begin
    if TNetLoopState.firstinterpolation or (TMenuRoutines.menuactive and (TMenuRoutines.shademenubackground >= 1)) then
    begin
      TStatusBarLocalRoutines.ST_Refresh(TStatusBarData.st_firsttime);
      // If just after ST_Start(), refresh all
      if TStatusBarData.st_firsttime then
        TStatusBarLocalRoutines.ST_DoRefresh
      // Otherwise, update as little as possible
      else
        TStatusBarLocalRoutines.ST_DiffDraw;
      TVideoRoutines.V_StatusBarStretch;
    end;
  end
  else
    TStatusBarLocalRoutines.ST_RefreshSmall;
end;

//==============================================================================
//
// ST_LoadGraphics
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_LoadGraphics;
var
  LI: integer;
  LJ: integer;
  LFacenum: integer;
  LNamebuf: string;
  LLump: integer;
begin
  // Load the numbers, tall and short
  for LI := 0 to 9 do
  begin
    TTextFormatter.Sprintf(LNamebuf, 'STTNUM%d', [LI]);
    TStatusBarData.tallnum[LI] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);

    TTextFormatter.Sprintf(LNamebuf, 'STYSNUM%d', [LI]);
    TStatusBarData.shortnum[LI] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
  end;

  // Load percent key.
  //Note: why not load STMINUS here, too?
  TStatusBarData.tallpercent := TWadRoutines.W_CacheLumpName('STTPRCNT', PU_STATIC);

  // key cards
  for LI := 0 to Ord(NUMCARDS) - 1 do
  begin
    TTextFormatter.Sprintf(LNamebuf, 'STKEYS%d', [LI]);
    TStatusBarData.keys[LI] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
  end;

  // arms background
  TStatusBarData.armsbg := TWadRoutines.W_CacheLumpName('STARMS', PU_STATIC);

  // arms ownership widgets
  for LI := 0 to 5 do
  begin
    TTextFormatter.Sprintf(LNamebuf, 'STGNUM%d', [LI + 2]);

    // gray #
    TStatusBarData.arms[LI][0] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);

    // yellow #
    TStatusBarData.arms[LI][1] := TStatusBarData.shortnum[LI + 2];
  end;

  // face backgrounds for different color players
  TTextFormatter.Sprintf(LNamebuf, 'STFB%d', [TGameSession.ConsolePlayer]);
  TStatusBarData.faceback := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);

  // status bar background bits
  LLump :=  TWadRoutines.W_CheckNumForName('STBAR');
  if LLump = -1 then
  begin
    TGameDefState.oldsharewareversion := true;
    LLump :=  TWadRoutines.W_CheckNumForName('STMBARL');
    TStatusBarData.sbar := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    LLump :=  TWadRoutines.W_CheckNumForName('STMBARR');
    TStatusBarData.sbar2 := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    TStatusLibRoutines.wide_stbar := 320;
  end
  else
  begin
    TStatusBarData.sbar := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    TStatusLibRoutines.wide_stbar := TStatusBarData.sbar.width;
  end;

// JVAL
// Statusbar medikit, use stimpack patch (STIMA0)
  TStatusBarData.smedikit := TWadRoutines.W_GetNumForName('STIMA0');

// JVAL
// Weapons ammo for small display
  TStatusBarData.sammo[0] := TWadRoutines.W_GetNumForName('CLIPA0');
  TStatusBarData.sammo[1] := TWadRoutines.W_GetNumForName('SHELA0');
// JVAL
// Cells do not exist in shareware version, use W_CheckNumForName instead of W_GetNumForName
  TStatusBarData.sammo[2] := TWadRoutines.W_CheckNumForName('CELLA0');
  TStatusBarData.sammo[3] := TWadRoutines.W_GetNumForName('ROCKA0');

  // face states
  LFacenum := 0;
  for LI := 0 to ST_NUMPAINFACES - 1 do
  begin
    for LJ := 0 to ST_NUMSTRAIGHTFACES - 1 do
    begin
      TTextFormatter.Sprintf(LNamebuf, 'STFST%d%d', [LI, LJ]);
      TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
      inc(LFacenum);
    end;
    TTextFormatter.Sprintf(LNamebuf, 'STFTR%d0', [LI]); // turn right
    TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
    inc(LFacenum);
    TTextFormatter.Sprintf(LNamebuf, 'STFTL%d0', [LI]); // turn left
    TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
    inc(LFacenum);
    TTextFormatter.Sprintf(LNamebuf, 'STFOUCH%d', [LI]); // ouch!
    TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
    inc(LFacenum);
    TTextFormatter.Sprintf(LNamebuf, 'STFEVL%d', [LI]); // evil grin ;)
    TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
    inc(LFacenum);
    TTextFormatter.Sprintf(LNamebuf, 'STFKILL%d', [LI]); // pissed off
    TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
    inc(LFacenum);
  end;
  TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName('STFGOD0', PU_STATIC);
  inc(LFacenum);
  TStatusBarData.faces[LFacenum] := TWadRoutines.W_CacheLumpName('STFDEAD0', PU_STATIC);
end;

//==============================================================================
//
// ST_LoadData
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_LoadData;
begin
  TStatusBarRoutines.lu_palette := TWadRoutines.W_GetNumForName(PLAYPAL);
{$IFNDEF SPEED}
  // Speed Haste has none of the pictures of the status bar of Doom
  if not Assigned(TStatusBarData.st_replacement) then
    ST_LoadGraphics;
{$ENDIF}
end;

//==============================================================================
//
// ST_InitData
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_InitData;
var
  LI: integer;
begin
  TStatusBarData.st_firsttime := true;
  TStatusBarData.plyr := @TGameSession.Players[TGameSession.ConsolePlayer];

  TStatusBarData.st_clock := 0;
  TStatusBarData.st_chatstate := StartChatState;
  TStatusBarData.st_gamestate := st_firstpersonstate;

  TStatusBarData.st_statusbaron := true;
  TStatusBarData.st_oldchat := false;
  TStatusBarData.st_chat := false;
  TStatusBarData.st_cursoron := false;

  TStatusBarData.st_faceindex := 0;
  TStatusBarRoutines.st_palette := -1;

  TStatusBarData.st_oldhealth := -1;

  for LI := 0 to Ord(NUMWEAPONS) - 1 do
    TStatusBarData.oldweaponsowned[LI] := TStatusBarData.plyr.weaponowned[LI];

  for LI := 0 to 2 do
    TStatusBarData.keyboxes[LI] := -1;

  TStatusLibRoutines.STlib_init;
end;

//==============================================================================
//
// ST_CreateWidgets
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CreateWidgets;
var
  LI: integer;
  LPnt: PInteger;
begin
  // ready weapon ammo
  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_ready,
    ST_AMMOX,
    ST_AMMOY,
    @TStatusBarData.tallnum,
    @TStatusBarData.plyr.ammo[Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo)],
    @TStatusBarData.st_statusbaron,
    ST_AMMOWIDTH);

  // the last weapon type
  TStatusBarData.w_ready.data := Ord(TStatusBarData.plyr.readyweapon);

  // health percentages
  TStatusLibRoutines.STlib_initPercent(
    @TStatusBarData.w_health,
    ST_HEALTHX,
    ST_HEALTHY,
    @TStatusBarData.tallnum,
    @TStatusBarData.plyr.health,
    @TStatusBarData.st_statusbaron,
    TStatusBarData.tallpercent);
  TStatusLibRoutines.STlib_initPercent(
    @TStatusBarData.w_health2,
    ST_MHEALTHX,
    ST_MHEALTHY,
    @TStatusBarData.tallnum,
    @TStatusBarData.plyr.health,
    @TStatusBarData.st_statusbaron,
    TStatusBarData.tallpercent);

  // arms background
  TStatusLibRoutines.STlib_initBinIcon(
    @TStatusBarData.w_armsbg,
    ST_ARMSBGX,
    ST_ARMSBGY,
    TStatusBarData.armsbg,
    @TStatusBarData.st_notdeathmatch,
    @TStatusBarData.st_statusbaron);

  // weapons owned
  for LI := 0 to 5 do
  begin
    if LI = 1 then
      LPnt := @st_shotgun
    else
      LPnt := @TStatusBarData.plyr.weaponowned[LI + 1];
    TStatusLibRoutines.STlib_initMultIcon(
      @TStatusBarData.w_arms[LI],
      ST_ARMSX + (LI mod 3) * ST_ARMSXSPACE,
      ST_ARMSY + (LI div 3) * ST_ARMSYSPACE,
      @TStatusBarData.arms[LI],
      LPnt,
      @TStatusBarData.st_armson
    );
  end;

  // frags sum
  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_frags,
    ST_FRAGSX,
    ST_FRAGSY,
    @TStatusBarData.tallnum,
    @TStatusBarData.st_fragscount,
    @TStatusBarData.st_fragson,
    ST_FRAGSWIDTH);

  // faces
  TStatusLibRoutines.STlib_initMultIcon(
    @TStatusBarData.w_faces,
    ST_FACESX,
    ST_FACESY,
    @TStatusBarData.faces,
    @TStatusBarData.st_faceindex,
    @TStatusBarData.st_statusbaron);

  // armor percentage - should be colored later
  TStatusLibRoutines.STlib_initPercent(
    @TStatusBarData.w_armor,
    ST_ARMORX,
    ST_ARMORY,
    @TStatusBarData.tallnum,
    @TStatusBarData.plyr.armorpoints,
    @TStatusBarData.st_statusbaron,
    TStatusBarData.tallpercent);

  // keyboxes 0-2
  TStatusLibRoutines.STlib_initMultIcon(
    @TStatusBarData.w_keyboxes[0],
    ST_KEY0X,
    ST_KEY0Y,
    @TStatusBarData.keys,
    @TStatusBarData.keyboxes[0],
    @TStatusBarData.st_statusbaron);

  TStatusLibRoutines.STlib_initMultIcon(
    @TStatusBarData.w_keyboxes[1],
    ST_KEY1X,
    ST_KEY1Y,
    @TStatusBarData.keys,
    @TStatusBarData.keyboxes[1],
    @TStatusBarData.st_statusbaron);

  TStatusLibRoutines.STlib_initMultIcon(
    @TStatusBarData.w_keyboxes[2],
    ST_KEY2X,
    ST_KEY2Y,
    @TStatusBarData.keys,
    @TStatusBarData.keyboxes[2],
    @TStatusBarData.st_statusbaron);

  // ammo count (all four kinds)
  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_ammo[0],
    ST_AMMO0X,
    ST_AMMO0Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.ammo[0],
    @TStatusBarData.st_statusbaron,
    ST_AMMO0WIDTH);

  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_ammo[1],
    ST_AMMO1X,
    ST_AMMO1Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.ammo[1],
    @TStatusBarData.st_statusbaron,
    ST_AMMO1WIDTH);

  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_ammo[2],
    ST_AMMO2X,
    ST_AMMO2Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.ammo[2],
    @TStatusBarData.st_statusbaron,
    ST_AMMO2WIDTH);

  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_ammo[3],
    ST_AMMO3X,
    ST_AMMO3Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.ammo[3],
    @TStatusBarData.st_statusbaron,
    ST_AMMO3WIDTH);

  // ammo count for small display
  for LI := 0 to 3 do
    TStatusLibRoutines.STlib_initNum(
      @TStatusBarData.w_ammo2[LI],
      ST_MAMMOX,
      ST_MAMMOY,
      @TStatusBarData.tallnum,
      @TStatusBarData.plyr.ammo[LI],
      @TStatusBarData.st_statusbaron,
      ST_MAMMOWIDTH);

  // max ammo count (all four kinds)
  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_maxammo[0],
    ST_MAXAMMO0X,
    ST_MAXAMMO0Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.maxammo[0],
    @TStatusBarData.st_statusbaron,
    ST_MAXAMMO0WIDTH);

  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_maxammo[1],
    ST_MAXAMMO1X,
    ST_MAXAMMO1Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.maxammo[1],
    @TStatusBarData.st_statusbaron,
    ST_MAXAMMO1WIDTH);

  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_maxammo[2],
    ST_MAXAMMO2X,
    ST_MAXAMMO2Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.maxammo[2],
    @TStatusBarData.st_statusbaron,
    ST_MAXAMMO2WIDTH);

  TStatusLibRoutines.STlib_initNum(
    @TStatusBarData.w_maxammo[3],
    ST_MAXAMMO3X,
    ST_MAXAMMO3Y,
    @TStatusBarData.shortnum,
    @TStatusBarData.plyr.maxammo[3],
    @TStatusBarData.st_statusbaron,
    ST_MAXAMMO3WIDTH);
end;

//==============================================================================
//
// ST_Stop
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_Stop;
var
  LPal: PByteArray;
begin
  if TStatusBarData.st_stopped then
    exit;

  LPal := TWadRoutines.W_CacheLumpNum(TStatusBarRoutines.lu_palette, PU_STATIC);
  TVideoRoutines.V_SetDisplayPalette(LPal);
  TVideoRoutines.V_SetPalette(LPal);
  TZoneRoutines.Z_ChangeTag(LPal, PU_CACHE);

  TStatusBarData.st_stopped := true;
end;

//==============================================================================
//
// ST_Start
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Start;
begin
  if not TStatusBarData.st_stopped then
    TStatusBarLocalRoutines.ST_Stop;

  TStatusBarLocalRoutines.ST_InitData;
{$IFNDEF SPEED}
  if not Assigned(TStatusBarData.st_replacement) then
    TStatusBarLocalRoutines.ST_CreateWidgets;
{$ENDIF}
  TStatusBarData.st_stopped := false;
end;

//==============================================================================
//
// ST_ConfigureReplacement
//
//==============================================================================
class procedure TStatusBarRoutines.ST_ConfigureReplacement(const ADrawer: st_replacement_t);
begin
  TStatusBarData.st_replacement := ADrawer;
end;

//==============================================================================
//
// ST_HasReplacement
//
//==============================================================================
class function TStatusBarRoutines.ST_HasReplacement: boolean;
begin
  result := Assigned(TStatusBarData.st_replacement);
end;

//==============================================================================
//
// ST_OverlayDrawer
//
//==============================================================================
class procedure TStatusBarRoutines.ST_OverlayDrawer;
begin
  if Assigned(TStatusBarData.st_replacement) then
    TStatusBarData.st_replacement();
end;

//==============================================================================
//
// ST_Init
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Init;
begin
////////////////////////////////////////////////////////////////////////////////
  TStatusBarData.st_msgcounter := 0;
  TStatusBarData.st_oldhealth := -1;
  TStatusBarData.st_facecount := 0;
  TStatusBarData.st_faceindex := 0;

////////////////////////////////////////////////////////////////////////////////
// Now what?
  TStatusBarData.cheat_mus.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_mus_seq);
  TStatusBarData.cheat_mus.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_god.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_god_seq);
  TStatusBarData.cheat_god.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_ammo.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammo_seq);
  TStatusBarData.cheat_ammo.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_ammonokey.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammonokey_seq);
  TStatusBarData.cheat_ammonokey.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_keys.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_idkeys_seq);
  TStatusBarData.cheat_keys.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_noclip.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_noclip_seq);
  TStatusBarData.cheat_noclip.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_commercial_noclip.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_commercial_noclip_seq);
  TStatusBarData.cheat_commercial_noclip.p := TEngineCheatRoutines.get_cheatseq_string(0);

  TStatusBarData.cheat_powerup[0].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq0);
  TStatusBarData.cheat_powerup[0].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_powerup[1].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq1);
  TStatusBarData.cheat_powerup[1].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_powerup[2].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq2);
  TStatusBarData.cheat_powerup[2].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_powerup[3].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq3);
  TStatusBarData.cheat_powerup[3].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_powerup[4].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq4);
  TStatusBarData.cheat_powerup[4].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_powerup[5].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq5);
  TStatusBarData.cheat_powerup[5].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_powerup[6].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_powerup_seq6);
  TStatusBarData.cheat_powerup[6].p := TEngineCheatRoutines.get_cheatseq_string(0);

  TStatusBarData.cheat_choppers.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_choppers_seq);
  TStatusBarData.cheat_choppers.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_clev.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_clev_seq);
  TStatusBarData.cheat_clev.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_mypos.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_mypos_seq);
  TStatusBarData.cheat_mypos.p := TEngineCheatRoutines.get_cheatseq_string(0);

  TStatusBarData.lastcalc := 0;
  TStatusBarData.oldhealth := -1;

  TStatusBarData.lastattackdown := -1;
  TStatusBarData.priority := 0;

  TStatusBarRoutines.st_palette := 0;

  TStatusBarData.st_stopped := true;
////////////////////////////////////////////////////////////////////////////////

  TStatusBarLocalRoutines.ST_LoadData;
  TConsoleCommandRoutines.C_AddCmd('god, iddqd', @TStatusBarLocalRoutines.ST_CmdGod);
  TConsoleCommandRoutines.C_AddCmd('massacre', @TStatusBarLocalRoutines.ST_CmdMassacre);
  TConsoleCommandRoutines.C_AddCmd('givefullammo, rambo, idfa', @TStatusBarLocalRoutines.ST_CmdIDFA);
  TConsoleCommandRoutines.C_AddCmd('giveallkeys, idkeys', @TStatusBarLocalRoutines.ST_CmdIDKEYS);
  TConsoleCommandRoutines.C_AddCmd('lowgravity', @TStatusBarLocalRoutines.ST_CmdLowGravity);
  TConsoleCommandRoutines.C_AddCmd('givefullammoandkeys, idkfa', @TStatusBarLocalRoutines.ST_CmdIDKFA);
  TConsoleCommandRoutines.C_AddCmd('iddt', @TStatusBarLocalRoutines.ST_CmdIDDT);
  TConsoleCommandRoutines.C_AddCmd('idspispopd, idclip', @TStatusBarLocalRoutines.ST_CmdIDNoClip);
  TConsoleCommandRoutines.C_AddCmd('idmypos', @TStatusBarLocalRoutines.ST_CmdIDMyPos);
end;

end.
