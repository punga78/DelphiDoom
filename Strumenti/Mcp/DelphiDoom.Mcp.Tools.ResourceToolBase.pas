{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - base of the tools that import and export resources }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.ResourceToolBase;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>
  ///   What the resource tools share: the input file or the inline data of an import, the palette,
  ///   the lump of an export, its output file or inline data, and putting a lump in a WAD of the
  ///   workspace (made when it does not exist). Every path passes through the workspace
  /// </summary>
  TMcpResourceToolBase = class abstract(TMcpWadToolBase)
  strict private
    /// <summary>
    ///   Puts the lumps in the WAD "path" (a new PWAD when it does not exist) one after the other
    ///   and writes it; the multiple lumps of PutLumps are never in a namespace, so no index moves
    /// </summary>
    function PlaceLumps(const AArguments: TJSONObject; const ANames: TArray<string>;
      const AData: TArray<TBytes>; ANamespace: TMcpLumpNamespace; out ALumpCount: Integer;
      out AFullPath: string): TArray<TMcpLumpPlacement>;
  strict protected
    /// <summary>
    ///   The bytes of the argument "source" (a file to read) or of one of "text", "hex", "base64";
    ///   EMcpToolException when none or two are given or the data are larger than MCP_MAX_WRITE_BYTES
    /// </summary>
    function ReadInput(const AArguments: TJSONObject): TBytes;
    /// <summary>
    ///   The palette of the arguments: the PLAYPAL of "paletteWad" (read), or else the palette of
    ///   the game "palette" (doom when absent)
    /// </summary>
    function ReadPalette(const AArguments: TJSONObject): TBytes;
    /// <summary>
    ///   The lump of the WAD "path" (read) the arguments name: "index", or else the last lump
    ///   called "name"; ALumpName is its name
    /// </summary>
    function ReadSourceLump(const AArguments: TJSONObject; out ALumpName: string): TBytes;
    /// <summary>
    ///   Writes ABytes to the file "output" of the workspace and, when "returnData" is true, adds
    ///   them as "base64" to AResult; EMcpToolException when neither is asked
    /// </summary>
    procedure WriteOutput(const AArguments: TJSONObject; const ABytes: TBytes; const AResult: TJSONObject);
    /// <summary>
    ///   Puts the lump AName with AData in the WAD "path" of the workspace (a new PWAD when the file
    ///   does not exist) and adds path, name, index, action, size, lumpCount and markersAdded to AResult
    /// </summary>
    procedure PutLump(const AArguments: TJSONObject; const AName: string; const AData: TBytes;
      ANamespace: TMcpLumpNamespace; const AResult: TJSONObject);
    /// <summary>
    ///   Puts the lumps ANames with AData (outside any namespace) in the WAD "path" and adds path,
    ///   lumps (name, index, action, size of each) and lumpCount to AResult
    /// </summary>
    procedure PutLumps(const AArguments: TJSONObject; const ANames: TArray<string>; const AData: TArray<TBytes>;
      const AResult: TJSONObject);
    /// <summary>The names of the palettes of the games, for the schemas</summary>
    class function PaletteNamesJson: string; static;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Wad.Types,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LumpData,
  DelphiDoom.Mcp.LumpPlacer,
  DelphiDoom.Mcp.PaletteColors;

const
  ARGUMENT_SOURCE = 'source';
  ARGUMENT_PATH = 'path';
  ARGUMENT_PALETTE = 'palette';
  ARGUMENT_PALETTE_WAD = 'paletteWad';
  ARGUMENT_OUTPUT = 'output';
  ARGUMENT_RETURN_DATA = 'returnData';
  DEFAULT_PALETTE = 'doom';
  PLAYPAL_NAME = 'PLAYPAL';

resourcestring
  SNoInput = 'Give "source" (a file of the workspace or of a read-only folder) or the data in text, hex or base64';
  STwoInputs = 'Give "source" or the data in text, hex or base64, not both';
  SInputTooLarge = 'The file "%s" is larger than %d bytes';
  SInputMissing = 'The file "%s" does not exist';
  SNoPlaypal = 'The WAD "%s" has no PLAYPAL';
  SNoOutput = 'Give "output" (a file of the workspace) or "returnData": true';
  SOutputTooLarge = 'The data are %d bytes: returnData gives at most %d, write them to "output"';
  SNoSelection = 'Give "index" or "name" of the lump';
  SBadLumpIndex = 'The WAD has %d lumps: index must be from 0 to %d';
  SNoLumpNamed = 'The WAD has no lump "%s"';

