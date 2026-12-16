{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the checksums of the      }
{  pure paks. Small pk3 files made in a temporary folder (answers worked out   }
{  on files.c and sv_client.c) and, with the data of OpenArena, the answers of }
{  the real functions of Quake III compiled with gcc (Tools\Verifica\254\      }
{  build-pakcheck.sh, Tests\Data\Q3Host\pakchecks.golden.txt)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PakChecksums;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.Pak.Intf,
  DelphiDoom.Q3Host.PureVerifier;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PakChecksums = class
  strict private
    FRoot: string;
    FFiles: IGameFileSystem;
    FInspector: IGameFileSystemInspector;
    FRandom: Integer;
    function Settings(const ABasePath: string): IGameFileSystem;
    procedure MakePak(const AName: string; const AFiles: array of string);
    function Paks: IQ3PakChecksums;
    class function FixedRandom: TFunc<Integer>; static;
    function CrcsOf(const AName: string): TArray<Cardinal>;
    function PureOf(const AName: string; AFeed: Integer): Integer;
    function Tokens(const AText: AnsiString): TArray<AnsiString>;
    function Command(const APaks: IQ3PakChecksums; AServerId: Integer): TArray<AnsiString>;
    function Expectation(const AServer: IQ3PakChecksums): TQ3PureExpectation;
    function GoodCommand: TArray<AnsiString>;
    function WithPaks(const APaks: array of Integer): TArray<AnsiString>;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IChecksumDeiPakCaricatiDovrebberoSeguireLOrdineDiRicerca;
    [Test]
    procedure IlChecksumConLaChiaveDovrebbeEssereQuelloDiComBlockChecksumKey;
    [Test]
    procedure UnFileDiUnPakDovrebbeDareIlChecksumDelPrimoPakCheLoHa;
    [Test]
    procedure UnFileChePassaIlPercorsoIndietroNonDovrebbeEssereTrovato;
    [Test]
    procedure UnoShaderOUnTestoNonDovrebbeRenderePakReferenziato;
    [Test]
    procedure UnaTexturaDovrebbeRenderePakReferenziatoEDarloNellaListaCompleta;
    [Test]
    procedure IChecksumPuriDelClientDovrebberoAvereCgameUiAChiocciolaEIlNumeroCodificato;
    [Test]
    procedure UnNuovoFeedDovrebbeDimenticareLeReferenze;
    [Test]
    procedure UnFileSciolto_DovrebbeAggiungereIlChecksumFinto;
    [Test]
    procedure UnFileDiConfigurazioneSciolto_NonDovrebbeAggiungereIlChecksumFinto;
    [Test]
    procedure IlComandoCpDovrebbeComporreLaStringaDelC;
    [Test]
    procedure UnClientConGliStessiPakDovrebbeEssereAutentico;
    [Test]
    procedure UnCpDiUnFeedVecchioDovrebbeEssereIgnorato;
    [Test]
    procedure UnUiDiversoDovrebbeEssereRifiutato;
    [Test]
    procedure UnPakCheIlServerNonHaDovrebbeEssereRifiutato;
    [Test]
    procedure UnPakNominatoDueVolteDovrebbeEssereRifiutato;
    [Test]
    procedure UnNumeroDiPakCodificatoSbagliatoDovrebbeEssereRifiutato;
    [Test]
    procedure UnCpTroppoCortoDovrebbeEssereRifiutato;
    [Test]
    procedure SenzaIFileDelGiocoIlServerDovrebbeRifiutareTutti;
    [Test]
    procedure IChecksumDiOpenArenaDovrebberoEssereQuelliDelC;
  end;

implementation

uses
  System.IOUtils, System.Zip, System.StrUtils, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory,
  DelphiDoom.IdLib.Hashing.Md4, DelphiDoom.IdLib.Hashing.Types, DelphiDoom.Q3Host.PakChecksums,
  DelphiDoom.Q3Host.PakReferencingFiles, DelphiDoom.Q3Host.PureClientCommand,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  FEED = 123456789;
  SERVER_ID = 5000;

procedure TTestQ3PakChecksums.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'q3pak_' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'base\baseoa'));
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'home'));
  // two paks: pak1 is searched first
  MakePak('pak0.pk3', ['vm/cgame.qvm', 'vm/ui.qvm', 'scripts/a.shader', 'textures/t.tga', 'ui/m.menu']);
  MakePak('pak1.pk3', ['vm/qagame.qvm', 'models/m.md3', 'scripts/b.shader']);
  FFiles := Settings(TPath.Combine(FRoot, 'base'));
  FFiles.Startup;
  Assert.IsTrue(Supports(FFiles, IGameFileSystemInspector, FInspector));
  FRandom := 424242;
