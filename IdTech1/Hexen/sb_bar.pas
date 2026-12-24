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

unit sb_bar;

{$I Doom32.inc}

interface

uses
  d_event;

// Size of statusbar.
// Now sensitive for scaling.
const
  SB_HEIGHT = 38;
  SB_Y = 200 - SB_HEIGHT;

// Public Data

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusBarRoutines = class sealed
  public
    class var
      DebugSound: boolean; // debug flag for displaying sound info
      inventory: boolean;
      ArtifactFlash: integer;
      sbiconsactive: boolean;
  public
    //==============================================================================
    //
    // SB_Responder
    //
    //==============================================================================
    /// <summary>
    ///   Status bar event handler: checks the cheat code sequences typed by the player and reports whether the event
    ///   was used
    /// </summary>
    class function SB_Responder(AEv: Pevent_t): boolean; static;

    //==============================================================================
    //
    // SB_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic status bar update: moves the displayed health toward the real health and updates the other animated
    ///   values
    /// </summary>
    class procedure SB_Ticker; static;

    //==============================================================================
    //
    // SB_Init
    //
    //==============================================================================
    /// <summary>Loads the status bar patches and sets up the cheat code sequences of Hexen</summary>
    class procedure SB_Init; static;

    //==============================================================================
    //
    // SB_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the status bar and, depending on the automap state, the inventory, key bar and the other widgets
    /// </summary>
    class procedure SB_Drawer; static;

    //==============================================================================
    //
    // SB_SetClassData
    //
    //==============================================================================
    /// <summary>
    ///   Loads the class specific status bar patches (weapon pieces, chain, life gem) for the original player class
    /// </summary>
    class procedure SB_SetClassData; static;

    //==============================================================================
    //
    // SB_PaletteFlash
    //
    //==============================================================================
    /// <summary>
    ///   Chooses the screen palette from the damage, bonus, poison and ice counters of the console player and applies
    ///   it when it changes
    /// </summary>
    class procedure SB_PaletteFlash(AForceChange: boolean); static;
  public
    class var
      curpos: integer;
      inv_ptr: integer;
  end;

implementation

uses
  d_delphi,
  doomdef,
  doomstat,
  d_net,
  am_map,
  c_cmds,
  d_player,
  g_game,
  g_demo,
  hu_stuff,
  xn_strings,
  info,
  info_h,
  m_rnd,
  m_fixed,
  m_cheat,
  mt_utils,
  p_tick,
  p_pspr_h,
  p_local,
  p_mobj_h,
  p_setup,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  r_defs,
  r_data,
  r_draw,
  r_main,
  s_sound,
  sounddata,
  v_data,
  v_video,
  w_wad,
  z_zone;

// Private Data

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TStatusBarData = class sealed
  public
    class var
      HealthMarker: integer;
      CPlayer: Pplayer_t;
      playpalette: integer;
      PatchH2BAR: Ppatch_t;
      PatchH2TOP: Ppatch_t;
      PatchLFEDGE: Ppatch_t;
      PatchRTEDGE: Ppatch_t;
      PatchARMCLEAR: Ppatch_t;
      PatchARTICLEAR: Ppatch_t;
      PatchMANACLEAR: Ppatch_t;
      PatchKILLS: Ppatch_t;
      PatchMANAVIAL1: Ppatch_t;
      PatchMANAVIAL2: Ppatch_t;
      PatchMANAVIALDIM1: Ppatch_t;
      PatchMANAVIALDIM2: Ppatch_t;
      PatchMANADIM1: Ppatch_t;
      PatchMANADIM2: Ppatch_t;
      PatchMANABRIGHT1: Ppatch_t;
      PatchMANABRIGHT2: Ppatch_t;
      PatchCHAIN: Ppatch_t;
      PatchSTATBAR: Ppatch_t;
      PatchKEYBAR: Ppatch_t;
      PatchLIFEGEM: Ppatch_t;
      PatchSELECTBOX: Ppatch_t;
      PatchINumbers: array[0..9] of Ppatch_t;
      PatchNEGATIVE: Ppatch_t;
      PatchSmNumbers: array[0..9] of Ppatch_t;
      PatchINVBAR: Ppatch_t;
      PatchWEAPONSLOT: Ppatch_t;
      PatchWEAPONFULL: Ppatch_t;
      PatchPIECE1: Ppatch_t;
      PatchPIECE2: Ppatch_t;
      PatchPIECE3: Ppatch_t;
      PatchINVLFGEM1: Ppatch_t;
      PatchINVLFGEM2: Ppatch_t;
      PatchINVRTGEM1: Ppatch_t;
      PatchINVRTGEM2: Ppatch_t;
      FontBNumBase: integer;
      SpinFlylump: integer;
      SpinMinotaurLump: integer;
      SpinSpeedLump: integer;
      SpinDefenseLump: integer;
      lmp_useartia: integer;
      lmp_keyslot1: integer;
      lmp_armslot1: integer;
      sb_topoffset: integer;
      hitCenterFrame: boolean;
      sb_palette: integer;
      cheat_mus: cheatseq_t;
      cheat_iddqd: cheatseq_t;
      cheat_quicken: cheatseq_t;
      cheat_satan: cheatseq_t;
      cheat_ammo: cheatseq_t;
      cheat_ammonokey: cheatseq_t;
      cheat_noclip: cheatseq_t;
      cheat_commercial_noclip: cheatseq_t;
      cheat_casper: cheatseq_t;
      cheat_skel: cheatseq_t;
      cheat_ponce: cheatseq_t;
      cheat_noise: cheatseq_t;

      cheat_powerup: array[0..6] of cheatseq_t;

      cheat_clev: cheatseq_t;
      cheat_mypos: cheatseq_t;
      cheat_massacre: cheatseq_t;
      cheat_kitty: cheatseq_t;
      cheat_rambo: cheatseq_t;
      cheat_nra: cheatseq_t;
    const
      // Typed constant the unit writes: the same data as the old variable with a value (issue #277)
      sb_gamma: integer = -1;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusBarLocalRoutines = class sealed
  public
    class function SB_CmdCheckPlayerStatus: boolean; static;
    class procedure SB_CmdGod; static;
    class procedure SB_CmdIddqd; static;
    class procedure SB_CmdLowGravity; static;
    class procedure SB_CmdIDFA; static;
    class procedure SB_CmdIDKFA; static;
    class procedure SB_CmdSkel; static;
    class procedure SB_CmdIDDT; static;
    class procedure SB_CmdIDNoClip; static;
    class procedure SB_CmdMassacre; static;
    class procedure SB_CmdPonce; static;
    class procedure SB_CmdPig; static;
    class procedure SB_CmdChangeClass(const AParm: string); static;
    class procedure SB_CmdCheatSoundFunc; static;
    class procedure SB_GiveArtifacts(AArti: artitype_t; ANum: integer); static;
    class procedure SB_CmdGimme(const AArt: string; const ANum: string); static;
    class procedure SB_DrawPatch(const AX, AY: integer; APatch: Ppatch_t); overload; static;
    class procedure SB_DrawPatch(const AX, AY: integer; const APatchname: string); overload; static;
    class procedure SB_DrINumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_DrRedINumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_DrBNumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_DrSmallNumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_WriteText(AX, AY: integer; const A_string: string); static;
    class procedure SB_DrawSoundInfo; static;
    class procedure SB_DrawAnimatedIcons; static;
    class procedure SB_DrawCommonBar; static;
    class procedure SB_DrawWeaponPieces; static;
    class procedure SB_DrawMainBar; static;
    class procedure SB_DrawInventoryBar; static;
    class procedure SB_DrawKeyBar; static;
    class procedure SB_DrawFullScreenStuff; static;
  end;

//==============================================================================
// SB_CmdCheckPlayerStatus
//
// Commands
//
//==============================================================================
class function TStatusBarLocalRoutines.SB_CmdCheckPlayerStatus: boolean;
begin
  if (not Assigned(TStatusBarData.CPlayer)) or (not Assigned(TStatusBarData.CPlayer.mo)) or (not Assigned(TStatusBarData.CPlayer.mo)) or
     (TGameSession.GameState <> GS_LEVEL) or TGameSession.DemoPlayback or TGameSession.NetGame then
  begin
    TDelphiRoutines.printf('You can''t specify the command at this time.'#13#10);
    result := false;
  end
  else
    result := true;
end;

//==============================================================================
//
// SB_CmdGod
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdGod;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if TStatusBarData.CPlayer.playerstate <> PST_DEAD then
  begin
    TStatusBarData.CPlayer.cheats := TStatusBarData.CPlayer.cheats xor CF_GODMODE;
    if TStatusBarData.CPlayer.cheats and CF_GODMODE <> 0 then
    begin
      TStatusBarData.CPlayer.health := TInterRoutines.P_MaxPlayerHealth(TStatusBarData.CPlayer);

      if Assigned(TStatusBarData.CPlayer.mo) then
        TStatusBarData.CPlayer.mo.health := TStatusBarData.CPlayer.health;

      TStatusBarData.CPlayer._message := ShortString(THexenTexts.TXT_CHEATGODON);
    end
    else
      TStatusBarData.CPlayer._message := ShortString(THexenTexts.TXT_CHEATGODOFF);
  end
  else
  begin
    TConsoleCommandRoutines.C_ExecuteCmd('closeconsole');
    TStatusBarData.CPlayer.playerstate := PST_REBORN;
  end;
end;

//==============================================================================
//
// SB_CmdIddqd
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdIddqd;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if TStatusBarData.CPlayer.mo.health >= 0 then
  begin
    TInteractionRoutines.P_DamageMobj(TStatusBarData.CPlayer.mo, nil, TStatusBarData.CPlayer.mo, 10000);
    TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_CHEATIDDQD, true);
  end;
