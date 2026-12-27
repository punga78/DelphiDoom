{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool defs_edit                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.DefsEdit;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.DefinitionChecker.Intf,
  DelphiDoom.Mcp.Tools.ResourceToolBase;

type
  /// <summary>
  ///   defs_edit: checks a text of definitions (DEHACKED, UMAPINFO, ACTORDEF, DECORATE) and puts it
  ///   in its lump of a WAD of the workspace, replacing the lump or adding to its end. A text with
  ///   warnings is not written unless "force" says so
  /// </summary>
  TMcpDefsEditTool = class(TMcpResourceToolBase)
  strict private
    FCheckers: TArray<IMcpDefinitionChecker>;
    function FindChecker(const AKind: string): IMcpDefinitionChecker;
    function LumpNamesOf(const AFullPath: string): TArray<string>;
    function ExistingText(const AFullPath, ALumpName: string): string;
    class function BytesToText(const ABytes: TBytes): string; static;
    class function TextToBytes(const AText: string): TBytes; static;
  strict protected
    /// <summary>Checks the text and writes the lump</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the checkers, one for each kind</summary>
    /// <exception cref="EArgumentNilException">A checker is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const ACheckers: TArray<IMcpDefinitionChecker>);
    /// <summary>defs_edit</summary>
    function GetName: string; override;
    /// <summary>What defs_edit does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, kind, text | source, game, mode, iwad, force }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.Arguments;

const
  DEFAULT_GAME = 'doom';
  MODE_REPLACE = 'replace';
  MODE_APPEND = 'append';
  MAX_WARNINGS = 200;
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD of the workspace that receives the lump (created as a PWAD ' +
    'when it does not exist)"},' +
    '"kind":{"enum":["dehacked","umapinfo","actordef","decorate"],"description":"The lump: DEHACKED, ' +
    'UMAPINFO (the MAPINFO of Doom, Heretic and Strife), ACTORDEF or DECORATE"},' +
    '"text":{"type":"string","description":"The text of the definitions"},' +
    '"source":{"type":"string","description":"A text file of the workspace or of a read-only folder, ' +
    'instead of text"},' +
    '"game":{"enum":["doom","heretic","hexen","strife"],"description":"The game, doom when not given"},' +
    '"mode":{"enum":["replace","append"],"description":"replace (default) the last lump of that name, or ' +
    'append the text to it; the whole lump is checked"},' +
    '"iwad":{"type":"string","description":"umapinfo: the IWAD whose lumps (musics) count as present"},' +
    '"force":{"type":"boolean","description":"Write the lump even with warnings"}},' +
    '"required":["path","kind"],"additionalProperties":false}';

resourcestring
  SDescription = 'Checks a text of definitions and puts it in its lump of a WAD: dehacked (DEHACKED, checked ' +
    'by the DEHACKED parser of the engine for the game), umapinfo (UMAPINFO, by the UMAPINFO parser of the ' +
    'engine with the map names of the game; musics must be lumps of the WAD or of "iwad"), actordef and ' +
    'decorate (ACTORDEF, DECORATE: only the shape is checked, braces, strings, comments, an ACTOR; the ' +
    'engine reports the rest when game_run loads the WAD). A text with warnings is written only with ' +
    '"force"; "written" says what happened.';
  SUnknownKind = 'The kind "%s" is not dehacked, umapinfo, actordef or decorate';
  SWrongGame = '%s is for %s, not for %s';
  SBadMode = 'The mode "%s" is not replace or append';
  SNotText = 'A text of definitions can not hold a byte 0';

{ TMcpDefsEditTool }

constructor TMcpDefsEditTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const ACheckers: TArray<IMcpDefinitionChecker>);
var
  LChecker: IMcpDefinitionChecker;
begin
  inherited Create(AWorkspace, ALibrary);
  for LChecker in ACheckers do
    if not Assigned(LChecker) then
      raise EArgumentNilException.Create('ACheckers');
  FCheckers := Copy(ACheckers);
end;

function TMcpDefsEditTool.GetName: string;
begin
  Result := 'defs_edit';
end;

function TMcpDefsEditTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpDefsEditTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpDefsEditTool.FindChecker(const AKind: string): IMcpDefinitionChecker;
var
  LChecker: IMcpDefinitionChecker;
begin
  for LChecker in FCheckers do
    if SameText(LChecker.GetKind, AKind) then
      Exit(LChecker);
  raise EMcpToolException.CreateFmt(SUnknownKind, [AKind]);
end;

class function TMcpDefsEditTool.BytesToText(const ABytes: TBytes): string;
var
  LIndex: Integer;
begin
  // a lump of text is 8 bit: one character for each byte, as the engine reads it
  SetLength(Result, Length(ABytes));
  for LIndex := 0 to High(ABytes) do
  begin
    if ABytes[LIndex] = 0 then
      raise EMcpToolException.Create(SNotText);
    Result[LIndex + 1] := Char(ABytes[LIndex]);
  end;
end;

class function TMcpDefsEditTool.TextToBytes(const AText: string): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
    Result[LIndex - 1] := Byte(Ord(AText[LIndex]) and $FF);
end;

function TMcpDefsEditTool.LumpNamesOf(const AFullPath: string): TArray<string>;
var
  LSource: IWadSource;
  LIndex: Integer;
begin
  Result := nil;
  if not TFile.Exists(AFullPath) then
    Exit;
  LSource := WadLibrary.Open(AFullPath);
  for LIndex := 0 to LSource.Count - 1 do
    Result := Result + [LSource.Entries[LIndex].Name];
end;

function TMcpDefsEditTool.ExistingText(const AFullPath, ALumpName: string): string;
var
  LSource: IWadSource;
  LIndex: Integer;
begin
  Result := '';
  if not TFile.Exists(AFullPath) then
    Exit;
  LSource := WadLibrary.Open(AFullPath);
  for LIndex := LSource.Count - 1 downto 0 do
    if SameText(LSource.Entries[LIndex].Name, ALumpName) then
      Exit(BytesToText(LSource.ReadEntry(LIndex)));
end;

function TMcpDefsEditTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LChecker: IMcpDefinitionChecker;
  LGame: string;
  LGames: string;
  LMode: string;
  LFullPath: string;
  LText: string;
  LExisting: string;
  LLumps: TArray<string>;
  LWarnings: TArray<string>;
  LWritten: Boolean;
  LArray: TJSONArray;
  LTarget: TJSONObject;
  LIndex: Integer;
begin
  LChecker := FindChecker(TMcpArguments.RequireString(AArguments, 'kind'));
  LGame := LowerCase(TMcpArguments.OptionalString(AArguments, 'game', DEFAULT_GAME));
  if IndexText(LGame, LChecker.GetGames) < 0 then
  begin
    LGames := string.Join(', ', LChecker.GetGames);
    raise EMcpToolException.CreateFmt(SWrongGame, [LChecker.GetLumpName, LGames, LGame]);
  end;
  LMode := LowerCase(TMcpArguments.OptionalString(AArguments, 'mode', MODE_REPLACE));
  if (LMode <> MODE_REPLACE) and (LMode <> MODE_APPEND) then
    raise EMcpToolException.CreateFmt(SBadMode, [LMode]);
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));

  LText := BytesToText(ReadInput(AArguments));
  if LMode = MODE_APPEND then
  begin
    LExisting := ExistingText(LFullPath, LChecker.GetLumpName);
    if LExisting <> '' then
      LText := LExisting.TrimRight + #13#10 + LText;
  end;
  LLumps := LumpNamesOf(LFullPath);
  if TMcpArguments.Has(AArguments, 'iwad') then
    LLumps := LLumps + LumpNamesOf(Workspace.ResolveForRead(TMcpArguments.RequireString(AArguments, 'iwad')));
  LWarnings := LChecker.Check(LText, LGame, LLumps);
  LWritten := (Length(LWarnings) = 0) or TMcpArguments.OptionalBoolean(AArguments, 'force', False);

  Result := TJSONObject.Create;
  try
    Result.AddPair('kind', LChecker.GetKind);
    Result.AddPair('lump', LChecker.GetLumpName);
    Result.AddPair('game', LGame);
    Result.AddPair('mode', LMode);
    Result.AddPair('valid', TJSONBool.Create(Length(LWarnings) = 0));
    Result.AddPair('warningCount', TJSONNumber.Create(Length(LWarnings)));
    LArray := TJSONArray.Create;
    Result.AddPair('warnings', LArray);
    for LIndex := 0 to High(LWarnings) do
      if LIndex < MAX_WARNINGS then
        LArray.Add(LWarnings[LIndex]);
    Result.AddPair('written', TJSONBool.Create(LWritten));
    if LWritten then
    begin
      LTarget := TJSONObject.Create;
      Result.AddPair('wad', LTarget);
      PutLump(AArguments, LChecker.GetLumpName, TextToBytes(LText), TMcpLumpNamespace.None, LTarget);
    end;
  except
    Result.Free;
    raise;
  end;
end;

end.
