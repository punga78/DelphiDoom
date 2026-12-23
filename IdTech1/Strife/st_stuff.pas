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
  ST_HEIGHT = 32;
  ST_WIDTH = 320;
  ST_Y = 200 - ST_HEIGHT;

type
  stdrawoptions_t = (stdo_no, stdo_small, stdo_full);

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
  public
{$WRITEABLECONST ON}
    const
      st_gamma: integer = -1;
{$WRITEABLECONST OFF}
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
    ///   Status bar event handler: reads the automap message keys and cheat code sequences and returns whether an event
    ///   was consumed.
    /// </summary>
    class function ST_Responder(AEv: Pevent_t): boolean; static;

    //==============================================================================
    // ST_Ticker
    //
    // Called by main loop.
    //
    //==============================================================================
    /// <summary>
    ///   Status bar tick: points the ready weapon widget at the right ammo counter and counts down the popup display,
    ///   closing it when time runs out.
    /// </summary>
    class procedure ST_Ticker; static;

    //==============================================================================
    // ST_Drawer
    //
    // Called by main loop.
    //
    //==============================================================================
    /// <summary>
    ///   Draws the status bar for the given mode (full in the automap), after applying the palette flash and then the
    ///   small or full refresh.
    /// </summary>
    class procedure ST_Drawer(ADopt: stdrawoptions_t; ARefresh: boolean); static;

    //==============================================================================
    // ST_Start
    //
    // Called when the console player is spawned on each level.
    //
    //==============================================================================
    /// <summary>
    ///   Starts the status bar for a new level by stopping any previous one and rebuilding its data and widgets.
    /// </summary>
    class procedure ST_Start; static;

    //==============================================================================
    // ST_Init
    //
    // Called by startup code.
    //
    //==============================================================================
    /// <summary>
    ///   Initializes the cheat code sequences of the status bar (god, ammo, noclip, keys, powerups and others) and
    ///   marks the bar as stopped.
    /// </summary>
    class procedure ST_Init; static;

    //==============================================================================
    //
    // ST_DrawExternal
    //
    //==============================================================================
    /// <summary>
    ///   Draws the parts outside the main bar (top bar numbers and popups such as keys, objectives); returns False when
    ///   no popup is displayed.
    /// </summary>
    class function ST_DrawExternal: boolean; static;
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
{$WRITEABLECONST ON}
    const
      st_palette: integer = -1;
{$WRITEABLECONST OFF}
  end;

implementation

uses
  d_delphi,
  deh_main,
  d_net,
  c_cmds,
  d_items,
  d_main,
  z_zone,
  w_wad,
  info,
  info_common,
  info_h,
  i_system,
  g_game,
  st_lib,
  hu_lib,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_setup,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_mobj_h,
  p_dialog,
  p_tick,
  d_player,
  r_defs,
  r_main,
  r_draw,
  am_map,
  m_cheat,
  m_fixed,
  m_menu,
  s_sound,
// Needs access to LFB.
  v_data,
  v_video,
  d_englsh,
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

// Location of status bar
  ST_X = 0;

// Location and size of statistics,
//  justified according to widget type.
// Problem is, within which space? STbar? Screen?
// Note: this could be read in by a lump.
//       Problem is, is the stuff rendered
//       into a buffer,
//       or into the frame buffer?

// AMMO number pos.
  ST_AMMOWIDTH = 3;
  ST_AMMOX = 311;
  ST_AMMOY = 162;

// HEALTH number pos.
// haleyjd 20100901: [STRIFE] Adjusted.
  ST_HEALTHWIDTH = 3;
  ST_HEALTHX = 79;
  ST_HEALTHY = 162;

// Ammunition counter.
// haleyjd 20110213 [STRIFE]: ammo counters for the popup widget
  ST_POPUPAMMOX = 206;

  st_yforammo: array[0..Ord(NUMAMMO) - 1] of integer = ( 75, 99, 91, 139, 131, 115, 123);
  st_wforammo: array[0..Ord(NUMAMMO) - 1] of integer = ( 3,  3,  2,  3,   3,   2,   3);

// Indicate maximum ammunition.
// Only needed because backpack exists.
// haleyjd 20110213 [STRIFE]: maxammo counters for the popup widget
  ST_POPUPMAXAMMOX = 239;

// Dimensions given in characters.
  ST_MSGWIDTH = 52;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TStatusBarData = class sealed
  public
    class var
      // main player in game
      plyr: Pplayer_t;
      // whether in automap or first-person
      st_gamestate: st_stateenum_t;
      // whether left-side main status bar is active
      st_statusbarmode: stdrawoptions_t;
      // villsa [STRIFE]
      st_dosizedisplay: boolean;
      // haleyjd 09/01/10: [STRIFE]
      // Whether or not a popup is currently displayed
      st_displaypopup: boolean;
      // villsa [STRIFE]
      st_popupdisplaytics: integer;
      // villsa [STRIFE]
      // Whether or not show popup objective screen
      st_showobjective: boolean;
      // villsa [STRIFE]
      st_showinvpop: boolean;
      // villsa [STRIFE]
      st_showkeys: boolean;
      // haleyjd 20100901: [STRIFE] sbar -> invback
      // main inventory background and other bits
      invback: Ppatch_t;     // main bar
      stback: Ppatch_t;      // multiplayer background
      invtop: Ppatch_t;      // top bit
      invpop: Ppatch_t;      // popup frame with text
      invpop2: Ppatch_t;     // plain popup frame
      invpbak: Ppatch_t;     // popup background w/details
      invpbak2: Ppatch_t;    // plain popup background
      invcursor: Ppatch_t;   // cursor
      // ammo/weapon/armor patches
      invammo: array[0..Ord(NUMAMMO) - 1] of Ppatch_t; // ammo/weapons
      invsigil: array[0..4] of Ppatch_t;      // sigil pieces
      invarmor: array[0..1] of Ppatch_t;      // armor icons
      // ready-weapon widget
      w_ready: st_number_t; // haleyjd [STRIFE]: This is still used.
      // haleyjd: [STRIFE] This is still used but was changed to a st_number_t.
      // health widget
      w_health: st_number_t;
      // ammo widgets
      w_ammo: array[0..Ord(NUMAMMO) - 1] of st_number_t;     // haleyjd [STRIFE]: Still used.
      // max ammo widgets
      w_maxammo: array[0..Ord(NUMAMMO) - 1] of st_number_t;  // haleyjd [STRIFE]: Still used.
      st_stopped: boolean;
  end;

const
// Massive bunches of cheat shit
//  to keep it from being easy to figure them out.
// Yeah, right...

  cheat_mus_seq: array[0..4] of AnsiChar = (
    Chr(234), Chr(42), Chr(178), Chr(118), Chr($ff)
  );  // spin

  cheat_god_seq: array[0..10] of AnsiChar = (
    Chr(246), Chr(182), Chr(118), Chr(178), Chr(42), Chr(246), Chr(46),
    Chr(166), Chr(118), Chr(46), Chr($ff) // omnipotent
  );

  cheat_ammo_seq: array[0..8] of AnsiChar = (
    Chr(98), Chr(246), Chr(246), Chr(182), Chr(234), Chr(46), Chr(178),
    Chr(58), Chr($ff) // boomstix
  );

  cheat_noclip_seq: array[0..5] of AnsiChar = (
    Chr(166), Chr(54), Chr(110), Chr(178), Chr(234), Chr($ff) // elvis
  );

  cheat_clev_seq: array[0..4] of AnsiChar = (
    Chr(106), Chr(178), Chr(102), Chr(46), Chr($ff) // rift
  );

  cheat_mypos_seq: array[0..3] of AnsiChar = (
    Chr(230), Chr(42), Chr(234), Chr($ff) // gps
  );

  cheat_scoot_seq: array[0..5] of AnsiChar = (
    Chr(234), Chr(226), Chr(246), Chr(246), Chr(46), Chr($ff) // scoot
  );

  cheat_nuke_seq: array[0..9] of AnsiChar = (
    Chr(234), Chr(46), Chr(246), Chr(118), Chr(166), Chr(226), Chr(246),
    Chr(54), Chr(38), Chr($ff) // stonecold
  );

  cheat_keys_seq: array[0..5] of AnsiChar = (
    Chr(114), Chr(178), Chr(182), Chr(182), Chr(186), Chr($ff)  // jimmy
  );

  cheat_stealth_seq: array[0..7] of AnsiChar = (
    Chr(230), Chr(106), Chr(178), Chr(42), Chr(42), Chr(166),
    Chr(106), Chr($ff)  // gripper
  );

  cheat_midas_seq: array[0..10] of AnsiChar = (
    Chr(38), Chr(246), Chr(118), Chr(118), Chr(186), Chr(46), Chr(106),
    Chr(174), Chr(182), Chr(42), Chr($ff) // donnytrump
  );

  cheat_lego_seq: array[0..4] of AnsiChar = (
    Chr(54), Chr(166), Chr(230), Chr(246), Chr($ff) // lego
  );

  cheat_dots_seq: array[0..4] of AnsiChar = (
    Chr(38), Chr(246), Chr(46), Chr(234), Chr($ff)  // dots
  );