end;

//==============================================================================
//
// SB_CmdLowGravity
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdLowGravity;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.CPlayer.cheats := TStatusBarData.CPlayer.cheats xor CF_LOWGRAVITY;
  if TStatusBarData.CPlayer.cheats and CF_LOWGRAVITY <> 0 then
    TStatusBarData.CPlayer._message := THexenTexts.STSTR_LGON
  else
    TStatusBarData.CPlayer._message := ShortString(THexenTexts.STSTR_LGOFF);
end;

//==============================================================================
//
// SB_CmdIDFA
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdIDFA;
var
  LI: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  for LI := 0 to Ord(NUMARMOR) - 1 do
    TStatusBarData.CPlayer.armorpoints[LI] := TInterGameRules.ArmorIncrement[Ord(TStatusBarData.CPlayer._class), LI];

  for LI := 0 to Ord(NUMWEAPONS) - 1 do
    TStatusBarData.CPlayer.weaponowned[LI] := true;

  for LI := 0 to Ord(NUMMANA) - 1 do
    TStatusBarData.CPlayer.mana[LI] := TGameDefState.MAX_MANA;

  TStatusBarData.CPlayer._message := ShortString(THexenTexts.TXT_CHEATWEAPONS);
end;

//==============================================================================
//
// SB_CmdIDKFA
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdIDKFA;
var
  LI: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  for LI := 0 to Ord(NUMARMOR) - 1 do
    TStatusBarData.CPlayer.armorpoints[LI] := TInterGameRules.ArmorIncrement[Ord(TStatusBarData.CPlayer._class), LI];

  for LI := 0 to Ord(NUMWEAPONS) - 1 do
    TStatusBarData.CPlayer.weaponowned[LI] := true;

  for LI := 0 to Ord(NUMMANA) - 1 do
    TStatusBarData.CPlayer.mana[LI] := TGameDefState.MAX_MANA;

  TStatusBarData.CPlayer.keys := 2047;

  TStatusBarData.CPlayer._message := ShortString(THexenTexts.TXT_CHEATWEAPONS);
end;

//==============================================================================
//
// SB_CmdSkel
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdSkel;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.CPlayer.keys := 2047;
  TStatusBarData.CPlayer._message := ShortString(THexenTexts.TXT_CHEATKEYS);
end;

//==============================================================================
//
// SB_CmdIDDT
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdIDDT;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  TAutomapRoutines.am_cheating := (TAutomapRoutines.am_cheating + 1) mod 3;
end;

//==============================================================================
//
// SB_CmdIDNoClip
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdIDNoClip;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.CPlayer.cheats := TStatusBarData.CPlayer.cheats xor CF_NOCLIP;

  if TStatusBarData.CPlayer.cheats and CF_NOCLIP <> 0 then
    TStatusBarData.CPlayer._message := THexenTexts.STSTR_NCON
  else
    TStatusBarData.CPlayer._message := ShortString(THexenTexts.STSTR_NCOFF);
end;

//==============================================================================
//
// SB_CmdMassacre
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdMassacre;
var
  LCount: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  LCount := THexenMonsterActions.P_Massacre;
  TStatusBarData.CPlayer._message := ShortString(TDelphiRoutines.itoa(LCount) + ' ' + THexenTexts.TXT_CHEATMASSACRE);
end;

//==============================================================================
//
// SB_CmdPonce
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdPonce;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  TStatusBarData.CPlayer.health := TInterRoutines.P_MaxPlayerHealth(TStatusBarData.CPlayer);
  if Assigned(TStatusBarData.CPlayer.mo) then
    TStatusBarData.CPlayer.mo.health := TStatusBarData.CPlayer.health;

  TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_CHEATHEALTH, false);
end;

//==============================================================================
//
// SB_CmdPig
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdPig;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if TStatusBarData.CPlayer.morphTics > 0 then
    TUserRoutines.P_UndoPlayerMorph(TStatusBarData.CPlayer)
  else
     TInterRoutines.P_MorphPlayer(TStatusBarData.CPlayer);
  TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_CHEATPIG, true);
end;

//==============================================================================
//
// SB_CmdChangeClass
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdChangeClass(const AParm: string);
var
  LI: integer;
  L_class: integer;
  LCl: string;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if TStatusBarData.CPlayer.morphTics > 0 then
  begin // don't change class if the player is morphed
    exit;
  end;

  LCl := TDelphiRoutines.strupper(AParm);
  if LCl = 'FIGHTER' then
    L_class := Ord(PCLASS_FIGHTER)
  else if LCl = 'CLERIC' then
    L_class := Ord(PCLASS_CLERIC)
  else if LCl = 'MAGE' then
    L_class := Ord(PCLASS_MAGE)
  else
  begin
    L_class := TDelphiRoutines.atoi(LCl, -1);
    if (L_class < 0) or (L_class > 2) then
    begin
      TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, 'INVALID PLAYER CLASS: ' + AParm, true);
      exit;
    end;
  end;

  TStatusBarData.CPlayer._class := pclass_t(L_class);
  for LI := 0 to Ord(NUMARMOR) - 1 do
    TStatusBarData.CPlayer.armorpoints[LI] := 0;

  TGameSession.PlayerClass[TGameSession.ConsolePlayer] := pclass_t(L_class);
  THexenWeaponActions.P_PostMorphWeapon(TStatusBarData.CPlayer, WP_FIRST);
  TStatusBarRoutines.SB_SetClassData;
end;

//==============================================================================
//
// SB_CmdCheatSoundFunc
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdCheatSoundFunc;
begin
  TStatusBarRoutines.DebugSound := not TStatusBarRoutines.DebugSound;
  if TStatusBarRoutines.DebugSound then
    TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_CHEATSOUNDON, true)
  else
    TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_CHEATSOUNDOFF, true);
end;

//==============================================================================
//
// SB_GiveArtifacts
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_GiveArtifacts(AArti: artitype_t; ANum: integer);
var
  LI: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  for LI := 0 to ANum - 1 do
    TInterRoutines.P_GiveArtifact(TStatusBarData.CPlayer, AArti, nil);
end;

