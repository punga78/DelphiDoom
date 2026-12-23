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
//  DESCRIPTION:
//   Switches, buttons. Two-state animation. Exits.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit DelphiDoom.Engine.World.SwitchRules;

{$I Doom32.inc}

interface

uses
  r_defs,
  p_mobj_h,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSwitchRoutines = class sealed
  public
    //==============================================================================
    //
    // P_InitSwitchList
    //
    //==============================================================================
    /// <summary>
    ///   Builds the list of switch texture pairs at game start from the Strife table and the SWITCHES lump, using the
    ///   registered or shareware episode.
    /// </summary>
    class procedure P_InitSwitchList; static;

    //==============================================================================
    //
    // P_ChangeSwitchTexture
    //
    //==============================================================================
    /// <summary>
    ///   Swaps the switch texture of a line (top, middle or bottom), plays the switch or glass break sound and starts
    ///   the button timer when the switch can be reused.
    /// </summary>
    class procedure P_ChangeSwitchTexture(ALine: Pline_t; AUseAgain: boolean); static;

    //==============================================================================
    //
    // P_UseSpecialLine
    //
    //==============================================================================
    /// <summary>
    ///   Runs the special of a line used by a thing; only the front side is usable except the sliding door special, and
    ///   generalized linedefs are checked unless in compatibility mode.
    /// </summary>
    class function P_UseSpecialLine(AThing: Pmobj_t; ALine: Pline_t; ASide: integer): boolean; static;
  end;


implementation

uses
  p_switch,
  d_delphi,
  deh_main,
  doomdata,
  d_main,
  d_player,
  m_fixed,
  m_rnd,
  DelphiDoom.MathCore.Types,
  tables,
  info_h,
  p_user,
  p_inter,
  p_local,
  p_dialog,
  p_setup,
  p_lights,
  p_plats,
  p_doors,
  p_ceilng,
  p_floor,
  p_genlin,
  p_telept,
  DelphiDoom.Engine.World.SilentTeleport,
  p_mobj,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  i_system,
  doomdef,
  g_game,
  s_sound,
  r_data,
  w_wad,
  z_zone,
// Data
  sounddata;

type
//
// P_SWITCH
//
  switchlist_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
    name1: string[8];
    name2: string[8];
    episode: smallint;
    sound: integer; // villsa [STRIFE]
  end;
  Pswitchlist_t = ^switchlist_t;
  switchlist_tArray = array[0..$FFFF] of switchlist_t;
  Pswitchlist_tArray = ^switchlist_tArray;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSwitchRulesData = class sealed
  public
    class var
      alphSwitchList: Pswitchlist_tArray;
      switchlist: PIntegerArray;
      numswitches: integer;
  end;

type
  wad_switchlist_t = packed record // stile-ok: S06 nome storico condiviso con il progetto originale
    name1: array[0..8] of AnsiChar;
    name2: array[0..8] of AnsiChar;
    episode: smallint;
    sound: integer;
  end;
  wad_switchlist_tArray = array[0..$FFFF] of wad_switchlist_t;
  Pwad_switchlist_tArray = ^wad_switchlist_tArray;

