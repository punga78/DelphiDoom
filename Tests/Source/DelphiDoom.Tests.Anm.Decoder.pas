{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of TAnmDecoder (issue #291)                          }
{                                                                              }
{  The files are built here, no data of a game; the parity tests compare the   }
{  decoder with a copy of the one of Mars3D.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Anm.Decoder;

{$I DelphiDoom.Anm.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Anm.Types,
  DelphiDoom.Anm.Decoder,
  DelphiDoom.Tests.Anm.Builder,
  DelphiDoom.Tests.Anm.Reference;

type
  [TestFixture]
  [Category('anm')]
  TTestAnmDecoder = class
  strict private
    class function RandomRecord: TBytes; static;
    class function OneRecordFile(const ARecord: TBytes): TBytes; static;
    class function RaisesOnFirstFrame(const AFile: TBytes): Boolean; static;
    class procedure AssertParity(const AFile: TBytes); static;
  public
    [Test]
    procedure DovrebbeAvereIRecordDelleDimensioniDelFormato;
    [Test]
    procedure DovrebbeDecodificareRipetizioniSaltiECopie;
    [Test]
    procedure DovrebbeSommareIDeltaDeiFotogrammi;
    [Test]
    procedure DovrebbeLeggereLaPaletteConIlRossoNelByteBasso;
    [Test]
    procedure DovrebbeDareGliStessiByteDelDecoderDiMars3D;
    [Test]
    procedure DovrebbeSaltareIByteInPiuDiUnRecord;
    [Test]
    procedure DovrebbeRifiutareUnFileCortoOSenzaFirma;
    [Test]
    procedure DovrebbeRifiutareUnFotogrammaInesistente;
    [Test]
    procedure DovrebbeRifiutareUnaScritturaFuoriDalloSchermo;
    [Test]
    procedure DovrebbeRifiutareUnConteggioZero;
    [Test]
    procedure DovrebbeSollevareSoloErroriDiFormatoSuiFileAlterati;
  end;

implementation

// a frame made of random codes of every kind that stays inside the screen
class function TTestAnmDecoder.RandomRecord: TBytes;
var
  LRecord: TBytes;
  LTarget, LCount, LStep: Integer;

  procedure Add(const AValues: array of Integer);
  var
    LValue: Integer;
  begin
    for LValue in AValues do
      LRecord := LRecord + [Byte(LValue and $FF)];
  end;

  procedure AddPixels(ACount: Integer);
  var
    LIndex: Integer;
  begin
    for LIndex := 1 to ACount do
      Add([Random(256)]);
  end;

begin
  LRecord := nil;
  LTarget := 0;
  for LStep := 1 to 40 do
  begin
    LCount := 1 + Random(127);
    case Random(6) of
      0:
        begin
          Add([LCount]);
          AddPixels(LCount);
        end;
      1:
        Add([0, LCount, Random(256)]);
      2:
        Add([$80 + LCount]);
      3:
        begin
          LCount := 1 + Random(1000);
          Add([$80, LCount, LCount shr 8]);
        end;
      4:
        begin
          Add([$80, LCount, $80]);
          AddPixels(LCount);
        end;
    else
      LCount := 1 + Random(1000);
      Add([$80, LCount, $C0 or (LCount shr 8), Random(256)]);
    end;
    Inc(LTarget, LCount);
    if LTarget > ANM_SCREEN_WIDTH * ANM_SCREEN_HEIGHT - 1100 then
      Break;
  end;
  Add([$80, 0, 0]);
  Result := LRecord;
end;

class function TTestAnmDecoder.OneRecordFile(const ARecord: TBytes): TBytes;
begin
  Result := TAnmFileBuilder.Build([TAnmFileBuilder.Page([ARecord])]);
end;

class function TTestAnmDecoder.RaisesOnFirstFrame(const AFile: TBytes): Boolean;
var
  LDecoder: TAnmDecoder;
begin
  Result := False;
  try
    LDecoder := TAnmDecoder.Create(AFile);
    try
      LDecoder.ApplyFrame(0);
    finally
      LDecoder.Free;
    end;
  except
    on EAnmFormatException do
      Result := True;
  end;
end;

class procedure TTestAnmDecoder.AssertParity(const AFile: TBytes);
var
  LDecoder: TAnmDecoder;
  LReference: TAnmReferenceDecoder;
  LFrame: Integer;
begin
  LReference := nil;
  LDecoder := TAnmDecoder.Create(AFile);
  try
    LReference := TAnmReferenceDecoder.Create(AFile);
    for LFrame := 0 to LDecoder.FrameCount - 1 do
    begin
      LDecoder.ApplyFrame(LFrame);
      LReference.DrawFrame(LFrame);
      Assert.IsTrue(CompareMem(@LDecoder.Screen[0], @LReference.Screen[0], Length(LDecoder.Screen)),
        'Fotogramma ' + IntToStr(LFrame));
    end;
  finally
    LReference.Free;
    LDecoder.Free;
  end;
end;

procedure TTestAnmDecoder.DovrebbeAvereIRecordDelleDimensioniDelFormato;
begin
  Assert.AreEqual(128, Integer(SizeOf(TAnmFileHeader)));
  Assert.AreEqual(6, Integer(SizeOf(TAnmPageDescriptor)));
end;

procedure TTestAnmDecoder.DovrebbeDecodificareRipetizioniSaltiECopie;
var
  LDecoder: TAnmDecoder;
begin
  // dump 2, run of 3, skip 2, long skip 10, long dump 1, long run of 2, end
  LDecoder := TAnmDecoder.Create(OneRecordFile(TBytes.Create(2, 11, 12, 0, 3, 13, $82, $80, 10, 0, $80, 1, $80, 14,
    $80, 2, $C0, 15, $80, 0, 0)));
  try
    LDecoder.ApplyFrame(0);
    Assert.AreEqual(11, Integer(LDecoder.Screen[0]));
    Assert.AreEqual(12, Integer(LDecoder.Screen[1]));
    Assert.AreEqual(13, Integer(LDecoder.Screen[4]));
    Assert.AreEqual(0, Integer(LDecoder.Screen[5]));
    Assert.AreEqual(14, Integer(LDecoder.Screen[17]));
    Assert.AreEqual(15, Integer(LDecoder.Screen[19]));
    Assert.AreEqual(0, Integer(LDecoder.Screen[20]));
  finally
    LDecoder.Free;
  end;
end;

procedure TTestAnmDecoder.DovrebbeSommareIDeltaDeiFotogrammi;
var
  LDecoder: TAnmDecoder;
begin
  LDecoder := TAnmDecoder.Create(TAnmFileBuilder.Build([
    TAnmFileBuilder.Page([TBytes.Create(0, 4, 1, $80, 0, 0)]),
    TAnmFileBuilder.Page([TBytes.Create($81, 1, 2, $80, 0, 0)])]));
  try
    Assert.AreEqual(2, LDecoder.FrameCount);
    LDecoder.ApplyFrame(0);
    LDecoder.ApplyFrame(1);
    Assert.AreEqual(1, Integer(LDecoder.Screen[0]));
    Assert.AreEqual(2, Integer(LDecoder.Screen[1]));
    Assert.AreEqual(1, Integer(LDecoder.Screen[2]));
  finally
    LDecoder.Free;
  end;
end;

procedure TTestAnmDecoder.DovrebbeLeggereLaPaletteConIlRossoNelByteBasso;
var
  LDecoder: TAnmDecoder;
begin
  // the builder writes (position * 7 + 3) in the palette: 3, 10, 17, 24 for the color 0
  LDecoder := TAnmDecoder.Create(OneRecordFile(TBytes.Create($80, 0, 0)));
  try
    Assert.AreEqual(Cardinal($18030A11), LDecoder.Color(0));
  finally
    LDecoder.Free;
  end;
end;

procedure TTestAnmDecoder.DovrebbeDareGliStessiByteDelDecoderDiMars3D;
var
  LFile, LPage, LIndex: Integer;
  LPages: TArray<TAnmFileBuilder.TPage>;
  LRecords: TArray<TBytes>;
begin
  RandSeed := 291;
  for LFile := 1 to 50 do
  begin
    SetLength(LPages, 1 + Random(3));
    for LPage := 0 to High(LPages) do
    begin
      LRecords := nil;
      SetLength(LRecords, 1 + Random(4));
      for LIndex := 0 to High(LRecords) do
        LRecords[LIndex] := RandomRecord;
      LPages[LPage] := TAnmFileBuilder.Page(LRecords);
    end;
    AssertParity(TAnmFileBuilder.Build(LPages));
  end;
end;

procedure TTestAnmDecoder.DovrebbeSaltareIByteInPiuDiUnRecord;
var
  LPage: TAnmFileBuilder.TPage;
begin
  LPage := TAnmFileBuilder.Page([TBytes.Create(0, 5, 9, $80, 0, 0), TBytes.Create($85, 1, 7, $80, 0, 0)]);
  LPage.Extra[0] := 3;
  LPage.Extra[1] := 10;
  AssertParity(TAnmFileBuilder.Build([LPage]));
end;

procedure TTestAnmDecoder.DovrebbeRifiutareUnFileCortoOSenzaFirma;
var
  LFile: TBytes;
begin
  Assert.IsTrue(RaisesOnFirstFrame(nil), 'vuoto');
  LFile := OneRecordFile(TBytes.Create($80, 0, 0));
  Assert.IsTrue(RaisesOnFirstFrame(Copy(LFile, 0, 2815)), 'corto');
  Assert.IsTrue(RaisesOnFirstFrame(Copy(LFile, 0, 2816)), 'senza pagina');
  LFile[0] := 0;
  Assert.IsTrue(RaisesOnFirstFrame(LFile), 'senza firma');
end;

procedure TTestAnmDecoder.DovrebbeRifiutareUnFotogrammaInesistente;
var
  LDecoder: TAnmDecoder;
begin
  LDecoder := TAnmDecoder.Create(OneRecordFile(TBytes.Create($80, 0, 0)));
  try
    Assert.WillRaise(
      procedure
      begin
        LDecoder.ApplyFrame(1);
      end, EAnmFormatException);
    Assert.WillRaise(
      procedure
      begin
        LDecoder.ApplyFrame(-1);
      end, EAnmFormatException);
  finally
    LDecoder.Free;
  end;
end;

procedure TTestAnmDecoder.DovrebbeRifiutareUnaScritturaFuoriDalloSchermo;
var
  LRecord: TBytes;
  LIndex: Integer;
begin
  // four long skips of 16000 pixels reach the end of the screen
  LRecord := nil;
  for LIndex := 1 to 4 do
    LRecord := LRecord + TBytes.Create($80, $80, $3E);
  Assert.IsFalse(RaisesOnFirstFrame(OneRecordFile(LRecord + TBytes.Create($80, 0, 0))), 'solo salti');
  Assert.IsTrue(RaisesOnFirstFrame(OneRecordFile(LRecord + TBytes.Create(1, 5, $80, 0, 0))), 'copia');
  Assert.IsTrue(RaisesOnFirstFrame(OneRecordFile(LRecord + TBytes.Create(0, 1, 5, $80, 0, 0))), 'ripetizione');
end;

procedure TTestAnmDecoder.DovrebbeRifiutareUnConteggioZero;
begin
  Assert.IsTrue(RaisesOnFirstFrame(OneRecordFile(TBytes.Create(0, 0, 1, $80, 0, 0))), 'ripetizione');
  Assert.IsTrue(RaisesOnFirstFrame(OneRecordFile(TBytes.Create($80, 0, $80, $80, 0, 0))), 'copia lunga');
  Assert.IsTrue(RaisesOnFirstFrame(OneRecordFile(TBytes.Create($80, 0, $C0, 1, $80, 0, 0))), 'ripetizione lunga');
end;

procedure TTestAnmDecoder.DovrebbeSollevareSoloErroriDiFormatoSuiFileAlterati;
var
  LOriginal, LFile: TBytes;
  LDecoder: TAnmDecoder;
  LRound, LChange, LFrame, LRefused: Integer;
begin
  RandSeed := 1;
  LOriginal := OneRecordFile(RandomRecord);
  // the second half of the page is empty: cut it to keep the test fast
  SetLength(LOriginal, $0B00 + $8000);
  LRefused := 0;
  for LRound := 1 to 500 do
  begin
    LFile := Copy(LOriginal);
    for LChange := 1 to 4 do
      case Random(3) of
        0:
          LFile[Random(132)] := Byte(Random(256));
        1:
          LFile[1280 + Random(6)] := Byte(Random(256));
      else
        LFile[$0B00 + Random(2000)] := Byte(Random(256));
      end;
    try
      LDecoder := TAnmDecoder.Create(LFile);
      try
        for LFrame := 0 to 3 do
          LDecoder.ApplyFrame(LFrame);
      finally
        LDecoder.Free;
      end;
    except
      on EAnmFormatException do
        Inc(LRefused);
    end;
  end;
  Assert.IsTrue(LRefused > 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestAnmDecoder);

end.
