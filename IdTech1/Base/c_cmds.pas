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

unit c_cmds;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Console.Intf;

type
  cmdproc_t = procedure(const parm1, parm2: string); // stile-ok: S06 nome storico condiviso con il progetto originale

//==============================================================================
//
// C_ConfigureCommands
// The registry and the interpreter of Framework\Console, given by the composition root
//
//==============================================================================
procedure C_ConfigureCommands(const ARegistry: ICommandRegistry; const AInterpreter: IConsoleInterpreter);

//==============================================================================
//
// C_AddCmd
//
//==============================================================================
procedure C_AddCmd(const AName: string; AProc: cmdproc_t);

//==============================================================================
//
// C_ExecuteCmd
//
//==============================================================================
function C_ExecuteCmd(const AName: string): boolean; overload;

//==============================================================================
//
// C_ExecuteCmd
//
//==============================================================================
function C_ExecuteCmd(const AName: string; const AParm: string): boolean; overload;

//==============================================================================
//
// C_ExecuteCmd
//
//==============================================================================
function C_ExecuteCmd(const AName: string; const AParm1, AParm2: string): boolean; overload;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TConsoleCommandRoutines = class sealed // stile-ok: S05 cmdproc_t e' un tipo procedurale
  strict private
    class procedure C_CheckConfigured; static;

  public
    /// <summary>Gives the registry and the interpreter of the console (composition root)</summary>
    class procedure C_ConfigureCommands(const ARegistry: ICommandRegistry;
      const AInterpreter: IConsoleInterpreter); static;

    /// <summary>Registers a command; nothing when the name is empty</summary>
    class procedure C_AddCmd(const AName: string; AProc: cmdproc_t); static;

    /// <summary>Executes a command line</summary>
    class function C_ExecuteCmd(const AName: string): boolean; overload; static;

    /// <summary>Executes a command with one parameter</summary>
    class function C_ExecuteCmd(const AName: string; const AParm: string): boolean; overload; static;

    /// <summary>Executes a command with two parameters</summary>
    class function C_ExecuteCmd(const AName: string; const AParm1, AParm2: string): boolean; overload; static;
  end;

implementation

uses
  i_system;

var
  cmd_registry: ICommandRegistry;
  cmd_interpreter: IConsoleInterpreter;

procedure C_ConfigureCommands(const ARegistry: ICommandRegistry; const AInterpreter: IConsoleInterpreter);
begin
  TConsoleCommandRoutines.C_ConfigureCommands(ARegistry, AInterpreter);
end;

procedure C_AddCmd(const AName: string; AProc: cmdproc_t);
begin
  TConsoleCommandRoutines.C_AddCmd(AName, AProc);
end;

function C_ExecuteCmd(const AName: string): boolean;
begin
  Result := TConsoleCommandRoutines.C_ExecuteCmd(AName);
end;

function C_ExecuteCmd(const AName: string; const AParm: string): boolean;
begin
  Result := TConsoleCommandRoutines.C_ExecuteCmd(AName, AParm);
end;

function C_ExecuteCmd(const AName: string; const AParm1, AParm2: string): boolean;
begin
  Result := TConsoleCommandRoutines.C_ExecuteCmd(AName, AParm1, AParm2);
end;

//==============================================================================
//
// C_ConfigureCommands
//
//==============================================================================
class procedure TConsoleCommandRoutines.C_ConfigureCommands(const ARegistry: ICommandRegistry;
  const AInterpreter: IConsoleInterpreter);
begin
  cmd_registry := ARegistry;
  cmd_interpreter := AInterpreter;
end;

class procedure TConsoleCommandRoutines.C_CheckConfigured;
begin
  if not Assigned(cmd_registry) then
    I_Error('The console is not configured (ComposeEngine was not called)');
end;

//==============================================================================
//
// C_AddCmd
//
//==============================================================================
class procedure TConsoleCommandRoutines.C_AddCmd(const AName: string; AProc: cmdproc_t);
begin
  if AName = '' then
    Exit;
  C_CheckConfigured;

  // The commands have always been called with both parameters, whatever their own declaration
  cmd_registry.Add(AName,
    procedure(const AParm1, AParm2: string)
    begin
      AProc(AParm1, AParm2);
    end);
end;

//==============================================================================
//
// C_ExecuteCmd
//
//==============================================================================
class function TConsoleCommandRoutines.C_ExecuteCmd(const AName: string): boolean;
begin
  C_CheckConfigured;
  Result := cmd_interpreter.Execute(AName);
end;

//==============================================================================
//
// C_ExecuteCmd
//
//==============================================================================
class function TConsoleCommandRoutines.C_ExecuteCmd(const AName: string; const AParm: string): boolean;
begin
  C_CheckConfigured;
  Result := cmd_interpreter.Execute(AName, AParm);
end;

//==============================================================================
//
// C_ExecuteCmd
//
//==============================================================================
class function TConsoleCommandRoutines.C_ExecuteCmd(const AName: string; const AParm1, AParm2: string): boolean;
begin
  C_CheckConfigured;
  Result := cmd_interpreter.Execute(AName, AParm1, AParm2);
end;

const
  S_UNKNOWNCOMMAND = 'Unknown command'#13#10;

end.
