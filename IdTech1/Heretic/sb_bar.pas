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
  SB_HEIGHT = 40;
  SB_Y = 200 - SB_HEIGHT;

// Public Data

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusBarRoutines = class sealed
  public
    const
      SB_state: integer = -1;
    class var
      curpos: integer;
      inv_ptr: integer;
      DebugSound: boolean; // debug flag for displaying sound info
      inventory: boolean;
      ArtifactFlash: integer;
      playerkeys: integer;
  public
    //==============================================================================
    //
    // SB_Responder
    //
    //==============================================================================
    /// <summary>
    ///   Status bar input handler: runs the cheat code sequences on key presses and tells if the event was consumed.
    /// </summary>
    class function SB_Responder(AEv: Pevent_t): boolean; static;

    //==============================================================================
    //
    // SB_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic status bar update: wiggles the life chain, moves the health gem toward the player's health and updates
    ///   the inventory display.
    /// </summary>
    class procedure SB_Ticker; static;

    //==============================================================================
    //
    // SB_Init
    //
    //==============================================================================
    /// <summary>Loads the status bar graphics and prepares the cheat sequences and the palette.</summary>
    class procedure SB_Init; static;

    //==============================================================================
    //
    // SB_Drawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the Heretic status bar, inventory and key icons, plus debug sound information when enabled.
    /// </summary>
    class procedure SB_Drawer; static;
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
  hu_stuff,
  h_strings,
  // no name of these units is used any more: they stay so that the order of initialization of
  // the units does not change (issue #252, slice 4)
{$IFDEF OPENGL}
  gl_main,
  gl_render,
{$ELSE}
  i_video,
{$ENDIF}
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
  p_umapinfo,
  r_defs,
  r_data,
  r_draw,
  r_hires,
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
    const
      oldhealth: integer = -1;
      // sets the new palette based upon current values of player.damagecount
      // and player.bonuscount
      sb_palette: integer = -1;
      sb_gamma: integer = -1;
    class var
      // Now what?
      cheat_mus: cheatseq_t;
      cheat_iddqd: cheatseq_t;
      cheat_quicken: cheatseq_t;
      cheat_ammo: cheatseq_t;
      cheat_ammonokey: cheatseq_t;
      cheat_noclip: cheatseq_t;
      cheat_commercial_noclip: cheatseq_t;
      cheat_skel: cheatseq_t;
      cheat_ponce: cheatseq_t;
      cheat_noise: cheatseq_t;
      cheat_powerup: array[0..6] of cheatseq_t;
      cheat_clev: cheatseq_t;
      cheat_mypos: cheatseq_t;
      cheat_massacre: cheatseq_t;
      cheat_kitty: cheatseq_t;
      cheat_rambo: cheatseq_t;
      HealthMarker: integer;
      ChainWiggle: integer;
      CPlayer: Pplayer_t;
      playpalette: integer;
      PatchLTFACE: Ppatch_t;
      PatchRTFACE: Ppatch_t;
      PatchBARBACK: Ppatch_t;
      PatchCHAIN: Ppatch_t;
      PatchSTATBAR: Ppatch_t;
      PatchLIFEGEM: Ppatch_t;
      PatchLTFCTOP: Ppatch_t;
      PatchRTFCTOP: Ppatch_t;
      PatchSELECTBOX: Ppatch_t;
      PatchINVLFGEM1: Ppatch_t;
      PatchINVLFGEM2: Ppatch_t;
      PatchINVRTGEM1: Ppatch_t;
      PatchINVRTGEM2: Ppatch_t;
      PatchINumbers: array[0..9] of Ppatch_t;
      PatchNEGATIVE: Ppatch_t;
      PatchSmNumbers: array[0..9] of Ppatch_t;
      PatchBLACKSQ: Ppatch_t;
      PatchINVBAR: Ppatch_t;
      PatchARMCLEAR: Ppatch_t;
      PatchCHAINBACK: Ppatch_t;
      FontBNumBase: integer;
      spinbooklump: integer;
      spinflylump: integer;
      useartibase: integer;
      sb_topoffset: integer;
      hitCenterFrame: boolean;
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
    class procedure SB_CmdCheatSoundFunc; static;
    class procedure SB_GiveArtifacts(AArti: artitype_t; ANum: integer); static;
    class procedure SB_CmdGimme(const AArt: string; const ANum: string); static;
    class procedure SB_DrawPatch(const AX, AY: integer; APatch: Ppatch_t); overload; static;
    class procedure SB_DrawPatch(const AX, AY: integer; const APatchname: string); overload; static;
    class procedure SB_DrINumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_DrBNumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_DrSmallNumber(AVal: integer; AX, AY: integer); static;
    class procedure SB_ShadeLine(AX, AY: integer; AHeight: integer; AShade: integer); static;
    class procedure SB_ShadeChain; static;
    class procedure SB_WriteText(AX, AY: integer; const AStr: string); static;
    class procedure SB_DrawSoundInfo; static;
    class procedure SB_DrawFullScreenStuff; static;
    class procedure SB_DrawCommonBar; static;
    class procedure SB_DrawMainBar; static;
    class procedure SB_DrawInventoryBar; static;
    class procedure SB_PaletteFlash; static;
  end;