//==============================================================================
//
// SB_CmdGimme
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdGimme(const AArt: string; const ANum: string);
var
  LNarti: integer;
  LSarti: string;
  LArti: artitype_t;
  LHowmany: integer;
  LI: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if ANum = '' then
  begin
    if TDelphiRoutines.strlower(AArt) = 'all' then
    begin
      for LI := Ord(arti_none) + 1 to arti_firstpuzzitem - 1 do
        SB_GiveArtifacts(artitype_t(LI), TInterGameRules.p_maxartifacts);
      TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_ARTIALL);
    end
    else if TDelphiRoutines.strlower(AArt) = 'puzzle' then
    begin
      for LI := arti_firstpuzzitem to Ord(NUMARTIFACTS) - 1 do
        SB_GiveArtifacts(artitype_t(LI), TInterGameRules.p_maxartifacts);
      TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.TXT_ARTIALLPUZZLE);
    end
    else
    begin
      TDelphiRoutines.printf('Usage is:'#13#10);
      TDelphiRoutines.printf('  gimme (artifact) (number)'#13#10);
      TDelphiRoutines.printf('    artifacts:'#13#10);
      TDelphiRoutines.printf('      invulnerability (0)'#13#10);
      TDelphiRoutines.printf('      health (1)'#13#10);
      TDelphiRoutines.printf('      superhealth (2)'#13#10);
      TDelphiRoutines.printf('      healingradius (3)'#13#10);
      TDelphiRoutines.printf('      summon (4)'#13#10);
      TDelphiRoutines.printf('      torch (5)'#13#10);
      TDelphiRoutines.printf('      egg (6)'#13#10);
      TDelphiRoutines.printf('      fly (7)'#13#10);
      TDelphiRoutines.printf('      blastradius (8)'#13#10);
      TDelphiRoutines.printf('      poisonbag (9)'#13#10);
      TDelphiRoutines.printf('      teleportother (10)'#13#10);
      TDelphiRoutines.printf('      speed (11)'#13#10);
      TDelphiRoutines.printf('      boostmana (12)'#13#10);
      TDelphiRoutines.printf('      boostarmor (13)'#13#10);
      TDelphiRoutines.printf('      teleport (14)'#13#10);
      TDelphiRoutines.printf('    number: (1..%d)'#13#10, [TInterGameRules.p_maxartifacts]);
      TDelphiRoutines.printf('      all (no number required)'#13#10);
      TDelphiRoutines.printf('      puzzle (no number required)'#13#10);
    end;
    exit;
  end;
  LNarti := TDelphiRoutines.atoi(AArt, -1);
  if LNarti in [0..arti_firstpuzzitem - 2] then
    LArti := artitype_t(LNarti + 1)
  else
  begin
    LSarti := TDelphiRoutines.strlower(AArt);
    if LSarti = 'invulnerability' then
      LArti := arti_invulnerability
    else if LSarti = 'health' then
      LArti := arti_health
    else if LSarti = 'superhealth' then
      LArti := arti_superhealth
    else if LSarti = 'healingradius' then
      LArti := arti_healingradius
    else if LSarti = 'summon' then
      LArti := arti_summon
    else if LSarti = 'torch' then
      LArti := arti_torch
    else if LSarti = 'egg' then
      LArti := arti_egg
    else if LSarti = 'fly' then
      LArti := arti_fly
    else if LSarti = 'blastradius' then
      LArti := arti_blastradius
    else if LSarti = 'poisonbag' then
      LArti := arti_poisonbag
    else if LSarti = 'teleportother' then
      LArti := arti_teleportother
    else if LSarti = 'speed' then
      LArti := arti_speed
    else if LSarti = 'boostmana' then
      LArti := arti_boostmana
    else if LSarti = 'boostarmor' then
      LArti := arti_boostarmor
    else if LSarti = 'teleport' then
      LArti := arti_teleport
    else
    begin
      TDelphiRoutines.printf('Bad artifact: %s'#13#10, [AArt]);
      exit;
    end;
  end;

  if ANum <> '' then
  begin
    LHowmany := TDelphiRoutines.atoi(ANum, -1);
    if (LHowmany < 1) or (LHowmany > TInterGameRules.p_maxartifacts) then
    begin
      TDelphiRoutines.printf('Bad number of artifacts: %s'#13#10, [ANum]);
      TDelphiRoutines.printf('please specify a number in range (1..%d)'#13#10, [TInterGameRules.p_maxartifacts]);
      exit;
    end;
  end
  else
    LHowmany := 1;

  SB_GiveArtifacts(LArti, LHowmany);
  TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THexenTexts.artifactMessages[Ord(LArti)]);
end;

const
// Massive bunches of cheat shit
//  to keep it from being easy to figure them out.
// Yeah, right...
  cheat_mus_seq: array[0..8] of AnsiChar = (
    Chr($b2), Chr($26), Chr($b6), Chr($ae), Chr($ea),
    Chr($1),  Chr($0),  Chr($0),  Chr($ff)
  ); // idmus

  cheat_iddqd_seq: array[0..5] of AnsiChar = (
    Chr($b2), Chr($26), Chr($26), Chr($aa), Chr($26),
    Chr($ff)  // iddqd
  );

  cheat_quicken_seq: array[0..7] of AnsiChar = (
    Chr($aa), Chr($ae), Chr($b2), Chr($e2), Chr($f2),
    Chr($a6), Chr($76), Chr($ff)
  );

  cheat_satan_seq: array[0..7] of AnsiChar = (
    Chr($b2), Chr($26), Chr($ea), Chr($a2), Chr($2e), Chr($a2), Chr($76),
    Chr($ff)  // idsatan
  );

  cheat_ammo_seq: array[0..5] of AnsiChar = (
    Chr($b2), Chr($26), Chr($f2), Chr($66), Chr($a2),
    Chr($ff)  // idkfa
  );

  cheat_ammonokey_seq: array[0..4] of AnsiChar = (
    Chr($b2), Chr($26), Chr($66), Chr($a2), Chr($ff) // idfa
  );

  cheat_nra_seq: array[0..3] of AnsiChar = (
    Chr($76), Chr($6a), Chr($a2), Chr($ff) // nra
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

// massacre cheat
  cheat_massacre_seq: array[0..8] of AnsiChar = (
    Chr($b6), Chr($a2), Chr($ea), Chr($ea), Chr($a2),
    Chr($e2), Chr($6a), Chr($a6), Chr($ff) // massacre
  );

// casper cheat
  cheat_casper_seq: array[0..6] of AnsiChar = (
    Chr($e2), Chr($a2), Chr($ea), Chr($2a), Chr($a6),
    Chr($6a), Chr($ff) // casper
  );

// kitty cheat
  cheat_kitty_seq: array[0..5] of AnsiChar = (
    Chr($f2), Chr($b2), Chr($2e), Chr($2e), Chr($ba),
    Chr($ff) // kitty
  );

// rambo cheat
  cheat_rambo_seq: array[0..5] of AnsiChar = (
    Chr($6a), Chr($a2), Chr($b6), Chr($62), Chr($f6),
    Chr($ff) // rambo
  );

// skel cheat
  cheat_skel_seq: array[0..6] of AnsiChar = (
    Chr($b2), Chr($26), Chr($ea), Chr($f2), Chr($a6), Chr($36), Chr($ff) // idskel
  );

// ponce cheat
  cheat_ponce_seq: array[0..5] of AnsiChar = (
    Chr($2a), Chr($f6), Chr($76), Chr($e2), Chr($a6),
    Chr($ff) // ponce
  );

// noise cheat
  cheat_noise_seq: array[0..5] of AnsiChar = (
    Chr($76), Chr($f6), Chr($b2), Chr($ea), Chr($a6),
    Chr($ff) // noise
  );

//==============================================================================
// SB_SetClassData
//
//---------------------------------------------------------------------------
//
// PROC SB_Init
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarRoutines.SB_SetClassData;
var
  L_class: integer;
begin
  L_class := Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]); // original player _class (not pig)
  TStatusBarData.PatchWEAPONSLOT := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('wpslot0') + L_class, PU_STATIC);
  TStatusBarData.PatchWEAPONFULL := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('wpfull0') + L_class, PU_STATIC);
  TStatusBarData.PatchPIECE1 := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('wpiecef1') + L_class, PU_STATIC);
  TStatusBarData.PatchPIECE2 := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('wpiecef2') + L_class, PU_STATIC);
  TStatusBarData.PatchPIECE3 := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('wpiecef3') + L_class, PU_STATIC);
  TStatusBarData.PatchCHAIN := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('chain') + L_class, PU_STATIC);
  if not TGameSession.NetGame then
  begin // single player game uses red life gem (the second gem)
    TStatusBarData.PatchLIFEGEM := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('lifegem') + MAXPLAYERS * L_class + 1, PU_STATIC);
  end
  else
  begin
    TStatusBarData.PatchLIFEGEM := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('lifegem') + MAXPLAYERS * L_class + TGameSession.ConsolePlayer, PU_STATIC);
  end;
end;

//==============================================================================
//
// SB_Init
//
//==============================================================================
class procedure TStatusBarRoutines.SB_Init;
var
  LI: integer;
  LStartLump: integer;
begin
// Now what?
  TStatusBarData.cheat_mus.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_mus_seq);
  TStatusBarData.cheat_mus.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_iddqd.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_iddqd_seq);
  TStatusBarData.cheat_iddqd.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_quicken.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_quicken_seq);
  TStatusBarData.cheat_quicken.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_satan.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_satan_seq);
  TStatusBarData.cheat_satan.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_ammo.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammo_seq);
  TStatusBarData.cheat_ammo.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_ammonokey.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammonokey_seq);
  TStatusBarData.cheat_ammonokey.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_noclip.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_noclip_seq);
  TStatusBarData.cheat_noclip.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_casper.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_casper_seq);
  TStatusBarData.cheat_casper.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_commercial_noclip.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_commercial_noclip_seq);
  TStatusBarData.cheat_commercial_noclip.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_skel.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_skel_seq);
  TStatusBarData.cheat_skel.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_ponce.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ponce_seq);
  TStatusBarData.cheat_ponce.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_noise.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_noise_seq);
  TStatusBarData.cheat_noise.p := TEngineCheatRoutines.get_cheatseq_string(0);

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

  TStatusBarData.cheat_clev.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_clev_seq);
  TStatusBarData.cheat_clev.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_mypos.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_mypos_seq);
  TStatusBarData.cheat_mypos.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_massacre.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_massacre_seq);
  TStatusBarData.cheat_massacre.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_kitty.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_kitty_seq);
  TStatusBarData.cheat_kitty.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_rambo.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_rambo_seq);
  TStatusBarData.cheat_rambo.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_nra.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_nra_seq);
  TStatusBarData.cheat_nra.p := TEngineCheatRoutines.get_cheatseq_string(0);

  TStatusBarData.PatchH2BAR := TWadRoutines.W_CacheLumpName('H2BAR', PU_STATIC);
  TStatusBarData.PatchH2TOP := TWadRoutines.W_CacheLumpName('H2TOP', PU_STATIC);
  TStatusBarData.PatchINVBAR := TWadRoutines.W_CacheLumpName('INVBAR', PU_STATIC);
  TStatusBarData.PatchLFEDGE := TWadRoutines.W_CacheLumpName('LFEDGE', PU_STATIC);
  TStatusBarData.PatchRTEDGE := TWadRoutines.W_CacheLumpName('RTEDGE', PU_STATIC);
  TStatusBarData.PatchSTATBAR := TWadRoutines.W_CacheLumpName('STATBAR', PU_STATIC);
  TStatusBarData.PatchKEYBAR := TWadRoutines.W_CacheLumpName('KEYBAR', PU_STATIC);
  TStatusBarData.PatchSELECTBOX := TWadRoutines.W_CacheLumpName('SELECTBO', PU_STATIC);
  TStatusBarData.PatchARTICLEAR := TWadRoutines.W_CacheLumpName('ARTICLS', PU_STATIC);
  TStatusBarData.PatchARMCLEAR := TWadRoutines.W_CacheLumpName('ARMCLS', PU_STATIC);
  TStatusBarData.PatchMANACLEAR := TWadRoutines.W_CacheLumpName('MANACLS', PU_STATIC);
  TStatusBarData.PatchMANAVIAL1 := TWadRoutines.W_CacheLumpName('MANAVL1', PU_STATIC);
  TStatusBarData.PatchMANAVIAL2 := TWadRoutines.W_CacheLumpName('MANAVL2', PU_STATIC);
  TStatusBarData.PatchMANAVIALDIM1 := TWadRoutines.W_CacheLumpName('MANAVL1D', PU_STATIC);
  TStatusBarData.PatchMANAVIALDIM2 := TWadRoutines.W_CacheLumpName('MANAVL2D', PU_STATIC);
  TStatusBarData.PatchMANADIM1 := TWadRoutines.W_CacheLumpName('MANADIM1', PU_STATIC);
  TStatusBarData.PatchMANADIM2 := TWadRoutines.W_CacheLumpName('MANADIM2', PU_STATIC);
  TStatusBarData.PatchMANABRIGHT1 := TWadRoutines.W_CacheLumpName('MANABRT1', PU_STATIC);
  TStatusBarData.PatchMANABRIGHT2 := TWadRoutines.W_CacheLumpName('MANABRT2', PU_STATIC);
  TStatusBarData.PatchINVLFGEM1 := TWadRoutines.W_CacheLumpName('invgeml1', PU_STATIC);
  TStatusBarData.PatchINVLFGEM2 := TWadRoutines.W_CacheLumpName('invgeml2', PU_STATIC);
  TStatusBarData.PatchINVRTGEM1 := TWadRoutines.W_CacheLumpName('invgemr1', PU_STATIC);
  TStatusBarData.PatchINVRTGEM2 := TWadRoutines.W_CacheLumpName('invgemr2', PU_STATIC);

  LStartLump := TWadRoutines.W_GetNumForName('IN0');
  for LI := 0 TO 9 do
    TStatusBarData.PatchINumbers[LI] := TWadRoutines.W_CacheLumpNum(LStartLump + LI, PU_STATIC);

  TStatusBarData.PatchNEGATIVE := TWadRoutines.W_CacheLumpName('NEGNUM', PU_STATIC);
  TStatusBarData.FontBNumBase := TWadRoutines.W_GetNumForName('FONTB16');

  LStartLump := TWadRoutines.W_GetNumForName('SMALLIN0');
  for LI := 0 to 9 do
    TStatusBarData.PatchSmNumbers[LI] := TWadRoutines.W_CacheLumpNum(LStartLump + LI, PU_STATIC);

  TStatusBarData.PlayPalette := TWadRoutines.W_GetNumForName('PLAYPAL');
  TStatusBarData.SpinFlylump := TWadRoutines.W_GetNumForName('SPFLY0');
  TStatusBarData.SpinMinotaurLump := TWadRoutines.W_GetNumForName('SPMINO0');
  TStatusBarData.SpinSpeedLump := TWadRoutines.W_GetNumForName('SPBOOT0');
  TStatusBarData.SpinDefenseLump := TWadRoutines.W_GetNumForName('SPSHLD0');

  TStatusBarData.lmp_useartia := TWadRoutines.W_GetNumForName('useartia');
  TStatusBarData.lmp_keyslot1 := TWadRoutines.W_GetNumForName('keyslot1');
  TStatusBarData.lmp_armslot1 := TWadRoutines.W_GetNumForName('armslot1');

  if TGameSession.DeathMatch <> 0 then
    TStatusBarData.PatchKILLS := TWadRoutines.W_CacheLumpName('KILLS', PU_STATIC);

  SB_SetClassData;

  TConsoleCommandRoutines.C_AddCmd('god, quicken, satan, idsatan', @TStatusBarLocalRoutines.SB_CmdGod);
  TConsoleCommandRoutines.C_AddCmd('iddqd', @TStatusBarLocalRoutines.SB_CmdIddqd);
  TConsoleCommandRoutines.C_AddCmd('nra, givefullammo, rambo, idfa', @TStatusBarLocalRoutines.SB_CmdIDFA);
  TConsoleCommandRoutines.C_AddCmd('lowgravity', @TStatusBarLocalRoutines.SB_CmdLowGravity);
  TConsoleCommandRoutines.C_AddCmd('givefullammoandkeys, idkfa, conan', @TStatusBarLocalRoutines.SB_CmdIDKFA);
  TConsoleCommandRoutines.C_AddCmd('iddt', @TStatusBarLocalRoutines.SB_CmdIDDT);
  TConsoleCommandRoutines.C_AddCmd('kitty, casper, idspispopd, idclip', @TStatusBarLocalRoutines.SB_CmdIDNoClip);
  TConsoleCommandRoutines.C_AddCmd('massacre', @TStatusBarLocalRoutines.SB_CmdMassacre);
  TConsoleCommandRoutines.C_AddCmd('gimme', @TStatusBarLocalRoutines.SB_CmdGimme);
  TConsoleCommandRoutines.C_AddCmd('skel, locksmith, idskel', @TStatusBarLocalRoutines.SB_CmdSkel);
  TConsoleCommandRoutines.C_AddCmd('ponce, clubmed', @TStatusBarLocalRoutines.SB_CmdPonce);
  TConsoleCommandRoutines.C_AddCmd('noise, debugsound', @TStatusBarLocalRoutines.SB_CmdCheatSoundFunc);
  TConsoleCommandRoutines.C_AddCmd('deliverance', @TStatusBarLocalRoutines.SB_CmdPig);
  TConsoleCommandRoutines.C_AddCmd('shadowcaster, changeplayerclass', @TStatusBarLocalRoutines.SB_CmdChangeClass);

