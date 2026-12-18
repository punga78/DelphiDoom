{******************************************************************************}
{                                                                              }
{  DelphiDoom: logging library - the log                                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Logging.Log;

{$I DelphiDoom.Logging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Types, DelphiDoom.Logging.Intf,
  DelphiDoom.Logging.LogSink.Intf;

type
  /// <summary>
  ///   Sends the messages to its sinks, in the order they were given. Developer mode is asked to
  ///   a function every time, because it can change while the program runs
  /// </summary>
  TLog = class(TInterfacedObject, ILog)
  private
    FSinks: TArray<ILogSink>;
    FIsDeveloperMode: TFunc<Boolean>;
    procedure Send(AChannel: TLogChannel; const AText: string);
  public
    /// <summary>AIsDeveloperMode may be nil: the program is never in developer mode</summary>
    constructor Create(const ASinks: TArray<ILogSink>; const AIsDeveloperMode: TFunc<Boolean>);
    /// <summary>
    /// Sends the text unchanged to the output channel of every sink.
    /// </summary>
    procedure Info(const AText: string);
    /// <summary>
    /// Sends the text, with the warning prefix, to the error-file channel and then to the output
    /// channel.
    /// </summary>
    procedure Warning(const AText: string);
    /// <summary>
    /// Logs a warning only while developer mode is on; the mode is queried at each call.
    /// </summary>
    procedure DevWarning(const AText: string);
    /// <summary>
    /// Sends the text with the error prefix to the error file, the plain text to the dialog and then to
    /// the output.
    /// </summary>
    /// <remarks>It only reports: the log does not stop the program.</remarks>
    procedure Error(const AText: string);
  end;

implementation

{ TLog }

constructor TLog.Create(const ASinks: TArray<ILogSink>; const AIsDeveloperMode: TFunc<Boolean>);
begin
  inherited Create;
  FSinks := Copy(ASinks);
  FIsDeveloperMode := AIsDeveloperMode;
end;

procedure TLog.Send(AChannel: TLogChannel; const AText: string);
var
  LSink: ILogSink;
begin
  for LSink in FSinks do
    LSink.Write(AChannel, AText);
end;

procedure TLog.Info(const AText: string);
begin
  Send(TLogChannel.Output, AText);
end;

procedure TLog.Warning(const AText: string);
var
  LText: string;
begin
  LText := LOG_WARNING_PREFIX + AText;
  Send(TLogChannel.ErrorFile, LText);
  Send(TLogChannel.Output, LText);
end;

procedure TLog.DevWarning(const AText: string);
begin
  if Assigned(FIsDeveloperMode) and FIsDeveloperMode() then
    Warning(AText);
end;

procedure TLog.Error(const AText: string);
var
  LText: string;
begin
  LText := LOG_ERROR_PREFIX + AText + LOG_LINE_BREAK;
  Send(TLogChannel.ErrorFile, LText);
  Send(TLogChannel.Dialog, AText);
  Send(TLogChannel.Output, LText);
end;

end.
