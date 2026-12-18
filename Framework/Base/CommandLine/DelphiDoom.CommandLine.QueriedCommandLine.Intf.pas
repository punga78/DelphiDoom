{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - IQueriedCommandLine                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.QueriedCommandLine.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  DelphiDoom.CommandLine.Intf;

type
  /// <summary>
  ///   A command line that exists before the arguments are read and that remembers what the
  ///   program asked of it: the engine hands it to every class that reads an option, then
  ///   M_InitArgv attaches the real command line. The names asked so far feed the console
  ///   command "commandlineparams"
  /// </summary>
  IQueriedCommandLine = interface(ICommandLine)
    ['{5A1D83C6-27F4-4E09-B6A2-D84C10E7F953}']
    /// <summary>
    ///   Sets the command line that answers the questions. Until then no parameter is there
    ///   (IndexOf gives 0, Count gives 0), as the old M_CheckParm did before M_InitArgv
    /// </summary>
    procedure Attach(const ACommandLine: ICommandLine);
    /// <summary>
    ///   The parameters asked for by name (IndexOf, Has, ValuesAfter), each once whatever its
    ///   case (the first spelling), in the order they were first asked
    /// </summary>
    function QueriedNames: TArray<string>;
  end;

implementation

end.