const
// haleyjd 20110224: enumeration for access to powerup cheats
  ST_PUMPUP_B = 0;
  ST_PUMPUP_I = 1;
  ST_PUMPUP_M = 2;
  ST_PUMPUP_H = 3;
  ST_PUMPUP_P = 4;
  ST_PUMPUP_S = 5;
  ST_PUMPUP_T = 6;
  ST_PUMPUP = 7;
  NUM_ST_PUMPUP = 8;

const
  cheat_pumpupb_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(98), Chr($ff) );// pumpupb
  cheat_pumpupi_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(178), Chr($ff) );// pumpupi
  cheat_pumpupm_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(182), Chr($ff) );// pumpupm
  cheat_pumpuph_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(50), Chr($ff) );// pumpuph
  cheat_pumpupp_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(42), Chr($ff) );// pumpupp
  cheat_pumpups_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(234), Chr($ff) );// pumpups
  cheat_pumpupt_seq: array[0..7] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr(46), Chr($ff) );// pumpupt
  cheat_pumpup_seq:  array[0..6] of AnsiChar = (Chr(42), Chr(174), Chr(182), Chr(42), Chr(174), Chr(42), Chr($ff) );// pumpup

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusBarLocalRoutines = class sealed
  public
    class var
      // haleyjd 20100901: [STRIFE] Replaced tallnum, shortnum w/inv fonts
      // 0-9, green numbers
      invfontg: array[0..9] of Ppatch_t;

      // 0-9, yellow numbers
      invfonty: array[0..9] of Ppatch_t;
      // Now what?
      cheat_mus: cheatseq_t;
      cheat_god: cheatseq_t;
      cheat_ammo: cheatseq_t;
      cheat_noclip: cheatseq_t;
      cheat_clev: cheatseq_t;
      cheat_mypos: cheatseq_t;
      cheat_scoot: cheatseq_t;
      cheat_nuke: cheatseq_t;
      cheat_keys: cheatseq_t;
      cheat_stealth: cheatseq_t;
      cheat_midas: cheatseq_t;
      cheat_lego: cheatseq_t;
      cheat_dots: cheatseq_t;
      cheat_powerup: array[0..NUM_ST_PUMPUP - 1] of cheatseq_t;
  public
{$WRITEABLECONST ON}
    const
      // villsa [STRIFE] TODO - identify variables
      st_keypage: integer = -1;

      // names for ammo patches
      invammonames: array[00..Ord(NUMAMMO) - 1] of string = (
        'I_BLIT',
        'I_XQRL',
        'I_PQRL',
        'I_BRY1',
        'I_ROKT',
        'I_GRN1',
        'I_GRN2'
      );
{$WRITEABLECONST OFF}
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
    class procedure ST_CmdIDMySubSector; static;
    class procedure ST_FinishRefresh; static;
    class procedure ST_doPaletteStuff; static;
    class procedure ST_drawNumFontY(AX, AY: integer; AScn: integer; ANum: integer); static;
    class procedure ST_drawNumFontY2(AX, AY: integer; AScn: integer; ANum: integer); static;
    class procedure ST_drawLine(AX, AY: integer; ALen: integer; AColor: byte); static;
    class procedure ST_doRefreshSmall; static;
    class procedure ST_doRefresh; static;
    class function ST_calcFrags(APnum: integer): integer; static;
    class procedure ST_drawTime(AX, AY: integer; ATime: integer); static;
    class function ST_drawKeysPopup: boolean; static;
    class procedure ST_LoadGraphics; static;
    class procedure ST_loadData; static;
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
    TDelphiRoutines.printf('You can''t specify the command at this time.'#13#10);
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
      TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_DQDON);
    end
    else
      TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_DQDOFF);
  end
  else
  begin
    TConsoleCommandRoutines.C_ExecuteCmd('closeconsole');
    TStatusBarData.plyr.playerstate := PST_REBORN;
  end;
  TStatusBarData.plyr.st_update := true;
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
    TStrifeMonsterActions.P_Massacre;
    TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_MASSACRE);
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
    TStatusBarData.plyr._message := TStrifeTexts.STSTR_LGON
  else
    TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_LGOFF);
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

  TStatusBarData.plyr.armorpoints := 200;
  TStatusBarData.plyr.armortype := 2;

  for LI := 0 to Ord(NUMWEAPONS) - 1 do
    if not TMainRoutines.isdemoversion or TItemsState.weaponinfo[LI].availabledemo then
      TStatusBarData.plyr.weaponowned[LI] := true;

  // Takes away the Sigil, even if you already had it...
  TStatusBarData.plyr.weaponowned[Ord(wp_sigil)] := false;

  for LI := 0 to Ord(NUMAMMO) - 1 do
    TStatusBarData.plyr.ammo[LI] := TStatusBarData.plyr.maxammo[LI];

  TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_FAADDED);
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

  ST_CmdIDFA;

  for LI := 0 to Ord(NUMCARDS) - 1 do
    TStatusBarData.plyr.cards[LI] := true;

  TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_KFAADDED);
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

  TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_KEYSADDED);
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
  begin
    TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_NCON);
    TStatusBarData.plyr.mo.flags := TStatusBarData.plyr.mo.flags or MF_NOCLIP
  end
  else
  begin
    TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_NCOFF);
    TStatusBarData.plyr.mo.flags := TStatusBarData.plyr.mo.flags and not MF_NOCLIP
  end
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

  TDelphiRoutines.sprintf(LBuf, 'ang = %d, (x, y, z) = (%d, %d, %d)', [
          TStatusBarData.plyr.mo.angle div $B60B60,
          TStatusBarData.plyr.mo.x div FRACUNIT,
          TStatusBarData.plyr.mo.y div FRACUNIT,
          TStatusBarData.plyr.mo.z div FRACUNIT]);
  TStatusBarData.plyr._message := ShortString(LBuf);
end;

//==============================================================================
//
// ST_CmdIDMySubSector
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_CmdIDMySubSector;
var
  LBuf: string;
  LSs: Psubsector_t;
begin
  if not ST_CmdCheckPlayerStatus then
    exit;

  LSs := TRendererMain.R_PointInSubsector(TStatusBarData.plyr.mo.x, TStatusBarData.plyr.mo.y);
  TDelphiRoutines.sprintf(LBuf, 'ssector = %d, sector = %d'#13#10, [
          (NativeInt(LSs) - NativeInt(@TSetupBaseRoutines.subsectors[0])) div SizeOf(subsector_t),
          (NativeInt(LSs.sector) - NativeInt(@TSetupBaseRoutines.sectors[0])) div SizeOf(sector_t)]);
  TDelphiRoutines.printf(LBuf);
end;

//==============================================================================
// ST_FinishRefresh
//
// STATUS BAR CODE
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_FinishRefresh;
begin
  TVideoRoutines.V_CopyRect(ST_X, ST_Y, SCN_ST, ST_WIDTH, ST_HEIGHT, ST_X, ST_Y, SCN_FG, true);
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
  LSt_keystate: boolean;
  LSpot: integer;
  LMap: integer;
  LAteit: boolean; // JVAL Cheats ate the event
  LIgnoreateit: boolean;
  LInv: Pinventory_t;

  function check_cheat(ACht: Pcheatseq_t; AKey: char): boolean;
  var
    LCht_ret: cheatstatus_t;
  begin
    LCht_ret := TEngineCheatRoutines.cht_CheckCheat(ACht, AKey);
    result := LCht_ret = cht_acquired;
    if not LAteit then
      LAteit := (LCht_ret in [{cht_pending,} cht_acquired]) // JVAL: 20211101 - Crouch
  end;

