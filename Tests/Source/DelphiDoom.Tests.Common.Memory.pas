{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the memory routines of d_delphi                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Memory;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The fill and allocation routines. At 32 bit they have a second path for the machines with MMX
  ///   (mmxMachine), taken here by setting the flag: it must write the same bytes as the plain one and
  ///   nothing outside the range
  /// </summary>
  [TestFixture]
  [Category('common')]
  TTestCommonMemory = class(TObject)
  strict private
    FMmx: Byte;
    FBuffer: array[0..255] of Byte;
    procedure ResetBuffer;
    procedure CheckFilled(const AStart, ACount: Integer; const APattern: array of Byte);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('senza mmx, corto', '0,1,5')]
    [TestCase('senza mmx, lungo', '0,3,200')]
    [TestCase('mmx, vuoto', '1,0,0')]
    [TestCase('mmx, solo allineamento', '1,1,3')]
    [TestCase('mmx, blocchi da 8', '1,0,29')]
    [TestCase('mmx, blocchi da 64', '1,3,200')]
    procedure DovrebbeRiempireIByte(const AMmx: Byte; const AStart, ACount: Integer);
    [Test]
    [TestCase('senza mmx', '0,2,40')]
    [TestCase('mmx, vuoto', '1,0,0')]
    [TestCase('mmx, solo allineamento', '1,2,3')]
    [TestCase('mmx, blocchi da 8', '1,0,15')]
    [TestCase('mmx, blocchi da 64', '1,6,100')]
    procedure DovrebbeRiempireLeParole(const AMmx: Byte; const AStart, ACount: Integer);
    [Test]
    [TestCase('senza mmx', '0,0,20')]
    [TestCase('mmx, non allineato', '1,4,20')]
    [TestCase('mmx, vuoto', '1,0,0')]
    [TestCase('mmx, pochi e dispari', '1,0,3')]
    [TestCase('mmx, blocchi da 64', '1,0,37')]
    procedure DovrebbeRiempireIDWord(const AMmx: Byte; const AStart, ACount: Integer);
    [Test]
    [TestCase('senza mmx', '0,1,100')]
    [TestCase('mmx, vuoto', '1,0,0')]
    [TestCase('mmx, solo allineamento', '1,1,3')]
    [TestCase('mmx, blocchi da 8', '1,0,29')]
    [TestCase('mmx, blocchi da 64', '1,3,200')]
    procedure DovrebbeAzzerare(const AMmx: Byte; const AStart, ACount: Integer);
    [Test]
    procedure DovrebbeRiempireDWordConFillDWord;
    [Test]
    procedure DovrebbeCopiareEDirSeETuttoZero;
    [Test]
    procedure DovrebbeContareLaMemoriaAllocata;
    [Test]
    procedure DovrebbeNonAllocareNullaPerZeroByte;
    [Test]
    procedure DovrebbeAllineareIlBlocco;
    [Test]
    procedure DovrebbeRidimensionareUnBloccoConservandoIlContenuto;
    [Test]
    procedure DovrebbeSpostarePuntatoriEMisurarneLaDistanza;
    [Test]
    procedure DovrebbeLiberareEAzzerareIlRiferimento;
    [Test]
    procedure DovrebbeOrdinareInteriEReali;
    [Test]
    procedure DovrebbeDareLaMemoriaInUso;
  end;

implementation

uses
  d_delphi;

const
  GUARD = $EE;

procedure TTestCommonMemory.Setup;
begin
  FMmx := TDelphiRoutines.mmxMachine;
end;

procedure TTestCommonMemory.TearDown;
begin
  TDelphiRoutines.mmxMachine := FMmx;
end;

procedure TTestCommonMemory.ResetBuffer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FBuffer) do
    FBuffer[LIndex] := GUARD;
end;

procedure TTestCommonMemory.CheckFilled(const AStart, ACount: Integer; const APattern: array of Byte);
var
  LIndex: Integer;
  LExpected: Integer;
begin
  for LIndex := 0 to High(FBuffer) do
  begin
    if (LIndex >= AStart) and (LIndex < AStart + ACount) then
      LExpected := APattern[(LIndex - AStart) mod Length(APattern)]
    else
      LExpected := GUARD;
    Assert.AreEqual(LExpected, Integer(FBuffer[LIndex]), 'byte ' + IntToStr(LIndex));
  end;
end;

