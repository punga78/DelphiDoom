{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptSystemConsole                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptSystemConsole.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>The console of the game and its variables, as the scripts use them</summary>
  IScriptSystemConsole = interface
    ['{A83E5C09-D127-4F6B-8C94-0B7D31E2F5A8}']
    /// <summary>Queues a command line of the console</summary>
    procedure AddCommand(const ACommand: string);
    /// <summary>The value of a variable (a variable of the configuration) as text, empty if it does not exist</summary>
    function GetString(const AName: string): string;
    /// <summary>
    /// Reads a console or configuration variable as an integer.
    /// </summary>
    /// <param name="AName">Variable name.</param>
    /// <returns>The value; the result for an unknown variable is the source's choice.</returns>
    function GetInteger(const AName: string): Integer;
    /// <summary>
    /// Reads a console or configuration variable as a boolean.
    /// </summary>
    /// <param name="AName">Variable name.</param>
    /// <returns>The value; the result for an unknown variable is the source's choice.</returns>
    function GetBoolean(const AName: string): Boolean;
    /// <summary>Sets a variable; false if it does not exist or is not of the type</summary>
    function SetString(const AName, AValue: string): Boolean;
    /// <summary>
    /// Sets an integer console variable.
    /// </summary>
    /// <returns>False if the variable does not exist or is not an integer.</returns>
    function SetInteger(const AName: string; const AValue: Integer): Boolean;
    /// <summary>
    /// Sets a boolean console variable.
    /// </summary>
    /// <returns>False if the variable does not exist or is not a boolean.</returns>
    function SetBoolean(const AName: string; const AValue: Boolean): Boolean;
  end;

implementation

end.
