{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom surface library - SDL_FindColor on       }
{  TNearestColor of Framework\Formati\Palette against a copy of the loop it had }
{  before (issue #259): the same index for every color and palette             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomSurface.FindColorParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomSurface')]
  TTestXcomSurfaceFindColorParity = class
  public
    [Test]
    [TestCase('vuota', '0')]
    [TestCase('un colore', '1')]
    [TestCase('255 colori', '255')]
    [TestCase('256 colori', '256')]
    procedure DovrebbeDareLoStessoIndiceDelVecchioCicloSuPaletteACaso(ACount: Integer);
    [Test]
    procedure ConColoriUgualiDovrebbeVincereIlPrimoComePrima;
    [Test]
    procedure DovrebbeIgnorareLAlfaComePrima;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Xcom.Types, DelphiDoom.Xcom.Palette, DelphiDoom.XcomSurface.Sdl;

const
  PALETTES = 30;
  COLORS_PER_PALETTE = 400;

/// <summary>TXcomSdl.FindColor before issue #259, copied as it was</summary>
function LegacyFindColor(const APalette: TXcomPalette; ARed, AGreen, ABlue: Byte): Byte;
var
  LIndex: Integer;
  LRed, LGreen, LBlue: Integer;
  LDistance: Int64;
  LSmallest: Int64;
begin
  Result := 0;
  LSmallest := High(Cardinal);
  for LIndex := 0 to APalette.Count - 1 do
  begin
    LRed := Integer(APalette.Colors[LIndex].Red) - ARed;
    LGreen := Integer(APalette.Colors[LIndex].Green) - AGreen;
    LBlue := Integer(APalette.Colors[LIndex].Blue) - ABlue;
    LDistance := Int64(LRed * LRed + LGreen * LGreen + LBlue * LBlue);
    if LDistance < LSmallest then
    begin
      Result := Byte(LIndex);
      if LDistance = 0 then
        Break;
      LSmallest := LDistance;
    end;
  end;
end;

/// <summary>A byte from a xorshift state</summary>
function NextByte(var AState: Cardinal): Byte;
begin
  AState := AState xor (AState shl 13);
  AState := AState xor (AState shr 17);
  AState := AState xor (AState shl 5);
  Result := Byte(AState shr 11);
end;

/// <summary>
///   A palette of ACount colors from a few levels (so that ties and exact matches happen), with random alpha; the
///   colors past ACount are random too, so a search that reads past Count would be seen
/// </summary>
function RandomPalette(ACount: Integer; var AState: Cardinal): TXcomPalette;
var
  LIndex: Integer;
begin
  Result := TXcomPalette.Create(ACount);
  for LIndex := 0 to XCOM_PALETTE_COLORS - 1 do
  begin
    Result.Colors[LIndex].Red := NextByte(AState) and $E0;
    Result.Colors[LIndex].Green := NextByte(AState) and $E0;
    Result.Colors[LIndex].Blue := NextByte(AState) and $E0;
    Result.Colors[LIndex].Alpha := NextByte(AState);
  end;
end;

{ TTestXcomSurfaceFindColorParity }

procedure TTestXcomSurfaceFindColorParity.DovrebbeDareLoStessoIndiceDelVecchioCicloSuPaletteACaso(ACount: Integer);
var
  LState: Cardinal;
  LPalette: TXcomPalette;
  LPaletteIndex: Integer;
  LColorIndex: Integer;
  LRed: Byte;
  LGreen: Byte;
  LBlue: Byte;
begin
  LState := Cardinal(ACount) * 7919 + 1;
  for LPaletteIndex := 1 to PALETTES do
  begin
    LPalette := RandomPalette(ACount, LState);
    for LColorIndex := 1 to COLORS_PER_PALETTE do
    begin
      LRed := NextByte(LState);
      LGreen := NextByte(LState);
      LBlue := NextByte(LState);
      // one color in four is one of the palette, to go through the exact match
      if (ACount > 0) and (LColorIndex mod 4 = 0) then
      begin
        LRed := LPalette.Colors[LColorIndex mod ACount].Red;
        LGreen := LPalette.Colors[LColorIndex mod ACount].Green;
        LBlue := LPalette.Colors[LColorIndex mod ACount].Blue;
      end;
      Assert.AreEqual(Integer(LegacyFindColor(LPalette, LRed, LGreen, LBlue)),
        Integer(TXcomSdl.FindColor(LPalette, LRed, LGreen, LBlue)),
        Format('palette %d, colore %d (%d, %d, %d)', [LPaletteIndex, LColorIndex, LRed, LGreen, LBlue]));
    end;
  end;
end;

procedure TTestXcomSurfaceFindColorParity.ConColoriUgualiDovrebbeVincereIlPrimoComePrima;
var
  LPalette: TXcomPalette;
begin
  LPalette := TXcomPalette.Create(4);
  LPalette.Colors[1].Red := 100;
  LPalette.Colors[2].Red := 100;
  LPalette.Colors[3].Red := 120;
  Assert.AreEqual(1, Integer(TXcomSdl.FindColor(LPalette, 100, 0, 0)), 'uguale');
  Assert.AreEqual(1, Integer(TXcomSdl.FindColor(LPalette, 105, 0, 0)), 'stessa distanza da 1 e 2');
  Assert.AreEqual(Integer(LegacyFindColor(LPalette, 110, 0, 0)), Integer(TXcomSdl.FindColor(LPalette, 110, 0, 0)),
    'a meta'' tra 100 e 120');
end;

procedure TTestXcomSurfaceFindColorParity.DovrebbeIgnorareLAlfaComePrima;
var
  LPalette: TXcomPalette;
begin
  LPalette := TXcomPalette.Create(2);
  LPalette.Colors[0].Alpha := 0;
  LPalette.Colors[1].Red := 10;
  LPalette.Colors[1].Alpha := 255;
  Assert.AreEqual(1, Integer(TXcomSdl.FindColor(LPalette, 10, 0, 0)));
  Assert.AreEqual(0, Integer(TXcomSdl.FindColor(LPalette, 0, 0, 0)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSurfaceFindColorParity);

end.
