{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - errors and warnings of the log of the game         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.GameLogReader;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types;

type
  /// <summary>
  ///   Reads the log of the errors of the game (DATA\LOGS\&lt;Exe&gt;_stderr.txt, or its standard
  ///   error): the lines of I_Error and I_Warning, and the files W_AddFile did not find. A missing
  ///   PWAD is only a warning for the engine (the game goes on with the maps of the IWAD), so it is
  ///   given apart: game_run treats it as an error
  /// </summary>
  TMcpGameLogReader = class
  strict private
    class function MissingFileOf(const ALine: string; out AFileName: string): Boolean; static;
  public
    /// <summary>The errors, the warnings and the missing files of the text of a log</summary>
    class function Read(const AText: string): TMcpGameLog; static;
  end;

implementation

const
  ERROR_PREFIX = 'I_Error:';
  WARNING_PREFIX = 'I_Warning:';
  MISSING_FILE_START = 'W_AddFile(): File ';
  MISSING_FILE_END = ' does not exist';

{ TMcpGameLogReader }

class function TMcpGameLogReader.MissingFileOf(const ALine: string; out AFileName: string): Boolean;
var
  LStart: Integer;
  LEnd: Integer;
begin
  LStart := Pos(MISSING_FILE_START, ALine);
  LEnd := Pos(MISSING_FILE_END, ALine);
  Result := (LStart > 0) and (LEnd > LStart);
  if Result then
  begin
    Inc(LStart, Length(MISSING_FILE_START));
    AFileName := Copy(ALine, LStart, LEnd - LStart);
  end;
end;

class function TMcpGameLogReader.Read(const AText: string): TMcpGameLog;
var
  LLine: string;
  LTrimmed: string;
  LFileName: string;
begin
  Result := Default(TMcpGameLog);
  for LLine in AText.Replace(#13#10, #10).Replace(#13, #10).Split([#10]) do
  begin
    LTrimmed := Trim(LLine);
    if LTrimmed.StartsWith(ERROR_PREFIX) then
      Result.Errors := Result.Errors + [LTrimmed]
    else if LTrimmed.StartsWith(WARNING_PREFIX) then
    begin
      if MissingFileOf(LTrimmed, LFileName) then
        Result.MissingFiles := Result.MissingFiles + [LFileName]
      else
        Result.Warnings := Result.Warnings + [LTrimmed];
    end;
  end;
end;

end.
