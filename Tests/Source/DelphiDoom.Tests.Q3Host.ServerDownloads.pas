{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the downloads a server    }
{  serves (answers worked out on sv_client.c: SV_BeginDownload_f,              }
{  SV_NextDownload_f, SV_WriteDownloadToClient)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ServerDownloads;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.Message,
  DelphiDoom.Q3Host.ServerDownloads, DelphiDoom.Tests.Q3Host.DownloadFakes;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ServerDownloads = class
  strict private
    FDisk: TFakeDownloadDisk;
    FDiskIntf: IInterface;
    FCoder: IQ3HuffmanCoder;
    FDownloads: TQ3ServerDownloads;
    FAllowed: Integer;
    FPure: Boolean;
    FReferenced: AnsiString;
    FMaxRate: Integer;
    FPrints: string;
    function NewDownloads(ABlockSize, AWindow: Integer): TQ3ServerDownloads;
    function NewMessage: TQ3Message;
    function MakePak(ASize: Integer): TBytes;
    procedure Write(AMessage: TQ3Message; ATime, ARate: Integer);
    function BlockNumbers(AMessage: TQ3Message): TArray<Integer>;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaFileDaServireNonDovrebbeEsistere;
    [Test]
    procedure SenzaRichiestaNonDovrebbeScrivereNulla;
    [Test]
    procedure ConIlDownloadSpentoDovrebbeRifiutareConIlTestoDelC;
    [Test]
    procedure ConIlDownloadSpentoSuUnServerPuroDovrebbeDirloNelTesto;
    [TestCase('solo HTTP (bit 4)', '5,True')]
    [TestCase('bit 2 senza il bit 1', '2,True')]
    [TestCase('HTTP vietato, in banda si', '3,False')]
    procedure IBitDiSvAllowDownloadDovrebberoDecidereIlDownloadInBanda(AFlags: Integer; ARefused: Boolean);
    [Test]
    procedure UnPakDelGiocoNonDovrebbeEssereMandato;
    [Test]
    procedure UnPakDelGiocoConIlSuffissoPk3NonDovrebbeEssereMandato;
    [Test]
    procedure UnPakDellaMissionPackDovrebbeDareIlTestoDiTeamArena;
    [Test]
    procedure UnFileCheIlServerNonReferenziaNonDovrebbeEssereMandato;
    [Test]
    procedure UnFileCheNonEUnPk3NonDovrebbeEssereMandato;
    [Test]
    procedure UnFileCheNonCEDovrebbeDareFileNonTrovato;
    [Test]
    procedure IlBloccoZeroDovrebbeDareLaDimensioneDelFile;
    [Test]
    procedure IlFileDovrebbeArrivareABlocchiEFinireConUnBloccoVuoto;
    [Test]
    procedure UnBloccoNonRiconosciutoEntroUnSecondoNonDovrebbeEssereRimandato;
    [Test]
    procedure UnBloccoNonRiconosciutoDopoUnSecondoDovrebbeEssereRimandato;
    [Test]
    procedure LaFinestraDovrebbeLimitareIBlocchiSenzaRiconoscimento;
    [Test]
    procedure IBlocchiPerPacchettoDovrebberoSeguireLaVelocita;
    [Test]
    procedure IlMassimoDiVelocitaDelServerDovrebbeLimitareIBlocchi;
    [Test]
    procedure UnRiconoscimentoDelBloccoGiustoDovrebbeFarAvanzare;
    [Test]
    procedure UnRiconoscimentoDelBloccoSbagliatoDovrebbeEssereRifiutato;
    [Test]
    procedure IlRiconoscimentoDellUltimoBloccoDovrebbeChiudereIlDownload;
    [Test]
    procedure StopDovrebbeChiudereIlDownload;
    [Test]
    procedure UnaNuovaRichiestaDovrebbeRiprendereDaCapo;
    [Test]
    procedure UnClienteDovrebbeScaricareSenzaDisturbareUnAltro;
  end;

implementation

uses
  System.Classes, DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.Download.Intf;

const
  BLOCK = 100;
  WINDOW = 4;
  RATE_ONE_BLOCK = 1000;
  PAK_NAME = 'baseoa/zzz-extra';

procedure TTestQ3ServerDownloads.Setup;
begin
  FDisk := TFakeDownloadDisk.Create;
  FDiskIntf := FDisk;
  FCoder := TQ3NetFactory.CreateMessageHuffman;
  FAllowed := 1;
  FPure := False;
  FReferenced := AnsiString(PAK_NAME + ' baseoa/pak0 missionpack/pak0');
  FMaxRate := 0;
  FPrints := '';
  FDownloads := NewDownloads(BLOCK, WINDOW);
end;

procedure TTestQ3ServerDownloads.TearDown;
begin
  FDownloads.Free;
  FDiskIntf := nil;
end;

function TTestQ3ServerDownloads.NewDownloads(ABlockSize, AWindow: Integer): TQ3ServerDownloads;
var
  LSettings: TQ3ServerDownloadSettings;
begin
  LSettings := Default(TQ3ServerDownloadSettings);
  LSettings.Files := FDisk;
  LSettings.BlockSize := ABlockSize;
  LSettings.Window := AWindow;
  LSettings.IdPakFolders := ['baseq3', 'missionpack', 'baseoa'];
  LSettings.AllowDownload :=
    function: Integer
    begin
      Result := FAllowed;
    end;
  LSettings.IsPure :=
    function: Boolean
    begin
      Result := FPure;
    end;
  LSettings.MaxRate :=
    function: Integer
    begin
      Result := FMaxRate;
    end;
  LSettings.ReferencedNames :=
    function: AnsiString
    begin
      Result := FReferenced;
    end;
  LSettings.Print :=
    procedure(AText: AnsiString)
    begin
      FPrints := FPrints + string(AText);
    end;
  Result := TQ3ServerDownloads.Create(LSettings);
end;

function TTestQ3ServerDownloads.NewMessage: TQ3Message;
var
  LBuffer: TBytes;
begin
  SetLength(LBuffer, 16384);
  Result := TQ3NetFactory.CreateMessage(FCoder);
  Result.Init(LBuffer, 16384);
  Result.AllowOverflow := True;
end;

// a pak of ASize bytes that are all different from the next one
function TTestQ3ServerDownloads.MakePak(ASize: Integer): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, ASize);
  for LIndex := 0 to ASize - 1 do
    Result[LIndex] := Byte(LIndex * 7 + 3);
  FDisk.Put(PAK_NAME + '.pk3', Result);
