{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the clouds of the globe (issue 212): the same     }
{  cover every time, tied to the earth and not to the screen, dim in the       }
{  night, kept while the view stays                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeClouds;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeFinish.Types,
  DelphiDoom.XcomGeoscape.GlobeClouds;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeClouds = class
  strict private
    FView: TXcomGlobeView;
    FClouds: TXcomGlobeClouds;
    FTints: TArray<Cardinal>;
    procedure Paint(AScale: Integer);
    function Covered: Integer;
    function RedSum: Int64;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LoStessoPuntoDovrebbeDareLaStessaNuvolosita;
    [Test]
    procedure LaNuvolositaDovrebbeStareTraZeroEUno;
    [Test]
    procedure IlCieloDovrebbeAvereSiaNuvoleSiaSereno;
    [Test]
    procedure LeNuvoleDovrebberoSeguireLaTerraEnonLoSchermo;
    [Test]
    procedure IlTempoDovrebbeSpostareLeNuvole;
    [Test]
    procedure FuoriDalDiscoNonDovrebbeEsserciNulla;
    [Test]
    procedure DentroIlDiscoDovrebbeEsserciQualcosa;
    [Test]
    procedure DiNotteLeNuvoleDovrebberoEssereSpente;
    [Test]
    procedure LaCoperturaDovrebbeRifarsiSoloQuandoCambiaLaVista;
    [Test]
    procedure UnPiccoloPassoDelTempoNonDovrebbeRifareLaCopertura;
    [Test]
    procedure LeNuvoleDovrebberoAvereLaStessaDiffusioneAOgniScala;
  end;

implementation

const
  WIDTH = 256;
  HEIGHT = 200;

procedure TTestXcomGlobeClouds.Setup;
begin
  FClouds := TXcomGlobeClouds.Create;
  FView := Default(TXcomGlobeView);
  FView.Width := WIDTH;
  FView.Height := HEIGHT;
  FView.CenterX := 128;
  FView.CenterY := 100;
  FView.Radius := 90;
  FView.SunX := 0;
  FView.SunY := 0;
  FView.SunZ := 1;
end;

procedure TTestXcomGlobeClouds.TearDown;
begin
  FClouds.Free;
end;

procedure TTestXcomGlobeClouds.Paint(AScale: Integer);
begin
  SetLength(FTints, WIDTH * AScale * HEIGHT * AScale);
  FillChar(FTints[0], Length(FTints) * SizeOf(Cardinal), 0);
  FClouds.Paint(FView, AScale, FTints);
end;

function TTestXcomGlobeClouds.Covered: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to High(FTints) do
    if FTints[LIndex] shr 24 > 0 then
      Inc(Result);
end;

function TTestXcomGlobeClouds.RedSum: Int64;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to High(FTints) do
    if FTints[LIndex] shr 24 > 0 then
      Result := Result + Int64((FTints[LIndex] shr 16) and $FF) * (FTints[LIndex] shr 24);
end;

procedure TTestXcomGlobeClouds.LoStessoPuntoDovrebbeDareLaStessaNuvolosita;
begin
  Assert.AreEqual(TXcomGlobeClouds.Thickness(FView, 0.1, -0.2, Sqrt(1 - 0.05)),
    TXcomGlobeClouds.Thickness(FView, 0.1, -0.2, Sqrt(1 - 0.05)), 0);
end;

procedure TTestXcomGlobeClouds.LaNuvolositaDovrebbeStareTraZeroEUno;
var
  LIndex: Integer;
  LValue: Double;
begin
  for LIndex := 0 to 499 do
  begin
    LValue := TXcomGlobeClouds.Thickness(FView, Sin(LIndex * 0.7) * 0.6, Cos(LIndex * 1.3) * 0.5,
      Sqrt(1 - Sqr(Sin(LIndex * 0.7) * 0.6) - Sqr(Cos(LIndex * 1.3) * 0.5)));
    Assert.IsTrue((LValue >= 0) and (LValue <= 1), Format('valore %f', [LValue]));
  end;
end;

procedure TTestXcomGlobeClouds.IlCieloDovrebbeAvereSiaNuvoleSiaSereno;
var
  LIndex: Integer;
  LClear: Integer;
  LCloudy: Integer;
  LValue: Double;
begin
  LClear := 0;
  LCloudy := 0;
  for LIndex := 0 to 1999 do
  begin
    LValue := TXcomGlobeClouds.Thickness(FView, Sin(LIndex * 0.37) * 0.7, Cos(LIndex * 0.91) * 0.6,
      Sqrt(1 - Sqr(Sin(LIndex * 0.37) * 0.7) - Sqr(Cos(LIndex * 0.91) * 0.6)));
    if LValue < 0.05 then
      Inc(LClear);
    if LValue > 0.5 then
      Inc(LCloudy);
  end;
  Assert.IsTrue(LClear > 200, Format('sereno %d', [LClear]));
  Assert.IsTrue(LCloudy > 100, Format('nuvolo %d', [LCloudy]));
end;

procedure TTestXcomGlobeClouds.LeNuvoleDovrebberoSeguireLaTerraEnonLoSchermo;
var
  LShifted: TXcomGlobeView;
  LIndex: Integer;
  LLongitude: Double;
  LLatitude: Double;
begin
  // the place at longitude 0.3, latitude 0.2 seen from a view centered at 0 and from one centered at 0.3, 0.2
  LShifted := FView;
  LShifted.CenterLongitude := 0.3;
  LShifted.CenterLatitude := 0.2;
  for LIndex := 0 to 19 do
  begin
    LLongitude := 0.3 + LIndex * 0.03;
    LLatitude := 0.2 - LIndex * 0.02;
    Assert.AreEqual(
      TXcomGlobeClouds.Thickness(FView, Cos(LLatitude) * Sin(LLongitude), Sin(LLatitude),
        Cos(LLatitude) * Cos(LLongitude)),
      TXcomGlobeClouds.Thickness(LShifted,
        Cos(LLatitude) * Sin(LLongitude - 0.3),
        Cos(0.2) * Sin(LLatitude) - Sin(0.2) * Cos(LLatitude) * Cos(LLongitude - 0.3),
        Sin(0.2) * Sin(LLatitude) + Cos(0.2) * Cos(LLatitude) * Cos(LLongitude - 0.3)), 1E-9,
      Format('punto %d', [LIndex]));
  end;
end;

procedure TTestXcomGlobeClouds.IlTempoDovrebbeSpostareLeNuvole;
var
  LLater: TXcomGlobeView;
  LIndex: Integer;
  LDifferent: Integer;
begin
  LLater := FView;
  LLater.CloudAngle := 1.0;
  LDifferent := 0;
  for LIndex := 0 to 99 do
    if Abs(TXcomGlobeClouds.Thickness(FView, 0.3, LIndex * 0.005, 0.9) - TXcomGlobeClouds.Thickness(LLater, 0.3,
      LIndex * 0.005, 0.9)) > 0.01 then
      Inc(LDifferent);
  Assert.IsTrue(LDifferent > 20, Format('differenti %d', [LDifferent]));
end;

procedure TTestXcomGlobeClouds.FuoriDalDiscoNonDovrebbeEsserciNulla;
begin
  Paint(1);
  Assert.AreEqual(Cardinal(0), FTints[0] shr 24);
  Assert.AreEqual(Cardinal(0), FTints[199 * WIDTH + 255] shr 24);
  Assert.AreEqual(Cardinal(0), FTints[100 * WIDTH + 128 + 95] shr 24);
end;

procedure TTestXcomGlobeClouds.DentroIlDiscoDovrebbeEsserciQualcosa;
begin
  Paint(1);
  Assert.IsTrue(Covered > 1000, Format('coperti %d', [Covered]));
end;

procedure TTestXcomGlobeClouds.DiNotteLeNuvoleDovrebberoEssereSpente;
var
  LDay: Int64;
begin
  Paint(1);
  LDay := RedSum;
  FView.SunZ := -1;
  Paint(1);
  Assert.IsTrue(RedSum < LDay div 3);
end;

procedure TTestXcomGlobeClouds.LaCoperturaDovrebbeRifarsiSoloQuandoCambiaLaVista;
begin
  Paint(1);
  Paint(2);
  Paint(3);
  Assert.AreEqual(1, FClouds.Builds);
  FView.CenterLongitude := 0.1;
  Paint(1);
  Assert.AreEqual(2, FClouds.Builds);
  FView.CloudAngle := 0.5;
  Paint(1);
  Assert.AreEqual(3, FClouds.Builds);
end;

procedure TTestXcomGlobeClouds.UnPiccoloPassoDelTempoNonDovrebbeRifareLaCopertura;
begin
  Paint(1);
  FView.CloudAngle := 0.004;
  FView.SunX := 0.001;
  Paint(1);
  Assert.AreEqual(1, FClouds.Builds);
end;

procedure TTestXcomGlobeClouds.LeNuvoleDovrebberoAvereLaStessaDiffusioneAOgniScala;
var
  LFirst: Integer;
  LScale: Integer;
begin
  Paint(1);
  LFirst := Covered;
  for LScale := 2 to 4 do
  begin
    Paint(LScale);
    Assert.IsTrue(Abs(Covered / (LScale * LScale) - LFirst) < LFirst * 0.06,
      Format('scala %d: %d contro %d', [LScale, Covered div (LScale * LScale), LFirst]));
  end;
end;

end.
