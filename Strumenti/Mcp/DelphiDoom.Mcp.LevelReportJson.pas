{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the report of a map check as JSON                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelReportJson;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.JSON,
  DelphiDoom.Mcp.LevelCheck.Types;

type
  /// <summary>Writes a TMcpLevelReport as the JSON that level_check, level_create and level_edit give back</summary>
  TMcpLevelReportJson = class
  public
    /// <summary>
    ///   Adds to AObject: map, format, game, valid, errors, warnings, counts, hasNodes,
    ///   reachableSectors (when the walk was done) and issues
    /// </summary>
    class procedure Write(const AObject: TJSONObject; const AReport: TMcpLevelReport); static;
    /// <summary>The name of a format as the tools write it: unknown, doom, hexen, udmf</summary>
    class function FormatName(AFormat: TMcpLevelFormat): string; static;
  end;

implementation

const
  FORMAT_NAMES: array[TMcpLevelFormat] of string = ('unknown', 'doom', 'hexen', 'udmf');
  SEVERITY_NAMES: array[TMcpLevelSeverity] of string = ('error', 'warning');

{ TMcpLevelReportJson }

class function TMcpLevelReportJson.FormatName(AFormat: TMcpLevelFormat): string;
begin
  Result := FORMAT_NAMES[AFormat];
end;

class procedure TMcpLevelReportJson.Write(const AObject: TJSONObject; const AReport: TMcpLevelReport);
var
  LCounts: TJSONObject;
  LIssues: TJSONArray;
  LItem: TJSONObject;
  LIssue: TMcpLevelIssue;
begin
  AObject.AddPair('map', AReport.MapName);
  AObject.AddPair('format', FORMAT_NAMES[AReport.Format]);
  if AReport.Game <> '' then
    AObject.AddPair('game', AReport.Game);
  AObject.AddPair('valid', TJSONBool.Create(AReport.ErrorCount = 0));
  AObject.AddPair('errors', TJSONNumber.Create(AReport.ErrorCount));
  AObject.AddPair('warnings', TJSONNumber.Create(AReport.WarningCount));
  LCounts := TJSONObject.Create;
  AObject.AddPair('counts', LCounts);
  LCounts.AddPair('things', TJSONNumber.Create(AReport.ThingCount));
  LCounts.AddPair('linedefs', TJSONNumber.Create(AReport.LinedefCount));
  LCounts.AddPair('sidedefs', TJSONNumber.Create(AReport.SidedefCount));
  LCounts.AddPair('vertexes', TJSONNumber.Create(AReport.VertexCount));
  LCounts.AddPair('sectors', TJSONNumber.Create(AReport.SectorCount));
  AObject.AddPair('hasNodes', TJSONBool.Create(AReport.HasNodes));
  if AReport.ReachableSectors >= 0 then
    AObject.AddPair('reachableSectors', TJSONNumber.Create(AReport.ReachableSectors));
  LIssues := TJSONArray.Create;
  AObject.AddPair('issues', LIssues);
  for LIssue in AReport.Issues do
  begin
    LItem := TJSONObject.Create;
    LIssues.AddElement(LItem);
    LItem.AddPair('severity', SEVERITY_NAMES[LIssue.Severity]);
    LItem.AddPair('code', LIssue.Code);
    LItem.AddPair('message', LIssue.Message);
    if LIssue.ObjectIndex >= 0 then
      LItem.AddPair('object', TJSONNumber.Create(LIssue.ObjectIndex));
  end;
end;

end.