begin
  result := false;
  LAteit := false;
  LIgnoreateit := false;
  LSt_keystate := false;
  // Filter automap on/off.
  if (AEv._type = ev_keyup) and
     ((AEv.data1 and $ffff0000) = AM_MSGHEADER) then
  begin
    case AEv.data1 of
      AM_MSGENTERED:
        begin
          TStatusBarData.st_gamestate := st_automapstate;
        end;

      AM_MSGEXITED:
        begin
          //  fprintf(stderr, "AM exited\n");
          TStatusBarData.st_gamestate := st_firstpersonstate;
        end;
    end;
  end
  else if (AEv._type = ev_keyup) then
  begin
    if (AEv.data1 <> TGameSession.key_invpop) and
       (AEv.data1 <> TGameSession.key_mission) and
       (AEv.data1 <> TGameSession.key_invkey) then
    begin
      result := false;
      exit;
    end;

    // villsa [STRIFE]
    if AEv.data1 = TGameSession.key_invpop then
      TStatusBarData.st_showinvpop := false
    else
    begin
      if AEv.data1 = TGameSession.key_mission then
        TStatusBarData.st_showobjective := false
      else
      begin
        if AEv.data1 = TGameSession.key_invkey then
        begin
          TStatusBarData.st_showkeys := false;
          LSt_keystate := false;
        end;
      end;
    end;

    if not TStatusBarData.st_showkeys and not TStatusBarData.st_showobjective and not TStatusBarData.st_showinvpop then
    begin
      if TStatusBarData.st_popupdisplaytics = 0 then
      begin
        TStatusBarData.st_displaypopup := false;
        if TStatusBarData.st_dosizedisplay then
          TMenuRoutines.M_SizeDisplay(1);
        TStatusBarData.st_dosizedisplay := false;
      end;
    end;

    result := true;
    exit;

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

    // haleyjd 20100927: No input allowed when the player is dead
    if TStatusBarData.plyr.mo.health <= 0 then
    begin
      result := false;
      exit;
    end;

    // JVAL: Prevent cheat code ate movement
    LIgnoreateit :=
      (AEv.data1 = TGameSession.key_up) or
      (AEv.data1 = TGameSession.key_down) or
      (AEv.data1 = TGameSession.key_strafeleft) or
      (AEv.data1 = TGameSession.key_straferight) or
      (AEv.data1 = TGameSession.key_left) or
      (AEv.data1 = TGameSession.key_right);

    // keydown events
    if AEv.data1 = TGameSession.key_invquery then // inventory query
    begin
      LInv := @TStatusBarData.plyr.inventory[TStatusBarData.plyr.inventorycursor];
      if LInv.amount > 0 then
        TStatusBarData.plyr._message := TDelphiRoutines.itoa(LInv.amount) + ' ' + TInfoRoutines.mobjinfo[LInv._type].name2
    end;

    // villsa [STRIFE]
    if (AEv.data1 = TGameSession.key_invpop) or (AEv.data1 = TGameSession.key_invkey) or (AEv.data1 = TGameSession.key_mission) then
    begin
      if AEv.data1 = TGameSession.key_invkey then
      begin
        TStatusBarData.st_showobjective := false;
        TStatusBarData.st_showinvpop := false;

        if not LSt_keystate then
        begin
          LSt_keystate := true;
          inc(TStatusBarLocalRoutines.st_keypage);
          if TStatusBarLocalRoutines.st_keypage > 2 then
          begin
            TStatusBarData.st_popupdisplaytics := 0;
            TStatusBarData.st_showkeys := false;
            TStatusBarData.st_displaypopup := false;
            TStatusBarLocalRoutines.st_keypage := -1;
            result := true;
            exit;
          end;
        end;

        if TGameSession.NetGame then
          TStatusBarData.st_popupdisplaytics := 20
        else
          TStatusBarData.st_popupdisplaytics := 50;

        TStatusBarData.st_showkeys := true
      end
      else
      begin
        if (AEv.data1 <> TGameSession.key_mission) or TGameSession.NetGame then
        begin
          if AEv.data1 = TGameSession.key_invpop then
          begin
            TStatusBarLocalRoutines.st_keypage := -1;
            TStatusBarData.st_popupdisplaytics := 0;
            TStatusBarData.st_showkeys := false;
            TStatusBarData.st_showobjective := false;
            TStatusBarData.st_showinvpop := true;
          end;
        end
        else
        begin
          TStatusBarData.st_showkeys := TGameSession.NetGame;
          TStatusBarData.st_showinvpop := TGameSession.NetGame;
          TStatusBarLocalRoutines.st_keypage := -1;

          TStatusBarData.st_popupdisplaytics := AEv.data2 xor TGameSession.key_mission;

          TStatusBarData.st_showobjective := true;
        end
      end;

      if TStatusBarData.st_showkeys or TStatusBarData.st_showobjective or TStatusBarData.st_showinvpop then
      begin
        TStatusBarData.st_displaypopup := true;
        if TRendererDraw.viewheight = TGameDefState.SCREENHEIGHT then
        begin
          TMenuRoutines.M_SizeDisplay(0);
          TStatusBarData.st_dosizedisplay := true;
        end;
      end;
    end;

    if AEv.data1 = TGameSession.key_invleft then // inventory move left
    begin
      if TStatusBarData.plyr.inventorycursor > 0 then
        dec(TStatusBarData.plyr.inventorycursor);
      result := true;
      exit;
    end
    else if AEv.data1 = TGameSession.key_invright then
    begin
      if TStatusBarData.plyr.inventorycursor < TStatusBarData.plyr.numinventory - 1 then
        inc(TStatusBarData.plyr.inventorycursor);
      result := true;
      exit;
    end
    else if AEv.data1 = TGameSession.key_invhome then
    begin
      TStatusBarData.plyr.inventorycursor := 0;
      result := true;
      exit;
    end
    else if AEv.data1 = TGameSession.key_invend then
    begin
      if TStatusBarData.plyr.numinventory > 0 then
        TStatusBarData.plyr.inventorycursor := TStatusBarData.plyr.numinventory - 1
      else
        TStatusBarData.plyr.inventorycursor := 0;
      result := true;
      exit;
    end;

    if not TGameSession.NetGame then
    begin
      // b. - enabled for more debug fun.
      // if (gameskill != sk_nightmare) {

      if check_cheat(@TStatusBarLocalRoutines.cheat_dots, Chr(AEv.data1)) then
      begin
        TMainRoutines.devparm := not TMainRoutines.devparm;
        if TMainRoutines.devparm then
          TStatusBarData.plyr._message := TDehMainRoutines.DEH_GetString('devparm ON')
        else
          TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('devparm OFF'));
      end
      // 'omnipotent' cheat for toggleable god mode
      else if check_cheat(@TStatusBarLocalRoutines.cheat_god, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdGod;
      end
      // [STRIFE]: "BOOMSTIX" cheat for all normal weapons
      else if check_cheat(@TStatusBarLocalRoutines.cheat_ammo, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDFA;
      end
      // villsa [STRIFE]: "JIMMY" cheat for all keys
      else if check_cheat(@TStatusBarLocalRoutines.cheat_keys, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDKEYS;
      end
      // Noclip cheat - "ELVIS" (hah-hah :P )
      else if check_cheat(@TStatusBarLocalRoutines.cheat_noclip, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDNoClip;
      end
      else if check_cheat(@TStatusBarLocalRoutines.cheat_stealth, Chr(AEv.data1)) then
      begin
        // villsa [STRIFE]: "GRIPPER" cheat; nothing to do with stealth...
        TStatusBarData.plyr.cheats := TStatusBarData.plyr.cheats xor CF_NOMOMENTUM;
        if TStatusBarData.plyr.cheats and CF_NOMOMENTUM <> 0 then
          TStatusBarData.plyr._message := TDehMainRoutines.DEH_GetString('STEALTH BOOTS ON')
        else
          TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('STEALTH BOOTS OFF'));
      end
      // topo
      else if check_cheat(@TAutomapRoutines.cheat_amap, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDDT;
      end
      // 'mus' cheat for changing music
      else if check_cheat(@TStatusBarLocalRoutines.cheat_mus, Chr(AEv.data1)) then
      begin
        TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_MUS);
        TEngineCheatRoutines.cht_GetParam(@TStatusBarLocalRoutines.cheat_mus, LBuf);

        LMusnum := (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0');

        if (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0') > 35 then
            TStatusBarData.plyr._message := TStrifeTexts.STSTR_NOMUS
        else
          TSoundRoutines.S_ChangeMusic(LMusnum, true);
      end
      else if check_cheat(@TStatusBarLocalRoutines.cheat_stealth, Chr(AEv.data1)) then
      begin
        // villsa [STRIFE]: "GRIPPER" cheat; nothing to do with stealth...
        TStatusBarData.plyr.cheats := TStatusBarData.plyr.cheats xor CF_NOMOMENTUM;
        if TStatusBarData.plyr.cheats and CF_NOMOMENTUM <> 0 then
          TStatusBarData.plyr._message := TDehMainRoutines.DEH_GetString('STEALTH BOOTS ON')
        else
          TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('STEALTH BOOTS OFF'));
      end;

      // [STRIFE]: Handle berserk, invisibility, and envirosuit
      for LI := 0 to ST_PUMPUP_B + 2 do
      begin
        if check_cheat(@TStatusBarLocalRoutines.cheat_powerup[LI], Chr(AEv.data1)) then
        begin
          if TStatusBarData.plyr.powers[LI] <> 0 then
            TStatusBarData.plyr.powers[LI] := TDelphiRoutines.intval(LI <> 1)
          else
            TInterRoutines.P_GivePower(TStatusBarData.plyr, LI);
          TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_BEHOLDX);
        end;
      end;

      if check_cheat(@TStatusBarLocalRoutines.cheat_powerup[ST_PUMPUP_H], Chr(AEv.data1)) then
      begin
        // [STRIFE]: PUMPUPH gives medical inventory items
        TDialogRoutines.P_GiveItemToPlayer(TStatusBarData.plyr, Ord(SPR_STMP), MT_INV_MED1);
        TDialogRoutines.P_GiveItemToPlayer(TStatusBarData.plyr, Ord(SPR_MDKT), MT_INV_MED2);
        TDialogRoutines.P_GiveItemToPlayer(TStatusBarData.plyr, Ord(SPR_FULL), MT_INV_MED3);
        TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('you got the stuff!'));
      end
      else if check_cheat(@TStatusBarLocalRoutines.cheat_powerup[ST_PUMPUP_P], Chr(AEv.data1)) then
      begin
        // [STRIFE]: PUMPUPP gives backpack
        if not TStatusBarData.plyr.backpack then
        begin
          for LI := 0 to Ord(NUMAMMO) - 1 do
            TStatusBarData.plyr.maxammo[LI] := 2 * TStatusBarData.plyr.maxammo[LI];
        end;
        TStatusBarData.plyr.backpack := true;

        for LI := 0 to Ord(NUMAMMO) - 1 do
          TInterRoutines.P_GiveAmmo(TStatusBarData.plyr, ammotype_t(LI), 1);
        TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('you got the stuff!'));
      end
      else if check_cheat(@TStatusBarLocalRoutines.cheat_powerup[ST_PUMPUP_S], Chr(AEv.data1)) then
      begin
        // [STRIFE]: PUMPUPS gives stamina and accuracy upgrades
        TDialogRoutines.P_GiveItemToPlayer(TStatusBarData.plyr, Ord(SPR_TOKN), MT_TOKEN_STAMINA);
        TDialogRoutines.P_GiveItemToPlayer(TStatusBarData.plyr, Ord(SPR_TOKN), MT_TOKEN_NEW_ACCURACY);
        TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('you got the stuff!'));
      end
      else if check_cheat(@TStatusBarLocalRoutines.cheat_powerup[ST_PUMPUP_T], Chr(AEv.data1)) then
      begin
        // [STRIFE] PUMPUPT gives targeter
        TInterRoutines.P_GivePower(TStatusBarData.plyr, Ord(pw_targeter));
        TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('you got the stuff!'));
      end
      // [STRIFE]: PUMPUP
      else if check_cheat(@TStatusBarLocalRoutines.cheat_powerup[ST_PUMPUP], Chr(AEv.data1)) then
      begin
        // 'behold' power-up menu
        TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_BEHOLD);
        result := false;
        exit;
      end
      // 'mypos' for player position
      else if check_cheat(@TStatusBarLocalRoutines.cheat_mypos, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.ST_CmdIDMyPos;
      end
      // 'rift' change-level cheat
      else if check_cheat(@TStatusBarLocalRoutines.cheat_clev, Chr(AEv.data1)) then
      begin
        TEngineCheatRoutines.cht_GetParam(@TStatusBarLocalRoutines.cheat_clev, LBuf);
        if length(LBuf) >= 2 then
        begin
          TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_WLEV);

          LMap := (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0');

          if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LMap)) > -1 then
          begin
            TStatusBarData.plyr._message := ShortString(TStrifeTexts.STSTR_CLEV);
            TGameRoutines.G_RiftExitLevel(LMap, 0, TStatusBarData.plyr.mo.angle);
          end;
        end;
      end
      else if check_cheat(@TStatusBarLocalRoutines.cheat_scoot, Chr(AEv.data1)) then
      begin
        TEngineCheatRoutines.cht_GetParam(@TStatusBarLocalRoutines.cheat_scoot, LBuf);
        if length(LBuf) >= 1 then
        begin
          LSpot := Ord(LBuf[1]) - Ord('0');

          if LSpot < 10 then
          begin
            TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('Spawning to spot'));
            TGameRoutines.G_RiftCheat(LSpot);
            result := false;
            exit;
          end;
        end;
      end
      // villsa [STRIFE]
      else if check_cheat(@TStatusBarLocalRoutines.cheat_nuke, Chr(AEv.data1)) then
      begin
        TMainRoutines.stonecold := TMainRoutines.stonecold xor true;
        TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('Kill ''em.  Kill ''em All'));
        result := false;
        exit;
      end
      // villsa [STRIFE]
      else if check_cheat(@TStatusBarLocalRoutines.cheat_midas, Chr(AEv.data1)) then
      begin
        TStatusBarData.plyr._message := ShortString(TDehMainRoutines.DEH_GetString('YOU GOT THE MIDAS TOUCH, BABY'));
        TDialogRoutines.P_GiveItemToPlayer(TStatusBarData.plyr, Ord(SPR_HELT), MT_TOKEN_TOUGHNESS);
      end
      // villsa [STRIFE]
      // haleyjd 20110224: No sigil in demo version
      else if not TMainRoutines.isdemoversion and check_cheat(@TStatusBarLocalRoutines.cheat_lego, Chr(AEv.data1)) then
      begin
        TStatusBarData.plyr.st_update := true;
        if TStatusBarData.plyr.weaponowned[Ord(wp_sigil)] then
        begin
          inc(TStatusBarData.plyr.sigiltype);
          if TStatusBarData.plyr.sigiltype > 4 then
          begin
            TStatusBarData.plyr.sigiltype := -1;
            TStatusBarData.plyr.pendingweapon := wp_fist;
            TStatusBarData.plyr.weaponowned[Ord(wp_sigil)] := false;
          end
        end
        else
        begin
            TStatusBarData.plyr.weaponowned[Ord(wp_sigil)] := true;
            TStatusBarData.plyr.sigiltype := 0;
            TStatusBarData.plyr.pendingweapon := wp_sigil;
        end;
      end;
    end;
  end;
  if not LIgnoreateit then
    result := result or LAteit;
