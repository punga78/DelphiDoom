{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom formats library - the index of a CAT     }
{  and LOFTEMPS.DAT read with TByteReader of Framework\Base\Bytes against a copy of }
{  the reads by hand they had before (issue #259): the same numbers            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Xcom.ByteReaderParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Xcom')]
  TTestXcomByteReaderParity = class
  public
    [Test]
    procedure LIndiceDelCatDovrebbeEssereQuelloDelVecchioCodice;
    [Test]
    procedure UnIndiceTroppoLungoDovrebbeDareLoStessoErrore;
    [Test]
    procedure LaTabellaDiParoleDovrebbeEssereQuellaDelVecchioCodice;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Xcom.Types, DelphiDoom.Xcom.Intf, DelphiDoom.Xcom.CatArchive,
  DelphiDoom.Xcom.WordTableReader;

const
  CASES = 400;

/// <summary>TXcomCatArchive.ReadCardinal before issue #259, copied as it was</summary>
function LegacyReadCardinal(const ABytes: TBytes; APosition: Integer): Cardinal;
begin
  Result := Cardinal(ABytes[APosition]) or (Cardinal(ABytes[APosition + 1]) shl 8) or
    (Cardinal(ABytes[APosition + 2]) shl 16) or (Cardinal(ABytes[APosition + 3]) shl 24);
end;

/// <summary>TXcomWordTableReader.Read before issue #259, copied as it was</summary>
function LegacyReadWords(const ABytes: TBytes): TArray<Word>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(ABytes) div 2);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := Word(ABytes[LIndex * 2]) or (Word(ABytes[LIndex * 2 + 1]) shl 8);
end;

/// <summary>A byte from a xorshift state</summary>
function NextByte(var AState: Cardinal): Byte;
begin
  AState := AState xor (AState shl 13);
  AState := AState xor (AState shr 17);
  AState := AState xor (AState shl 5);
  Result := Byte(AState shr 11);
end;

function RandomBytes(ACount: Integer; var AState: Cardinal): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, ACount);
  for LIndex := 0 to ACount - 1 do
    Result[LIndex] := NextByte(AState);
end;

{ TTestXcomByteReaderParity }

procedure TTestXcomByteReaderParity.LIndiceDelCatDovrebbeEssereQuelloDelVecchioCodice;
var
  LState: Cardinal;
  LCase: Integer;
  LBytes: TBytes;
  LFirst: Cardinal;
  LArchive: IXcomCatArchive;
  LIndex: Integer;
begin
  LState := 2463534242;
  for LCase := 1 to CASES do
  begin
    LBytes := RandomBytes(4 + NextByte(LState), LState);
    // an index that fits: from 0 entries (a first offset under 8) to as many as the file holds
    LFirst := Cardinal(NextByte(LState)) mod Cardinal(Length(LBytes) + 1);
    LBytes[0] := Byte(LFirst);
    LBytes[1] := Byte(LFirst shr 8);
    LBytes[2] := 0;
    LBytes[3] := 0;
    LArchive := TXcomCatArchive.Create(LBytes);
    Assert.AreEqual(Integer(LegacyReadCardinal(LBytes, 0) div 8), LArchive.Count, 'case ' + LCase.ToString);
    for LIndex := 0 to LArchive.Count - 1 do
    begin
      Assert.AreEqual(Int64(LegacyReadCardinal(LBytes, LIndex * 8)), Int64(LArchive.Entries[LIndex].Offset));
      Assert.AreEqual(Int64(LegacyReadCardinal(LBytes, LIndex * 8 + 4)), Int64(LArchive.Entries[LIndex].Size));
    end;
  end;
end;

procedure TTestXcomByteReaderParity.UnIndiceTroppoLungoDovrebbeDareLoStessoErrore;
var
  LBytes: TBytes;
begin
  // 24 / 8 = 3 entries, 24 bytes of index in a file of 16
  LBytes := [24, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
  Assert.WillRaise(
    procedure
    begin
      TXcomCatArchive.Create(LBytes).Free;
    end, EXcomDataException);
  LBytes := [1, 2, 3];
  Assert.WillRaise(
    procedure
    begin
      TXcomCatArchive.Create(LBytes).Free;
    end, EXcomDataException);
end;

procedure TTestXcomByteReaderParity.LaTabellaDiParoleDovrebbeEssereQuellaDelVecchioCodice;
var
  LState: Cardinal;
  LCase: Integer;
  LBytes: TBytes;
  LReader: IXcomWordTableReader;
  LExpected: TArray<Word>;
  LActual: TArray<Word>;
  LIndex: Integer;
begin
  LState := 88172645;
  LReader := TXcomWordTableReader.Create;
  for LCase := 0 to CASES do
  begin
    // every length from 0, odd ones too (the last byte is not a word)
    LBytes := RandomBytes(LCase mod 70, LState);
    LExpected := LegacyReadWords(LBytes);
    LActual := LReader.Read(LBytes);
    Assert.AreEqual(Length(LExpected), Length(LActual));
    for LIndex := 0 to High(LExpected) do
      Assert.AreEqual(Integer(LExpected[LIndex]), Integer(LActual[LIndex]));
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomByteReaderParity);

end.