end;

//---------------------------------------------------------------------------
//
// PROC SB_Ticker
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarRoutines.SB_Ticker;
var
  LDelta: integer;
  LCurHealth: integer;
begin
  LCurHealth := TGameSession.Players[TGameSession.ConsolePlayer].mo.health;
  if LCurHealth < 0 then
    LCurHealth := 0;

  if LCurHealth < TStatusBarData.HealthMarker then
  begin
    LDelta := (TStatusBarData.HealthMarker - LCurHealth) div 4;
    if LDelta < 1 then
      LDelta := 1
    else if LDelta > 8 then
      LDelta := 8;
    TStatusBarData.HealthMarker := TStatusBarData.HealthMarker - LDelta;
  end
  else if LCurHealth > TStatusBarData.HealthMarker then
  begin
    LDelta := (LCurHealth - TStatusBarData.HealthMarker) div 4;
    if LDelta < 1 then
      LDelta := 1
    else if LDelta > 8 then
      LDelta := 8;
    TStatusBarData.HealthMarker := TStatusBarData.HealthMarker + LDelta;
  end;
end;

//==============================================================================
//
// SB_DrawPatch
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawPatch(const AX, AY: integer; APatch: Ppatch_t);
var
  LToffs: integer;
begin
  LToffs := AY - APatch.topoffset;
  if LToffs < TStatusBarData.sb_topoffset then
    TStatusBarData.sb_topoffset := LToffs;
  if TStatusBarData.sb_topoffset < 0 then
    TStatusBarData.sb_topoffset := 0;

  TVideoRoutines.V_DrawPatch(AX, AY, SCN_SB, APatch, false);
end;

//==============================================================================
//
// SB_DrawPatch
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawPatch(const AX, AY: integer; const APatchname: string);
var
  LToffs: integer;
  LPatch: Ppatch_t;
begin
  LPatch := TWadRoutines.W_CacheLumpName(APatchname, PU_STATIC);

  LToffs := AY + LPatch.topoffset;
  if LToffs < TStatusBarData.sb_topoffset then
    TStatusBarData.sb_topoffset := LToffs;

  if AY < TStatusBarData.sb_topoffset then
    TStatusBarData.sb_topoffset := AY;

  TVideoRoutines.V_DrawPatch(AX, AY, SCN_SB, LPatch, false);

  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
end;

//==============================================================================
//
// SB_DrINumber
//
// Draws a three digit number.
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrINumber(AVal: integer; AX, AY: integer);
var
  LPatch: Ppatch_t;
  LOldval: integer;
begin
  LOldval := AVal;
  if AVal < 0 then
  begin
    AVal := -AVal;
    if AVal > 99 then
      AVal := 99;
    if AVal > 9 then
    begin
      LPatch := TStatusBarData.PatchINumbers[AVal div 10];
      SB_DrawPatch(AX + 8, AY, LPatch);
      SB_DrawPatch(AX, AY, TStatusBarData.PatchNEGATIVE);
    end
    else
    begin
      SB_DrawPatch(AX + 8, AY, TStatusBarData.PatchNEGATIVE);
    end;
    AVal := AVal mod 10;
    LPatch := TStatusBarData.PatchINumbers[AVal];
    SB_DrawPatch(AX + 16, AY, LPatch);
    exit;
  end;
  if AVal > 99 then
  begin
    LPatch := TStatusBarData.PatchINumbers[AVal div 100];
    SB_DrawPatch(AX, AY, LPatch);
  end;
  AVal := AVal mod 100;
  if (AVal > 9) or (LOldval > 99) then
  begin
    LPatch := TStatusBarData.PatchINumbers[AVal div 10];
    SB_DrawPatch(AX + 8, AY, LPatch);
  end;
  AVal := AVal mod 10;
  LPatch := TStatusBarData.PatchINumbers[AVal];
  SB_DrawPatch(AX + 16, AY, LPatch);
end;

//==============================================================================
//
// SB_DrRedINumber
//
// Draws a three digit number using the red font
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrRedINumber(AVal: integer; AX, AY: integer);
var
  LPatch: Ppatch_t;
  LOldval: integer;
