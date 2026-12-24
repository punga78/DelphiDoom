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
//  UDMF Special effects
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit udmf_spec;

{$I Doom32.inc}

interface

uses
  d_delphi,
  p_mobj_h,
  r_defs,
  udmf_doors,
  DelphiDoom.Specials.Intf;

const
{$IFDEF DOOM_OR_STRIFE}
  LIGHTNING_SPECIAL = 20;
  LIGHTNING_SPECIAL2 = 19;
  LIGHTNING_SPECIAL_MASK = 31;
{$ENDIF}
{$IFDEF HERETIC}
  LIGHTNING_SPECIAL = 56;
  LIGHTNING_SPECIAL2 = 55;
  LIGHTNING_SPECIAL_MASK = 255;
{$ENDIF}


type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfSpecRoutines = class sealed
  public
    class var
      LevelHasLightning: boolean;
      NextLightningFlash: integer;
      LightningFlash: integer;
  public
    //==============================================================================
    //
    // P_FindSectorFromTag
    //
    //==============================================================================
    /// <summary>
    ///   Finds the next sector with the given tag after start in the sector array, returning its index and updating
    ///   start; returns -1 when there are no more. Same as P_FindSectorFromTag2, so it also matches ids from the
    ///   extra ids set.
    /// </summary>
    class function P_FindSectorFromTag(ATag: integer; var AStart: integer): integer; static;

    //==============================================================================
    //
    // P_FindSectorFromTag2
    //
    //==============================================================================
    /// <summary>
    ///   Search for the next sector after start with the given tag; for tags in 0 to 255 it also matches the extra id
    ///   set (moreids) of the sector. Returns the index and sets start to it, or sets both to -1 when none is left.
    /// </summary>
    class function P_FindSectorFromTag2(ATag: integer; var AStart: integer): integer; static;

    //==============================================================================
    //
    // P_FindLine
    //
    //==============================================================================
    /// <summary>
    ///   Finds the next line after position searchPosition^ whose tag equals lineTag, updating the position; returns
    ///   the line, or nil with the position set to -1 when no more.
    /// </summary>
    class function P_FindLine(ALineTag: integer; ASearchPosition: PInteger): Pline_t; static;

    //==============================================================================
    //
    // P_ConfigureLineSpecials
    //
    // Gives the registry that runs the line specials (the composition root creates it)
    //
    //==============================================================================
    /// <summary>
    ///   Gives the registry that executes the line specials (created by the composition root): it registers the
    ///   specials of this unit in it and keeps it for P_ExecuteLineSpecial.
    /// </summary>
    class procedure P_ConfigureLineSpecials(const ARegistry: ISpecialRegistry); static;

    //==============================================================================
    //
    // P_ExecuteLineSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Runs special number special with args on the line from the given side for actor mo, by putting them in a
    ///   context for the registry. Returns the result of the special, True when it did something. Stops with I_Error
    ///   if the registry was not configured.
    /// </summary>
    class function P_ExecuteLineSpecial(ASpecial: integer; AArgs: PByteArray; ALine: Pline_t;
      ASide: integer; AMo: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_ActivateLine
    //
    //==============================================================================
    /// <summary>
    ///   Activates a UDMF line special from an activation of the given type (use, cross, impact, push) by mo: checks
    ///   the line activators, restricts monsters to monster cross and push and to non secret lines, runs the special
    ///   and clears it on non repeatable lines, and changes the switch texture for use and impact lines. Returns True
    ///   if the line handled the activation.
    /// </summary>
    class function P_ActivateLine(ALine: Pline_t; AMo: Pmobj_t; ASide: integer; AActivationType: integer): boolean; static;

    //==============================================================================
    //
    // P_LineToArgs
    //
    //==============================================================================
    /// <summary>
    ///   Copies the five arguments of the line into args and converts line.special from the stored UDMF number to the
    ///   special number (subtracts UDMF_SPECIAL_START). Must be paired with P_ArgsToLine.
    /// </summary>
    class procedure P_LineToArgs(ALine: Pline_t; const AArgs: PByteArray); static;

    //==============================================================================
    //
    // P_ArgsToLine
    //
    //==============================================================================
    /// <summary>
    ///   Writes args back into the five arguments of the line and restores line.special by adding UDMF_SPECIAL_START
    ///   again; inverse of P_LineToArgs, used after the special may have changed its arguments.
    /// </summary>
    class procedure P_ArgsToLine(ALine: Pline_t; const AArgs: PByteArray); static;

    //==============================================================================
    //
    // P_ExecuteActorSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Runs special number special (stored with the UDMF offset) for actor mo, using five integer args converted to
    ///   bytes and back, with no line. Returns the result of the special.
    /// </summary>
    class function P_ExecuteActorSpecial(ASpecial: integer; AArgs: PIntegerArray; AMo: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_ForceLightning
    //
    //==============================================================================
    /// <summary>
    ///   Makes the next lightning flash happen after the given number of tics (default 0, so immediately) by setting
    ///   NextLightningFlash.
    /// </summary>
    class procedure P_ForceLightning(const ATics: Integer = 0); static;

    //==============================================================================
    //
    // P_InitLightning
    //
    //==============================================================================
    /// <summary>
    ///   At level start decides whether the map has lightning: it needs MAPINFO with the lightning flag and at least
    ///   one sector with sky ceiling or a lightning special. If so it sets LevelHasLightning and schedules the first
    ///   flash after a random 5 to 20 seconds.
    /// </summary>
    class procedure P_InitLightning; static;

    //==============================================================================
    //
    // P_LightningFlash
    //
    //==============================================================================
    /// <summary>
    ///   Called every tic when the level has lightning: while a flash is on it fades the light of the lightning
    ///   sectors, and when it ends restores their light level and the normal sky. Otherwise it starts a flash, raises
    ///   the light of the sectors, switches to the second sky, plays the thunder sound and schedules the next flash
    ///   at random.
    /// </summary>
    class procedure P_LightningFlash; static;
  end;

implementation

uses
  doomdef,
  doomdata,
  d_think,
  d_player,
  g_game,
  m_fixed,
  m_rnd,
  tables,
  i_system,
  p_acs,
  p_common,
  p_inter,
  p_maputl,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_setup,
  p_sounds,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  DelphiDoom.Engine.World.SwitchRules,
  p_switch,
  p_tick,
  p_udmf,
  po_man,
  r_sky,
  sounddata,
  s_sound,
  udmf_ceilng,
  udmf_floor,
  udmf_lights,
  udmf_mobj,
  udmf_plats,
  udmf_telept,
  udmf_things;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfSpecLocalRoutines = class sealed
  public
    class var
      lineSpecials: ISpecialRegistry;
    class function EVH_SectorSoundChange(AArgs: PByteArray): boolean; static;
    class function CheckedLockedDoor(AMo: Pmobj_t; ALock: byte): boolean; static;
    class procedure P_LocalEarthQuakeEx(const AActor: Pmobj_t; const ATics: integer; const AIntensity: fixed_t; const AMaxtdist, AMaxddist: fixed_t); static;
    class function U_LocalQuake(AArgs: PByteArray; AActor: Pmobj_t): boolean; static;
    class procedure P_RegisterLineSpecials(const ARegistry: ISpecialRegistry); static;
    class function Special1(const AContext: TSpecialContext): boolean; static;
    class function Special2(const AContext: TSpecialContext): boolean; static;
    class function Special3(const AContext: TSpecialContext): boolean; static;
    class function Special4(const AContext: TSpecialContext): boolean; static;
    class function Special5(const AContext: TSpecialContext): boolean; static;
    class function Special6(const AContext: TSpecialContext): boolean; static;
    class function Special7(const AContext: TSpecialContext): boolean; static;
    class function Special8(const AContext: TSpecialContext): boolean; static;
    class function Special10(const AContext: TSpecialContext): boolean; static;
    class function Special11(const AContext: TSpecialContext): boolean; static;
    class function Special12(const AContext: TSpecialContext): boolean; static;
    class function Special13(const AContext: TSpecialContext): boolean; static;
    class function Special20(const AContext: TSpecialContext): boolean; static;
    class function Special21(const AContext: TSpecialContext): boolean; static;
    class function Special22(const AContext: TSpecialContext): boolean; static;
    class function Special23(const AContext: TSpecialContext): boolean; static;
    class function Special24(const AContext: TSpecialContext): boolean; static;
    class function Special25(const AContext: TSpecialContext): boolean; static;
    class function Special26(const AContext: TSpecialContext): boolean; static;
    class function Special27(const AContext: TSpecialContext): boolean; static;
    class function Special28(const AContext: TSpecialContext): boolean; static;
    class function Special29(const AContext: TSpecialContext): boolean; static;
    class function Special30(const AContext: TSpecialContext): boolean; static;
    class function Special31(const AContext: TSpecialContext): boolean; static;
    class function Special32(const AContext: TSpecialContext): boolean; static;
    class function Special35(const AContext: TSpecialContext): boolean; static;
    class function Special36(const AContext: TSpecialContext): boolean; static;
    class function Special40(const AContext: TSpecialContext): boolean; static;
    class function Special41(const AContext: TSpecialContext): boolean; static;
    class function Special42(const AContext: TSpecialContext): boolean; static;
    class function Special43(const AContext: TSpecialContext): boolean; static;
    class function Special44(const AContext: TSpecialContext): boolean; static;
    class function Special45(const AContext: TSpecialContext): boolean; static;
    class function Special46(const AContext: TSpecialContext): boolean; static;
    class function Special60(const AContext: TSpecialContext): boolean; static;
    class function Special61(const AContext: TSpecialContext): boolean; static;
    class function Special62(const AContext: TSpecialContext): boolean; static;
    class function Special63(const AContext: TSpecialContext): boolean; static;
    class function Special64(const AContext: TSpecialContext): boolean; static;
    class function Special65(const AContext: TSpecialContext): boolean; static;
    class function Special66(const AContext: TSpecialContext): boolean; static;
    class function Special67(const AContext: TSpecialContext): boolean; static;
    class function Special68(const AContext: TSpecialContext): boolean; static;
    class function Special69(const AContext: TSpecialContext): boolean; static;
    class function Special70(const AContext: TSpecialContext): boolean; static;
    class function Special71(const AContext: TSpecialContext): boolean; static;
    class function Special72(const AContext: TSpecialContext): boolean; static;
    class function Special73(const AContext: TSpecialContext): boolean; static;
{$IFDEF STRIFE}
    class function Special74(const AContext: TSpecialContext): boolean; static;
{$ENDIF}
    class function Special75(const AContext: TSpecialContext): boolean; static;
    class function Special80(const AContext: TSpecialContext): boolean; static;
    class function Special81(const AContext: TSpecialContext): boolean; static;
    class function Special82(const AContext: TSpecialContext): boolean; static;
    class function Special83(const AContext: TSpecialContext): boolean; static;
    class function Special90(const AContext: TSpecialContext): boolean; static;
    class function Special91(const AContext: TSpecialContext): boolean; static;
    class function Special92(const AContext: TSpecialContext): boolean; static;
    class function Special93(const AContext: TSpecialContext): boolean; static;
    class function Special94(const AContext: TSpecialContext): boolean; static;
    class function Special95(const AContext: TSpecialContext): boolean; static;
    class function Special96(const AContext: TSpecialContext): boolean; static;
    class function Special109(const AContext: TSpecialContext): boolean; static;
    class function Special110(const AContext: TSpecialContext): boolean; static;
    class function Special111(const AContext: TSpecialContext): boolean; static;
    class function Special112(const AContext: TSpecialContext): boolean; static;
    class function Special113(const AContext: TSpecialContext): boolean; static;
    class function Special114(const AContext: TSpecialContext): boolean; static;
    class function Special115(const AContext: TSpecialContext): boolean; static;
    class function Special116(const AContext: TSpecialContext): boolean; static;
    class function Special120(const AContext: TSpecialContext): boolean; static;
    class function Special130(const AContext: TSpecialContext): boolean; static;
    class function Special131(const AContext: TSpecialContext): boolean; static;
    class function Special132(const AContext: TSpecialContext): boolean; static;
    class function Special133(const AContext: TSpecialContext): boolean; static;
    class function Special134(const AContext: TSpecialContext): boolean; static;
    class function Special135(const AContext: TSpecialContext): boolean; static;
    class function Special136(const AContext: TSpecialContext): boolean; static;
    class function Special137(const AContext: TSpecialContext): boolean; static;
    class function Special138(const AContext: TSpecialContext): boolean; static;
    class function Special140(const AContext: TSpecialContext): boolean; static;
  end;

//==============================================================================
//
// P_FindSectorFromTag
//
//==============================================================================
class function TUdmfSpecRoutines.P_FindSectorFromTag(ATag: integer; var AStart: integer): integer;
begin
  result := P_FindSectorFromTag2(ATag, AStart);
end;

//==============================================================================
//
// P_FindSectorFromTag2
//
//==============================================================================
class function TUdmfSpecRoutines.P_FindSectorFromTag2(ATag: integer; var AStart: integer): integer;
var
  LI: integer;
  LB: Byte;
begin
  if TDelphiRoutines.IsIntegerInRange(ATag, 0, 255) then
  begin
    LB := ATag;
    for LI := AStart + 1 to TSetupBaseRoutines.numsectors - 1 do
    begin
      if LB in TSetupBaseRoutines.sectors[LI].moreids then
      begin
        result := LI;
        AStart := result;
        exit;
      end;
      if TSetupBaseRoutines.sectors[LI].tag = ATag then
      begin
        result := LI;
        AStart := result;
        exit;
      end;
    end;
  end
  else
  begin
    for LI := AStart + 1 to TSetupBaseRoutines.numsectors - 1 do
      if TSetupBaseRoutines.sectors[LI].tag = ATag then
      begin
        result := LI;
        AStart := result;
        exit;
      end;
  end;

  result := -1;
  AStart := -1;
end;

//==============================================================================
//
// P_FindLine
//
//==============================================================================
class function TUdmfSpecRoutines.P_FindLine(ALineTag: integer; ASearchPosition: PInteger): Pline_t;
var
  LI: integer;
begin
  for LI := ASearchPosition^ + 1 to TSetupBaseRoutines.numlines - 1 do
    if TSetupBaseRoutines.lines[LI].tag = ALineTag then
    begin
      result := @TSetupBaseRoutines.lines[LI];
      ASearchPosition^ := LI;
      exit;
    end;
  ASearchPosition^ := -1;
  result := nil;
end;

//==============================================================================
//
// P_LightningFlash
//
//==============================================================================
class procedure TUdmfSpecRoutines.P_LightningFlash;
const
  SND_THUNDR = 'THUNDR';
var
  LI: integer;
  LTempSec: Psector_t;
  LFoundSec: boolean;
  LFlashLight: integer;
begin
  if TUdmfSpecRoutines.LightningFlash <> 0 then
  begin
    dec(TUdmfSpecRoutines.LightningFlash);
    if TUdmfSpecRoutines.LightningFlash <> 0 then
    begin
      LTempSec := @TSetupBaseRoutines.sectors[0];
      for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
      begin
        if (LTempSec.ceilingpic = TRendererSky.skyflatnum) or
           (LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL) or
           (LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL2) then
        begin
          if LTempSec.lightninglightlevel < LTempSec.lightlevel - 4 then
            LTempSec.lightlevel := LTempSec.lightlevel - 4;
        end;
        inc(LTempSec);
      end;
    end
    else
    begin // remove the alternate lightning flash special
      LTempSec := @TSetupBaseRoutines.sectors[0];
      for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
      begin
        if (LTempSec.ceilingpic = TRendererSky.skyflatnum) or
           (LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL) or
           (LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL2) then
        begin
          LTempSec.lightlevel := LTempSec.lightninglightlevel;
        end;
        inc(LTempSec);
      end;
      TRendererSky.skytexture := TRendererSky.skytexture1;
    end;
    exit;
  end;
  TUdmfSpecRoutines.LightningFlash := (TEngineRandomRoutines.P_Random and 7) + 8;
  LFlashLight := 200 + (TEngineRandomRoutines.P_Random and 31);
  LTempSec := @TSetupBaseRoutines.sectors[0];
  LFoundSec := false;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if (LTempSec.ceilingpic = TRendererSky.skyflatnum) or
       (LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL) or
       (LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL2) then
    begin
      LTempSec.lightninglightlevel := LTempSec.lightlevel;
      if LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL then
      begin
        LTempSec.lightlevel := LTempSec.lightlevel + 64;
        if LTempSec.lightlevel > LFlashLight then
          LTempSec.lightlevel := LFlashLight;
      end
      else if LTempSec.special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL2 then
      begin
        LTempSec.lightlevel := LTempSec.lightlevel + 32;
        if LTempSec.lightlevel > LFlashLight then
          LTempSec.lightlevel := LFlashLight;
      end
      else
        LTempSec.lightlevel := LFlashLight;
      if LTempSec.lightlevel < LTempSec.lightninglightlevel then
      begin
        LTempSec.lightlevel := LTempSec.lightninglightlevel;
      end;
      LFoundSec := true;
    end;
    inc(LTempSec);
  end;
  if LFoundSec then
  begin
    TRendererSky.skytexture := TRendererSky.skytexture2;
    TSoundRoutines.S_StartSound(nil, SND_THUNDR);
  end;
  // Calculate the next lighting flash
  if TUdmfSpecRoutines.NextLightningFlash = 0 then
  begin
    if TEngineRandomRoutines.P_Random < 50 then
    begin // Immediate Quick flash
      TUdmfSpecRoutines.NextLightningFlash := (TEngineRandomRoutines.P_Random and 15) + 16;
    end
    else
    begin
      if (TEngineRandomRoutines.P_Random < 128) and (TTickState.LevelTime and 32 = 0) then
        TUdmfSpecRoutines.NextLightningFlash := ((TEngineRandomRoutines.P_Random and 7) + 2) * TICRATE
      else
        TUdmfSpecRoutines.NextLightningFlash := ((TEngineRandomRoutines.P_Random and 15) + 5) * TICRATE;
    end;
  end;
end;

//==============================================================================
//
// P_ForceLightning
//
//==============================================================================
class procedure TUdmfSpecRoutines.P_ForceLightning(const ATics: Integer = 0);
begin
  TUdmfSpecRoutines.NextLightningFlash := ATics;
end;

//==============================================================================
//
// P_InitLightning
//
//==============================================================================
class procedure TUdmfSpecRoutines.P_InitLightning;
var
  LI: integer;
  LSecCount: integer;
begin
  if (Assigned(TGameSession.GameMapInfo)) and not TGameSession.GameMapInfo.lightning then
  begin
    TUdmfSpecRoutines.LevelHasLightning := false;
    TUdmfSpecRoutines.LightningFlash := 0;
    exit;
  end
  else if not Assigned(TGameSession.GameMapInfo) then
  begin
    TUdmfSpecRoutines.LevelHasLightning := false;
    TUdmfSpecRoutines.LightningFlash := 0;
    exit;
  end;

  TUdmfSpecRoutines.LightningFlash := 0;
  LSecCount := 0;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
    if (TSetupBaseRoutines.sectors[LI].ceilingpic = TRendererSky.skyflatnum) or
       (TSetupBaseRoutines.sectors[LI].special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL) or
       (TSetupBaseRoutines.sectors[LI].special and LIGHTNING_SPECIAL_MASK = LIGHTNING_SPECIAL2) then
      inc(LSecCount);

  if LSecCount > 0 then
    TUdmfSpecRoutines.LevelHasLightning := true
  else
  begin
    TUdmfSpecRoutines.LevelHasLightning := false;
    exit;
  end;

  TUdmfSpecRoutines.NextLightningFlash := ((TEngineRandomRoutines.P_Random and 15) + 5) * TICRATE; // don't flash at level start
end;

//==============================================================================
//
// EVH_SectorSoundChange
//
//==============================================================================
class function TUdmfSpecLocalRoutines.EVH_SectorSoundChange(AArgs: PByteArray): boolean;
var
  LSecNum: integer;
begin

  if AArgs[0] = 0 then
  begin
    result := false;
    exit;
  end;

  result := false;
  LSecNum := -1;
  while TUdmfSpecRoutines.P_FindSectorFromTag2(AArgs[0], LSecNum) >= 0 do
  begin
    TSetupBaseRoutines.sectors[LSecNum].seqType := AArgs[1];
    result := true;
  end;
end;

//==============================================================================
//
// CheckedLockedDoor
//
//==============================================================================
class function TUdmfSpecLocalRoutines.CheckedLockedDoor(AMo: Pmobj_t; ALock: byte): boolean;
var
  LLockedBuffer: string;
begin
  if not Assigned(AMo.player) then
  begin
    result := false;
    exit;
  end;

  if ALock <> 0 then
  begin
{$IFDEF DOOM_OR_STRIFE}
    if not TDelphiRoutines.IsIntegerInRange(ALock, 1, Ord(NUMCARDS)) or not Pplayer_t(AMo.player).cards[ALock - 1] then
{$ENDIF}
{$IFDEF HERETIC}
    if not TDelphiRoutines.IsIntegerInRange(ALock, 1, Ord(NUMKEYCARDS)) or not Pplayer_t(AMo.player).keys[ALock - 1] then
{$ENDIF}
    begin
{$IFDEF DOOM_OR_STRIFE}
      if not TDelphiRoutines.IsIntegerInRange(ALock, 1, Ord(NUMCARDS)) then
        LLockedBuffer := 'YOU NEED A KEY'
      else
{$ENDIF}
{$IFDEF HERETIC}
      if not TDelphiRoutines.IsIntegerInRange(ALock, 1, Ord(NUMKEYCARDS)) then
        LLockedBuffer := 'YOU NEED A KEY'
      else
{$ENDIF}
      TTextFormatter.Sprintf(LLockedBuffer, 'YOU NEED THE %s', [TGameDefState.TextKeyMessages[ALock - 1]]);
      Pplayer_t(AMo.player)._message := LLockedBuffer;
{$IFDEF DOOM_OR_STRIFE}
      TSoundRoutines.S_StartSound(AMo, Ord(sfx_oof));
{$ENDIF}
{$IFDEF HERETIC}
      TSoundRoutines.S_StartSound(AMo, Ord(sfx_plroof));
{$ENDIF}
      result := false;
      exit;
    end;
  end;
  result := true;
end;

//==============================================================================
//
// P_LocalEarthQuakeEx
//
//==============================================================================
class procedure TUdmfSpecLocalRoutines.P_LocalEarthQuakeEx(const AActor: Pmobj_t; const ATics: integer; const AIntensity: fixed_t; const AMaxtdist, AMaxddist: fixed_t);
const
  SND_QUAKE = 'QUAKE2';
var
  LI: integer;
  LDist: fixed_t;
  LFrac: fixed_t;
  LTestintensity: fixed_t;
  LPmo: Pmobj_t;
  LRnd: integer;
  LAn: angle_t;
begin
  // JVAL: Actor's active sound is the quake sound
  if AActor.info.activesound <> 0 then
    TMobjSoundRoutines.A_ActiveSound(AActor, AActor)
  else
    TSoundRoutines.S_StartSound(AActor, SND_QUAKE);

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
    begin
      LPmo := TGameSession.Players[LI].mo;
      LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LPmo.x, AActor.y - LPmo.y);
      LDist := TMapUtilRoutines.P_AproxDistance(AActor.z - LPmo.z, LDist); // 3d distance
      if LDist <= AMaxtdist then
      begin
        if TGameSession.Players[LI].quaketics < ATics then
          TGameSession.Players[LI].quaketics := ATics;
        LFrac := TEngineFixedRoutines.FixedDiv(LDist, AMaxtdist) * (FINEANGLES div 4);
        LTestintensity := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LFrac shr ANGLETOFINESHIFT], AIntensity); // JVAL: 20200508 - Curved
        if TGameSession.Players[LI].quakeintensity < LTestintensity then
          TGameSession.Players[LI].quakeintensity := LTestintensity;
      end;
      if (LDist < AMaxddist) and (LPmo.z <= LPmo.floorz) then
      begin
        if TEngineRandomRoutines.P_Random < 50 then
          TInteractionRoutines.P_DamageMobj(TGameSession.Players[LI].mo, nil, nil, (1 + (TEngineRandomRoutines.P_Random and 7)));
        // Thrust player around
        LRnd := TEngineRandomRoutines.P_Random;
        LAn := LPmo.angle + ANG1 * LRnd;
        TCommonMovementActions.P_ThrustMobj(LPmo, LAn, AIntensity div 2);
      end;
    end;
