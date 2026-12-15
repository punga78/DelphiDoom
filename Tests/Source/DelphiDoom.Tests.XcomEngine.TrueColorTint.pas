{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the veils laid over the frame in true color        }
{  (issue 212): the tint layers go over everything else, cover the finer        }
{  drawing, keep the order of blits and cost no row when they stay as they      }
{  were                                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.TrueColorTint;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.Options,
  DelphiDoom.XcomEngine.Screen, DelphiDoom.XcomEngine.TrueColor.Intf, DelphiDoom.XcomEngine.TrueColorComposer,
  DelphiDoom.XcomEngine.MemoryTrueColorVideoDevice;

type
  [TestFixture]
  [Category('XcomTrueColor')]
  TTestXcomTrueColorTint = class
  strict private
    FOptions: TXcomOptions;
    FDevice: TXcomMemoryTrueColorVideoDevice;
    FDeviceRef: IXcomVideoDevice;
    FComposer: TXcomTrueColorComposer;
    FComposerRef: IXcomFrameComposer;
    FScreen: TXcomScreen;
    FPalette: TXcomColors;
    procedure MakeScreen(ADisplayWidth, ADisplayHeight: Integer);
    procedure FillBase;
    function ColorOf(AIndex: Byte): Cardinal;
    function Tints: IXcomTintLayers;
    function Veil(AWidth, AHeight, AScale: Integer; AColor: Cardinal): TXcomTrueColorPixels;
    function FrameAt(AX, AY: Integer): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('uno', '320,200,1')]
    [TestCase('doppio', '640,400,2')]
    [TestCase('quadruplo', '1280,800,4')]
    [TestCase('non intero', '500,333,1')]
    [TestCase('con bande', '800,400,1')]
    procedure LaScalaDelVeloDovrebbeEssereInteraSoloAScaleIntere(ADisplayWidth, ADisplayHeight, AScale: Integer);
    [Test]
    procedure UnVeloOpacoDovrebbeDareIlSuoColoreATuttiIPixelDelloSchermoDiUnPixelDelGioco;
    [Test]
    procedure UnVeloSenzaOpacitaNonDovrebbeCambiareNulla;
    [Test]
    procedure UnVeloMezzoOpacoDovrebbeMescolareIlColoreConQuelloSotto;
    [Test]
    procedure UnVeloAScalaUnoDovrebbeDareIlColoreAlPixelDelGioco;
    [Test]
    procedure UnVeloDovrebbeCoprireIlDettaglioFineDelWidget;
    [Test]
    procedure UnPixelCopertoDopoDovrebbeRestareQuelloDellaBase;
    [Test]
    procedure UnVeloDiMisuraSbagliataDovrebbeEssereIgnorato;
    [Test]
    procedure UnVeloUgualeNonDovrebbeRicomporreNessunaRiga;
    [Test]
    procedure UnaVersioneNuovaDovrebbeRicomporreSoloLeRigheDelVelo;
    [Test]
    procedure UnVeloCheSparisceDovrebbeTogliereIlColoreDalFotogramma;
    [Test]
    procedure IlVeloDovrebbeValerePerUnSoloFotogramma;
  end;

implementation

procedure TTestXcomTrueColorTint.Setup;
var
  LIndex: Integer;
begin
  FOptions := TXcomOptions.Create;
  FDevice := TXcomMemoryTrueColorVideoDevice.Create;
  FDeviceRef := FDevice;
  FComposer := TXcomTrueColorComposer.Create(FDevice);
  FComposerRef := FComposer;
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(LIndex);
    FPalette[LIndex].Green := Byte(255 - LIndex);
    FPalette[LIndex].Blue := Byte((LIndex * 7) and $FF);
    FPalette[LIndex].Alpha := 255;
  end;
end;

procedure TTestXcomTrueColorTint.TearDown;
begin
  FScreen.Free;
  FScreen := nil;
  FComposerRef := nil;
  FDeviceRef := nil;
  FOptions.Free;
end;

procedure TTestXcomTrueColorTint.MakeScreen(ADisplayWidth, ADisplayHeight: Integer);
begin
  FOptions.DisplayWidth := ADisplayWidth;
  FOptions.DisplayHeight := ADisplayHeight;
  FOptions.BaseXResolution := 320;
  FOptions.BaseYResolution := 200;
  FScreen := TXcomScreen.Create(FOptions, FDeviceRef, FComposerRef);
  FScreen.SetPalette(@FPalette[0], 0, 256);
