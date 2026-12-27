{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the report of the pilot of -autoscript             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.PilotReportReader;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types;

type
  /// <summary>
  ///   Reads the file "script.log" the pilot writes beside its script: a line for each step, then
  ///   "script complete at tic N" or "script stopped at tic N" after GAVE UP or THE PLAYER DIED
  /// </summary>
  TMcpPilotReportReader = class
  public
    /// <summary>The report of the text; Completed false when it does not say "script complete"</summary>
    class function Read(const AText: string): TMcpPilotReport; static;
  end;

implementation

const
  COMPLETE_PREFIX = 'script complete at tic ';
  STOPPED_PREFIX = 'script stopped at tic ';

{ TMcpPilotReportReader }

class function TMcpPilotReportReader.Read(const AText: string): TMcpPilotReport;
var
  LLine: string;
begin
  Result := Default(TMcpPilotReport);
  Result.EndTic := -1;
  for LLine in AText.Replace(#13, '').Split([#10]) do
  begin
    if Trim(LLine) = '' then
      Continue;
    Result.Lines := Result.Lines + [Trim(LLine)];
    if LLine.StartsWith(COMPLETE_PREFIX) then
    begin
      Result.Completed := True;
      Result.EndTic := StrToIntDef(Trim(Copy(LLine, Length(COMPLETE_PREFIX) + 1, MaxInt)), -1);
    end
    else if LLine.StartsWith(STOPPED_PREFIX) then
      Result.EndTic := StrToIntDef(Trim(Copy(LLine, Length(STOPPED_PREFIX) + 1, MaxInt)), -1);
  end;
end;

end.