const
  NUMSWITCHLIST = 70;

  fixedalphSwitchList: array[0..NUMSWITCHLIST - 1] of switchlist_t = (
    (name1: 'GLASS01';  name2: 'GLASS02';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'GLASS03';  name2: 'GLASS04';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'GLASS05';  name2: 'GLASS06';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'GLASS07';  name2: 'GLASS08';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'GLASS17';  name2: 'GLASS18';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'GLASS19';  name2: 'GLASS20';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'SWKNOB01'; name2: 'SWKNOB02'; episode: 1; sound: Ord(sfx_swknob)),
    (name1: 'SWLITE01'; name2: 'SWLITE02'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'SWCHN01';  name2: 'SWCHN02';  episode: 1; sound: Ord(sfx_pulchn)),
    (name1: 'COMP01';   name2: 'COMP04B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'COMP05';   name2: 'COMP12B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'COMP09';   name2: 'COMP12B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'COMP12';   name2: 'COMP04B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'COMP13';   name2: 'COMP12B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'COMP17';   name2: 'COMP20B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'COMP21';   name2: 'COMP28B';  episode: 1; sound: Ord(sfx_bglass)),
    (name1: 'WALTEK09'; name2: 'WALTEKB1'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'WALTEK10'; name2: 'WALTEKB1'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'WALTEK15'; name2: 'WALTEKB1'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'SWFORC01'; name2: 'SWFORC02'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'SWEXIT01'; name2: 'SWEXIT02'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'DORSBK01'; name2: 'DORSBK02'; episode: 1; sound: Ord(sfx_swston)),
    (name1: 'SWSLD01';  name2: 'SWSLD02';  episode: 1; sound: Ord(sfx_None)),
    (name1: 'DORWS04';  name2: 'DORWS05';  episode: 1; sound: Ord(sfx_swbolt)),
    (name1: 'SWIRON01'; name2: 'SWIRON02'; episode: 1; sound: Ord(sfx_None)),
    (name1: 'GLASS09';  name2: 'GLASS10';  episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'GLASS11';  name2: 'GLASS12';  episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'GLASS13';  name2: 'GLASS14';  episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'GLASS15';  name2: 'GLASS16';  episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'SWFORC03'; name2: 'SWFORC04'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWCIT01';  name2: 'SWCIT02';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWTRMG01'; name2: 'SWTRMG04'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWMETL01'; name2: 'SWMETL02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWWOOD01'; name2: 'SWWOOD02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWTKBL01'; name2: 'SWTKBL02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'AZWAL21';  name2: 'AZWAL22';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWINDT01'; name2: 'SWINDT02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWRUST01'; name2: 'SWRUST02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWCHAP01'; name2: 'SWCHAP02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWALIN01'; name2: 'SWALIN02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWWALG01'; name2: 'SWWALG02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWWALG03'; name2: 'SWWALG04'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWTRAM01'; name2: 'SWTRAM02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWTRAM03'; name2: 'SWTRAM04'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWORC01';  name2: 'SWORC02';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWBRIK01'; name2: 'SWBRIK02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWIRON03'; name2: 'SWIRON04'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWIRON05'; name2: 'SWIRON06'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWIRON07'; name2: 'SWIRON08'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWCARD01'; name2: 'SWCARD02'; episode: 2; sound: Ord(sfx_keycrd)),
    (name1: 'SWSIGN01'; name2: 'SWSIGN02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWLEV01';  name2: 'SWLEV02';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWLEV03';  name2: 'SWLEV04';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWLEV05';  name2: 'SWLEV06';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWBRN01';  name2: 'SWBRN02';  episode: 2; sound: Ord(sfx_keycrd)),
    (name1: 'SWPIP01';  name2: 'SWPIP02';  episode: 2; sound: Ord(sfx_valve)),
    (name1: 'SWPALM01'; name2: 'SWPALM02'; episode: 2; sound: Ord(sfx_swscan)),
    (name1: 'SWKNOB03'; name2: 'SWKNOB04'; episode: 2; sound: Ord(sfx_swknob)),
    (name1: 'ALTSW01';  name2: 'ALTSW02';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'COMP25';   name2: 'COMP28B';  episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'COMP29';   name2: 'COMP20B';  episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'COMP33';   name2: 'COMP50';   episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'COMP42';   name2: 'COMP51';   episode: 2; sound: Ord(sfx_bglass)),
    (name1: 'GODSCRN1'; name2: 'GODSCRN2'; episode: 2; sound: Ord(sfx_difool)),
    (name1: 'ALIEN04';  name2: 'ALIEN05';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'CITADL04'; name2: 'CITADL05'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWITE03';  name2: 'SWITE04';  episode: 2; sound: Ord(sfx_None)),
    (name1: 'SWTELP01'; name2: 'SWTELP02'; episode: 2; sound: Ord(sfx_None)),
    (name1: 'BRNSCN01'; name2: 'BRNSCN05'; episode: 2; sound: Ord(sfx_firxpl)),
    (name1: '';         name2: '';         episode:-1; sound: Ord(sfx_None))
  );

//==============================================================================
//
// P_InitSwitchList
// Only called at game initialization.
//
//==============================================================================
class procedure TSwitchRoutines.P_InitSwitchList;
var
  LI: integer;
  LIndex: integer;
  LEpisode: integer;
  LLump: integer;
  LLen: integer;
  LWad_switchlist: Pwad_switchlist_tArray;
  LTex1, LTex2: integer;
begin

  if TMainRoutines.isregistered then
    LEpisode := 2
  else
    LEpisode := 1;

  // JVAL: Check for 'SWITCHES' lump (BOOM compatibility)
  LLump := TWadRoutines.W_CheckNumForName('SWITCHES');
  if LLump >= 0 then
  begin
    LWad_switchlist := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    LLen := TWadRoutines.W_LumpLength(LLump);
    LLen := LLen div SizeOf(wad_switchlist_t);
    TSwitchRulesData.alphSwitchList := TZoneRoutines.Z_Malloc((LLen + 1) * SizeOf(switchlist_t), PU_STATIC, nil);
    for LI := 0 to LLen - 1 do
    begin
      TSwitchRulesData.alphSwitchList[LI].name1 := LWad_switchlist[LI].name1;
      TSwitchRulesData.alphSwitchList[LI].name2 := LWad_switchlist[LI].name2;
      TSwitchRulesData.alphSwitchList[LI].episode := LWad_switchlist[LI].episode;
      TSwitchRulesData.alphSwitchList[LI].sound := LWad_switchlist[LI].sound;
    end;
    TZoneRoutines.Z_Free(LWad_switchlist);
    TSwitchRulesData.alphSwitchList[LLen].name1 := '';
    TSwitchRulesData.alphSwitchList[LLen].name2 := '';
    TSwitchRulesData.alphSwitchList[LLen].episode := -1;
    TSwitchRulesData.alphSwitchList[LLen].sound := Ord(sfx_None);
  end
  else
  begin
    LLen := NUMSWITCHLIST;
    TSwitchRulesData.alphSwitchList := TZoneRoutines.Z_Malloc(SizeOf(fixedalphSwitchList), PU_STATIC, nil);
    TDelphiRoutines.memcpy(TSwitchRulesData.alphSwitchList, @fixedalphSwitchList, SizeOf(fixedalphSwitchList));
  end;

  LIndex := 0;
  LI := 0;
  // JVAL: Removed size of switchlist limit
  TSwitchRulesData.switchlist := TZoneRoutines.Z_Malloc((LLen + 1) * 2 * SizeOf(integer), PU_STATIC, nil);
  while (TSwitchRulesData.alphSwitchList[LI].episode <> -1) and (TSwitchRulesData.alphSwitchList[LI].name1 <> '') and (TSwitchRulesData.alphSwitchList[LI].name2 <> '') do
  begin
    if TSwitchRulesData.alphSwitchList[LI].episode <= LEpisode then
    begin
      LTex1 := TRendererData.R_CheckTextureNumForName(string(TSwitchRulesData.alphSwitchList[LI].name1));
      if LTex1 < 0 then
        I_Warning('P_InitSwitchList(): Unknown texture "%s"'#13#10, [TSwitchRulesData.alphSwitchList[LI].name1]);
      LTex2 := TRendererData.R_CheckTextureNumForName(string(TSwitchRulesData.alphSwitchList[LI].name2));
      if LTex2 < 0 then
        I_Warning('P_InitSwitchList(): Unknown texture "%s"'#13#10, [TSwitchRulesData.alphSwitchList[LI].name2]);
      if (LTex1 >= 0) and (LTex2 >= 0) then
      begin
        TSwitchRulesData.switchlist[LIndex] := LTex1;
        inc(LIndex);
        TSwitchRulesData.switchlist[LIndex] := LTex2;
        inc(LIndex);
      end;
    end;
    inc(LI);
  end;
  TSwitchRulesData.numswitches := LIndex div 2;
  TSwitchRulesData.switchlist[LIndex] := -1;
  // JVAL: Resize to needed size
  TSwitchRulesData.switchlist := TZoneRoutines.Z_Realloc(TSwitchRulesData.switchlist, (LIndex + 1) * SizeOf(integer), PU_STATIC, nil);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSwitchLocalRoutines = class sealed
  public
    class procedure P_SpawnBrokenGlass(ALine: Pline_t); static;
    class procedure P_MoveWall(ALine: Pline_t; AThing: Pmobj_t); static;
  end;

//==============================================================================
//
// P_SpawnBrokenGlass
// villsa [STRIFE] new function
//
//==============================================================================
class procedure TSwitchLocalRoutines.P_SpawnBrokenGlass(ALine: Pline_t);
var
  LX1, LX2: fixed_t;
  LY1, LY2: fixed_t;
  LI: integer;
  LGlass: Pmobj_t;
  LAn: angle_t;
begin
  LX1 := (ALine.v2.x + ALine.v1.x) div 2;
  LY1 := (ALine.v2.y + ALine.v1.y) div 2;
  LX2 := ((ALine.frontsector.soundorg.x - LX1) div 5) + LX1;
  LY2 := ((ALine.frontsector.soundorg.y - LY1) div 5) + LY1;

  for LI := 0 to 6 do
  begin
    LGlass := TMobjBaseRoutines.P_SpawnMobj(LX2, LY2, ONFLOORZ, Ord(MT_JUNK));
    LGlass.z := LGlass.z + (24 * FRACUNIT);
    LGlass.flags := LGlass.flags or (MF_SHADOW or MF_MVIS);

    TMobjBaseRoutines.P_SetMobjState(LGlass, statenum_t(TEngineRandomRoutines.P_Random mod 3 + Ord(S_SHRD_03))); // 284

    LAn := (TEngineRandomRoutines.P_Random * 8192) div 256;

    LGlass.angle := LAn * ANGLETOFINEUNIT;
    LGlass.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], (TEngineRandomRoutines.P_Random and 3) * FRACUNIT);
    LGlass.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn],   (TEngineRandomRoutines.P_Random and 3) * FRACUNIT);
    LGlass.momz := (TEngineRandomRoutines.P_Random and 7) * FRACUNIT;
    LGlass.tics := LGlass.tics + (TEngineRandomRoutines.P_Random + 7) and 7;
  end;
end;

//==============================================================================
// P_ChangeSwitchTexture
//
// Function that changes wall texture.
// Tell it if switch is ok to use again (1=yes, it's a button).
//
//==============================================================================
class procedure TSwitchRoutines.P_ChangeSwitchTexture(ALine: Pline_t; AUseAgain: boolean);
var
  LTexTop: integer;
  LTexMid: integer;
  LTexBot: integer;
  LI: integer;
  LSound: integer;
  LSdnum: integer;
  LBreakglass: boolean; // villsa [STRIFE]
  LSl: Pswitchlist_t;   // villsa [STRIFE]
  LSn: integer;
begin
  LSdnum := ALine.sidenum[0];
  LTexTop := TSetupBaseRoutines.sides[LSdnum].toptexture;
  LTexMid := TSetupBaseRoutines.sides[LSdnum].midtexture;
  LTexBot := TSetupBaseRoutines.sides[LSdnum].bottomtexture;

  LSound := Ord(sfx_swtchn);

  // villsa [STRIFE] check for linetype 182 (break glass)
  if ALine.special = 182 then
  begin
    ALine.flags := ALine.flags and not ML_BLOCKING;
    LBreakglass := true;

    if AUseAgain then
    begin
      // haleyjd 09/21/10: Corrected (>> 16 == next field)
      LTexTop := 0;
      LTexBot := 0;
    end;

    if LTexMid <> 0 then // haleyjd 09/21/10: Corrected (>> 16 == next field)
      AUseAgain := false;

    LSound := Ord(sfx_bglass);
  end
  else
    LBreakglass := false;

  if not AUseAgain then
    ALine.special := 0;

  for LI := 0 to TSwitchRulesData.numswitches * 2 - 1 do
  begin
    LSl := @TSwitchRulesData.alphSwitchList[LI div 2]; // villsa [STRIFE]
    if TSwitchRulesData.switchlist[LI] = LTexTop then
    begin
      // villsa [STRIFE] set sound
      if LSl.sound <> 0 then
        LSound := LSl.sound;
      // haleyjd 20141026: [STRIFE]: Rogue fixed wrong sound origin
      TSoundRoutines.S_StartSound(@ALine.frontsector.soundorg, LSound);
      TSetupBaseRoutines.sides[ALine.sidenum[0]].toptexture := TSwitchRulesData.switchlist[LI xor 1];

      if AUseAgain then
        TButtonRoutines.P_StartButton(ALine, top, TSwitchRulesData.switchlist[LI], BUTTONTIME);

      if LBreakglass then
        TSwitchLocalRoutines.P_SpawnBrokenGlass(ALine);

      exit;
    end
    else
    begin
      if TSwitchRulesData.switchlist[LI] = LTexMid then
      begin
        // villsa [STRIFE] set sound
        if LSl.sound <> 0 then
          LSound := LSl.sound;
        // haleyjd 20141026: [STRIFE]: Rogue fixed wrong sound origin
        TSoundRoutines.S_StartSound(@ALine.frontsector.soundorg, LSound);
        TSetupBaseRoutines.sides[ALine.sidenum[0]].midtexture := TSwitchRulesData.switchlist[LI xor 1];

        // villsa [STRIFE] affect second side of line
        // BUG: will crash if 1S line is marked with TWOSIDED flag!
        if ALine.flags and ML_TWOSIDED <> 0 then
        begin
          LSn := ALine.sidenum[1];
          if LSn >= 0 then // JVAL: extra check
            TSetupBaseRoutines.sides[LSn].midtexture := TSwitchRulesData.switchlist[LI xor 1];
        end;

        if AUseAgain then
          TButtonRoutines.P_StartButton(ALine, middle, TSwitchRulesData.switchlist[LI], BUTTONTIME);

        // villsa [STRIFE]: Mines Transmitter hack
        if LSound = Ord(sfx_firxpl) then
        begin
          LBreakglass := true;

          // give quest flag 29 to player
          TGameSession.Players[0].questflags := TGameSession.Players[0].questflags or QF_QUEST29;

          // give stamina/accuracy items
          if not TGameSession.NetGame then
          begin
            TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_STAMINA);
            TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_NEW_ACCURACY);
          end;

        end;

        // villsa [STRIFE]
        if LBreakglass or (LSound = Ord(sfx_bglass)) then
          TSwitchLocalRoutines.P_SpawnBrokenGlass(ALine);

        exit;
      end
      else
      begin
        if TSwitchRulesData.switchlist[LI] = LTexBot then
        begin
          // villsa [STRIFE] set sound
          if LSl.sound <> 0 then
            LSound := LSl.sound;
          // haleyjd 20141026: [STRIFE]: Rogue fixed wrong sound origin
          TSoundRoutines.S_StartSound(@ALine.frontsector.soundorg, LSound);
          TSetupBaseRoutines.sides[ALine.sidenum[0]].bottomtexture := TSwitchRulesData.switchlist[LI xor 1];

          if AUseAgain then
            TButtonRoutines.P_StartButton(ALine, bottom, TSwitchRulesData.switchlist[LI], BUTTONTIME);

          if LBreakglass then
            TSwitchLocalRoutines.P_SpawnBrokenGlass(ALine);

          exit;
        end;
      end;
    end;
  end;
