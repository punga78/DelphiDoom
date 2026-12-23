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
// DESCRIPTION:
//  Switches, buttons. Two-state animation. Exits.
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
    ///   Builds the list of switch texture pairs usable in the current episode from the switch table until the end
    ///   marker.
    /// </summary>
    class procedure P_InitSwitchList; static;

    //==============================================================================
    //
    // P_ChangeSwitchTexture
    //
    //==============================================================================
    /// <summary>
    ///   Swaps the switch texture of the line to its on or off partner, clearing the line special unless it can be used
    ///   again, and starts the sound.
    /// </summary>
    class procedure P_ChangeSwitchTexture(ALine: Pline_t; AUseAgain: boolean); static;

    //==============================================================================
    //
    // P_UseSpecialLine
    //
    //==============================================================================
    /// <summary>
    ///   Handles the use of a line special by a thing: checks secret lines and monster rules, then activates doors,
    ///   floors, lifts, ceilings or exits.
    /// </summary>
    class function P_UseSpecialLine(AThing: Pmobj_t; ALine: Pline_t; ASide: integer; const ABossaction: boolean = false): boolean; static;
  end;


implementation

uses
  p_switch,
  doomdata,
  m_fixed,
  p_setup,
  p_plats,
  p_doors,
  p_ceilng,
  p_floor,
  i_system,
  g_game,
  s_sound,
  r_data,
// Data
  sounddata;

type
//
// P_SWITCH
//
  switchlist_t = record
    name1: string[8];
    name2: string[8];
    episode: smallint;
  end;
  Pswitchlist_t = ^switchlist_t;

const
  NUMSWITCHLIST = 3;

  alphSwitchList: array[0..NUMSWITCHLIST - 1] of switchlist_t = (
    // Heretic switches
    (name1: 'SW1OFF';   name2: 'SW1ON';    episode: 0),
    (name1: 'SW2OFF';   name2: 'SW2ON';    episode: 0),

    (name1: '';         name2: '';         episode: -1)
  );

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSwitchRulesData = class sealed
  public
    class var
      switchlist: array[0..2 * MAXSWITCHES - 1] of integer;
      numswitches: integer;
  end;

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
begin

  LIndex := 0;
  for LI := 0 to MAXSWITCHES - 1 do
  begin
    if alphSwitchList[LI].episode = -1 then
    begin
      TSwitchRulesData.numswitches := LIndex div 2;
      TSwitchRulesData.switchlist[LIndex] := -1;
      break;
    end;

    if alphSwitchList[LI].episode = 0 then
    begin
      TSwitchRulesData.switchlist[LIndex] := TRendererData.R_TextureNumForName(string(alphSwitchList[LI].name1));
      inc(LIndex);
      TSwitchRulesData.switchlist[LIndex] := TRendererData.R_TextureNumForName(string(alphSwitchList[LI].name2));
      inc(LIndex);
    end;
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
begin
  if not AUseAgain then
    ALine.special := 0;

  LSdnum := ALine.sidenum[0];
  LTexTop := TSetupBaseRoutines.sides[LSdnum].toptexture;
  LTexMid := TSetupBaseRoutines.sides[LSdnum].midtexture;
  LTexBot := TSetupBaseRoutines.sides[LSdnum].bottomtexture;

  LSound := Ord(sfx_switch);

  for LI := 0 to TSwitchRulesData.numswitches * 2 - 1 do
  begin
    if TSwitchRulesData.switchlist[LI] = LTexTop then
    begin
      TSoundRoutines.S_StartSound(TButtonRoutines.buttonlist[0].soundorg, LSound);
      TSetupBaseRoutines.sides[ALine.sidenum[0]].toptexture := TSwitchRulesData.switchlist[LI xor 1];

      if AUseAgain then
        TButtonRoutines.P_StartButton(ALine, top, TSwitchRulesData.switchlist[LI], BUTTONTIME);

      exit;
    end
    else
    begin
      if TSwitchRulesData.switchlist[LI] = LTexMid then
      begin
        TSoundRoutines.S_StartSound(TButtonRoutines.buttonlist[0].soundorg, LSound);
        TSetupBaseRoutines.sides[ALine.sidenum[0]].midtexture := TSwitchRulesData.switchlist[LI xor 1];

        if AUseAgain then
          TButtonRoutines.P_StartButton(ALine, middle, TSwitchRulesData.switchlist[LI], BUTTONTIME);

        exit;
      end
      else
      begin
        if TSwitchRulesData.switchlist[LI] = LTexBot then
        begin
          TSoundRoutines.S_StartSound(TButtonRoutines.buttonlist[0].soundorg, LSound);
          TSetupBaseRoutines.sides[ALine.sidenum[0]].bottomtexture := TSwitchRulesData.switchlist[LI xor 1];

          if AUseAgain then
            TButtonRoutines.P_StartButton(ALine, bottom, TSwitchRulesData.switchlist[LI], BUTTONTIME);

          exit;
        end;
      end;
    end;
  end;
