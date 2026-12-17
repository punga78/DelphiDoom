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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

// Facade (issue #185, slice 1b): the classes of monsters and the choice are
// IdTech1\Info\DelphiDoom.Info.RandomMonsters; what changes from game to game is
// IdTech1\Base\DelphiDoom.Engine.Info.RandomRules

// JVAL: Random items

unit info_rnd;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Info.Intf;

type
  /// <summary>
  ///   The random monsters, as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TInfoRandomRoutines = class sealed
  strict private
    /// <summary>
    ///   The configured random monsters; I_Error without configuration
    /// </summary>
    class function Info_Random: IEngineInfoRandom; static;
  public
    /// <summary>
    ///   Gives the service of the random monsters (ComposeEngine)
    /// </summary>
    class procedure Info_ConfigureRandom(const ARandom: IEngineInfoRandom); static;
    /// <summary>
    ///   The monster that takes the place of the given thing type
    /// </summary>
    class function Info_SelectRandomMonster(AThingType: integer): integer; static;
    /// <summary>
    ///   Builds the groups of the random monsters
    /// </summary>
    class procedure Info_InitRandom; static;
    /// <summary>
    ///   Frees the groups of the random monsters, if they were configured
    /// </summary>
    class procedure Info_ShutDownRandom; static;
    /// <summary>
    ///   True if the thing type is a monster
    /// </summary>
    class function Info_IsMonster(AThingType: integer): boolean; static;
  end;

implementation

uses
  i_system;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TInfoRandomData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      random_service: IEngineInfoRandom = nil;
  end;

//==============================================================================
//
// Info_ConfigureRandom
//
//==============================================================================
class procedure TInfoRandomRoutines.Info_ConfigureRandom(const ARandom: IEngineInfoRandom);
begin
  TInfoRandomData.random_service := ARandom;
end;

//==============================================================================
//
// Info_Random
//
//==============================================================================
class function TInfoRandomRoutines.Info_Random: IEngineInfoRandom;
begin
  if not Assigned(TInfoRandomData.random_service) then
    I_Error('Info_Random(): the random monsters are not configured (ComposeEngine was not called)');
  result := TInfoRandomData.random_service;
end;

//==============================================================================
//
// Info_SelectRandomMonster
//
//==============================================================================
class function TInfoRandomRoutines.Info_SelectRandomMonster(AThingType: integer): integer;
begin
  result := Info_Random.SelectMonster(AThingType);
end;

//==============================================================================
//
// Info_InitRandom
//
//==============================================================================
class procedure TInfoRandomRoutines.Info_InitRandom;
begin
  Info_Random.Initialize;
end;

//==============================================================================
//
// Info_ShutDownRandom
//
//==============================================================================
class procedure TInfoRandomRoutines.Info_ShutDownRandom;
begin
  if Assigned(TInfoRandomData.random_service) then
    TInfoRandomData.random_service.ShutDown;
end;

//==============================================================================
//
// Info_IsMonster
//
//==============================================================================
class function TInfoRandomRoutines.Info_IsMonster(AThingType: integer): boolean;
begin
  result := Info_Random.IsMonster(AThingType);
end;

end.
