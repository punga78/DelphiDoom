{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the warnings a library writes to its log           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LogMessages;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   Runs a procedure with a log that records (TLogRecorder of the logging library) and gives
  ///   back what went to the file of the errors: the warnings and errors of the parsers of the
  ///   engine, with the "I_Warning: " prefix the game would write
  /// </summary>
  TMcpLogMessages = class
  public
    /// <summary>The lines written to the error channel while AProcedure ran, in order</summary>
    class function Collect(const AProcedure: TProc<ILog>): TArray<string>; static;
  end;

implementation

uses
  DelphiDoom.Logging.Types,
  DelphiDoom.Logging.LogSink.Intf,
  DelphiDoom.Logging.Recorder,
  DelphiDoom.Logging.Factory;

{ TMcpLogMessages }

class function TMcpLogMessages.Collect(const AProcedure: TProc<ILog>): TArray<string>;
var
  LRecorder: TLogRecorder;
  LSink: ILogSink;
  LIndex: Integer;
  LLine: string;
begin
  LRecorder := TLogRecorder.Create;
  LSink := LRecorder;
  // developer mode on: the developer warnings are warnings of the text too
  AProcedure(TLogFactory.CreateLog([LSink],
    function: Boolean
    begin
      Result := True;
    end));
  Result := nil;
  for LIndex := 0 to LRecorder.Count - 1 do
    if LRecorder[LIndex].Channel = TLogChannel.ErrorFile then
      for LLine in LRecorder[LIndex].Text.Split([#13#10, #10, #13]) do
        if Trim(LLine) <> '' then
          Result := Result + [Trim(LLine)];
end;

end.