end;

//==============================================================================
//
// U_LocalQuake
//
// Quake variables
//
//    args[0]    Intensity on richter scale (2..9)
//    args[1]    Duration in tics
//    args[2]    Radius for damage
//    args[3]    Radius for tremor
//    args[4]    TID of map thing for focus of quake
//
//==============================================================================
class function TUdmfSpecLocalRoutines.U_LocalQuake(AArgs: PByteArray; AActor: Pmobj_t): boolean;
const
  QUAKEINTENSITIES: array[2..9] of fixed_t = (
    FRACUNIT div 4,
    FRACUNIT div 2,
    (FRACUNIT * 3) div 4,
    FRACUNIT,
    FRACUNIT + FRACUNIT div 4,
    FRACUNIT + FRACUNIT div 2,
    FRACUNIT + (FRACUNIT * 3) div 4,
    2 * FRACUNIT
  );
var
  LFocus: Pmobj_t;
  LLastfound: Pthinker_t;
begin
  result := false;
  LLastfound := @TTickState.ThinkerCap;
  repeat
    LFocus := TUdmfMobjRoutines.P_FindMobjFromTID(AArgs[4], Pointer(LLastfound));
    if Assigned(LFocus) then
      P_LocalEarthQuakeEx(
        LFocus,
        AArgs[1] * FRACUNIT,
        QUAKEINTENSITIES[TDelphiRoutines.GetIntegerInRange(AArgs[0], 2, 9)],
        AArgs[3] * FRACUNIT * 64,
        AArgs[2] * FRACUNIT * 64
      );
  until not Assigned(LFocus);
