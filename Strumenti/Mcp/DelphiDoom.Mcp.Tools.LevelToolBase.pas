{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - base of the tools that write a map                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.LevelToolBase;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Blockmap.Intf,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.NodeBuilder.Intf,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>
  ///   What level_create and level_edit share: the node builder, the place of a map in a WAD,
  ///   putting a built map there in place of the old one, and the check of the result
  /// </summary>
  TMcpLevelToolBase = class abstract(TMcpWadToolBase)
  strict private
    FNodeBuilder: IMcpNodeBuilder;
    FBlockmapBuilder: IBlockmapBuilder;
    FBlockmapReader: IBlockmapLumpReader;
    class function IsLevelLump(const AName: string): Boolean; static;
  strict protected
    /// <summary>AName in upper case when it can be a map marker; EMcpToolException otherwise</summary>
    class function CheckMapName(const AName: string): string; static;
    /// <summary>The index of the last marker AMapName followed by THINGS, -1 when there is none</summary>
    class function FindMap(const ABuilder: IWadBuilder; const AMapName: string): Integer; static;
    /// <summary>
    ///   How many lumps follow the marker AMarker and belong to its map: the level lumps and the
    ///   GL nodes (GL_ marker and its lumps) right after them
    /// </summary>
    class function MapLumpCount(const ABuilder: IWadBuilder; AMarker: Integer): Integer; static;
    /// <summary>The lumps of the map at AMarker, without the GL nodes</summary>
    class function ReadMapLumps(const ABuilder: IWadBuilder; AMarker: Integer): TArray<TMcpLump>; static;
    /// <summary>
    ///   Puts the marker AMapName and the lumps of ABuild in ABuilder: in place of the map at
    ///   AMarker, or at the end when AMarker is -1
    /// </summary>
    class procedure InstallMap(const ABuilder: IWadBuilder; const AMapName: string; AMarker: Integer;
      const ABuild: TMcpNodeBuildResult); static;
    /// <summary>The report of level_check on the map AMapName of the WAD in ABuilder</summary>
    function CheckMap(const ABuilder: IWadBuilder; const AMapName, AGame: string): TMcpLevelReport;
    /// <summary>Adds the node messages and the check of the map to AResult</summary>
    class procedure AddOutcome(const AResult: TJSONObject; const ABuild: TMcpNodeBuildResult;
      const AReport: TMcpLevelReport); static;
    /// <summary>The node builder</summary>
    property NodeBuilder: IMcpNodeBuilder read FNodeBuilder;
  public
    /// <summary>The WAD tool dependencies, the node builder and the blockmap builder and reader of the check</summary>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const ANodeBuilder: IMcpNodeBuilder; const ABlockmapBuilder: IBlockmapBuilder;
      const ABlockmapReader: IBlockmapLumpReader);
  end;

implementation

uses
  DelphiDoom.Wad.Level.Types,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelChecker,
  DelphiDoom.Mcp.LevelReportJson;

const
  MAP_LUMP_NAMES: array[0..13] of string = ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS',
    'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP', 'BEHAVIOR', 'SCRIPTS', 'ZNODES', 'DIALOGUE');
  GL_PREFIX = 'GL_';
  // the GL marker of glBSP for a map whose name is longer than 5 characters
  GL_LONG_MARKER = 'GL_LEVEL';
  GL_LUMP_NAMES: array[0..4] of string = ('GL_VERT', 'GL_SEGS', 'GL_SSECT', 'GL_NODES', 'GL_PVS');
  CHECK_WAD_NAME = 'check.wad';
  MAP_NAME_CHARACTERS = ['A'..'Z', '0'..'9', '_'];

resourcestring
  SBadMapName = 'The map name "%s" is not valid: 1 to 8 letters, digits or _ (such as MAP01 or E1M1)';
  SMapNameIsLump = 'The map name "%s" is the name of a level lump';

{ TMcpLevelToolBase }

constructor TMcpLevelToolBase.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const ANodeBuilder: IMcpNodeBuilder; const ABlockmapBuilder: IBlockmapBuilder;
  const ABlockmapReader: IBlockmapLumpReader);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(ANodeBuilder) then
    raise EArgumentNilException.Create('ANodeBuilder');
  if not Assigned(ABlockmapBuilder) then
    raise EArgumentNilException.Create('ABlockmapBuilder');
  if not Assigned(ABlockmapReader) then
    raise EArgumentNilException.Create('ABlockmapReader');
  FNodeBuilder := ANodeBuilder;
  FBlockmapBuilder := ABlockmapBuilder;
  FBlockmapReader := ABlockmapReader;
end;

class function TMcpLevelToolBase.IsLevelLump(const AName: string): Boolean;
var
  LName: string;
begin
  for LName in MAP_LUMP_NAMES do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

class function TMcpLevelToolBase.CheckMapName(const AName: string): string;
var
  LCharacter: Char;