{ TMcpResourceToolBase }

function TMcpResourceToolBase.ReadInput(const AArguments: TJSONObject): TBytes;
var
  LInline: TBytes;
  LFullPath: string;
begin
  LInline := nil;
  if Assigned(AArguments) then
    LInline := TMcpLumpData.Decode(AArguments, MCP_MAX_WRITE_BYTES);
  if not TMcpArguments.Has(AArguments, ARGUMENT_SOURCE) then
  begin
    if Length(LInline) = 0 then
      raise EMcpToolException.Create(SNoInput);
    Exit(LInline);
  end;
  if Length(LInline) > 0 then
    raise EMcpToolException.Create(STwoInputs);
  LFullPath := Workspace.ResolveForRead(TMcpArguments.RequireString(AArguments, ARGUMENT_SOURCE));
  if not TFile.Exists(LFullPath) then
    raise EMcpToolException.CreateFmt(SInputMissing, [Workspace.DisplayPath(LFullPath)]);
  if TFile.GetSize(LFullPath) > MCP_MAX_WRITE_BYTES then
    raise EMcpToolException.CreateFmt(SInputTooLarge, [Workspace.DisplayPath(LFullPath), MCP_MAX_WRITE_BYTES]);
  Result := TFile.ReadAllBytes(LFullPath);
end;

function TMcpResourceToolBase.ReadPalette(const AArguments: TJSONObject): TBytes;
var
  LFullPath: string;
  LSource: IWadSource;
  LIndex: Integer;
begin
  if not TMcpArguments.Has(AArguments, ARGUMENT_PALETTE_WAD) then
    Exit(TMcpPaletteColors.FromGame(TMcpArguments.OptionalString(AArguments, ARGUMENT_PALETTE, DEFAULT_PALETTE)));
  LFullPath := Workspace.ResolveForRead(TMcpArguments.RequireString(AArguments, ARGUMENT_PALETTE_WAD));
  LSource := WadLibrary.Open(LFullPath);
  for LIndex := LSource.Count - 1 downto 0 do
    if SameText(LSource.Entries[LIndex].Name, PLAYPAL_NAME) then
      Exit(TMcpPaletteColors.FromPlaypal(LSource.ReadEntry(LIndex)));
  raise EMcpToolException.CreateFmt(SNoPlaypal, [Workspace.DisplayPath(LFullPath)]);
end;

function TMcpResourceToolBase.ReadSourceLump(const AArguments: TJSONObject; out ALumpName: string): TBytes;
var
  LFullPath: string;
  LSource: IWadSource;
  LIndex: Integer;
  LName: string;
begin
  LSource := OpenForRead(AArguments, LFullPath);
  if TMcpArguments.Has(AArguments, 'index') then
  begin
    LIndex := TMcpArguments.OptionalInteger(AArguments, 'index', 0, 0, MaxInt);
    if LIndex >= LSource.Count then
      raise EMcpToolException.CreateFmt(SBadLumpIndex, [LSource.Count, LSource.Count - 1]);
  end
  else
  begin
    if not TMcpArguments.Has(AArguments, 'name') then
      raise EMcpToolException.Create(SNoSelection);
    LName := TMcpArguments.RequireString(AArguments, 'name');
    LIndex := LSource.Count - 1;
    while (LIndex >= 0) and not SameText(LSource.Entries[LIndex].Name, LName) do
      Dec(LIndex);
    if LIndex < 0 then
      raise EMcpToolException.CreateFmt(SNoLumpNamed, [LName]);
  end;
  ALumpName := LSource.Entries[LIndex].Name;
  Result := LSource.ReadEntry(LIndex);
end;

procedure TMcpResourceToolBase.WriteOutput(const AArguments: TJSONObject; const ABytes: TBytes;
  const AResult: TJSONObject);
var
  LReturn: Boolean;
  LFullPath: string;
