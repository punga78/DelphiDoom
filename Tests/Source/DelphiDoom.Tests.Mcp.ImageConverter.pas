{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - PNG, patch e flat                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.ImageConverter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ImageConverter.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpImageConverter = class
  strict private
    FConverter: IMcpImageConverter;
    FPalette: TBytes;
    /// <summary>A picture of 5x4 pixels (B, G, R, A) with colors of the palette and two transparent pixels</summary>
    function TestPicture: TBytes;
    function Offsets(ARule: TMcpOffsetRule): TMcpPatchOffsets;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRidareGliStessiPixelDaPngAPatchAPng;
    [Test]
    procedure DovrebbeMettereIlRossoPuroSullIndiceDelRosso;
    [Test]
    procedure DovrebbeNonScambiareRossoEBlu;
    [Test]
    procedure DovrebbeContareIPixelApprossimatiEQuelliTrasparenti;
    [Test]
    procedure DovrebbeTenereGliIndiciDiUnPngAPalette;
    [Test]
    procedure DovrebbeUsareGliScostamentiDati;
    [Test]
    procedure DovrebbeUsareIlChunkGrab;
    [Test]
    procedure DovrebbeCentrareInBassoGliSprite;
    [Test]
    procedure DovrebbeRidareLoStessoFlatDaFlatAPngAFlat;
    [Test]
    procedure DovrebbeIgnorareLAlfaDiUnFlat;
    [Test]
    procedure DovrebbeRifiutareUnFlatNonQuadrato;
    [Test]
    procedure DovrebbeRifiutareCioCheNonEUnPng;
    [Test]
    procedure DovrebbeRiconoscereUnaPatch;
    [Test]
    procedure DovrebbeRifiutareDiEsportareCioCheNonEUnaPatch;
    [Test]
    procedure DovrebbeLeggereLaPaletteDiUnPngAPalette;
    [Test]
    procedure DovrebbeRifiutareUnaPaletteCorta;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Tests.Mcp.ResourceData;

const
  PICTURE_WIDTH = 5;
  PICTURE_HEIGHT = 4;

{ TTestMcpImageConverter }

procedure TTestMcpImageConverter.Setup;
begin
  FConverter := TMcpFactory.CreateImageConverter;
  FPalette := TMcpTestResources.DoomPalette;
end;

procedure TTestMcpImageConverter.TearDown;
begin
  FConverter := nil;
end;

function TTestMcpImageConverter.TestPicture: TBytes;
var
  LIndices: TArray<Integer>;
  LPixel: Integer;
  LEntry: Integer;
begin
  LIndices := TMcpTestResources.UniqueIndices(FPalette, PICTURE_WIDTH * PICTURE_HEIGHT);
  SetLength(Result, 4 * PICTURE_WIDTH * PICTURE_HEIGHT);
  for LPixel := 0 to PICTURE_WIDTH * PICTURE_HEIGHT - 1 do
  begin
    LEntry := LIndices[LPixel];
    Result[4 * LPixel] := FPalette[3 * LEntry + 2];
    Result[4 * LPixel + 1] := FPalette[3 * LEntry + 1];
    Result[4 * LPixel + 2] := FPalette[3 * LEntry];
    Result[4 * LPixel + 3] := $FF;
  end;
  // two holes: a whole post is split in two
  FillChar(Result[4 * 6], 4, 0);
  FillChar(Result[4 * 13], 4, 0);
end;

function TTestMcpImageConverter.Offsets(ARule: TMcpOffsetRule): TMcpPatchOffsets;
begin
  Result := Default(TMcpPatchOffsets);
  Result.DefaultRule := ARule;
end;

procedure TTestMcpImageConverter.DovrebbeRidareGliStessiPixelDaPngAPatchAPng;
var
  LPicture: TBytes;
  LImported: TMcpImportedImage;
  LExported: TMcpExportedImage;
  LWidth: Integer;
  LHeight: Integer;
  LPixels: TBytes;
begin
  LPicture := TestPicture;
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromBgra(LPicture, PICTURE_WIDTH, PICTURE_HEIGHT),
    FPalette, Offsets(TMcpOffsetRule.Zero));
  Assert.AreEqual(0, LImported.ApproximatedPixels);
  Assert.AreEqual(2, LImported.TransparentPixels);
  LExported := FConverter.ExportPatch(LImported.Lump, FPalette);
  LPixels := TMcpTestResources.DecodePng(LExported.Png, LWidth, LHeight);
  Assert.AreEqual(PICTURE_WIDTH, LWidth);
  Assert.AreEqual(PICTURE_HEIGHT, LHeight);
  Assert.AreEqual(Integer(Length(LPicture)), Integer(Length(LPixels)));
  Assert.IsTrue(CompareMem(@LPicture[0], @LPixels[0], Length(LPicture)));
end;

procedure TTestMcpImageConverter.DovrebbeMettereIlRossoPuroSullIndiceDelRosso;
var
  LImported: TMcpImportedImage;
  LExpected: Integer;
  LLump: TBytes;