begin
  LOldval := AVal;
  if AVal < 0 then
    AVal := 0;
  if AVal > 99 then
  begin
    LPatch := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('inred0') + AVal div 100, PU_CACHE);
    SB_DrawPatch(AX, AY, LPatch);
  end;
  AVal := AVal mod 100;
  if (AVal > 9) or (LOldval > 99) then
  begin
    LPatch := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('inred0') + AVal div 10, PU_CACHE);
    SB_DrawPatch(AX + 8, AY, LPatch);
  end;
  AVal := AVal mod 10;
  LPatch := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('inred0') + AVal, PU_CACHE);
  SB_DrawPatch(AX + 16, AY, LPatch);
end;

//==============================================================================
//
// SB_DrBNumber
//
// Draws a three digit number using FontB
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrBNumber(AVal: integer; AX, AY: integer);
var
  LPatch: Ppatch_t;
  LXpos: integer;
  LOldval: integer;
begin
  LOldval := AVal;
  LXpos := AX;
  if AVal < 0 then
    AVal := 0;
  if AVal > 99 then
  begin
    LPatch := TWadRoutines.W_CacheLumpNum(TStatusBarData.FontBNumBase + AVal div 100, PU_CACHE);
    SB_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, LPatch); // V_DrawShadowedPatch
  end;
  AVal := AVal mod 100;
  LXpos := LXpos + 12;
  if (AVal > 9) or (LOldval > 99) then
  begin
    LPatch := TWadRoutines.W_CacheLumpNum(TStatusBarData.FontBNumBase + AVal div 10, PU_CACHE);
    SB_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, LPatch); // V_DrawShadowedPatch
  end;
  AVal := AVal mod 10;
  LXpos := LXpos + 12;
  LPatch := TWadRoutines.W_CacheLumpNum(TStatusBarData.FontBNumBase + AVal, PU_CACHE);
  SB_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, LPatch); // V_DrawShadowedPatch
end;

//==============================================================================
//
// SB_DrSmallNumber
//
// Draws a small two digit number.
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrSmallNumber(AVal: integer; AX, AY: integer);
var
  LPatch: Ppatch_t;
begin
  if AVal <= 0 then
    exit;

  if AVal > 999 then
    AVal := AVal mod 1000;

  if AVal > 99 then
  begin
    LPatch := TStatusBarData.PatchSmNumbers[AVal div 100];
    SB_DrawPatch(AX, AY, LPatch);
    LPatch := TStatusBarData.PatchSmNumbers[(AVal mod 100) div 10];
    SB_DrawPatch(AX + 4, AY, LPatch);
  end
  else if AVal > 9 then
  begin
    LPatch := TStatusBarData.PatchSmNumbers[AVal div 10];
    SB_DrawPatch(AX + 4, AY, LPatch);
  end;
  AVal := AVal mod 10;
  LPatch := TStatusBarData.PatchSmNumbers[AVal];
  SB_DrawPatch(AX + 8, AY, LPatch);
end;

//==============================================================================
// SB_WriteText
//
//      Write a string using the hu_font
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_WriteText(AX, AY: integer; const A_string: string);
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
begin
  LLen := Length(A_string);
  if LLen = 0 then
    exit;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(A_string[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 12;
      continue;
    end;

    LC := Ord(TDelphiRoutines.toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := THudRoutines.hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;
    SB_DrawPatch(LCx, LCy, THudRoutines.hu_font[LC]);
    LCx := LCx + LW;
  end;
end;

//---------------------------------------------------------------------------
//
// PROC SB_DrawSoundInfo
//
// Displays sound debugging information.
//
//---------------------------------------------------------------------------

const
  si_xpos: array[0..6] of integer = (1, 72, 110, 156, 200, 250, 280);

//==============================================================================
//
// SB_DrawSoundInfo
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawSoundInfo;
var
  LI: integer;
  LS: soundinfo_t;
  LC: Pchaninfo_t;
  LTxt: string;
  LX, LY: integer;
begin
  if TTickState.LevelTime and 16 <> 0 then
    SB_WriteText(si_xPos[0], 20, '*** SOUND DEBUG INFO ***');

  TSoundRoutines.S_GetChannelInfo(@LS);
  if LS.numchannels = 0 then
    exit;

  SB_WriteText(si_xPos[0], 30, 'NAME');
  SB_WriteText(si_xPos[1], 30, 'MO.T');
  SB_WriteText(si_xPos[2], 30, 'MO.X');
  SB_WriteText(si_xPos[3], 30, 'MO.Y');
  SB_WriteText(si_xPos[4], 30, 'ID');
  SB_WriteText(si_xPos[5], 30, 'PRI');
  SB_WriteText(si_xPos[6], 30, 'DIST');
  for LI := 0 to LS.numchannels - 1 do
  begin
    LC := @LS.chan[LI];
    LX := 0;
    LY := 40 + LI * 10;
    if not Assigned(LC.mo) then
    begin // Channel is unused
      SB_WriteText(si_xPos[0], LY, '------');
      continue;
    end;
    SB_WriteText(si_xPos[LX], LY, TDelphiRoutines.strupper(LC.name));
    inc(LX);
    TDelphiRoutines.sprintf(LTxt, '%d', [LC.mo._type]);
    SB_WriteText(si_xPos[LX], LY, LTxt);
    inc(LX);
    TDelphiRoutines.sprintf(LTxt, '%d', [LC.mo.x div FRACUNIT]);
    SB_WriteText(si_xPos[LX], LY, LTxt);
    inc(LX);
    TDelphiRoutines.sprintf(LTxt, '%d', [LC.mo.y div FRACUNIT]);
    SB_WriteText(si_xPos[LX], LY, LTxt);
    inc(LX);
    TDelphiRoutines.sprintf(LTxt, '%d', [LC.id]);
    SB_WriteText(si_xPos[LX], LY, LTxt);
    inc(LX);
    TDelphiRoutines.sprintf(LTxt, '%d', [LC.priority]);
    SB_WriteText(si_xPos[LX], LY, LTxt);
    inc(LX);
    TDelphiRoutines.sprintf(LTxt, '%d', [LC.distance]);
    SB_WriteText(si_xPos[LX], LY, LTxt);
  end;
end;

//---------------------------------------------------------------------------
//
// PROC SB_Drawer
//
//---------------------------------------------------------------------------

const
  patcharti: array[0..32] of string = (
    'ARTIBOX',  // none
    'ARTIINVU', // invulnerability
    'ARTIPTN2', // health
    'ARTISPHL', // superhealth
    'ARTIHRAD', // healing radius
    'ARTISUMN', // summon maulator
    'ARTITRCH', // torch
    'ARTIPORK', // egg
    'ARTISOAR', // fly
    'ARTIBLST', // blast radius
    'ARTIPSBG', // poison bag
    'ARTITELO', // teleport other
    'ARTISPED', // speed
    'ARTIBMAN', // boost mana
    'ARTIBRAC', // boost armor
    'ARTIATLP', // teleport
    'ARTISKLL', // arti_puzzskull
    'ARTIBGEM', // arti_puzzgembig
    'ARTIGEMR', // arti_puzzgemred
    'ARTIGEMG', // arti_puzzgemgreen1
    'ARTIGMG2', // arti_puzzgemgreen2
    'ARTIGEMB', // arti_puzzgemblue1
    'ARTIGMB2', // arti_puzzgemblue2
    'ARTIBOK1', // arti_puzzbook1
    'ARTIBOK2', // arti_puzzbook2
    'ARTISKL2', // arti_puzzskull2
    'ARTIFWEP', // arti_puzzfweapon
    'ARTICWEP', // arti_puzzcweapon
    'ARTIMWEP', // arti_puzzmweapon
    'ARTIGEAR', // arti_puzzgear1
    'ARTIGER2', // arti_puzzgear2
    'ARTIGER3', // arti_puzzgear3
    'ARTIGER4'  // arti_puzzgear4
  );

//
// SB_DrawAnimatedIcons
//

//==============================================================================
//
// SB_DrawAnimatedIcons
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawAnimatedIcons;
var
  LFrame: integer;
begin
  TStatusBarRoutines.sbiconsactive := false;
  // Wings of wrath
  if TStatusBarData.CPlayer.powers[Ord(pw_flight)] > 0 then
  begin
    if (TStatusBarData.CPlayer.powers[Ord(pw_flight)] > BLINKTHRESHOLD) or
       (TStatusBarData.CPlayer.powers[Ord(pw_flight)] and 16 = 0) then
    begin
      LFrame := (TTickState.LevelTime div 3) and 15;
      if TStatusBarData.CPlayer.mo.flags2 and MF2_FLY <> 0 then
      begin
        if TStatusBarData.hitCenterFrame and (LFrame <> 15) and (LFrame <> 0) then
        begin
          SB_DrawPatch(20, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinFlylump + 15, PU_CACHE));
          TStatusBarRoutines.sbiconsactive := true;
        end
        else
        begin
          SB_DrawPatch(20, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinFlylump + LFrame, PU_CACHE));
          TStatusBarRoutines.sbiconsactive := true;
          TStatusBarData.hitCenterFrame := false;
        end;
      end
      else
      begin
        if not TStatusBarData.hitCenterFrame and (LFrame <> 15) and (LFrame <> 0) then
        begin
          SB_DrawPatch(20, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinFlylump + LFrame, PU_CACHE));
          TStatusBarRoutines.sbiconsactive := true;
          TStatusBarData.hitCenterFrame := false;
        end
        else
        begin
          SB_DrawPatch(20, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinFlylump + 15, PU_CACHE));
          TStatusBarRoutines.sbiconsactive := true;
          TStatusBarData.hitCenterFrame := true;
        end;
      end;
    end;
  end;

  // Speed Boots
  if TStatusBarData.CPlayer.powers[Ord(pw_speed)] > 0 then
  begin
    if (TStatusBarData.CPlayer.powers[Ord(pw_speed)] > BLINKTHRESHOLD) or (TStatusBarData.CPlayer.powers[Ord(pw_speed)] and 16 = 0) then
    begin
      LFrame := (TTickState.LevelTime div 3) and 15;
      SB_DrawPatch(60, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinSpeedLump + LFrame, PU_CACHE));
      TStatusBarRoutines.sbiconsactive := true;
    end;
  end;

  // Defensive power
  if TStatusBarData.CPlayer.powers[Ord(pw_invulnerability)] > 0 then
  begin
    if (TStatusBarData.CPlayer.powers[Ord(pw_invulnerability)] > BLINKTHRESHOLD) or (TStatusBarData.CPlayer.powers[Ord(pw_invulnerability)] and 16 = 0) then
    begin
      LFrame := (TTickState.LevelTime div 3) and 15;
      SB_DrawPatch(260, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinDefenseLump + LFrame, PU_CACHE));
      TStatusBarRoutines.sbiconsactive := true;
    end;
  end;

  // Minotaur Active
  if TStatusBarData.CPlayer.powers[Ord(pw_minotaur)] > 0 then
  begin
    if (TStatusBarData.CPlayer.powers[Ord(pw_minotaur)] > BLINKTHRESHOLD) or (TStatusBarData.CPlayer.powers[Ord(pw_minotaur)] and 16 = 0) then
    begin
      LFrame := (TTickState.LevelTime div 3) and 15;
      SB_DrawPatch(300, 19, TWadRoutines.W_CacheLumpNum(TStatusBarData.SpinMinotaurLump + LFrame, PU_CACHE));
      TStatusBarRoutines.sbiconsactive := true;
    end;
  end;
