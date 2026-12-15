{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the atmosphere of the globe (issue 212): a ring   }
{  round the edge, nothing elsewhere, brighter on the side of the sun           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeAtmosphere;

interface

uses
  System.SysUtils, System.Math, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeFinish.Types,
  DelphiDoom.XcomGeoscape.GlobeAtmosphere;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeAtmosphere = class
  strict private
    FView: TXcomGlobeView;
    FTints: TArray<Cardinal>;
    procedure Paint(AScale: Integer);
    function AlphaAt(AX, AY, AScale: Integer): Cardinal;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure IlCentroEGliAngoliDovrebberoRestareVuoti;
    [Test]
    procedure FuoriDallaFasciaDelBagliorenonDovrebbeEsserciNulla;
    [Test]
    procedure UnPixelFuoriDalBordoDovrebbeAvereUnBagliore;
    [Test]
    procedure IlBagliorenDovrebbeSvanireAllontanandosi;
    [Test]
    procedure LaFoschiaDentroIlBordoDovrebbeCrescereVersoIlLimbo;
    [Test]
    procedure LaParteDelSoleDovrebbeEssereDiPiuDiQuellaDellaNotte;
    [Test]
    procedure LAnelloDovrebbeAvereLoStessoAspettoAOgniScala;
    [Test]
    procedure LaMisuraDelVeloDovrebbeSeguireLaScala;
  end;

implementation

const
  WIDTH = 256;
  HEIGHT = 200;

procedure TTestXcomGlobeAtmosphere.Setup;
begin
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

procedure TTestXcomGlobeAtmosphere.Paint(AScale: Integer);
begin
  SetLength(FTints, WIDTH * AScale * HEIGHT * AScale);
  FillChar(FTints[0], Length(FTints) * SizeOf(Cardinal), 0);
  TXcomGlobeAtmosphere.Paint(FView, AScale, FTints);
end;

function TTestXcomGlobeAtmosphere.AlphaAt(AX, AY, AScale: Integer): Cardinal;
begin
  Result := FTints[AY * WIDTH * AScale + AX] shr 24;
end;

procedure TTestXcomGlobeAtmosphere.IlCentroEGliAngoliDovrebberoRestareVuoti;
begin
  Paint(1);
  Assert.AreEqual(Cardinal(0), AlphaAt(128, 100, 1));
  Assert.AreEqual(Cardinal(0), AlphaAt(0, 0, 1));
  Assert.AreEqual(Cardinal(0), AlphaAt(255, 199, 1));
  Assert.AreEqual(Cardinal(0), AlphaAt(128 + 60, 100, 1));
end;

procedure TTestXcomGlobeAtmosphere.FuoriDallaFasciaDelBagliorenonDovrebbeEsserciNulla;
var
  LReach: Integer;
begin
  Paint(1);
  LReach := 90 + Ceil(TXcomGlobeAtmosphere.GlowWidth(90)) + 1;
  Assert.AreEqual(Cardinal(0), AlphaAt(128 + LReach, 100, 1));
  Assert.AreEqual(Cardinal(0), AlphaAt(128 - LReach, 100, 1));
end;

procedure TTestXcomGlobeAtmosphere.UnPixelFuoriDalBordoDovrebbeAvereUnBagliore;
begin
  Paint(1);
  Assert.IsTrue(AlphaAt(128 + 92, 100, 1) > 0);
  Assert.IsTrue(AlphaAt(128, 100 - 92, 1) > 0);
end;

procedure TTestXcomGlobeAtmosphere.IlBagliorenDovrebbeSvanireAllontanandosi;
begin
  Paint(1);
  Assert.IsTrue(AlphaAt(128 + 91, 100, 1) > AlphaAt(128 + 93, 100, 1));
  Assert.IsTrue(AlphaAt(128 + 93, 100, 1) >= AlphaAt(128 + 95, 100, 1));
end;

procedure TTestXcomGlobeAtmosphere.LaFoschiaDentroIlBordoDovrebbeCrescereVersoIlLimbo;
begin
  Paint(1);
  Assert.IsTrue(AlphaAt(128 + 89, 100, 1) > AlphaAt(128 + 87, 100, 1));
  Assert.IsTrue(AlphaAt(128 + 87, 100, 1) >= AlphaAt(128 + 86, 100, 1));
end;

procedure TTestXcomGlobeAtmosphere.LaParteDelSoleDovrebbeEssereDiPiuDiQuellaDellaNotte;
begin
  // the sun on the right: the air on the right is lit, the one on the left is not
  FView.SunX := 1;
  FView.SunZ := 0;
  Paint(1);
  Assert.IsTrue(AlphaAt(128 + 91, 100, 1) > AlphaAt(128 - 91, 100, 1) * 2);
  Assert.IsTrue(AlphaAt(128 - 91, 100, 1) > 0, 'la notte non dovrebbe essere senza aria');
end;

procedure TTestXcomGlobeAtmosphere.LAnelloDovrebbeAvereLoStessoAspettoAOgniScala;
var
  LScale: Integer;
  LCount: Integer;
  LIndex: Integer;
  LFirst: Integer;
begin
  Paint(1);
  LFirst := 0;
  for LIndex := 0 to High(FTints) do
    if FTints[LIndex] shr 24 > 0 then
      Inc(LFirst);
  for LScale := 2 to 4 do
  begin
    Paint(LScale);
    LCount := 0;
    for LIndex := 0 to High(FTints) do
      if FTints[LIndex] shr 24 > 0 then
        Inc(LCount);
    // the same ring: the pixels of the display are the scale squared times the ones of the game, within 5 percent
    Assert.IsTrue(Abs(LCount / (LScale * LScale) - LFirst) < LFirst * 0.05,
      Format('scala %d: %d contro %d', [LScale, LCount, LFirst]));
  end;
end;

procedure TTestXcomGlobeAtmosphere.LaMisuraDelVeloDovrebbeSeguireLaScala;
begin
  Paint(3);
  Assert.AreEqual(WIDTH * 3 * HEIGHT * 3, Integer(Length(FTints)));
  Assert.IsTrue(AlphaAt((128 + 92) * 3, 100 * 3, 3) > 0);
end;

end.
