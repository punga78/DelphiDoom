{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the drawing of a walking unit between two steps   }
{  of the battle (issue 208)                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.WalkSmoother;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomBattlescape.WalkSmoother;

type
  [TestFixture]
  [Category('xcom-battlescape')]
  TTestXcomWalkSmoother = class
  strict private
    FSmoother: TXcomWalkSmoother;
    FUnit: TObject;
    function At(AMilliseconds: Cardinal; APhase: Integer; ADirection: Integer = 0;
      AWalking: Boolean = True): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlPrimoPassoNonDovrebbeRestareIndietro;
    [Test]
    procedure DovrebbeRestareIndietroAlCambioDiFaseEPoiRaggiungere;
    [Test]
    procedure LeRichiesteDiUnFotogrammaDovrebberoAvereLaStessaRisposta;
    [Test]
    procedure ChiSiFermaDovrebbeEssereDimenticato;
    [Test]
    procedure UnCambioDiDirezioneNonDovrebbeRitardare;
    [Test]
    procedure UnaPausaLungaNonDovrebbeContareComeUnPasso;
    [Test]
    procedure IlGiroDeiMillisecondiNonDovrebbeContare;
  end;

implementation

const
  STEP = 30;

procedure TTestXcomWalkSmoother.Setup;
begin
  FSmoother := TXcomWalkSmoother.Create;
  FUnit := TObject.Create;
end;

procedure TTestXcomWalkSmoother.TearDown;
begin
  FUnit.Free;
  FSmoother.Free;
end;

function TTestXcomWalkSmoother.At(AMilliseconds: Cardinal; APhase, ADirection: Integer; AWalking: Boolean): Integer;
begin
  FSmoother.BeginFrame(AMilliseconds);
  Result := FSmoother.Remaining(FUnit, APhase, ADirection, AWalking);
end;

procedure TTestXcomWalkSmoother.IlPrimoPassoNonDovrebbeRestareIndietro;
begin
  Assert.AreEqual(0, At(0, 0));
  Assert.AreEqual(0, At(STEP div 2, 0));
end;

procedure TTestXcomWalkSmoother.DovrebbeRestareIndietroAlCambioDiFaseEPoiRaggiungere;
begin
  At(0, 0);
  Assert.AreEqual(TXcomWalkSmoother.WHOLE, At(STEP, 1));
  Assert.AreEqual(TXcomWalkSmoother.WHOLE div 2, At(STEP + STEP div 2, 1));
  Assert.AreEqual(0, At(STEP * 2, 1));
  Assert.AreEqual(0, At(STEP * 3, 1));
end;

procedure TTestXcomWalkSmoother.LeRichiesteDiUnFotogrammaDovrebberoAvereLaStessaRisposta;
var
  LFirst: Integer;
begin
  At(0, 0);
  At(STEP, 1);
  LFirst := At(STEP + 10, 1);
  Assert.AreEqual(LFirst, FSmoother.Remaining(FUnit, 1, 0, True));
end;

procedure TTestXcomWalkSmoother.ChiSiFermaDovrebbeEssereDimenticato;
begin
  At(0, 0);
  At(STEP, 1);
  Assert.AreEqual(0, At(STEP + 1, 0, 0, False));
  Assert.AreEqual(0, At(STEP * 2, 1));
end;

procedure TTestXcomWalkSmoother.UnCambioDiDirezioneNonDovrebbeRitardare;
begin
  At(0, 0);
  At(STEP, 1);
  Assert.AreEqual(0, At(STEP * 2, 0, 2));
end;

procedure TTestXcomWalkSmoother.UnaPausaLungaNonDovrebbeContareComeUnPasso;
begin
  At(0, 0);
  Assert.AreEqual(0, At(TXcomWalkSmoother.MAX_PERIOD + 1, 1));
end;

procedure TTestXcomWalkSmoother.IlGiroDeiMillisecondiNonDovrebbeContare;
begin
  At(High(Cardinal) - 9, 0);
  Assert.AreEqual(TXcomWalkSmoother.WHOLE, At(STEP - 10, 1));
  Assert.AreEqual(TXcomWalkSmoother.WHOLE div 2, At(STEP + 5, 1));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomWalkSmoother);

end.