begin
  LReturn := TMcpArguments.OptionalBoolean(AArguments, ARGUMENT_RETURN_DATA, False);
  if not TMcpArguments.Has(AArguments, ARGUMENT_OUTPUT) and not LReturn then
    raise EMcpToolException.Create(SNoOutput);
  if LReturn and (Length(ABytes) > MCP_MAX_READ_BYTES) then
    raise EMcpToolException.CreateFmt(SOutputTooLarge, [Length(ABytes), MCP_MAX_READ_BYTES]);
  if TMcpArguments.Has(AArguments, ARGUMENT_OUTPUT) then
  begin
    LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, ARGUMENT_OUTPUT));
    TFile.WriteAllBytes(LFullPath, ABytes);
    AResult.AddPair('output', Workspace.DisplayPath(LFullPath));
  end;
  AResult.AddPair('bytes', TJSONNumber.Create(Length(ABytes)));
  if LReturn then
    AResult.AddPair('base64', TMcpLumpData.Encode(ABytes, 'base64'));
end;

procedure TMcpResourceToolBase.PutLump(const AArguments: TJSONObject; const AName: string; const AData: TBytes;
  ANamespace: TMcpLumpNamespace; const AResult: TJSONObject);
var
  LPlacements: TArray<TMcpLumpPlacement>;
  LLumpCount: Integer;
  LFullPath: string;
begin
  LPlacements := PlaceLumps(AArguments, [AName], [AData], ANamespace, LLumpCount, LFullPath);
  AResult.AddPair('path', Workspace.DisplayPath(LFullPath));
  AResult.AddPair('name', AName);
  AResult.AddPair('index', TJSONNumber.Create(LPlacements[0].Index));
  AResult.AddPair('action', LPlacements[0].Action);
  AResult.AddPair('size', TJSONNumber.Create(Length(AData)));
  AResult.AddPair('lumpCount', TJSONNumber.Create(LLumpCount));
  AResult.AddPair('markersAdded', TJSONBool.Create(LPlacements[0].MarkersAdded));
end;

procedure TMcpResourceToolBase.PutLumps(const AArguments: TJSONObject; const ANames: TArray<string>;
  const AData: TArray<TBytes>; const AResult: TJSONObject);
var
  LPlacements: TArray<TMcpLumpPlacement>;
  LLumpCount: Integer;
  LFullPath: string;
  LLumps: TJSONArray;
  LLump: TJSONObject;
  LIndex: Integer;
begin
  LPlacements := PlaceLumps(AArguments, ANames, AData, TMcpLumpNamespace.None, LLumpCount, LFullPath);
  AResult.AddPair('path', Workspace.DisplayPath(LFullPath));
  LLumps := TJSONArray.Create;
  AResult.AddPair('lumps', LLumps);
  for LIndex := 0 to High(ANames) do
  begin
    LLump := TJSONObject.Create;
    LLumps.AddElement(LLump);
    LLump.AddPair('name', ANames[LIndex]);
    LLump.AddPair('index', TJSONNumber.Create(LPlacements[LIndex].Index));
    LLump.AddPair('action', LPlacements[LIndex].Action);
    LLump.AddPair('size', TJSONNumber.Create(Length(AData[LIndex])));
  end;
  AResult.AddPair('lumpCount', TJSONNumber.Create(LLumpCount));
end;

function TMcpResourceToolBase.PlaceLumps(const AArguments: TJSONObject; const ANames: TArray<string>;
  const AData: TArray<TBytes>; ANamespace: TMcpLumpNamespace; out ALumpCount: Integer;
  out AFullPath: string): TArray<TMcpLumpPlacement>;
var
  LBuilder: IWadBuilder;
  LIndex: Integer;
begin
  AFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, ARGUMENT_PATH));
  if TFile.Exists(AFullPath) then
    LBuilder := LoadForChange(AFullPath)
  else
    LBuilder := WadLibrary.CreateBuilder(TWadKind.PWad);
  SetLength(Result, Length(ANames));
  for LIndex := 0 to High(ANames) do
    Result[LIndex] := TMcpLumpPlacer.Put(LBuilder, ANames[LIndex], AData[LIndex], ANamespace);
  LBuilder.SaveToFile(AFullPath);
  ALumpCount := LBuilder.Count;
end;

class function TMcpResourceToolBase.PaletteNamesJson: string;
var
  LName: string;
begin
  Result := '';
  for LName in TMcpPaletteColors.GameNames do
  begin
    if Result <> '' then
      Result := Result + ',';
    Result := Result + '"' + LName + '"';
  end;
  Result := '[' + Result + ']';
end;

end.