end;

//
// SB_PaletteFlash
//
// Sets the new palette based upon the current values of
// consoleplayer.damagecount and consoleplayer.bonuscount.
//

//==============================================================================
//
// SB_PaletteFlash
//
//==============================================================================
class procedure TStatusBarRoutines.SB_PaletteFlash(AForceChange: boolean);
var
  LPalette: integer;
  LPal: PByteArray;
begin
  if AForceChange then
  begin
    TStatusBarData.sb_palette := -1;
  end;

  if TGameSession.GameState = GS_LEVEL then
  begin
    TStatusBarData.CPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];
    if TStatusBarData.CPlayer.poisoncount > 0 then
    begin
      LPalette := TDelphiRoutines._SHR3(TStatusBarData.CPlayer.poisoncount + 7);
      if LPalette >= NUMPOISONPALS then
      begin
        LPalette := NUMPOISONPALS - 1;
      end;
      LPalette := LPalette + STARTPOISONPALS;
    end
    else if TStatusBarData.CPlayer.damagecount > 0 then
    begin
      LPalette := TDelphiRoutines._SHR3(TStatusBarData.CPlayer.damagecount + 7);
      if LPalette >= NUMREDPALS then
      begin
        LPalette := NUMREDPALS - 1;
      end;
      LPalette := LPalette + STARTREDPALS;
    end
    else if TStatusBarData.CPlayer.bonuscount > 0 then
    begin
      LPalette := TDelphiRoutines._SHR3(TStatusBarData.CPlayer.bonuscount + 7);
      if LPalette >= NUMBONUSPALS then
      begin
        LPalette := NUMBONUSPALS - 1;
      end;
      LPalette := LPalette + STARTBONUSPALS;
    end
    else if TStatusBarData.CPlayer.mo.flags2 and MF2_ICEDAMAGE <> 0 then
    begin // Frozen player
      LPalette := STARTICEPAL;
    end
    else
    begin
      LPalette := 0;
    end;
  end
  else
  begin
    LPalette := 0;
  end;
  if (LPalette <> TStatusBarData.sb_palette) or (TVideoRoutines.usegamma <> TStatusBarData.sb_gamma) then
  begin
    TStatusBarData.sb_palette := LPalette;
    TStatusBarData.sb_gamma := TVideoRoutines.usegamma;
    TVideoRoutines.V_SelectRendererPalette(LPalette);
    LPal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    TVideoRoutines.V_SetDisplayPalette(@LPal[LPalette * 768]);
    TVideoRoutines.V_SetPalette(@LPal[LPalette * 768]);
    TZoneRoutines.Z_ChangeTag(LPal, PU_CACHE);
  end;
end;

//==============================================================================
//
// SB_DrawCommonBar
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawCommonBar;
var
  LHealthPos: integer;
begin
  SB_DrawPatch(0, 134, TStatusBarData.PatchH2TOP);

  LHealthPos := TStatusBarData.HealthMarker;
  if LHealthPos < 0 then
    LHealthPos := 0
  else if LHealthPos > 100 then
    LHealthPos := 100;
  SB_DrawPatch(28 + (((LHealthPos * 196) div 100) mod 9), 193, TStatusBarData.PatchCHAIN);
  SB_DrawPatch(7 + ((LHealthPos * 11) div 5), 193, TStatusBarData.PatchLIFEGEM);
  SB_DrawPatch(0, 193, TStatusBarData.PatchLFEDGE);
  SB_DrawPatch(277, 193, TStatusBarData.PatchRTEDGE);
end;

//
// SB_DrawWeaponPieces
//

const
  PieceX: array[0..Ord(NUMCLASSES) - 1, 0..2] of integer = (
    (190, 225, 234),
    (190, 212, 225),
    (190, 205, 224),
    (  0,   0,   0) // Pig is never used
  );

//==============================================================================
//
// SB_DrawWeaponPieces
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawWeaponPieces;
begin
  if TStatusBarData.CPlayer.pieces = 7 then
  begin
    SB_DrawPatch(190, 162, TStatusBarData.PatchWEAPONFULL);
    exit;
  end;

  SB_DrawPatch(190, 162, TStatusBarData.PatchWEAPONSLOT);

  if TStatusBarData.CPlayer.pieces and WPIECE1 <> 0 then
  begin
    SB_DrawPatch(PieceX[Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]), 0], 162, TStatusBarData.PatchPIECE1);
  end;
  if TStatusBarData.CPlayer.pieces and WPIECE2 <> 0 then
  begin
    SB_DrawPatch(PieceX[Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]), 1], 162, TStatusBarData.PatchPIECE2);
  end;
  if TStatusBarData.CPlayer.pieces and WPIECE3 <> 0 then
  begin
    SB_DrawPatch(PieceX[Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]), 2], 162, TStatusBarData.PatchPIECE3);
  end;
end;

//==============================================================================
//
// SB_DrawMainBar
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawMainBar;
var
  LI: integer;
  LTemp: integer;
  LManaPatch1, LManaPatch2: Ppatch_t;
  LManaVialPatch1, LManaVialPatch2: Ppatch_t;