end;

procedure TTestQ3PakChecksums.TearDown;
begin
  FInspector := nil;
  FFiles := nil;
  if TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
end;

function TTestQ3PakChecksums.Settings(const ABasePath: string): IGameFileSystem;
var
  LSettings: TGameFsSettings;
begin
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := ABasePath;
  LSettings.GameBase := 'baseoa';
  LSettings.Game := 'baseoa';
  LSettings.SavePath := TPath.Combine(FRoot, 'home');
  LSettings.PakExtension := '.pk3';
  Result := TGameFileSystemFactory.CreateOnDisk(LSettings);
end;

// every file holds its own name as text, so the CRC of each is different
procedure TTestQ3PakChecksums.MakePak(const AName: string; const AFiles: array of string);
var
  LZip: TZipFile;
  LName: string;
begin
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(FRoot, 'base\baseoa\' + AName), zmWrite);
    for LName in AFiles do
      LZip.Add(TEncoding.ASCII.GetBytes(LName + ' of ' + AName), LName);
    LZip.Close;
  finally
    LZip.Free;
  end;
end;

class function TTestQ3PakChecksums.FixedRandom: TFunc<Integer>;
begin
  Result :=
    function: Integer
    begin
      Result := 12345;
    end;
end;

function TTestQ3PakChecksums.Paks: IQ3PakChecksums;
begin
  Result := TQ3PakChecksums.Create(FInspector, 'baseoa', '.dm_71',
    function: Integer
    begin
      Result := FRandom;
    end);
  Result.ChecksumFeed := FEED;
end;

function TTestQ3PakChecksums.CrcsOf(const AName: string): TArray<Cardinal>;
var
  LZip: TZipFile;
  LIndex: Integer;
begin
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(FRoot, 'base\baseoa\' + AName), zmRead);
    SetLength(Result, LZip.FileCount);
    for LIndex := 0 to LZip.FileCount - 1 do
      Result[LIndex] := LZip.FileInfo[LIndex].CRC32;
    LZip.Close;
  finally
    LZip.Free;
  end;
end;

// Com_BlockChecksumKey of the C: the key, then the CRC list
function TTestQ3PakChecksums.PureOf(const AName: string; AFeed: Integer): Integer;
var
  LCrcs: TArray<Cardinal>;
  LMd4: TIdMd4;
begin
  LCrcs := CrcsOf(AName);
  LMd4 := TIdMd4.Create;
  try
    LMd4.Update(AFeed, 4);
    LMd4.Update(LCrcs[0], 4 * Length(LCrcs));
    Result := Integer(TIdDigests.FoldToCardinal(LMd4.Final));
  finally
    LMd4.Free;
  end;
end;

function TTestQ3PakChecksums.Tokens(const AText: AnsiString): TArray<AnsiString>;
var
  LPart: string;
begin
  Result := nil;
  for LPart in SplitString(string(AText), ' ') do
    if LPart <> '' then
      Result := Result + [AnsiString(LPart)];
end;

function TTestQ3PakChecksums.Command(const APaks: IQ3PakChecksums; AServerId: Integer): TArray<AnsiString>;
begin
  Result := Tokens(TQ3PureClientCommand.Checksums(APaks, AServerId));
end;

procedure TTestQ3PakChecksums.IChecksumDeiPakCaricatiDovrebberoSeguireLOrdineDiRicerca;
var
  LCrcs: TArray<Cardinal>;
  LExpected1, LExpected0: Integer;
begin
  LCrcs := CrcsOf('pak1.pk3');
  LExpected1 := Integer(TIdMd4.BlockChecksum(LCrcs[0], 4 * Length(LCrcs)));
  LCrcs := CrcsOf('pak0.pk3');
  LExpected0 := Integer(TIdMd4.BlockChecksum(LCrcs[0], 4 * Length(LCrcs)));
  Assert.AreEqual(string(AnsiString(IntToStr(LExpected1) + ' ' + IntToStr(LExpected0) + ' ')),
    string(Paks.LoadedChecksums));
  Assert.AreEqual('pak1 pak0', string(Paks.LoadedNames));
end;

procedure TTestQ3PakChecksums.IlChecksumConLaChiaveDovrebbeEssereQuelloDiComBlockChecksumKey;
var
  LPaks: IQ3PakChecksums;
begin
  LPaks := Paks;
  Assert.AreEqual(string(AnsiString(IntToStr(PureOf('pak1.pk3', FEED)) + ' ' + IntToStr(PureOf('pak0.pk3', FEED)) + ' ')),
    string(LPaks.LoadedPureChecksums));
  // another feed gives other numbers, and the key is not an xor of the plain one
  LPaks.ChecksumFeed := -77;
  Assert.AreEqual(string(AnsiString(IntToStr(PureOf('pak1.pk3', -77)) + ' ' + IntToStr(PureOf('pak0.pk3', -77)) + ' ')),
    string(LPaks.LoadedPureChecksums));
end;

procedure TTestQ3PakChecksums.UnFileDiUnPakDovrebbeDareIlChecksumDelPrimoPakCheLoHa;
var
  LChecksum: Integer;
begin
  Assert.IsTrue(Paks.FileIsInPak('vm/cgame.qvm', LChecksum));
  Assert.AreEqual(PureOf('pak0.pk3', FEED), LChecksum);
  // case and the slash do not count
  Assert.IsTrue(Paks.FileIsInPak('\VM/Qagame.QVM', LChecksum));
  Assert.AreEqual(PureOf('pak1.pk3', FEED), LChecksum);
  Assert.IsFalse(Paks.FileIsInPak('vm/nothing.qvm', LChecksum));
end;

procedure TTestQ3PakChecksums.UnFileChePassaIlPercorsoIndietroNonDovrebbeEssereTrovato;
var
  LChecksum: Integer;
begin
  Assert.IsFalse(Paks.FileIsInPak('vm/../vm/cgame.qvm', LChecksum));
  Assert.IsFalse(Paks.Touch('vm/../vm/cgame.qvm'));
end;

procedure TTestQ3PakChecksums.UnoShaderOUnTestoNonDovrebbeRenderePakReferenziato;
var
  LPaks: IQ3PakChecksums;
  LFiles: IGameFileSystem;
  LData: TBytes;
begin
  LPaks := Paks;
  LFiles := TQ3ReferencingFileSystem.Create(FFiles, LPaks);
  Assert.IsTrue(LFiles.ReadFile('scripts/a.shader', LData));
  Assert.IsTrue(LFiles.ReadFile('ui/m.menu', LData));
  // the paks that are not the base game would count: baseoa ones do not
  Assert.AreEqual('', string(LPaks.ReferencedChecksums));
end;

procedure TTestQ3PakChecksums.UnaTexturaDovrebbeRenderePakReferenziatoEDarloNellaListaCompleta;
var
  LPaks: IQ3PakChecksums;
  LFiles: IGameFileSystem;
  LData: TBytes;
  LCrcs: TArray<Cardinal>;
begin
  LPaks := Paks;
  LFiles := TQ3ReferencingFileSystem.Create(FFiles, LPaks);
  Assert.IsTrue(LFiles.ReadFile('textures/t.tga', LData));
  LCrcs := CrcsOf('pak0.pk3');
  Assert.AreEqual(string(AnsiString(IntToStr(Integer(TIdMd4.BlockChecksum(LCrcs[0], 4 * Length(LCrcs)))) + ' ')),
    string(LPaks.ReferencedChecksums));
  Assert.AreEqual('baseoa/pak0', string(LPaks.ReferencedNames).Replace(' ', '').Replace('baseoa/pak0', 'baseoa/pak0'));
end;

procedure TTestQ3PakChecksums.IChecksumPuriDelClientDovrebberoAvereCgameUiAChiocciolaEIlNumeroCodificato;
var
  LPaks: IQ3PakChecksums;
  LFiles: IGameFileSystem;
  LData: TBytes;
  LTokens: TArray<AnsiString>;
  LPure0, LPure1, LEncoded: Integer;
begin
  LPaks := Paks;
  LFiles := TQ3ReferencingFileSystem.Create(FFiles, LPaks);
  Assert.IsTrue(LFiles.ReadFile('vm/cgame.qvm', LData));
  Assert.IsTrue(LFiles.ReadFile('vm/ui.qvm', LData));
  Assert.IsTrue(LFiles.ReadFile('models/m.md3', LData));
  LTokens := Tokens(LPaks.ReferencedPureChecksums);
  // cgame ui @ the paks that count in search order (pak1, pak0) and the encoded number
  Assert.AreEqual<Integer>(6, Length(LTokens));
  LPure0 := PureOf('pak0.pk3', FEED);
  LPure1 := PureOf('pak1.pk3', FEED);
  Assert.AreEqual(IntToStr(LPure0), string(LTokens[0]));
  Assert.AreEqual(IntToStr(LPure0), string(LTokens[1]));
  Assert.AreEqual('@', string(LTokens[2]));
  Assert.AreEqual(IntToStr(LPure1), string(LTokens[3]));
  Assert.AreEqual(IntToStr(LPure0), string(LTokens[4]));
  LEncoded := FEED xor LPure1 xor LPure0 xor 2;
  Assert.AreEqual(IntToStr(LEncoded), string(LTokens[5]));
end;

procedure TTestQ3PakChecksums.UnNuovoFeedDovrebbeDimenticareLeReferenze;
var
  LPaks: IQ3PakChecksums;
  LFiles: IGameFileSystem;
  LData: TBytes;
begin
  LPaks := Paks;
  LFiles := TQ3ReferencingFileSystem.Create(FFiles, LPaks);
  Assert.IsTrue(LFiles.ReadFile('textures/t.tga', LData));
  Assert.AreNotEqual('', string(LPaks.ReferencedChecksums));
  // FS_ConditionalRestart with the same feed does nothing
  LPaks.ChecksumFeed := FEED;
  Assert.AreNotEqual('', string(LPaks.ReferencedChecksums));
  LPaks.ChecksumFeed := FEED + 1;
  Assert.AreEqual('', string(LPaks.ReferencedChecksums));
end;

procedure TTestQ3PakChecksums.UnFileSciolto_DovrebbeAggiungereIlChecksumFinto;
var
  LPaks: IQ3PakChecksums;
  LFiles: IGameFileSystem;
  LData: TBytes;
  LTokens: TArray<AnsiString>;
begin
  TFile.WriteAllText(TPath.Combine(FRoot, 'base\baseoa\loose.tga'), 'x');
  LPaks := Paks;
  LFiles := TQ3ReferencingFileSystem.Create(FFiles, LPaks);
  Assert.IsTrue(LFiles.ReadFile('loose.tga', LData));
  Assert.IsTrue(LFiles.ReadFile('vm/cgame.qvm', LData));
  Assert.IsTrue(LFiles.ReadFile('vm/ui.qvm', LData));
  LTokens := Tokens(LPaks.ReferencedPureChecksums);
  // the fake number comes after every flag, as in the C: cgame, fake, ui, fake, @, general, fake, encoded
  Assert.AreEqual<Integer>(8, Length(LTokens));
  Assert.AreEqual(IntToStr(FRandom), string(LTokens[1]));
  Assert.AreEqual(IntToStr(FRandom), string(LTokens[3]));
  Assert.AreEqual('@', string(LTokens[4]));
  Assert.AreEqual(IntToStr(FRandom), string(LTokens[6]));
end;

procedure TTestQ3PakChecksums.UnFileDiConfigurazioneSciolto_NonDovrebbeAggiungereIlChecksumFinto;
var
  LPaks: IQ3PakChecksums;
  LFiles: IGameFileSystem;
  LData: TBytes;
  LTokens: TArray<AnsiString>;
begin
  TFile.WriteAllText(TPath.Combine(FRoot, 'base\baseoa\q3config.cfg'), 'x');
  TFile.WriteAllText(TPath.Combine(FRoot, 'base\baseoa\a.dm_71'), 'x');
  TFile.WriteAllText(TPath.Combine(FRoot, 'base\baseoa\b.dat'), 'x');
  LPaks := Paks;
  LFiles := TQ3ReferencingFileSystem.Create(FFiles, LPaks);
  Assert.IsTrue(LFiles.ReadFile('q3config.cfg', LData));
  Assert.IsTrue(LFiles.ReadFile('a.dm_71', LData));
  Assert.IsTrue(LFiles.ReadFile('b.dat', LData));
  Assert.IsTrue(LFiles.ReadFile('vm/cgame.qvm', LData));
  LTokens := Tokens(LPaks.ReferencedPureChecksums);
  // cgame @ general encoded
  Assert.AreEqual('@', string(LTokens[1]));
end;

procedure TTestQ3PakChecksums.IlComandoCpDovrebbeComporreLaStringaDelC;
var
  LPaks: IQ3PakChecksums;
  LText, LPrefix: AnsiString;
begin
  LPaks := Paks;
  LPaks.Touch('vm/cgame.qvm');
  LPaks.Touch('vm/ui.qvm');
  LText := TQ3PureClientCommand.Checksums(LPaks, SERVER_ID);
  LPrefix := AnsiString('cp ' + IntToStr(SERVER_ID) + ' ');
  Assert.AreEqual(string(LPrefix), string(Copy(LText, 1, Length(LPrefix))));
  Assert.AreEqual(string(LPaks.ReferencedPureChecksums), string(Copy(LText, Length(LPrefix) + 1, MaxInt)));
  Assert.AreEqual('vdr', TQ3PureClientCommand.ResetText);
end;

function TTestQ3PakChecksums.Expectation(const AServer: IQ3PakChecksums): TQ3PureExpectation;
var
  LChecksum: Integer;
begin
  Result := Default(TQ3PureExpectation);
  Result.GameFilesFound := AServer.FileIsInPak('vm/cgame.qvm', LChecksum);
  Result.CgameChecksum := LChecksum;
  if Result.GameFilesFound then
    Result.GameFilesFound := AServer.FileIsInPak('vm/ui.qvm', LChecksum);
  Result.UiChecksum := LChecksum;
  Result.ServerChecksums := AServer.LoadedPureChecksums;
  Result.ChecksumFeed := FEED;
  Result.FeedServerId := SERVER_ID;
end;

// a client that read cgame, ui and a model: the paks the server has
function TTestQ3PakChecksums.GoodCommand: TArray<AnsiString>;
var
  LClient: IQ3PakChecksums;
begin
  LClient := Paks;
  LClient.Touch('vm/cgame.qvm');
  LClient.Touch('vm/ui.qvm');
  LClient.Touch('models/m.md3');
  Result := Command(LClient, SERVER_ID);
end;

procedure TTestQ3PakChecksums.UnClientConGliStessiPakDovrebbeEssereAutentico;
begin
  Assert.AreEqual(Ord(TQ3PureVerdict.Authentic), Ord(TQ3PureVerifier.Verify(GoodCommand, Expectation(Paks))));
end;

procedure TTestQ3PakChecksums.UnCpDiUnFeedVecchioDovrebbeEssereIgnorato;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[1] := AnsiString(IntToStr(SERVER_ID - 1));
  Assert.AreEqual(Ord(TQ3PureVerdict.Outdated), Ord(TQ3PureVerifier.Verify(LCommand, Expectation(Paks))));
end;

procedure TTestQ3PakChecksums.UnUiDiversoDovrebbeEssereRifiutato;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[3] := '12345';
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure), Ord(TQ3PureVerifier.Verify(LCommand, Expectation(Paks))));
  // the ui in the place of the delimiter
  LCommand := GoodCommand;
  LCommand[3] := '@';
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure), Ord(TQ3PureVerifier.Verify(LCommand, Expectation(Paks))));
end;