begin
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromBgra(TBytes.Create(0, 0, $FF, $FF), 1, 1),
    FPalette, Offsets(TMcpOffsetRule.Zero));
  LExpected := TMcpTestResources.NearestIndex(FPalette, $FF, 0, 0);
  LLump := LImported.Lump;
  // header 8, one column offset 4, then the post: top delta, length, padding, the pixel
  Assert.AreEqual(LExpected, Integer(LLump[12 + 3]));
  Assert.IsTrue(FPalette[3 * LExpected] > FPalette[3 * LExpected + 2], 'il colore non e'' rosso');
end;

procedure TTestMcpImageConverter.DovrebbeNonScambiareRossoEBlu;
var
  LPng: TBytes;
  LImported: TMcpImportedImage;
  LWidth: Integer;
  LHeight: Integer;
  LPixels: TBytes;
begin
  // a red pixel and a blue one: after the round trip the first is still red, the second blue
  LPng := TMcpTestResources.PngFromBgra(TBytes.Create(0, 0, $E0, $FF, $E0, 0, 0, $FF), 2, 1);
  LImported := FConverter.ImportPatch(LPng, FPalette, Offsets(TMcpOffsetRule.Zero));
  LPixels := TMcpTestResources.DecodePng(FConverter.ExportPatch(LImported.Lump, FPalette).Png, LWidth, LHeight);
  Assert.IsTrue(LPixels[2] > LPixels[0], 'il primo pixel non e'' rosso');
  Assert.IsTrue(LPixels[4] > LPixels[6], 'il secondo pixel non e'' blu');
end;

procedure TTestMcpImageConverter.DovrebbeContareIPixelApprossimatiEQuelliTrasparenti;
var
  LImported: TMcpImportedImage;
begin
  // a color that is not in the palette, one of the palette and one with alpha 127
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromBgra(TBytes.Create(1, 2, 250, $FF,
    FPalette[2], FPalette[1], FPalette[0], $FF, 9, 9, 9, 127), 3, 1), FPalette, Offsets(TMcpOffsetRule.Zero));
  Assert.AreEqual(1, LImported.ApproximatedPixels);
  Assert.AreEqual(1, LImported.TransparentPixels);
end;

procedure TTestMcpImageConverter.DovrebbeTenereGliIndiciDiUnPngAPalette;
var
  LDuplicate: Integer;
  LFirst: Integer;
  LIndex: Integer;
  LOther: Integer;
  LImported: TMcpImportedImage;
begin
  // an index whose color is also at a lower index: the nearest color would give the lower one
  LDuplicate := -1;
  LFirst := -1;
  for LIndex := 255 downto 1 do
    for LOther := 0 to LIndex - 1 do
      if (LDuplicate < 0) and (FPalette[3 * LIndex] = FPalette[3 * LOther]) and
        (FPalette[3 * LIndex + 1] = FPalette[3 * LOther + 1]) and
        (FPalette[3 * LIndex + 2] = FPalette[3 * LOther + 2]) then
      begin
        LDuplicate := LIndex;
        LFirst := LOther;
      end;
  Assert.IsTrue(LDuplicate > 0, 'la palette di Doom non ha colori ripetuti');
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromIndices(TBytes.Create(Byte(LDuplicate)), 1, 1,
    FPalette), FPalette, Offsets(TMcpOffsetRule.Zero));
  Assert.AreEqual(LDuplicate, Integer(LImported.Lump[12 + 3]), 'indice ' + IntToStr(LFirst));
  Assert.AreEqual(0, LImported.ApproximatedPixels);
end;

procedure TTestMcpImageConverter.DovrebbeUsareGliScostamentiDati;
var
  LOffsets: TMcpPatchOffsets;
  LImported: TMcpImportedImage;
begin
  LOffsets := Offsets(TMcpOffsetRule.BottomCenter);
  LOffsets.Explicit := True;
  LOffsets.Left := -3;
  LOffsets.Top := 70;
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromBgra(TestPicture, PICTURE_WIDTH, PICTURE_HEIGHT),
    FPalette, LOffsets);
  Assert.AreEqual(-3, FConverter.ExportPatch(LImported.Lump, FPalette).LeftOffset);
  Assert.AreEqual(70, FConverter.ExportPatch(LImported.Lump, FPalette).TopOffset);
end;

procedure TTestMcpImageConverter.DovrebbeUsareIlChunkGrab;
var
  LImported: TMcpImportedImage;
begin
  LImported := FConverter.ImportPatch(TMcpTestResources.AddGrab(TMcpTestResources.PngFromBgra(TestPicture,
    PICTURE_WIDTH, PICTURE_HEIGHT), 12, -7), FPalette, Offsets(TMcpOffsetRule.BottomCenter));
  Assert.AreEqual(12, LImported.LeftOffset);
  Assert.AreEqual(-7, LImported.TopOffset);
