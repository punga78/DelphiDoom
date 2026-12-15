{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the painter of the smooth light (issue 211)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.LightPainter;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Types,
  DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.BlendOverlay, DelphiDoom.XcomBattlescape.TileLight,
  DelphiDoom.XcomBattlescape.LightPainter;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomLightPainter = class
  strict private
    FOverlay: TXcomBlendOverlay;
    FSurface: TXcomSurface;
    FSprite: TXcomSurface;
    function Valid(AX, AY: Integer): Boolean;
    function ColorAt(AX, AY: Integer): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaLuceUniformeConLOmbraDelloSpriteNonDovrebbeCambiareNulla;
    [Test]
    procedure UnaLuceCheCambiaDovrebbeColorareSoloDoveNonEQuellaDelloSprite;
    [Test]
    procedure IPixelTrasparentiEFuoriDalRiquadroNonDovrebberoCambiare;
    [Test]
    procedure UnLivelloInteroDovrebbeDareIlColoreDiQuellOmbra;
    [Test]
    procedure UnoSpriteFuoriDallaSuperficieNonDovrebbeSollevare;
  end;

implementation

const
  // color group 2, third shade
  PIXEL = 35;

procedure TTestXcomLightPainter.Setup;
var
  LPalette: array[0..255] of TXcomColor;
  LIndex: Integer;
begin
  FOverlay := TXcomBlendOverlay.Create(64, 64);
  FSurface := TXcomSurface.Create(64, 64);
  FSprite := TXcomSurface.Create(32, 40);
  FSprite.DrawRect(0, 0, 32, 40, PIXEL);
  for LIndex := 0 to 255 do
  begin
    LPalette[LIndex].Red := Byte(LIndex);
    LPalette[LIndex].Green := Byte(255 - LIndex);
    LPalette[LIndex].Blue := 100;
    LPalette[LIndex].Alpha := 255;
  end;
  FOverlay.SetPalette(LPalette);
end;

procedure TTestXcomLightPainter.TearDown;
begin
  FSprite.Free;
  FSurface.Free;
  FOverlay.Free;
end;

function TTestXcomLightPainter.Valid(AX, AY: Integer): Boolean;
begin
  Result := FOverlay.Valid[AY * FOverlay.Width + AX] <> 0;
end;

function TTestXcomLightPainter.ColorAt(AX, AY: Integer): Cardinal;
begin
  Result := FOverlay.Colors[AY * FOverlay.Width + AX];
end;

procedure TTestXcomLightPainter.UnaLuceUniformeConLOmbraDelloSpriteNonDovrebbeCambiareNulla;
var
  LLight: TXcomTileLight;
  LNeighbours: TXcomLightNeighbours;
  LX: Integer;
  LY: Integer;
begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
      LNeighbours[LX, LY] := 5;
  LLight.Build(LNeighbours);
  TXcomLightPainter.PaintField(FOverlay, FSprite, 0, 0, 5, FOverlay.Everything, LLight, 0, 0);
  Assert.IsFalse(FOverlay.HasBlends);
end;

procedure TTestXcomLightPainter.UnaLuceCheCambiaDovrebbeColorareSoloDoveNonEQuellaDelloSprite;
var
  LLight: TXcomTileLight;
  LNeighbours: TXcomLightNeighbours;
  LX: Integer;
  LY: Integer;
begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
      LNeighbours[LX, LY] := TXcomTileLight.NOT_LIT;
  LNeighbours[1, 1] := 4;
  LNeighbours[2, 1] := 12;
  LLight.Build(LNeighbours);
  TXcomLightPainter.PaintField(FOverlay, FSprite, 0, 0, 4, FOverlay.Everything, LLight, 0, 0);
  // the upper left side keeps the shade 4: no blend there
  Assert.IsFalse(Valid(7, 27));
  // the lower right side is at 8: the color of the ramp with the shade 8 added to the 3 of the pixel
  Assert.IsTrue(Valid(24, 36));
  Assert.AreEqual(FOverlay.PaletteColor(32 + 3 + 8), ColorAt(24, 36));
end;

procedure TTestXcomLightPainter.IPixelTrasparentiEFuoriDalRiquadroNonDovrebberoCambiare;
begin
  FSprite.SetPixel(3, 3, 0);
  TXcomLightPainter.PaintLevel(FOverlay, FSprite, 0, 0, 2 * TXcomTileLight.LEVEL,
    TXcomGraphSubset.Make(2, 10, 2, 10));
  Assert.IsFalse(Valid(3, 3));
  Assert.IsFalse(Valid(1, 5));
  Assert.IsFalse(Valid(10, 5));
  Assert.IsTrue(Valid(2, 2));
  Assert.IsTrue(Valid(9, 9));
end;

procedure TTestXcomLightPainter.UnLivelloInteroDovrebbeDareIlColoreDiQuellOmbra;
begin
  TXcomLightPainter.PaintLevel(FOverlay, FSprite, 0, 0, 6 * TXcomTileLight.LEVEL, FOverlay.Everything);
  Assert.AreEqual(FOverlay.PaletteColor(32 + 3 + 6), ColorAt(10, 10));
end;

procedure TTestXcomLightPainter.UnoSpriteFuoriDallaSuperficieNonDovrebbeSollevare;
begin
  TXcomLightPainter.PaintLevel(FOverlay, FSprite, -20, 50, 0, FOverlay.Everything);
  Assert.IsTrue(Valid(0, 63));
  Assert.IsFalse(Valid(12, 63));
  TXcomLightPainter.PaintLevel(FOverlay, FSprite, 100, 100, 0, FOverlay.Everything);
  TXcomLightPainter.PaintLevel(FOverlay, FSprite, -100, -100, 0, FOverlay.Everything);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLightPainter);

end.