end;

procedure TTestQ3ServerDownloads.Write(AMessage: TQ3Message; ATime, ARate: Integer);
begin
  FDownloads.WriteTo(0, AMessage, ATime, ARate, 50);
end;

// the numbers of the blocks the message holds, in order (-1 for a refusal)
function TTestQ3ServerDownloads.BlockNumbers(AMessage: TQ3Message): TArray<Integer>;
var
  LSize, LBlock: Integer;
  LData: TBytes;
begin
  Result := nil;
  AMessage.BeginReading;
  while AMessage.ReadCount < AMessage.CurSize do
  begin
    Assert.AreEqual<Integer>(Q3_SVC_DOWNLOAD, AMessage.ReadByte);
    LBlock := AMessage.ReadShort;
    Result := Result + [LBlock];
    if LBlock = 0 then
      AMessage.ReadLong;
    LSize := AMessage.ReadShort;
    if LSize > 0 then
    begin
      SetLength(LData, LSize);
      AMessage.ReadData(LData, LSize);
    end;
  end;
end;

procedure TTestQ3ServerDownloads.SenzaFileDaServireNonDovrebbeEsistere;
var
  LSettings: TQ3ServerDownloadSettings;
begin
  LSettings := Default(TQ3ServerDownloadSettings);
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerDownloads.Create(LSettings).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3ServerDownloads.SenzaRichiestaNonDovrebbeScrivereNulla;
var
  LMessage: TQ3Message;
begin
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    Assert.AreEqual(0, LMessage.CurSize);
    Assert.IsFalse(FDownloads.IsDownloading(0));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.ConIlDownloadSpentoDovrebbeRifiutareConIlTestoDelC;
var
  LMessage: TQ3Message;
  LText: AnsiString;
