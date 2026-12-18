{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the assembler replacements - the products of m_fixed   }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the test units have no project include
unit DelphiDoom.Tests.AsmParity.EngineFixed;

// overflow and range checks on: the Pascal products wrap around on purpose, and the code that m_fixed expands
// inline in its callers must not raise
{$Q+}
{$R+}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  /// <summary>
  ///   Parity of the products of the engine (IdTech1\Base\m_fixed: Pascal and inline at 32 bit, issue #266)
  ///   with the old assembler, on the limit values, on all the combinations of signs, on the products that do
  ///   not fit in 32 bits and on millions of pseudo random inputs. The inputs and the names of the fingerprints
  ///   are the ones of TTestAsmFixedMath, so at 64 bit the same golden file holds. The divisions, FixedMulDiv8/16/256,
  ///   FixedInt and the light factor of r_softlights are Pascal at 32 bit only with DD_PASCAL_FIXED (issue #276):
  ///   build the project with Tools\Compila-Interbloccato.ps1 -Define DD_PASCAL_FIXED -Etichetta pascal to test them.
  /// </summary>
  [TestFixture]
  [Category('asm')]
  TTestAsmEngineFixed = class(TObject)
  public
    [Test]
    procedure DovrebbeMoltiplicareComeIlFixedMulInAssembler;
    [Test]
    procedure DovrebbeMoltiplicareEScorrereComeInAssembler;
    [Test]
    procedure DovrebbeMoltiplicareLeVarianti88E8ComeInAssembler;
    [Test]
    procedure DovrebbeMoltiplicareLaParteInteraComeInAssembler;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoScrivendoSuUnOperando;
    [Test]
    procedure DovrebbeMoltiplicareEDividereComeIlFixedMulDivInAssembler;
    [Test]
    procedure DovrebbeDareLaParteInteraComeIlFixedIntInAssembler;
    [Test]
    procedure DovrebbeDividereComeIlFixedDiv2ESollevareNegliStessiCasi;
    [Test]
    procedure DovrebbeDividereComeIlFixedDivFastESollevareNegliStessiCasi;
    [Test]
    procedure DovrebbeDividereComeIlFixedDivLWESollevareNegliStessiCasi;
    [Test]
    procedure DovrebbeCalcolareIlFattoreDellaLuceComeAsmCalcFactor;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoDelFixedMulDivScrivendoSuUnOperando;
  end;

implementation

uses
  m_fixed, DelphiDoom.Tests.AsmParity.Oracles, DelphiDoom.Tests.AsmParity.Parity;

const
  // the same numbers as TTestAsmFixedMath: the fingerprints depend on them
  RANDOM_PAIRS = 1000000;
  RANDOM_PAIRS_RAISING = 100000;

resourcestring
  // the asm of FixedDiv2 and FixedDiv_fast writes EBX without saving it (docs\PIANO_RESIDUO_A_CLASSI.md, par. 7):
  // called from a test it corrupts the caller, so they are compared only where they are Pascal (Win64,
  // DD_PASCAL_FIXED)
  SAsmWritesEbx = 'asm of the engine: EBX not saved, compared only in the Pascal builds';

{ TTestAsmEngineFixed }

