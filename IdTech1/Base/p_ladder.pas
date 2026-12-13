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
//  Ladder Move (climp ladder)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_ladder;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

const
  MAXLADDERMOVE = 4 * FRACUNIT;
  MINLADDERMOVE = FRACUNIT * 3 div 2;
  LADDERCOUNTDOWN = 5;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TLadderRoutines = class sealed
  public
    /// <summary>Climbs a ladder sector; true when the move took place</summary>
    class function P_LadderMove(AMo: Pmobj_t): boolean; static;
  end;

implementation

uses
  r_defs,
  p_common,
  p_maputl,
  d_player;

//==============================================================================
//
// P_LadderMove
//
//==============================================================================
class function TLadderRoutines.P_LadderMove(AMo: Pmobj_t): boolean;
var
  LPlayer: Pplayer_t;
  LTopz: fixed_t;
  LSec: Psector_t;
  LOther: Psector_t;
  LI: integer;
  LLine: Pline_t;
begin
  LPlayer := AMo.player;
  if not Assigned(LPlayer) then
  begin
    Result := false;
    exit;
  end;

  LSec := Psubsector_t(AMo.subsector).sector;
  if LSec.flags and SF_LADDER <> 0 then
  begin
    LTopz := LSec.floorheight;
    for LI := 0 to LSec.linecount - 1 do
    begin
      LLine := LSec.lines[LI];
      if LLine.frontsector = LSec then
        LOther := LLine.backsector
      else
        LOther := LLine.frontsector;
      if Assigned(LOther) then
        if LOther.floorheight > LTopz then
          LTopz := LOther.floorheight;
    end;
    if AMo.z < LTopz then
      if LPlayer.cmd.forwardmove > 0 then
      begin
        AMo.momz := TMapUtilRoutines.P_AproxDistance(AMo.momx, AMo.momy);
        if AMo.momz > MAXLADDERMOVE then
          AMo.momz := MAXLADDERMOVE;
        if AMo.momz < MINLADDERMOVE then
          AMo.momz := MINLADDERMOVE;
        LPlayer.laddertics := LADDERCOUNTDOWN;
        result := True;
        exit;
      end;
  end;

  result := false;
end;

end.