end;

//==============================================================================
//
// ST_Ticker
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Ticker;
begin
  // must redirect the pointer if the ready weapon has changed.
  if TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo = am_noammo then
    TStatusBarData.w_ready.num := @TStatusLibRoutines.largeammo
  else
    TStatusBarData.w_ready.num := @TStatusBarData.plyr.ammo[Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo)];

  TStatusBarData.w_ready.data := Ord(TStatusBarData.plyr.readyweapon);

  // STRIFE-TODO: Gobbledeegunk.
  (*
    v2 = dword_88490-- == 1; // no clue yet...
    if(v2)
        dword_DC7F4 = dword_DC7F0;*)

  if TStatusBarData.st_popupdisplaytics > 0 then
  begin
    dec(TStatusBarData.st_popupdisplaytics);
    if TStatusBarData.st_popupdisplaytics = 0 then
    begin
      TStatusBarData.st_displaypopup := false;
      TStatusBarData.st_showkeys := false;
      TStatusBarLocalRoutines.st_keypage := -1;

      if TStatusBarData.st_dosizedisplay then
        TMenuRoutines.M_SizeDisplay(1);  // mondo hack?

      TStatusBarData.st_dosizedisplay := false;
    end;
  end;
end;

//==============================================================================
//
// ST_doPaletteStuff
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_doPaletteStuff;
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
// ST_drawNumFontY
//
// haleyjd 20100919: [STRIFE] New function
// Draws a small yellow number for inventory etc.
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_drawNumFontY(AX, AY: integer; AScn: integer; ANum: integer);
begin
  if ANum = 0 then
  begin
    TVideoRoutines.V_DrawPatch(AX, AY, AScn, invfonty[0], AScn = SCN_FG);
    exit;
  end;

  while ANum > 0 do
  begin
    TVideoRoutines.V_DrawPatch(AX, AY, AScn, invfonty[ANum mod 10], AScn = SCN_FG);
    AX := AX - invfonty[0].width - 1;
    ANum := ANum div 10;
  end;