end;

procedure TTestXcomTrueColorTint.FillBase;
var
  LX: Integer;
  LY: Integer;
begin
  for LY := 0 to FScreen.GetSurface.Height - 1 do
    for LX := 0 to FScreen.GetSurface.Width - 1 do
      FScreen.GetSurface.SetPixel(LX, LY, Byte((LX * 3 + LY * 5) mod 251 + 1));
end;

function TTestXcomTrueColorTint.ColorOf(AIndex: Byte): Cardinal;
begin
  Result := $FF000000 or (Cardinal(FPalette[AIndex].Red) shl 16) or (Cardinal(FPalette[AIndex].Green) shl 8) or
    Cardinal(FPalette[AIndex].Blue);
end;

function TTestXcomTrueColorTint.Tints: IXcomTintLayers;
begin
  Assert.IsTrue(Supports(FComposerRef, IXcomTintLayers, Result));
end;

function TTestXcomTrueColorTint.Veil(AWidth, AHeight, AScale: Integer; AColor: Cardinal): TXcomTrueColorPixels;
var
  LIndex: Integer;
begin
  SetLength(Result, AWidth * AScale * AHeight * AScale);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := AColor;
end;

function TTestXcomTrueColorTint.FrameAt(AX, AY: Integer): Cardinal;
begin
  Result := FDevice.TrueColorPixels[AY * FDevice.TrueColorWidth + AX];
end;

procedure TTestXcomTrueColorTint.LaScalaDelVeloDovrebbeEssereInteraSoloAScaleIntere(ADisplayWidth, ADisplayHeight,
  AScale: Integer);
begin
  MakeScreen(ADisplayWidth, ADisplayHeight);
  Assert.AreEqual(AScale, Tints.TintScale);
end;

procedure TTestXcomTrueColorTint.UnVeloOpacoDovrebbeDareIlSuoColoreATuttiIPixelDelloSchermoDiUnPixelDelGioco;
var
  LVeil: TXcomTrueColorPixels;
  LX: Integer;
  LY: Integer;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(2, 2, 2, $FF123456);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 2, LVeil, 1);
  FScreen.Flip;
  for LY := 0 to 399 do
    for LX := 0 to 639 do
      if (LX >= 20) and (LX < 24) and (LY >= 40) and (LY < 44) then
        Assert.AreEqual(Cardinal($FF123456), FrameAt(LX, LY), Format('velo %d,%d', [LX, LY]))
      else
        Assert.AreEqual(ColorOf(FScreen.GetSurface.GetPixel(LX div 2, LY div 2)), FrameAt(LX, LY),
          Format('fuori %d,%d', [LX, LY]));
end;

procedure TTestXcomTrueColorTint.UnVeloSenzaOpacitaNonDovrebbeCambiareNulla;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(2, 2, 2, $00FFFFFF);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 2, LVeil, 1);
  FScreen.Flip;
  Assert.AreEqual(ColorOf(FScreen.GetSurface.GetPixel(10, 20)), FrameAt(20, 40));
end;

procedure TTestXcomTrueColorTint.UnVeloMezzoOpacoDovrebbeMescolareIlColoreConQuelloSotto;
var
  LVeil: TXcomTrueColorPixels;
  LUnder: Cardinal;
  LFrame: Cardinal;
  LChannel: Integer;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(1, 1, 2, $80FFFFFF);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 1, 1, LVeil, 1);
  FScreen.Flip;
  LUnder := ColorOf(FScreen.GetSurface.GetPixel(10, 20));
  LFrame := FrameAt(21, 41);
  // half white over the color: each channel is half way to 255, within the rounding
  for LChannel := 0 to 2 do
    Assert.IsTrue(Abs(Integer((LFrame shr (LChannel * 8)) and $FF) -
      (Integer((LUnder shr (LChannel * 8)) and $FF) + 255) div 2) <= 2, Format('canale %d', [LChannel]));
end;

procedure TTestXcomTrueColorTint.UnVeloAScalaUnoDovrebbeDareIlColoreAlPixelDelGioco;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(320, 200);
  FillBase;
  LVeil := Veil(2, 1, 1, $FF654321);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 1, LVeil, 1);
  FScreen.Flip;
  Assert.AreEqual(Cardinal($FF654321), FrameAt(10, 20));
  Assert.AreEqual(Cardinal($FF654321), FrameAt(11, 20));
  Assert.AreEqual(ColorOf(FScreen.GetSurface.GetPixel(12, 20)), FrameAt(12, 20));
