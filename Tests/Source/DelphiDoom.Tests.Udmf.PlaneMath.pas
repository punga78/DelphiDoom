{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the plane through three points                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Udmf.PlaneMath;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Udmf.Apply.Types;

type
  [TestFixture]
  [Category('udmf')]
  TTestUdmfPlaneMath = class(TObject)
  public
    [Test]
    procedure DovrebbeDareIlPianoOrizzontaleSeLeAltezzeSonoUguali;
    [Test]
    procedure DovrebbeDareIlPianoInclinatoLungoX;
    [Test]
    procedure DovrebbeFarPassareIlPianoPerITrePunti;
    [Test]
    procedure DovrebbeDareLeStesseRisposteDelVecchioCalcSlopePlane;
  end;

implementation

uses
  DelphiDoom.Udmf.Apply.PlaneMath;

// the code of calc_slope_plane of the engine, as it was before the port
procedure OldCalcSlopePlane(const AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Single;
  out AFa, AFb, AFc, AFd: Single);
var
  LA1, LB1, LC1: Single;
  LA2, LB2, LC2: Single;
begin
  LA1 := AX2 - AX1;
  LB1 := AY2 - AY1;
  LC1 := AZ2 - AZ1;
  LA2 := AX3 - AX1;
  LB2 := AY3 - AY1;
  LC2 := AZ3 - AZ1;
  AFa := LB1 * LC2 - LB2 * LC1;
  AFb := LA2 * LC1 - LA1 * LC2;
  AFc := LA1 * LB2 - LB1 * LA2;
  AFd := (- AFa * AX1 - AFb * AY1 - AFc * AZ1);
end;

{ TTestUdmfPlaneMath }

procedure TTestUdmfPlaneMath.DovrebbeDareIlPianoOrizzontaleSeLeAltezzeSonoUguali;
var
  LPlane: TUdmfPlane;
begin
  LPlane := TUdmfPlaneMath.ThroughPoints(0, 0, 32, 64, 0, 32, 0, 64, 32);
  Assert.AreEqual(Single(0), LPlane.A);
  Assert.AreEqual(Single(0), LPlane.B);
  Assert.AreEqual(Single(1 / 4096), LPlane.InverseC);
  Assert.AreEqual(Single(-131072), LPlane.D);
end;

procedure TTestUdmfPlaneMath.DovrebbeDareIlPianoInclinatoLungoX;
var
  LPlane: TUdmfPlane;
begin
  // z = x / 2: the plane is -2048 x + 0 y + 4096 z + 0 = 0
  LPlane := TUdmfPlaneMath.ThroughPoints(0, 0, 0, 64, 0, 32, 0, 64, 0);
  Assert.AreEqual(Single(-2048), LPlane.A);
  Assert.AreEqual(Single(0), LPlane.B);
  Assert.AreEqual(Single(1 / 4096), LPlane.InverseC);
  Assert.AreEqual(Single(0), LPlane.D);
end;

procedure TTestUdmfPlaneMath.DovrebbeFarPassareIlPianoPerITrePunti;
var
  LPlane: TUdmfPlane;
  LC: Double;
begin
  LPlane := TUdmfPlaneMath.ThroughPoints(10, 20, 8, 110, 30, 40, 50, 140, -16);
  LC := 1 / LPlane.InverseC;
  Assert.AreEqual(0.0, LPlane.A * 10 + LPlane.B * 20 + LC * 8 + LPlane.D, 0.5);
  Assert.AreEqual(0.0, LPlane.A * 110 + LPlane.B * 30 + LC * 40 + LPlane.D, 0.5);
  Assert.AreEqual(0.0, LPlane.A * 50 + LPlane.B * 140 + LC * -16 + LPlane.D, 0.5);
end;

procedure TTestUdmfPlaneMath.DovrebbeDareLeStesseRisposteDelVecchioCalcSlopePlane;
var
  LIndex: Integer;
  LPlane: TUdmfPlane;
  LA, LB, LC, LD: Single;
  LX1, LY1, LZ1, LX2, LY2, LZ2, LX3, LY3, LZ3: Single;
begin
  RandSeed := 1234;
  for LIndex := 1 to 5000 do
  begin
    LX1 := Random(2000) - 1000 + Random(4) / 4;
    LY1 := Random(2000) - 1000 + Random(4) / 4;
    LZ1 := Random(600) - 300 + Random(4) / 4;
    LX2 := Random(2000) - 1000;
    LY2 := Random(2000) - 1000;
    LZ2 := Random(600) - 300;
    LX3 := Random(2000) - 1000;
    LY3 := Random(2000) - 1000;
    LZ3 := Random(600) - 300 + Random(8) / 8;
    OldCalcSlopePlane(LX1, LY1, LZ1, LX2, LY2, LZ2, LX3, LY3, LZ3, LA, LB, LC, LD);
    if LC = 0 then
      Continue;
    LPlane := TUdmfPlaneMath.ThroughPoints(LX1, LY1, LZ1, LX2, LY2, LZ2, LX3, LY3, LZ3);
    Assert.AreEqual(LA, LPlane.A);
    Assert.AreEqual(LB, LPlane.B);
    Assert.AreEqual(Single(1 / LC), LPlane.InverseC);
    Assert.AreEqual(LD, LPlane.D);
  end;
end;

end.
