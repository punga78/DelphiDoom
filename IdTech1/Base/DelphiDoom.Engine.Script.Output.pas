{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the text that scripts write                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Script.Output;

{$I Doom32.inc}

interface

uses
  DelphiDoom.ScriptHost.System.Intf;

type
  /// <summary>
  ///   Where the Write, Writeln and OutputDebugString of the scripts go: the output of the game
  ///   (printf: the console, the window of the start and the stdout file) and the debug file.
  ///   It was in psi_system.pas
  /// </summary>
  TEngineScriptOutput = class(TInterfacedObject, IScriptSystemOutput)
  public
    /// <summary>
    ///   Writes AText to the game output with printf, so it appears on the console, the startup window and the stdout
    ///   file.
    /// </summary>
    procedure WriteText(const AText: string);
    /// <summary>
    ///   Writes AText to the debug file when one is open; does nothing otherwise.
    /// </summary>
    procedure WriteDebug(const AText: string);
    /// <summary>
    ///   Formats AFormat with AArguments using the engine sprintf. A bad format does not raise: an I_Warning is
    ///   logged and AFormat is returned unchanged.
    /// </summary>
    function FormatText(const AFormat: string; const AArguments: array of const): string;
  end;

implementation

uses
  d_delphi,
  DelphiDoom.Text.FileWriter,
  i_io,
  i_system;

{ TEngineScriptOutput }

procedure TEngineScriptOutput.WriteText(const AText: string);
begin
  TConsolePrinter.Printf(AText);
end;

procedure TEngineScriptOutput.WriteDebug(const AText: string);
begin
  if Assigned(TIoRoutines.debugfile) then
    TTextFileWriter.Fprintf(TIoRoutines.debugfile, AText);
end;

function TEngineScriptOutput.FormatText(const AFormat: string;
  const AArguments: array of const): string;
begin
  try
    TTextFormatter.Sprintf(Result, AFormat, AArguments);
  except
    I_Warning('Script Runtime Error: Invalid Format Parameters (%s)'#13#10, [AFormat]);
    Result := AFormat;
  end;
end;

end.