end;

//==============================================================================
//
// P_MoveWall
//
// villsa [STRIFE] New function.
// Dynamically move a solid line. Unused in Strife
//
//==============================================================================
class procedure TSwitchLocalRoutines.P_MoveWall(ALine: Pline_t; AThing: Pmobj_t);
var
  LV1, LV2: Pvertex_t;
  LX, LY: fixed_t;
begin
  LV1 := ALine.v1;
  LV2 := ALine.v2;
  TSoundRoutines.S_StartSound(AThing, Ord(sfx_stnmov));

  if ALine.dx <> 0 then
  begin
    if AThing.x >= LV1.x then
    begin
      LV1.y := LV1.y - (8 * FRACUNIT);
      LV2.y := LV2.y - (8 * FRACUNIT);
    end
    else
    begin
      LV1.y := LV1.y + (8 * FRACUNIT);
      LV2.y := LV2.y + (8 * FRACUNIT);
    end;
  end
  else
  begin
    if AThing.y >= LV1.y then
    begin
      LV1.x := LV1.x - (8 * FRACUNIT);
      LV2.x := LV2.x - (8 * FRACUNIT);
    end
    else
    begin
      LV1.x := LV1.x + (8 * FRACUNIT);
      LV2.x := LV2.x + (8 * FRACUNIT);
    end;
  end;

  if LV1.x >= LV2.x then
  begin
    ALine.bbox[BOX_LEFT] := LV2.x;
    LX := LV1.x;
  end
  else
  begin
    ALine.bbox[BOX_LEFT] := LV1.x;
    LX := LV2.x;
  end;

  ALine.bbox[BOX_RIGHT] := LX;

  if LV1.y >= LV2.y then
  begin
    ALine.bbox[BOX_BOTTOM] := LV2.y;
    LY := LV1.y;
  end
  else
  begin
    ALine.bbox[BOX_BOTTOM] := LV1.y;
    LY := LV2.y;
  end;

  ALine.bbox[BOX_TOP] := LY;
