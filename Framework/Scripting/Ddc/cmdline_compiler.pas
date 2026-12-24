{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - command line of the script compiler                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit cmdline_compiler;

interface

type
  /// <summary>
  ///   Composition root of ddc.exe: gives the arguments of the process, the console and the compiler of the DLLs
  ///   to TDdcCommandLine
  /// </summary>
  TDdcCommandLineRoutines = class sealed
  public
    /// <summary>Runs the command line compiler: reads the arguments, compiles and waits if asked.</summary>
    class procedure CmdLineCompiler; static;
  end;

implementation

uses
  DelphiDoom.Ddc.CommandLine,
  DelphiDoom.Ddc.Console.Windows,
  DelphiDoom.Ddc.ScriptCompiler.Dll;

class procedure TDdcCommandLineRoutines.CmdLineCompiler;
var
  LArguments: TArray<string>;
  LIndex: Integer;
  LCommandLine: TDdcCommandLine;
begin
  SetLength(LArguments, ParamCount);
  for LIndex := 1 to ParamCount do
    LArguments[LIndex - 1] := ParamStr(LIndex);
  LCommandLine := TDdcCommandLine.Create(LArguments, TDdcWindowsConsole.Create, TDdcLibraryScriptCompiler.Create);
  try
    LCommandLine.Run;
  finally
    LCommandLine.Free;
  end;
end;

end.
