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

unit c_utils;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Console.Intf;

//==============================================================================
//
// C_ConfigureUtilityCommands
// The group of the commands dir, cd, cat and the web pages (composition root)
//
//==============================================================================
procedure C_ConfigureUtilityCommands(const AGroup: IConsoleCommandGroup);

//==============================================================================
//
// C_RegisterUtilityCommands
//
//==============================================================================
procedure C_RegisterUtilityCommands;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TConsoleUtilityRoutines = class sealed
  public
    /// <summary>Gives the group of the utility commands (composition root)</summary>
    class procedure C_ConfigureUtilityCommands(const AGroup: IConsoleCommandGroup); static;

    /// <summary>Registers the utility commands; I_Error when they were not configured</summary>
    class procedure C_RegisterUtilityCommands; static;
  end;

implementation

uses
  i_system;

var
  utility_commands: IConsoleCommandGroup = nil;

procedure C_ConfigureUtilityCommands(const AGroup: IConsoleCommandGroup);
begin
  TConsoleUtilityRoutines.C_ConfigureUtilityCommands(AGroup);
end;

procedure C_RegisterUtilityCommands;
begin
  TConsoleUtilityRoutines.C_RegisterUtilityCommands;
end;

//==============================================================================
//
// C_ConfigureUtilityCommands
//
//==============================================================================
class procedure TConsoleUtilityRoutines.C_ConfigureUtilityCommands(const AGroup: IConsoleCommandGroup);
begin
  utility_commands := AGroup;
end;

//==============================================================================
//
// C_RegisterUtilityCommands
//
//==============================================================================
class procedure TConsoleUtilityRoutines.C_RegisterUtilityCommands;
begin
  if not Assigned(utility_commands) then
    I_Error('C_RegisterUtilityCommands(): The utility commands are not configured (ComposeEngine was not called)');
  utility_commands.Register;
end;

end.