end;

//==============================================================================
//
// P_UseSpecialLine
// Called when a thing uses a special line.
// Only the front sides of lines are usable.
//
//==============================================================================
class function TSwitchRoutines.P_UseSpecialLine(AThing: Pmobj_t; ALine: Pline_t; ASide: integer): boolean;
var
  LLinefunc: linefunc_t;
  LOldcompatibility: boolean;
begin
  // Err...
  // Use the back sides of VERY SPECIAL lines...
  if ASide <> 0 then
  begin
    case ALine.special of
      148:
        // Sliding door open&close
        // UNUSED?
        ;
      else
      begin
        result := false;
        exit;
      end;
    end;
  end;

  LOldcompatibility := true;
  // generalized types not recognized if demo older than VERSION116
  if not TGameRoutines.G_NeedsCompatibilityMode then
  begin
    LOldcompatibility := false;

    // pointer to line function is nil by default, set non-null if
    // line special is push or switch generalized linedef type
    LLinefunc := nil;

    // check each range of generalized linedefs
    if word(ALine.special) >= CGENFLOORBASE then
    begin
      if not Assigned(AThing.player) then
        if (ALine.special and gen_FloorChange <> 0) or (ALine.special and gen_FloorModel = 0) then
        begin
          result := false; // FloorModel is 'Allow Monsters' if FloorChange is 0
          exit;
        end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then //jff 2/27/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenFloor;
    end
    else if word(ALine.special) >= CGENCEILINGBASE then
    begin
      if not Assigned(AThing.player) then
        if (ALine.special and CeilingChange <> 0) or (ALine.special and CeilingModel = 0) then
        begin
          result := false;   // CeilingModel is 'Allow Monsters' if CeilingChange is 0
          exit;
        end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then  //jff 2/27/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenCeiling;
    end
    else if word(ALine.special) >= CGENDOORBASE then
    begin
      if not Assigned(AThing.player) then
      begin
        if ALine.special and DoorMonster = 0 then
        begin
          result := false;   // monsters disallowed from this door
          exit;
        end;
        if ALine.flags and ML_SECRET <> 0 then // they can't open secret doors either
        begin
          result := false;
          exit;
        end;
      end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then  //jff 3/2/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenDoor;
    end
    else if word(ALine.special) >= CGENLOCKEDBASE then
    begin
      if not Assigned(AThing.player) then
      begin
        result := false;   // monsters disallowed from unlocking doors
        exit;
      end;
      if not TSpecRoutines.P_CanUnlockGenDoor(ALine, AThing.player) then
      begin
        result := false;
        exit;
      end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then  //jff 2/27/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenLockedDoor;
    end
    else if word(ALine.special) >= CGENLIFTBASE then
    begin
      if not Assigned(AThing.player) then
        if ALine.special and LiftMonster = 0 then
        begin
          result := false; // monsters disallowed
          exit;
        end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then  //jff 2/27/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenLift;
    end
    else if word(ALine.special) >= CGENSTAIRSBASE then
    begin
      if not Assigned(AThing.player) then
        if ALine.special and StairMonster = 0 then
        begin
          result := false; // monsters disallowed
          exit;
        end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then  //jff 2/27/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenStairs;
    end
    else if word(ALine.special) >= CGENCRUSHERBASE then
    begin
      if not Assigned(AThing.player) then
        if ALine.special and CrusherMonster = 0 then
        begin
          result := false; // monsters disallowed
          exit;
        end;
      if (ALine.tag = 0) and (ALine.special and 6 <> 6) then  //jff 2/27/98 all non-manual
      begin                                                 // generalized types require tag
        result := false;
        exit;
      end;
      LLinefunc := @TGenLineRoutines.EV_DoGenCrusher;
    end;

    if Assigned(LLinefunc) then
    begin

      case (ALine.special and TriggerType) shr TriggerTypeShift of
        Ord(PushOnce):
          begin
            if ASide = 0 then
              if LLinefunc(ALine) <> 0 then
                ALine.special := 0;
            result := true;
          end;

        Ord(PushMany):
          begin
            if ASide = 0 then
              LLinefunc(ALine);
            result := true;
          end;

        Ord(SwitchOnce):
          begin
            if LLinefunc(ALine) <> 0 then
              P_ChangeSwitchTexture(ALine, false);
            result := true;
          end;

        Ord(SwitchMany):
          begin
            if LLinefunc(ALine) <> 0 then
              P_ChangeSwitchTexture(ALine, true);
            result := true;
          end;

      else
        result := false;
      end;

      exit;
    end;

  end;

  // Switches that other things can activate.
  if not Assigned(AThing.player) then
  begin
    // never open secret doors
    if ALine.flags and ML_SECRET <> 0 then
    begin
      result := false;
      exit;
    end;

    case ALine.special of
       1:; // MANUAL DOOR RAISE
      31:; // haleyjd [STRIFE]
     144:; // haleyjd [STRIFE] Manual sliding door
      //jff 3/5/98 add ability to use teleporters for monsters
     195:; // switch teleporters
     174:;
     210:; // silent switch teleporters
     209:;
    else
      begin
        result := false;
        exit;
      end;
    end;
  end;

  // do something
  case ALine.special of
  // MANUALS
    1,             // Vertical Door
    26,            // DR ID Card
    27,            // DR Pass Card
    28,            // DR ID Badge
    31,            // Manual door open
    32,            // D1 ID Card
    33,            // D1 ID Badge
    34,            // D1 Pass Card
    117,           // Blazing door raise
    118,           // Blazing door open
    156,           // haleyjd [STRIFE] D1 Brass Key
    157,           // haleyjd [STRIFE] D1 Silver Key
    158,           // haleyjd [STRIFE] D1 Gold Key
    159,           // haleyjd [STRIFE] DR Gold Key
    160,           // haleyjd [STRIFE] DR Silver Key
    161,           // haleyjd [STRIFE] DR Brass Key
    165,           // villsa  [STRIFE] That doesn't seem to work
    166,           // haleyjd [STRIFE] DR Hand Print
    169,           // haleyjd [STRIFE] DR Base Key
    170,           // haleyjd [STRIFE] DR Gov's Key
    190,           // haleyjd [STRIFE] DR Order Key
    205,           // villsa  [STRIFE] Available in retail only
    213,           // haleyjd [STRIFE] DR Chalice
    217,           // haleyjd [STRIFE] DR Core Key
    221,           // haleyjd [STRIFE] DR Mauler Key
    224,           // haleyjd [STRIFE] DR Chapel Key
    225,           // haleyjd [STRIFE] DR Catacomb Key
    232:           // villsa  [STRIFE] DR Oracle Pass
      begin
        TDoorRoutines.EV_VerticalDoor(ALine, AThing);
      end;

    // haleyjd: For the sake of our sanity, I have reordered all the line
    // specials from this point down so that they are strictly in numeric
    // order, and not divided up in a semi-arbitrary fashion.

    7:
      begin
        // Build Stairs - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_BuildStairs(ALine, build8) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    9:
      begin
        // Change Donut - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoDonut(ALine) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    11:
      begin
        // Exit level - [STRIFE] Modified to take tag, etc.
        P_ChangeSwitchTexture(ALine, true);
        if TSpecHeaderState.levelTimer and (TSpecHeaderState.levelTimeCount <> 0) then
        else
          TGameRoutines.G_ExitLevel(ALine.tag);
      end;

    14:
      begin
        // Raise Floor 32 and change texture - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 32) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    15:
      begin
        // Raise Floor 24 and change texture
        if TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 24) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    18:
      begin
        // Raise Floor to next highest floor - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorToNearest) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    20:
      begin
        // Raise Plat next highest floor and change texture - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    21:
      begin
        // PlatDownWaitUpStay - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    23:
      begin
        // Lower Floor to Lowest - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    29:
      begin
        // Raise Door - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_normal) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    40:
      begin
        // villsa [STRIFE] Split Open Door
        if TDoorRoutines.EV_DoDoor(ALine, vld_splitOpen) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end; // haleyjd

    41:
      begin
        // Lower Ceiling to Floor - [STRIFE] Verified unmodified
        if TCeilingRoutines.EV_DoCeiling(ALine, lowerToFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    42:
      begin
        // Close Door - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_close) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    43:
      begin
        // Lower Ceiling to Floor - [STRIFE] Verified unmodified
        if TCeilingRoutines.EV_DoCeiling(ALine, lowerToFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    45:
      begin
        // Lower Floor to Surrounding floor height - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    49:
      begin
        // Ceiling Crush And Raise - [STRIFE] Verified unmodified
        if TCeilingRoutines.EV_DoCeiling(ALine, crushAndRaise) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    50:
      begin
        // Close Door - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_close) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    51:
      begin
        // [STRIFE] Modifed into S1 Start Finale (was Secret Exit)
        P_ChangeSwitchTexture(ALine, false);
        TGameRoutines.G_StartFinale();
      end;

    55:
      begin
        // Raise Floor Crush - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    60:
      begin
        // Lower Floor to Lowest - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    61:
      begin
        // Open Door - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_open) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    62:
      begin
        // PlatDownWaitUpStay - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 1) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    63:
      begin
        // Raise Door - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_normal) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    64:
      begin
        // Raise Floor to ceiling - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    65:
      begin
        // Raise Floor Crush - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    66:
      begin
        // Raise Floor 24 and change texture - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 24) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    67:
      begin
        // Raise Floor 32 and change texture - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 32) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    68:
      begin
        // Raise Plat to next highest floor and change texture - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    69:
      begin
        // Raise Floor to next highest floor - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorToNearest) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    70:
      begin
        // Turbo Lower Floor - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, turboLower) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    71:
      begin
        // Turbo Lower Floor - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, turboLower) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    101:
      begin
        // Raise Floor - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    102:
      begin
        // Lower Floor to Surrounding floor height - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    103:
      begin
        // Open Door - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_open) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    111:
      begin
        // Blazing Door Raise (faster than TURBO!) - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_blazeRaise) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    112:
      begin
        // Blazing Door Open (faster than TURBO!) - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_blazeOpen) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    113:
      begin
        // Blazing Door Close (faster than TURBO!) - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor (ALine, vld_blazeClose) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    114:
      begin
        // Blazing Door Raise (faster than TURBO!) - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_blazeRaise) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    115:
      begin
        // Blazing Door Open (faster than TURBO!) - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_blazeOpen) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    116:
      begin
        // Blazing Door Close (faster than TURBO!) - [STRIFE] Verified unmodified
        if TDoorRoutines.EV_DoDoor(ALine, vld_blazeClose) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    122:
      begin
        // Blazing PlatDownWaitUpStay - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, blazeDWUS, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    123:
      begin
        // Blazing PlatDownWaitUpStay - [STRIFE] Verified unmodified
        if TPlatRoutines.EV_DoPlat(ALine, blazeDWUS, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    127:
      begin
        // Build Stairs Turbo 16 - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_BuildStairs(ALine, turbo16) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    131:
      begin
        // Raise Floor Turbo - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorTurbo) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    132:
      begin
        // Raise Floor Turbo - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorTurbo) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    133, // [STRIFE] TODO - which key is it?
    135, // [STRIFE] TODO - which key is it?
    137: // [STRIFE] TODO - which key is it?
      begin
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_blazeOpen, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    99,  // [STRIFE] TODO: which key is it?
    134, // [STRIFE] TODO: which key is it?
    136: // [STRIFE] TODO: which key is it?
      begin
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_blazeOpen, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    138:
      begin
        // Light Turn On - [STRIFE] Verified unmodified
        TLightRoutines.EV_LightTurnOn(ALine, 255);
        P_ChangeSwitchTexture(ALine, true);
      end;

    139:
      begin
        // Light Turn Off - [STRIFE] Verified unmodified
        TLightRoutines.EV_LightTurnOn(ALine, 35);
        P_ChangeSwitchTexture(ALine, true);
      end;

    140:
      begin
        // Raise Floor 512 - [STRIFE] Verified unmodified
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloor512) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    144:
      begin
        // villsa [STRIFE] manual sliding door
        TDoorRoutines.EV_SlidingDoor(ALine, AThing);
      end;

    146:
      begin
        // haleyjd 09/24/10: [STRIFE] S1 Build Stairs Down 16 (new type)
        if TFloorRoutines.EV_BuildStairs(ALine, buildDown16) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    147:
      begin
        // haleyjd 09/24/10: [STRIFE] S1 Clear Force Fields
        if TDoorRoutines.EV_ClearForceFields(ALine) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    148:
      begin
        // haleyjd 09/16/10: [STRIFE] using forcefields hurts
        TInteractionRoutines.P_DamageMobj(AThing, nil, nil, 16);
        TPlayerThinkRoutines.P_Thrust(AThing.player, AThing.angle + ANG180, 125 * FRACUNIT div 16);
      end;

    151, // villsa [STRIFE] BlzOpenDoor Gold key
    152, // [STRIFE] TODO: which key is it?
    153: // [STRIFE] TODO: which key is it?
      begin
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_blazeOpen, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    154:
      begin
        // villsa [STRIFE] plat lower wait rise if have gold key
        if Pplayer_t(AThing.player).cards[Ord(key_GoldKey)] then
        begin
          if TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0) <> 0 then
            P_ChangeSwitchTexture(ALine, true);
        end
        else
        begin
          Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('You need a gold key');
          TSoundRoutines.S_StartSound(AThing, Ord(sfx_oof));
        end;
      end;

    155:
      begin
        // villsa [STRIFE] raise plat wait lower
        if TPlatRoutines.EV_DoPlat(ALine, upWaitDownStay, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    162, // [STRIFE] TODO: which key is it?
    163, // [STRIFE] TODO: which key is it?
    164, // villsa [STRIFE] BlzOpenDoor Gold key
    167: // [STRIFE] TODO: which key is it?
      begin
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_blazeOpen, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    168: // [STRIFE] TODO: which key is it?
      begin
        // haleyjd 09/25/10: [STRIFE] SR Blaze Open Door ???? Key
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_blazeOpen, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    171: // [STRIFE] TODO: which key is it?
      begin
        // haleyjd 09/25/10: [STRIFE] S1 Open Door ???? Key
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_open, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    172, // [STRIFE] TODO: which key is it?
    173, // [STRIFE] TODO: which key is it?
    176, // [STRIFE] TODO: which key is it?
    191, // [STRIFE] TODO: which key is it?
    192, // [STRIFE] TODO: which key is it?
    223: // [STRIFE] TODO: which key is it?
      begin
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_normal, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    177:
      begin
        // villsa [STRIFE] plat lower wait rise if have power3 key
        if Pplayer_t(AThing.player).cards[Ord(key_Power3Key)] then
        begin
            if TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0) <> 0 then
              P_ChangeSwitchTexture(ALine, false);
        end
        else
        begin
          Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('You don''t have the key');
          TSoundRoutines.S_StartSound(AThing, Ord(sfx_oof));
        end;
      end;

    181:
      begin
        // haleyjd 09/25/10: [STRIFE] S1 Floor Raise 512 & Change
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloor512AndChange) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    189: // [STRIFE] TODO: which key is it???
      begin
        // haleyjd 09/25/10: [STRIFE] S1 Split Open Door ???? Key
        if TDoorRoutines.EV_DoLockedDoor(ALine, vld_splitOpen, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    194:
      begin
        // villsa [STRIFE] S1 Free Prisoners
        if TDoorRoutines.EV_DoDoor(ALine, vld_open) <> 0 then
        begin
          P_ChangeSwitchTexture(ALine, false);
          TStrifeMonsterActions.P_FreePrisoners;
        end;
      end;

    199:
      begin
        // haleyjd 09/25/10: [STRIFE] S1 Destroy Converter
        if TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush) <> 0 then
        begin
          P_ChangeSwitchTexture(ALine, false);
          TStrifeMonsterActions.P_DestroyConverter;
        end;
      end;

    207:
      begin
        // villsa [STRIFE] SR Remote Sliding Door
        if TDoorRoutines.EV_RemoteSlidingDoor(ALine, AThing) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end; // haleyjd

    209:
      begin
        // haleyjd 09/24/10: [STRIFE] S1 Build Stairs Down 16 if Have Chalice
        if not TDialogRoutines.P_PlayerHasItem(AThing.player, MT_INV_CHALICE) <> 0 then
        begin
            Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('You need the chalice!');
            TSoundRoutines.S_StartSound(AThing, Ord(sfx_oof));
        end
        else if TFloorRoutines.EV_BuildStairs(ALine, buildDown16) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    211:
      begin
        // villsa [STRIFE] S1 Play VOC## sound
        if @TGameSession.Players[TGameSession.ConsolePlayer] = AThing.player then
          if Pplayer_t(AThing.player).powers[Ord(pw_communicator)] <> 0 then
          begin
            TSoundRoutines.S_StartVoice('VOC' + TDelphiRoutines.itoa(ALine.tag));
            ALine.special := 0;
          end;
      end;

    214:
      begin
        // villsa [STRIFE] S1 slow lift lower wait up stay
        if TPlatRoutines.EV_DoPlat(ALine, slowDWUS, 1) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    219:
      begin
        // haleyjd 09/25/10: S1 Lower Floor Blue Crystal
        if not Pplayer_t(AThing.player).cards[Ord(key_BlueCrystalKey)] then
        begin
          Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('You need the Blue Crystal');
          TSoundRoutines.S_StartSound(AThing, Ord(sfx_oof));
        end
        else if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    220:
      begin
        // haleyjd 09/25/10: S1 Lower Floor Red Crystal
        if not Pplayer_t(AThing.player).cards[Ord(key_RedCrystalKey)] then
        begin
          Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('You need the Red Crystal');
          TSoundRoutines.S_StartSound(AThing, Ord(sfx_oof));
        end
        else if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    226:
      begin
        // villsa [STRIFE] S1 Complete Training Area
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
        begin
          TDialogRoutines.P_GiveItemToPlayer(AThing.player, Ord(SPR_TOKN), MT_TOKEN_STAMINA);
          TDialogRoutines.P_GiveItemToPlayer(AThing.player, Ord(SPR_TOKN), MT_TOKEN_NEW_ACCURACY);
          P_ChangeSwitchTexture(ALine, false);
          Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('Congratulations! You have completed the training area.');
        end;
      end;

    229:
      begin
        // villsa [STRIFE] SR Sigil Sliding Door
        if Pplayer_t(AThing.player).sigiltype = 4 then
        begin
          if TDoorRoutines.EV_RemoteSlidingDoor(ALine, AThing) <> 0 then
            P_ChangeSwitchTexture(ALine, true);
        end;
      end; // haleyjd

    233:
      begin
        // villsa [STRIFE] objective given after revealing the computer
        if TDoorRoutines.EV_DoDoor(ALine, vld_splitOpen) = 0 then
        begin
          result := true;
          exit;
        end;

        P_ChangeSwitchTexture(ALine, true);
        TDialogRoutines.P_GiveVoiceObjective('VOC70', 'LOG70', 0);

        // haleyjd: Strife used sprintf here, not a direct set.
        Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('Incoming Message from BlackBird...');

      end;

    234:
      begin
        // haleyjd 09/24/10: [STRIFE] SR Raise Door if Quest 3
        if Pplayer_t(AThing.player).questflags and QF_QUEST3 = 0 then // QUEST3 == Irale
        begin
          // BUG: doesn't make sfx_oof sound like all other message-
          // giving door types. I highly doubt this was intentional.
          Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('That doesn''t seem to work!');
          TSoundRoutines.S_StartSound(AThing, Ord(sfx_oof));  // JVAL: added sound
        end
        else if TDoorRoutines.EV_DoDoor(ALine, vld_normal) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    235:
      begin
        // haleyjd 09/25/10: [STRIFE] S1 Split Open Door if Have Sigil 4
        if Pplayer_t(AThing.player).sigiltype = 4 then
          if TDoorRoutines.EV_DoDoor(ALine, vld_splitOpen) <> 0 then
            P_ChangeSwitchTexture(ALine, false);
      end;

    666:
      begin
        // villsa [STRIFE] SR Move Wall
        TSwitchLocalRoutines.P_MoveWall(ALine, AThing);
      end;
  else
    begin
      if not LOldcompatibility then
        case ALine.special of
          //jff 1/29/98 added linedef types to fill all functions out so that
          // all possess SR, S1, WR, W1 types

          158:
            begin
              // Raise Floor to shortest lower texture
              // 158 S1  EV_DoFloor(raiseToTexture), CSW(0)
              if TFloorRoutines.EV_DoFloor(ALine, raiseToTexture) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          159:
            begin
              // Raise Floor to shortest lower texture
              // 159 S1  EV_DoFloor(lowerAndChange)
              if TFloorRoutines.EV_DoFloor(ALine, lowerAndChange) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          160:
            begin
              // Raise Floor 24 and change
              // 160 S1  EV_DoFloor(raiseFloor24AndChange)
              if TFloorRoutines.EV_DoFloor(ALine, raiseFloor24AndChange) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          161:
            begin
              // Raise Floor 24
              // 161 S1  EV_DoFloor(raiseFloor24)
              if TFloorRoutines.EV_DoFloor(ALine, raiseFloor64) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          162:
            begin
              // Moving floor min n to max n
              // 162 S1  EV_DoPlat(perpetualRaise,0)
              if TPlatRoutines.EV_DoPlat(ALine, perpetualRaise, 0) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          163:
            begin
              // Stop Moving floor
              // 163 S1  EV_DoPlat(perpetualRaise,0)
              TPlatRoutines.EV_StopPlat(ALine);
              P_ChangeSwitchTexture(ALine, false);
            end;

          164:
            begin
              // Start fast crusher
              // 164 S1  EV_DoCeiling(fastCrushAndRaise)
              if TCeilingRoutines.EV_DoCeiling(ALine, fastCrushAndRaise) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          165:
            begin
              // Start slow silent crusher
              // 165 S1  EV_DoCeiling(silentCrushAndRaise)
              if TCeilingRoutines.EV_DoCeiling(ALine, silentCrushAndRaise) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          166:
            begin
              // Raise ceiling, Lower floor
              // 166 S1 EV_DoCeiling(raiseToHighest), EV_DoFloor(lowerFloortoLowest)
              if (TCeilingRoutines.EV_DoCeiling(ALine, raiseToHighest) <> 0) or
                 (TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest) <> 0) then
                P_ChangeSwitchTexture(ALine, false);
            end;

          167:
            begin
              // Lower floor and Crush
              // 167 S1 EV_DoCeiling(lowerAndCrush)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          168:
            begin
              // Stop crusher
              // 168 S1 EV_CeilingCrushStop
              if TCeilingRoutines.EV_CeilingCrushStop(ALine) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          169:
            begin
              // Lights to brightest neighbor sector
              // 169 S1  EV_LightTurnOn(0)
              TLightRoutines.EV_LightTurnOn(ALine, 0);
              P_ChangeSwitchTexture(ALine, false);
            end;

          170:
            begin
              // Lights to near dark
              // 170 S1  EV_LightTurnOn(35)
              TLightRoutines.EV_LightTurnOn(ALine, 35);
              P_ChangeSwitchTexture(ALine, false);
            end;

          171:
            begin
              // Lights on full
              // 171 S1  EV_LightTurnOn(255)
              TLightRoutines.EV_LightTurnOn(ALine, 255);
              P_ChangeSwitchTexture(ALine, false);
            end;

          172:
            begin
              // Start Lights Strobing
              // 172 S1  EV_StartLightStrobing
              TLightRoutines.EV_StartLightStrobing(ALine);
              P_ChangeSwitchTexture(ALine, false);
            end;

          173:
            begin
              // Lights to Dimmest Near
              // 173 S1  EV_TurnTagLightsOff
              TLightRoutines.EV_TurnTagLightsOff(ALine);
              P_ChangeSwitchTexture(ALine, false);
            end;

          174:
            begin
              // Teleport
              // 174 S1  EV_Teleport(side,thing)
              if TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, 0) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          175:
            begin
              // Close Door, Open in 30 secs
              // 175 S1  EV_DoDoor(close30ThenOpen)
              if TDoorRoutines.EV_DoDoor(ALine, vld_close30ThenOpen) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          189:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture Change Only (Trigger)
              // 189 S1 Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(ALine, trigChangeOnly) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          203:
            begin
              // Lower ceiling to lowest surrounding ceiling
              // 203 S1 EV_DoCeiling(lowerToLowest)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerToLowest) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          204:
            begin
              // Lower ceiling to highest surrounding floor
              // 204 S1 EV_DoCeiling(lowerToMaxFloor)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerToMaxFloor) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          209:
            begin
              // killough 1/31/98: silent teleporter
              //jff 209 S1 SilentTeleport
              if TSilentTeleportRoutines.EV_SilentTeleport(ALine, ASide, AThing) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          241:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture Change Only (Numeric)
              // 241 S1 Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(ALine, numChangeOnly) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          221:
            begin
              // Lower floor to next lowest floor
              // 221 S1 Lower Floor To Nearest Floor
              if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToNearest) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          229:
            begin
              // Raise elevator next floor
              // 229 S1 Raise Elevator next floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateUp) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          233:
            begin
              // Lower elevator next floor
              // 233 S1 Lower Elevator next floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateDown) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          237:
            begin
              // Elevator to current floor
              // 237 S1 Elevator to current floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateCurrent) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          // jff 1/29/98 end of added S1 linedef types

          //jff 1/29/98 added linedef types to fill all functions out so that
          // all possess SR, S1, WR, W1 types

          78:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture Change Only (Numeric)
              // 78 SR Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(ALine, numChangeOnly) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          176:
            begin
              // Raise Floor to shortest lower texture
              // 176 SR  EV_DoFloor(raiseToTexture), CSW(1)
              if TFloorRoutines.EV_DoFloor(ALine, raiseToTexture) <> 0 then
                P_ChangeSwitchTexture(ALine, false);
            end;

          177:
            begin
              // Raise Floor to shortest lower texture
              // 177 SR  EV_DoFloor(lowerAndChange)
              if TFloorRoutines.EV_DoFloor(ALine, lowerAndChange) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          178:
            begin
              // Raise Floor 512
              // 178 SR  EV_DoFloor(raiseFloor512)
              if TFloorRoutines.EV_DoFloor(ALine, raiseFloor512) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          179:
            begin
              // Raise Floor 24 and change
              // 179 SR  EV_DoFloor(raiseFloor24AndChange)
              if TFloorRoutines.EV_DoFloor(ALine, raiseFloor24AndChange) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          180:
            begin
              // Raise Floor 24
              // 180 SR  EV_DoFloor(raiseFloor24)
              if TFloorRoutines.EV_DoFloor(ALine, raiseFloor24) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          181:
            begin
              // Moving floor min n to max n
              // 181 SR  EV_DoPlat(perpetualRaise,0)

              TPlatRoutines.EV_DoPlat(ALine, perpetualRaise, 0);
              P_ChangeSwitchTexture(ALine, true);
            end;

          182:
            begin
              // Stop Moving floor
              // 182 SR  EV_DoPlat(perpetualRaise,0)
              TPlatRoutines.EV_StopPlat(ALine);
              P_ChangeSwitchTexture(ALine, true);
            end;

          183:
            begin
              // Start fast crusher
              // 183 SR  EV_DoCeiling(fastCrushAndRaise)
              if TCeilingRoutines.EV_DoCeiling(ALine, fastCrushAndRaise) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          184:
            begin
              // Start slow crusher
              // 184 SR  EV_DoCeiling(crushAndRaise)
              if TCeilingRoutines.EV_DoCeiling(ALine, crushAndRaise) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          185:
            begin
              // Start slow silent crusher
              // 185 SR  EV_DoCeiling(silentCrushAndRaise)
              if TCeilingRoutines.EV_DoCeiling(ALine, silentCrushAndRaise) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          186:
            begin
              // Raise ceiling, Lower floor
              // 186 SR EV_DoCeiling(raiseToHighest), EV_DoFloor(lowerFloortoLowest)
              if (TCeilingRoutines.EV_DoCeiling(ALine, raiseToHighest) <> 0) or
                 (TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest) <> 0) then
                P_ChangeSwitchTexture(ALine, true);
            end;

          187:
            begin
              // Lower floor and Crush
              // 187 SR EV_DoCeiling(lowerAndCrush)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          188:
            begin
              // Stop crusher
              // 188 SR EV_CeilingCrushStop
              if TCeilingRoutines.EV_CeilingCrushStop(ALine) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          190:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture Change Only (Trigger)
              // 190 SR Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(ALine, trigChangeOnly) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          191:
            begin
              // Lower Pillar, Raise Donut
              // 191 SR  EV_DoDonut
              if TFloorRoutines.EV_DoDonut(ALine) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          192:
            begin
              // Lights to brightest neighbor sector
              // 192 SR  EV_LightTurnOn(0)
              TLightRoutines.EV_LightTurnOn(ALine, 0);
              P_ChangeSwitchTexture(ALine, true);
            end;

          193:
            begin
              // Start Lights Strobing
              // 193 SR  EV_StartLightStrobing
              TLightRoutines.EV_StartLightStrobing(ALine);
              P_ChangeSwitchTexture(ALine, true);
            end;

          194:
            begin
              // Lights to Dimmest Near
              // 194 SR  EV_TurnTagLightsOff
              TLightRoutines.EV_TurnTagLightsOff(ALine);
              P_ChangeSwitchTexture(ALine, true);
            end;

          195:
            begin
              // Teleport
              // 195 SR  EV_Teleport(side,thing)
              if TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, 0) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          196:
            begin
              // Close Door, Open in 30 secs
              // 196 SR  EV_DoDoor(close30ThenOpen)
              if TDoorRoutines.EV_DoDoor(ALine, vld_close30ThenOpen) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          205:
            begin
              // Lower ceiling to lowest surrounding ceiling
              // 205 SR EV_DoCeiling(lowerToLowest)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerToLowest) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          206:
            begin
              // Lower ceiling to highest surrounding floor
              // 206 SR EV_DoCeiling(lowerToMaxFloor)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerToMaxFloor) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          210:
            begin
              // killough 1/31/98: silent teleporter
              //jff 210 SR SilentTeleport
              if TSilentTeleportRoutines.EV_SilentTeleport(ALine, ASide, AThing) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          211:
            begin
              //jff 3/14/98 create instant toggle floor type
              // Toggle Floor Between C and F Instantly
              // 211 SR Toggle Floor Instant
              if TPlatRoutines.EV_DoPlat(ALine, toggleUpDn, 0) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          222:
            begin
              // Lower floor to next lowest floor
              // 222 SR Lower Floor To Nearest Floor
              if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToNearest) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          230:
            begin
              // Raise elevator next floor
              // 230 SR Raise Elevator next floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateUp) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          234:
            begin
              // Lower elevator next floor
              // 234 SR Lower Elevator next floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateDown) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          238:
            begin
              // Elevator to current floor
              // 238 SR Elevator to current floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateCurrent) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          258:
            begin
              // Build stairs, step 8
              // 258 SR EV_BuildStairs(build8)
              if TFloorRoutines.EV_BuildStairs(ALine, build8) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          259:
            begin
              // Build stairs, step 16
              // 259 SR EV_BuildStairs(turbo16)
              if TFloorRoutines.EV_BuildStairs(ALine, turbo16) <> 0 then
                P_ChangeSwitchTexture(ALine, true);
            end;

          // 1/29/98 jff end of added SR linedef types

        end;

    end;
  end;

  result := true;
end;

end.
