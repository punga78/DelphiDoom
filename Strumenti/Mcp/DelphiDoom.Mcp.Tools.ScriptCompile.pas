{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool script_compile                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.ScriptCompile;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.ScriptCompiler.Intf,
  DelphiDoom.Mcp.Tools.ResourceToolBase;

type
  /// <summary>
  ///   script_compile: compiles an ACS or DDScript script and reports the errors with their line
  ///   (and column, when the compiler gives it). The code goes to a file, to a lump of a WAD or to
  ///   the BEHAVIOR of a map; a script that does not compile writes nothing
  /// </summary>
  TMcpScriptCompileTool = class(TMcpResourceToolBase)
  strict private
    FCompilers: TArray<IMcpScriptCompiler>;
    function FindCompiler(const ALanguage: string): IMcpScriptCompiler;
    function IncludeFolders(const AArguments: TJSONObject): TArray<string>;
    procedure WriteCode(const AArguments: TJSONObject; const ACode: TBytes; const AResult: TJSONObject);
    class procedure AddMessages(const AResult: TJSONObject; const AMessages: TArray<TMcpScriptMessage>); static;
  strict protected
    /// <summary>Compiles the script and writes the code</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the compilers, one for each language</summary>
    /// <exception cref="EArgumentNilException">A compiler is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const ACompilers: TArray<IMcpScriptCompiler>);
    /// <summary>script_compile</summary>
    function GetName: string; override;
    /// <summary>What script_compile does</summary>
    function GetDescription: string; override;
    /// <summary>{ language, source | text, game, includeFolders, output, path, map | lump }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LumpNames,
  DelphiDoom.Mcp.LevelLumpNames,
  DelphiDoom.Mcp.WorkspaceIncludes;

const
  LANGUAGE_ACS = 'acs';
  BEHAVIOR_NAME = 'BEHAVIOR';
  INLINE_SOURCE_NAME = 'script';
  KIND_NAMES: array[TMcpScriptMessageKind] of string = ('error', 'warning', 'hint', 'information');
  SCHEMA = '{"type":"object","properties":{' +
    '"language":{"enum":["acs","ddscript"],"description":"acs (the BEHAVIOR of Hexen maps, ACC) or ddscript ' +
    '(the Pascal Script of DelphiDoom, compiled by the ddc_<game>.dll beside the server)"},' +
    '"source":{"type":"string","description":"Script file of the workspace or of a read-only folder"},' +
    '"text":{"type":"string","description":"The text of the script, instead of source"},' +
    '"game":{"enum":["doom","heretic","hexen","strife"],"description":"The game of a ddscript script"},' +
    '"includeFolders":{"type":"array","items":{"type":"string"},"description":' +
    '"Folders where the #include files of an ACS script are looked for, after the folder of the script"},' +
    '"output":{"type":"string","description":"File of the workspace that receives the compiled code"},' +
    '"path":{"type":"string","description":"WAD of the workspace that receives the code (with map or lump)"},' +
    '"map":{"type":"string","description":"acs: replace the BEHAVIOR of this map of the WAD (a Hexen map)"},' +
    '"lump":{"type":"string","maxLength":8,"description":"Put the code in this lump of the WAD"}},' +
    '"required":["language"],"additionalProperties":false}';

resourcestring
  SDescription = 'Compiles a script and reports its errors with file, line and column (ACC gives the line ' +
    'only, and stops at the first error). acs: the object code of a BEHAVIOR lump; #include files are ' +
    'read from the folder of the script and from includeFolders, inside the workspace or a read-only ' +
    'folder. ddscript: the compiled code of DelphiDoom for a game, with the ddc_<game>.dll of the server; ' +
    'include directives are refused. The code goes to "output", to "lump" or to the BEHAVIOR of "map" of ' +
    'the WAD "path", only when the script compiles; "compiled" false is not a tool error.';
  SUnknownLanguage = 'The language "%s" is not acs or ddscript';
  SBadIncludeFolders = '"includeFolders" must be an array of strings';
  SNoGame = 'A %s script needs "game": %s';
  SGameNotUsed = 'An %s script has no "game"';
  SMapAndLump = 'Give "map" or "lump", not both';
  SNoTarget = 'Give "map" or "lump" with "path"';
  STargetWithoutPath = 'Give "path", the WAD that receives the code';
  SMapOnlyAcs = 'Only an ACS script is the BEHAVIOR of a map';
  SNoMap = 'The WAD has no map %s (a marker followed by THINGS)';
  SNotHexenMap = 'The map %s has no BEHAVIOR: it is a Doom map, make it with level_create and "format": "hexen"';

{ TMcpScriptCompileTool }

constructor TMcpScriptCompileTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const ACompilers: TArray<IMcpScriptCompiler>);
var
  LCompiler: IMcpScriptCompiler;
