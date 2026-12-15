{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the veil of the finish of the globe (issue 212):  }
{  made once for a view, kept while nothing changes, with the effects that     }
{  are on and no others                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeFinish;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeFinish.Types,
  DelphiDoom.XcomGeoscape.GlobeFinish;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeFinish = class
  strict private
    FView: TXcomGlobeView;
    FFinish: TXcomGlobeFinish;
    FCities: TXcomGlobePoints;
    function Covered(AColumn1, ARow1, AColumn2, ARow2, AScale: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaPrimaVoltaDovrebbeFareIlVelo;
    [Test]
    procedure LaStessaVistaNonDovrebbeRifareIlVelo;
    [Test]
    procedure UnaVistaDiversaDovrebbeRifareIlVeloConUnaVersioneNuova;
    [Test]
    procedure UnaScalaDiversaDovrebbeRifareIlVelo;
    [Test]
    procedure UnEffettoInPiuDovrebbeRifareIlVelo;
    [Test]
    procedure IlSoleCheSiMuoveDiPocoNonDovrebbeRifareIlVelo;
    [Test]
    procedure IlSoleCheSiMuoveDiPiuDovrebbeRifareIlVelo;
    [Test]
    procedure SenzaEffettiIlVeloDovrebbeEssereVuoto;
    [Test]
    procedure LaMisuraDelVeloDovrebbeSeguireLaScala;
    [Test]
    procedure SoloLAtmosferaNonDovrebbeToccareIlCentroDelGlobo;
    [Test]
    procedure SoloLeLuciNonDovrebbeToccareFuoriDallaCitta;
    [Test]
    procedure UnaVistaVuotaNonDovrebbeFareNulla;
  end;

implementation

const
  WIDTH = 256;
  HEIGHT = 200;

procedure TTestXcomGlobeFinish.Setup;
begin
  FFinish := TXcomGlobeFinish.Create;
  FView := Default(TXcomGlobeView);
  FView.Width := WIDTH;
  FView.Height := HEIGHT;
  FView.CenterX := 128;
  FView.CenterY := 100;
  FView.Radius := 90;
  FView.SunZ := -1;
  SetLength(FCities, 1);
  FCities[0].Longitude := 0;
  FCities[0].Latitude := 0;
end;

procedure TTestXcomGlobeFinish.TearDown;
begin
  FFinish.Free;
end;

function TTestXcomGlobeFinish.Covered(AColumn1, ARow1, AColumn2, ARow2, AScale: Integer): Integer;
var
  LColumn: Integer;
  LRow: Integer;
begin
  Result := 0;
  for LRow := ARow1 * AScale to ARow2 * AScale - 1 do
    for LColumn := AColumn1 * AScale to AColumn2 * AScale - 1 do
      if FFinish.Tints[LRow * WIDTH * AScale + LColumn] shr 24 > 0 then
        Inc(Result);
end;

procedure TTestXcomGlobeFinish.LaPrimaVoltaDovrebbeFareIlVelo;
begin
  Assert.IsTrue(FFinish.Prepare(FView, [gfAtmosphere], FCities, 1));
  Assert.AreEqual(1, FFinish.Version);
end;

procedure TTestXcomGlobeFinish.LaStessaVistaNonDovrebbeRifareIlVelo;
begin
  FFinish.Prepare(FView, [gfAtmosphere, gfCityLights], FCities, 2);
  Assert.IsFalse(FFinish.Prepare(FView, [gfAtmosphere, gfCityLights], FCities, 2));
  Assert.AreEqual(1, FFinish.Version);
end;

procedure TTestXcomGlobeFinish.UnaVistaDiversaDovrebbeRifareIlVeloConUnaVersioneNuova;
begin
  FFinish.Prepare(FView, [gfAtmosphere], FCities, 1);
  FView.CenterLongitude := 0.2;
  Assert.IsTrue(FFinish.Prepare(FView, [gfAtmosphere], FCities, 1));
  Assert.AreEqual(2, FFinish.Version);
  FView.Radius := 120;
  Assert.IsTrue(FFinish.Prepare(FView, [gfAtmosphere], FCities, 1));
  Assert.AreEqual(3, FFinish.Version);
end;

procedure TTestXcomGlobeFinish.UnaScalaDiversaDovrebbeRifareIlVelo;
begin
  FFinish.Prepare(FView, [gfAtmosphere], FCities, 1);
  Assert.IsTrue(FFinish.Prepare(FView, [gfAtmosphere], FCities, 2));
end;

procedure TTestXcomGlobeFinish.UnEffettoInPiuDovrebbeRifareIlVelo;
begin
  FFinish.Prepare(FView, [gfAtmosphere], FCities, 1);
  Assert.IsTrue(FFinish.Prepare(FView, [gfAtmosphere, gfClouds], FCities, 1));
  Assert.IsTrue(FFinish.Prepare(FView, [gfClouds], FCities, 1));
end;

procedure TTestXcomGlobeFinish.IlSoleCheSiMuoveDiPocoNonDovrebbeRifareIlVelo;
begin
  FFinish.Prepare(FView, [gfAtmosphere, gfCityLights, gfClouds], FCities, 1);
  FView.SunX := 0.001;
  FView.CloudAngle := 0.005;
  Assert.IsFalse(FFinish.Prepare(FView, [gfAtmosphere, gfCityLights, gfClouds], FCities, 1));
end;

procedure TTestXcomGlobeFinish.IlSoleCheSiMuoveDiPiuDovrebbeRifareIlVelo;
begin
  FFinish.Prepare(FView, [gfAtmosphere], FCities, 1);
  FView.SunX := 0.2;
  Assert.IsTrue(FFinish.Prepare(FView, [gfAtmosphere], FCities, 1));
end;

procedure TTestXcomGlobeFinish.SenzaEffettiIlVeloDovrebbeEssereVuoto;
var
  LIndex: Integer;
begin
  FFinish.Prepare(FView, [], FCities, 2);
  for LIndex := 0 to High(FFinish.Tints) do
    if FFinish.Tints[LIndex] <> 0 then
      Assert.Fail('un pixel del velo non e'' vuoto');
end;

procedure TTestXcomGlobeFinish.LaMisuraDelVeloDovrebbeSeguireLaScala;
begin
  FFinish.Prepare(FView, [gfAtmosphere], FCities, 3);
  Assert.AreEqual(WIDTH * 3 * HEIGHT * 3, Integer(Length(FFinish.Tints)));
end;

procedure TTestXcomGlobeFinish.SoloLAtmosferaNonDovrebbeToccareIlCentroDelGlobo;
begin
  FFinish.Prepare(FView, [gfAtmosphere], FCities, 1);
  Assert.AreEqual(0, Covered(100, 70, 156, 130, 1));
  Assert.IsTrue(Covered(0, 0, WIDTH, HEIGHT, 1) > 500);
end;

procedure TTestXcomGlobeFinish.SoloLeLuciNonDovrebbeToccareFuoriDallaCitta;
begin
  FFinish.Prepare(FView, [gfCityLights], FCities, 1);
  Assert.AreEqual(0, Covered(0, 0, 100, HEIGHT, 1));
  Assert.AreEqual(0, Covered(160, 0, WIDTH, HEIGHT, 1));
  Assert.IsTrue(Covered(120, 92, 136, 108, 1) > 0);
end;

procedure TTestXcomGlobeFinish.UnaVistaVuotaNonDovrebbeFareNulla;
begin
  FView.Width := 0;
  Assert.IsFalse(FFinish.Prepare(FView, [gfAtmosphere], FCities, 1));
  Assert.AreEqual(0, FFinish.Version);
end;

end.