end;

//==============================================================================
//
// Special 1 - Poly Start Line
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special1(const AContext: TSpecialContext): boolean;
begin
  result := false;
end;

//==============================================================================
//
// Special 2 - Poly Rotate Left
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special2(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_RotatePoly(LLine, LArgs, 1, false);
end;

//==============================================================================
//
// Special 3 - Poly Rotate Right
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special3(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_RotatePoly(LLine, LArgs, -1, false);
end;

//==============================================================================
//
// Special 4 - Poly Move
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special4(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_MovePoly(LLine, LArgs, false, false);
end;

//==============================================================================
//
// Special 5 - Poly Explicit Line:  Only used in initialization
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special5(const AContext: TSpecialContext): boolean;
begin
  result := false;
end;

//==============================================================================
//
// Special 6 - Poly Move Times 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special6(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_MovePoly(LLine, LArgs, true, false);
end;

//==============================================================================
//
// Special 7 - Poly Door Swing
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special7(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_OpenPolyDoor(LLine, LArgs, PODOOR_SWING);
end;

//==============================================================================
//
// Special 8 - Poly Door Slide
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special8(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_OpenPolyDoor(LLine, LArgs, PODOOR_SLIDE);
end;

//==============================================================================
//
// Special 10 - Door Close
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special10(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfDoorRoutines.EVH_DoDoor(LLine, LArgs, DREV_CLOSE);
end;

//==============================================================================
//
// Special 11 - Door Open
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special11(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LArgs[0] = 0 then
    result := TUdmfDoorRoutines.EVH_VerticalDoor(LLine, LMo)
  else
    result := TUdmfDoorRoutines.EVH_DoDoor(LLine, LArgs, DREV_OPEN);
end;

//==============================================================================
//
// Special 12 - Door Raise
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special12(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LArgs[0] = 0 then
    result := TUdmfDoorRoutines.EVH_VerticalDoor(LLine, LMo)
  else
    result := TUdmfDoorRoutines.EVH_DoDoor(LLine, LArgs, DREV_NORMAL);
end;

//==============================================================================
//
// Special 13 - Door Locked_Raise
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special13(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if TUdmfSpecLocalRoutines.CheckedLockedDoor(LMo, LArgs[3]) then
  begin
    if LArgs[0] = 0 then
      result := TUdmfDoorRoutines.EVH_VerticalDoor(LLine, LMo)
    else
      result := TUdmfDoorRoutines.EVH_DoDoor(LLine, LArgs, DREV_NORMAL);
  end;
end;

//==============================================================================
//
// Special 20 - Floor Lower by Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special20(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_LOWERFLOORBYVALUE);
end;

//==============================================================================
//
// Special 21 - Floor Lower to Lowest
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special21(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_LOWERFLOORTOLOWEST);
end;

//==============================================================================
//
// Special 22 - Floor Lower to Nearest
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special22(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_LOWERFLOOR);
end;

//==============================================================================
//
// Special 23 - Floor Raise by Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special23(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_RAISEFLOORBYVALUE);
end;

//==============================================================================
//
// Special 24 - Floor Raise to Highest
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special24(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_RAISEFLOOR);
end;

//==============================================================================
//
// Special 25 - Floor Raise to Nearest
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special25(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_RAISEFLOORTONEAREST);
end;

//==============================================================================
//
// Special 26 - Stairs Build Down Normal
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special26(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_BuildStairs(LLine, LArgs, -1, STAIRS_NORMAL);
end;

//==============================================================================
//
// Special 27 - Build Stairs Up Normal
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special27(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_BuildStairs(LLine, LArgs, 1, STAIRS_NORMAL);
end;

//==============================================================================
//
// Special 28 - Floor Raise and Crush
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special28(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_RAISEFLOORCRUSH);
end;

//==============================================================================
//
// Special 29 - Build Pillar (no crushing)
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special29(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_BuildPillar(LLine, LArgs, false);
end;

//==============================================================================
//
// Special 30 - Open Pillar
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special30(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_OpenPillar(LLine, LArgs);
end;

//==============================================================================
//
// Special 31 - Stairs Build Down Sync
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special31(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_BuildStairs(LLine, LArgs, -1, STAIRS_SYNC);
end;

//==============================================================================
//
// Special 32 - Build Stairs Up Sync
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special32(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_BuildStairs(LLine, LArgs, 1, STAIRS_SYNC);
end;

//==============================================================================
//
// Special 35 - Raise Floor by Value Times 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special35(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_RAISEBYVALUETIMES8);
end;

//==============================================================================
//
// Special 36 - Lower Floor by Value Times 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special36(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_LOWERBYVALUETIMES8);
end;

//==============================================================================
//
// Special 40 - Ceiling Lower by Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special40(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_DoCeiling(LLine, LArgs, CLEV_LOWERBYVALUE);
end;

//==============================================================================
//
// Special 41 - Ceiling Raise by Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special41(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_DoCeiling(LLine, LArgs, CLEV_RAISEBYVALUE);
end;

//==============================================================================
//
// Special 42 - Ceiling Crush and Raise
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special42(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_DoCeiling(LLine, LArgs, CLEV_CRUSHANDRAISE);
end;

//==============================================================================
//
// Special 43 - Ceiling Lower and Crush
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special43(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_DoCeiling(LLine, LArgs, CLEV_LOWERANDCRUSH);
end;

//==============================================================================
//
// Special 44 - Ceiling Crush Stop
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special44(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_CeilingCrushStop(LLine, LArgs);
end;

//==============================================================================
//
// Special 45 - Ceiling Crush Raise and Stay
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special45(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_DoCeiling(LLine, LArgs, CLEV_CRUSHRAISEANDSTAY);
end;

//==============================================================================
//
// Special 46 - Floor Crush Stop
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special46(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_FloorCrushStop(LLine, LArgs);
end;

//==============================================================================
//
// Special 60 - Plat Perpetual Raise
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special60(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfPlatRoutines.EVH_DoPlat(LLine, LArgs, PLAT_PERPETUALRAISE, 0);
end;

//==============================================================================
//
// Special 61 - Plat Stop
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special61(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := false;
  TUdmfPlatRoutines.EVH_StopPlat(LLine, LArgs);
end;

//==============================================================================
//
// Special 62 - Plat Down-Wait-Up-Stay
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special62(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfPlatRoutines.EVH_DoPlat(LLine, LArgs, PLAT_DOWNWAITUPSTAY, 0);
end;

//==============================================================================
//
// Special 63 - Plat Down-by-Value*8-Wait-Up-Stay
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special63(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfPlatRoutines.EVH_DoPlat(LLine, LArgs, PLAT_DOWNBYVALUEWAITUPSTAY, 0);
end;

//==============================================================================
//
// Special 64 - Plat Up-Wait-Down-Stay
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special64(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfPlatRoutines.EVH_DoPlat(LLine, LArgs, PLAT_UPWAITDOWNSTAY, 0);
end;

//==============================================================================
//
// Special 65 - Plat Up-by-Value*8-Wait-Down-Stay
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special65(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfPlatRoutines.EVH_DoPlat(LLine, LArgs, PLAT_UPBYVALUEWAITDOWNSTAY, 0);
end;

//==============================================================================
//
// Special 66 - Floor Lower Instant * 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special66(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_LOWERTIMES8INSTANT);
end;

//==============================================================================
//
// Special 67 - Floor Raise Instant * 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special67(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_RAISETIMES8INSTANT);
end;

//==============================================================================
//
// Special 68 - Floor Move to Value * 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special68(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloor(LLine, LArgs, FLEV_MOVETOVALUETIMES8);
end;

//==============================================================================
//
// Special 69 - Ceiling Move to Value * 8
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special69(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfCeilingRoutines.EVH_DoCeiling(LLine, LArgs, CLEV_MOVETOVALUETIMES8);
end;

//==============================================================================
//
// Special 70 - Teleport
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special70(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LSide = 0 then
  begin // Only teleport when crossing the front side of a line
    result := TUdmfTeleportRoutines.EVH_Teleport(LArgs[0], LMo, true);
  end;
end;

//==============================================================================
//
// Special 71 - Teleport, no fog
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special71(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LSide = 0 then
  begin // Only teleport when crossing the front side of a line
    result := TUdmfTeleportRoutines.EVH_Teleport(LArgs[0], LMo, false);
  end;
end;

//==============================================================================
//
// Special 72 - Thrust Mobj
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special72(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LSide = 0 then // Only thrust on side 0
  begin
    TCommonMovementActions.P_ThrustMobj(LMo, LArgs[0] * (ANG90 div 64), LArgs[1] * FRACUNIT);
    result := true;
  end;
end;

//==============================================================================
//
// Special 73 - Damage Mobj
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special73(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LArgs[0] <> 0 then
    TInteractionRoutines.P_DamageMobj(LMo, nil, nil, LArgs[0])
  else  // If arg1 is zero, then guarantee a kill
    TInteractionRoutines.P_DamageMobj(LMo, nil, nil, 10000);
  result := true;
end;

{$IFDEF STRIFE}
//==============================================================================
//
// Special 74 - Teleport_NewMap
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special74(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LSide = 0 then
  begin // Only teleport when crossing the front side of a line
    if not ((Assigned(LMo)) and (Assigned(LMo.player)) and (Pplayer_t(LMo.player).playerstate = PST_DEAD)) then // Players must be alive to teleport
    begin
      result := true;
      TGameRoutines.G_RiftExitLevel(LArgs[0], LArgs[1], LArgs[2] * ANGLEMAX_DIV_256);
    end;
  end;
end;
{$ENDIF}

//==============================================================================
//
// Special 75 - Teleport_EndGame
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special75(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := false;
  if LSide = 0 then
  begin // Only teleport when crossing the front side of a line
    if not ((Assigned(LMo)) and (Assigned(LMo.player)) and (Pplayer_t(LMo.player).playerstate = PST_DEAD)) then // Players must be alive to teleport
    begin
      result := true;
      TGameRoutines.G_ExitLevel
{$IFDEF STRIFE}(LArgs[0])
{$ENDIF};
    end;
  end;
end;

//==============================================================================
//
// Special 80 - ACS_Execute
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special80(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := TAcsScriptRoutines.P_StartACS(LArgs[0], LArgs[1], @LArgs[2], LMo, LLine, LSide);
end;

//==============================================================================
//
// Special 81 - ACS_Suspend
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special81(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TAcsScriptRoutines.P_SuspendACS(LArgs[0], LArgs[1]);
end;

//==============================================================================
//
// Special 82 - ACS_Terminate
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special82(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TAcsScriptRoutines.P_TerminateACS(LArgs[0], LArgs[1]);
end;

//==============================================================================
//
// Special 83 - ACS_LockedExecute
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special83(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
  LSide: integer;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  LSide := AContext.Side;
  LMo := Pmobj_t(AContext.Actor);
  result := TAcsScriptRoutines.P_StartLockedACS(LLine, LArgs, LMo, LSide);
end;

//==============================================================================
//
// Special 90 - Poly Rotate Left Override
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special90(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_RotatePoly(LLine, LArgs, 1, true);
end;

//==============================================================================
//
// Special 91 - Poly Rotate Right Override
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special91(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_RotatePoly(LLine, LArgs, -1, true);
end;

//==============================================================================
//
// Special 92 - Poly Move Override
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special92(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_MovePoly(LLine, LArgs, false, true);
end;

//==============================================================================
//
// Special 93 - Poly Move Times 8 Override
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special93(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TPolyobjRoutines.EVH_MovePoly(LLine, LArgs, true, true);
end;

//==============================================================================
//
// Special 94 - Build Pillar Crush
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special94(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_BuildPillar(LLine, LArgs, true);
end;

//==============================================================================
//
// Special 95 - Lower Floor and Ceiling
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special95(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloorAndCeiling(LLine, LArgs, false);
end;

//==============================================================================
//
// Special 96 - Raise Floor and Ceiling
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special96(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfFloorRoutines.EVH_DoFloorAndCeiling(LLine, LArgs, true);
end;

//==============================================================================
//
// Special 109 - Force Lightning
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special109(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := true;
  TUdmfSpecRoutines.P_ForceLightning(LArgs[0]);
end;

//==============================================================================
//
// Special 110 - Light Raise by Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special110(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_RAISEBYVALUE);
end;

//==============================================================================
//
// Special 111 - Light Lower by Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special111(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_LOWERBYVALUE);
end;

//==============================================================================
//
// Special 112 - Light Change to Value
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special112(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_CHANGETOVALUE);
end;

//==============================================================================
//
// Special 113 - Light Fade
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special113(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_FADE);
end;

//==============================================================================
//
// Special 114 - Light Glow
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special114(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_GLOW);
end;

//==============================================================================
//
// Special 115 - Light Flicker
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special115(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_FLICKER);
end;

//==============================================================================
//
// Special 116 - Light Strobe
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special116(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LLine: Pline_t;
begin
  LArgs := PByteArray(AContext.Args);
  LLine := Pline_t(AContext.Line);
  result := TUdmfLightRoutines.EVH_SpawnLight(LLine, LArgs, LITE_STROBE);
end;

//==============================================================================
//
// Special 120 - Quake Tremor
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special120(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
  LMo: Pmobj_t;
begin
  LArgs := PByteArray(AContext.Args);
  LMo := Pmobj_t(AContext.Actor);
  result := TUdmfSpecLocalRoutines.U_LocalQuake(LArgs, LMo);
end;

//==============================================================================
//
// Special 130 - Thing_Activate
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special130(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingActivate(LArgs[0]);
end;

//==============================================================================
//
// Special 131 - Thing_Deactivate
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special131(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingDeactivate(LArgs[0]);
end;

//==============================================================================
//
// Special 132 - Thing_Remove
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special132(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingRemove(LArgs[0]);
end;

//==============================================================================
//
// Special 133 - Thing_Destroy
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special133(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingDestroy(LArgs[0]);
end;

//==============================================================================
//
// Special 134 - Thing_Projectile
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special134(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingProjectile(LArgs, false);
end;

//==============================================================================
//
// Special 135 - Thing_Spawn
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special135(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingSpawn(LArgs, true);
end;

//==============================================================================
//
// Special 136 - Thing_ProjectileGravity
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special136(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingProjectile(LArgs, true);
end;

//==============================================================================
//
// Special 137 - Thing_SpawnNoFog
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special137(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfThingRoutines.EVH_ThingSpawn(LArgs, false);
end;

//==============================================================================
//
// Special 138 - Floor_Waggle
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special138(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfFloorRoutines.EVH_StartFloorWaggle(LArgs[0], LArgs[1], LArgs[2], LArgs[3], LArgs[4]);
end;

//==============================================================================
//
// Special 140 - Sector_SoundChange
//
//==============================================================================
class function TUdmfSpecLocalRoutines.Special140(const AContext: TSpecialContext): boolean;
var
  LArgs: PByteArray;
begin
  LArgs := PByteArray(AContext.Args);
  result := TUdmfSpecLocalRoutines.EVH_SectorSoundChange(LArgs);
end;

//==============================================================================
//
// P_RegisterLineSpecials
//
//==============================================================================
class procedure TUdmfSpecLocalRoutines.P_RegisterLineSpecials(const ARegistry: ISpecialRegistry);
begin
  ARegistry.Register(1, Special1); // Poly Start Line
  ARegistry.Register(2, Special2); // Poly Rotate Left
  ARegistry.Register(3, Special3); // Poly Rotate Right
  ARegistry.Register(4, Special4); // Poly Move
  ARegistry.Register(5, Special5); // Poly Explicit Line:  Only used in initialization
  ARegistry.Register(6, Special6); // Poly Move Times 8
  ARegistry.Register(7, Special7); // Poly Door Swing
  ARegistry.Register(8, Special8); // Poly Door Slide
  ARegistry.Register(10, Special10); // Door Close
  ARegistry.Register(11, Special11); // Door Open
  ARegistry.Register(12, Special12); // Door Raise
  ARegistry.Register(13, Special13); // Door Locked_Raise
  ARegistry.Register(20, Special20); // Floor Lower by Value
  ARegistry.Register(21, Special21); // Floor Lower to Lowest
  ARegistry.Register(22, Special22); // Floor Lower to Nearest
  ARegistry.Register(23, Special23); // Floor Raise by Value
  ARegistry.Register(24, Special24); // Floor Raise to Highest
  ARegistry.Register(25, Special25); // Floor Raise to Nearest
  ARegistry.Register(26, Special26); // Stairs Build Down Normal
  ARegistry.Register(27, Special27); // Build Stairs Up Normal
  ARegistry.Register(28, Special28); // Floor Raise and Crush
  ARegistry.Register(29, Special29); // Build Pillar (no crushing)
  ARegistry.Register(30, Special30); // Open Pillar
  ARegistry.Register(31, Special31); // Stairs Build Down Sync
  ARegistry.Register(32, Special32); // Build Stairs Up Sync
  ARegistry.Register(35, Special35); // Raise Floor by Value Times 8
  ARegistry.Register(36, Special36); // Lower Floor by Value Times 8
  ARegistry.Register(40, Special40); // Ceiling Lower by Value
  ARegistry.Register(41, Special41); // Ceiling Raise by Value
  ARegistry.Register(42, Special42); // Ceiling Crush and Raise
  ARegistry.Register(43, Special43); // Ceiling Lower and Crush
  ARegistry.Register(44, Special44); // Ceiling Crush Stop
  ARegistry.Register(45, Special45); // Ceiling Crush Raise and Stay
  ARegistry.Register(46, Special46); // Floor Crush Stop
  ARegistry.Register(60, Special60); // Plat Perpetual Raise
  ARegistry.Register(61, Special61); // Plat Stop
  ARegistry.Register(62, Special62); // Plat Down-Wait-Up-Stay
  ARegistry.Register(63, Special63); // Plat Down-by-Value*8-Wait-Up-Stay
  ARegistry.Register(64, Special64); // Plat Up-Wait-Down-Stay
  ARegistry.Register(65, Special65); // Plat Up-by-Value*8-Wait-Down-Stay
  ARegistry.Register(66, Special66); // Floor Lower Instant * 8
  ARegistry.Register(67, Special67); // Floor Raise Instant * 8
  ARegistry.Register(68, Special68); // Floor Move to Value * 8
  ARegistry.Register(69, Special69); // Ceiling Move to Value * 8
  ARegistry.Register(70, Special70); // Teleport
  ARegistry.Register(71, Special71); // Teleport, no fog
  ARegistry.Register(72, Special72); // Thrust Mobj
  ARegistry.Register(73, Special73); // Damage Mobj
{$IFDEF STRIFE}
  ARegistry.Register(74, Special74); // Teleport_NewMap
{$ENDIF}
  ARegistry.Register(75, Special75); // Teleport_EndGame
  ARegistry.Register(80, Special80); // ACS_Execute
  ARegistry.Register(81, Special81); // ACS_Suspend
  ARegistry.Register(82, Special82); // ACS_Terminate
  ARegistry.Register(83, Special83); // ACS_LockedExecute
  ARegistry.Register(90, Special90); // Poly Rotate Left Override
  ARegistry.Register(91, Special91); // Poly Rotate Right Override
  ARegistry.Register(92, Special92); // Poly Move Override
  ARegistry.Register(93, Special93); // Poly Move Times 8 Override
  ARegistry.Register(94, Special94); // Build Pillar Crush
  ARegistry.Register(95, Special95); // Lower Floor and Ceiling
  ARegistry.Register(96, Special96); // Raise Floor and Ceiling
  ARegistry.Register(109, Special109); // Force Lightning
  ARegistry.Register(110, Special110); // Light Raise by Value
  ARegistry.Register(111, Special111); // Light Lower by Value
  ARegistry.Register(112, Special112); // Light Change to Value
  ARegistry.Register(113, Special113); // Light Fade
  ARegistry.Register(114, Special114); // Light Glow
  ARegistry.Register(115, Special115); // Light Flicker
  ARegistry.Register(116, Special116); // Light Strobe
  ARegistry.Register(120, Special120); // Quake Tremor
  ARegistry.Register(130, Special130); // Thing_Activate
  ARegistry.Register(131, Special131); // Thing_Deactivate
  ARegistry.Register(132, Special132); // Thing_Remove
  ARegistry.Register(133, Special133); // Thing_Destroy
  ARegistry.Register(134, Special134); // Thing_Projectile
  ARegistry.Register(135, Special135); // Thing_Spawn
  ARegistry.Register(136, Special136); // Thing_ProjectileGravity
  ARegistry.Register(137, Special137); // Thing_SpawnNoFog
  ARegistry.Register(138, Special138); // Floor_Waggle
  ARegistry.Register(140, Special140); // Sector_SoundChange

  // 129: UsePuzzleItem (TSpecRoutines.EVH_LineSearchForPuzzleItem) is not registered

  // Line specials only processed during level initialization
  // 100: Scroll_Texture_Left
  // 101: Scroll_Texture_Right
  // 102: Scroll_Texture_Up
  // 103: Scroll_Texture_Down
  // 121: Line_SetIdentification
end;

//==============================================================================
//
// P_ExecuteLineSpecial
//
//==============================================================================
class function TUdmfSpecRoutines.P_ExecuteLineSpecial(ASpecial: integer; AArgs: PByteArray; ALine: Pline_t;
  ASide: integer; AMo: Pmobj_t): boolean;
var
  LContext: TSpecialContext;
begin
  if not Assigned(TUdmfSpecLocalRoutines.lineSpecials) then
    I_Error('P_ExecuteLineSpecial(): the specials were not configured (P_ConfigureLineSpecials)');
  LContext.Special := ASpecial;
  LContext.Args := System.PByte(AArgs);
  LContext.Line := ALine;
  LContext.Side := ASide;
  LContext.Actor := AMo;
  result := TUdmfSpecLocalRoutines.lineSpecials.Execute(LContext);
end;

//==============================================================================
//
// P_ConfigureLineSpecials
//
//==============================================================================
class procedure TUdmfSpecRoutines.P_ConfigureLineSpecials(const ARegistry: ISpecialRegistry);
begin
  TUdmfSpecLocalRoutines.P_RegisterLineSpecials(ARegistry);
  TUdmfSpecLocalRoutines.lineSpecials := ARegistry;
end;

//==============================================================================
//
// P_ActivateLine
//
//==============================================================================
class function TUdmfSpecRoutines.P_ActivateLine(ALine: Pline_t; AMo: Pmobj_t; ASide: integer; AActivationType: integer): boolean;
var
  LDorepeat: boolean;
  LButtonSuccess: boolean;
  LArgs: array[0..4] of Byte;
begin
  if not TDelphiRoutines.IsIntegerInRange(ALine.special and 1023, UDMF_SPECIAL_START, UDMF_SPECIAL_FINISH) then
  begin
    result := false;
    exit;
  end;

  if ALine.activators and AActivationType = 0 then
  begin
    result := false;
    exit;
  end;

  if (not Assigned(AMo.player)) and (AMo.flags and MF_MISSILE = 0) then
  begin

    if ALine.activators and (ULAC_MCROSS or ULAC_MPUSH) = 0 then
    begin // currently, monsters can only activate the MCROSS & MPUSH activation types
       result := false;
       exit;
    end;

    if ALine.flags and ML_SECRET <> 0 then
    begin
      result := false;  // never open secret doors
      exit;
    end;

  end;

  LDorepeat := ALine.activators and ULAC_REPEAT <> 0;
  P_LineToArgs(ALine, @LArgs);
  LButtonSuccess := P_ExecuteLineSpecial(ALine.special, @LArgs, ALine, ASide, AMo);
  P_ArgsToLine(ALine, @LArgs);

  if not LDorepeat and LButtonSuccess then
  begin // clear the special on non-retriggerable lines - keep generalized specials
    ALine.special := ALine.special and not 1023;
  end;

  if ((ALine.activators and ULAC_USE <> 0) or (ALine.activators and ULAC_IMPACT <> 0)) and LButtonSuccess then
    TSwitchRoutines.P_ChangeSwitchTexture(ALine, LDorepeat);

  result := true;
end;

//==============================================================================
//
// P_LineToArgs
//
//==============================================================================
class procedure TUdmfSpecRoutines.P_LineToArgs(ALine: Pline_t; const AArgs: PByteArray);
begin
  AArgs[0] := ALine.arg1;
  AArgs[1] := ALine.arg2;
  AArgs[2] := ALine.arg3;
  AArgs[3] := ALine.arg4;
  AArgs[4] := ALine.arg5;
  ALine.special := ALine.special - UDMF_SPECIAL_START;
end;

//==============================================================================
//
// P_ArgsToLine
//
//==============================================================================
class procedure TUdmfSpecRoutines.P_ArgsToLine(ALine: Pline_t; const AArgs: PByteArray);
begin
  ALine.arg1 := AArgs[0];
  ALine.arg2 := AArgs[1];
  ALine.arg3 := AArgs[2];
  ALine.arg4 := AArgs[3];
  ALine.arg5 := AArgs[4];
  ALine.special := ALine.special + UDMF_SPECIAL_START;
end;

//==============================================================================
//
// P_ExecuteActorSpecial
// Note: args are Integers
//
//==============================================================================
class function TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial: integer; AArgs: PIntegerArray; AMo: Pmobj_t): boolean;
var
  LBargs: packed array[0..4] of Byte;
begin
  LBargs[0] := AArgs[0];
  LBargs[1] := AArgs[1];
  LBargs[2] := AArgs[2];
  LBargs[3] := AArgs[3];
  LBargs[4] := AArgs[4];
  result := P_ExecuteLineSpecial(ASpecial - UDMF_SPECIAL_START, @LBargs, nil, 0, AMo);
  AArgs[0] := LBargs[0];
  AArgs[1] := LBargs[1];
  AArgs[2] := LBargs[2];
  AArgs[3] := LBargs[3];
  AArgs[4] := LBargs[4];
end;

end.
