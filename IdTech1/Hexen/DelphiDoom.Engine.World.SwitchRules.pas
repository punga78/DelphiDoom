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

{$I Doom32.inc}

unit DelphiDoom.Engine.World.SwitchRules;

interface

uses
  r_defs,
  p_spec_h;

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
    ///   Builds the table of switch texture pairs from the Hexen switch list, resolving the texture names to numbers
    /// </summary>
    class procedure P_InitSwitchList; static;

    //==============================================================================
    //
    // P_ChangeSwitchTexture
    //
    //==============================================================================
    /// <summary>
    ///   Flips the switch texture of the line to its opposite state with a sound, and starts the button timer when the
    ///   switch can be used again
    /// </summary>
    class procedure P_ChangeSwitchTexture(line: Pline_t; useAgain: boolean); static;
  end;


implementation

uses
  p_switch,
  p_setup,
  i_system,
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
    soundID: integer;
  end;
  Pswitchlist_t = ^switchlist_t;

const
  NUMSWITCHLIST = 11;

  alphSwitchList: array[0..NUMSWITCHLIST - 1] of switchlist_t = (
    // Hexen switches
    (name1: 'SW_1_UP';  name2: 'SW_1_DN';  soundID: Ord(SFX_SWITCH1)),
    (name1: 'SW_2_UP';  name2: 'SW_2_DN';  soundID: Ord(SFX_SWITCH1)),
    (name1: 'VALVE1';   name2: 'VALVE2';   soundID: Ord(SFX_VALVE_TURN)),
    (name1: 'SW51_OFF'; name2: 'SW51_ON';  soundID: Ord(SFX_SWITCH2)),
    (name1: 'SW52_OFF'; name2: 'SW52_ON';  soundID: Ord(SFX_SWITCH2)),
    (name1: 'SW53_UP';  name2: 'SW53_DN';  soundID: Ord(SFX_ROPE_PULL)),
    (name1: 'PUZZLE5';  name2: 'PUZZLE9';  soundID: Ord(SFX_SWITCH1)),
    (name1: 'PUZZLE6';  name2: 'PUZZLE10'; soundID: Ord(SFX_SWITCH1)),
    (name1: 'PUZZLE7';  name2: 'PUZZLE11'; soundID: Ord(SFX_SWITCH1)),
    (name1: 'PUZZLE8';  name2: 'PUZZLE12'; soundID: Ord(SFX_SWITCH1)),

    (name1: '';         name2: '';         soundID: -1)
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
  i: integer;
  index: integer;
begin

  index := 0;
  for i := 0 to MAXSWITCHES - 1 do
  begin
    if alphSwitchList[i].soundID = -1 then
    begin
      TSwitchRulesData.numswitches := index div 2;
      TSwitchRulesData.switchlist[index] := -1;
      break;
    end;

    TSwitchRulesData.switchlist[index] := TRendererData.R_CheckTextureNumForName(string(alphSwitchList[i].name1)); // JVAL: was R_TextureNumForName
    inc(index);
    TSwitchRulesData.switchlist[index] := TRendererData.R_CheckTextureNumForName(string(alphSwitchList[i].name2)); // JVAL: was R_TextureNumForName
    inc(index);
  end;
end;

//==============================================================================
// P_ChangeSwitchTexture
//
// Function that changes wall texture.
// Tell it if switch is ok to use again (1=yes, it's a button).
//
//==============================================================================
class procedure TSwitchRoutines.P_ChangeSwitchTexture(line: Pline_t; useAgain: boolean);
var
  texTop: integer;
  texMid: integer;
  texBot: integer;
  i: integer;
  sdnum: integer;
begin
  if not useAgain then
    line.special := 0;

  sdnum := line.sidenum[0];
  texTop := TSetupBaseRoutines.sides[sdnum].toptexture;
  texMid := TSetupBaseRoutines.sides[sdnum].midtexture;
  texBot := TSetupBaseRoutines.sides[sdnum].bottomtexture;

  for i := 0 to TSwitchRulesData.numswitches * 2 - 1 do
  begin
    if TSwitchRulesData.switchlist[i] = texTop then
    begin
      TSoundRoutines.S_StartSound(@line.frontsector.soundorg, alphSwitchList[i div 2].soundID);
      TSetupBaseRoutines.sides[line.sidenum[0]].toptexture := TSwitchRulesData.switchlist[i xor 1];

      if useAgain then
        TButtonRoutines.P_StartButton(line, SWTCH_TOP, TSwitchRulesData.switchlist[i], BUTTONTIME);

      exit;
    end
    else
    begin
      if TSwitchRulesData.switchlist[i] = texMid then
      begin
        TSoundRoutines.S_StartSound(@line.frontsector.soundorg, alphSwitchList[i div 2].soundID);
        TSetupBaseRoutines.sides[line.sidenum[0]].midtexture := TSwitchRulesData.switchlist[i xor 1];

        if useAgain then
          TButtonRoutines.P_StartButton(line, SWTCH_MIDDLE, TSwitchRulesData.switchlist[i], BUTTONTIME);

        exit;
      end
      else
      begin
        if TSwitchRulesData.switchlist[i] = texBot then
        begin
          TSoundRoutines.S_StartSound(@line.frontsector.soundorg, alphSwitchList[i div 2].soundID);
          TSetupBaseRoutines.sides[line.sidenum[0]].bottomtexture := TSwitchRulesData.switchlist[i xor 1];

          if useAgain then
            TButtonRoutines.P_StartButton(line, SWTCH_BOTTOM, TSwitchRulesData.switchlist[i], BUTTONTIME);

          exit;
        end;
      end;
    end;
  end;
end;

end.