begin
  Result := UpperCase(AName);
  if (Length(Result) = 0) or (Length(Result) > 8) then
    raise EMcpToolException.CreateFmt(SBadMapName, [AName]);
  for LCharacter in Result do
    if not CharInSet(LCharacter, MAP_NAME_CHARACTERS) then
      raise EMcpToolException.CreateFmt(SBadMapName, [AName]);
  if IsLevelLump(Result) or SameText(Copy(Result, 1, Length(GL_PREFIX)), GL_PREFIX) then
    raise EMcpToolException.CreateFmt(SMapNameIsLump, [AName]);
end;

class function TMcpLevelToolBase.FindMap(const ABuilder: IWadBuilder; const AMapName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := ABuilder.Count - 2 downto 0 do
    if SameText(ABuilder.LumpNames[LIndex], AMapName) and
      SameText(ABuilder.LumpNames[LIndex + 1], LEVEL_LUMP_THINGS) then
      Exit(LIndex);
  Result := -1;
end;

class function TMcpLevelToolBase.MapLumpCount(const ABuilder: IWadBuilder; AMarker: Integer): Integer;
var
  LIndex: Integer;
  LMapName: string;
  LName: string;
  LGlLump: Boolean;
begin
  LMapName := ABuilder.LumpNames[AMarker];
  LIndex := AMarker + 1;
  while (LIndex < ABuilder.Count) and IsLevelLump(ABuilder.LumpNames[LIndex]) do
    Inc(LIndex);
  // the GL nodes of glBSP: GL_<map> (or GL_LEVEL for long names) and its lumps
  if (LIndex < ABuilder.Count) and (SameText(ABuilder.LumpNames[LIndex], GL_PREFIX + LMapName) or
    SameText(ABuilder.LumpNames[LIndex], GL_LONG_MARKER)) then
  begin
    Inc(LIndex);
    repeat
      LGlLump := False;
      if LIndex < ABuilder.Count then
        for LName in GL_LUMP_NAMES do
          if SameText(ABuilder.LumpNames[LIndex], LName) then
            LGlLump := True;
      if LGlLump then
        Inc(LIndex);
    until not LGlLump;
  end;
  Result := LIndex - AMarker - 1;
end;

class function TMcpLevelToolBase.ReadMapLumps(const ABuilder: IWadBuilder; AMarker: Integer): TArray<TMcpLump>;
var
  LIndex: Integer;
begin
  Result := nil;
  LIndex := AMarker + 1;
  while (LIndex < ABuilder.Count) and IsLevelLump(ABuilder.LumpNames[LIndex]) do
  begin
    Result := Result + [TMcpLump.Create(ABuilder.LumpNames[LIndex], ABuilder.LumpData[LIndex])];
    Inc(LIndex);
  end;
end;

class procedure TMcpLevelToolBase.InstallMap(const ABuilder: IWadBuilder; const AMapName: string;
  AMarker: Integer; const ABuild: TMcpNodeBuildResult);
var
  LCount: Integer;
  LIndex: Integer;
  LPosition: Integer;
  LLump: TMcpLump;
begin
  if AMarker < 0 then
    LPosition := ABuilder.Count
  else
  begin
    LPosition := AMarker;
    LCount := MapLumpCount(ABuilder, AMarker);
    for LIndex := 0 to LCount do
      ABuilder.DeleteLump(AMarker);
  end;
  ABuilder.InsertLump(LPosition, AMapName, nil);
  Inc(LPosition);
  for LLump in ABuild.MapLumps do
  begin
    ABuilder.InsertLump(LPosition, LLump.Name, LLump.Data);
    Inc(LPosition);
  end;
  for LLump in ABuild.GlLumps do
  begin
    ABuilder.InsertLump(LPosition, LLump.Name, LLump.Data);
    Inc(LPosition);
  end;
end;

function TMcpLevelToolBase.CheckMap(const ABuilder: IWadBuilder; const AMapName, AGame: string): TMcpLevelReport;
var
  LChecker: TMcpLevelChecker;
begin
  LChecker := TMcpLevelChecker.Create(FBlockmapBuilder, FBlockmapReader);
  try
    Result := LChecker.Check(WadLibrary.OpenBytes(CHECK_WAD_NAME, ABuilder.ToBytes), AMapName, AGame);
  finally
    LChecker.Free;
  end;
end;

class procedure TMcpLevelToolBase.AddOutcome(const AResult: TJSONObject; const ABuild: TMcpNodeBuildResult;
  const AReport: TMcpLevelReport);
var
  LMessages: TJSONArray;
  LMessage: string;
  LCheck: TJSONObject;
begin
  LMessages := TJSONArray.Create;
  AResult.AddPair('nodeMessages', LMessages);
  for LMessage in ABuild.Messages do
    LMessages.Add(LMessage);
  AResult.AddPair('glNodes', TJSONBool.Create(Length(ABuild.GlLumps) > 0));
  LCheck := TJSONObject.Create;
  AResult.AddPair('check', LCheck);
  TMcpLevelReportJson.Write(LCheck, AReport);
end;

end.
