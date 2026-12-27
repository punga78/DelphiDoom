{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool palette_create                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.PaletteCreate;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.ImageConverter.Intf,
  DelphiDoom.Mcp.Tools.ResourceToolBase;

type
  /// <summary>
  ///   palette_create: PLAYPAL (the base palette and the flashes) and COLORMAP from a base palette,
  ///   with the builder of Framework\Formati\Palette (the one of #CREATEPALETTE)
  /// </summary>
  TMcpPaletteCreateTool = class(TMcpResourceToolBase)
  strict private
    FConverter: IMcpImageConverter;
    FDoomBuilder: IPaletteBuilder;
    FHexenBuilder: IPaletteBuilder;
  strict protected
    /// <summary>Builds the lumps and puts them in the WAD</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>
    ///   The WAD tool dependencies, the image converter (the colors of a palette PNG) and the
    ///   builders with the profile of Doom (Doom, Heretic, Strife: 14 palettes) and of Hexen (28)
    /// </summary>
    /// <exception cref="EArgumentNilException">A dependency is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AConverter: IMcpImageConverter; const ADoomBuilder, AHexenBuilder: IPaletteBuilder);
    /// <summary>palette_create</summary>
    function GetName: string; override;
    /// <summary>What palette_create does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, palette | paletteWad | source, profile, colormap }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Palette.Types,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments;

const
  PROFILE_DOOM = 'doom';
  PROFILE_HEXEN = 'hexen';
  PLAYPAL_NAME = 'PLAYPAL';
  COLORMAP_NAME = 'COLORMAP';
  SCHEMA_START = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD of the workspace to write (a new PWAD when it does not exist)"},' +
    '"source":{"type":"string","description":"Palette PNG (color type 3) whose colors are the base palette"},' +
    '"base64":{"type":"string","description":"The palette PNG in base64, instead of source"},' +
    '"palette":{"enum":';
  SCHEMA_END = ',"description":"Base palette of a game, when neither source nor paletteWad is given"},' +
    '"paletteWad":{"type":"string","description":"WAD whose PLAYPAL gives the base palette"},' +
    '"profile":{"enum":["doom","hexen"],"description":"doom (default: 14 palettes, also Heretic and ' +
    'Strife) or hexen (28 palettes)"},' +
    '"colormap":{"type":"boolean","description":"Also write COLORMAP (default true)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Writes PLAYPAL (the base palette and the flashes of damage, bonus and radiation suit) ' +
    'and COLORMAP (34 rows of light) in a WAD of the workspace, made from a base palette: the colors ' +
    'of a palette PNG, the PLAYPAL of a WAD or the palette of a game. The image tools take their ' +
    'palette from paletteWad: use the same WAD after this call.';
  SBadProfile = 'The profile "%s" is not doom or hexen';
  STwoSources = 'Give only one of source (or base64) and paletteWad';

{ TMcpPaletteCreateTool }

constructor TMcpPaletteCreateTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AConverter: IMcpImageConverter; const ADoomBuilder, AHexenBuilder: IPaletteBuilder);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  if not Assigned(ADoomBuilder) then
    raise EArgumentNilException.Create('ADoomBuilder');
  if not Assigned(AHexenBuilder) then
    raise EArgumentNilException.Create('AHexenBuilder');
  FConverter := AConverter;
  FDoomBuilder := ADoomBuilder;
  FHexenBuilder := AHexenBuilder;
end;

function TMcpPaletteCreateTool.GetName: string;
begin
  Result := 'palette_create';
end;

function TMcpPaletteCreateTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpPaletteCreateTool.GetInputSchema: string;
begin
  Result := SCHEMA_START + PaletteNamesJson + SCHEMA_END;
end;

function TMcpPaletteCreateTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LProfile: string;
  LBuilder: IPaletteBuilder;
  LHasPng: Boolean;
  LBase: TBytes;
  LSet: TPaletteSet;
  LColormap: Boolean;
begin
  LProfile := LowerCase(TMcpArguments.OptionalString(AArguments, 'profile', PROFILE_DOOM));
  if LProfile = PROFILE_DOOM then
    LBuilder := FDoomBuilder
  else if LProfile = PROFILE_HEXEN then
    LBuilder := FHexenBuilder
  else
    raise EMcpToolException.CreateFmt(SBadProfile, [LProfile]);
  LColormap := TMcpArguments.OptionalBoolean(AArguments, 'colormap', True);

  LHasPng := TMcpArguments.Has(AArguments, 'source') or TMcpArguments.Has(AArguments, 'base64');
  if LHasPng and TMcpArguments.Has(AArguments, 'paletteWad') then
    raise EMcpToolException.Create(STwoSources);
  if LHasPng then
    LBase := FConverter.ReadPngPalette(ReadInput(AArguments))
  else
    LBase := ReadPalette(AArguments);
  LSet := LBuilder.Build(LBase, LColormap, False);

  Result := TJSONObject.Create;
  try
    if LColormap then
      PutLumps(AArguments, [PLAYPAL_NAME, COLORMAP_NAME], [LSet.Playpal, LSet.Colormap], Result)
    else
      PutLumps(AArguments, [PLAYPAL_NAME], [LSet.Playpal], Result);
    Result.AddPair('profile', LProfile);
    Result.AddPair('palettes', TJSONNumber.Create(Length(LSet.Playpal) div Length(LSet.BasePalette)));
  except
    Result.Free;
    raise;
  end;
end;

end.