end;

//==============================================================================
//
// ST_drawNumFontY2
//
// haleyjd 20100919: [STRIFE] New function
// As above, but turns negative numbers into zero.
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_drawNumFontY2(AX, AY: integer; AScn: integer; ANum: integer);
begin
  if ANum < 0 then
    exit;

  if ANum = 0 then
  begin
    TVideoRoutines.V_DrawPatch(AX, AY, AScn, invfonty[0], AScn = SCN_FG);
    exit;
  end;

  while ANum > 0 do
  begin
    TVideoRoutines.V_DrawPatch(AX, AY, AScn, invfonty[ANum mod 10], AScn = SCN_FG);
    AX := AX - invfonty[0].width + 1;
    ANum := ANum div 10;
  end;
end;

//==============================================================================
//
// ST_drawLine
//
// haleyjd 20100920: [STRIFE] New function
// Basic horizontal line drawing routine used for the health bars.
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_drawLine(AX, AY: integer; ALen: integer; AColor: byte);
var
  LI: integer;
begin
  for LI := AY * 320 + AX to AY * 320 + AX + ALen - 1 do
    TVideoDataRoutines.screens[SCN_ST][LI] := AColor;
end;

//==============================================================================
//
// ST_doRefreshSmall
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_doRefreshSmall;
var
  LAmmo: ammotype_t;
begin
  if TNetLoopState.firstinterpolation then
  begin
    TRendererDraw.R_VideoBlanc(SCN_ST, 320 * 194, 320 * 6);

    ST_drawNumFontY2(15, 194, SCN_ST, TStatusBarData.plyr.health);
    LAmmo := TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo;
    if LAmmo <> am_noammo then
      ST_drawNumFontY2(310, 194, SCN_ST, TStatusBarData.plyr.ammo[Ord(LAmmo)]);
  end;
  TVideoRoutines.V_CopyRectTransparent(0, 194, SCN_ST, 320, 6, 0, 194, SCN_FG, true);
end;

//==============================================================================
//
// ST_doRefresh
//
// haleyjd 20100920: Evidence more than suggests that Rogue moved all status bar
// drawing down to this function.
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_doRefresh;
var
  LFirstinventory, LIcon_x, LNum_x, LI, LNumdrawn: integer;
  LLumpnum: integer;
  LPatch: Ppatch_t;
  LIconname: string;
  LBarlength: integer;
  LOldbarlength: integer;
  LLifecolor1: integer;
  LLifecolor2: integer;
begin
  // draw status bar background to off-screen buff
  if TNetLoopState.firstinterpolation then
  begin
    // TODO: only sometimes drawing?
{$IFDEF OPENGL}
    TRendererDraw.R_VideoBlanc(SCN_ST, 320 * 55, 320 * 114);
{$ENDIF}

    TStatusBarData.plyr.st_update := false;

    // draw main status bar
    TVideoRoutines.V_DrawPatch(ST_X, ST_Y, SCN_ST, TStatusBarData.invback, false);

    // draw multiplayer armor backdrop if netgame
    // haleyjd 20131031: BUG - vanilla is accessing a NULL pointer here when
    // playing back netdemos! It doesn't appear to draw anything, and there
    // is no apparent ill effect on gameplay, so the best we can do is check.
    if TGameSession.NetGame and (Assigned(TStatusBarData.stback)) then
      TVideoRoutines.V_DrawPatch(ST_X, 173, SCN_ST, TStatusBarData.stback, false);

    if TStatusBarData.plyr.inventorycursor >= 6 then
      LFirstinventory := TStatusBarData.plyr.inventorycursor - 5
    else
      LFirstinventory := 0;

    // Draw cursor.
    if TStatusBarData.plyr.numinventory > 0 then
      TVideoRoutines.V_DrawPatch(35 * (TStatusBarData.plyr.inventorycursor - LFirstinventory) + 42, 180, SCN_ST, TStatusBarData.invcursor, false);

    // Draw inventory bar
    LNum_x := 68;
    LIcon_x := 48;
    LI := LFirstinventory;
    LNumdrawn := 0;
    while LNum_x < 278 do
    begin
      if TStatusBarData.plyr.numinventory <= LNumdrawn then
        break;

      LIconname := 'I_' + TInfoCommonRoutines.Info_GetSpriteNameForNum(Ord(TStatusBarData.plyr.inventory[LI].sprite));

      LLumpnum := TWadRoutines.W_CheckNumForName(LIconname);
      if LLumpnum = -1 then
        LPatch := TWadRoutines.W_CacheLumpName('STCFN063', PU_STATIC)
      else
        LPatch := TWadRoutines.W_CacheLumpNum(LLumpnum, PU_STATIC);
      TVideoRoutines.V_DrawPatch(LIcon_x, 182, SCN_ST, LPatch, false);
      TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
      ST_drawNumFontY(LNum_x, 191, SCN_ST, TStatusBarData.plyr.inventory[LI].amount);
      LNum_x := LNum_x + 35;
      LIcon_x := LIcon_x + 35;
      inc(LI);
      inc(LNumdrawn);
    end;

    // haleyjd 20100919: Draw sigil icon
    if TStatusBarData.plyr.weaponowned[Ord(wp_sigil)] then
      TVideoRoutines.V_DrawPatch(253, 175, SCN_ST, TStatusBarData.invsigil[TStatusBarData.plyr.sigiltype], false);

    // haleyjd 20100919: Draw ammo
    if Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo) < Ord(NUMAMMO) then
      TVideoRoutines.V_DrawPatch(290, 180, SCN_ST, TStatusBarData.invammo[Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo)], false);

    // haleyjd 20100919: Draw armor
    if TStatusBarData.plyr.armortype > 0 then
    begin
      TVideoRoutines.V_DrawPatch(2, 177, SCN_ST, TStatusBarData.invarmor[TStatusBarData.plyr.armortype - 1], false);
      ST_drawNumFontY(20, 191, SCN_ST, TStatusBarData.plyr.armorpoints);
    end;

    // haleyjd 20100920: Draw life bars.

    LBarlength := TStatusBarData.plyr.health;
    if LBarlength > 100 then
      LBarlength := 200 - TStatusBarData.plyr.health;
    LBarlength := LBarlength * 2;

    if TStatusBarData.plyr.health < 11 then      // Danger, Will Robinson!
      LLifecolor1 := 64
    else if TStatusBarData.plyr.health < 21 then // Caution
      LLifecolor1 := 80
    else                       // All is well.
      LLifecolor1 := 96;

    if TStatusBarData.plyr.cheats and CF_GODMODE <> 0 then // Gold, probably a throwback to DOOM.
      LLifecolor1 := 226;

    LLifecolor2 := LLifecolor1 + 3;

    // Draw the normal health bars
    ST_drawLine(49, 172, LBarlength, LLifecolor1);
    ST_drawLine(49, 173, LBarlength, LLifecolor2);
    ST_drawLine(49, 175, LBarlength, LLifecolor1);
    ST_drawLine(49, 176, LBarlength, LLifecolor2);

    // Draw the > 100 health lines
    if TStatusBarData.plyr.health > 100 then
    begin
      LOldbarlength := LBarlength;
      LLifecolor1 := 112;             // Shades of blue
      LLifecolor2 := LLifecolor1 + 3;

      // take up the difference not drawn by the first (<= 100) bar
      LBarlength := 200 - LBarlength;

      ST_drawLine(49 + LOldbarlength, 172, LBarlength, LLifecolor1);
      ST_drawLine(49 + LOldbarlength, 173, LBarlength, LLifecolor2);
      ST_drawLine(49 + LOldbarlength, 175, LBarlength, LLifecolor1);
      ST_drawLine(49 + LOldbarlength, 176, LBarlength, LLifecolor2);
    end;

  end;
  ST_FinishRefresh;
