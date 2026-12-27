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
  DelphiDoom.Blockmap.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>level_check: the report of TMcpLevelChecker on a map of a WAD</summary>
  TMcpLevelCheckTool = class(TMcpWadToolBase)
  strict private
    FBlockmapBuilder: IBlockmapBuilder;
    FBlockmapReader: IBlockmapLumpReader;
  strict protected
    /// <summary>Checks the map</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the blockmap builder and reader of the engine</summary>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const ABlockmapBuilder: IBlockmapBuilder; const ABlockmapReader: IBlockmapLumpReader);
    /// <summary>level_check</summary>
    function GetName: string; override;
    /// <summary>What level_check does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, map, game }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelChecker,
  DelphiDoom.Mcp.LevelReportJson;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD relative to the workspace"},' +
    '"map":{"type":"string","description":"Map marker, such as MAP01 or E1M1"},' +
    '"game":{"type":"string","enum":["doom","heretic","hexen","strife"],' +
    '"description":"Numbers of keys, doors and exits; default doom for Doom maps, hexen for Hexen maps"}},' +
    '"required":["path","map"],"additionalProperties":false}';

resourcestring
  SDescription = 'Checks a map of a WAD without running the game: required lumps, sizes, ' +
    'vertex/side/sector indices, front sides, two-sided flags, a player 1 start, things ' +
    'outside the map, sector heights, nodes, the blockmap and an exit line; with valid indices ' +
    'also sectors that do not close, one-sided lines facing away from their sector, missing ' +
    'textures, things in no skill, and a walk from the start (step 24, height 56, doors, lifts, ' +
    'teleports, keys) that reports an exit, keys or locked lines that cannot be reached. ' +
    '"valid" is true when there are no errors; warnings do not stop the engine.';

{ TMcpLevelCheckTool }

constructor TMcpLevelCheckTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const ABlockmapBuilder: IBlockmapBuilder; const ABlockmapReader: IBlockmapLumpReader);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(ABlockmapBuilder) then
    raise EArgumentNilException.Create('ABlockmapBuilder');
  if not Assigned(ABlockmapReader) then
    raise EArgumentNilException.Create('ABlockmapReader');
  FBlockmapBuilder := ABlockmapBuilder;
  FBlockmapReader := ABlockmapReader;
end;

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
begin
  LMap := TMcpArguments.RequireString(AArguments, 'map');
  LSource := OpenForRead(AArguments, LFullPath);
  LChecker := TMcpLevelChecker.Create(FBlockmapBuilder, FBlockmapReader);
  try
    LReport := LChecker.Check(LSource, LMap, TMcpArguments.OptionalString(AArguments, 'game', ''));
  finally
    LChecker.Free;
  end;

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    TMcpLevelReportJson.Write(Result, LReport);
  except
    Result.Free;
    raise;
  end;
end;

end.
