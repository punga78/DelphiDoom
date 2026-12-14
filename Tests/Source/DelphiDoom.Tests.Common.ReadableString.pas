{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of readablestring of d_delphi (the names of the WADs     }
{  made from a digest)                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.ReadableString;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  /// <summary>Tests of readablestring (issue #268)</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonReadableString = class(TObject)
  strict private
    class function Bytes(const AValues: array of Byte): AnsiString; static;
  public
    [Test]
    procedure DovrebbeTenereLettereECifreInMaiuscolo;
    [Test]
    procedure DovrebbeScrivereDueCifreEsadecimaliPerIByteDa80A9F;
    [Test]
    procedure DovrebbeDareSoloLettereECifrePerOgniByte;
    [Test]
    procedure DovrebbeDareTuttoIlNomeDiUnDigestConByteAlti;
  end;

implementation

uses
  d_delphi;

{ TTestCommonReadableString }

class function TTestCommonReadableString.Bytes(const AValues: array of Byte): AnsiString;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AValues));
  for LIndex := 0 to High(AValues) do
    Result[LIndex + 1] := AnsiChar(AValues[LIndex]);
end;

procedure TTestCommonReadableString.DovrebbeTenereLettereECifreInMaiuscolo;
begin
  Assert.AreEqual('AZ09AZ', TDelphiRoutines.readablestring(AnsiString('az09AZ')));
end;

procedure TTestCommonReadableString.DovrebbeScrivereDueCifreEsadecimaliPerIByteDa80A9F;
var
  LByte: Integer;
begin
  // regression of #268: as a Unicode string these bytes became characters above 255
  for LByte := $80 to $9F do
    Assert.AreEqual(IntToHex(LByte, 2), TDelphiRoutines.readablestring(Bytes([LByte])));
end;

procedure TTestCommonReadableString.DovrebbeDareSoloLettereECifrePerOgniByte;
var
  LByte: Integer;
  LText: string;
  LChar: Char;
begin
  for LByte := 0 to 255 do
  begin
    LText := TDelphiRoutines.readablestring(Bytes([LByte]));
    Assert.IsTrue(LText <> '', IntToHex(LByte, 2));
    for LChar in LText do
      Assert.IsTrue(CharInSet(LChar, ['A'..'Z', '0'..'9']), IntToHex(LByte, 2));
  end;
end;

procedure TTestCommonReadableString.DovrebbeDareTuttoIlNomeDiUnDigestConByteAlti;
var
  LDigest: AnsiString;
begin
  // the start of the digest of the voxel WAD of Hexen: the name stopped before 8E
  LDigest := Bytes([$CA, $EB, $ED, $BB, $8E, $35, $44, $49]);
  Assert.AreEqual('CAEBEDBB8E5DI', TDelphiRoutines.readablestring(LDigest));
end;

end.