begin
  // Ready artifact
  if TStatusBarRoutines.ArtifactFlash > 0 then
  begin
    SB_DrawPatch(144, 160, TStatusBarData.PatchARTICLEAR);
    SB_DrawPatch(148, 164, TWadRoutines.W_CacheLumpNum(TStatusBarData.lmp_useartia + TStatusBarRoutines.ArtifactFlash - 1, PU_CACHE));
    dec(TStatusBarRoutines.ArtifactFlash);
  end
  else
  begin
    SB_DrawPatch(144, 160, TStatusBarData.PatchARTICLEAR);
    if Ord(TStatusBarData.CPlayer.readyArtifact) > 0 then
    begin
      SB_DrawPatch(143, 163, TWadRoutines.W_CacheLumpName(patcharti[Ord(TStatusBarData.CPlayer.readyArtifact)], PU_CACHE));
      if TStatusBarData.CPlayer.inventory[TStatusBarRoutines.inv_ptr].count > 1 then
      begin
        SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[TStatusBarRoutines.inv_ptr].count, 162, 184);
      end;
    end;
  end;

  // Frags
  if TGameSession.DeathMatch <> 0 then
  begin
    LTemp := 0;
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      LTemp := LTemp + TStatusBarData.CPlayer.frags[LI];
    end;
    SB_DrawPatch(38, 162, TStatusBarData.PatchKILLS);
    SB_DrINumber(LTemp, 40, 176);
  end
  else
  begin
    LTemp := TStatusBarData.HealthMarker;
    if LTemp < 0 then
      LTemp := 0
    else if LTemp > 100 then
      LTemp := 100;
    SB_DrawPatch(41, 178, TStatusBarData.PatchARMCLEAR);
    if LTemp >= 25 then
      SB_DrINumber(LTemp, 40, 176)
    else
      SB_DrRedINumber(LTemp, 40, 176);
  end;

  // Mana
  LTemp := TStatusBarData.CPlayer.mana[0];
  SB_DrawPatch(77, 178, TStatusBarData.PatchMANACLEAR);
  SB_DrSmallNumber(LTemp, 79, 181);
  if LTemp = 0 then // Draw Dim Mana icon
    LManaPatch1 := TStatusBarData.PatchMANADIM1
  else
    LManaPatch1 := TStatusBarData.PatchMANABRIGHT1;

  LTemp := TStatusBarData.CPlayer.mana[1];
  SB_DrawPatch(109, 178, TStatusBarData.PatchMANACLEAR);
  SB_DrSmallNumber(LTemp, 111, 181);
  LManaVialPatch1 := Ppatch_t(1); // force a vial update
  if LTemp = 0 then
  begin // Draw Dim Mana icon
    LManaPatch2 := TStatusBarData.PatchMANADIM2;
  end
  else
  begin
    LManaPatch2 := TStatusBarData.PatchMANABRIGHT2;
  end;
  if (Assigned(LManaPatch1)) or (Assigned(LManaPatch2)) or (Assigned(LManaVialPatch1)) then
  begin // Update mana graphics based upon mana count/weapon type
    if TStatusBarData.CPlayer.readyweapon = WP_FIRST then
    begin
      LManaPatch1 := TStatusBarData.PatchMANADIM1;
      LManaPatch2 := TStatusBarData.PatchMANADIM2;
      LManaVialPatch1 := TStatusBarData.PatchMANAVIALDIM1;
      LManaVialPatch2 := TStatusBarData.PatchMANAVIALDIM2;
    end
    else if TStatusBarData.CPlayer.readyweapon = WP_SECOND then
    begin
      if not Assigned(LManaPatch1) then
      begin
        LManaPatch1 := TStatusBarData.PatchMANABRIGHT1;
      end;
      LManaVialPatch1 := TStatusBarData.PatchMANAVIAL1;
      LManaPatch2 := TStatusBarData.PatchMANADIM2;
      LManaVialPatch2 := TStatusBarData.PatchMANAVIALDIM2;
    end
    else if TStatusBarData.CPlayer.readyweapon = WP_THIRD then
    begin
      LManaPatch1 := TStatusBarData.PatchMANADIM1;
      LManaVialPatch1 := TStatusBarData.PatchMANAVIALDIM1;
      if not Assigned(LManaPatch2) then
      begin
        LManaPatch2 := TStatusBarData.PatchMANABRIGHT2;
      end;
      LManaVialPatch2 := TStatusBarData.PatchMANAVIAL2;
    end
    else
    begin
      LManaVialPatch1 := TStatusBarData.PatchMANAVIAL1;
      LManaVialPatch2 := TStatusBarData.PatchMANAVIAL2;
      if not Assigned(LManaPatch1) then
      begin
        LManaPatch1 := TStatusBarData.PatchMANABRIGHT1;
      end;
      if not Assigned(LManaPatch2) then
      begin
        LManaPatch2 := TStatusBarData.PatchMANABRIGHT2;
      end;
    end;
    SB_DrawPatch(77, 164, LManaPatch1);
    SB_DrawPatch(110, 164, LManaPatch2);
    SB_DrawPatch(94, 164, LManaVialPatch1);
    for LI := 165 to 186 - (22 * TStatusBarData.CPlayer.mana[0]) div TGameDefState.MAX_MANA do
    begin
      TVideoDataRoutines.screens[SCN_SB, LI * 320 + 95] := TRendererData.aprox_black;
      TVideoDataRoutines.screens[SCN_SB, LI * 320 + 96] := TRendererData.aprox_black;
      TVideoDataRoutines.screens[SCN_SB, LI * 320 + 97] := TRendererData.aprox_black;
    end;
    SB_DrawPatch(102, 164, LManaVialPatch2);
    for LI := 165 to 186 - (22 * TStatusBarData.CPlayer.mana[1]) div TGameDefState.MAX_MANA do
    begin
      TVideoDataRoutines.screens[SCN_SB, LI * 320 + 103] := TRendererData.aprox_black;
      TVideoDataRoutines.screens[SCN_SB, LI * 320 + 104] := TRendererData.aprox_black;
      TVideoDataRoutines.screens[SCN_SB, LI * 320 + 105] := TRendererData.aprox_black;
    end;
  end;
  // Armor
  LTemp := TInterGameRules.AutoArmorSave[Ord(TStatusBarData.CPlayer._class)] +
          TStatusBarData.CPlayer.armorpoints[Ord(ARMOR_ARMOR)] +
          TStatusBarData.CPlayer.armorpoints[Ord(ARMOR_SHIELD)] +
          TStatusBarData.CPlayer.armorpoints[Ord(ARMOR_HELMET)] +
          TStatusBarData.CPlayer.armorpoints[Ord(ARMOR_AMULET)];
  SB_DrawPatch(255, 178, TStatusBarData.PatchARMCLEAR);
  SB_DrINumber(TEngineFixedRoutines.FixedInt(TEngineFixedRoutines.FixedDiv(LTemp, 5 * FRACUNIT)), 250, 176);
  // Weapon Pieces
  SB_DrawWeaponPieces;
end;

//==============================================================================
//
// SB_DrawInventoryBar
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawInventoryBar;
var
  LI: integer;
  LX: integer;
begin
  LX := TStatusBarRoutines.inv_ptr - TStatusBarRoutines.curpos;
  SB_DrawPatch(38, 162, TStatusBarData.PatchINVBAR);
  for LI := 0 to 6 do
  begin
    if (TStatusBarData.CPlayer.inventorySlotNum > LX + LI) and (TStatusBarData.CPlayer.inventory[LX + LI]._type <> Ord(arti_none)) then
    begin
      SB_DrawPatch(50 + LI * 31, 163, patcharti[TStatusBarData.CPlayer.inventory[LX + LI]._type]);
      if TStatusBarData.CPlayer.inventory[LX + LI].count > 1 then
      begin
        SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[LX + LI].count, 68 + LI * 31, 185);
      end;
    end;
  end;
  SB_DrawPatch(50 + TStatusBarRoutines.curpos * 31, 163, TStatusBarData.PatchSELECTBOX);
  if LX <> 0 then
  begin
    if TTickState.LevelTime and 4 = 0 then
      SB_DrawPatch(42, 163, TStatusBarData.PatchINVLFGEM1)
    else
      SB_DrawPatch(42, 163, TStatusBarData.PatchINVLFGEM2);
  end;
  if TStatusBarData.CPlayer.inventorySlotNum - LX > 7 then
  begin
    if TTickState.LevelTime and 4 = 0 then
      SB_DrawPatch(269, 163, TStatusBarData.PatchINVRTGEM1)
    else
      SB_DrawPatch(269, 163, TStatusBarData.PatchINVRTGEM2);
  end;
end;

//==============================================================================
//
// SB_DrawKeyBar
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawKeyBar;
var
  LI: integer;
  LXPosition: integer;
begin
  LXPosition := 46;
  LI := 0;
  while (LI < Ord(NUMKEYCARDS)) and (LXPosition <= 126) do
  begin
    if TStatusBarData.CPlayer.keys and TDelphiRoutines._SHL(1, LI) <> 0 then
    begin
      SB_DrawPatch(LXPosition, 164, TWadRoutines.W_CacheLumpNum(TStatusBarData.lmp_keyslot1 + LI, PU_CACHE));
      LXPosition := LXPosition + 20;
    end;
    inc(LI);
  end;

  for LI := 0 to Ord(NUMARMOR) - 1 do
  begin
    if TStatusBarData.CPlayer.armorpoints[LI] = 0 then
      continue;

    if TStatusBarData.CPlayer.armorpoints[LI] <= TDelphiRoutines._SHR2(TInterGameRules.ArmorIncrement[Ord(TStatusBarData.CPlayer._class), LI]) then
    begin
//        V_DrawFuzzPatch(150 + 31 * i, 164, W_CacheLumpNum(lmp_armslot1 + i));
      SB_DrawPatch(150 + 31 * LI, 164, TWadRoutines.W_CacheLumpNum(TStatusBarData.lmp_armslot1 + LI, PU_CACHE));
    end
    else if TStatusBarData.CPlayer.armorpoints[LI] <= TDelphiRoutines._SHR1(TInterGameRules.ArmorIncrement[Ord(TStatusBarData.CPlayer._class), LI]) then
    begin
//        V_DrawAltFuzzPatch(150 + 31 * i, 164, W_CacheLumpNum(lmp_armslot1 + i, PU_CACHE);
      SB_DrawPatch(150 + 31 * LI, 164, TWadRoutines.W_CacheLumpNum(TStatusBarData.lmp_armslot1 + LI, PU_CACHE));
    end
    else
    begin
      SB_DrawPatch(150 + 31 * LI, 164, TWadRoutines.W_CacheLumpNum(TStatusBarData.lmp_armslot1 + LI, PU_CACHE));
    end;
  end;
end;

//==============================================================================
//
// SB_DrawFullScreenStuff
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawFullScreenStuff;
var
  LI: integer;
  LX: integer;
  LTemp: integer;
begin
  if TStatusBarData.CPlayer.mo.health > 0 then
  begin
    SB_DrBNumber(TStatusBarData.CPlayer.mo.health, 5, 180);
  end
  else
  begin
    SB_DrBNumber(0, 5, 180);
  end;

  if TGameSession.DeathMatch <> 0 then
  begin
    LTemp := 0;
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
      begin
        LTemp := LTemp + TStatusBarData.CPlayer.frags[LI];
      end;
    end;
    SB_DrINumber(LTemp, 45, 185);
  end;
  if not TStatusBarRoutines.inventory then
  begin
    if Ord(TStatusBarData.CPlayer.readyArtifact) > 0 then
    begin
