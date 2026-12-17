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
//  Random number LUT.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit m_rnd;

{$I Doom32.inc}

interface

uses
  m_fixed,
  DelphiDoom.MathCore.Intf;

//==============================================================================
//
// M_ConfigureRandom
// The generator of Framework\Matematica\MathCore, given by the composition root
//
//==============================================================================
procedure M_ConfigureRandom(const ARandom: IGameRandom);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TEngineRandomRoutines = class sealed
  public
    /// <summary>
    ///   A number from 0 to 255 from the table of the menu
    /// </summary>
    class function M_Random: integer; static;
    /// <summary>
    ///   The next number of the generator of the game logic (demos depend on it)
    /// </summary>
    class function P_Random: integer; static;
    /// <summary>
    ///   The next number of the generator outside the compatible sequence
    /// </summary>
    class function N_Random: integer; static;
    /// <summary>
    ///   An unpredictable number
    /// </summary>
    class function I_Random: integer; static;
    /// <summary>
    ///   The next number of the system generator
    /// </summary>
    class function Sys_Random: integer; static;
    /// <summary>
    ///   The next number of the table for the given index, which advances
    /// </summary>
    class function C_Random(var AIndex: integer): integer; static;
    /// <summary>
    ///   Resets all the generators
    /// </summary>
    class procedure M_ClearRandom; static;
    /// <summary>
    ///   Pushes the index of the game generator
    /// </summary>
    class procedure P_SaveRandom; static;
    /// <summary>
    ///   Pops the index of the game generator
    /// </summary>
    class procedure P_RestoreRandom; static;
    /// <summary>
    ///   The number of the table for the given seed
    /// </summary>
    class function P_RandomFromSeed(const ASeed: integer): integer; static;
    /// <summary>
    ///   The random angle of a hitscan with the given spread
    /// </summary>
    class function P_RandomHitscanAngle(ASpread: fixed_t): integer; static;
    /// <summary>
    ///   The random slope of a hitscan with the given spread
    /// </summary>
    class function P_RandomHitscanSlope(ASpread: fixed_t): integer; static;
    /// <summary>
    ///   The index of the generator of the menu: the network checks that it is the same everywhere
    /// </summary>
    class function M_GetMenuRandomIndex: integer; static;
    /// <summary>
    ///   The seed of the random monsters: demos keep it
    /// </summary>
    class function M_GetSystemRandomSeed: integer; static;
    /// <summary>
    ///   Sets the seed of the random monsters
    /// </summary>
    class procedure M_SetSystemRandomSeed(const ASeed: integer); static;
  end;


implementation

uses
  i_system;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TEngineRandomData = class sealed
  public
    class var
      game_random: IGameRandom;
  end;

//==============================================================================
//
// M_ConfigureRandom
//
//==============================================================================
procedure M_ConfigureRandom(const ARandom: IGameRandom);
begin
  TEngineRandomData.game_random := ARandom;
end;


class function TEngineRandomRoutines.M_Random: integer;
begin
  result := TEngineRandomData.game_random.NextMenu;
end;

class function TEngineRandomRoutines.P_Random: integer;
begin
  result := TEngineRandomData.game_random.NextPlay;
end;

class function TEngineRandomRoutines.N_Random: integer;
begin
  result := TEngineRandomData.game_random.NextNonCompatible;
end;

class function TEngineRandomRoutines.I_Random: integer;
begin
  result := TEngineRandomData.game_random.NextUnpredictable;
end;

class function TEngineRandomRoutines.Sys_Random: integer;
begin
  result := TEngineRandomData.game_random.NextSystem;
end;

class function TEngineRandomRoutines.C_Random(var AIndex: integer): integer;
begin
  result := TEngineRandomData.game_random.NextWithIndex(AIndex);
end;

class function TEngineRandomRoutines.P_RandomFromSeed(const ASeed: integer): integer;
begin
  result := TEngineRandomData.game_random.FromSeed(ASeed);
end;

class procedure TEngineRandomRoutines.M_ClearRandom;
begin
  TEngineRandomData.game_random.Clear;
end;

class procedure TEngineRandomRoutines.P_SaveRandom;
begin
  TEngineRandomData.game_random.SavePlayIndex;
end;

class procedure TEngineRandomRoutines.P_RestoreRandom;
begin
  if not TEngineRandomData.game_random.RestorePlayIndex then
    I_DevError('P_RestoreRandom(): Stack is empty!'#13#10);
end;

class function TEngineRandomRoutines.P_RandomHitscanAngle(ASpread: fixed_t): integer;
begin
  result := TEngineRandomData.game_random.HitscanAngle(ASpread);
end;

class function TEngineRandomRoutines.P_RandomHitscanSlope(ASpread: fixed_t): integer;
begin
  result := TEngineRandomData.game_random.HitscanSlope(ASpread);
end;

class function TEngineRandomRoutines.M_GetMenuRandomIndex: integer;
begin
  result := TEngineRandomData.game_random.MenuIndex;
end;

class function TEngineRandomRoutines.M_GetSystemRandomSeed: integer;
begin
  result := TEngineRandomData.game_random.SystemSeed;
end;

class procedure TEngineRandomRoutines.M_SetSystemRandomSeed(const ASeed: integer);
begin
  TEngineRandomData.game_random.SystemSeed := ASeed;
end;

end.
