{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool level_check                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.LevelCheck;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>level_check: the report of TMcpLevelChecker on a map of a WAD</summary>
  TMcpLevelCheckTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Checks the map</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>level_check</summary>
    function GetName: string; override;
    /// <summary>What level_check does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, map }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelChecker;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD relative to the workspace"},' +
    '"map":{"type":"string","description":"Map marker, such as MAP01 or E1M1"}},' +
    '"required":["path","map"],"additionalProperties":false}';
  FORMAT_NAMES: array[TMcpLevelFormat] of string = ('unknown', 'doom', 'hexen', 'udmf');
  SEVERITY_NAMES: array[TMcpLevelSeverity] of string = ('error', 'warning');

resourcestring
  SDescription = 'Checks a map of a WAD without running the game: required lumps, sizes, ' +
    'vertex/side/sector indices, front sides, two-sided flags, a player 1 start, things ' +
    'outside the map, sector heights, nodes and an exit line. "valid" is true when there are ' +
    'no errors; warnings do not stop the engine.';

{ TMcpLevelCheckTool }

function TMcpLevelCheckTool.GetName: string;
begin
  Result := 'level_check';
end;

function TMcpLevelCheckTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpLevelCheckTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpLevelCheckTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LMap: string;
  LSource: IWadSource;
  LChecker: TMcpLevelChecker;
  LReport: TMcpLevelReport;
  LCounts: TJSONObject;
  LIssues: TJSONArray;
  LItem: TJSONObject;
  LIssue: TMcpLevelIssue;
begin
  LMap := TMcpArguments.RequireString(AArguments, 'map');
  LSource := OpenForRead(AArguments, LFullPath);
  LChecker := TMcpLevelChecker.Create;
  try
    LReport := LChecker.Check(LSource, LMap);
  finally
    LChecker.Free;
  end;

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('map', LReport.MapName);
    Result.AddPair('format', FORMAT_NAMES[LReport.Format]);
    Result.AddPair('valid', TJSONBool.Create(LReport.ErrorCount = 0));
    Result.AddPair('errors', TJSONNumber.Create(LReport.ErrorCount));
    Result.AddPair('warnings', TJSONNumber.Create(LReport.WarningCount));
    LCounts := TJSONObject.Create;
    Result.AddPair('counts', LCounts);
    LCounts.AddPair('things', TJSONNumber.Create(LReport.ThingCount));
    LCounts.AddPair('linedefs', TJSONNumber.Create(LReport.LinedefCount));
    LCounts.AddPair('sidedefs', TJSONNumber.Create(LReport.SidedefCount));
    LCounts.AddPair('vertexes', TJSONNumber.Create(LReport.VertexCount));
    LCounts.AddPair('sectors', TJSONNumber.Create(LReport.SectorCount));
    Result.AddPair('hasNodes', TJSONBool.Create(LReport.HasNodes));
    LIssues := TJSONArray.Create;
    Result.AddPair('issues', LIssues);
    for LIssue in LReport.Issues do
    begin
      LItem := TJSONObject.Create;
      LIssues.AddElement(LItem);
      LItem.AddPair('severity', SEVERITY_NAMES[LIssue.Severity]);
      LItem.AddPair('code', LIssue.Code);
      LItem.AddPair('message', LIssue.Message);
      if LIssue.ObjectIndex >= 0 then
        LItem.AddPair('object', TJSONNumber.Create(LIssue.ObjectIndex));
    end;
  except
    Result.Free;
    raise;
  end;
end;

end.