//      V_DrawFuzzPatch(286, 170, 'ARTIBOX');
      SB_DrawPatch(286, 170, 'ARTIBOX');
      SB_DrawPatch(284, 169, patcharti[Ord(TStatusBarData.CPlayer.readyArtifact)]);
      if TStatusBarData.CPlayer.inventory[TStatusBarRoutines.inv_ptr].count > 1 then
      begin
        SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[TStatusBarRoutines.inv_ptr].count, 302, 192);
      end;
    end;
  end
  else
  begin
    LX := TStatusBarRoutines.inv_ptr - TStatusBarRoutines.curpos;
    for LI := 0 to 6 do
    begin
//      V_DrawFuzzPatch(50 + i * 31, 168, 'ARTIBOX');
      SB_DrawPatch(50 + LI * 31, 168, 'ARTIBOX');
      if (TStatusBarData.CPlayer.inventorySlotNum > LX + LI) and (TStatusBarData.CPlayer.inventory[LX + LI]._type <> Ord(arti_none)) then
      begin
        SB_DrawPatch(49 + LI * 31, 167, patcharti[Ord(TStatusBarData.CPlayer.inventory[LX + LI]._type)]);
        if TStatusBarData.CPlayer.inventory[LX + LI].count > 1 then
        begin
          SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[LX + LI].count, 66 + LI * 31, 188);
        end;
      end;
    end;
    SB_DrawPatch(50 + TStatusBarRoutines.curpos * 31, 167, TStatusBarData.PatchSELECTBOX);
    if LX <> 0 then
    begin
      if TTickState.LevelTime and 4 = 0 then
        SB_DrawPatch(40, 167, TStatusBarData.PatchINVLFGEM1)
      else
        SB_DrawPatch(40, 167, TStatusBarData.PatchINVLFGEM2);
    end;
    if TStatusBarData.CPlayer.inventorySlotNum - LX > 7 then
    begin
      if TTickState.LevelTime and 4 = 0 then
        SB_DrawPatch(268, 167, TStatusBarData.PatchINVRTGEM1)
      else
        SB_DrawPatch(268, 167, TStatusBarData.PatchINVRTGEM2);
    end;
  end;
end;

//==============================================================================
//
// SB_Drawer
//
//==============================================================================
class procedure TStatusBarRoutines.SB_Drawer;
begin
  if TNetLoopState.firstinterpolation then
  begin
    TWorkerRoutines.MT_ZeroMemory(@TVideoDataRoutines.screens[SCN_SB][TStatusBarData.sb_topoffset * 320], 320 * (200 - TStatusBarData.sb_topoffset));
    TStatusBarData.sb_topoffset := 158;

    // Sound info debug stuff
    if TStatusBarRoutines.DebugSound then
      TStatusBarLocalRoutines.SB_DrawSoundInfo;

    TStatusBarData.CPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];

    if TAutomapRoutines.amstate = am_only then
    begin
      TStatusBarLocalRoutines.SB_DrawPatch(0, 134, TStatusBarData.PatchH2BAR);
      TStatusBarLocalRoutines.SB_DrawPatch(38, 162, TStatusBarData.PatchKEYBAR);
      TStatusBarLocalRoutines.SB_DrawKeyBar;
    end
    else if TRendererMain.R_FullStOn then
    begin
      TStatusBarLocalRoutines.SB_DrawFullScreenStuff;
    end
    else if not TRendererMain.R_StOff then
    begin
      TStatusBarLocalRoutines.SB_DrawPatch(0, 134, TStatusBarData.PatchH2BAR);
      TStatusBarLocalRoutines.SB_DrawCommonBar;
      if TStatusBarRoutines.inventory then
        TStatusBarLocalRoutines.SB_DrawInventoryBar
      else
      begin
        // Main interface
        TStatusBarLocalRoutines.SB_DrawPatch(38, 162, TStatusBarData.PatchSTATBAR);
        TStatusBarLocalRoutines.SB_DrawMainBar;
      end;
    end;
    SB_PaletteFlash(false);
    TStatusBarLocalRoutines.SB_DrawAnimatedIcons;
  end;

  TVideoRoutines.V_CopyRectTransparent(0, TStatusBarData.sb_topoffset, SCN_SB, 320, 200 - TStatusBarData.sb_topoffset, 0, TStatusBarData.sb_topoffset, SCN_FG, true);
end;

//==============================================================================
//
// SB_Responder
//  Respond to keyboard input events,
//  intercept cheats.
//
//==============================================================================
class function TStatusBarRoutines.SB_Responder(AEv: Pevent_t): boolean;
var
  LBuf: string;
  LMusnum: integer;
  LMap: integer;
  LAteit: boolean; // JVAL Cheats ate the event

  function check_cheat(ACht: Pcheatseq_t; AKey: char): boolean;
  var
    LCht_ret: cheatstatus_t;
  begin
    LCht_ret := TEngineCheatRoutines.cht_CheckCheat(ACht, AKey);
    result := LCht_ret = cht_acquired;
    if not LAteit then
      LAteit := (LCht_ret in [{cht_pending, }cht_acquired]) // JVAL: 20211101 - Crouch
  end;

begin
  result := false;
  LAteit := false;
  // Filter automap on/off.
  if (AEv._type = ev_keyup) and
     ((AEv.data1 and $ffff0000) = AM_MSGHEADER) then
  begin
  end
  // if a user keypress...
  else if AEv._type = ev_keydown then
  begin
    if not Assigned(TStatusBarData.CPlayer) then
    begin
      result := false;
      exit;
    end;

    if not Assigned(TStatusBarData.CPlayer.mo) then
    begin
      result := false;
      exit;
    end;

    if not TGameSession.NetGame then
    begin
      // b. - enabled for more debug fun.
      // if (gameskill != sk_nightmare) {

      // 'dqd' cheat for toggleable god mode
      if check_cheat(@TStatusBarData.cheat_quicken, Chr(AEv.data1)) or
         check_cheat(@TStatusBarData.cheat_satan, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdGod;
      end
      else if check_cheat(@TStatusBarData.cheat_iddqd, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdIddqd;
      end
      // 'fa' cheat for killer fucking arsenal
      // rambo for Heretic
      else if check_cheat(@TStatusBarData.cheat_ammonokey, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_rambo, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_nra, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdIDFA;
      end
      // 'kfa' cheat for key full ammo
      else if check_cheat(@TStatusBarData.cheat_ammo, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdIDKFA;
      end
      else if check_cheat(@TStatusBarData.cheat_skel, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdSkel;
      end
      else if check_cheat(@TStatusBarData.cheat_ponce, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdPonce;
      end
      else if check_cheat(@TStatusBarData.cheat_noise, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdCheatSoundFunc;
      end
      else if check_cheat(@TAutomapRoutines.cheat_amap, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdIDDT;
      end
      // 'mus' cheat for changing music
      else if check_cheat(@TStatusBarData.cheat_mus, Chr(AEv.data1)) then
      begin
        TStatusBarData.CPlayer._message := ShortString(THexenTexts.STSTR_MUS);
        TEngineCheatRoutines.cht_GetParam(@TStatusBarData.cheat_mus, LBuf);

        LMusnum := Ord(mus_map01) + (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0') - 1;

        if (LMusnum > 0) and (LMusnum < TSoundDataState.nummusic) then
          TSoundRoutines.S_ChangeMusic(LMusnum, true)
        else
          TStatusBarData.CPlayer._message := ShortString(THexenTexts.STSTR_NOMUS);
      end
      // Simplified, accepting "kitty", "noclip" and "idspispopd".
      // no clipping mode cheat
      else if check_cheat(@TStatusBarData.cheat_kitty, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_noclip, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_commercial_noclip, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_casper, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdIDNoClip;
      end
      else if check_cheat(@TStatusBarData.cheat_massacre, Chr(AEv.data1)) then
      begin
        TStatusBarLocalRoutines.SB_CmdMassacre;
      end
      else if check_cheat(@TStatusBarData.cheat_mypos, Chr(AEv.data1)) then
      begin
        TDelphiRoutines.sprintf(LBuf, 'ang = %d, (x, y, z) = (%d, %d, %d)', [
          TStatusBarData.CPlayer.mo.angle div $B60B60,
          TStatusBarData.CPlayer.mo.x div FRACUNIT,
          TStatusBarData.CPlayer.mo.y div FRACUNIT,
          TStatusBarData.CPlayer.mo.z div FRACUNIT]);
        TStatusBarData.CPlayer._message := ShortString(LBuf);
      end;
    end;

    // 'clev' change-level cheat
    if check_cheat(@TStatusBarData.cheat_clev, Chr(AEv.data1)) then
    begin
      TEngineCheatRoutines.cht_GetParam(@TStatusBarData.cheat_clev, LBuf);

      TStatusBarData.CPlayer._message := ShortString(THexenTexts.STSTR_WLEV);

      LMap := (Ord(LBuf[1]) - Ord('0')) * 10 + Ord(LBuf[2]) - Ord('0');

      // So be it.
      if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LMap)) > -1 then
      begin
        TStatusBarData.CPlayer._message := ShortString(THexenTexts.STSTR_CLEV);
        TGameRoutines.G_DeferedInitNewUntranslated(TGameSession.GameSkill, LMap);
      end;
    end;
  end;
  if TAutomapRoutines.amstate <> am_only then
    result := result or LAteit;
end;

end.
