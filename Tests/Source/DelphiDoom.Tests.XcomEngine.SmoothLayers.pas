{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the smooth layers of the composition in true      }
{  color (issue 207): without a layer the frame is the nearest pixel one,      }
{  with it the diagonals are smoothed, what covers the widget and the blends   }
{  stay, and no row of the frame is left stale                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.SmoothLayers;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.TrueColor.Intf,
  DelphiDoom.XcomEngine.TrueColorComposer,
  DelphiDoom.XcomEngine.MemoryTrueColorVideoDevice;

type
  [TestFixture]
  [Category('XcomTrueColor')]
  TTestXcomSmoothLayers = class
  strict private
    FBase: TXcomSurface;
    FDevice: TXcomMemoryTrueColorVideoDevice;
    FDeviceRef: IInterface;
    FComposer: TXcomTrueColorComposer;
    FComposerRef: IXcomFrameComposer;
    FPalette: TXcomColors;
    function ColorOf(AIndex: Byte): Cardinal;
    function PixelAt(AX, AY: Integer): Cardinal;
    procedure SetScale(ADisplaySize: Integer);
    procedure Present(ASmooth: Boolean);
    function FreshFrame: TXcomTrueColorPixels;
    procedure AssertSameAsFresh;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaStratoUnaDiagonaleDovrebbeRestareAScalini;
    [Test]
    procedure ConLoStratoUnaDiagonaleDovrebbeSmussarsi;
    [Test]
    [TestCase('uno', '8')]
    [TestCase('non intero', '20')]
    [TestCase('cinque', '40')]
    procedure AlleAltreScaleLoStratoNonDovrebbeCambiareNulla(ADisplaySize: Integer);
    [Test]
    procedure UnPixelCopertoDopoNonDovrebbeSmussareNeEssereSmussato;
    [Test]
    procedure UnaSfumaturaDovrebbeRestareSottoLoStrato;
    [Test]
    procedure UnFotogrammaUgualeNonDovrebbeRicomporreNessunaRiga;
    [Test]
    procedure UnaRigaCambiataDovrebbeRicomporreTutteQuelleDelloStrato;
    [Test]
    procedure UnoStratoCheSparisceDovrebbeTornareAlPixelPiuVicino;
  end;

implementation

const
  BASE_SIZE = 8;
  BACKGROUND = 1;
  LINE = 2;
  VEIL = $FFFF00FF;

procedure TTestXcomSmoothLayers.Setup;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(LIndex);
    FPalette[LIndex].Green := Byte(255 - LIndex);
    FPalette[LIndex].Blue := Byte((LIndex * 7) and $FF);
    FPalette[LIndex].Alpha := 255;
  end;
  FBase := TXcomSurface.Create(BASE_SIZE, BASE_SIZE);
  for LIndex := 0 to BASE_SIZE * BASE_SIZE - 1 do
    FBase.SetPixel(LIndex mod BASE_SIZE, LIndex div BASE_SIZE, BACKGROUND);
  for LIndex := 0 to BASE_SIZE - 1 do
    FBase.SetPixel(LIndex, LIndex, LINE);
  FDevice := TXcomMemoryTrueColorVideoDevice.Create;
  FDeviceRef := FDevice as IInterface;
  FComposer := TXcomTrueColorComposer.Create(FDevice);
  FComposerRef := FComposer;
  SetScale(BASE_SIZE * 2);
end;

procedure TTestXcomSmoothLayers.TearDown;
begin
  FComposerRef := nil;
  FDeviceRef := nil;
  FBase.Free;
end;

function TTestXcomSmoothLayers.ColorOf(AIndex: Byte): Cardinal;
begin
  Result := $FF000000 or (Cardinal(FPalette[AIndex].Red) shl 16) or (Cardinal(FPalette[AIndex].Green) shl 8) or
    Cardinal(FPalette[AIndex].Blue);
end;

function TTestXcomSmoothLayers.PixelAt(AX, AY: Integer): Cardinal;
var
  LWidth: Integer;
  LHeight: Integer;
  LFrame: TXcomTrueColorPixels;
begin
  LFrame := FComposer.LastFrame(LWidth, LHeight);
  Result := LFrame[AY * LWidth + AX];
end;

procedure TTestXcomSmoothLayers.SetScale(ADisplaySize: Integer);
begin
  FComposer.SetGeometry(BASE_SIZE, BASE_SIZE, ADisplaySize, ADisplaySize, Default(TXcomBlackBands));
end;

procedure TTestXcomSmoothLayers.Present(ASmooth: Boolean);
begin
  if ASmooth then
    FComposer.AddSmoothLayer(FBase, 0, 0, BASE_SIZE, BASE_SIZE);
  Assert.IsTrue(FComposer.Present(FBase, FPalette));
end;

function TTestXcomSmoothLayers.FreshFrame: TXcomTrueColorPixels;
var
  LDevice: TXcomMemoryTrueColorVideoDevice;
  LDeviceRef: IInterface;
  LComposer: TXcomTrueColorComposer;
  LComposerRef: IXcomFrameComposer;
begin
  LDevice := TXcomMemoryTrueColorVideoDevice.Create;
  LDeviceRef := LDevice as IInterface;
  LComposer := TXcomTrueColorComposer.Create(LDevice);
  LComposerRef := LComposer;
  LComposer.SetGeometry(BASE_SIZE, BASE_SIZE, BASE_SIZE * 2, BASE_SIZE * 2, Default(TXcomBlackBands));
  LComposer.AddSmoothLayer(FBase, 0, 0, BASE_SIZE, BASE_SIZE);
  LComposer.Present(FBase, FPalette);
  Result := Copy(LComposer.Frame);
end;

procedure TTestXcomSmoothLayers.AssertSameAsFresh;
var
  LExpected: TXcomTrueColorPixels;
  LIndex: Integer;
begin
  LExpected := FreshFrame;
  for LIndex := 0 to High(LExpected) do
    Assert.AreEqual<Cardinal>(LExpected[LIndex], FComposer.Frame[LIndex], IntToStr(LIndex));
end;

procedure TTestXcomSmoothLayers.SenzaStratoUnaDiagonaleDovrebbeRestareAScalini;
var
  LX: Integer;
  LY: Integer;
begin
  Present(False);
  for LY := 0 to BASE_SIZE * 2 - 1 do
    for LX := 0 to BASE_SIZE * 2 - 1 do
      Assert.AreEqual<Cardinal>(ColorOf(FBase.GetPixel(LX div 2, LY div 2)), PixelAt(LX, LY));
end;

procedure TTestXcomSmoothLayers.ConLoStratoUnaDiagonaleDovrebbeSmussarsi;
begin
  Present(True);
  // the cell (3, 2), beside the diagonal: only its bottom left pixel takes the color of the line
  Assert.AreEqual<Cardinal>(ColorOf(LINE), PixelAt(6, 5));
  Assert.AreEqual<Cardinal>(ColorOf(BACKGROUND), PixelAt(7, 5));
  Assert.AreEqual<Cardinal>(ColorOf(BACKGROUND), PixelAt(6, 4));
end;

procedure TTestXcomSmoothLayers.AlleAltreScaleLoStratoNonDovrebbeCambiareNulla(ADisplaySize: Integer);
var
  LPlain: TXcomTrueColorPixels;
  LIndex: Integer;
begin
  SetScale(ADisplaySize);
  Present(False);
  LPlain := Copy(FComposer.Frame);
  SetScale(ADisplaySize);
  Present(True);
  for LIndex := 0 to High(LPlain) do
    Assert.AreEqual<Cardinal>(LPlain[LIndex], FComposer.Frame[LIndex], IntToStr(LIndex));
end;

procedure TTestXcomSmoothLayers.UnPixelCopertoDopoNonDovrebbeSmussareNeEssereSmussato;
var
  LX: Integer;
begin
  FComposer.AddSmoothLayer(FBase, 0, 0, BASE_SIZE, BASE_SIZE);
  // something drawn over the widget, after it
  FBase.SetPixel(2, 2, 3);
  Assert.IsTrue(FComposer.Present(FBase, FPalette));
  for LX := 4 to 5 do
  begin
    Assert.AreEqual<Cardinal>(ColorOf(3), PixelAt(LX, 4));
    Assert.AreEqual<Cardinal>(ColorOf(3), PixelAt(LX, 5));
  end;
  Assert.AreEqual<Cardinal>(ColorOf(BACKGROUND), PixelAt(6, 5));
end;

procedure TTestXcomSmoothLayers.UnaSfumaturaDovrebbeRestareSottoLoStrato;
var
  LValid: TBytes;
  LColors: TXcomTrueColorPixels;
begin
  LValid := [1];
  LColors := [VEIL];
  FComposer.AddBlendLayer(FBase, 5, 1, 1, 1, LValid, LColors, 1);
  Present(True);
  Assert.AreEqual<Cardinal>(VEIL, PixelAt(10, 2));
  Assert.AreEqual<Cardinal>(VEIL, PixelAt(11, 3));
end;

procedure TTestXcomSmoothLayers.UnFotogrammaUgualeNonDovrebbeRicomporreNessunaRiga;
begin
  Present(True);
  Present(True);
  Assert.AreEqual(0, FComposer.ComposedRows);
  AssertSameAsFresh;
end;

procedure TTestXcomSmoothLayers.UnaRigaCambiataDovrebbeRicomporreTutteQuelleDelloStrato;
begin
  Present(True);
  FBase.SetPixel(3, 4, LINE);
  Present(True);
  Assert.AreEqual(BASE_SIZE, FComposer.ComposedRows);
  AssertSameAsFresh;
end;

procedure TTestXcomSmoothLayers.UnoStratoCheSparisceDovrebbeTornareAlPixelPiuVicino;
begin
  Present(True);
  Present(False);
  Assert.AreEqual<Cardinal>(ColorOf(BACKGROUND), PixelAt(6, 5));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSmoothLayers);

end.