end;

//==============================================================================
//
// ST_Drawer
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Drawer(ADopt: stdrawoptions_t; ARefresh: boolean);
begin
  if TAutomapRoutines.amstate = am_only then
    TStatusBarData.st_statusbarmode := stdo_full
  else
    TStatusBarData.st_statusbarmode := ADopt;

  // Do red-/gold-shifts from damage/items
  TStatusBarLocalRoutines.ST_doPaletteStuff;
  if TStatusBarData.st_statusbarmode = stdo_no then
    exit;

  if TStatusBarData.st_statusbarmode = stdo_small then
    TStatusBarLocalRoutines.ST_doRefreshSmall
  else
    TStatusBarLocalRoutines.ST_doRefresh;
end;

//==============================================================================
//
// ST_calcFrags
//
// haleyjd [STRIFE] New function.
// Calculate frags for display on the frags popup.
//
//==============================================================================
class function TStatusBarLocalRoutines.ST_calcFrags(APnum: integer): integer;
var
  LI: integer;
begin
  result := 0;

  for LI := 0 to MAXPLAYERS - 1 do
    if LI = APnum then // self-frags
      result := result - TGameSession.Players[APnum].frags[LI]
    else
      result := result + TGameSession.Players[APnum].frags[LI];
end;

//==============================================================================
//
// ST_drawTime
//
// villsa [STRIFE] New function.
// Draws game time on pop up screen
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_drawTime(AX, AY: integer; ATime: integer);
var
  LHours: integer;
  LMinutes: integer;
  LSeconds: integer;