// "cp serverId cgame ui @ pak ... encoded" with the encoded number made as the client makes it
function TTestQ3PakChecksums.WithPaks(const APaks: array of Integer): TArray<AnsiString>;
var
  LGood: TArray<AnsiString>;
  LEncoded, LIndex: Integer;
begin
  LGood := GoodCommand;
  Result := Copy(LGood, 0, 5);
  LEncoded := FEED;
  for LIndex := 0 to High(APaks) do
  begin
    Result := Result + [AnsiString(IntToStr(APaks[LIndex]))];
    LEncoded := LEncoded xor APaks[LIndex];
  end;
  LEncoded := LEncoded xor Length(APaks);
  Result := Result + [AnsiString(IntToStr(LEncoded))];
end;

procedure TTestQ3PakChecksums.UnPakCheIlServerNonHaDovrebbeEssereRifiutato;
begin
  Assert.AreEqual(Ord(TQ3PureVerdict.Authentic),
    Ord(TQ3PureVerifier.Verify(WithPaks([PureOf('pak1.pk3', FEED)]), Expectation(Paks))));
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure), Ord(TQ3PureVerifier.Verify(WithPaks([99999]), Expectation(Paks))));
end;

procedure TTestQ3PakChecksums.UnPakNominatoDueVolteDovrebbeEssereRifiutato;
begin
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure),
    Ord(TQ3PureVerifier.Verify(WithPaks([PureOf('pak1.pk3', FEED), PureOf('pak1.pk3', FEED)]), Expectation(Paks))));