begin
  inherited Create(AWorkspace, ALibrary);
  for LCompiler in ACompilers do
    if not Assigned(LCompiler) then
      raise EArgumentNilException.Create('ACompilers');
  FCompilers := Copy(ACompilers);
end;

function TMcpScriptCompileTool.GetName: string;
begin
  Result := 'script_compile';
end;

function TMcpScriptCompileTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpScriptCompileTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpScriptCompileTool.FindCompiler(const ALanguage: string): IMcpScriptCompiler;
var
  LCompiler: IMcpScriptCompiler;
begin
  for LCompiler in FCompilers do
    if SameText(LCompiler.Language, ALanguage) then
      Exit(LCompiler);
  raise EMcpToolException.CreateFmt(SUnknownLanguage, [ALanguage]);
end;

function TMcpScriptCompileTool.IncludeFolders(const AArguments: TJSONObject): TArray<string>;
var
  LFolders: TJSONArray;
  LValue: TJSONValue;
  LSource: string;
begin
  Result := nil;
  if TMcpArguments.Has(AArguments, 'source') then
  begin
    // the folder of the script, as the client wrote it (relative to the workspace or full)
    LSource := TMcpArguments.RequireString(AArguments, 'source');
    Result := Result + [ExtractFilePath(LSource.Replace('/', '\'))];
  end
  else
    Result := Result + [''];
  LFolders := TMcpArguments.OptionalArray(AArguments, 'includeFolders');
  if Assigned(LFolders) then
    for LValue in LFolders do
    begin
      if not (LValue is TJSONString) or (LValue is TJSONNumber) then
        raise EMcpToolException.Create(SBadIncludeFolders);
      Result := Result + [TJSONString(LValue).Value];
    end;
end;

class procedure TMcpScriptCompileTool.AddMessages(const AResult: TJSONObject;
  const AMessages: TArray<TMcpScriptMessage>);
var
  LArray: TJSONArray;
  LItem: TJSONObject;
  LIndex: Integer;
  LErrors: Integer;
  LMessage: TMcpScriptMessage;
begin
  LErrors := 0;
  for LMessage in AMessages do
    if LMessage.Kind = TMcpScriptMessageKind.Error then
      Inc(LErrors);
  AResult.AddPair('errorCount', TJSONNumber.Create(LErrors));
  AResult.AddPair('messageCount', TJSONNumber.Create(Length(AMessages)));
  LArray := TJSONArray.Create;
  AResult.AddPair('messages', LArray);
  for LIndex := 0 to High(AMessages) do
  begin
    if LIndex >= MCP_MAX_SCRIPT_MESSAGES then
      Break;
    LItem := TJSONObject.Create;
    LArray.AddElement(LItem);
    LItem.AddPair('kind', KIND_NAMES[AMessages[LIndex].Kind]);
    if AMessages[LIndex].FileName <> '' then
      LItem.AddPair('file', AMessages[LIndex].FileName);
    if AMessages[LIndex].Line > 0 then
      LItem.AddPair('line', TJSONNumber.Create(AMessages[LIndex].Line));
    if AMessages[LIndex].Column > 0 then
      LItem.AddPair('column', TJSONNumber.Create(AMessages[LIndex].Column));
    LItem.AddPair('text', AMessages[LIndex].Text);
  end;
end;

procedure TMcpScriptCompileTool.WriteCode(const AArguments: TJSONObject; const ACode: TBytes;
  const AResult: TJSONObject);
var
  LFullPath: string;
  LMapName: string;
  LBuilder: IWadBuilder;
  LMarker: Integer;
  LLump: Integer;
  LTarget: TJSONObject;
  LOutputPath: string;
begin
  // every target is resolved, and the map looked for, before anything is written
  LOutputPath := '';
  if TMcpArguments.Has(AArguments, 'output') then
    LOutputPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'output'));
  LBuilder := nil;
  LLump := -1;
  LMapName := '';
  LFullPath := '';
  if TMcpArguments.Has(AArguments, 'map') then
  begin
    LMapName := TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'map'));
    LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
    LBuilder := LoadForChange(LFullPath);
    LMarker := TMcpLevelLumpNames.FindMap(LBuilder, LMapName);
    if LMarker < 0 then
      raise EMcpToolException.CreateFmt(SNoMap, [LMapName]);
    LLump := TMcpLevelLumpNames.FindMapLump(LBuilder, LMarker, BEHAVIOR_NAME);
    if LLump < 0 then
      raise EMcpToolException.CreateFmt(SNotHexenMap, [LMapName]);
  end
  else if TMcpArguments.Has(AArguments, 'lump') then
    Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));

  if LOutputPath <> '' then
  begin
    TFile.WriteAllBytes(LOutputPath, ACode);
    AResult.AddPair('output', Workspace.DisplayPath(LOutputPath));
  end;

  if TMcpArguments.Has(AArguments, 'lump') then
  begin
    LTarget := TJSONObject.Create;
    AResult.AddPair('wad', LTarget);
    PutLump(AArguments, TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'lump')), ACode,
      TMcpLumpNamespace.None, LTarget);
  end
  else if Assigned(LBuilder) then
  begin
    LBuilder.ReplaceLump(LLump, ACode);
    LBuilder.SaveToFile(LFullPath);
    LTarget := TJSONObject.Create;
    AResult.AddPair('wad', LTarget);
    LTarget.AddPair('path', Workspace.DisplayPath(LFullPath));
    LTarget.AddPair('map', LMapName);
    LTarget.AddPair('index', TJSONNumber.Create(LLump));
    LTarget.AddPair('name', BEHAVIOR_NAME);
    LTarget.AddPair('size', TJSONNumber.Create(Length(ACode)));
  end;