procedure TTestCommonMemory.DovrebbeRiempireIByte(const AMmx: Byte; const AStart, ACount: Integer);
begin
  ResetBuffer;
  TDelphiRoutines.mmxMachine := AMmx;
  TDelphiRoutines.memset(@FBuffer[AStart], $5A, ACount);
  TDelphiRoutines.mmxMachine := FMmx;
  CheckFilled(AStart, ACount, [$5A]);
end;

procedure TTestCommonMemory.DovrebbeRiempireLeParole(const AMmx: Byte; const AStart, ACount: Integer);
begin
  ResetBuffer;
  TDelphiRoutines.mmxMachine := AMmx;
  TDelphiRoutines.memsetsi(@FBuffer[AStart], $1234, ACount);
  TDelphiRoutines.mmxMachine := FMmx;
  CheckFilled(AStart, ACount * 2, [$34, $12]);
end;

procedure TTestCommonMemory.DovrebbeRiempireIDWord(const AMmx: Byte; const AStart, ACount: Integer);
begin
  ResetBuffer;
  TDelphiRoutines.mmxMachine := AMmx;
  TDelphiRoutines.memseti(@FBuffer[AStart], $11223344, ACount);
  TDelphiRoutines.mmxMachine := FMmx;
  CheckFilled(AStart, ACount * 4, [$44, $33, $22, $11]);
end;

procedure TTestCommonMemory.DovrebbeAzzerare(const AMmx: Byte; const AStart, ACount: Integer);
begin
  ResetBuffer;
  TDelphiRoutines.mmxMachine := AMmx;
  d_delphi.ZeroMemory(@FBuffer[AStart], ACount);
  TDelphiRoutines.mmxMachine := FMmx;
  CheckFilled(AStart, ACount, [0]);
end;

procedure TTestCommonMemory.DovrebbeRiempireDWordConFillDWord;
begin
  ResetBuffer;
  TDelphiRoutines.FillDWord(@FBuffer[4], 5, $01020304);
  CheckFilled(4, 20, [$04, $03, $02, $01]);
end;

procedure TTestCommonMemory.DovrebbeCopiareEDirSeETuttoZero;
var
  LSource, LTarget: array[0..3] of Byte;
begin
  LSource[0] := 1;
  LSource[1] := 2;
  LSource[2] := 3;
  LSource[3] := 4;
  TDelphiRoutines.memcpy(@LTarget, @LSource, 4);
  Assert.AreEqual(4, Integer(LTarget[3]));
  // memmove permette aree sovrapposte e restituisce la destinazione
  Assert.IsTrue(TDelphiRoutines.memmove(@LTarget[1], @LTarget[0], 3) = @LTarget[1]);
  Assert.AreEqual(1, Integer(LTarget[1]));
  Assert.AreEqual(3, Integer(LTarget[3]));
  Assert.IsFalse(TDelphiRoutines.IsZeroes(@LTarget, 4));
  d_delphi.ZeroMemory(@LTarget, 4);
  Assert.IsTrue(TDelphiRoutines.IsZeroes(@LTarget, 4));
  Assert.IsTrue(TDelphiRoutines.IsZeroes(@LTarget, 0));
end;

procedure TTestCommonMemory.DovrebbeContareLaMemoriaAllocata;
var
  LBefore: Integer;
  LBlock: Pointer;
begin
  LBefore := TDelphiRoutines.memoryusage;
  LBlock := TDelphiRoutines.mallocz(100);
  Assert.AreEqual(LBefore + 100, TDelphiRoutines.memoryusage);
  Assert.IsTrue(TDelphiRoutines.IsZeroes(LBlock, 100));
  TDelphiRoutines.memfree(LBlock, 100);
  Assert.IsNull(LBlock);
  Assert.AreEqual(LBefore, TDelphiRoutines.memoryusage);
  // liberare due volte non tocca il contatore
  TDelphiRoutines.memfree(LBlock, 100);
  Assert.AreEqual(LBefore, TDelphiRoutines.memoryusage);
end;

procedure TTestCommonMemory.DovrebbeNonAllocareNullaPerZeroByte;
var
  LOriginal: Pointer;
  LSize: Integer;
begin
  Assert.IsNull(TDelphiRoutines.malloc(0));
  Assert.IsNull(TDelphiRoutines.mallocz(0));
  LSize := 0;
  Assert.IsNull(TDelphiRoutines.mallocA(LSize, 0, LOriginal));
  Assert.IsNull(LOriginal);
end;

