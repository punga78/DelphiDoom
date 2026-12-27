{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool image_export                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.ImageExport;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.ImageConverter.Intf,
  DelphiDoom.Mcp.Tools.ResourceToolBase;

type
  /// <summary>image_export: a patch, sprite or flat of a WAD (also an IWAD of a read-only folder) as a PNG</summary>
  TMcpImageExportTool = class(TMcpResourceToolBase)
  strict private
    FConverter: IMcpImageConverter;
  strict protected
    /// <summary>Reads the lump and writes the PNG</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the image converter</summary>
    /// <exception cref="EArgumentNilException">AConverter is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AConverter: IMcpImageConverter);
    /// <summary>image_export</summary>
    function GetName: string; override;
    /// <summary>What image_export does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name | index, kind, palette | paletteWad, output, returnData }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.Resource.Types;

const
  KIND_AUTO = 'auto';
  KIND_PATCH = 'patch';
  KIND_FLAT = 'flat';
  SCHEMA_START = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD to read (workspace or read-only folder)"},' +
    '"name":{"type":"string","description":"The last lump with this name"},' +
    '"index":{"type":"integer","minimum":0},' +
    '"kind":{"enum":["auto","patch","flat"],"description":' +
    '"auto (default): a patch when the lump has the form of one, otherwise a flat"},' +
    '"palette":{"enum":';
  SCHEMA_END = ',"description":"Palette of a game (default doom)"},' +
    '"paletteWad":{"type":"string","description":"WAD whose PLAYPAL gives the palette, instead of palette"},' +
    '"output":{"type":"string","description":"PNG file of the workspace to write"},' +
    '"returnData":{"type":"boolean","description":"Also give the PNG in base64 (at most 1 MiB)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Writes a patch, sprite or flat of a WAD as a PNG, with the palette of a game or the ' +
    'PLAYPAL of a WAD. A patch is RGBA (alpha 0 where it is transparent) and its offsets are in the ' +
    'result; a flat is a palette PNG with the 256 colors, so image_import gives back the same lump. ' +
    'Give "output" or "returnData".';
  SBadKind = 'The kind "%s" is not auto, patch or flat';

{ TMcpImageExportTool }

constructor TMcpImageExportTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AConverter: IMcpImageConverter);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  FConverter := AConverter;
end;

function TMcpImageExportTool.GetName: string;
begin
  Result := 'image_export';
end;

function TMcpImageExportTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpImageExportTool.GetInputSchema: string;
begin
  Result := SCHEMA_START + PaletteNamesJson + SCHEMA_END;
end;

function TMcpImageExportTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LKind: string;
  LLumpName: string;
  LLump: TBytes;
  LPalette: TBytes;
  LImage: TMcpExportedImage;
begin
  LKind := LowerCase(TMcpArguments.OptionalString(AArguments, 'kind', KIND_AUTO));
  if (LKind <> KIND_AUTO) and (LKind <> KIND_PATCH) and (LKind <> KIND_FLAT) then
    raise EMcpToolException.CreateFmt(SBadKind, [LKind]);
  LPalette := ReadPalette(AArguments);
  LLump := ReadSourceLump(AArguments, LLumpName);
  if LKind = KIND_AUTO then
  begin
    if FConverter.IsPatch(LLump) then
      LKind := KIND_PATCH
    else
      LKind := KIND_FLAT;
  end;
  if LKind = KIND_PATCH then
    LImage := FConverter.ExportPatch(LLump, LPalette)
  else
    LImage := FConverter.ExportFlat(LLump, LPalette);

  Result := TJSONObject.Create;
  try
    Result.AddPair('name', LLumpName);
    Result.AddPair('kind', LKind);
    Result.AddPair('width', TJSONNumber.Create(LImage.Width));
    Result.AddPair('height', TJSONNumber.Create(LImage.Height));
    if LKind = KIND_PATCH then
    begin
      Result.AddPair('leftOffset', TJSONNumber.Create(LImage.LeftOffset));
      Result.AddPair('topOffset', TJSONNumber.Create(LImage.TopOffset));
    end;
    WriteOutput(AArguments, LImage.Png, Result);
  except
    Result.Free;
    raise;
  end;
end;

end.