begin
  // haleyjd 20110213: fixed minutes
  LHours := ATime div 3600;
  LMinutes := (ATime div 60) mod 60;
  LSeconds := ATime mod 60;

  HUlib_drawYellowText(AX, AY, TDelphiRoutines.IntToStrZfill(2, LHours) + ':' + TDelphiRoutines.IntToStrZfill(2, LMinutes) + ':' + TDelphiRoutines.IntToStrZfill(2, LSeconds),
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
end;

const
  ST_KEYSPERPAGE  = 10;
  ST_KEYS_X       = 20;
  ST_KEYS_Y       = 63;
  ST_KEYNAME_X    = 17;
  ST_KEYNAME_Y    = 4;
  ST_KEYS_YSTEP   = 17;
  ST_KEYS_NUMROWS = 4;
  ST_KEYS_COL2X   = 160;

//==============================================================================
//
// ST_drawKeysPopup
//
// haleyjd 20110213: [STRIFE] New function
// This has taken the longest out of almost everything to get working properly.
//
//==============================================================================
class function TStatusBarLocalRoutines.ST_drawKeysPopup: boolean;
var
  LX, LY, LYt, LKey, LKeycount: integer;
  LInfo: Pmobjinfo_t;
  LPnum: integer;
  LFrags: integer;
  LHaskeyinrange: boolean;
begin
{$IFNDEF OPENGL}
  if TSystemRoutines.usemultithread then
    TVideoRoutines.V_DrawPatchTransparentMT(0, 56, SCN_FG, TStatusBarData.invpbak2, true)
  else
{$ENDIF}
    TVideoRoutines.V_DrawPatchTransparent(0, 56, SCN_FG, TStatusBarData.invpbak2, true);
  TVideoRoutines.V_DrawPatch(0, 56,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF}, TStatusBarData.invpop2,
{$IFDEF OPENGL}false
{$ELSE}true
{$ENDIF});

  if TGameSession.DeathMatch <> 0 then
  begin
    // In deathmatch, the keys popup is replaced by a chart of frag counts

    // first column
    LY := 64;
    LYt := 66;

    for LPnum := 0 to MAXPLAYERS div 2 - 1 do
    begin
      TVideoRoutines.V_DrawPatch(28, LY,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF}, 'stcolor' + TDelphiRoutines.itoa(LPnum + 1),
{$IFDEF OPENGL}false
{$ELSE}true
{$ENDIF});
      LFrags := ST_calcFrags(LPnum);
      HUlib_drawYellowText(38, LYt, THudRoutines.player_names[LPnum] + TDelphiRoutines.itoa(LFrags),
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
      if not TGameSession.PlayerInGame[LPnum] then
        HUlib_drawYellowText(28, LPnum * 17 + 65, 'X',
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
      LY := LY + 17;
      LYt := LYt + 17;
    end;

    // second column
    LY := 64;
    LYt := 66;
    for LPnum := MAXPLAYERS div 2 to MAXPLAYERS - 1 do
    begin
      TVideoRoutines.V_DrawPatch(158, LY,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF}, 'stcolor' + TDelphiRoutines.itoa(LPnum + 1),
{$IFDEF OPENGL}false
{$ELSE}true
{$ENDIF});
      LFrags := ST_calcFrags(LPnum);
      HUlib_drawYellowText(168, LYt, THudRoutines.player_names[LPnum] + TDelphiRoutines.itoa(LFrags),
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
      if not TGameSession.PlayerInGame[LPnum] then
        HUlib_drawYellowText(158, LPnum * 17 - 3, 'X',
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
      LY := LY + 17;
      LYt := LYt + 17;
    end;
  end
  else
  begin
    // Bounds-check page number
    if (st_keypage < 0) or (st_keypage > 2) then
    begin
      st_keypage := -1;
      TStatusBarData.st_popupdisplaytics := 0;
      TStatusBarData.st_displaypopup := false;

{$IFDEF OPENGL}
      TVideoRoutines.V_CopyRectTransparent(0, 55, SCN_ST, 320, 105, 0, 55, SCN_FG, true);
      TVideoRoutines.V_CopyRectTransparent(0, 160, SCN_ST, 320, 9, 0, 160, SCN_FG, true);
{$ENDIF}
      result := false;
      exit;
    end;

    // Are there any keys to display on this page?
    if st_keypage > 0 then
    begin
      LHaskeyinrange := false;

      LKey := ST_KEYSPERPAGE * st_keypage;
      LKeycount := 0;
      while (LKeycount < ST_KEYSPERPAGE) and (LKey < Ord(NUMCARDS)) do
      begin
        if TStatusBarData.plyr.cards[LKey] then
          LHaskeyinrange := true;
        inc(LKey);
        inc(LKeycount);
      end;

      if not LHaskeyinrange then
      begin
        TStatusBarData.st_displaypopup := false;
        TStatusBarData.st_showkeys := false;
        st_keypage := -1;

{$IFDEF OPENGL}
        TVideoRoutines.V_CopyRectTransparent(0, 55, SCN_ST, 320, 105, 0, 55, SCN_FG, true);
        TVideoRoutines.V_CopyRectTransparent(0, 160, SCN_ST, 320, 9, 0, 160, SCN_FG, true);
{$ENDIF}
        result := false;
        exit;
      end;
    end;

    // Draw the keys for the current page
    LKey := ST_KEYSPERPAGE * st_keypage;
    LKeycount := 0;
    LX := ST_KEYS_X;
    LY := ST_KEYS_Y;
    LInfo := @TInfoRoutines.mobjinfo[Ord(MT_KEY_BASE) + LKey];

    while (LKeycount < ST_KEYSPERPAGE) and (LKey < Ord(NUMCARDS)) do
    begin
      if TStatusBarData.plyr.cards[LKey] then
      begin
        // Get spawnstate sprite name and load corresponding icon
        TVideoRoutines.V_DrawPatch(LX, LY,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF}, 'I_' + TInfoCommonRoutines.Info_GetSpriteNameForNum(TInfoRoutines.states[LInfo.spawnstate].sprite),
{$IFDEF OPENGL}false
{$ELSE}true
{$ENDIF});
        HUlib_drawYellowText(LX + ST_KEYNAME_X, LY + ST_KEYNAME_Y, LInfo.name2,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
      end;

      if LKeycount <> ST_KEYS_NUMROWS then
        LY := LY + ST_KEYS_YSTEP
      else
      begin
        LX := ST_KEYS_COL2X;
        LY := ST_KEYS_Y;
      end;
      inc(LKey);
      inc(LKeycount);
      inc(LInfo);
    end;
  end;

{$IFDEF OPENGL}
  TVideoRoutines.V_CopyRectTransparent(0, 55, SCN_ST, 320, 105, 0, 55, SCN_FG, true);
  TVideoRoutines.V_CopyRectTransparent(0, 160, SCN_ST, 320, 9, 0, 160, SCN_FG, true);
{$ENDIF}
  result := true;
end;

//==============================================================================
//
// ST_DrawExternal
//
// haleyjd 20100901: [STRIFE] New function.
// * Draws external portions of the status bar such the top bar and popups.
//
//==============================================================================
class function TStatusBarRoutines.ST_DrawExternal: boolean;
var
  LI: integer;
  LKeys: integer;
begin
  if TStatusBarData.st_statusbarmode = stdo_full then
  begin
    TVideoRoutines.V_DrawPatch(0, 160, SCN_ST, TStatusBarData.invtop, false);
    TStatusLibRoutines.STlib_drawNumPositive(@TStatusBarData.w_health, SCN_ST, false);
    TStatusLibRoutines.STlib_drawNumPositive(@TStatusBarData.w_ready, SCN_ST, false);
{$IFNDEF OPENGL}
    TVideoRoutines.V_CopyRectTransparent(0, 160, SCN_ST, 320, 9, 0, 160, SCN_FG, true);
{$ENDIF}
  end;

  if not TStatusBarData.st_displaypopup then
  begin
{$IFDEF OPENGL}
    if TStatusBarData.st_statusbarmode = stdo_full then
      TVideoRoutines.V_CopyRectTransparent(0, 160, SCN_ST, 320, 9, 0, 160, SCN_FG, true);
{$ENDIF}
    result := false;
    exit;
  end;

  // villsa [STRIFE] added 20100926
  if TStatusBarData.st_showobjective then
  begin
{$IFNDEF OPENGL}
    if TSystemRoutines.usemultithread then
      TVideoRoutines.V_DrawPatchTransparentMT(0, 56, SCN_FG, TStatusBarData.invpbak2, true)
    else
{$ENDIF}
      TVideoRoutines.V_DrawPatchTransparent(0, 56, SCN_FG, TStatusBarData.invpbak2, true);
    TVideoRoutines.V_DrawPatch(0, 56,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF}, TStatusBarData.invpop2,
{$IFDEF OPENGL}false
{$ELSE}true
{$ENDIF});
    TDialogRoutines.mission_objective := TMenuRoutines.M_DialogDimMsg(24, 74, TDialogRoutines.mission_objective, true);
    HUlib_drawYellowText(24, 74, TDialogRoutines.mission_objective,
{$IFDEF OPENGL}SCN_ST
{$ELSE}SCN_FG
{$ENDIF});
    TStatusBarLocalRoutines.ST_drawTime(210, 64, TTickState.LevelTime div TICRATE);
  end
  else
  begin
    // villsa [STRIFE] keys popup
    if TStatusBarData.st_showkeys or (TStatusBarData.st_popupdisplaytics <> 0) then
    begin
      result := TStatusBarLocalRoutines.ST_drawKeysPopup;
      exit;
    end;

    TVideoRoutines.V_DrawPatchTransparent(0, 56, SCN_FG, TStatusBarData.invpbak, true);
{$IFNDEF OPENGL}
     TVideoRoutines.V_DrawPatch(0, 56, SCN_FG, TStatusBarData.invpop, true);
{$ENDIF}

    if TNetLoopState.firstinterpolation then
    begin
      TRendererDraw.R_VideoBlanc(SCN_ST, 75 * 320, 85 * 320);
{$IFDEF OPENGL}
       TVideoRoutines.V_DrawPatch(0, 56, SCN_ST, TStatusBarData.invpop, false);
{$ENDIF}
      LKeys := 0;
      for LI := 0 to Ord(NUMCARDS) - 1 do
        if TStatusBarData.plyr.cards[LI] then
          inc(LKeys);

      TStatusBarLocalRoutines.ST_drawNumFontY2(261, 132, SCN_ST, LKeys);

      if TStatusBarData.plyr.weaponowned[Ord(wp_elecbow)] then
        TVideoRoutines.V_DrawPatch(38, 86, SCN_ST, 'CBOWA0', false);

      if TStatusBarData.plyr.weaponowned[Ord(wp_rifle)] then
        TVideoRoutines.V_DrawPatch(40, 107, SCN_ST,'RIFLA0', false);

      if TStatusBarData.plyr.weaponowned[Ord(wp_missile)] then
        TVideoRoutines.V_DrawPatch(39, 131, SCN_ST, 'MMSLA0', false);

      if TStatusBarData.plyr.weaponowned[Ord(wp_hegrenade)] then
        TVideoRoutines.V_DrawPatch(78, 87, SCN_ST, 'GRNDA0', false);

      if TStatusBarData.plyr.weaponowned[Ord(wp_flame)] then
        TVideoRoutines.V_DrawPatch(80, 117, SCN_ST, 'FLAMA0', false);

      if TStatusBarData.plyr.weaponowned[Ord(wp_mauler)] then
        TVideoRoutines.V_DrawPatch(75, 142, SCN_ST, 'TRPDA0', false);

      // haleyjd 20110213: draw ammo
      for LI := 0 to Ord(NUMAMMO) - 1 do
      begin
        TStatusLibRoutines.STlib_drawNumPositive(@TStatusBarData.w_ammo[LI], SCN_ST, false);
        TStatusLibRoutines.STlib_drawNumPositive(@TStatusBarData.w_maxammo[LI], SCN_ST, false);
      end;

      TStatusBarLocalRoutines.ST_drawNumFontY2(261, 84,  SCN_ST, TStatusBarData.plyr.accuracy);
      TStatusBarLocalRoutines.ST_drawNumFontY2(261, 108, SCN_ST, TStatusBarData.plyr.stamina);

      if TStatusBarData.plyr.powers[Ord(pw_communicator)] > 0 then
        TVideoRoutines.V_DrawPatch(280, 130, SCN_ST, 'I_COMM', false);
    end;
{$IFNDEF OPENGL}
    TVideoRoutines.V_CopyRectTransparent(0, 75, SCN_ST, 320, 85, 0, 75, SCN_FG, true);
{$ENDIF}
  end;
{$IFDEF OPENGL}
  TVideoRoutines.V_CopyRectTransparent(0, 55, SCN_ST, 320, 105, 0, 55, SCN_FG, true);
  TVideoRoutines.V_CopyRectTransparent(0, 160, SCN_ST, 320, 9, 0, 160, SCN_FG, true);
{$ENDIF}

  result := true;
end;

//==============================================================================
//
// ST_LoadGraphics
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_LoadGraphics;
var
  LI: integer;
  LNamebuf: string;
begin
  // Load the numbers, tall and short
  for LI := 0 to 9 do
  begin
    TDelphiRoutines.sprintf(LNamebuf, 'INVFONG%d', [LI]);
    invfontg[LI] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);

    TDelphiRoutines.sprintf(LNamebuf, 'INVFONY%d', [LI]);
    invfonty[LI] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
  end;

  // haleyjd 20100919: load Sigil patches
  if not TMainRoutines.isdemoversion then
    for LI := 0 to 4 do
    begin
      TDelphiRoutines.sprintf(LNamebuf, 'I_SGL%d', [LI + 1]);
      TStatusBarData.invsigil[LI] := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
    end;

  // load ammo patches
  for LI := 0 to Ord(NUMAMMO) - 1 do
    TStatusBarData.invammo[LI] := TWadRoutines.W_CacheLumpName(invammonames[LI], PU_STATIC);

  TStatusBarData.invarmor[0] := TWadRoutines.W_CacheLumpName('I_ARM2', PU_STATIC);
  TStatusBarData.invarmor[1] := TWadRoutines.W_CacheLumpName('I_ARM1', PU_STATIC);

  if TGameSession.NetGame then
  begin
    TDelphiRoutines.sprintf(LNamebuf, 'STBACK0%d', [TGameSession.ConsolePlayer + 1]);
    TStatusBarData.stback := TWadRoutines.W_CacheLumpName(LNamebuf, PU_STATIC);
  end;

  TStatusBarData.invback := TWadRoutines.W_CacheLumpName('INVBACK', PU_STATIC);
  TStatusBarData.invtop := TWadRoutines.W_CacheLumpName('INVTOP', PU_STATIC);
  TStatusBarData.invpop := TWadRoutines.W_CacheLumpName('INVPOP', PU_STATIC);
  TStatusBarData.invpop2 := TWadRoutines.W_CacheLumpName('INVPOP2', PU_STATIC);
  TStatusBarData.invpbak := TWadRoutines.W_CacheLumpName('INVPBAK', PU_STATIC);
  TStatusBarData.invpbak2 := TWadRoutines.W_CacheLumpName('INVPBAK2', PU_STATIC);
  TStatusBarData.invcursor := TWadRoutines.W_CacheLumpName('INVCURS', PU_STATIC)
end;

//==============================================================================
//
// ST_loadData
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_loadData;
begin
  TStatusBarRoutines.lu_palette := TWadRoutines.W_GetNumForName(PLAYPAL);
  ST_LoadGraphics;
end;

//==============================================================================
//
// ST_InitData
//
//==============================================================================
class procedure TStatusBarLocalRoutines.ST_InitData;
begin
  TStatusBarData.plyr := @TGameSession.Players[TGameSession.ConsolePlayer];

  TStatusBarData.st_gamestate := st_firstpersonstate;
  TStatusBarData.st_statusbarmode := stdo_full;
  TStatusBarRoutines.st_palette := -1;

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
begin
  // ready weapon ammo
  TStatusLibRoutines.STlib_initNum(@TStatusBarData.w_ready,
                ST_AMMOX,
                ST_AMMOY,
                @invfontg,
                @TStatusBarData.plyr.ammo[Ord(TItemsState.weaponinfo[Ord(TStatusBarData.plyr.readyweapon)].ammo)],
                ST_AMMOWIDTH);

  // the last weapon type
  TStatusBarData.w_ready.data := Ord(TStatusBarData.plyr.readyweapon);

  // health percentage
  TStatusLibRoutines.STlib_initNum(@TStatusBarData.w_health,
                ST_HEALTHX,
                ST_HEALTHY,
                @invfontg,
                @TStatusBarData.plyr.health,
                ST_HEALTHWIDTH);

  // haleyjd 20110213: Ammo Widgets!!!
  for LI := 0 to Ord(NUMAMMO) - 1 do
  begin
    TStatusLibRoutines.STlib_initNum(@TStatusBarData.w_ammo[LI], ST_POPUPAMMOX, st_yforammo[LI],
                  @invfonty, @TStatusBarData.plyr.ammo[LI], st_wforammo[LI]);

    TStatusLibRoutines.STlib_initNum(@TStatusBarData.w_maxammo[LI], ST_POPUPMAXAMMOX, st_yforammo[LI],
                  @invfonty, @TStatusBarData.plyr.maxammo[LI], st_wforammo[LI]);
  end;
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
  TStatusBarLocalRoutines.ST_CreateWidgets;
  TStatusBarData.st_stopped := false;
end;

//==============================================================================
//
// ST_Init
//
//==============================================================================
class procedure TStatusBarRoutines.ST_Init;
begin
////////////////////////////////////////////////////////////////////////////////
// Now what?
  TStatusBarLocalRoutines.cheat_mus.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_mus_seq);
  TStatusBarLocalRoutines.cheat_mus.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_god.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_god_seq);
  TStatusBarLocalRoutines.cheat_god.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_ammo.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammo_seq);
  TStatusBarLocalRoutines.cheat_ammo.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_noclip.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_noclip_seq);
  TStatusBarLocalRoutines.cheat_noclip.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_clev.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_clev_seq);
  TStatusBarLocalRoutines.cheat_clev.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_mypos.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_mypos_seq);
  TStatusBarLocalRoutines.cheat_mypos.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_scoot.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_scoot_seq);
  TStatusBarLocalRoutines.cheat_scoot.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_nuke.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_nuke_seq);
  TStatusBarLocalRoutines.cheat_nuke.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_keys.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_keys_seq);
  TStatusBarLocalRoutines.cheat_keys.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_stealth.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_stealth_seq);
  TStatusBarLocalRoutines.cheat_stealth.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_midas.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_midas_seq);
  TStatusBarLocalRoutines.cheat_midas.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_lego.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_lego_seq);
  TStatusBarLocalRoutines.cheat_lego.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_dots.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_dots_seq);
  TStatusBarLocalRoutines.cheat_dots.p := TEngineCheatRoutines.get_cheatseq_string(0);

  TStatusBarLocalRoutines.cheat_powerup[0].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpupb_seq);
  TStatusBarLocalRoutines.cheat_powerup[0].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[1].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpupi_seq);
  TStatusBarLocalRoutines.cheat_powerup[1].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[2].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpupm_seq);
  TStatusBarLocalRoutines.cheat_powerup[2].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[3].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpuph_seq);
  TStatusBarLocalRoutines.cheat_powerup[3].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[4].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpupp_seq);
  TStatusBarLocalRoutines.cheat_powerup[4].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[5].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpups_seq);
  TStatusBarLocalRoutines.cheat_powerup[5].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[6].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpupt_seq);
  TStatusBarLocalRoutines.cheat_powerup[6].p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarLocalRoutines.cheat_powerup[7].sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_pumpup_seq);
  TStatusBarLocalRoutines.cheat_powerup[7].p := TEngineCheatRoutines.get_cheatseq_string(0);

  TStatusBarRoutines.st_palette := 0;

  TStatusBarData.st_stopped := true;