procedure TTestAsmEngineFixed.DovrebbeMoltiplicareComeIlFixedMulInAssembler;
begin
  TParityRunner.CompareBinary('FixedMul', TAsmOracles.Binary('FixedMul'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMul(A, B);
    end,
    RANDOM_PAIRS);
end;

procedure TTestAsmEngineFixed.DovrebbeMoltiplicareEScorrereComeInAssembler;
begin
  TParityRunner.CompareBinary('FixedMulShl3', TAsmOracles.Binary('FixedMulShl3'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulShl3(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulShl4', TAsmOracles.Binary('FixedMulShl4'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulShl4(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulShl5', TAsmOracles.Binary('FixedMulShl5'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulShl5(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulShl8', TAsmOracles.Binary('FixedMulShl8'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulShl8(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulShl10', TAsmOracles.Binary('FixedMulShl10'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulShl10(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulShl14', TAsmOracles.Binary('FixedMulShl14'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulShl14(A, B);
    end,
    RANDOM_PAIRS);
end;

procedure TTestAsmEngineFixed.DovrebbeMoltiplicareLeVarianti88E8ComeInAssembler;
begin
  TParityRunner.CompareBinary('FixedMul88', TAsmOracles.Binary('FixedMul88'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMul88(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMul8', TAsmOracles.Binary('FixedMul8'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMul8(A, B);
    end,
    RANDOM_PAIRS);
end;

procedure TTestAsmEngineFixed.DovrebbeMoltiplicareLaParteInteraComeInAssembler;
begin
  TParityRunner.CompareBinary('FixedIntMul', TAsmOracles.Binary('FixedIntMul'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedIntMul(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('IntFixedMul', TAsmOracles.Binary('IntFixedMul'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.IntFixedMul(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedInt_FixedMul', TAsmOracles.Binary('FixedInt_FixedMul'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedInt_FixedMul(A, B);
    end,
    RANDOM_PAIRS);
end;

// the products are inline: the callers often write the result over one of the operands
procedure TTestAsmEngineFixed.DovrebbeDareLoStessoRisultatoScrivendoSuUnOperando;
var
  LValues: TArray<Integer>;
  LLeft, LRight, LResult, LExpected: Integer;
begin
  LValues := TParityRunner.EdgeValues;
  for LLeft in LValues do
    for LRight in LValues do
    begin
      LExpected := TEngineFixedRoutines.FixedMul(LLeft, LRight);
      LResult := LLeft;
      LResult := TEngineFixedRoutines.FixedMul(LResult, LRight);
      Assert.AreEqual(LExpected, LResult, Format('left %d, right %d', [LLeft, LRight]));
      LResult := LRight;
      LResult := TEngineFixedRoutines.FixedMul(LLeft, LResult);
      Assert.AreEqual(LExpected, LResult, Format('left %d, right %d', [LLeft, LRight]));
    end;
end;

// with DD_PASCAL_FIXED (issue #276) the routines below are Pascal at Win32 too: these compare them with the old
// assembler (Win32) or with the fingerprints it gave (Win64); without the define they are the assembler itself
procedure TTestAsmEngineFixed.DovrebbeMoltiplicareEDividereComeIlFixedMulDivInAssembler;
begin
  TParityRunner.CompareBinary('FixedMulDiv8', TAsmOracles.Binary('FixedMulDiv8'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulDiv8(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulDiv16', TAsmOracles.Binary('FixedMulDiv16'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulDiv16(A, B);
    end,
    RANDOM_PAIRS);
  TParityRunner.CompareBinary('FixedMulDiv256', TAsmOracles.Binary('FixedMulDiv256'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedMulDiv256(A, B);
    end,
    RANDOM_PAIRS);
end;

procedure TTestAsmEngineFixed.DovrebbeDareLaParteInteraComeIlFixedIntInAssembler;
begin
  TParityRunner.CompareUnary('FixedInt', TAsmOracles.Unary('FixedInt'),
    function(A: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedInt(A);
    end,
    RANDOM_PAIRS);
end;

procedure TTestAsmEngineFixed.DovrebbeDividereComeIlFixedDiv2ESollevareNegliStessiCasi;
begin
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
  Assert.Pass(SAsmWritesEbx);
{$ELSE}
  TParityRunner.CompareBinary('FixedDiv2', TAsmOracles.Binary('FixedDiv2'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedDiv2(A, B);
    end,
    RANDOM_PAIRS_RAISING);
{$ENDIF}
end;

procedure TTestAsmEngineFixed.DovrebbeDividereComeIlFixedDivFastESollevareNegliStessiCasi;
begin
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
  Assert.Pass(SAsmWritesEbx);
{$ELSE}
  TParityRunner.CompareBinary('FixedDiv_fast', TAsmOracles.Binary('FixedDiv_fast'),
    function(A, B: Integer): Integer
    begin
      Result := TEngineFixedRoutines.FixedDiv_fast(A, B);
    end,
    RANDOM_PAIRS_RAISING);
{$ENDIF}
end;

procedure TTestAsmEngineFixed.DovrebbeDividereComeIlFixedDivLWESollevareNegliStessiCasi;
begin
  TParityRunner.CompareBinaryUnsigned('FixedDivLW', TAsmOracles.BinaryUnsigned('FixedDivLW'),
    function(A, B: Cardinal): Cardinal
    begin
      Result := TEngineFixedRoutines.FixedDivLW(A, B);
    end,
    RANDOM_PAIRS_RAISING);
end;

// ASM_CalcFactor is a method of a class of the implementation of r_softlights: with DD_PASCAL_FIXED its body at Win32
// is the expression below, so FixedDivLW and this test cover it. The subtraction wraps around on purpose (as in
// r_softlights, which has the overflow checks off)
{$Q-}
procedure TTestAsmEngineFixed.DovrebbeCalcolareIlFattoreDellaLuceComeAsmCalcFactor;
begin
  TParityRunner.CompareBinaryUnsigned('ASM_CalcFactor', TAsmOracles.BinaryUnsigned('ASM_CalcFactor'),
    function(A, B: Cardinal): Cardinal
    begin
      Result := Cardinal(FRACUNIT) - TEngineFixedRoutines.FixedDivLW(A, B);
    end,
    RANDOM_PAIRS_RAISING);
end;
{$Q+}

// FixedMulDiv8/16/256 and FixedInt are inline with DD_PASCAL_FIXED: the result written over an operand
procedure TTestAsmEngineFixed.DovrebbeDareLoStessoRisultatoDelFixedMulDivScrivendoSuUnOperando;
var
  LValues: TArray<Integer>;
  LLeft, LRight, LResult, LExpected: Integer;
begin
  LValues := TParityRunner.EdgeValues;
  for LLeft in LValues do
  begin
    LExpected := TEngineFixedRoutines.FixedInt(LLeft);
    LResult := LLeft;
    LResult := TEngineFixedRoutines.FixedInt(LResult);
    Assert.AreEqual(LExpected, LResult, Format('value %d', [LLeft]));
    for LRight in LValues do
    begin
      LExpected := TEngineFixedRoutines.FixedMulDiv256(LLeft, LRight);
      LResult := LLeft;
      LResult := TEngineFixedRoutines.FixedMulDiv256(LResult, LRight);
      Assert.AreEqual(LExpected, LResult, Format('left %d, right %d', [LLeft, LRight]));
      LResult := LRight;
      LResult := TEngineFixedRoutines.FixedMulDiv256(LLeft, LResult);
      Assert.AreEqual(LExpected, LResult, Format('left %d, right %d', [LLeft, LRight]));
    end;
  end;
end;

end.
