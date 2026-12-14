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
  ///   are the ones of TTestAsmFixedMath, so at 64 bit the same golden file holds.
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
  end;

implementation

uses
  m_fixed, DelphiDoom.Tests.AsmParity.Oracles, DelphiDoom.Tests.AsmParity.Parity;

const
  // the same number as TTestAsmFixedMath: the fingerprints depend on it
  RANDOM_PAIRS = 1000000;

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

end.
