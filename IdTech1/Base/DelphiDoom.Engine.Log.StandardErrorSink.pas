{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the log sink of the standard error of the process      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Log.StandardErrorSink;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.LogSink.Intf,
  DelphiDoom.Logging.Types;

type
  /// <summary>
  ///   The second sink of a run without a window (-nowindow, issue #47): what goes to the file of the errors
  ///   (I_Error, the warnings) goes also to the standard error of the process, so whoever started the program
  ///   reads the reason of a failure next to the exit code, without opening DATA\LOGS. The other channels are
  ///   left to the sink of the engine
  /// </summary>
  TEngineStandardErrorSink = class(TInterfacedObject, ILogSink)
  strict private
    FWrite: TProc<string>;
  public
    /// <summary>AWrite writes a text to the standard error (TEngineStandardError.Write in the engine)</summary>
    /// <remarks>Raises EArgumentNilException if AWrite is nil</remarks>
    constructor Create(const AWrite: TProc<string>);
    /// <summary>Writes the text of the channel of the error file; nothing for the other channels</summary>
    procedure Write(AChannel: TLogChannel; const AText: string);
  end;

implementation

{ TEngineStandardErrorSink }

constructor TEngineStandardErrorSink.Create(const AWrite: TProc<string>);
begin
  inherited Create;
  if not Assigned(AWrite) then
    raise EArgumentNilException.Create('AWrite');
  FWrite := AWrite;
end;

procedure TEngineStandardErrorSink.Write(AChannel: TLogChannel; const AText: string);
begin
  if AChannel = TLogChannel.ErrorFile then
    FWrite(AText);
end;

end.