begin
  MakePak(250);
  FAllowed := 0;
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    Assert.AreEqual<Integer>(Q3_SVC_DOWNLOAD, LMessage.ReadByte);
    // the client expects block zero, with an illegal size
    Assert.AreEqual(0, LMessage.ReadShort);
    Assert.AreEqual(-1, LMessage.ReadLong);
    LText := LMessage.ReadString;
    Assert.AreEqual('Could not download "baseoa/zzz-extra.pk3" because autodownloading is disabled on the server.'#10#10 +
      'The server you are connecting to is not a pure server, set autodownload to No in your settings and you might be able to join the game anyway.'#10,
      string(LText));
    // the name is forgotten: nothing more is written
    Assert.IsFalse(FDownloads.IsDownloading(0));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.ConIlDownloadSpentoSuUnServerPuroDovrebbeDirloNelTesto;
var
  LMessage: TQ3Message;
  LText: AnsiString;
begin
  MakePak(250);
  FAllowed := 0;
  FPure := True;
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    LMessage.ReadLong;
    LText := LMessage.ReadString;
    Assert.IsTrue(Pos('You will need to get this file elsewhere before you can connect to this pure server.', string(LText)) > 0,
      string(LText));
  finally
    LMessage.Free;
  end;
end;

// ioquake3: the file goes in band only with DLF_ENABLE and without DLF_NO_UDP
procedure TTestQ3ServerDownloads.IBitDiSvAllowDownloadDovrebberoDecidereIlDownloadInBanda(AFlags: Integer;
  ARefused: Boolean);
var
  LMessage: TQ3Message;
begin
  MakePak(250);
  FAllowed := AFlags;
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    Assert.AreEqual<Integer>(Q3_SVC_DOWNLOAD, LMessage.ReadByte);
    Assert.AreEqual(0, LMessage.ReadShort);
    if ARefused then
      Assert.AreEqual(-1, LMessage.ReadLong)
    else
      Assert.AreEqual(250, LMessage.ReadLong);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnPakDelGiocoNonDovrebbeEssereMandato;
var
  LMessage: TQ3Message;
  LText: AnsiString;
