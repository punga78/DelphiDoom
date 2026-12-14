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
//  Switches, buttons. Two-state animation. Exits.
//
//  One copy for the four games (issue #185, step 2g): the list of the buttons
//  and P_StartButton. The changes of texture, the use of the special lines and
//  the list of the switches are different in every game and stay in the unit
//  DelphiDoom.Engine.World.SwitchRules of the folder of the game.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_switch;

{$I Doom32.inc}

interface

uses
  r_defs,
  p_spec_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TButtonRoutines = class sealed
  public
    class var
      buttonlist: array[0..MAXBUTTONS - 1] of button_t;
  public
    // Start a button counting down till it turns off.
    /// <summary>Starts a button, counting down until it turns off</summary>
    class procedure P_StartButton(ALine: Pline_t; AW: bwhere_e; ATexture: integer; ATime: integer); static;
  end;

implementation

uses
  i_system,
  p_mobj_h;

//==============================================================================
//
// P_StartButton
//
//==============================================================================
class procedure TButtonRoutines.P_StartButton(ALine: Pline_t; AW: bwhere_e; ATexture: integer; ATime: integer);
var
  LI: integer;
begin
  // See if button is already pressed
  for LI := 0 to MAXBUTTONS - 1 do
    if (TButtonRoutines.buttonlist[LI].btimer <> 0) and (TButtonRoutines.buttonlist[LI].line = ALine) then
      exit;

  for LI := 0 to MAXBUTTONS - 1 do
  begin
    if TButtonRoutines.buttonlist[LI].btimer = 0 then
    begin
      TButtonRoutines.buttonlist[LI].line := ALine;
      TButtonRoutines.buttonlist[LI].where := AW;
      TButtonRoutines.buttonlist[LI].btexture := ATexture;
      TButtonRoutines.buttonlist[LI].btimer := ATime;
      TButtonRoutines.buttonlist[LI].soundorg := Pmobj_t(@ALine.frontsector.soundorg);
      exit;
    end;
  end;

  I_Error('P_StartButton(): no button slots left!');
end;

end.
