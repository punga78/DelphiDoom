{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the nodes of a map with glBSP in memory            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.GlbspNodeBuilder;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.NodeBuilder.Intf;

type
  /// <summary>
  ///   IMcpNodeBuilder over the Pascal port of glBSP (TGlbspWadBuilder of IdTech1\Glbsp), on
  ///   streams in memory: no file and no path reach glBSP. The map is built alone, in a WAD of
  ///   one level, with the normal nodes always built again (ForceNormal), so that an edited map
  ///   never keeps the nodes of its old geometry. The TIME line of the GL marker is the text
  ///   given to the constructor: the same map gives the same bytes
  /// </summary>
  TMcpGlbspNodeBuilder = class(TInterfacedObject, IMcpNodeBuilder)
  strict private
    FLibrary: IMcpWadLibrary;
    FTimeText: string;
    class function IsNodeLump(const AName: string): Boolean; static;
    class function IsGlbspLevelLump(const AName: string): Boolean; static;
    function RunGlbsp(const AInput: TBytes; out AMessages: TArray<string>): TBytes;
  public
    /// <summary>ALibrary writes and reads the WADs; ATimeText is the TIME line of the GL marker</summary>
    constructor Create(const ALibrary: IMcpWadLibrary; const ATimeText: string);
    /// <summary>Builds the nodes of one map</summary>
    function Build(const AMapName: string; const ALumps: TArray<TMcpLump>; AGlNodes: Boolean): TMcpNodeBuildResult;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Glbsp.Options,
  DelphiDoom.Glbsp.Wad.Types,
  DelphiDoom.Glbsp.Level.Types,
  DelphiDoom.Glbsp.Wad.Builder,
  DelphiDoom.Mcp.Types;

const
  // the level lumps glBSP knows (LEVEL_LUMPS of its document), in their order
  GLBSP_LEVEL_LUMPS: array[0..11] of string = ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS',
    'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP', 'BEHAVIOR', 'SCRIPTS');
  // what glBSP writes again: the old ones are dropped before it runs
  NODE_LUMPS: array[0..5] of string = ('SEGS', 'SSECTORS', 'NODES', 'REJECT', 'BLOCKMAP', 'ZNODES');
  GL_PREFIX = 'GL_';
  BUILD_WAD_NAME = 'nodes.wad';

resourcestring
  SBuildFailed = 'glBSP cannot build the nodes of %s: %s';

{ TMcpGlbspNodeBuilder }

constructor TMcpGlbspNodeBuilder.Create(const ALibrary: IMcpWadLibrary; const ATimeText: string);
begin
  inherited Create;
  if not Assigned(ALibrary) then
    raise EArgumentNilException.Create('ALibrary');
  FLibrary := ALibrary;
  FTimeText := ATimeText;
end;

class function TMcpGlbspNodeBuilder.IsNodeLump(const AName: string): Boolean;
var
  LName: string;
begin
  if SameText(Copy(AName, 1, Length(GL_PREFIX)), GL_PREFIX) then
    Exit(True);
  for LName in NODE_LUMPS do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

class function TMcpGlbspNodeBuilder.IsGlbspLevelLump(const AName: string): Boolean;
var
  LName: string;
begin
  for LName in GLBSP_LEVEL_LUMPS do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

function TMcpGlbspNodeBuilder.RunGlbsp(const AInput: TBytes; out AMessages: TArray<string>): TBytes;
var
  LOptions: TGlbspOptions;
  LBuilder: TGlbspWadBuilder;
  LInput: TBytesStream;
  LOutput: TBytesStream;
  LTimeText: string;
begin
  LOptions := TGlbspOptions.Default;
  LOptions.LoadAll := True;
  LOptions.ForceNormal := True;
  LTimeText := FTimeText;
  LBuilder := TGlbspWadBuilder.Create(LOptions);
  try
    LBuilder.TimeProvider :=
      function: string
      begin
        Result := LTimeText;
      end;
    LInput := TBytesStream.Create(AInput);
    try
      LOutput := TBytesStream.Create;
      try
        LBuilder.Build(LInput, LOutput);
        Result := Copy(LOutput.Bytes, 0, LOutput.Size);
      finally
        LOutput.Free;
      end;
    finally
      LInput.Free;
    end;
    AMessages := LBuilder.Messages.ToStringArray;
  finally
    LBuilder.Free;
  end;
end;

function TMcpGlbspNodeBuilder.Build(const AMapName: string; const ALumps: TArray<TMcpLump>;
  AGlNodes: Boolean): TMcpNodeBuildResult;
var
  LInput: IWadBuilder;
  LName: string;
  LLump: TMcpLump;
  LExtras: TArray<TMcpLump>;
  LOutput: IWadSource;
  LIndex: Integer;
  LMessages: TArray<string>;
  LBytes: TBytes;
begin
  Result := Default(TMcpNodeBuildResult);
  LInput := FLibrary.CreateBuilder(TWadKind.PWad);
  LInput.AddLump(AMapName, nil);
  // glBSP finds a level by THINGS, LINEDEFS, SIDEDEFS and VERTEXES right after the marker
  for LName in GLBSP_LEVEL_LUMPS do
    for LLump in ALumps do
      if SameText(LLump.Name, LName) and not IsNodeLump(LLump.Name) then
      begin
        LInput.AddLump(LLump.Name, LLump.Data);
        Break;
      end;
  for LLump in ALumps do
    if not IsGlbspLevelLump(LLump.Name) and not IsNodeLump(LLump.Name) then
      LExtras := LExtras + [LLump];

  try
    LBytes := RunGlbsp(LInput.ToBytes, LMessages);
  except
    on E: EGlbspWadException do
      raise EMcpToolException.CreateFmt(SBuildFailed, [AMapName, E.Message]);
    on E: EGlbspLevelException do
      raise EMcpToolException.CreateFmt(SBuildFailed, [AMapName, E.Message]);
    on E: EGlbspBuildException do
      raise EMcpToolException.CreateFmt(SBuildFailed, [AMapName, E.Message]);
  end;
  Result.Messages := LMessages;

  LOutput := FLibrary.OpenBytes(BUILD_WAD_NAME, LBytes);
  // the marker, the level lumps in the order of glBSP, then the GL marker and its lumps
  LIndex := 1;
  while (LIndex < LOutput.Count) and IsGlbspLevelLump(LOutput.Entries[LIndex].Name) do
  begin
    Result.MapLumps := Result.MapLumps + [TMcpLump.Create(UpperCase(LOutput.Entries[LIndex].Name),
      LOutput.ReadEntry(LIndex))];
    Inc(LIndex);
  end;
  Result.MapLumps := Result.MapLumps + LExtras;
  if AGlNodes then
    while LIndex < LOutput.Count do
    begin
      Result.GlLumps := Result.GlLumps + [TMcpLump.Create(UpperCase(LOutput.Entries[LIndex].Name),
        LOutput.ReadEntry(LIndex))];
      Inc(LIndex);
    end;
end;

end.