end;

procedure TTestQ3PakChecksums.UnNumeroDiPakCodificatoSbagliatoDovrebbeEssereRifiutato;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := WithPaks([PureOf('pak1.pk3', FEED)]);
  LCommand[High(LCommand)] := AnsiString(IntToStr(StrToInt(string(LCommand[High(LCommand)])) + 1));
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure), Ord(TQ3PureVerifier.Verify(LCommand, Expectation(Paks))));
end;

procedure TTestQ3PakChecksums.UnCpTroppoCortoDovrebbeEssereRifiutato;
begin
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure),
    Ord(TQ3PureVerifier.Verify(Copy(GoodCommand, 0, 5), Expectation(Paks))));
end;

procedure TTestQ3PakChecksums.SenzaIFileDelGiocoIlServerDovrebbeRifiutareTutti;
var
  LExpected: TQ3PureExpectation;
begin
  LExpected := Expectation(Paks);
  LExpected.GameFilesFound := False;
  Assert.AreEqual(Ord(TQ3PureVerdict.Unpure), Ord(TQ3PureVerifier.Verify(GoodCommand, LExpected)));
end;

// the golden is what the real functions of Quake III say on the paks of OpenArena (pakcheck.exe)
procedure TTestQ3PakChecksums.IChecksumDiOpenArenaDovrebberoEssereQuelliDelC;
const
  GENERAL: array[0..2] of string = ('textures/sfx/beam.tga', 'sound/player/footsteps/step1.wav',
    'models/weapons2/rocketl/rocketl.md3');