begin
  FDisk.Put('baseoa/pak0.pk3', MakePak(10));
  FDownloads.Request(0, 'baseoa/pak0.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    Assert.AreEqual(-1, LMessage.ReadLong);
    LText := LMessage.ReadString;
    Assert.AreEqual('Cannot autodownload id pk3 file "baseoa/pak0.pk3"', string(LText));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnPakDelGiocoConIlSuffissoPk3NonDovrebbeEssereMandato;
var
  LMessage: TQ3Message;
begin
  // 1.32 compares "baseq3/pak8.pk3" with "baseq3/pak8" and sends it: here it is refused
  FDisk.Put('baseq3/pak8.pk3', MakePak(10));
  FDownloads.Request(0, 'baseq3/pak8.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    Assert.AreEqual(-1, LMessage.ReadLong);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnPakDellaMissionPackDovrebbeDareIlTestoDiTeamArena;
var
  LMessage: TQ3Message;
  LText: AnsiString;
begin
  FDisk.Put('missionpack/pak0.pk3', MakePak(10));
  FDownloads.Request(0, 'missionpack/pak0.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    LMessage.ReadLong;
    LText := LMessage.ReadString;
    Assert.IsTrue(Pos('Cannot autodownload Team Arena file "missionpack/pak0.pk3"', string(LText)) = 1, string(LText));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnFileCheIlServerNonReferenziaNonDovrebbeEssereMandato;
var
  LMessage: TQ3Message;
begin
  FDisk.Put('baseoa/secret.pk3', MakePak(10));
  FDownloads.Request(0, 'baseoa/secret.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    Assert.AreEqual(-1, LMessage.ReadLong);
    Assert.AreEqual('File "baseoa/secret.pk3" not found on server for autodownloading.'#10, string(LMessage.ReadString));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnFileCheNonEUnPk3NonDovrebbeEssereMandato;
var
  LMessage: TQ3Message;
begin
  FDisk.Put('q3config.cfg', MakePak(10));
  FReferenced := 'q3config';
  FDownloads.Request(0, 'q3config.cfg');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    Assert.AreEqual(-1, LMessage.ReadLong);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnFileCheNonCEDovrebbeDareFileNonTrovato;
var
  LMessage: TQ3Message;
begin
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    LMessage.ReadByte;
    LMessage.ReadShort;
    Assert.AreEqual(-1, LMessage.ReadLong);
    Assert.AreEqual('File "baseoa/zzz-extra.pk3" not found on server for autodownloading.'#10, string(LMessage.ReadString));
    Assert.IsTrue(Pos('file not found on server', FPrints) > 0);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.IlBloccoZeroDovrebbeDareLaDimensioneDelFile;
var
  LMessage: TQ3Message;
  LData: TBytes;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, RATE_ONE_BLOCK);
    LMessage.BeginReading;
    Assert.AreEqual<Integer>(Q3_SVC_DOWNLOAD, LMessage.ReadByte);
    Assert.AreEqual(0, LMessage.ReadShort);
    Assert.AreEqual(250, LMessage.ReadLong);
    Assert.AreEqual(BLOCK, LMessage.ReadShort);
    SetLength(LData, BLOCK);
    LMessage.ReadData(LData, BLOCK);
    Assert.AreEqual(Byte(3), LData[0]);
    Assert.AreEqual(Byte(10), LData[1]);
    Assert.IsTrue(Pos('begining "baseoa/zzz-extra.pk3"', FPrints) > 0);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.IlFileDovrebbeArrivareABlocchiEFinireConUnBloccoVuoto;
var
  LMessage: TQ3Message;
  LBlocks: TArray<Integer>;
  LTime, LRound: Integer;
  LAll: TArray<Integer>;
begin
  // 250 bytes in blocks of 100 are three blocks and the empty one; one block for every packet
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LTime := 1000;
  for LRound := 0 to 3 do
  begin
    LMessage := NewMessage;
    try
      Write(LMessage, LTime, RATE_ONE_BLOCK);
      LBlocks := BlockNumbers(LMessage);
      Assert.AreEqual<Integer>(1, Length(LBlocks), 'blocks in packet ' + IntToStr(LRound));
      LAll := LAll + LBlocks;
    finally
      LMessage.Free;
    end;
    Assert.IsTrue(FDownloads.Acknowledge(0, LRound, LTime));
    Inc(LTime, 50);
  end;
  for LRound := 0 to 3 do
    Assert.AreEqual<Integer>(LRound, LAll[LRound]);
  // the empty block was acknowledged: the file is closed
  Assert.IsFalse(FDownloads.IsDownloading(0));
  Assert.IsTrue(Pos('file "baseoa/zzz-extra.pk3" completed', FPrints) > 0);
end;

procedure TTestQ3ServerDownloads.UnBloccoNonRiconosciutoEntroUnSecondoNonDovrebbeEssereRimandato;
var
  LMessage: TQ3Message;
begin
  // the window holds all the blocks (4): the three of the file and the empty one go out, then nothing
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    // a rate that fits all of them
    Write(LMessage, 1000, 100000);
    Assert.AreEqual<Integer>(4, Length(BlockNumbers(LMessage)));
  finally
    LMessage.Free;
  end;
  LMessage := NewMessage;
  try
    Write(LMessage, 1900, 100000);
    Assert.AreEqual(0, LMessage.CurSize);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnBloccoNonRiconosciutoDopoUnSecondoDovrebbeEssereRimandato;
var
  LMessage: TQ3Message;
  LBlocks: TArray<Integer>;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, 100000);
  finally
    LMessage.Free;
  end;
  // nothing was acknowledged for more than a second: it starts again from the block the client waits for
  LMessage := NewMessage;
  try
    Write(LMessage, 2001, 100000);
    LBlocks := BlockNumbers(LMessage);
    Assert.AreEqual<Integer>(4, Length(LBlocks));
    Assert.AreEqual(0, LBlocks[0]);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.LaFinestraDovrebbeLimitareIBlocchiSenzaRiconoscimento;
var
  LMessage: TQ3Message;
begin
  // 1000 bytes are ten blocks, the window is four
  MakePak(1000);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, 100000);
    Assert.AreEqual<Integer>(4, Length(BlockNumbers(LMessage)));
  finally
    LMessage.Free;
  end;
  Assert.IsTrue(FDownloads.Acknowledge(0, 0, 1010));
  LMessage := NewMessage;
  try
    Write(LMessage, 1020, 100000);
    // block 4 fits now that block 0 is acknowledged
    Assert.AreEqual<Integer>(1, Length(BlockNumbers(LMessage)));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.IBlocchiPerPacchettoDovrebberoSeguireLaVelocita;
var
  LMessage: TQ3Message;
begin
  // (rate * snapshotMsec / 1000 + blocksize) / blocksize: 3000 * 50 / 1000 = 150, (150 + 100) / 100 = 2
  MakePak(1000);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, 3000);
    Assert.AreEqual<Integer>(2, Length(BlockNumbers(LMessage)));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.IlMassimoDiVelocitaDelServerDovrebbeLimitareIBlocchi;
var
  LMessage: TQ3Message;
begin
  MakePak(1000);
  FMaxRate := 2000;
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    // 2000 * 50 / 1000 = 100, (100 + 100) / 100 = 2 though the client could take 20 blocks
    Write(LMessage, 1000, 90000);
    Assert.AreEqual<Integer>(2, Length(BlockNumbers(LMessage)));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnRiconoscimentoDelBloccoGiustoDovrebbeFarAvanzare;
var
  LMessage: TQ3Message;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, 100000);
  finally
    LMessage.Free;
  end;
  Assert.IsTrue(FDownloads.Acknowledge(0, 0, 1000));
  Assert.IsTrue(FDownloads.Acknowledge(0, 1, 1000));
  Assert.IsFalse(FDownloads.Acknowledge(0, 1, 1000), 'the block that waits is the third');
end;

procedure TTestQ3ServerDownloads.UnRiconoscimentoDelBloccoSbagliatoDovrebbeEssereRifiutato;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  // the server waits for block 0
  Assert.IsFalse(FDownloads.Acknowledge(0, 5, 1000));
end;

procedure TTestQ3ServerDownloads.IlRiconoscimentoDellUltimoBloccoDovrebbeChiudereIlDownload;
var
  LMessage: TQ3Message;
begin
  MakePak(150);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, 100000);
    // two blocks and the empty one
    Assert.AreEqual<Integer>(3, Length(BlockNumbers(LMessage)));
  finally
    LMessage.Free;
  end;
  Assert.IsTrue(FDownloads.Acknowledge(0, 0, 1000));
  Assert.IsTrue(FDownloads.Acknowledge(0, 1, 1000));
  Assert.IsTrue(FDownloads.IsDownloading(0));
  Assert.IsTrue(FDownloads.Acknowledge(0, 2, 1000));
  Assert.IsFalse(FDownloads.IsDownloading(0));
