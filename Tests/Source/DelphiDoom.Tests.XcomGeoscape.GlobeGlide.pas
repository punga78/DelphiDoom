{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the glide of the globe (issue 208): a jump of the }
{  center becomes a short turn, the short way round                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeGlide;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeGlide;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeGlide = class
  strict private
    const
      EPSILON = 1E-12;
    var
      FGlide: TXcomGlobeGlide;
    procedure CheckRemaining(AExpectedLongitude, AExpectedLatitude: Double);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaSaltiNonDovrebbeMancareNulla;
    [Test]
    procedure IlSaltoDovrebbePartireSoloAlFotogrammaDopo;
    [Test]
    procedure AllInizioDovrebbeMancareTuttoIlSalto;
    [Test]
    procedure AMetaTempoDovrebbeMancareUnQuarto;
    [Test]
    procedure AllaFineNonDovrebbeMancareNulla;
    [Test]
    procedure LaLongitudineDovrebbeGirareDallaParteCorta;
    [Test]
    procedure UnSecondoSaltoDovrebbeSommarsiAQuelloCheResta;
    [Test]
    procedure ResetDovrebbeDimenticareTutto;
    [Test]
    procedure IlTempoDovrebbeEssereGiustoAncheQuandoIMillisecondiFannoIlGiro;
    [Test]
    [TestCase('zero', '0,0,0')]
    [TestCase('poco', '0,500,500')]
    [TestCase('un giro e poco', '1,500,500')]
    [TestCase('quasi un giro', '1,-100,-100')]
    [TestCase('meno un giro e poco', '-1,-500,-500')]
    [TestCase('due giri', '2,300,300')]
    procedure LaSvoltaPiuCortaDovrebbeStareTraMenoPiEPi(ATurns, AMilliradians, AExpectedMilliradians: Integer);
  end;

implementation

uses
  System.Math;

procedure TTestXcomGlobeGlide.Setup;
begin
  FGlide := TXcomGlobeGlide.Create;
end;

procedure TTestXcomGlobeGlide.TearDown;
begin
  FGlide.Free;
end;

procedure TTestXcomGlobeGlide.CheckRemaining(AExpectedLongitude, AExpectedLatitude: Double);
var
  LLongitude: Double;
  LLatitude: Double;
begin
  FGlide.Remaining(LLongitude, LLatitude);
  Assert.AreEqual(AExpectedLongitude, LLongitude, EPSILON, 'longitudine');
  Assert.AreEqual(AExpectedLatitude, LLatitude, EPSILON, 'latitudine');
end;

procedure TTestXcomGlobeGlide.SenzaSaltiNonDovrebbeMancareNulla;
begin
  FGlide.BeginFrame(1000);
  CheckRemaining(0, 0);
  Assert.IsFalse(FGlide.Active);
end;

procedure TTestXcomGlobeGlide.IlSaltoDovrebbePartireSoloAlFotogrammaDopo;
begin
  FGlide.BeginFrame(1000);
  FGlide.Jump(0.4, 0.2);
  CheckRemaining(0, 0);
  FGlide.BeginFrame(1010);
  CheckRemaining(0.4, 0.2);
  Assert.IsTrue(FGlide.Active);
end;

procedure TTestXcomGlobeGlide.AllInizioDovrebbeMancareTuttoIlSalto;
begin
  FGlide.Jump(0.4, -0.2);
  FGlide.BeginFrame(1000);
  CheckRemaining(0.4, -0.2);
end;

procedure TTestXcomGlobeGlide.AMetaTempoDovrebbeMancareUnQuarto;
begin
  FGlide.Jump(0.4, -0.2);
  FGlide.BeginFrame(1000);
  FGlide.BeginFrame(1000 + TXcomGlobeGlide.DURATION div 2);
  CheckRemaining(0.1, -0.05);
end;

procedure TTestXcomGlobeGlide.AllaFineNonDovrebbeMancareNulla;
begin
  FGlide.Jump(0.4, -0.2);
  FGlide.BeginFrame(1000);
  FGlide.BeginFrame(1000 + TXcomGlobeGlide.DURATION);
  CheckRemaining(0, 0);
  Assert.IsFalse(FGlide.Active);
end;

procedure TTestXcomGlobeGlide.LaLongitudineDovrebbeGirareDallaParteCorta;
begin
  // from just before the meridian 0 to just after it: a small turn, not almost a whole one
  FGlide.Jump(2 * PI - 0.1, 0);
  FGlide.BeginFrame(1000);
  CheckRemaining(-0.1, 0);
end;

procedure TTestXcomGlobeGlide.UnSecondoSaltoDovrebbeSommarsiAQuelloCheResta;
begin
  FGlide.Jump(0.4, 0);
  FGlide.BeginFrame(1000);
  FGlide.BeginFrame(1000 + TXcomGlobeGlide.DURATION div 2);
  FGlide.Jump(0.2, 0.3);
  FGlide.BeginFrame(1000 + TXcomGlobeGlide.DURATION div 2);
  // 0.1 was left, the turn starts again from 0.3
  CheckRemaining(0.3, 0.3);
  FGlide.BeginFrame(1000 + TXcomGlobeGlide.DURATION div 2 + TXcomGlobeGlide.DURATION);
  CheckRemaining(0, 0);
end;

procedure TTestXcomGlobeGlide.ResetDovrebbeDimenticareTutto;
begin
  FGlide.Jump(0.4, 0.1);
  FGlide.BeginFrame(1000);
  FGlide.Jump(0.2, 0.2);
  FGlide.Reset;
  FGlide.BeginFrame(1010);
  CheckRemaining(0, 0);
  Assert.IsFalse(FGlide.Active);
end;

procedure TTestXcomGlobeGlide.IlTempoDovrebbeEssereGiustoAncheQuandoIMillisecondiFannoIlGiro;
begin
  FGlide.Jump(0.4, 0);
  FGlide.BeginFrame($FFFFFFFF - 49);
  // 150 ms later the counter has wrapped round
  FGlide.BeginFrame(TXcomGlobeGlide.DURATION div 2 - 50);
  CheckRemaining(0.1, 0);
end;

procedure TTestXcomGlobeGlide.LaSvoltaPiuCortaDovrebbeStareTraMenoPiEPi(ATurns, AMilliradians,
  AExpectedMilliradians: Integer);
begin
  // the angles are whole turns plus thousandths of a radian: the test cases need no decimal separator
  Assert.AreEqual(AExpectedMilliradians / 1000,
    TXcomGlobeGlide.ShortestTurn(ATurns * 2 * PI + AMilliradians / 1000), 1E-9);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomGlobeGlide);

end.