////////////////////////////////////////////////////////////////////////////////

  TStatusBarLocalRoutines.ST_loadData;
  TConsoleCommandRoutines.C_AddCmd('god, iddqd, omnipotent', @TStatusBarLocalRoutines.ST_CmdGod);
  TConsoleCommandRoutines.C_AddCmd('massacre', @TStatusBarLocalRoutines.ST_CmdMassacre);
  TConsoleCommandRoutines.C_AddCmd('givefullammo, rambo, idfa, boomstix', @TStatusBarLocalRoutines.ST_CmdIDFA);
  TConsoleCommandRoutines.C_AddCmd('giveallkeys, idkeys', @TStatusBarLocalRoutines.ST_CmdIDKEYS);
  TConsoleCommandRoutines.C_AddCmd('lowgravity', @TStatusBarLocalRoutines.ST_CmdLowGravity);
  TConsoleCommandRoutines.C_AddCmd('topo, iddt', @TStatusBarLocalRoutines.ST_CmdIDDT);
  TConsoleCommandRoutines.C_AddCmd('idspispopd, idclip, elvis', @TStatusBarLocalRoutines.ST_CmdIDNoClip);
  TConsoleCommandRoutines.C_AddCmd('gps, idmypos', @TStatusBarLocalRoutines.ST_CmdIDMyPos);
  TConsoleCommandRoutines.C_AddCmd('idmysubsector, mysubsector', @TStatusBarLocalRoutines.ST_CmdIDMySubSector);
end;

end.
