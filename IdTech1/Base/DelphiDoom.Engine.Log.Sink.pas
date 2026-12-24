{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - where the messages of the log go                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Log.Sink;

interface

uses
  d_delphi, DelphiDoom.Logging.Types, DelphiDoom.Logging.Intf,
  DelphiDoom.Logging.LogSink.Intf;

type
  /// <summary>
  ///   The sink of the engine: the output is printf (the startup window, the console of the game
  ///   and the stdout file, whichever is listening), the error file is stderr, the dialog is a
  ///   message box
  /// </summary>
  TEngineLogSink = class(TInterfacedObject, ILogSink)
  public
    /// <summary>
    ///   Sends AText to the destination of AChannel: the Output channel to printf (startup window, console and stdout
    ///   file), the ErrorFile channel to stderr, and the Dialog channel to the error message box.
    /// </summary>
    procedure Write(AChannel: TLogChannel; const AText: string);
  end;

implementation

uses
  DelphiDoom.Text.FileWriter,
  i_io;

{ TEngineLogSink }

procedure TEngineLogSink.Write(AChannel: TLogChannel; const AText: string);
begin
  case AChannel of
    TLogChannel.Output:
      TConsolePrinter.Printf(AText);
    TLogChannel.ErrorFile:
      TTextFileWriter.Fprintf(TIoRoutines.stderr, AText);
    TLogChannel.Dialog:
      TIoRoutines.I_IOErrorMessageBox(AText);
  end;
end;

end.
