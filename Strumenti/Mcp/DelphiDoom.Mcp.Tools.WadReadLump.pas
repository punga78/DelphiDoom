{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_read_lump                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadReadLump;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_read_lump: the bytes of a lump as text, hex or base64, at most 1 MiB a call</summary>
  TMcpWadReadLumpTool = class(TMcpWadToolBase)
  strict private
    class function FindLump(const ASource: IWadSource; const AArguments: TJSONObject): Integer; static;
  strict protected
    /// <summary>Reads a piece of a lump</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_read_lump</summary>
    function GetName: string; override;
    /// <summary>What wad_read_lump does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name | index, format, offset, length }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LumpData;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD relative to the workspace"},' +
    '"name":{"type":"string","description":"Lump name; the last lump with that name is read"},' +
    '"index":{"type":"integer","minimum":0,"description":"Lump index, instead of name"},' +
    '"format":{"type":"string","enum":["text","hex","base64"],"description":"Default hex"},' +
    '"offset":{"type":"integer","minimum":0,"description":"First byte (default 0)"},' +
    '"length":{"type":"integer","minimum":0,"maximum":1048576,"description":"Bytes (default 4096)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Reads the bytes of a lump of a WAD, by name or index, as text (one character ' +
    'per byte), hex or base64. At most 1 MiB per call: use offset and length for larger lumps; ' +
    '"truncated" says that bytes follow.';
  SNameOrIndex = 'Give either "name" or "index" of the lump';
  SNoLumpNamed = 'The WAD has no lump named "%s"';
  SNoLumpIndex = 'The WAD has %d lumps: index %d does not exist';
  SBadFormat = 'Unknown format "%s": use text, hex or base64';

{ TMcpWadReadLumpTool }

function TMcpWadReadLumpTool.GetName: string;
begin
  Result := 'wad_read_lump';
end;

function TMcpWadReadLumpTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadReadLumpTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

class function TMcpWadReadLumpTool.FindLump(const ASource: IWadSource; const AArguments: TJSONObject): Integer;
var
  LName: string;
  LIndex: Integer;
begin
  if TMcpArguments.Has(AArguments, 'name') = TMcpArguments.Has(AArguments, 'index') then
    raise EMcpToolException.Create(SNameOrIndex);
  if TMcpArguments.Has(AArguments, 'index') then
  begin
    Result := TMcpArguments.OptionalInteger(AArguments, 'index', 0, 0, MaxInt);
    if Result >= ASource.Count then
      raise EMcpToolException.CreateFmt(SNoLumpIndex, [ASource.Count, Result]);
    Exit;
  end;
  LName := TMcpArguments.RequireString(AArguments, 'name');
  for LIndex := ASource.Count - 1 downto 0 do
    if SameText(ASource.Entries[LIndex].Name, LName) then
      Exit(LIndex);
  raise EMcpToolException.CreateFmt(SNoLumpNamed, [LName]);
end;

function TMcpWadReadLumpTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LSource: IWadSource;
  LIndex: Integer;
  LFormat: string;
  LOffset: Integer;
  LLength: Integer;
  LBytes: TBytes;
  LPiece: TBytes;
begin
  LFormat := TMcpArguments.OptionalString(AArguments, 'format', 'hex');
  if not TMcpLumpData.IsFormat(LFormat) then
    raise EMcpToolException.CreateFmt(SBadFormat, [LFormat]);
  LOffset := TMcpArguments.OptionalInteger(AArguments, 'offset', 0, 0, MaxInt);
  LLength := TMcpArguments.OptionalInteger(AArguments, 'length', MCP_DEFAULT_READ_BYTES, 0,
    MCP_MAX_READ_BYTES);
  LSource := OpenForRead(AArguments, LFullPath);
  LIndex := FindLump(LSource, AArguments);
  LBytes := LSource.ReadEntry(LIndex);
  if LOffset > Length(LBytes) then
    LOffset := Length(LBytes);
  if LLength > Length(LBytes) - LOffset then
    LLength := Length(LBytes) - LOffset;
  LPiece := Copy(LBytes, LOffset, LLength);
  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('index', TJSONNumber.Create(LIndex));
    Result.AddPair('name', LSource.Entries[LIndex].Name);
    Result.AddPair('size', TJSONNumber.Create(Length(LBytes)));
    Result.AddPair('offset', TJSONNumber.Create(LOffset));
    Result.AddPair('length', TJSONNumber.Create(LLength));
    Result.AddPair('truncated', TJSONBool.Create(LOffset + LLength < Length(LBytes)));
    Result.AddPair('format', LFormat);
    Result.AddPair('data', TMcpLumpData.Encode(LPiece, LFormat));
  except
    Result.Free;
    raise;
  end;
end;

end.