end;

procedure TTestXcomTrueColorTint.UnVeloDovrebbeCoprireIlDettaglioFineDelWidget;
var
  LDetail: TXcomSurface;
  LLayers: IXcomDetailLayers;
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LLayers := FScreen.DetailLayers;
  LDetail := TXcomSurface.Create(8, 8);
  try
    LDetail.Clear(40);
    LLayers.BeginLayer(FScreen.GetSurface, 10, 20, 4, 4);
    FScreen.GetSurface.DrawRect(10, 20, 4, 4, 40);
    LLayers.EndLayer(FScreen.GetSurface, LDetail);
    LVeil := Veil(4, 4, 2, $FF0A0B0C);
    Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 4, 4, LVeil, 1);
    FScreen.Flip;
  finally
    LDetail.Free;
  end;
  Assert.AreEqual(Cardinal($FF0A0B0C), FrameAt(20, 40));
  Assert.AreEqual(Cardinal($FF0A0B0C), FrameAt(27, 47));
end;

procedure TTestXcomTrueColorTint.UnPixelCopertoDopoDovrebbeRestareQuelloDellaBase;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(2, 2, 2, $FF123456);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 2, LVeil, 1);
  FScreen.GetSurface.SetPixel(10, 20, 77);
  FScreen.Flip;
  Assert.AreEqual(ColorOf(77), FrameAt(20, 40));
  Assert.AreEqual(Cardinal($FF123456), FrameAt(22, 40));
end;

procedure TTestXcomTrueColorTint.UnVeloDiMisuraSbagliataDovrebbeEssereIgnorato;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  // one pixel of the veil is missing, and a rectangle that leaves the picture
  LVeil := Veil(2, 2, 2, $FF123456);
  SetLength(LVeil, Length(LVeil) - 1);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 2, LVeil, 1);
  Tints.AddTintLayer(FScreen.GetSurface, 319, 20, 2, 1, Veil(2, 1, 2, $FF123456), 1);
  FScreen.Flip;
  Assert.AreEqual(ColorOf(FScreen.GetSurface.GetPixel(10, 20)), FrameAt(20, 40));
  Assert.AreEqual(ColorOf(FScreen.GetSurface.GetPixel(159, 20)), FrameAt(319, 40));
end;

procedure TTestXcomTrueColorTint.UnVeloUgualeNonDovrebbeRicomporreNessunaRiga;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(4, 3, 2, $80123456);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 4, 3, LVeil, 5);
  FScreen.Flip;
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 4, 3, LVeil, 5);
  FScreen.Flip;
  Assert.AreEqual(0, FComposer.ComposedRows);
end;

procedure TTestXcomTrueColorTint.UnaVersioneNuovaDovrebbeRicomporreSoloLeRigheDelVelo;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(4, 3, 2, $80123456);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 4, 3, LVeil, 5);
  FScreen.Flip;
  LVeil := Veil(4, 3, 2, $FF654321);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 4, 3, LVeil, 6);
  FScreen.Flip;
  Assert.AreEqual(3, FComposer.ComposedRows);
  Assert.AreEqual(Cardinal($FF654321), FrameAt(20, 40));
end;

procedure TTestXcomTrueColorTint.UnVeloCheSparisceDovrebbeTogliereIlColoreDalFotogramma;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(2, 2, 2, $FF123456);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 2, LVeil, 1);
  FScreen.Flip;
  FScreen.Flip;
  Assert.AreEqual(ColorOf(FScreen.GetSurface.GetPixel(10, 20)), FrameAt(20, 40));
  Assert.AreEqual(200, FComposer.ComposedRows);
end;

procedure TTestXcomTrueColorTint.IlVeloDovrebbeValerePerUnSoloFotogramma;
var
  LVeil: TXcomTrueColorPixels;
begin
  MakeScreen(640, 400);
  FillBase;
  LVeil := Veil(2, 2, 2, $FF123456);
  Tints.AddTintLayer(FScreen.GetSurface, 10, 20, 2, 2, LVeil, 1);
  FScreen.Flip;
  FScreen.GetSurface.SetPixel(10, 20, 33);
  FScreen.Flip;
  Assert.AreEqual(ColorOf(33), FrameAt(20, 40));
end;

end.