//==============================================================================
// SB_CmdCheckPlayerStatus
//
// Commands
//
//==============================================================================
class function TStatusBarLocalRoutines.SB_CmdCheckPlayerStatus: boolean;
begin
  if (TStatusBarData.CPlayer = nil) or (TGameSession.GameState <> GS_LEVEL) or TGameSession.DemoPlayback or TGameSession.NetGame then // stile-ok: S14 with Assigned() the compiler emits more code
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
      if Assigned(TStatusBarData.CPlayer.mo) then
        TStatusBarData.CPlayer.mo.health := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;

      TStatusBarData.CPlayer.health := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;
      TStatusBarData.CPlayer._message := ShortString(THereticTexts.TXT_CHEATGODON);
    end
    else
      TStatusBarData.CPlayer._message := ShortString(THereticTexts.TXT_CHEATGODOFF);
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
    TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_CHEATIDDQD, true);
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
    TStatusBarData.CPlayer._message := THereticTexts.STSTR_LGON
  else
    TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_LGOFF);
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

  TStatusBarData.CPlayer.armorpoints := 200;
  TStatusBarData.CPlayer.armortype := 2;

  for LI := 0 to Ord(NUMWEAPONS) - 1 do
    TStatusBarData.CPlayer.weaponowned[LI] := 1;

  if TGameStatState.gamemode = shareware then
  begin
    TStatusBarData.CPlayer.weaponowned[Ord(wp_skullrod)] := 0;
    TStatusBarData.CPlayer.weaponowned[Ord(wp_phoenixrod)] := 0;
    TStatusBarData.CPlayer.weaponowned[Ord(wp_mace)] := 0;
  end;

  for LI := 0 to Ord(NUMAMMO) - 1 do
    TStatusBarData.CPlayer.ammo[LI] := TStatusBarData.CPlayer.maxammo[LI];

  TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_FAADDED);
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

  TStatusBarData.CPlayer.armorpoints := 200;
  TStatusBarData.CPlayer.armortype := 2;

  for LI := 0 to Ord(NUMWEAPONS) - 1 do
    TStatusBarData.CPlayer.weaponowned[LI] := 1;

  if TGameStatState.gamemode = shareware then
  begin
    TStatusBarData.CPlayer.weaponowned[Ord(wp_skullrod)] := 0;
    TStatusBarData.CPlayer.weaponowned[Ord(wp_phoenixrod)] := 0;
    TStatusBarData.CPlayer.weaponowned[Ord(wp_mace)] := 0;
  end;

  for LI := 0 to Ord(NUMAMMO) - 1 do
    TStatusBarData.CPlayer.ammo[LI] := TStatusBarData.CPlayer.maxammo[LI];

   for LI := 0 to Ord(NUMKEYCARDS) - 1 do
     TStatusBarData.CPlayer.keys[LI] := true;
   TStatusBarRoutines.playerkeys := 7; // Key refresh flags

   TStatusBarData.CPlayer._message := ShortString(THereticTexts.TXT_CHEATWEAPONS);
end;

//==============================================================================
//
// SB_CmdSkel
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdSkel;
var
  LI: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  for LI := 0 to Ord(NUMKEYCARDS) - 1 do
    TStatusBarData.CPlayer.keys[LI] := true;

  TStatusBarRoutines.playerkeys := 7; // Key refresh flags
  TStatusBarData.CPlayer._message := ShortString(THereticTexts.TXT_CHEATKEYS);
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
    TStatusBarData.CPlayer._message := THereticTexts.STSTR_NCON
  else
    TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_NCOFF);
end;

//==============================================================================
//
// SB_CmdMassacre
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdMassacre;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  THereticMonsterActions.P_Massacre;
  TStatusBarData.CPlayer._message := ShortString(THereticTexts.TXT_CHEATMASSACRE);
end;

