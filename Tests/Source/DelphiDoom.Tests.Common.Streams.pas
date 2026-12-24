{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the streams of d_delphi                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Streams;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  DUnitX.TestFramework;

type
  /// <summary>The memory, attached, file and cached file streams</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonStreams = class(TObject)
  strict private
    FFolder: string;
    function TempFile(const AName: string): string;
    function SequenceFile(const ASize: Integer): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereERileggereInMemoria;
    [Test]
    procedure DovrebbeMuoversiNelloStreamInMemoria;
    [Test]
    procedure DovrebbeLeggereEScrivereSoloNelBloccoAgganciato;
    [Test]
    procedure DovrebbeScrivereERileggereUnFile;
    [Test]
    procedure DovrebbeLasciareLErroreDiScritturaNelRuntime;
    [Test]
    procedure DovrebbeLeggereDalFileConLaCache;
    [Test]
    procedure DovrebbeRileggereIByteScrittiConLaCache;
    [Test]
    procedure DovrebbeAllungareIlFileScrivendoConLaCache;
    [Test]
    procedure DovrebbeSalvareUnoStreamSenzaSpostarne;
    [Test]
    procedure DovrebbeDareFalsoSeLoStreamNonSiSalva;
  end;

implementation

uses
  d_delphi;

var
  // the busy procedures are plain procedures: they can only count in a global of the test unit
  GBusy: Integer;

procedure BeginBusy;
begin
  Inc(GBusy);
end;

procedure EndBusy;
begin
  Inc(GBusy, 100);
end;

procedure TTestCommonStreams.Setup;
begin
  GBusy := 0;
  FFolder := TPath.Combine(TPath.GetTempPath, 'DelphiDoomStreams_' + TPath.GetGUIDFileName(False));
  TDirectory.CreateDirectory(FFolder);
end;

procedure TTestCommonStreams.TearDown;
begin
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

function TTestCommonStreams.TempFile(const AName: string): string;
begin
  Result := TPath.Combine(FFolder, AName);
end;

function TTestCommonStreams.SequenceFile(const ASize: Integer): string;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  Result := TempFile('sequenza.bin');
  SetLength(LBytes, ASize);
  for LIndex := 0 to ASize - 1 do
    LBytes[LIndex] := Byte(LIndex);
  System.IOUtils.TFile.WriteAllBytes(Result, LBytes);
end;

procedure TTestCommonStreams.DovrebbeScrivereERileggereInMemoria;
var
  LStream: TDMemoryStream;
  LData: array[0..599] of Byte;
  LRead: array[0..599] of Byte;
  LIndex: Integer;
begin
  for LIndex := 0 to High(LData) do
    LData[LIndex] := Byte(LIndex);
  LStream := TDMemoryStream.Create;
  try
    Assert.IsNull(LStream.Memory);
    Assert.AreEqual(10, LStream.Write(LData, 10));
    Assert.AreEqual(590, LStream.Write(LData[10], 590));
    Assert.AreEqual(600, LStream.Size);
    Assert.AreEqual(600, LStream.Position);
    Assert.IsNotNull(LStream.Memory);
    LStream.Seek(0, sFromBeginning);
    Assert.AreEqual(600, LStream.Read(LRead, 1000));
    Assert.AreEqual(Integer(LData[599]), Integer(LRead[599]));
    LStream.Seek(5, sFromBeginning);
    Assert.AreEqual(2, LStream.Read(LRead, 2));
    Assert.AreEqual(6, Integer(LRead[1]));
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeMuoversiNelloStreamInMemoria;
var
  LStream: TDMemoryStream;
  LData: Int64;
begin
  LStream := TDMemoryStream.Create;
  try
    LData := 0;
    LStream.Write(LData, 8);
    Assert.AreEqual(3, LStream.Seek(3, sFromBeginning));
    Assert.AreEqual(5, LStream.Seek(2, sFromCurrent));
    // dalla fine l'offset va all'indietro
    Assert.AreEqual(6, LStream.Seek(2, sFromEnd));
    Assert.AreEqual(0, LStream.Seek(2, 99));
    Assert.AreEqual(0, LStream.IOResult);
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeLeggereEScrivereSoloNelBloccoAgganciato;
var
  LStream: TAttachableMemoryStream;
  LBlock: array[0..7] of Byte;
  LData: array[0..15] of Byte;
  LIndex: Integer;
begin
  for LIndex := 0 to 15 do
    LData[LIndex] := LIndex + 1;
  FillChar(LBlock, SizeOf(LBlock), 0);
  LStream := TAttachableMemoryStream.Create;
  try
    Assert.AreEqual(0, LStream.Size);
    LStream.Attach(@LBlock, 6);
    Assert.AreEqual(6, LStream.Size);
    Assert.AreEqual(4, LStream.Write(LData, 4));
    Assert.AreEqual(2, LStream.Write(LData, 16));
    Assert.AreEqual(0, LStream.Write(LData, 1));
    Assert.AreEqual(6, LStream.Position);
    Assert.AreEqual(0, Integer(LBlock[6]));
    Assert.AreEqual(0, LStream.Seek(0, sFromBeginning));
    Assert.AreEqual(6, LStream.Read(LData, 16));
    Assert.AreEqual(1, Integer(LData[4]));
    Assert.AreEqual(1, LStream.Seek(1, sFromBeginning));
    Assert.AreEqual(2, LStream.Seek(1, sFromCurrent));
    Assert.AreEqual(5, LStream.Seek(1, sFromEnd));
    Assert.AreEqual(1, LStream.Read(LData, 1));
    Assert.AreEqual(0, LStream.Seek(1, 99));
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeScrivereERileggereUnFile;
var
  LFile: d_delphi.TFile;
  LValue, LRead: Integer;
begin
  LValue := $11223344;
  LFile := d_delphi.TFile.Create(TempFile('a.bin'), fCreate);
  try
    LFile.OnBeginBusy := BeginBusy;
    LFile.OnEndBusy := EndBusy;
    Assert.AreEqual(4, LFile.Write(LValue, 4));
    Assert.AreEqual(4, LFile.Position);
    Assert.AreEqual(4, LFile.Size);
    Assert.AreEqual(0, LFile.Seek(0, sFromBeginning));
    Assert.AreEqual(4, LFile.Read(LRead, 4));
    Assert.AreEqual(LValue, LRead);
    Assert.AreEqual(202, GBusy);
    Assert.AreEqual(1, LFile.Seek(1, sFromBeginning));
    Assert.AreEqual(2, LFile.Seek(1, sFromCurrent));
    Assert.AreEqual(3, LFile.Seek(1, sFromEnd));
    Assert.AreEqual(0, LFile.Seek(1, 99));
    Assert.AreEqual(0, LFile.IOResult);
    Assert.IsNotNull(Pointer(LFile.FileVariable));
  finally
    LFile.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeLasciareLErroreDiScritturaNelRuntime;
var
  LFile: d_delphi.TFile;
  LValue, LStream, LRuntime: Integer;
begin
  LFile := d_delphi.TFile.Create(SequenceFile(4), fOpenReadOnly);
  try
    LValue := 0;
    // il numero di byte restituito da una scrittura fallita non e' definito
    LFile.Write(LValue, 4);
    // difetto conservato (docs\PENDING_ISSUES.md): l'errore resta in System.IOResult, non nello stream
    LStream := LFile.IOResult;
    LRuntime := System.IOResult;
    Assert.AreEqual(0, LStream);
    Assert.AreNotEqual(0, LRuntime);
  finally
    LFile.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeLeggereDalFileConLaCache;
var
  LFile: TCachedFile;
  LData: array[0..63] of Byte;
begin
  LFile := TCachedFile.Create(SequenceFile(64), fOpenReadOnly, 16);
  try
    Assert.AreEqual(4, LFile.Read(LData, 4));
    // gia' nel buffer
    Assert.AreEqual(4, LFile.Read(LData, 4));
    Assert.AreEqual(4, Integer(LData[0]));
    Assert.AreEqual(8, LFile.Position);
    // piu' grande del buffer: lettura diretta
    Assert.AreEqual(32, LFile.Read(LData, 32));
    Assert.AreEqual(8, Integer(LData[0]));
    Assert.AreEqual(40, LFile.Position);
    Assert.AreEqual(2, LFile.Seek(2, sFromBeginning));
    Assert.AreEqual(5, LFile.Seek(3, sFromCurrent));
    Assert.AreEqual(62, LFile.Seek(2, sFromEnd));
    // oltre la fine restituisce solo i byte che ci sono
    Assert.AreEqual(2, LFile.Read(LData, 8));
    Assert.AreEqual(62, Integer(LData[0]));
    Assert.AreEqual(63, Integer(LData[1]));
  finally
    LFile.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeRileggereIByteScrittiConLaCache;
var
  LFile: TCachedFile;
  LData: array[0..3] of Byte;
  LByte: Byte;
begin
  LFile := TCachedFile.Create(SequenceFile(64), fOpenReadWrite, 16);
  try
    LFile.Read(LData, 4);
    LFile.Seek(1, sFromBeginning);
    LByte := 200;
    Assert.AreEqual(1, LFile.Write(LByte, 1));
    LFile.Seek(0, sFromBeginning);
    LFile.Read(LData, 4);
    Assert.AreEqual(200, Integer(LData[1]));
  finally
    LFile.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeAllungareIlFileScrivendoConLaCache;
var
  LFile: TCachedFile;
  LByte: Byte;
begin
  LFile := TCachedFile.Create(SequenceFile(8), fOpenReadWrite);
  try
    LFile.Seek(8, sFromBeginning);
    LByte := 1;
    LFile.Write(LByte, 1);
    Assert.AreEqual(9, LFile.Position);
    Assert.AreEqual(8, LFile.Seek(1, sFromEnd));
  finally
    LFile.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeSalvareUnoStreamSenzaSpostarne;
var
  LStream: TDMemoryStream;
  LValue: Integer;
  LName: string;
begin
  LName := TempFile('copia.bin');
  LStream := TDMemoryStream.Create;
  try
    LValue := $01020304;
    LStream.Write(LValue, 4);
    LStream.Seek(2, sFromBeginning);
    Assert.IsTrue(TDelphiRoutines.SaveStreamToFile(LStream, LName));
    Assert.AreEqual(2, LStream.Position);
    Assert.AreEqual(Int64(4), Int64(Length(System.IOUtils.TFile.ReadAllBytes(LName))));
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStreams.DovrebbeDareFalsoSeLoStreamNonSiSalva;
begin
  Assert.IsFalse(TDelphiRoutines.SaveStreamToFile(nil, TempFile('x.bin')));
end;

end.
