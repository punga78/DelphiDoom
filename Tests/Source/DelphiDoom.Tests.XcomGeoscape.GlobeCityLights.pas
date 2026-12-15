{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the lights of the cities of the globe (issue      }
{  212): only on the night side, not on the far side, at the place of the      }
{  city                                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeCityLights;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeFinish.Types,
  DelphiDoom.XcomGeoscape.GlobeCityLights;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeCityLights = class
  strict private
    FView: TXcomGlobeView;
    FTints: TArray<Cardinal>;
    function City(ALongitude, ALatitude: Double): TXcomGlobePoints;
    procedure Paint(const ACities: TXcomGlobePoints; AScale: Integer);
    function Lit: Integer;
    /// <summary>The opacity of a pixel of the row of the city at scale 4, that many pixels right of its place</summary>
    function AlphaAt4(ARight: Integer): Cardinal;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure UnaCittaNellaNotteDovrebbeEssereAlPostoGiusto;
    [Test]
    procedure UnaCittaDiGiornoNonDovrebbeBrillare;
    [Test]
    procedure UnaCittaDallAltraParteNonDovrebbeBrillare;
    [Test]
    procedure LaLuceDovrebbeEssereCalda;
    [Test]
    procedure LaLuceDovrebbeSvanireAllontanandosiDalCentro;
    [Test]
    procedure UnaCittaVicinoAlLimboDovrebbeBrillareMenoDiUnaAlCentro;
    [Test]
    procedure DueCittaDovrebberoAccendereITuttiIPixelDiOgnunaDelleDue;
    [Test]
    procedure UnaListaVuotaNonDovrebbeToccareNulla;
    [Test]
    procedure ALaScalaMaggioreLaCittaDovrebbeStareNelPuntoDelloSchermoCorrispondente;
  end;

implementation

const
  WIDTH = 256;
  HEIGHT = 200;

procedure TTestXcomGlobeCityLights.Setup;
begin
  FView := Default(TXcomGlobeView);
  FView.Width := WIDTH;
  FView.Height := HEIGHT;
  FView.CenterX := 128;
  FView.CenterY := 100;
  FView.Radius := 90;
  // the sun behind the globe: the whole side we see is in the night
  FView.SunX := 0;
  FView.SunY := 0;
  FView.SunZ := -1;
end;

function TTestXcomGlobeCityLights.City(ALongitude, ALatitude: Double): TXcomGlobePoints;
begin
  SetLength(Result, 1);
  Result[0].Longitude := ALongitude;
  Result[0].Latitude := ALatitude;
end;

procedure TTestXcomGlobeCityLights.Paint(const ACities: TXcomGlobePoints; AScale: Integer);
begin
  SetLength(FTints, WIDTH * AScale * HEIGHT * AScale);
  FillChar(FTints[0], Length(FTints) * SizeOf(Cardinal), 0);
  TXcomGlobeCityLights.Paint(FView, ACities, AScale, FTints);
end;

function TTestXcomGlobeCityLights.Lit: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to High(FTints) do
    if FTints[LIndex] shr 24 > 0 then
      Inc(Result);
end;

function TTestXcomGlobeCityLights.AlphaAt4(ARight: Integer): Cardinal;
begin
  Result := FTints[(100 * 4) * WIDTH * 4 + 128 * 4 + ARight] shr 24;
end;

procedure TTestXcomGlobeCityLights.UnaCittaNellaNotteDovrebbeEssereAlPostoGiusto;
var
  LX: Double;
  LY: Double;
  LStrength: Double;
begin
  Assert.IsTrue(TXcomGlobeCityLights.Locate(FView, City(0.3, 0.2)[0], LX, LY, LStrength));
  // polarToCart: x = r cos(lat) sin(lon), y = r (cos(cenLat) sin(lat) - ...) with the center at (0, 0)
  Assert.AreEqual(128 + 90 * Cos(0.2) * Sin(0.3), LX, 1E-9);
  Assert.AreEqual(100 + 90 * Sin(0.2), LY, 1E-9);
  Assert.IsTrue(LStrength > 0);
  Paint(City(0.3, 0.2), 1);
  Assert.IsTrue(FTints[Trunc(LY) * WIDTH + Trunc(LX)] shr 24 > 0);
end;

procedure TTestXcomGlobeCityLights.UnaCittaDiGiornoNonDovrebbeBrillare;
var
  LX: Double;
  LY: Double;
  LStrength: Double;
begin
  FView.SunZ := 1;
  Assert.IsFalse(TXcomGlobeCityLights.Locate(FView, City(0.3, 0.2)[0], LX, LY, LStrength));
  Paint(City(0.3, 0.2), 1);
  Assert.AreEqual(0, Lit);
end;

procedure TTestXcomGlobeCityLights.UnaCittaDallAltraParteNonDovrebbeBrillare;
var
  LX: Double;
  LY: Double;
  LStrength: Double;
begin
  Assert.IsFalse(TXcomGlobeCityLights.Locate(FView, City(PI, 0)[0], LX, LY, LStrength));
  Paint(City(PI + 0.1, 0.1), 1);
  Assert.AreEqual(0, Lit);
end;

procedure TTestXcomGlobeCityLights.LaLuceDovrebbeEssereCalda;
var
  LPixel: Cardinal;
begin
  Paint(City(0, 0), 1);
  LPixel := FTints[100 * WIDTH + 128];
  Assert.IsTrue(LPixel shr 24 > 0);
  // more red than blue
  Assert.IsTrue(((LPixel shr 16) and $FF) > (LPixel and $FF));
end;

procedure TTestXcomGlobeCityLights.LaLuceDovrebbeSvanireAllontanandosiDalCentro;
begin
  Paint(City(0, 0), 4);
  Assert.IsTrue(AlphaAt4(0) > AlphaAt4(4));
  Assert.IsTrue(AlphaAt4(4) >= AlphaAt4(8));
end;

procedure TTestXcomGlobeCityLights.UnaCittaVicinoAlLimboDovrebbeBrillareMenoDiUnaAlCentro;
var
  LX: Double;
  LY: Double;
  LCenter: Double;
  LEdge: Double;
begin
  Assert.IsTrue(TXcomGlobeCityLights.Locate(FView, City(0, 0)[0], LX, LY, LCenter));
  Assert.IsTrue(TXcomGlobeCityLights.Locate(FView, City(1.4, 0)[0], LX, LY, LEdge));
  Assert.IsTrue(LEdge < LCenter);
end;

procedure TTestXcomGlobeCityLights.DueCittaDovrebberoAccendereITuttiIPixelDiOgnunaDelleDue;
var
  LCities: TXcomGlobePoints;
  LOne: Integer;
begin
  Paint(City(0, 0), 1);
  LOne := Lit;
  SetLength(LCities, 2);
  LCities[0].Longitude := 0;
  LCities[0].Latitude := 0;
  LCities[1].Longitude := 0.5;
  LCities[1].Latitude := 0.3;
  Paint(LCities, 1);
  Assert.IsTrue(Lit > LOne);
  Assert.IsTrue(Lit <= 2 * LOne + 2);
end;

procedure TTestXcomGlobeCityLights.UnaListaVuotaNonDovrebbeToccareNulla;
var
  LNone: TXcomGlobePoints;
begin
  LNone := nil;
  Paint(LNone, 2);
  Assert.AreEqual(0, Lit);
end;

procedure TTestXcomGlobeCityLights.ALaScalaMaggioreLaCittaDovrebbeStareNelPuntoDelloSchermoCorrispondente;
var
  LX: Double;
  LY: Double;
  LStrength: Double;
begin
  Assert.IsTrue(TXcomGlobeCityLights.Locate(FView, City(0.4, -0.3)[0], LX, LY, LStrength));
  Paint(City(0.4, -0.3), 3);
  Assert.IsTrue(FTints[Trunc(LY * 3) * WIDTH * 3 + Trunc(LX * 3)] shr 24 > 0);
end;

end.