//==============================================================================
//
// SB_CmdPonce
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_CmdPonce;
var
  LHealth: integer;
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if TStatusBarData.CPlayer.chickenTics <> 0 then
    LHealth := TInterRoutines.p_maxchickenhealth
  else
    LHealth := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;

  TStatusBarData.CPlayer.health := LHealth;
  TStatusBarData.CPlayer.mo.health := LHealth;

  TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_CHEATHEALTH, false);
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
    TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_CHEATSOUNDON, true)
  else
    TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_CHEATSOUNDOFF, true);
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

  LI := 0;
  while (TStatusBarData.CPlayer.inventory[LI]._type <> Ord(AArti)) and (LI < TStatusBarData.CPlayer.inventorySlotNum) do
    inc(LI);

  if LI = TStatusBarData.CPlayer.inventorySlotNum then
  begin
    TStatusBarData.CPlayer.inventory[LI].count := ANum;
    TStatusBarData.CPlayer.inventory[LI]._type := Ord(AArti);
    inc(TStatusBarData.CPlayer.inventorySlotNum);
  end
  else
  begin
    if TStatusBarData.CPlayer.inventory[LI].count >= TInterRoutines.p_maxartifacts then // Player already has p_maxartifacts of this item
      exit;
    inc(TStatusBarData.CPlayer.inventory[LI].count, ANum);
    if TStatusBarData.CPlayer.inventory[LI].count > TInterRoutines.p_maxartifacts then
      TStatusBarData.CPlayer.inventory[LI].count := TInterRoutines.p_maxartifacts;
  end;

  if TStatusBarData.CPlayer.artifactCount = 0 then
    TStatusBarData.CPlayer.readyArtifact := AArti;

  inc(TStatusBarData.CPlayer.artifactCount);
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
begin
  if not SB_CmdCheckPlayerStatus then
    exit;

  if ANum = '' then
  begin
    if TDelphiRoutines.strlower(AArt) = 'all' then
    begin
      SB_GiveArtifacts(arti_health, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_fly, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_invulnerability, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_tomeofpower, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_invisibility, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_egg, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_torch, TInterRoutines.p_maxartifacts);
      SB_GiveArtifacts(arti_firebomb, TInterRoutines.p_maxartifacts);
      if TGameStatState.gamemode <> shareware then
      begin
        SB_GiveArtifacts(arti_superhealth, TInterRoutines.p_maxartifacts);
        SB_GiveArtifacts(arti_teleport, TInterRoutines.p_maxartifacts);
      end;
      TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIALL);
    end
    else
    begin
      TDelphiRoutines.printf('Usage is:'#13#10);
      TDelphiRoutines.printf('  gimme (artifact) (number)'#13#10);
      TDelphiRoutines.printf('    artifacts:'#13#10);
      TDelphiRoutines.printf('      invulnerability (0)'#13#10);
      TDelphiRoutines.printf('      invisibility (1)'#13#10);
      TDelphiRoutines.printf('      health (2)'#13#10);
      TDelphiRoutines.printf('      superhealth (3)'#13#10);
      TDelphiRoutines.printf('      tomeofpower (4)'#13#10);
      TDelphiRoutines.printf('      torch (5)'#13#10);
      TDelphiRoutines.printf('      firebomb (6)'#13#10);
      TDelphiRoutines.printf('      egg (7)'#13#10);
      TDelphiRoutines.printf('      fly (8)'#13#10);
      TDelphiRoutines.printf('      teleport (9)'#13#10);
      TDelphiRoutines.printf('    number: (1..%d)'#13#10, [TInterRoutines.p_maxartifacts]);
      TDelphiRoutines.printf('      all (no number required)'#13#10);
    end;
    exit;
  end;
  LNarti := TDelphiRoutines.atoi(AArt, -1);
  if LNarti in [0..9] then
    LArti := artitype_t(LNarti + 1)
  else
  begin
    LSarti := TDelphiRoutines.strlower(AArt);
    if LSarti = 'invulnerability' then
      LArti := arti_invulnerability
    else if LSarti = 'invisibility' then
      LArti := arti_invisibility
    else if LSarti = 'health' then
      LArti := arti_health
    else if LSarti = 'superhealth' then
      LArti := arti_superhealth
    else if LSarti = 'tomeofpower' then
      LArti := arti_tomeofpower
    else if LSarti = 'torch' then
      LArti := arti_torch
    else if LSarti = 'firebomb' then
      LArti := arti_firebomb
    else if LSarti = 'egg' then
      LArti := arti_egg
    else if LSarti = 'fly' then
      LArti := arti_fly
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
    if (LHowmany < 1) or (LHowmany > TInterRoutines.p_maxartifacts) then
    begin
      TDelphiRoutines.printf('Bad number of artifacts: %s'#13#10, [ANum]);
      TDelphiRoutines.printf('please specify a number in range (1..%d)'#13#10, [TInterRoutines.p_maxartifacts]);
      exit;
    end;
  end
  else
    LHowmany := 1;

  case LArti of
    arti_health:
      begin
        SB_GiveArtifacts(arti_health, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIHEALTH);
      end;

    arti_fly:
      begin
        SB_GiveArtifacts(arti_fly, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIFLY);
      end;

    arti_invulnerability:
      begin
        SB_GiveArtifacts(arti_invulnerability, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIINVULNERABILITY);
      end;

    arti_tomeofpower: // Arti_TomeOfPower
      begin
        SB_GiveArtifacts(arti_tomeofpower, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTITOMEOFPOWER);
      end;

    arti_invisibility:
      begin
        SB_GiveArtifacts(arti_invisibility, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIINVISIBILITY, false);
      end;

    arti_egg:
      begin
        SB_GiveArtifacts(arti_egg, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIEGG, false);
      end;

    arti_superhealth:
      begin
        if TGameStatState.gamemode <> shareware then
        begin
          SB_GiveArtifacts(arti_superhealth, LHowmany);
          TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTISUPERHEALTH, false);
        end
        else
          TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_CHEATARTIFACTSFAIL, false);
      end;

    arti_torch:
      begin
        SB_GiveArtifacts(arti_torch, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTITORCH);
      end;

    arti_firebomb:
      begin
        SB_GiveArtifacts(arti_firebomb, LHowmany);
        TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTIFIREBOMB);
      end;

    arti_teleport:
      begin
        if TGameStatState.gamemode <> shareware then
        begin
          SB_GiveArtifacts(arti_teleport, LHowmany);
          TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_ARTITELEPORT);
        end
        else
          TInterRoutines.P_SetMessage(TStatusBarData.CPlayer, THereticTexts.TXT_CHEATARTIFACTSFAIL, false);
      end;
  end;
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

// massacre cheat
  cheat_massacre_seq: array[0..8] of AnsiChar = (
    Chr($b6), Chr($a2), Chr($ea), Chr($ea), Chr($a2),
    Chr($e2), Chr($6a), Chr($a6), Chr($ff) // massacre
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
    Chr($b2), Chr($26), Chr($ea), Chr($f2), Chr($a6), Chr($36), Chr($ff) // skel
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

//---------------------------------------------------------------------------
//
// PROC SB_Init
//
//---------------------------------------------------------------------------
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
  TStatusBarData.cheat_ammo.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammo_seq);
  TStatusBarData.cheat_ammo.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_ammonokey.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_ammonokey_seq);
  TStatusBarData.cheat_ammonokey.p := TEngineCheatRoutines.get_cheatseq_string(0);
  TStatusBarData.cheat_noclip.sequence := TEngineCheatRoutines.get_cheatseq_string(cheat_noclip_seq);
  TStatusBarData.cheat_noclip.p := TEngineCheatRoutines.get_cheatseq_string(0);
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

  TStatusBarData.PatchLTFACE := TWadRoutines.W_CacheLumpName('LTFACE', PU_STATIC);
  TStatusBarData.PatchRTFACE := TWadRoutines.W_CacheLumpName('RTFACE', PU_STATIC);
  TStatusBarData.PatchBARBACK := TWadRoutines.W_CacheLumpName('BARBACK', PU_STATIC);
  TStatusBarData.PatchINVBAR := TWadRoutines.W_CacheLumpName('INVBAR', PU_STATIC);
  TStatusBarData.PatchCHAIN := TWadRoutines.W_CacheLumpName('CHAIN', PU_STATIC);
  if TGameSession.DeathMatch <> 0 then
    TStatusBarData.PatchSTATBAR := TWadRoutines.W_CacheLumpName('STATBAR', PU_STATIC)
  else
    TStatusBarData.PatchSTATBAR := TWadRoutines.W_CacheLumpName('LIFEBAR', PU_STATIC);
  if not TGameSession.NetGame then // single player game uses red life gem
    TStatusBarData.PatchLIFEGEM := TWadRoutines.W_CacheLumpName('LIFEGEM2', PU_STATIC)
  else
    TStatusBarData.PatchLIFEGEM := TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('LIFEGEM0') + TGameSession.ConsolePlayer, PU_STATIC);

  TStatusBarData.PatchLTFCTOP := TWadRoutines.W_CacheLumpName('LTFCTOP', PU_STATIC);
  TStatusBarData.PatchRTFCTOP := TWadRoutines.W_CacheLumpName('RTFCTOP', PU_STATIC);
  TStatusBarData.PatchSELECTBOX := TWadRoutines.W_CacheLumpName('SELECTBO', PU_STATIC);
  TStatusBarData.PatchINVLFGEM1 := TWadRoutines.W_CacheLumpName('INVGEML1', PU_STATIC);
  TStatusBarData.PatchINVLFGEM2 := TWadRoutines.W_CacheLumpName('INVGEML2', PU_STATIC);
  TStatusBarData.PatchINVRTGEM1 := TWadRoutines.W_CacheLumpName('INVGEMR1', PU_STATIC);
  TStatusBarData.PatchINVRTGEM2 := TWadRoutines.W_CacheLumpName('INVGEMR2', PU_STATIC);
  TStatusBarData.PatchBLACKSQ := TWadRoutines.W_CacheLumpName('BLACKSQ', PU_STATIC);
  TStatusBarData.PatchARMCLEAR := TWadRoutines.W_CacheLumpName('ARMCLEAR', PU_STATIC);
  TStatusBarData.PatchCHAINBACK := TWadRoutines.W_CacheLumpName('CHAINBAC', PU_STATIC);

  LStartLump := TWadRoutines.W_GetNumForName('IN0');
  for LI := 0 to 9 do
    TStatusBarData.PatchINumbers[LI] := TWadRoutines.W_CacheLumpNum(LStartLump + LI, PU_STATIC);

  TStatusBarData.PatchNEGATIVE := TWadRoutines.W_CacheLumpName('NEGNUM', PU_STATIC);
  TStatusBarData.FontBNumBase := TWadRoutines.W_GetNumForName('FONTB16');

  LStartLump := TWadRoutines.W_GetNumForName('SMALLIN0');
  for LI := 0 to 9 do
    TStatusBarData.PatchSmNumbers[LI] := TWadRoutines.W_CacheLumpNum(LStartLump + LI, PU_STATIC);

  TStatusBarData.playpalette := TWadRoutines.W_GetNumForName('PLAYPAL');
  TStatusBarData.spinbooklump := TWadRoutines.W_GetNumForName('SPINBK0');
  TStatusBarData.spinflylump := TWadRoutines.W_GetNumForName('SPFLY0');
  TStatusBarData.useartibase := TWadRoutines.W_GetNumForName('USEARTIA');

  TConsoleCommandRoutines.C_AddCmd('god, quicken', @TStatusBarLocalRoutines.SB_CmdGod);
  TConsoleCommandRoutines.C_AddCmd('iddqd', @TStatusBarLocalRoutines.SB_CmdIddqd);
  TConsoleCommandRoutines.C_AddCmd('givefullammo, rambo, idfa', @TStatusBarLocalRoutines.SB_CmdIDFA);
  TConsoleCommandRoutines.C_AddCmd('lowgravity', @TStatusBarLocalRoutines.SB_CmdLowGravity);
  TConsoleCommandRoutines.C_AddCmd('givefullammoandkeys, idkfa', @TStatusBarLocalRoutines.SB_CmdIDKFA);
  TConsoleCommandRoutines.C_AddCmd('iddt', @TStatusBarLocalRoutines.SB_CmdIDDT);
  TConsoleCommandRoutines.C_AddCmd('kitty, idspispopd, idclip', @TStatusBarLocalRoutines.SB_CmdIDNoClip);
  TConsoleCommandRoutines.C_AddCmd('massacre', @TStatusBarLocalRoutines.SB_CmdMassacre);
  TConsoleCommandRoutines.C_AddCmd('gimme', @TStatusBarLocalRoutines.SB_CmdGimme);
  TConsoleCommandRoutines.C_AddCmd('skel, idskel, giveallkeys, idkeys', @TStatusBarLocalRoutines.SB_CmdSkel);
  TConsoleCommandRoutines.C_AddCmd('ponce', @TStatusBarLocalRoutines.SB_CmdPonce);
  TConsoleCommandRoutines.C_AddCmd('noise, debugsound', @TStatusBarLocalRoutines.SB_CmdCheatSoundFunc);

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
  if TTickState.LevelTime and 1 <> 0 then
    TStatusBarData.ChainWiggle := TEngineRandomRoutines.P_Random and 1;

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

//---------------------------------------------------------------------------
//
// PROC SB_DrINumber
//
// Draws a three digit number.
//
//---------------------------------------------------------------------------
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
    if AVal < -9 then
      SB_DrawPatch(AX + 1, AY + 1, 'LAME')
    else
    begin
      AVal := -AVal;
      SB_DrawPatch(AX + 18, AY, TStatusBarData.PatchINumbers[AVal]);
      SB_DrawPatch(AX + 9, AY, TStatusBarData.PatchNEGATIVE);
    end;
    exit;
  end;
  if AVal > 99 then
  begin
    LPatch := TStatusBarData.PatchINumbers[AVal div 100];
    SB_DrawPatch(AX, AY, LPatch);
    AVal := AVal mod 100;
  end;
  if (AVal > 9) or (LOldval > 99) then
  begin
    LPatch := TStatusBarData.PatchINumbers[AVal div 10];
    SB_DrawPatch(AX + 9, AY, LPatch);
    AVal := AVal mod 10;
  end;
  LPatch := TStatusBarData.PatchINumbers[AVal];
  SB_DrawPatch(AX + 18, AY, LPatch);
end;

//---------------------------------------------------------------------------
//
// PROC SB_DrBNumber
//
// Draws a three digit number using FontB
//
//---------------------------------------------------------------------------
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
    AVal := AVal mod 100;
  end;
  LXpos := LXpos + 12;
  if (AVal > 9) or (LOldval > 99) then
  begin
    LPatch := TWadRoutines.W_CacheLumpNum(TStatusBarData.FontBNumBase + AVal div 10, PU_CACHE);
    SB_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, LPatch); // V_DrawShadowedPatch
    AVal := AVal mod 10;
  end;
  LXpos := LXpos + 12;
  LPatch := TWadRoutines.W_CacheLumpNum(TStatusBarData.FontBNumBase + AVal, PU_CACHE);
  SB_DrawPatch(LXpos + 6 - LPatch.width div 2, AY, LPatch); // V_DrawShadowedPatch
end;

//---------------------------------------------------------------------------
//
// PROC SB_DrSmallNumber
//
// Draws a small two digit number.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrSmallNumber(AVal: integer; AX, AY: integer);
var
  LPatch: Ppatch_t;
begin
  if AVal = 1 then
    exit;

  if AVal > 9 then
  begin
    LPatch := TStatusBarData.PatchSmNumbers[AVal div 10];
    SB_DrawPatch(AX, AY, LPatch);
    AVal := AVal mod 10;
  end;
  LPatch := TStatusBarData.PatchSmNumbers[AVal];
  SB_DrawPatch(AX + 4, AY, LPatch);
end;

//---------------------------------------------------------------------------
//
// PROC SB_ShadeLine
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_ShadeLine(AX, AY: integer; AHeight: integer; AShade: integer);
var
  LDest: PByte;
  LShades: PByteArray;
begin
  LShades := @TRendererData.colormaps[9 * 256 + AShade * 2 * 256];
  LDest := @TVideoDataRoutines.screens[SCN_SB][AY * 320 + AX];
  while AHeight > 0 do
  begin
    LDest^ := LShades[LDest^];
    inc(LDest, 320);
    dec(AHeight);
  end;
end;

//---------------------------------------------------------------------------
//
// PROC SB_ShadeChain
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_ShadeChain;
var
  LI: integer;
begin
  for LI := 0 to 15 do
  begin
    SB_ShadeLine(277 + LI, 190, 10, LI div 2);
    SB_ShadeLine(19 + LI, 190, 10, 7 - (LI div 2));
  end;
end;

//==============================================================================
// SB_WriteText
//
//      Write a string using the hu_font
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_WriteText(AX, AY: integer; const AStr: string);
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
begin
  LLen := Length(AStr);
  if LLen = 0 then
    exit;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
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
  patcharti: array[0..10] of string = (
    'ARTIBOX',    // none
    'ARTIINVU',   // invulnerability
    'ARTIINVS',   // invisibility
    'ARTIPTN2',   // health
    'ARTISPHL',   // superhealth
    'ARTIPWBK',   // tomeofpower
    'ARTITRCH',   // torch
    'ARTIFBMB',   // firebomb
    'ARTIEGGC',   // egg
    'ARTISOAR',   // fly
    'ARTIATLP'    // teleport
  );

  ammopic: array[0..5] of string = (
    'INAMGLD',
    'INAMBOW',
    'INAMBST',
    'INAMRAM',
    'INAMPNX',
    'INAMLOB'
  );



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
    SB_DrBNumber(TStatusBarData.CPlayer.mo.health, 5, 180)
  else
    SB_DrBNumber(0, 5, 180);

  if TGameSession.DeathMatch <> 0 then
  begin
    LTemp := 0;
    for LI := 0 to MAXPLAYERS - 1 do
      if TGameSession.PlayerInGame[LI] then
        LTemp := LTemp + TStatusBarData.CPlayer.frags[LI];
    SB_DrINumber(LTemp, 45, 185);
  end;
  if not TStatusBarRoutines.inventory then
  begin
    if Ord(TStatusBarData.CPlayer.readyArtifact) > 0 then
    begin
      SB_DrawPatch(286, 170, 'ARTIBOX'); // V_DrawFuzzPatch
      SB_DrawPatch(286, 170, patcharti[Ord(TStatusBarData.CPlayer.readyArtifact)]);
      SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[TStatusBarRoutines.inv_ptr].count, 307, 192);
    end;
  end
  else
  begin
    LX := TStatusBarRoutines.inv_ptr - TStatusBarRoutines.curpos;
    for LI := 0 to 6 do
    begin
      SB_DrawPatch(50 + LI * 31, 168, 'ARTIBOX');  // V_DrawFuzzPatch
      if (TStatusBarData.CPlayer.inventorySlotNum > LX + LI) and (TStatusBarData.CPlayer.inventory[LX + LI]._type <> Ord(arti_none)) then
      begin
        SB_DrawPatch(50 + LI * 31, 168, patcharti[TStatusBarData.CPlayer.inventory[LX + LI]._type]);
        SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[LX + LI].count, 69 + LI * 31, 190);
      end;
    end;
    SB_DrawPatch(50 + TStatusBarRoutines.curpos * 31, 197, TStatusBarData.PatchSELECTBOX);
    if LX <> 0 then
    begin
      if TTickState.LevelTime and 4 = 0 then
        SB_DrawPatch(38, 167, TStatusBarData.PatchINVLFGEM1)
      else
        SB_DrawPatch(38, 167, TStatusBarData.PatchINVLFGEM2);
    end;
    if TStatusBarData.CPlayer.inventorySlotNum - LX > 7 then
    begin
      if TTickState.LevelTime and 4 = 0 then
        SB_DrawPatch(269, 167, TStatusBarData.PatchINVRTGEM1)
      else
        SB_DrawPatch(269, 167, TStatusBarData.PatchINVRTGEM2);
    end;
  end;
end;

//---------------------------------------------------------------------------
//
// PROC SB_DrawCommonBar
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawCommonBar;
var
  LChainY: integer;
  LHealthPos: integer;
begin
  SB_DrawPatch(0, 148, TStatusBarData.PatchLTFCTOP);
  SB_DrawPatch(290, 148, TStatusBarData.PatchRTFCTOP);

  if TStatusBarData.oldhealth <> TStatusBarData.HealthMarker then
  begin
    TStatusBarData.oldhealth := TStatusBarData.HealthMarker;
    LHealthPos := TStatusBarData.HealthMarker;
    if LHealthPos < 0 then
      LHealthPos := 0
    else if LHealthPos > 100 then
      LHealthPos := 100;
    LHealthPos := (LHealthPos * 256) div 100;
    if TStatusBarData.HealthMarker = TStatusBarData.CPlayer.mo.health then
      LChainY := 191
    else
      LChainY := 191 + TStatusBarData.ChainWiggle;
    SB_DrawPatch(0, 190, TStatusBarData.PatchCHAINBACK);
    SB_DrawPatch(2 + (LHealthPos mod 17), LChainY, TStatusBarData.PatchCHAIN);
    SB_DrawPatch(17 + LHealthPos, LChainY, TStatusBarData.PatchLIFEGEM);
    SB_DrawPatch(0, 190, TStatusBarData.PatchLTFACE);
    SB_DrawPatch(276, 190, TStatusBarData.PatchRTFACE);
    SB_ShadeChain;
  end;
end;

//---------------------------------------------------------------------------
//
// PROC SB_DrawMainBar
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawMainBar;
var
  LI: integer;
  LTemp: integer;
begin
  // Ready artifact
  if TStatusBarRoutines.ArtifactFlash <> 0 then
  begin
    SB_DrawPatch(180, 161, TStatusBarData.PatchBLACKSQ);
    SB_DrawPatch(182, 161, TWadRoutines.W_CacheLumpNum(TStatusBarData.useartibase + TStatusBarRoutines.ArtifactFlash - 1, PU_CACHE));
    dec(TStatusBarRoutines.ArtifactFlash);
  end
  else
  begin
    SB_DrawPatch(180, 161, TStatusBarData.PatchBLACKSQ);
    if Ord(TStatusBarData.CPlayer.readyArtifact) > 0 then
    begin
      SB_DrawPatch(179,160, patcharti[Ord(TStatusBarData.CPlayer.readyArtifact)]);
      SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[TStatusBarRoutines.inv_ptr].count, 201, 182);
    end;
  end;

  // Frags
  if TGameSession.DeathMatch <> 0 then
  begin
    LTemp := 0;
    for LI := 0 to MAXPLAYERS - 1 do
      LTemp := LTemp + TStatusBarData.CPlayer.frags[LI];
    SB_DrawPatch(57, 171, TStatusBarData.PatchARMCLEAR);
    SB_DrINumber(LTemp, 61, 170);
  end
  else
  begin
    LTemp := TStatusBarData.HealthMarker;
    if LTemp < 0 then
      LTemp := 0;
    SB_DrawPatch(57, 171, TStatusBarData.PatchARMCLEAR);
    SB_DrINumber(LTemp, 61, 170);
  end;

  // Keys
  if TStatusBarData.CPlayer.keys[Ord(key_yellow)] then
    SB_DrawPatch(153, 164, 'ykeyicon');
  if TStatusBarData.CPlayer.keys[Ord(key_green)] then
    SB_DrawPatch(153, 172, 'gkeyicon');
  if TStatusBarData.CPlayer.keys[Ord(key_blue)] then
    SB_DrawPatch(153, 180, 'bkeyicon');

  // Ammo
  LTemp := TStatusBarData.CPlayer.ammo[Ord(TPspriteHState.wpnlev1info[Ord(TStatusBarData.CPlayer.readyweapon)].ammo)];
  SB_DrawPatch(108, 161, TStatusBarData.PatchBLACKSQ);
  if (LTemp <> 0) and (Ord(TStatusBarData.CPlayer.readyweapon) > 0) and (Ord(TStatusBarData.CPlayer.readyweapon) < 7) then
  begin
    SB_DrINumber(LTemp, 109, 162);
    SB_DrawPatch(111, 172, ammopic[Ord(TStatusBarData.CPlayer.readyweapon) - 1]);
  end;

  // Armor
  SB_DrawPatch(224, 171, TStatusBarData.PatchARMCLEAR);
  SB_DrINumber(TStatusBarData.CPlayer.armorpoints, 228, 170);
end;

//---------------------------------------------------------------------------
//
// PROC SB_DrawInventoryBar
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_DrawInventoryBar;
var
  LI: integer;
  LX: integer;
begin
  LX := TStatusBarRoutines.inv_ptr - TStatusBarRoutines.curpos;
  SB_DrawPatch(34, 160, TStatusBarData.PatchINVBAR);
  for LI := 0 to 6 do
  begin
    //SB_DrawPatch(50+i*31, 160, W_CacheLumpName('ARTIBOX', PU_CACHE));
    if (TStatusBarData.CPlayer.inventorySlotNum > LX + LI) and (TStatusBarData.CPlayer.inventory[LX+LI]._type <> Ord(arti_none)) then
    begin
      SB_DrawPatch(50 + LI * 31, 160, patcharti[TStatusBarData.CPlayer.inventory[LX + LI]._type]);
      SB_DrSmallNumber(TStatusBarData.CPlayer.inventory[LX + LI].count, 69 + LI * 31, 182);
    end;
  end;
  SB_DrawPatch(50 + TStatusBarRoutines.curpos * 31, 189, TStatusBarData.PatchSELECTBOX);
  if LX <> 0 then
  begin
    if TTickState.LevelTime and 4 = 0 then
      SB_DrawPatch(38, 159, TStatusBarData.PatchINVLFGEM1)
    else
      SB_DrawPatch(38, 159, TStatusBarData.PatchINVLFGEM2);
  end;
  if TStatusBarData.CPlayer.inventorySlotNum - LX > 7 then
  begin
    if TTickState.LevelTime and 4 = 0 then
      SB_DrawPatch(269, 159, TStatusBarData.PatchINVRTGEM1)
    else
      SB_DrawPatch(269, 159, TStatusBarData.PatchINVRTGEM2);
  end;
end;

// sets the new palette based upon current values of player.damagecount
// and player.bonuscount


//==============================================================================
//
// SB_PaletteFlash
//
//==============================================================================
class procedure TStatusBarLocalRoutines.SB_PaletteFlash;
var
  LPalette: integer;
  LPal: PByteArray;
begin
  TStatusBarData.CPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];

  if TStatusBarData.CPlayer.damagecount <> 0 then
  begin
    LPalette := TDelphiRoutines._SHR((TStatusBarData.CPlayer.damagecount + 7), 3);
    if LPalette >= NUMREDPALS then
      LPalette := NUMREDPALS - 1;
    LPalette := LPalette + STARTREDPALS;
  end
  else if TStatusBarData.CPlayer.bonuscount <> 0 then
  begin
    LPalette := TDelphiRoutines._SHR((TStatusBarData.CPlayer.bonuscount + 7), 3);
    if LPalette >= NUMBONUSPALS then
      LPalette := NUMBONUSPALS - 1;
    LPalette := LPalette + STARTBONUSPALS;
  end
  else
    LPalette := 0;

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
// SB_Drawer
//
//==============================================================================
class procedure TStatusBarRoutines.SB_Drawer;
var
  LFrame: integer;
  LIcons_x: integer;
  LIcons_y: integer;
begin
  if TNetLoopState.firstinterpolation then
  begin
    TWorkerRoutines.MT_ZeroMemory(@TVideoDataRoutines.screens[SCN_SB][TStatusBarData.sb_topoffset * 320], 320 * (200 - TStatusBarData.sb_topoffset));
    TStatusBarData.sb_topoffset := 158;

    // Sound info debug stuff
    if TStatusBarRoutines.DebugSound then
      TStatusBarLocalRoutines.SB_DrawSoundInfo;

    TStatusBarData.CPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];
    if not TRendererMain.R_StOff or (TAutomapRoutines.amstate = am_only) then
    begin
      if (TRendererDraw.viewheight = TGameDefState.SCREENHEIGHT) and (TAutomapRoutines.amstate <> am_only) then
      begin
        TStatusBarLocalRoutines.SB_DrawFullScreenStuff;
        TStatusBarRoutines.SB_state := -1;
      end
      else
      begin
        TStatusBarLocalRoutines.SB_DrawPatch(0, 158, TStatusBarData.PatchBARBACK);
        if TGameSession.Players[TGameSession.ConsolePlayer].cheats and CF_GODMODE <> 0 then
        begin
          TStatusBarLocalRoutines.SB_DrawPatch(16, 167, 'GOD1');
          TStatusBarLocalRoutines.SB_DrawPatch(287, 167, 'GOD2');
        end;
        TStatusBarData.oldhealth := -1;
        TStatusBarLocalRoutines.SB_DrawCommonBar;
        if not TStatusBarRoutines.inventory then
        begin
          // Main interface
          TStatusBarLocalRoutines.SB_DrawPatch(34, 160, TStatusBarData.PatchSTATBAR);
          TStatusBarLocalRoutines.SB_DrawMainBar;
          TStatusBarRoutines.SB_state := 0;
        end
        else
        begin
          TStatusBarLocalRoutines.SB_DrawPatch(34, 160, TStatusBarData.PatchINVBAR);
          TStatusBarLocalRoutines.SB_DrawInventoryBar;
          TStatusBarRoutines.SB_state := 1;
        end;
      end;
    end;

    TStatusBarLocalRoutines.SB_PaletteFlash;

    LIcons_x := (TRendererDraw.viewwindowx + TRendererDraw.viewwidth) * 320 div TGameDefState.SCREENWIDTH - 20;
    LIcons_y := TRendererDraw.viewwindowy * 200 div TGameDefState.SCREENHEIGHT + 25;

    // Flight icons
    if TStatusBarData.CPlayer.powers[Ord(pw_flight)] <> 0 then
    begin
      if (TStatusBarData.CPlayer.powers[Ord(pw_flight)] > BLINKTHRESHOLD) or (TStatusBarData.CPlayer.powers[Ord(pw_flight)] and 16 = 0) then
      begin
        LFrame := (TTickState.LevelTime div 3) and 15;
        if TStatusBarData.CPlayer.mo.flags2 and MF2_FLY <> 0 then
        begin
          if TStatusBarData.hitCenterFrame and (LFrame <> 15) and (LFrame <> 0) then
            TStatusBarLocalRoutines.SB_DrawPatch(LIcons_x, LIcons_y, TWadRoutines.W_CacheLumpNum(TStatusBarData.spinflylump + 15, PU_CACHE))
          else
          begin
            TStatusBarLocalRoutines.SB_DrawPatch(LIcons_x, LIcons_y, TWadRoutines.W_CacheLumpNum(TStatusBarData.spinflylump + LFrame, PU_CACHE));
            TStatusBarData.hitCenterFrame := false;
          end;
        end
        else
        begin
          if not TStatusBarData.hitCenterFrame and (LFrame <> 15) and (LFrame <> 0) then
          begin
            TStatusBarLocalRoutines.SB_DrawPatch(LIcons_x, LIcons_y, TWadRoutines.W_CacheLumpNum(TStatusBarData.spinflylump + LFrame, PU_CACHE));
            TStatusBarData.hitCenterFrame := false;
          end
          else
          begin
            TStatusBarLocalRoutines.SB_DrawPatch(LIcons_x, LIcons_y, TWadRoutines.W_CacheLumpNum(TStatusBarData.spinflylump + 15, PU_CACHE));
            TStatusBarData.hitCenterFrame := true;
          end;
        end;
      end;
      LIcons_y := LIcons_y + 25;
    end;

    // weaponlevel2 icons
    if (TStatusBarData.CPlayer.powers[Ord(pw_weaponlevel2)] <> 0) and (TStatusBarData.CPlayer.chickenTics = 0) then
    begin
      if (TStatusBarData.CPlayer.powers[Ord(pw_weaponlevel2)] > BLINKTHRESHOLD) or (TStatusBarData.CPlayer.powers[Ord(pw_weaponlevel2)] and 16 = 0) then
      begin
        LFrame := (TTickState.LevelTime div 3) and 15;
        TStatusBarLocalRoutines.SB_DrawPatch(LIcons_x, LIcons_y, TWadRoutines.W_CacheLumpNum(TStatusBarData.spinbooklump + LFrame, PU_CACHE));
      end;
    end;
  end;

  TVideoRoutines.V_CopyRectTransparent(0, TStatusBarData.sb_topoffset, SCN_SB, 320, 200 - TStatusBarData.sb_topoffset, 0, TStatusBarData.sb_topoffset, SCN_FG, true);
end;

//==============================================================================
// SB_Responder
//
// Respond to keyboard input events,
//  intercept cheats.
//
//==============================================================================
class function TStatusBarRoutines.SB_Responder(AEv: Pevent_t): boolean;
var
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
      LAteit := (LCht_ret in [{cht_pending, }cht_acquired]); // JVAL: 20211101 - Crouch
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
      if check_cheat(@TStatusBarData.cheat_quicken, Chr(AEv.data1)) then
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
              check_cheat(@TStatusBarData.cheat_rambo, Chr(AEv.data1)) then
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
        TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_MUS);
        TEngineCheatRoutines.cht_GetParam(@TStatusBarData.cheat_mus, LBuf);

        LMusnum := Ord(mus_e1m1) + (Ord(LBuf[1]) - Ord('1')) * 9 + Ord(LBuf[2]) - Ord('1');

        if (LMusnum > 0) and (LBuf[2] <> '0') and
           ( ((LMusnum < 28) and (TGameStatState.gamemode <> shareware)) or
             ((LMusnum < 10) and (TGameStatState.gamemode = shareware))) then
          TSoundRoutines.S_ChangeMusic(LMusnum, true)
        else
          TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_NOMUS);
      end
      // Simplified, accepting "kitty", "noclip" and "idspispopd".
      // no clipping mode cheat
      else if check_cheat(@TStatusBarData.cheat_kitty, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_noclip, Chr(AEv.data1)) or
              check_cheat(@TStatusBarData.cheat_commercial_noclip, Chr(AEv.data1)) then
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

      TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_WLEV);

      LEpsd := Ord(LBuf[1]) - Ord('0');
      LMap := Ord(LBuf[2]) - Ord('0');
      // Catch invalid maps.
      if LEpsd < 1 then
        exit;

      if LMap < 1 then
        exit;

      if LMap > 9 then
        exit;

      // First check if we have a mapinfo entry for the requested level.
      // If this is present the remaining checks should be skipped.
      LEntry := TGameRoutines.G_LookupMapinfo(LEpsd, LMap);
      if Assigned(LEntry) then
        if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LEpsd, LMap)) > -1 then
        begin
          TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_CLEV);
          TGameRoutines.G_DeferedInitNew(TGameSession.GameSkill, LEpsd, LMap);
          result := result or LAteit;
          exit;
        end;

      // Ohmygod - this is not going to work.
      if (TGameStatState.gamemode = extendedwad) and (LEpsd > 5) then
        exit;

      if (TGameStatState.gamemode = registered) and (LEpsd > 3) then
        exit;

      if (TGameStatState.gamemode = shareware) and (LEpsd > 1) then
        exit;

      // So be it.
      if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LEpsd, LMap)) > -1 then
      begin
        TStatusBarData.CPlayer._message := ShortString(THereticTexts.STSTR_CLEV);
        TGameRoutines.G_DeferedInitNew(TGameSession.GameSkill, LEpsd, LMap);
      end;
    end;
  end;
  if TAutomapRoutines.amstate <> am_only then
    result := result or LAteit;
end;

end.