end;

function TMcpScriptCompileTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LLanguage: string;
  LCompiler: IMcpScriptCompiler;
  LGame: string;
  LGames: string;
  LName: string;
  LSourceName: string;
  LSource: TBytes;
  LCompiled: TMcpScriptResult;
begin
  LLanguage := LowerCase(TMcpArguments.RequireString(AArguments, 'language'));
  LCompiler := FindCompiler(LLanguage);
  LGame := TMcpArguments.OptionalString(AArguments, 'game', '');
  if (Length(LCompiler.GetGames) > 0) and (LGame = '') then
  begin
    LGames := '';
    for LName in LCompiler.GetGames do
      if LGames = '' then
        LGames := LName
      else
        LGames := LGames + ', ' + LName;
    raise EMcpToolException.CreateFmt(SNoGame, [LLanguage, LGames]);
  end;
  if (Length(LCompiler.GetGames) = 0) and (LGame <> '') then
    raise EMcpToolException.CreateFmt(SGameNotUsed, [LLanguage]);

  // the targets are checked before compiling: a call that can not write fails at once
  if TMcpArguments.Has(AArguments, 'map') and TMcpArguments.Has(AArguments, 'lump') then
    raise EMcpToolException.Create(SMapAndLump);
  if (TMcpArguments.Has(AArguments, 'map') or TMcpArguments.Has(AArguments, 'lump')) and
    not TMcpArguments.Has(AArguments, 'path') then
    raise EMcpToolException.Create(STargetWithoutPath);
  if TMcpArguments.Has(AArguments, 'path') and not TMcpArguments.Has(AArguments, 'map') and
    not TMcpArguments.Has(AArguments, 'lump') then
    raise EMcpToolException.Create(SNoTarget);
  if TMcpArguments.Has(AArguments, 'map') and (LLanguage <> LANGUAGE_ACS) then
    raise EMcpToolException.Create(SMapOnlyAcs);
  if TMcpArguments.Has(AArguments, 'map') then
    TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'map'));
  if TMcpArguments.Has(AArguments, 'lump') then
    TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'lump'));

  LSource := ReadInput(AArguments);
  if TMcpArguments.Has(AArguments, 'source') then
    LSourceName := ExtractFileName(TMcpArguments.RequireString(AArguments, 'source').Replace('/', '\'))
  else
    LSourceName := INLINE_SOURCE_NAME;
  LCompiled := LCompiler.Compile(LSourceName, LSource, LGame,
    TMcpWorkspaceIncludes.Create(Workspace, IncludeFolders(AArguments), MCP_MAX_WRITE_BYTES));

  Result := TJSONObject.Create;
  try
    Result.AddPair('language', LLanguage);
    Result.AddPair('compiled', TJSONBool.Create(LCompiled.Compiled));
    Result.AddPair('size', TJSONNumber.Create(Length(LCompiled.Code)));
    AddMessages(Result, LCompiled.Messages);
    if LCompiled.Compiled then
      WriteCode(AArguments, LCompiled.Code, Result);
  except
    Result.Free;
    raise;
  end;
end;

end.