end;

procedure TTestQ3ServerDownloads.StopDovrebbeChiudereIlDownload;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  Assert.IsTrue(FDownloads.IsDownloading(0));
  FDownloads.Stop(0);
  Assert.IsFalse(FDownloads.IsDownloading(0));
  Assert.IsTrue(Pos('file "baseoa/zzz-extra.pk3" aborted', FPrints) > 0);
end;

procedure TTestQ3ServerDownloads.UnaNuovaRichiestaDovrebbeRiprendereDaCapo;
var
  LMessage: TQ3Message;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1000, 100000);
  finally
    LMessage.Free;
  end;
  FDownloads.Request(0, PAK_NAME + '.pk3');
  LMessage := NewMessage;
  try
    Write(LMessage, 1010, 100000);
    Assert.AreEqual(0, BlockNumbers(LMessage)[0]);
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3ServerDownloads.UnClienteDovrebbeScaricareSenzaDisturbareUnAltro;
var
  LMessage: TQ3Message;
begin
  MakePak(250);
  FDownloads.Request(0, PAK_NAME + '.pk3');
  Assert.IsFalse(FDownloads.IsDownloading(1));
  LMessage := NewMessage;
  try
    FDownloads.WriteTo(1, LMessage, 1000, 100000, 50);
    Assert.AreEqual(0, LMessage.CurSize);
  finally
    LMessage.Free;
  end;
  Assert.IsTrue(FDownloads.IsDownloading(0));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerDownloads);

end.
