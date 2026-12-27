{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - PNG pictures to and from patches and flats         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ImageConverter;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Png.Intf,
  DelphiDoom.Png.Client,
  DelphiDoom.Png.PaletteEncoder.Intf,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Imaging.ImagingPatchReader.Intf,
  DelphiDoom.Imaging.ImagingPatchWriter.Intf,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ImageConverter.Intf;

type
  /// <summary>
  ///   IMcpImageConverter over the libraries of the engine: Framework\Formati\Png decodes and
  ///   encodes, Framework\Formati\Imaging reads and writes the patches, TNearestColor of
  ///   Framework\Formati\Palette finds the colors
  /// </summary>
  TMcpImageConverter = class(TInterfacedObject, IMcpImageConverter)
  strict private
    FPng: TPngClient;
    FPaletteEncoder: IPngPaletteEncoder;
    FPatchReader: IImagingPatchReader;
    FPatchWriter: IImagingPatchWriter;
    function ReadInfo(const APng: TBytes): TPngInfo;
    /// <summary>
    ///   The palette index of every pixel of the PNG and, when AOpaque is wanted, $FF where the
    ///   alpha reaches MCP_ALPHA_THRESHOLD
    /// </summary>
    procedure QuantizePixels(const APng: TBytes; const AInfo: TPngInfo; const APalette: TBytes;
      AUseAlpha: Boolean; out AIndices, AOpaque: TBytes; out ATransparent, AApproximated: Integer);
    class function IsFlatSide(ASide: Integer): Boolean; static;
  public
    /// <summary>
    ///   APng decodes and encodes the PNG files, APaletteEncoder writes the palette PNG of the
    ///   flats, APatchReader and APatchWriter read and write the patches
    /// </summary>
    /// <exception cref="EArgumentNilException">A dependency is nil</exception>
    constructor Create(const APng: IPng; const APaletteEncoder: IPngPaletteEncoder;
      const APatchReader: IImagingPatchReader; const APatchWriter: IImagingPatchWriter);
    /// <summary>Frees the PNG client</summary>
    destructor Destroy; override;
    /// <summary>A patch from a PNG (see IMcpImageConverter)</summary>
    function ImportPatch(const APng, APalette: TBytes; const AOffsets: TMcpPatchOffsets): TMcpImportedImage;
    /// <summary>A flat from a square PNG (see IMcpImageConverter)</summary>
    function ImportFlat(const APng, APalette: TBytes): TMcpImportedImage;
    /// <summary>True when the bytes are a patch</summary>
    function IsPatch(const ALump: TBytes): Boolean;
    /// <summary>The RGBA PNG of a patch</summary>
    function ExportPatch(const ALump, APalette: TBytes): TMcpExportedImage;
    /// <summary>The palette PNG of a flat</summary>
    function ExportFlat(const ALump, APalette: TBytes): TMcpExportedImage;
    /// <summary>The 768 bytes of the palette of a palette PNG</summary>
    function ReadPngPalette(const APng: TBytes): TBytes;
  end;

implementation

uses
  DelphiDoom.Png.IndexedImage,
  DelphiDoom.Palette.NearestColor,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.PaletteColors;

const
  PATCH_HEADER_BYTES = 8;
  // the painter of Framework\Formati\Imaging reads the top deltas as rows: the tall patches
  // (posts from the row 254 down) are not read as such
  MAX_EXPORT_PATCH_HEIGHT = 254;
  BGRA_BYTES = 4;

resourcestring
  SNotPng = 'The data are not a PNG file the server can read (%s)';
  SPatchSize = 'A patch can be from 1x1 to %dx%d pixels, the PNG is %dx%d';
  SPatchOffset = 'The offsets of a patch go from -32768 to 32767 (%d, %d)';
  SFlatSize = 'A flat is a square whose side is 64, 128, 256, 512, 1024, 2048 or 4096; the PNG is %dx%d';
  SNotPatch = 'The lump is not a patch (%d bytes): a header and a table of columns inside the lump are missing';
  STallPatch = 'The patch is %d rows high: patches higher than %d rows are not exported';
  SBadPatch = 'The patch cannot be read: %s';
  SBadFlat = 'A flat has a square number of bytes (4096 for 64x64): this lump has %d';
  SWriteFailed = 'The patch cannot be written: %s';
  SNotPalettePng = 'The PNG is not a palette PNG (color type 3): its colors are not a palette';

{ TMcpImageConverter }

constructor TMcpImageConverter.Create(const APng: IPng; const APaletteEncoder: IPngPaletteEncoder;
  const APatchReader: IImagingPatchReader; const APatchWriter: IImagingPatchWriter);
begin
  inherited Create;
  if not Assigned(APng) then
    raise EArgumentNilException.Create('APng');
  if not Assigned(APaletteEncoder) then
    raise EArgumentNilException.Create('APaletteEncoder');
  if not Assigned(APatchReader) then
    raise EArgumentNilException.Create('APatchReader');
  if not Assigned(APatchWriter) then
    raise EArgumentNilException.Create('APatchWriter');
  FPng := TPngClient.Create(APng);
  FPaletteEncoder := APaletteEncoder;
  FPatchReader := APatchReader;
  FPatchWriter := APatchWriter;
end;

destructor TMcpImageConverter.Destroy;
begin
  FPng.Free;
  inherited;
end;

function TMcpImageConverter.ReadInfo(const APng: TBytes): TPngInfo;
begin
  try
    Result := FPng.GetInfo(APng);
  except
    on E: EPngException do
      raise EMcpToolException.CreateFmt(SNotPng, [E.Message]);
  end;
end;

class function TMcpImageConverter.IsFlatSide(ASide: Integer): Boolean;
var
  LSide: Integer;
begin
  LSide := MCP_FLAT_SIDE;
  while LSide <= MCP_MAX_FLAT_SIDE do
  begin
    if LSide = ASide then
      Exit(True);
    LSide := LSide * 2;
  end;
  Result := False;
end;

procedure TMcpImageConverter.QuantizePixels(const APng: TBytes; const AInfo: TPngInfo;
  const APalette: TBytes; AUseAlpha: Boolean; out AIndices, AOpaque: TBytes; out ATransparent, AApproximated: Integer);
var
  LColors: TImagingPixels;
  LDecoded: TPngImage;
  LIndexed: TPngIndexedImage;
  LCount: Integer;
  LPixel: Integer;
  LEntry: Integer;
  LRed: Byte;
  LGreen: Byte;
  LBlue: Byte;
  LAlpha: Byte;
  LColor: Cardinal;
  LIndex: Integer;
  LKeepIndex: Boolean;
begin
  LColors := TMcpPaletteColors.ToPixels(APalette);
  LCount := AInfo.Width * AInfo.Height;
  SetLength(AIndices, LCount);
  SetLength(AOpaque, LCount);
  ATransparent := 0;
  AApproximated := 0;
  LIndexed.Pixels := nil;
  LDecoded.Pixels := nil;
  try
    if AInfo.ColorType = DDPNG_COLOR_PALETTE then
      LIndexed := FPng.DecodeIndexed(APng)
    else
      LDecoded := FPng.Decode(APng);
  except
    on E: EPngException do
      raise EMcpToolException.CreateFmt(SNotPng, [E.Message]);
  end;

  for LPixel := 0 to LCount - 1 do
  begin
    LKeepIndex := False;
    if Length(LIndexed.Pixels) > 0 then
    begin
      // a palette PNG: the index stays when its color is the one of the game palette
      LEntry := LIndexed.Pixels[LPixel];
      LBlue := LIndexed.Palette[BGRA_BYTES * LEntry];
      LGreen := LIndexed.Palette[BGRA_BYTES * LEntry + 1];
      LRed := LIndexed.Palette[BGRA_BYTES * LEntry + 2];
      LAlpha := LIndexed.Palette[BGRA_BYTES * LEntry + 3];
      LKeepIndex := (LRed = APalette[3 * LEntry]) and (LGreen = APalette[3 * LEntry + 1]) and
        (LBlue = APalette[3 * LEntry + 2]);
    end
    else
    begin
      LEntry := 0;
      LBlue := LDecoded.Pixels[BGRA_BYTES * LPixel];
      LGreen := LDecoded.Pixels[BGRA_BYTES * LPixel + 1];
      LRed := LDecoded.Pixels[BGRA_BYTES * LPixel + 2];
      LAlpha := LDecoded.Pixels[BGRA_BYTES * LPixel + 3];
    end;

    if AUseAlpha and (LAlpha < MCP_ALPHA_THRESHOLD) then
    begin
      AIndices[LPixel] := 0;
      AOpaque[LPixel] := 0;
      Inc(ATransparent);
      Continue;
    end;
    AOpaque[LPixel] := $FF;
    if LKeepIndex then
    begin
      AIndices[LPixel] := LEntry;
      Continue;
    end;
    // the colors of Framework\Formati\Imaging: red in the low byte, as LColors
    LColor := Cardinal(LRed) or (Cardinal(LGreen) shl 8) or (Cardinal(LBlue) shl 16);
    LIndex := TNearestColor.Find(@LColors[0], LColor, 0, MCP_PALETTE_COLORS - 1);
    if LColors[LIndex] <> LColor then
      Inc(AApproximated);
    AIndices[LPixel] := LIndex;
  end;
end;

function TMcpImageConverter.ImportPatch(const APng, APalette: TBytes;
  const AOffsets: TMcpPatchOffsets): TMcpImportedImage;
var
  LInfo: TPngInfo;
  LImage: TImagingPatchImage;
begin
  LInfo := ReadInfo(APng);
  if (LInfo.Width < 1) or (LInfo.Height < 1) or (LInfo.Width > MCP_MAX_PATCH_SIDE) or
    (LInfo.Height > MCP_MAX_PATCH_SIDE) then
    raise EMcpToolException.CreateFmt(SPatchSize, [MCP_MAX_PATCH_SIDE, MCP_MAX_PATCH_SIDE, LInfo.Width,
      LInfo.Height]);

  Result := Default(TMcpImportedImage);
  Result.Width := LInfo.Width;
  Result.Height := LInfo.Height;
  if AOffsets.Explicit then
  begin
    Result.LeftOffset := AOffsets.Left;
    Result.TopOffset := AOffsets.Top;
  end
  else if (LInfo.OffsetX <> 0) or (LInfo.OffsetY <> 0) then
  begin
    // the grAb chunk of ZDoom and SLADE: the offsets of the patch
    Result.LeftOffset := LInfo.OffsetX;
    Result.TopOffset := LInfo.OffsetY;
  end
  else if AOffsets.DefaultRule = TMcpOffsetRule.BottomCenter then
  begin
    Result.LeftOffset := LInfo.Width div 2;
    Result.TopOffset := LInfo.Height;
  end;
  if (Result.LeftOffset < Low(SmallInt)) or (Result.LeftOffset > High(SmallInt)) or
    (Result.TopOffset < Low(SmallInt)) or (Result.TopOffset > High(SmallInt)) then
    raise EMcpToolException.CreateFmt(SPatchOffset, [Result.LeftOffset, Result.TopOffset]);

  LImage.Width := LInfo.Width;
  LImage.Height := LInfo.Height;
  LImage.LeftOffset := Result.LeftOffset;
  LImage.TopOffset := Result.TopOffset;
  QuantizePixels(APng, LInfo, APalette, True, LImage.Pixels, LImage.Opaque, Result.TransparentPixels,
    Result.ApproximatedPixels);
  try
    Result.Lump := FPatchWriter.BuildTall(LImage, MCP_PATCH_POST_LENGTH);
  except
    on E: EImagingException do
      raise EMcpToolException.CreateFmt(SWriteFailed, [E.Message]);
  end;
end;

function TMcpImageConverter.ImportFlat(const APng, APalette: TBytes): TMcpImportedImage;
var
  LInfo: TPngInfo;
  LOpaque: TBytes;
  LTransparent: Integer;
begin
  LInfo := ReadInfo(APng);
  if (LInfo.Width <> LInfo.Height) or not IsFlatSide(LInfo.Width) then
    raise EMcpToolException.CreateFmt(SFlatSize, [LInfo.Width, LInfo.Height]);
  Result := Default(TMcpImportedImage);
  Result.Width := LInfo.Width;
  Result.Height := LInfo.Height;
  // a flat has no holes: the alpha is not looked at
  QuantizePixels(APng, LInfo, APalette, False, Result.Lump, LOpaque, LTransparent, Result.ApproximatedPixels);
end;

function TMcpImageConverter.IsPatch(const ALump: TBytes): Boolean;
var
  LHeader: TImagingPatchHeader;
  LColumn: Integer;
  LOffset: Integer;
  LTableEnd: Integer;
begin
  Result := False;
  if Length(ALump) < PATCH_HEADER_BYTES then
    Exit;
  Move(ALump[0], LHeader, SizeOf(LHeader));
  if (LHeader.Width < 1) or (LHeader.Height < 1) then
    Exit;
  LTableEnd := PATCH_HEADER_BYTES + LHeader.Width * SizeOf(Integer);
  if LTableEnd > Length(ALump) then
    Exit;
  for LColumn := 0 to LHeader.Width - 1 do
  begin
    Move(ALump[PATCH_HEADER_BYTES + LColumn * SizeOf(Integer)], LOffset, SizeOf(Integer));
    if (LOffset < LTableEnd) or (LOffset >= Length(ALump)) then
      Exit;
  end;
  Result := True;
end;

function TMcpImageConverter.ExportPatch(const ALump, APalette: TBytes): TMcpExportedImage;
var
  LImage: TImagingPatchImage;
  LPixels: TBytes;
  LPixel: Integer;
  LEntry: Integer;
begin
  TMcpPaletteColors.Check(APalette);
  if not IsPatch(ALump) then
    raise EMcpToolException.CreateFmt(SNotPatch, [Length(ALump)]);
  try
    LImage := FPatchReader.Read(ALump);
  except
    on E: EImagingException do
      raise EMcpToolException.CreateFmt(SBadPatch, [E.Message]);
  end;
  if LImage.Height > MAX_EXPORT_PATCH_HEIGHT then
    raise EMcpToolException.CreateFmt(STallPatch, [LImage.Height, MAX_EXPORT_PATCH_HEIGHT]);

  SetLength(LPixels, BGRA_BYTES * LImage.Width * LImage.Height);
  for LPixel := 0 to LImage.Width * LImage.Height - 1 do
    if LImage.Opaque[LPixel] <> 0 then
    begin
      LEntry := LImage.Pixels[LPixel];
      LPixels[BGRA_BYTES * LPixel] := APalette[3 * LEntry + 2];
      LPixels[BGRA_BYTES * LPixel + 1] := APalette[3 * LEntry + 1];
      LPixels[BGRA_BYTES * LPixel + 2] := APalette[3 * LEntry];
      LPixels[BGRA_BYTES * LPixel + 3] := $FF;
    end
    else
    begin
      LPixels[BGRA_BYTES * LPixel] := 0;
      LPixels[BGRA_BYTES * LPixel + 1] := 0;
      LPixels[BGRA_BYTES * LPixel + 2] := 0;
      LPixels[BGRA_BYTES * LPixel + 3] := 0;
    end;

  Result.Png := FPng.Encode(LPixels, LImage.Width, LImage.Height, DDPNG_FORMAT_BGRA);
  Result.Width := LImage.Width;
  Result.Height := LImage.Height;
  Result.LeftOffset := LImage.LeftOffset;
  Result.TopOffset := LImage.TopOffset;
end;

function TMcpImageConverter.ExportFlat(const ALump, APalette: TBytes): TMcpExportedImage;
var
  LSide: Integer;
begin
  TMcpPaletteColors.Check(APalette);
  LSide := Round(Sqrt(Length(ALump)));
  if (LSide * LSide <> Length(ALump)) or not IsFlatSide(LSide) then
  begin
    // the original games read the first 4096 bytes of a longer flat
    if Length(ALump) < MCP_FLAT_SIDE * MCP_FLAT_SIDE then
      raise EMcpToolException.CreateFmt(SBadFlat, [Length(ALump)]);
    LSide := MCP_FLAT_SIDE;
  end;
  Result := Default(TMcpExportedImage);
  Result.Png := FPaletteEncoder.Encode(TIndexedImage.Wrap(LSide, LSide, Copy(ALump, 0, LSide * LSide)), APalette);
  Result.Width := LSide;
  Result.Height := LSide;
end;

function TMcpImageConverter.ReadPngPalette(const APng: TBytes): TBytes;
var
  LInfo: TPngInfo;
  LImage: TPngIndexedImage;
  LIndex: Integer;
begin
  LInfo := ReadInfo(APng);
  if LInfo.ColorType <> DDPNG_COLOR_PALETTE then
    raise EMcpToolException.Create(SNotPalettePng);
  try
    LImage := FPng.DecodeIndexed(APng);
  except
    on E: EPngException do
      raise EMcpToolException.CreateFmt(SNotPng, [E.Message]);
  end;
  SetLength(Result, MCP_PALETTE_BYTES);
  for LIndex := 0 to MCP_PALETTE_COLORS - 1 do
  begin
    Result[3 * LIndex] := LImage.Palette[BGRA_BYTES * LIndex + 2];
    Result[3 * LIndex + 1] := LImage.Palette[BGRA_BYTES * LIndex + 1];
    Result[3 * LIndex + 2] := LImage.Palette[BGRA_BYTES * LIndex];
  end;
end;

end.
