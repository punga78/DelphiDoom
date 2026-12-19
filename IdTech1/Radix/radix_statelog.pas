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

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixStatelogData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      statelog_last: string = '';
    class var
      endlevel_tic: integer;
      endlevel_next: integer;
      statelog_checked: boolean;
      statelog_open: boolean;
      statelog_file: TextFile;
      statelog_sources: array[0..MAXSOURCES - 1] of radixstatelogsource_t;
      statelog_numsources: integer;
  end;

//==============================================================================
//
// RX_StateLogAddSource
//
//==============================================================================
class procedure TRadixStateLogRoutines.RX_StateLogAddSource(const ASource: radixstatelogsource_t);
begin
  if TRadixStatelogData.statelog_numsources < MAXSOURCES then
  begin
    TRadixStatelogData.statelog_sources[TRadixStatelogData.statelog_numsources] := ASource;
    inc(TRadixStatelogData.statelog_numsources);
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
  TRadixStatelogData.statelog_checked := true;
  LP := TArgvRoutines.M_CheckParm(ENDLEVEL_OPTION);
  if (LP > 0) and (LP < TArgvRoutines.myargc - 2) then
  begin
    TRadixStatelogData.endlevel_tic := StrToIntDef(TArgvRoutines.myargv[LP + 1], 0);
    TRadixStatelogData.endlevel_next := StrToIntDef(TArgvRoutines.myargv[LP + 2], 0);
  end;
  LP := TArgvRoutines.M_CheckParm(STATELOG_OPTION);
  if (LP <= 0) or (LP >= TArgvRoutines.myargc - 1) then
    exit;
  AssignFile(TRadixStatelogData.statelog_file, TArgvRoutines.myargv[LP + 1]);
  {$I-}
  Rewrite(TRadixStatelogData.statelog_file);
  {$I+}
  TRadixStatelogData.statelog_open := IOResult = 0;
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
  if not TRadixStatelogData.statelog_checked then
    RX_StateLogOpen;
  if (TRadixStatelogData.endlevel_tic > 0) and (TTickState.LevelTime = TRadixStatelogData.endlevel_tic) then
    TRadixLogicRoutines.RX_ExitLevel(TRadixStatelogData.endlevel_next);
  if not TRadixStatelogData.statelog_open then
    exit;

  LP := @TGameSession.Players[TGameSession.ConsolePlayer];
  if not Assigned(LP.mo) then
    exit;
  LRp := TRadixPlayerStateRoutines.RX_PlayerState(LP);
  LS := Format('map=%d health=%d armor=%d energy=%d reserve=%d bombs=%d burner=%d cannons=%d spreader=%d ' +
    'powers=%d,%d,%d,%d,%d kills=%d',
    [TGameSession.GameMap, LP.health, LP.armorpoints, LRp.energy, LRp.energy_reserve, LRp.plasmabombs, Ord(LRp.afterburner),
     LRp.neutroncannonlevel, LRp.neutronspreaderlevel,
     // the powers count their tics down: only whether they are on
     Ord(LRp.radixpowers[0] > 0), Ord(LRp.radixpowers[1] > 0), Ord(LRp.radixpowers[2] > 0),
     Ord(LRp.radixpowers[3] > 0), Ord(LRp.radixpowers[4] > 0),
     LP.killcount]);
  for LIndex := 0 to TRadixStatelogData.statelog_numsources - 1 do
    LS := LS + ' ' + TRadixStatelogData.statelog_sources[LIndex]();
  if LS = TRadixStatelogData.statelog_last then
    exit;
  TRadixStatelogData.statelog_last := LS;
  writeln(TRadixStatelogData.statelog_file, Format('tic=%d x=%d y=%d %s', [TTickState.LevelTime, LP.mo.x div FRACUNIT, LP.mo.y div FRACUNIT, LS]));
  // a game that is closed from outside must leave what it wrote so far
  Flush(TRadixStatelogData.statelog_file);
end;

initialization

finalization
  if TRadixStatelogData.statelog_open then
    CloseFile(TRadixStatelogData.statelog_file);

end.
