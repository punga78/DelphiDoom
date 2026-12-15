{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the walking phase that the picture of a unit      }
{  shows while it is drawn behind its step (issue 208)                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.SpritePhase;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomBattlescape.SpritePhase,
  DelphiDoom.XcomBattlescape.WalkSmoother;

type
  [TestFixture]
  [Category('xcom-battlescape')]
  TTestXcomSpritePhase = class
  strict private
    FPhase: TXcomSpritePhase;
    FUnit: TObject;
    FOther: TObject;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('Fase 3, intera', '3,1000,2')]
    [TestCase('Fase 3, piu di meta', '3,501,2')]
    [TestCase('Fase 3, meta esatta', '3,500,3')]
    [TestCase('Fase 3, meno di meta', '3,499,3')]
    [TestCase('Fase 3, ferma', '3,0,3')]
    [TestCase('Fase 0, piu di meta', '0,800,7')]
    [TestCase('Fase 7, piu di meta', '7,800,6')]
    [TestCase('Fase 0, ferma', '0,0,0')]
    procedure LaRegolaDovrebbeMostrareLaFasePrecedenteSoloOltreMezzoPasso(AWalkingPhase, ARemaining,
      AExpected: Integer);
    [Test]
    procedure UnaUnitaMaiVistaDovrebbeMostrareLaFaseDellaBattaglia;
    [Test]
    procedure DovrebbeMostrareLaFasePrecedenteFinchePassaMetaPasso;
    [Test]
    procedure ChiSiFermaDovrebbeMostrareLaFaseDellaBattaglia;
    [Test]
    procedure LeUnitaDovrebberoEssereIndipendenti;
    [Test]
    procedure UnDisegnoSenzaLaClasseDovrebbeValereComeLaFaseDellaBattaglia;
    [Test]
    procedure IlDisegnoDovrebbeEssereVecchioQuandoLaFaseDaMostrareCambia;
    [Test]
    procedure IlCambioDiFaseDellaBattagliaDovrebbeEssereRidisegnatoSoloDopoMezzoPasso;
    [Test]
    procedure ResetDovrebbeDimenticareTutto;
  end;

implementation

const
  HALF = TXcomWalkSmoother.WHOLE div 2;

procedure TTestXcomSpritePhase.Setup;
begin
  FPhase := TXcomSpritePhase.Create;
  FUnit := TObject.Create;
  FOther := TObject.Create;
end;

procedure TTestXcomSpritePhase.TearDown;
begin
  FOther.Free;
  FUnit.Free;
  FPhase.Free;
end;

procedure TTestXcomSpritePhase.LaRegolaDovrebbeMostrareLaFasePrecedenteSoloOltreMezzoPasso(AWalkingPhase, ARemaining,
  AExpected: Integer);
begin
  Assert.AreEqual(AExpected, TXcomSpritePhase.PhaseShown(AWalkingPhase, ARemaining));
end;

procedure TTestXcomSpritePhase.UnaUnitaMaiVistaDovrebbeMostrareLaFaseDellaBattaglia;
var
  LWalkingPhase: Integer;
begin
  for LWalkingPhase := 0 to TXcomSpritePhase.PHASES - 1 do
    Assert.AreEqual(LWalkingPhase, FPhase.WalkingPhase(FUnit, LWalkingPhase));
end;

procedure TTestXcomSpritePhase.DovrebbeMostrareLaFasePrecedenteFinchePassaMetaPasso;
begin
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  Assert.AreEqual(4, FPhase.WalkingPhase(FUnit, 5));
  FPhase.SetRemaining(FUnit, HALF + 1);
  Assert.AreEqual(4, FPhase.WalkingPhase(FUnit, 5));
  FPhase.SetRemaining(FUnit, HALF);
  Assert.AreEqual(5, FPhase.WalkingPhase(FUnit, 5));
end;

procedure TTestXcomSpritePhase.ChiSiFermaDovrebbeMostrareLaFaseDellaBattaglia;
begin
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  // the smoother answers 0 for a unit that does not walk
  FPhase.SetRemaining(FUnit, 0);
  Assert.AreEqual(0, FPhase.WalkingPhase(FUnit, 0));
end;

procedure TTestXcomSpritePhase.LeUnitaDovrebberoEssereIndipendenti;
begin
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  Assert.AreEqual(2, FPhase.WalkingPhase(FUnit, 3));
  Assert.AreEqual(3, FPhase.WalkingPhase(FOther, 3));
end;

procedure TTestXcomSpritePhase.UnDisegnoSenzaLaClasseDovrebbeValereComeLaFaseDellaBattaglia;
begin
  Assert.IsFalse(FPhase.IsStale(FUnit, 3));
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  Assert.IsTrue(FPhase.IsStale(FUnit, 3));
end;

procedure TTestXcomSpritePhase.IlDisegnoDovrebbeEssereVecchioQuandoLaFaseDaMostrareCambia;
begin
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  FPhase.SetDrawn(FUnit, 3);
  Assert.IsFalse(FPhase.IsStale(FUnit, 3));
  FPhase.SetRemaining(FUnit, HALF);
  Assert.IsTrue(FPhase.IsStale(FUnit, 3));
  FPhase.SetDrawn(FUnit, 3);
  Assert.IsFalse(FPhase.IsStale(FUnit, 3));
end;

procedure TTestXcomSpritePhase.IlCambioDiFaseDellaBattagliaDovrebbeEssereRidisegnatoSoloDopoMezzoPasso;
begin
  // phase 3 shown, then the battle goes to phase 4: the picture of 3 is right until half of the step is walked
  FPhase.SetDrawn(FUnit, 3);
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  Assert.IsFalse(FPhase.IsStale(FUnit, 4));
  FPhase.SetRemaining(FUnit, HALF - 1);
  Assert.IsTrue(FPhase.IsStale(FUnit, 4));
end;

procedure TTestXcomSpritePhase.ResetDovrebbeDimenticareTutto;
begin
  FPhase.SetRemaining(FUnit, TXcomWalkSmoother.WHOLE);
  FPhase.SetDrawn(FUnit, 3);
  FPhase.Reset;
  Assert.AreEqual(3, FPhase.WalkingPhase(FUnit, 3));
  Assert.IsFalse(FPhase.IsStale(FUnit, 3));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSpritePhase);

end.