end;

procedure TTestMcpImageConverter.DovrebbeCentrareInBassoGliSprite;
var
  LImported: TMcpImportedImage;
begin
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromBgra(TestPicture, PICTURE_WIDTH, PICTURE_HEIGHT),
    FPalette, Offsets(TMcpOffsetRule.BottomCenter));
  Assert.AreEqual(2, LImported.LeftOffset);
  Assert.AreEqual(4, LImported.TopOffset);
end;

procedure TTestMcpImageConverter.DovrebbeRidareLoStessoFlatDaFlatAPngAFlat;
var
  LFlat: TBytes;
  LIndex: Integer;
  LExported: TMcpExportedImage;
  LImported: TMcpImportedImage;
begin
  SetLength(LFlat, 64 * 64);
  for LIndex := 0 to High(LFlat) do
    LFlat[LIndex] := Byte((LIndex * 7 + LIndex div 64) and $FF);
  LExported := FConverter.ExportFlat(LFlat, FPalette);
  Assert.AreEqual(64, LExported.Width);
  LImported := FConverter.ImportFlat(LExported.Png, FPalette);
  Assert.AreEqual(Integer(Length(LFlat)), Integer(Length(LImported.Lump)));
  Assert.IsTrue(CompareMem(@LFlat[0], @LImported.Lump[0], Length(LFlat)), 'il flat non e'' lo stesso');
  Assert.AreEqual(0, LImported.ApproximatedPixels);
end;

procedure TTestMcpImageConverter.DovrebbeIgnorareLAlfaDiUnFlat;
var
  LPixels: TBytes;
  LImported: TMcpImportedImage;
begin
  SetLength(LPixels, 4 * 64 * 64);
  FillChar(LPixels[0], Length(LPixels), 0);
  LPixels[0] := FPalette[3 * 100 + 2];
  LPixels[1] := FPalette[3 * 100 + 1];
  LPixels[2] := FPalette[3 * 100];
  LImported := FConverter.ImportFlat(TMcpTestResources.PngFromBgra(LPixels, 64, 64), FPalette);
  Assert.AreEqual(TMcpTestResources.NearestIndex(FPalette, FPalette[300], FPalette[301], FPalette[302]),
    Integer(LImported.Lump[0]));
end;

procedure TTestMcpImageConverter.DovrebbeRifiutareUnFlatNonQuadrato;
var
  LPixels: TBytes;
begin
  SetLength(LPixels, 4 * 64 * 32);
  FillChar(LPixels[0], Length(LPixels), $FF);
  Assert.WillRaise(
    procedure
    begin
      FConverter.ImportFlat(TMcpTestResources.PngFromBgra(LPixels, 64, 32), FPalette);
    end, EMcpToolException);
end;

procedure TTestMcpImageConverter.DovrebbeRifiutareCioCheNonEUnPng;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.ImportPatch(TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8, 9), FPalette, Offsets(TMcpOffsetRule.Zero));
    end, EMcpToolException);
end;

procedure TTestMcpImageConverter.DovrebbeRiconoscereUnaPatch;
var
  LImported: TMcpImportedImage;
  LFlat: TBytes;
begin
  LImported := FConverter.ImportPatch(TMcpTestResources.PngFromBgra(TestPicture, PICTURE_WIDTH, PICTURE_HEIGHT),
    FPalette, Offsets(TMcpOffsetRule.Zero));
  Assert.IsTrue(FConverter.IsPatch(LImported.Lump));
  SetLength(LFlat, 4096);
  FillChar(LFlat[0], Length(LFlat), 0);
  Assert.IsFalse(FConverter.IsPatch(LFlat));
  Assert.IsFalse(FConverter.IsPatch(TBytes.Create(1, 2)));
end;

procedure TTestMcpImageConverter.DovrebbeRifiutareDiEsportareCioCheNonEUnaPatch;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.ExportPatch(TBytes.Create(2, 0, 2, 0, 0, 0, 0, 0, 99, 0, 0, 0), FPalette);
    end, EMcpToolException);
end;

procedure TTestMcpImageConverter.DovrebbeLeggereLaPaletteDiUnPngAPalette;
var
  LPalette: TBytes;
begin
  LPalette := FConverter.ReadPngPalette(TMcpTestResources.PngFromIndices(TBytes.Create(0), 1, 1, FPalette));
  Assert.IsTrue(CompareMem(@FPalette[0], @LPalette[0], 768));
  Assert.WillRaise(
    procedure
    begin
      FConverter.ReadPngPalette(TMcpTestResources.PngFromBgra(TBytes.Create(1, 2, 3, $FF), 1, 1));
    end, EMcpToolException);
end;

procedure TTestMcpImageConverter.DovrebbeRifiutareUnaPaletteCorta;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.ExportFlat(TBytes.Create(1), Copy(FPalette, 0, 300));
    end, EMcpToolException);
end;

end.
