{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool image_import                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.ImageImport;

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
  /// <summary>
  ///   image_import: a PNG becomes a patch, a sprite (between the sprite markers) or a flat (between
  ///   the flat markers) in a WAD of the workspace, with the palette of a game or of a PLAYPAL
  /// </summary>
  TMcpImageImportTool = class(TMcpResourceToolBase)
  strict private
    FConverter: IMcpImageConverter;
  strict protected
    /// <summary>Converts the PNG and puts the lump in the WAD</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the image converter</summary>
    /// <exception cref="EArgumentNilException">AConverter is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AConverter: IMcpImageConverter);
    /// <summary>image_import</summary>
    function GetName: string; override;
    /// <summary>What image_import does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name, kind, source | base64, palette | paletteWad, leftOffset, topOffset }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.LumpNames;

const
  KIND_PATCH = 'patch';
  KIND_SPRITE = 'sprite';
  KIND_FLAT = 'flat';
  KIND_GRAPHIC = 'graphic';
  SCHEMA_START = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD of the workspace to write (a new PWAD when it does not exist)"},' +
    '"name":{"type":"string","maxLength":8,"description":"Lump name; for a sprite such as TROOA1 or TROOA2A8"},' +
    '"kind":{"enum":["patch","sprite","flat","graphic"],"description":' +
    '"patch (wall patch, offsets 0,0), sprite (between SS_START and SS_END, offsets at the bottom centre), ' +
    'flat (64x64 to 4096x4096, between FF_START and FF_END), graphic (menus, offsets 0,0). Default patch"},' +
    '"source":{"type":"string","description":"PNG file of the workspace or of a read-only folder"},' +
    '"base64":{"type":"string","description":"The PNG file in base64, instead of source"},' +
    '"palette":{"enum":';
  SCHEMA_END = ',"description":"Palette of a game (default doom)"},' +
    '"paletteWad":{"type":"string","description":"WAD whose PLAYPAL gives the palette, instead of palette"},' +
    '"leftOffset":{"type":"integer","minimum":-32768,"maximum":32767},' +
    '"topOffset":{"type":"integer","minimum":-32768,"maximum":32767}},' +
    '"required":["path","name"],"additionalProperties":false}';

resourcestring
  SDescription = 'Converts a PNG to a patch, a sprite or a flat with the palette of a game (or the PLAYPAL ' +
    'of a WAD) and puts it in a WAD of the workspace. Pixels with alpha under 128 are transparent in ' +
    'patches and sprites; other colors become the nearest of the palette (a palette PNG with the same ' +
    'colors keeps its indices). The offsets are leftOffset/topOffset, else the grAb chunk of the PNG, ' +
    'else 0,0 (the bottom centre for sprites). The result tells how many pixels were approximated.';
  SBadKind = 'The kind "%s" is not patch, sprite, flat or graphic';
  SOneOffset = 'Give both leftOffset and topOffset, or neither';
  SFlatOffsets = 'A flat has no offsets';

{ TMcpImageImportTool }

constructor TMcpImageImportTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AConverter: IMcpImageConverter);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  FConverter := AConverter;
end;

function TMcpImageImportTool.GetName: string;
begin
  Result := 'image_import';
end;

function TMcpImageImportTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpImageImportTool.GetInputSchema: string;
begin
  Result := SCHEMA_START + PaletteNamesJson + SCHEMA_END;
end;

function TMcpImageImportTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LKind: string;
  LName: string;
  LNamespace: TMcpLumpNamespace;
  LOffsets: TMcpPatchOffsets;
  LHasLeft: Boolean;
  LHasTop: Boolean;
  LPalette: TBytes;
  LPng: TBytes;
  LImage: TMcpImportedImage;
begin
  LKind := LowerCase(TMcpArguments.OptionalString(AArguments, 'kind', KIND_PATCH));
  if (LKind <> KIND_PATCH) and (LKind <> KIND_SPRITE) and (LKind <> KIND_FLAT) and (LKind <> KIND_GRAPHIC) then
    raise EMcpToolException.CreateFmt(SBadKind, [LKind]);
  if LKind = KIND_SPRITE then
    LName := TMcpLumpNames.CheckSprite(TMcpArguments.RequireString(AArguments, 'name'))
  else
    LName := TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'name'));

  LHasLeft := TMcpArguments.Has(AArguments, 'leftOffset');
  LHasTop := TMcpArguments.Has(AArguments, 'topOffset');
  if LHasLeft <> LHasTop then
    raise EMcpToolException.Create(SOneOffset);
  if LHasLeft and (LKind = KIND_FLAT) then
    raise EMcpToolException.Create(SFlatOffsets);
  LOffsets := Default(TMcpPatchOffsets);
  LOffsets.Explicit := LHasLeft;
  if LHasLeft then
  begin
    LOffsets.Left := TMcpArguments.RequireInteger(AArguments, 'leftOffset', Low(SmallInt), High(SmallInt));
    LOffsets.Top := TMcpArguments.RequireInteger(AArguments, 'topOffset', Low(SmallInt), High(SmallInt));
  end;
  if LKind = KIND_SPRITE then
    LOffsets.DefaultRule := TMcpOffsetRule.BottomCenter
  else
    LOffsets.DefaultRule := TMcpOffsetRule.Zero;

  LPalette := ReadPalette(AArguments);
  LPng := ReadInput(AArguments);
  if LKind = KIND_FLAT then
  begin
    LImage := FConverter.ImportFlat(LPng, LPalette);
    LNamespace := TMcpLumpNamespace.Flats;
  end
  else
  begin
    LImage := FConverter.ImportPatch(LPng, LPalette, LOffsets);
    if LKind = KIND_SPRITE then
      LNamespace := TMcpLumpNamespace.Sprites
    else
      LNamespace := TMcpLumpNamespace.None;
  end;

  Result := TJSONObject.Create;
  try
    PutLump(AArguments, LName, LImage.Lump, LNamespace, Result);
    Result.AddPair('kind', LKind);
    Result.AddPair('width', TJSONNumber.Create(LImage.Width));
    Result.AddPair('height', TJSONNumber.Create(LImage.Height));
    if LKind <> KIND_FLAT then
    begin
      Result.AddPair('leftOffset', TJSONNumber.Create(LImage.LeftOffset));
      Result.AddPair('topOffset', TJSONNumber.Create(LImage.TopOffset));
      Result.AddPair('transparentPixels', TJSONNumber.Create(LImage.TransparentPixels));
    end;
    Result.AddPair('approximatedPixels', TJSONNumber.Create(LImage.ApproximatedPixels));
  except
    Result.Free;
    raise;
  end;
end;

end.