var
  LFolder, LLine, LKind: string;
  LGolden: TStringList;
  LFiles: IGameFileSystem;
  LInspector: IGameFileSystemInspector;
  LPaks, LScenario: IQ3PakChecksums;
  LReferencing: IGameFileSystem;
  LParts: TArray<string>;
  LData: TBytes;
  LFeed, LFake, LChecked, LFirst: Integer;
  LName: string;
  LChecksum: Integer;
begin
  LFolder := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (LFolder = '') or not TDirectory.Exists(LFolder) then
    LFolder := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (LFolder = '') or not TFile.Exists(TPath.Combine(LFolder, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
  LFiles := Settings(LFolder);
  LFiles.Startup;
  Assert.IsTrue(Supports(LFiles, IGameFileSystemInspector, LInspector));
  LPaks := TQ3PakChecksums.Create(LInspector, 'baseoa', '.dm_71', FixedRandom());
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'pakchecks.golden.txt'));
  try
    LChecked := 0;
    for LLine in LGolden do
    begin
      LParts := LLine.Split([' ']);
      LKind := LParts[0];
      if LKind = 'loaded' then
      begin
        Assert.AreEqual(Copy(LLine, Length('loaded ') + 1, MaxInt).TrimRight, string(LPaks.LoadedChecksums).TrimRight);
        Inc(LChecked);
      end
      else if LKind = 'loadedpure' then
      begin
        LFeed := StrToInt(LParts[1]);
        LPaks.ChecksumFeed := LFeed;
        Assert.AreEqual(Copy(LLine, Length('loadedpure ' + LParts[1] + ' ') + 1, MaxInt).TrimRight,
          string(LPaks.LoadedPureChecksums).TrimRight, 'feed ' + LParts[1]);
        Inc(LChecked);
      end
      else if LKind = 'first' then
      begin
        // the pak of the search list that holds the file: its pure checksum is the one of the pak of the golden
        LName := LParts[1];
        Assert.IsTrue(LPaks.FileIsInPak(AnsiString(LName), LChecksum), LName);
        LFirst := LGolden.IndexOf('pure ' + IntToStr(LPaks.ChecksumFeed) + ' ' + LParts[2] + ' ' + IntToStr(LChecksum));
        Assert.IsTrue(LFirst >= 0, LName + ' in ' + LParts[2]);
        Inc(LChecked);
      end
      else if LKind = 'referencedpure' then
      begin
        LFeed := StrToInt(LParts[1]);
        LFake := StrToInt(LParts[3]);
        LScenario := TQ3PakChecksums.Create(LInspector, 'baseoa', '.dm_71', FixedRandom());
        LScenario.ChecksumFeed := LFeed;
        LReferencing := TQ3ReferencingFileSystem.Create(LFiles, LScenario);
        if LFake <> 0 then
          LScenario.NoteFileRead('textures/loose.tga', nil);
        Assert.IsTrue(LReferencing.ReadFile('vm/cgame.qvm', LData));
        Assert.IsTrue(LReferencing.ReadFile('vm/ui.qvm', LData));
        // a file that is in no pak (as the oracle skips it) references nothing
        for LName in GENERAL do
          LReferencing.ReadFile(LName, LData);
        Assert.AreEqual(Copy(LLine, Length('referencedpure ' + LParts[1] + ' fake ' + LParts[3] + ' ') + 1, MaxInt).TrimRight,
          string(LScenario.ReferencedPureChecksums).TrimRight, 'feed ' + LParts[1] + ' fake ' + LParts[3]);
        Inc(LChecked);
      end
      else if LKind = 'referenced' then
      begin
        LFeed := StrToInt(LParts[1]);
        LScenario := TQ3PakChecksums.Create(LInspector, 'baseoa', '.dm_71', FixedRandom());
        LScenario.ChecksumFeed := LFeed;
        LReferencing := TQ3ReferencingFileSystem.Create(LFiles, LScenario);
        Assert.IsTrue(LReferencing.ReadFile('vm/cgame.qvm', LData));
        Assert.IsTrue(LReferencing.ReadFile('vm/ui.qvm', LData));
        // a file that is in no pak (as the oracle skips it) references nothing
        for LName in GENERAL do
          LReferencing.ReadFile(LName, LData);
        Assert.AreEqual(Copy(LLine, Length('referenced ' + LParts[1] + ' fake ' + LParts[3] + ' ') + 1, MaxInt).TrimRight,
          string(LScenario.ReferencedChecksums).TrimRight);
        Inc(LChecked);
      end;
    end;
    Assert.IsTrue(LChecked >= 20, 'righe controllate: ' + IntToStr(LChecked));
  finally
    LGolden.Free;
  end;
end;

end.