end;

//==============================================================================
//
// P_UseSpecialLine
// Called when a thing uses a special line.
// Only the front sides of lines are usable.
//
//==============================================================================
class function TSwitchRoutines.P_UseSpecialLine(AThing: Pmobj_t; ALine: Pline_t; ASide: integer; const ABossaction: boolean = false): boolean;
begin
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
      32:; // MANUAL BLUE
      33:; // MANUAL RED
      34:; // MANUAL YELLOW
    else
      begin
        result := false;
        exit;
      end;
    end;
  end;

  if ABossaction then
    case ALine.special of
    // MANUALS
       1, // Vertical Door
      26, // Blue Door/Locked
      27, // Yellow Door /Locked
      28, // Red Door /Locked

      31, // Manual door open
      32, // Blue locked door open
      33, // Red locked door open
      34: // Yellow locked door open
        begin
          result := false;
          exit;
        end;
    end;

  // do something
  case ALine.special of
  // MANUALS
     1, // Vertical Door
    26, // Blue Door/Locked
    27, // Yellow Door /Locked
    28, // Red Door /Locked

    31, // Manual door open
    32, // Blue locked door open
    33, // Red locked door open
    34: // Yellow locked door open

      TDoorRoutines.EV_VerticalDoor(ALine, AThing);

  //UNUSED - Door Slide Open&Close
  // case 124:
  // EV_SlidingDoor (line, thing);
  // break;

  // SWITCHES
     7:
      begin
        // Build Stairs
        if TFloorRoutines.EV_BuildStairs(ALine, 8 * FRACUNIT) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;
   107:
      begin
        // Build Stairs
        if TFloorRoutines.EV_BuildStairs(ALine, 16 * FRACUNIT) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;
     9:
      begin
        // Change Donut
        if TSpecRoutines.EV_DoDonut(ALine) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;
    11:
      begin
        // Exit level
        P_ChangeSwitchTexture(ALine, false);
        TGameRoutines.G_ExitLevel;
      end;

    14:
      begin
        // Raise Floor 32 and change texture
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
        // Raise Floor to next highest floor
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorToNearest) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    20:
      begin
        // Raise Plat next highest floor and change texture
        if TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    21:
      begin
        // PlatDownWaitUpStay
        if TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    23:
      begin
        // Lower Floor to Lowest
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    29:
      begin
        // Raise Door
        if TDoorRoutines.EV_DoDoor(ALine, normal) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    41:
      begin
        // Lower Ceiling to Floor
        if TCeilingRoutines.EV_DoCeiling(ALine, lowerToFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    71:
      begin
        // Turbo Lower Floor
        if TFloorRoutines.EV_DoFloor(ALine, turboLower) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    49:
      begin
        // Ceiling Crush And Raise
        if TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    50:
      begin
        // Close Door
        if TDoorRoutines.EV_DoDoor(ALine, close) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

    51:
      begin
        // Secret EXIT
        P_ChangeSwitchTexture(ALine, false);
        TGameRoutines.G_SecretExitLevel;
      end;

    55:
      begin
        // Raise Floor Crush
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

   101:
      begin
        // Raise Floor
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

   102:
      begin
        // Lower Floor to Surrounding floor height
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

   103:
      begin
        // Open Door
        if TDoorRoutines.EV_DoDoor(ALine, open) <> 0 then
          P_ChangeSwitchTexture(ALine, false);
      end;

  // BUTTONS
    42:
      begin
        // Close Door
        if TDoorRoutines.EV_DoDoor(ALine, close) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    43:
      begin
        // Lower Ceiling to Floor
        if TCeilingRoutines.EV_DoCeiling(ALine, lowerToFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    45:
      begin
        // Lower Floor to Surrounding floor height
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    60:
      begin
        // Lower Floor to Lowest
        if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    61:
      begin
        // Open Door
        if TDoorRoutines.EV_DoDoor(ALine, open) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    62:
      begin
        // PlatDownWaitUpStay
        if TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 1) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    63:
      begin
        // Raise Door
        if TDoorRoutines.EV_DoDoor(ALine, normal) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    64:
      begin
        // Raise Floor to ceiling
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloor) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    66:
      begin
        // Raise Floor 24 and change texture
        if TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 24) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    67:
      begin
        // Raise Floor 32 and change texture
        if TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 32) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    65:
      begin
        // Raise Floor Crush
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    68:
      begin
        // Raise Plat to next highest floor and change texture
        if TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    69:
      begin
        // Raise Floor to next highest floor
        if TFloorRoutines.EV_DoFloor(ALine, raiseFloorToNearest) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

    70:
      begin
        // Turbo Lower Floor
        if TFloorRoutines.EV_DoFloor(ALine, turboLower) <> 0 then
          P_ChangeSwitchTexture(ALine, true);
      end;

  end;
  result := true;
end;

end.