procedure TTestCommonMemory.DovrebbeAllineareIlBlocco;
var
  LAligned, LOriginal: Pointer;
  LSize: Integer;
begin
  LSize := 100;
  LAligned := TDelphiRoutines.mallocA(LSize, 16, LOriginal);
  try
    Assert.AreEqual(116, LSize);
    Assert.AreEqual(0, Integer(NativeUInt(LAligned) and 15));
    Assert.IsTrue(NativeUInt(LAligned) > NativeUInt(LOriginal));
    Assert.IsTrue(NativeUInt(LAligned) - NativeUInt(LOriginal) <= 16);
  finally
    TDelphiRoutines.memfree(LOriginal, LSize);
  end;
end;

procedure TTestCommonMemory.DovrebbeRidimensionareUnBloccoConservandoIlContenuto;
var
  LBlock: Pointer;
  LBefore: Integer;
begin
  LBefore := TDelphiRoutines.memoryusage;
  LBlock := nil;
  TDelphiRoutines.realloc(LBlock, 0, 4);
  PInteger(LBlock)^ := 12345;
  TDelphiRoutines.realloc(LBlock, 4, 4000);
  Assert.AreEqual(12345, PInteger(LBlock)^);
  Assert.AreEqual(LBefore + 4000, TDelphiRoutines.memoryusage);
  TDelphiRoutines.realloc(LBlock, 4000, 4000);
  Assert.AreEqual(LBefore + 4000, TDelphiRoutines.memoryusage);
  TDelphiRoutines.realloc(LBlock, 4000, 0);
  Assert.IsNull(LBlock);
  Assert.AreEqual(LBefore, TDelphiRoutines.memoryusage);
end;

procedure TTestCommonMemory.DovrebbeSpostarePuntatoriEMisurarneLaDistanza;
var
  LPointer: Pointer;
  LNext: Pointer;
begin
  LPointer := @FBuffer[0];
  LNext := TDelphiRoutines.incp(LPointer, 8);
  Assert.IsTrue(LNext = @FBuffer[8]);
  Assert.IsTrue(LPointer = @FBuffer[8]);
  TDelphiRoutines.incp(LPointer);
  Assert.IsTrue(LPointer = @FBuffer[9]);
  Assert.AreEqual(2, TDelphiRoutines.pDiff(@FBuffer[8], @FBuffer[0], 4));
end;

procedure TTestCommonMemory.DovrebbeLiberareEAzzerareIlRiferimento;
var
  LFirst, LSecond: TObject;
begin
  LFirst := TString.Create('a');
  LSecond := TInteger.Create(3);
  Assert.AreEqual('a', TString(LFirst).str);
  Assert.AreEqual(3, TInteger(LSecond).intnum);
  TDelphiRoutines.FreeAndNil(LFirst);
  d_delphi.FreeAndNil(LSecond);
  Assert.IsNull(LFirst);
  Assert.IsNull(LSecond);
  LFirst := TFloat.Create(1.5);
  Assert.AreEqual(1.5, Double(TFloat(LFirst).floatnum), 0.0001);
  d_delphi.FreeAndNil(LFirst);
end;

procedure TTestCommonMemory.DovrebbeOrdinareInteriEReali;
var
  LIntegers: array[0..6] of Integer;
  LFloats: array[0..6] of Single;
  LIndex: Integer;
const
  VALUES: array[0..6] of Integer = (5, -2, 9, 0, 5, 3, -7);
  SORTED: array[0..6] of Integer = (-7, -2, 0, 3, 5, 5, 9);
begin
  for LIndex := 0 to 6 do
  begin
    LIntegers[LIndex] := VALUES[LIndex];
    LFloats[LIndex] := VALUES[LIndex];
  end;
  TDelphiRoutines.QSortIntegers(@LIntegers, 7);
  TDelphiRoutines.QSortFloats(@LFloats, 7);
  for LIndex := 0 to 6 do
  begin
    Assert.AreEqual(SORTED[LIndex], LIntegers[LIndex]);
    Assert.AreEqual(SORTED[LIndex], Integer(Round(LFloats[LIndex])));
  end;
  // una lunghezza di 0 o 1 non tocca nulla
  TDelphiRoutines.QSortIntegers(nil, 0);
  TDelphiRoutines.QSortFloats(nil, 1);
end;

procedure TTestCommonMemory.DovrebbeDareLaMemoriaInUso;
begin
  Assert.IsTrue(TDelphiRoutines.GetAllocMemSize > 0);
end;

end.
