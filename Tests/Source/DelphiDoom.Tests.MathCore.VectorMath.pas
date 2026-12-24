{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the math core library - the vectors                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.MathCore.VectorMath;

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.MathCore.Golden,
  DelphiDoom.Tests.MathCore.Fingerprint, DelphiDoom.MathCore.Types;

type
  /// <summary>
  ///   Parity with the old m_vectors (golden file vectors.golden.txt: the bits of the results
  ///   on series of random vectors, at Win32) and a few values written by hand
  /// </summary>
  [TestFixture]
  [Category('mathcore')]
  TTestMathCoreVectorMath = class(TObject)
  private
    FGolden: TGoldenFile;
    procedure AddVector3(const AFingerprint: TFingerprint; const AVector: TVec3);
    procedure AddVector2(const AFingerprint: TFingerprint; const AVector: TVec2);
    function RandomUnit3(var AState: Cardinal): TVec3;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeRiconoscereINanCometIsNan;
    [Test]
    procedure DovrebbeConvertireInRadianti;
    [Test]
    procedure DovrebbeProiettareUnPuntoSuUnPiano;
    [Test]
    procedure DovrebbeTrovareUnVettorePerpendicolare;
    [Test]
    procedure DovrebbeRuotareUnPuntoAttornoAUnVettore;
    [Test]
    procedure DovrebbeConfrontareDueVettori;
    [Test]
    procedure DovrebbeFareLeOperazioniDiBaseSuVettoriATreComponenti;
    [Test]
    procedure DovrebbeCalcolareLunghezzaENormalizzazione;
    [Test]
    procedure DovrebbeComporreLeRotazioni;
    [Test]
    procedure DovrebbeFareLeOperazioniSuVettoriADueComponenti;
    [Test]
    procedure DovrebbeCalcolareIlRimbalzoSuUnMuro;

    [Test]
    procedure DovrebbeLasciareUnVettoreNulloComeEra;
    [Test]
    procedure DovrebbeNormalizzareAUnaLunghezzaDiUno;
    [Test]
    procedure DovrebbeCalcolareProdottoScalareEVettoriale;
  end;

implementation

uses
  DelphiDoom.MathCore.VectorMath, DelphiDoom.Tests.MathCore.Samples;

{ TTestMathCoreVectorMath }

procedure TTestMathCoreVectorMath.Setup;
begin
  FGolden := TGoldenFile.Create('vectors.golden.txt');
end;

procedure TTestMathCoreVectorMath.TearDown;
begin
  FGolden.Free;
end;

procedure TTestMathCoreVectorMath.AddVector3(const AFingerprint: TFingerprint; const AVector: TVec3);
begin
  AFingerprint.AddSingle(AVector[0]);
  AFingerprint.AddSingle(AVector[1]);
  AFingerprint.AddSingle(AVector[2]);
end;

procedure TTestMathCoreVectorMath.AddVector2(const AFingerprint: TFingerprint; const AVector: TVec2);
begin
  AFingerprint.AddSingle(AVector[0]);
  AFingerprint.AddSingle(AVector[1]);
end;

function TTestMathCoreVectorMath.RandomUnit3(var AState: Cardinal): TVec3;
begin
  Result := TMathCoreSamples.NextVector3(AState);
  TVectorMath.Normalize3(Result);
end;

procedure TTestMathCoreVectorMath.DovrebbeRiconoscereINanCometIsNan;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LBits: Cardinal;
  LValue: Single;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 0 to 3999 do
    begin
      LBits := TMathCoreSamples.NextRandom(LState);
      Move(LBits, LValue, 4);
      LFingerprint.AddBoolean(TVectorMath.IsNaN(LValue));
    end;
    LBits := $7F800000; Move(LBits, LValue, 4); LFingerprint.AddBoolean(TVectorMath.IsNaN(LValue));
    LBits := $FF800000; Move(LBits, LValue, 4); LFingerprint.AddBoolean(TVectorMath.IsNaN(LValue));
    LBits := $7FC00000; Move(LBits, LValue, 4); LFingerprint.AddBoolean(TVectorMath.IsNaN(LValue));
    LBits := $00000000; Move(LBits, LValue, 4); LFingerprint.AddBoolean(TVectorMath.IsNaN(LValue));
    LBits := $7F7FFFFF; Move(LBits, LValue, 4); LFingerprint.AddBoolean(TVectorMath.IsNaN(LValue));
    FGolden.Check('vec.IsNaN', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeConvertireInRadianti;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
      LFingerprint.AddSingle(TVectorMath.DegreesToRadians(TMathCoreSamples.NextFloat(LState) / 100));
    FGolden.Check('vec.DegreesToRadians', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeProiettareUnPuntoSuUnPiano;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LA, LB, LC: TVec3;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      TVectorMath.ProjectPointOnPlane(LC, LA, LB);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.ProjectPointOnPlane', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeTrovareUnVettorePerpendicolare;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LA, LC: TVec3;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := RandomUnit3(LState);
      TVectorMath.PerpendicularVector(LC, LA);
      AddVector3(LFingerprint, LC);
    end;
    LA[0] := 1; LA[1] := 0; LA[2] := 0; TVectorMath.PerpendicularVector(LC, LA); AddVector3(LFingerprint, LC);
    LA[0] := 0; LA[1] := 0; LA[2] := 1; TVectorMath.PerpendicularVector(LC, LA); AddVector3(LFingerprint, LC);
    LA[0] := 0; LA[1] := -1; LA[2] := 0; TVectorMath.PerpendicularVector(LC, LA); AddVector3(LFingerprint, LC);
    FGolden.Check('vec.PerpendicularVector', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeRuotareUnPuntoAttornoAUnVettore;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LA, LB, LC: TVec3;
  LDegrees: Single;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 1500 do
    begin
      LA := RandomUnit3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      LDegrees := TMathCoreSamples.NextFloat(LState) / 100;
      TVectorMath.RotatePointAroundVector(LC, LA, LB, LDegrees);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.RotatePointAroundVector', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeConfrontareDueVettori;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LA, LB: TVec3;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := LA;
      if LIndex mod 3 = 0 then
        LB := TMathCoreSamples.NextVector3(LState);
      if LIndex mod 3 = 1 then
        LB[LIndex mod 3] := LB[LIndex mod 3] + 1;
      // the old function gave 1 or 0
      if TVectorMath.Compare3(LA, LB) then
        LFingerprint.AddInteger(1)
      else
        LFingerprint.AddInteger(0);
    end;
    FGolden.Check('vec.Compare3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeFareLeOperazioniDiBaseSuVettoriATreComponenti;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LA, LB, LC: TVec3;
  LScale: Single;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      LScale := TMathCoreSamples.NextFloat(LState) / 64;
      TVectorMath.MultiplyAdd3(LA, LScale, LB, LC);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.MultiplyAdd3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      LFingerprint.AddSingle(TVectorMath.Dot3(LA, LB));
    end;
    FGolden.Check('vec.Dot3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      TVectorMath.Subtract3(LA, LB, LC);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.Subtract3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      TVectorMath.Add3(LA, LB, LC);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.Add3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LB := TMathCoreSamples.NextVector3(LState);
      TVectorMath.Cross3(LA, LB, LC);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.Cross3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      TVectorMath.Inverse3(LA);
      AddVector3(LFingerprint, LA);
    end;
    FGolden.Check('vec.Inverse3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LScale := TMathCoreSamples.NextFloat(LState) / 64;
      TVectorMath.Scale3(LA, LScale, LC);
      AddVector3(LFingerprint, LC);
    end;
    FGolden.Check('vec.Scale3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeCalcolareLunghezzaENormalizzazione;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LA: TVec3;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LFingerprint.AddSingle(TVectorMath.Length3(LA));
    end;
    FGolden.Check('vec.Length3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LA := TMathCoreSamples.NextVector3(LState);
      LFingerprint.AddSingle(TVectorMath.Normalize3(LA));
      AddVector3(LFingerprint, LA);
    end;
    LA[0] := 0; LA[1] := 0; LA[2] := 0;
    LFingerprint.AddSingle(TVectorMath.Normalize3(LA));
    AddVector3(LFingerprint, LA);
    FGolden.Check('vec.Normalize3', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeComporreLeRotazioni;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LCell: Integer;
  LM1, LM2, LM3: TMat3;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 1000 do
    begin
      for LCell := 0 to 8 do
      begin
        LM1[LCell div 3, LCell mod 3] := TMathCoreSamples.NextFloat(LState) / 64;
        LM2[LCell div 3, LCell mod 3] := TMathCoreSamples.NextFloat(LState) / 64;
      end;
      TVectorMath.ConcatRotations(LM1, LM2, LM3);
      for LCell := 0 to 8 do
        LFingerprint.AddSingle(LM3[LCell div 3, LCell mod 3]);
    end;
    FGolden.Check('vec.ConcatRotations', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeFareLeOperazioniSuVettoriADueComponenti;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LP, LQ: TVec2;
  LScale: Single;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LQ := TMathCoreSamples.NextVector2(LState);
      LFingerprint.AddSingle(TVectorMath.Dot2(LP, LQ));
    end;
    FGolden.Check('vec.Dot2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LQ := TMathCoreSamples.NextVector2(LState);
      AddVector2(LFingerprint, TVectorMath.Subtract2(LP, LQ));
    end;
    FGolden.Check('vec.Subtract2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LQ := TMathCoreSamples.NextVector2(LState);
      AddVector2(LFingerprint, TVectorMath.Add2(LP, LQ));
    end;
    FGolden.Check('vec.Add2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LScale := TMathCoreSamples.NextFloat(LState) / 64;
      AddVector2(LFingerprint, TVectorMath.Scale2(LP, LScale));
    end;
    FGolden.Check('vec.Scale2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LFingerprint.AddSingle(TVectorMath.Length2(LP));
    end;
    FGolden.Check('vec.Length2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;

  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LFingerprint.AddSingle(TVectorMath.Normalize2(LP));
      AddVector2(LFingerprint, LP);
    end;
    LP[0] := 0; LP[1] := 0;
    LFingerprint.AddSingle(TVectorMath.Normalize2(LP));
    AddVector2(LFingerprint, LP);
    FGolden.Check('vec.Normalize2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeCalcolareIlRimbalzoSuUnMuro;
var
  LFingerprint: TFingerprint;
  LState: Cardinal;
  LIndex: Integer;
  LP, LQ, LR: TVec2;
begin
  LFingerprint := TFingerprint.Create;
  try
    LState := TMathCoreSamples.INITIAL_STATE;
    for LIndex := 1 to 2000 do
    begin
      LP := TMathCoreSamples.NextVector2(LState);
      LQ := TMathCoreSamples.NextVector2(LState);
      TVectorMath.CalculateReflect2(LP, LQ, LR);
      AddVector2(LFingerprint, LR);
    end;
    FGolden.Check('vec.CalculateReflect2', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestMathCoreVectorMath.DovrebbeLasciareUnVettoreNulloComeEra;
var
  LA: TVec3;
begin
  LA[0] := 0; LA[1] := 0; LA[2] := 0;
  Assert.AreEqual(Single(0), TVectorMath.Normalize3(LA));
  Assert.AreEqual(Single(0), LA[0]);
  Assert.AreEqual(Single(0), LA[2]);
end;

procedure TTestMathCoreVectorMath.DovrebbeNormalizzareAUnaLunghezzaDiUno;
var
  LA: TVec3;
begin
  LA[0] := 3; LA[1] := 0; LA[2] := 4;
  Assert.AreEqual(Single(5), TVectorMath.Normalize3(LA));
  Assert.AreEqual(Double(1), Double(TVectorMath.Length3(LA)), 0.000001);
  Assert.AreEqual(Double(0.6), Double(LA[0]), 0.000001);
end;

procedure TTestMathCoreVectorMath.DovrebbeCalcolareProdottoScalareEVettoriale;
var
  LA, LB, LC: TVec3;
begin
  LA[0] := 1; LA[1] := 0; LA[2] := 0;
  LB[0] := 0; LB[1] := 1; LB[2] := 0;
  Assert.AreEqual(Single(0), TVectorMath.Dot3(LA, LB));
  TVectorMath.Cross3(LA, LB, LC);
  Assert.AreEqual(Single(1), LC[2]);
  Assert.IsTrue(TVectorMath.Compare3(LA, LA));
  Assert.IsFalse(TVectorMath.Compare3(LA, LB));
end;

end.
