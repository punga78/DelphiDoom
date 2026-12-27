{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool level_create                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.LevelCreate;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.LevelToolBase;

type
  /// <summary>
  ///   level_create: a map from a description in JSON (rooms as polygons, lines on their walls,
  ///   things), turned into the binary format of Doom or Hexen, with nodes, REJECT and BLOCKMAP
  ///   by glBSP, written in a WAD of the workspace and checked
  /// </summary>
  TMcpLevelCreateTool = class(TMcpLevelToolBase)
  strict protected
    /// <summary>Builds, writes and checks the map</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>level_create</summary>
    function GetName: string; override;
    /// <summary>What level_create does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, map, game, update, overwrite, glNodes, defaults, sectors, lines, things, behavior }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelDescription.Types,
  DelphiDoom.Mcp.LevelDescriptionReader,
  DelphiDoom.Mcp.LevelCompiler,
  DelphiDoom.Mcp.LevelLumps,
  DelphiDoom.Mcp.LevelReportJson;

const
  SCHEMA_POINT = '{"type":"array","items":{"type":"integer"},"minItems":2,"maxItems":2}';
  SCHEMA_SIDE = '{"type":"object","properties":{"upper":{"type":"string"},"middle":{"type":"string"},' +
    '"lower":{"type":"string"},"offsetX":{"type":"integer"},"offsetY":{"type":"integer"}},' +
    '"additionalProperties":false}';
  SCHEMA_ARGS = '{"type":"array","items":{"type":"integer","minimum":0,"maximum":255},"maxItems":5}';
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD relative to the workspace"},' +
    '"map":{"type":"string","description":"Map marker, such as MAP01 or E1M1"},' +
    '"game":{"type":"string","enum":["doom","heretic","hexen","strife"],' +
    '"description":"Default doom; hexen writes the Hexen format (args, tid, BEHAVIOR)"},' +
    '"update":{"type":"boolean","description":"Put the map in the existing WAD, replacing a map ' +
    'with the same name and keeping the other lumps (default false)"},' +
    '"overwrite":{"type":"boolean","description":"Replace an existing file with a new WAD (default false)"},' +
    '"glNodes":{"type":"boolean","description":"Write the GL nodes too (default true)"},' +
    '"defaults":{"type":"object","description":"For rooms that do not say: wall, floorTexture, ' +
    'ceilingTexture, light (160), floorHeight (0), ceilingHeight (128)","properties":{' +
    '"wall":{"type":"string"},"floorTexture":{"type":"string"},"ceilingTexture":{"type":"string"},' +
    '"light":{"type":"integer"},"floorHeight":{"type":"integer"},"ceilingHeight":{"type":"integer"}}},' +
    '"sectors":{"type":"array","minItems":1,"description":"Rooms: polygons of [x, y] corners in map ' +
    'units (either way round). Rooms that share a stretch of wall are joined by two-sided lines; a ' +
    'room inside another is a platform or a pit; a void room is a pillar","items":{"type":"object",' +
    '"properties":{"id":{"type":"string"},"points":{"type":"array","minItems":3,"items":' + SCHEMA_POINT + '},' +
    '"void":{"type":"boolean"},"floorHeight":{"type":"integer"},"ceilingHeight":{"type":"integer"},' +
    '"floorTexture":{"type":"string"},"ceilingTexture":{"type":"string"},"wall":{"type":"string"},' +
    '"light":{"type":"integer"},"special":{"type":"integer"},"tag":{"type":"integer"}},' +
    '"required":["points"]}},' +
    '"lines":{"type":"array","description":"Properties of the walls on a segment: every wall that lies ' +
    'on from-to gets them; front is the side to the right going from -> to","items":{"type":"object",' +
    '"properties":{"from":' + SCHEMA_POINT + ',"to":' + SCHEMA_POINT + ',"special":{"type":"integer"},' +
    '"tag":{"type":"integer","description":"Doom"},"args":' + SCHEMA_ARGS + ',"flags":{"type":"integer"},' +
    '"activation":{"type":"string","enum":["cross","use","monster","impact","push","pcross"],' +
    '"description":"Hexen"},"repeat":{"type":"boolean","description":"Hexen"},' +
    '"front":' + SCHEMA_SIDE + ',"back":' + SCHEMA_SIDE + '},"required":["from","to"]}},' +
    '"things":{"type":"array","items":{"type":"object","properties":{"type":{"type":"integer"},' +
    '"x":{"type":"integer"},"y":{"type":"integer"},"angle":{"type":"integer"},"flags":{"type":"integer",' +
    '"description":"Default: every skill (Hexen: every class, single, coop and deathmatch)"},' +
    '"tid":{"type":"integer"},"z":{"type":"integer"},"special":{"type":"integer"},"args":' + SCHEMA_ARGS + '},' +
    '"required":["type","x","y"]}},' +
    '"behavior":{"type":"object","description":"Hexen: the BEHAVIOR lump as base64 or hex; default no scripts",' +
    '"properties":{"base64":{"type":"string"},"hex":{"type":"string"}}}},' +
    '"required":["path","map","sectors"],"additionalProperties":false}';

resourcestring
  SDescription = 'Creates a map from a structured description: rooms as polygons with heights, ' +
    'flats, light and wall texture; lines on their walls with specials, tags (Doom) or args ' +
    '(Hexen), flags and textures; things with type, position and angle. The server makes vertices, ' +
    'linedefs, sidedefs and sectors (two-sided lines where rooms meet, the textures of the steps), ' +
    'builds nodes, REJECT and BLOCKMAP with glBSP, writes the WAD in the workspace and returns the ' +
    'report of level_check on the result. Without update or overwrite the file must not exist.';
  SExists = 'The file "%s" exists: pass update true to put the map in it, or overwrite true to replace it';

{ TMcpLevelCreateTool }

function TMcpLevelCreateTool.GetName: string;
begin
  Result := 'level_create';
end;

function TMcpLevelCreateTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpLevelCreateTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpLevelCreateTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LMapName: string;
  LUpdate: Boolean;
  LDescription: TMcpLevelDescription;
  LCompiler: TMcpLevelCompiler;
  LMap: TMcpLevelMap;
  LBuild: TMcpNodeBuildResult;
  LBuilder: IWadBuilder;
  LMarker: Integer;
  LReport: TMcpLevelReport;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LMapName := CheckMapName(TMcpArguments.RequireString(AArguments, 'map'));
  LUpdate := TMcpArguments.OptionalBoolean(AArguments, 'update', False);
  if TFile.Exists(LFullPath) and not LUpdate and not TMcpArguments.OptionalBoolean(AArguments, 'overwrite', False) then
    raise EMcpToolException.CreateFmt(SExists, [Workspace.DisplayPath(LFullPath)]);

  LDescription := TMcpLevelDescriptionReader.Read(AArguments);
  LCompiler := TMcpLevelCompiler.Create;
  try
    LMap := LCompiler.Compile(LDescription);
  finally
    LCompiler.Free;
  end;
  LBuild := NodeBuilder.Build(LMapName, TMcpLevelLumps.Encode(LMap),
    TMcpArguments.OptionalBoolean(AArguments, 'glNodes', True));

  if LUpdate and TFile.Exists(LFullPath) then
    LBuilder := LoadForChange(LFullPath)
  else
    LBuilder := WadLibrary.CreateBuilder(TWadKind.PWad);
  LMarker := FindMap(LBuilder, LMapName);
  InstallMap(LBuilder, LMapName, LMarker, LBuild);
  TDirectory.CreateDirectory(ExtractFileDir(LFullPath));
  LBuilder.SaveToFile(LFullPath);
  LReport := CheckMap(LBuilder, LMapName, LDescription.Profile.Name);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('map', LMapName);
    Result.AddPair('game', LDescription.Profile.Name);
    Result.AddPair('format', TMcpLevelReportJson.FormatName(LMap.Format));
    Result.AddPair('replaced', TJSONBool.Create(LMarker >= 0));
    Result.AddPair('lumpCount', TJSONNumber.Create(LBuilder.Count));
    AddOutcome(Result, LBuild, LReport);
  except
    Result.Free;
    raise;
  end;
end;

end.
