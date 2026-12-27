{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool level_edit                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.LevelEdit;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.LevelToolBase;

type
  /// <summary>
  ///   level_edit: changes things, sectors, lines and vertices of a map of a WAD of the workspace,
  ///   by index, then builds its nodes again, writes the WAD in its place and checks the map
  /// </summary>
  TMcpLevelEditTool = class(TMcpLevelToolBase)
  strict protected
    /// <summary>Edits, builds, writes and checks the map</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>level_edit</summary>
    function GetName: string; override;
    /// <summary>What level_edit does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, map, game, glNodes, operations }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.GameProfile.Types,
  DelphiDoom.Mcp.GameProfiles,
  DelphiDoom.Mcp.LevelLumps,
  DelphiDoom.Mcp.LevelEditor,
  DelphiDoom.Mcp.LevelReportJson;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"Existing WAD in the workspace"},' +
    '"map":{"type":"string","description":"Map marker, such as MAP01 or E1M1"},' +
    '"game":{"type":"string","enum":["doom","heretic","hexen","strife"],' +
    '"description":"Default doom for Doom maps, hexen for Hexen maps"},' +
    '"glNodes":{"type":"boolean","description":"Write the GL nodes too (default true)"},' +
    '"operations":{"type":"array","description":"Applied in order; an index is the one left by the ' +
    'operations before. add_thing {type, x, y, angle, flags, tid, z, special, args}; set_thing ' +
    '{index, fields of add_thing}; remove_thing {index}; set_sector {index, floorHeight, ' +
    'ceilingHeight, floorTexture, ceilingTexture, light, special, tag}; set_line {index, special, ' +
    'tag, args, flags, front, back} with front/back {upper, middle, lower, offsetX, offsetY}; ' +
    'move_vertex {index, x, y}","items":{"type":"object","properties":{"op":{"type":"string",' +
    '"enum":["add_thing","set_thing","remove_thing","set_sector","set_line","move_vertex"]},' +
    '"index":{"type":"integer","minimum":0}},"required":["op"]}}},' +
    '"required":["path","map","operations"],"additionalProperties":false}';

resourcestring
  SDescription = 'Edits a map of a WAD of the workspace with operations by index: add, change or ' +
    'remove things; change sectors (heights, flats, light, special, tag); change lines (special, ' +
    'tag or args, flags, side textures and offsets); move vertices. The nodes, REJECT and BLOCKMAP ' +
    'are built again with glBSP, which may add or drop vertices (split points), so vertex indices ' +
    'can change after an edit. Returns the report of level_check on the result. For new rooms ' +
    'use level_create with update true.';
  SNoMap = 'The WAD has no map "%s" (a marker followed by THINGS)';

{ TMcpLevelEditTool }

function TMcpLevelEditTool.GetName: string;
begin
  Result := 'level_edit';
end;

function TMcpLevelEditTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpLevelEditTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpLevelEditTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LMapName: string;
  LBuilder: IWadBuilder;
  LMarker: Integer;
  LLumps: TArray<TMcpLump>;
  LLump: TMcpLump;
  LEncoded: TArray<TMcpLump>;
  LMap: TMcpLevelMap;
  LProfile: TMcpGameProfile;
  LGame: string;
  LMoved: Boolean;
  LBuild: TMcpNodeBuildResult;
  LReport: TMcpLevelReport;
  LKnown: Boolean;
  LEncodedLump: TMcpLump;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LMapName := CheckMapName(TMcpArguments.RequireString(AArguments, 'map'));
  LBuilder := LoadForChange(LFullPath);
  LMarker := FindMap(LBuilder, LMapName);
  if LMarker < 0 then
    raise EMcpToolException.CreateFmt(SNoMap, [LMapName]);

  LLumps := ReadMapLumps(LBuilder, LMarker);
  LMap := TMcpLevelLumps.Decode(LLumps);
  LGame := TMcpArguments.OptionalString(AArguments, 'game', '');
  if LGame = '' then
    LProfile := TMcpGameProfiles.ForFormat(LMap.Format)
  else
    LProfile := TMcpGameProfiles.Find(LGame);
  LMoved := TMcpLevelEditor.Apply(LMap, TMcpArguments.OptionalArray(AArguments, 'operations'), LProfile);

  // the lumps the map model does not hold (SCRIPTS, DIALOGUE ...) go back as they were
  LEncoded := TMcpLevelLumps.Encode(LMap);
  for LLump in LLumps do
  begin
    LKnown := False;
    for LEncodedLump in LEncoded do
      if SameText(LEncodedLump.Name, LLump.Name) then
        LKnown := True;
    if not LKnown then
      LEncoded := LEncoded + [LLump];
  end;
  LBuild := NodeBuilder.Build(LMapName, LEncoded, TMcpArguments.OptionalBoolean(AArguments, 'glNodes', True));
  InstallMap(LBuilder, LMapName, LMarker, LBuild);
  LBuilder.SaveToFile(LFullPath);
  LReport := CheckMap(LBuilder, LMapName, LProfile.Name);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('map', LMapName);
    Result.AddPair('game', LProfile.Name);
    Result.AddPair('format', TMcpLevelReportJson.FormatName(LMap.Format));
    Result.AddPair('verticesMoved', TJSONBool.Create(LMoved));
    AddOutcome(Result, LBuild, LReport);
  except
    Result.Free;
    raise;
  end;
end;

end.
