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
//  Radix: a log of the state that Radix keeps beside the one of Doom, for the
//  tests at runtime (-radixstate file). The fingerprint of the state of the
//  engine (-statehash) does not see radixplayers: here the first player writes
//  a line whenever one of its numbers changes.
//
//------------------------------------------------------------------------------

unit radix_statelog;

{$I Doom32.inc}

interface

type
  // what a unit of Radix adds to a line: a text of "name=value" words
  radixstatelogsource_t = function: string;

//==============================================================================
//
// RX_StateLogTick
// To call once at every tic of a level, after the thinkers of Radix. Nothing
// without the option -radixstate
//
//==============================================================================
procedure RX_StateLogTick;

//==============================================================================
//
// RX_StateLogAddSource
// Another group of words at the end of every line (the logic of the level)
//
//==============================================================================
procedure RX_StateLogAddSource(const ASource: radixstatelogsource_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixStateLogRoutines = class sealed
  strict private
    class procedure RX_StateLogOpen; static;

  public
    /// <summary>
    ///   To call once at every tic of a level, after the thinkers of Radix. Nothing
    ///   without the option -radixstate
    /// </summary>
    class procedure RX_StateLogTick; static;

    /// <summary>Another group of words at the end of every line (the logic of the level)</summary>
    class procedure RX_StateLogAddSource(const ASource: radixstatelogsource_t); static;
  end;

implementation

uses
  SysUtils,
  doomdef,
  d_player,
  g_game,
  m_argv,
  m_fixed,
  p_tick,
  radix_logic,
  radix_playerstate;

const
  STATELOG_OPTION = '-radixstate';
  // "-radixendlevel tic next": the level ends at that tic as its own exit would (next as the
  // parameter of RX_ExitLevel: 0 the next level, -1 the end of the episode). For the tests of
  // what follows a level, which a script cannot always reach
  ENDLEVEL_OPTION = '-radixendlevel';
  MAXSOURCES = 4;

var
  endlevel_tic: integer = 0;
  endlevel_next: integer = 0;
  statelog_checked: boolean = false;
  statelog_open: boolean = false;
  statelog_file: TextFile;
  statelog_last: string = '';
  statelog_sources: array[0..MAXSOURCES - 1] of radixstatelogsource_t;
  statelog_numsources: integer = 0;

procedure RX_StateLogTick;
begin
  TRadixStateLogRoutines.RX_StateLogTick;
end;

procedure RX_StateLogAddSource(const ASource: radixstatelogsource_t);
begin
  TRadixStateLogRoutines.RX_StateLogAddSource(ASource);
end;

//==============================================================================
//
// RX_StateLogAddSource
//
//==============================================================================
class procedure TRadixStateLogRoutines.RX_StateLogAddSource(const ASource: radixstatelogsource_t);
begin
  if statelog_numsources < MAXSOURCES then
  begin
    statelog_sources[statelog_numsources] := ASource;
    inc(statelog_numsources);
  end;
end;

//==============================================================================
//
// RX_StateLogOpen
//
//==============================================================================
class procedure TRadixStateLogRoutines.RX_StateLogOpen;
var
  LP: integer;
begin
  statelog_checked := true;
  LP := M_CheckParm(ENDLEVEL_OPTION);
  if (LP > 0) and (LP < myargc - 2) then
  begin
    endlevel_tic := StrToIntDef(myargv[LP + 1], 0);
    endlevel_next := StrToIntDef(myargv[LP + 2], 0);
  end;
  LP := M_CheckParm(STATELOG_OPTION);
  if (LP <= 0) or (LP >= myargc - 1) then
    exit;
  AssignFile(statelog_file, myargv[LP + 1]);
  {$I-}
  Rewrite(statelog_file);
  {$I+}
  statelog_open := IOResult = 0;
end;

//==============================================================================
//
// RX_StateLogTick
//
//==============================================================================
class procedure TRadixStateLogRoutines.RX_StateLogTick;
var
  LP: Pplayer_t;
  LRp: Pradixplayer_t;
  LS: string;
  LIndex: integer;
begin
  if not statelog_checked then
    RX_StateLogOpen;
  if (endlevel_tic > 0) and (TTickState.LevelTime = endlevel_tic) then
    RX_ExitLevel(endlevel_next);
  if not statelog_open then
    exit;

  LP := @TGameSession.Players[TGameSession.ConsolePlayer];
  if not Assigned(LP.mo) then
    exit;
  LRp := RX_PlayerState(LP);
  LS := Format('map=%d health=%d armor=%d energy=%d reserve=%d bombs=%d burner=%d cannons=%d spreader=%d ' +
    'powers=%d,%d,%d,%d,%d kills=%d',
    [TGameSession.GameMap, LP.health, LP.armorpoints, LRp.energy, LRp.energy_reserve, LRp.plasmabombs, Ord(LRp.afterburner),
     LRp.neutroncannonlevel, LRp.neutronspreaderlevel,
     // the powers count their tics down: only whether they are on
     Ord(LRp.radixpowers[0] > 0), Ord(LRp.radixpowers[1] > 0), Ord(LRp.radixpowers[2] > 0),
     Ord(LRp.radixpowers[3] > 0), Ord(LRp.radixpowers[4] > 0),
     LP.killcount]);
  for LIndex := 0 to statelog_numsources - 1 do
    LS := LS + ' ' + statelog_sources[LIndex]();
  if LS = statelog_last then
    exit;
  statelog_last := LS;
  writeln(statelog_file, Format('tic=%d x=%d y=%d %s', [TTickState.LevelTime, LP.mo.x div FRACUNIT, LP.mo.y div FRACUNIT, LS]));
  // a game that is closed from outside must leave what it wrote so far
  Flush(statelog_file);
end;

initialization

finalization
  if statelog_open then
    CloseFile(statelog_file);

end.
