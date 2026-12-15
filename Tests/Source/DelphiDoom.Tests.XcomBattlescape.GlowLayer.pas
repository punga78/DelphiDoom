{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the glows of the battle in true color (issue 211) }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.GlowLayer;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomSurface.BlendOverlay, DelphiDoom.XcomBattlescape.GlowLayer;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomGlowLayer = class
  strict private
    FOverlay: TXcomBlendOverlay;
    FSurface: TXcomSurface;
    FSprite: TXcomSurface;
    FGlows: TXcomGlowLayer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnoSpriteVuotoNonDovrebbeIlluminare;
    [Test]
    procedure DovrebbeSommareIlColoreDeiPixelPiuChiariAttornoAlCentro;
    [Test]
    procedure LaStessaLuceNonDovrebbeEssereAggiuntaDueVolte;
    [Test]
    procedure DueLuciSovrapposteNonDovrebberoSommarsi;
    [Test]
    procedure UnoSpriteGrigioNonDovrebbeIlluminareSeServeUnColore;
    [Test]
    procedure ClearDovrebbeDimenticareLeLuci;
  end;

implementation

const
  BACKGROUND = 1;
  ORANGE = 2;
  DARK = 3;
  GREY = 4;

procedure TTestXcomGlowLayer.Setup;
var
  LPalette: array[0..255] of TXcomColor;

  procedure Color(AIndex, ARed, AGreen, ABlue: Integer);
  begin
    LPalette[AIndex].Red := Byte(ARed);
    LPalette[AIndex].Green := Byte(AGreen);
    LPalette[AIndex].Blue := Byte(ABlue);
    LPalette[AIndex].Alpha := 255;
  end;

begin
  FillChar(LPalette, SizeOf(LPalette), 0);
  Color(BACKGROUND, 10, 10, 10);
  Color(ORANGE, 255, 160, 0);
  Color(DARK, 40, 20, 0);
  Color(GREY, 200, 200, 200);
  FOverlay := TXcomBlendOverlay.Create(64, 64);
  FOverlay.SetPalette(LPalette);
  FSurface := TXcomSurface.Create(64, 64);
  FSurface.DrawRect(0, 0, 64, 64, BACKGROUND);
  FSprite := TXcomSurface.Create(8, 8);
  FGlows := TXcomGlowLayer.Create;
end;

procedure TTestXcomGlowLayer.TearDown;
begin
  FGlows.Free;
  FSprite.Free;
  FSurface.Free;
  FOverlay.Free;
end;

procedure TTestXcomGlowLayer.UnoSpriteVuotoNonDovrebbeIlluminare;
begin
  FGlows.Add(FOverlay, FSprite, 0, 0, 10);
  FGlows.Add(FOverlay, nil, 0, 0, 10);
  Assert.AreEqual(0, FGlows.Count);
  FGlows.Paint(FOverlay, FSurface);
  Assert.IsFalse(FOverlay.HasBlends);
end;

procedure TTestXcomGlowLayer.DovrebbeSommareIlColoreDeiPixelPiuChiariAttornoAlCentro;
begin
  FSprite.DrawRect(0, 0, 8, 8, DARK);
  // the brightest pixel is at (3, 4) of the sprite
  FSprite.SetPixel(3, 4, ORANGE);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10);
  Assert.AreEqual(1, FGlows.Count);
  FGlows.Paint(FOverlay, FSurface);
  // at the center 112 parts of 256 of the orange are added to 10, 10, 10
  Assert.AreEqual(Cardinal($FF000000 or (121 shl 16) or (80 shl 8) or 10), FOverlay.ColorAt(FSurface, 23, 24));
  Assert.IsTrue(((FOverlay.ColorAt(FSurface, 28, 24) shr 16) and $FF) < 121);
  Assert.AreEqual(FOverlay.PaletteColor(BACKGROUND), FOverlay.ColorAt(FSurface, 33, 24));
end;

procedure TTestXcomGlowLayer.DueLuciSovrapposteNonDovrebberoSommarsi;
var
  LAlone: Cardinal;
begin
  FSprite.DrawRect(0, 0, 8, 8, ORANGE);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10);
  FGlows.Paint(FOverlay, FSurface);
  LAlone := FOverlay.ColorAt(FSurface, 23, 23);
  FOverlay.Clear;
  // a second light three pixels away: at the center of the first one the first is the stronger
  FGlows.Add(FOverlay, FSprite, 23, 20, 10);
  FGlows.Paint(FOverlay, FSurface);
  Assert.AreEqual(LAlone, FOverlay.ColorAt(FSurface, 23, 23));
end;

procedure TTestXcomGlowLayer.LaStessaLuceNonDovrebbeEssereAggiuntaDueVolte;
begin
  FSprite.DrawRect(0, 0, 8, 8, ORANGE);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10);
  Assert.AreEqual(1, FGlows.Count);
  FGlows.Add(FOverlay, FSprite, 21, 20, 10);
  Assert.AreEqual(2, FGlows.Count);
end;

procedure TTestXcomGlowLayer.UnoSpriteGrigioNonDovrebbeIlluminareSeServeUnColore;
begin
  FSprite.DrawRect(0, 0, 8, 8, GREY);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10, True);
  Assert.AreEqual(0, FGlows.Count);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10);
  Assert.AreEqual(1, FGlows.Count);
end;

procedure TTestXcomGlowLayer.ClearDovrebbeDimenticareLeLuci;
begin
  FSprite.DrawRect(0, 0, 8, 8, ORANGE);
  FGlows.Add(FOverlay, FSprite, 20, 20, 10);
  FGlows.Clear;
  Assert.AreEqual(0, FGlows.Count);
  FGlows.Paint(FOverlay, FSurface);
  Assert.IsFalse(FOverlay.HasBlends);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomGlowLayer);

end.
