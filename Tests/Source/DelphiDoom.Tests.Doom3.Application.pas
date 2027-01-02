{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the headless Doom 3 program - the whole engine over a  }
{  disk in memory                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.Application;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Write.Intf,
  DelphiDoom.Doom3.Types, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3Application = class
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    FOutput: TStringBuilder;
    function Run(const AArguments: TArray<string>): Integer; overload;
    function Run(const AArguments: TArray<string>; const ASoundDevice: TD3SoundDeviceFactory): Integer; overload;
    function Output: string;
    procedure AddSaveMap;
    procedure SetSaveVersion(const AFileName: string; const AVersion: Integer);
    class function LineOf(const AOutput, APrefix: string): string; static;
    class function DigestAfter(const AOutput, APrefix: string): string; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareLaMappaFareIFotogrammiEStampareIlRiepilogo;
    [Test]
    procedure DovrebbeUscireConErroreSeLaMappaNonEsiste;
    [Test]
    procedure DovrebbeUscireConErroreSenzaIDati;
    [Test]
    procedure DovrebbeChiedereLOpzioneHeadless;
    [Test]
    procedure DovrebbeRifiutareUnNumeroDiFotogrammiNonValido;
    [Test]
    procedure DovrebbeFermarsiSenzaErroreQuandoIlGiocoFinisce;
    [Test]
    procedure DovrebbeUscireConErroreSeLaMappaSuccessivaNonEsiste;
    [Test]
    procedure DovrebbeStampareICampioniEIlMixaggioDelSuono;
    [Test]
    procedure DovrebbeUscireConErroreConSoundSenzaSchedaAudioNelProgramma;
    [Test]
    procedure DovrebbeAndareAvantiSeLaSchedaAudioNonSiApre;
    /// <summary>
    ///   On a machine whose frames are slower than the 16 ms of a tic the card keeps playing: the blocks it needs are
    ///   mixed ahead of the tics (before, every block came after the queue had run dry: one hole a block)
    /// </summary>
    [Test]
    procedure SuUnaMacchinaLentaLaSchedaNonDovrebbeRestareSenzaSuono;
    [Test]
    procedure DovrebbeRifiutareSoundRecordSenzaFile;
    /// <summary>
    ///   A save that cannot be made is told and the run goes on. Every class of the game can be saved (#299): the disk
    ///   refuses it (the count of the classes that prevent a save is in the tests of TD3GameSaveGame)
    /// </summary>
    [Test]
    procedure DovrebbeDireCheIlSalvataggioEStatoRifiutatoEProseguire;
    [Test]
    procedure DovrebbeProseguireDopoIlCaricamentoComeLaCorsaSenzaInterruzione;
    [Test]
    procedure DovrebbeUscireConErroreSeIlSalvataggioDaCaricareNonEsiste;
    /// <summary>-loadgame of a file of another version, or without one, ends the run with 1 and says why</summary>
    [Test]
    procedure UnSalvataggioDiUnAltraVersioneDovrebbeFermareLoadgame;
    /// <summary>
    ///   loadGame of the console with a save of another version: the message, then its map from the beginning; the
    ///   game goes on, a new save is written and can be loaded
    /// </summary>
    [Test]
    procedure DallaConsoleUnSalvataggioDiUnAltraVersioneDovrebbeRicominciareLaMappa;
    [Test]
    [TestCase('SenzaFotogramma', '-savegame,,')]
    [TestCase('FotogrammaNonValido', '-savegame,zero,c:\save\a.sav')]
    [TestCase('FotogrammaZero', '-savegame,0,c:\save\a.sav')]
    [TestCase('SenzaFile', '-savegame,5,')]
    [TestCase('CaricareSenzaFile', '-loadgame,,')]
    procedure DovrebbeRifiutareLeOpzioniDelSalvataggioIncomplete(const AFirst, ASecond, AThird: string);
    [Test]
    procedure DovrebbeStampareLImprontaDelloStatoDelGioco;
    [Test]
    [TestCase('ConEventsPrima', '-events,c:\input\a.events,')]
    [TestCase('ConSalvataggio', '-savegame,5,c:\save\a.sav')]
    [TestCase('ConCaricamento', '-loadgame,c:\save\a.sav,')]
    procedure DovrebbeRifiutareGuiEventsConUnaSecondaSorgente(const AOption, ASecond, AThird: string);
    /// <summary>
    ///   With -events died does not end the run: the frames go on with the restart menu up, the click of the events
    ///   restarts the map and the run ends in game with the summary
    /// </summary>
    [Test]
    procedure ConEventsDovrebbeRicominciareDalMenuDiRiavvioDopoLaMorte;
    /// <summary>With -events and nobody clicking, died ends the run as before, after every frame of the program</summary>
    [Test]
    procedure ConEventsSenzaClicDovrebbeFinireConIlMenuDiRiavvio;
    /// <summary>With -events a save asked at a frame without a map is refused and the run ends with 1</summary>
    [Test]
    procedure ConEventsDovrebbeRifiutareIlSalvataggioSenzaMappa;
    /// <summary>
    ///   With -events the main menu saves in game (the header, the description) and, in another run, loads the save
    ///   from the menu at the start: the map comes from the header and the state is the one of the save. A save of
    ///   another version is refused and the map starts from the beginning
    /// </summary>
    [Test]
    procedure ConEventsDovrebbeSalvareECaricareDalMenuPrincipale;
    /// <summary>
    ///   With -events and com_allowConsole the console key opens the console in game, the characters typed make a
    ///   line and ENTER runs it (the echo and the line printed); the key closes it again
    /// </summary>
    [Test]
    procedure ConEventsLaConsoleDovrebbeEseguireUnaRigaScritta;
    /// <summary>Without com_allowConsole (ID_CONSOLE_LOCK) the console key does not open the console</summary>
    [Test]
    procedure SenzaAllowConsoleLaConsoleNonDovrebbeAprirsi;
    /// <summary>
    ///   GuiFrameEvents inhibits the usercmd while the console is open: a key of the movement held with the console
    ///   open leaves the game as without it, the same key with the console closed moves the player
    /// </summary>
    [Test]
    procedure ConLaConsoleApertaIlGiocatoreNonDovrebbeMuoversi;
  end;

implementation

uses
  DelphiDoom.Doom3.SaveGameHeader, DelphiDoom.Clock.ManualClock, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.Doom3.Application,
  DelphiDoom.Tests.D3Sound.FakePcmOutput, DelphiDoom.Tests.D3Sound.SlowMachine,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.Doom3.SyntheticGame;

const
  SBase = 'c:\doom3';
  SGameFolder = 'c:\doom3\base\';

procedure TTestDoom3Application.Setup;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
  FDisk.AddText(SGameFolder + 'script\doom_defs.script', string(TD3SyntheticData.DOOM_DEFS));
  FDisk.AddText(SGameFolder + 'script\doom_main.script', string(TD3SyntheticData.DOOM_MAIN));
  FDisk.AddText(SGameFolder + 'def\maps.def', string(TD3SyntheticData.DECLS));
  FDisk.AddText(SGameFolder + 'materials\test.mtr', string(TD3SyntheticData.MATERIALS));
  FDisk.AddText(SGameFolder + 'maps\a.map', string(TD3MapRig.MapText(True)));
  FDisk.AddText(SGameFolder + 'maps\a.script', string(TD3MapRig.DoorScript('A')));
  FOutput := TStringBuilder.Create;
end;

procedure TTestDoom3Application.TearDown;
begin
  FreeAndNil(FOutput);
  FDiskRef := nil;
end;

function TTestDoom3Application.Run(const AArguments: TArray<string>): Integer;
begin
  Result := Run(AArguments, nil);
end;

function TTestDoom3Application.Run(const AArguments: TArray<string>; const ASoundDevice: TD3SoundDeviceFactory): Integer;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
begin
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := FDiskRef;
  LEnvironment.DiskWriter := FDisk;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := SBase;
  LEnvironment.SavePath := 'c:\save';
  LEnvironment.SoundDevice := ASoundDevice;
  Result := TD3HeadlessApplication.Run(AArguments, LEnvironment);
end;

function TTestDoom3Application.Output: string;
begin
  Result := FOutput.ToString;
end;

procedure TTestDoom3Application.DovrebbeCaricareLaMappaFareIFotogrammiEStampareIlRiepilogo;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '200', '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('default function ran'), Output);
  Assert.IsTrue(Output.Contains('door A open'), Output);
  Assert.IsTrue(Output.Contains('map: maps/a' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('frames: 200' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('entities: '), Output);
end;

procedure TTestDoom3Application.DovrebbeUscireConErroreSeLaMappaNonEsiste;
begin
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '5', '+map', 'none']), Output);
  Assert.IsTrue(Output.Contains('Can''t find map maps/none.map'), Output);
end;

procedure TTestDoom3Application.DovrebbeUscireConErroreSenzaIDati;
begin
  // the base folder of the command line wins over the default: nothing is there
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '+set', 'fs_basepath', 'c:\empty', '+map', 'a']), Output);
end;

procedure TTestDoom3Application.DovrebbeChiedereLOpzioneHeadless;
begin
  Assert.AreEqual(D3_EXIT_USAGE, Run(['+map', 'a']));
  Assert.IsTrue(Output.Contains('usage:'), Output);
end;

procedure TTestDoom3Application.DovrebbeRifiutareUnNumeroDiFotogrammiNonValido;
begin
  Assert.AreEqual(D3_EXIT_USAGE, Run(['-headless', '-frames', 'many', '+map', 'a']));
end;

procedure TTestDoom3Application.DovrebbeFermarsiSenzaErroreQuandoIlGiocoFinisce;
begin
  FDisk.AddText(SGameFolder + 'maps\e.map', string(TD3MapRig.MapText(True) +
    '{'#10'"classname" "target_endlevel"'#10'"name" "ender"'#10'"endOfGame" "1"'#10'}'#10));
  FDisk.AddText(SGameFolder + 'maps\e.script',
    'scriptEvent void activate( entity activator );'#10'void main() { $ender.activate( $ender ); }'#10);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '20', '+map', 'e']), Output);
  Assert.IsTrue(Output.Contains('session command: disconnect' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('the game ended the session after '), Output);
end;

procedure TTestDoom3Application.DovrebbeUscireConErroreSeLaMappaSuccessivaNonEsiste;
begin
  FDisk.AddText(SGameFolder + 'maps\n.map', string(TD3MapRig.MapText(True) +
    '{'#10'"classname" "target_endlevel"'#10'"name" "ender"'#10'"nextMap" "missing"'#10'}'#10));
  FDisk.AddText(SGameFolder + 'maps\n.script',
    'scriptEvent void activate( entity activator );'#10'void main() { $ender.activate( $ender ); }'#10);
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '20', '+map', 'n']), Output);
  Assert.IsTrue(Output.Contains('Couldn''t load maps/missing'), Output);
end;

procedure TTestDoom3Application.DovrebbeStampareICampioniEIlMixaggioDelSuono;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '20', '+map', 'a']), Output);
  // the last lines: the cache of the samples and the digest of the blocks (20 frames are 320 ms: 4 blocks)
  Assert.IsTrue(Output.Contains('sound samples: '), Output);
  Assert.IsTrue(Output.Contains('sound mix: 4 blocks, 32768 values, digest '), Output);
  Assert.IsFalse(Output.Contains('sound device: '), Output);
end;

procedure TTestDoom3Application.DovrebbeUscireConErroreConSoundSenzaSchedaAudioNelProgramma;
begin
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-sound', '-frames', '5', '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('no sound card'), Output);
end;

procedure TTestDoom3Application.DovrebbeAndareAvantiSeLaSchedaAudioNonSiApre;
begin
  // a machine without a sound card: a warning, the blocks are dropped, the run goes on
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-sound', '-frames', '20', '+map', 'a'],
    function: IGameHostPcmOutput
    begin
      Result := TFakePcmOutput.Create(False);
    end), Output);
  Assert.IsTrue(Output.Contains('the sound card could not be opened'), Output);
  Assert.IsTrue(Output.Contains('sound device: not open, 0 blocks queued, 4 dropped, 0 underruns'), Output);
end;

procedure TTestDoom3Application.SuUnaMacchinaLentaLaSchedaNonDovrebbeRestareSenzaSuono;
const
  // every reading of the time costs 12 ms: a frame reads it at least twice (the tic), so it is longer than 16 ms
  STEP_MILLISECONDS = 12;
  FRAMES = 200;
var
  LCard: TFakePcmOutput;
  LCardRef: IGameHostPcmOutput;
  LClock: TD3SlowMachineClock;
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
  LDeviceLine: string;
  LUnderruns: Integer;
begin
  LCard := TFakePcmOutput.Create(True);
  LCardRef := LCard;
  LClock := TD3SlowMachineClock.Create(STEP_MILLISECONDS, LCard);
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := LClock;
  LEnvironment.Disk := FDiskRef;
  LEnvironment.DiskWriter := FDisk;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
      // the card has no thread: after the summary it goes, so that the shutdown does not wait for its queue
      if AText.StartsWith('sound device: ') then
        LCard.Close;
    end;
  LEnvironment.BasePath := SBase;
  LEnvironment.SavePath := 'c:\save';
  LEnvironment.SoundDevice :=
    function: IGameHostPcmOutput
    begin
      Result := LCardRef;
    end;
  Assert.AreEqual(D3_EXIT_OK, TD3HeadlessApplication.Run(['-headless', '-sound', '-frames', IntToStr(FRAMES), '+map',
    'a'], LEnvironment), Output);
  // the machine was slower than the game: 200 frames of 16 ms took more than 3,2 s
  Assert.IsTrue(LClock.Milliseconds > Int64(FRAMES) * 16 * 3 div 2, IntToStr(LClock.Milliseconds));
  LDeviceLine := LineOf(Output, 'sound device: ');
  Assert.IsTrue(LDeviceLine.StartsWith('sound device: open, '), LDeviceLine);
  Assert.IsTrue(LDeviceLine.Contains(' 0 dropped, '), LDeviceLine);
  LUnderruns := StrToInt(LDeviceLine.Substring(LDeviceLine.LastIndexOf(', ') + 2).Replace(' underruns', ''));
  // at most the hole of the loading of the map, longer than the lead of the card
  Assert.IsTrue(LUnderruns <= 1, LDeviceLine);
end;

procedure TTestDoom3Application.DovrebbeDireCheIlSalvataggioEStatoRifiutatoEProseguire;
const
  SFile = 'c:\save\a.sav';
var
  LStream: TStream;
begin
  // the map of the tests with a plat (the keys of the map win over the entityDef of func_door)
  FDisk.AddText(SGameFolder + 'maps\p.map', string(TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_door"'#10'"spawnclass" "idPlat"'#10'"name" "plat1"'#10'"origin" "0 200 64"'#10 +
    '"size" "32 32 8"'#10'}'#10));
  FDisk.AddText(SGameFolder + 'maps\p.script', string(TD3MapRig.DoorScript('P')));
  FDisk.Refuse := True;
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '10', '-savegame', '5', SFile, '+map', 'p']), Output);
  Assert.IsTrue(Output.Contains('savegame: frame 5, refused: the save file ''' + SFile + ''' cannot be written' +
    sLineBreak), Output);
  Assert.IsFalse(Output.Contains('savegame: cannot be saved: '), 'no class prevents the save: ' + Output);
  // the run goes on to the summary; nothing is written
  Assert.IsTrue(Output.Contains('frames: 10' + sLineBreak), Output);
  LStream := FDisk.OpenRead(SFile);
  try
    Assert.IsNull(LStream, 'the save file');
  finally
    LStream.Free;
  end;
  // the same map with a disk that can be written
  FDisk.Refuse := False;
  FOutput.Clear;
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '10', '-savegame', '5', SFile, '+map', 'p']), Output);
  Assert.IsTrue(Output.Contains('savegame: frame 5, '), Output);
end;

procedure TTestDoom3Application.AddSaveMap;
const
  // the floor of TD3MapRig with a rotating mover, the point where the player starts and no door
  SMap = 'Version 2'#10 +
    '{'#10'"classname" "worldspawn"'#10'{'#10'brushDef3'#10'{'#10 +
    '( 1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( -1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 -1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 1 0 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 -1 -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '}'#10'}'#10'}'#10 +
    '{'#10'"classname" "func_rotating"'#10'"name" "rot1"'#10'"origin" "-200 0 64"'#10'"size" "16 16 16"'#10 +
    '"start_on" "1"'#10'"speed" "45"'#10'}'#10 +
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "30"'#10'}'#10;
  SScript = 'void main() { sys.println( "save map" ); }'#10;
  SDecls = 'entityDef func_rotating { "spawnclass" "idRotater" }'#10;
begin
  FDisk.AddText(SGameFolder + 'def\save.def', SDecls);
  FDisk.AddText(SGameFolder + 'maps\s.map', SMap);
  FDisk.AddText(SGameFolder + 'maps\s.script', SScript);
end;

class function TTestDoom3Application.LineOf(const AOutput, APrefix: string): string;
var
  LLine: string;
begin
  Result := '';
  for LLine in AOutput.Split([sLineBreak]) do
    if LLine.StartsWith(APrefix) then
      Exit(LLine);
end;

procedure TTestDoom3Application.DovrebbeProseguireDopoIlCaricamentoComeLaCorsaSenzaInterruzione;
const
  SFile = 'c:\save\s.sav';
var
  LSaved: string;
  LLoaded: string;
begin
  AddSaveMap;
  // the run with no interruption, saved at frame 20; the player walks forward all the time (the same usercmd in the two
  // runs: testUsercmd is not in the save)
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '40', '-savegame', '20', SFile, '-gamedigest', '+map', 's',
    '+testUsercmd', 'forward', '127']), Output);
  LSaved := Output;
  FOutput.Clear;
  // the save loaded into the map, 20 frames
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '20', '-loadgame', SFile, '-gamedigest', '+map', 's',
    '+testUsercmd', 'forward', '127']), Output);
  LLoaded := Output;
  Assert.IsTrue(LSaved.Contains('savegame: frame 20, '), LSaved);
  Assert.IsTrue(LLoaded.Contains('loadgame: c:\save\s.sav, game time 320 ms, game frame 20'), LLoaded);
  // the restore gives back what was saved, and the frames after it are the frames of the run with no interruption
  Assert.AreEqual(LineOf(LSaved, 'saved game digest: ').Substring(Length('saved ')),
    LineOf(LLoaded, 'restored game digest: ').Substring(Length('restored ')), 'the state at the save');
  Assert.AreNotEqual('', LineOf(LSaved, 'game digest: time 640, frame 40'), LSaved);
  Assert.AreEqual(LineOf(LSaved, 'game digest: '), LineOf(LLoaded, 'game digest: '), 'the state at the end');
  Assert.AreEqual(LineOf(LSaved, 'player physics: '), LineOf(LLoaded, 'player physics: '), 'the player');
end;

procedure TTestDoom3Application.DovrebbeUscireConErroreSeIlSalvataggioDaCaricareNonEsiste;
begin
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '5', '-loadgame', 'c:\save\none.sav', '+map', 'a']),
    Output);
  Assert.IsTrue(Output.Contains('the save file ''c:\save\none.sav'' was not found'), Output);
  Assert.IsFalse(Output.Contains('frames: 5' + sLineBreak), Output);
end;

procedure TTestDoom3Application.SetSaveVersion(const AFileName: string; const AVersion: Integer);
const
  // the length of GAME_NAME and its six characters come first
  VERSION_OFFSET = 10;
var
  LStream: TStream;
  LBytes: TBytes;
begin
  LStream := FDisk.OpenRead(AFileName);
  Assert.IsNotNull(LStream, AFileName);
  try
    SetLength(LBytes, LStream.Size);
    LStream.ReadBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
  Move(AVersion, LBytes[VERSION_OFFSET], SizeOf(AVersion));
  LStream := FDisk.OpenWrite(AFileName, False);
  try
    LStream.WriteBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
end;

procedure TTestDoom3Application.UnSalvataggioDiUnAltraVersioneDovrebbeFermareLoadgame;
const
  SFile = 'c:\save\s.sav';
begin
  AddSaveMap;
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '10', '-savegame', '5', SFile, '+map', 's']), Output);
  SetSaveVersion(SFile, 17);
  FOutput.Clear;
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '5', '-loadgame', SFile, '+map', 's']), Output);
  Assert.IsTrue(Output.Contains(Format('the save has version 17, this game reads only version %d',
    [TD3SaveGameHeader.SAVEGAME_VERSION])), Output);
  // a file of before the version: the body of the game at once
  FDisk.AddText(SFile, StringOfChar(#1, 200));
  FOutput.Clear;
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '5', '-loadgame', SFile, '+map', 's']), Output);
  Assert.IsTrue(Output.Contains('is not a save of this game'), Output);
end;

procedure TTestDoom3Application.DallaConsoleUnSalvataggioDiUnAltraVersioneDovrebbeRicominciareLaMappa;
const
  SFirst = 'c:\save\base\savegames\first.save';
begin
  AddSaveMap;
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '40', '-gamedigest', '+map', 's', '+wait', '20',
    '+saveGame', 'first']), Output);
  Assert.IsTrue(Output.Contains('Saved first'), Output);
  SetSaveVersion(SFirst, 17);
  FOutput.Clear;
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '40', '-gamedigest', '+map', 's', '+wait', '5',
    '+loadGame', 'first', '+wait', '5', '+saveGame', 'second']), Output);
  Assert.IsTrue(Output.Contains('the save has version 17'), Output);
  Assert.IsFalse(Output.Contains('session load'), 'nothing is restored: ' + Output);
  Assert.IsTrue(Output.Contains('map: maps/s' + sLineBreak), 'the map of the save runs: ' + Output);
  Assert.IsTrue(Output.Contains('Saved second'), 'the console goes on: ' + Output);
  FOutput.Clear;
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '20', '-gamedigest', '+map', 's', '+wait', '5',
    '+loadGame', 'second']), Output);
  Assert.IsTrue(Output.Contains('session load ' + QuotedStr('second')), 'the new save is good: ' + Output);
  Assert.IsFalse(Output.Contains('mismatch'), Output);
end;

procedure TTestDoom3Application.DovrebbeRifiutareLeOpzioniDelSalvataggioIncomplete(const AFirst, ASecond,
  AThird: string);
var
  LArguments: TArray<string>;
begin
  LArguments := ['-headless', AFirst];
  if ASecond <> '' then
    LArguments := LArguments + [ASecond];
  if AThird <> '' then
    LArguments := LArguments + [AThird];
  Assert.AreEqual(D3_EXIT_USAGE, Run(LArguments + ['+map', 'a']), Output);
end;

procedure TTestDoom3Application.DovrebbeStampareLImprontaDelloStatoDelGioco;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '12', '-gamedigest', '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('game digest: time 192, frame 12, seed '), Output);
end;

procedure TTestDoom3Application.DovrebbeRifiutareSoundRecordSenzaFile;
begin
  Assert.AreEqual(D3_EXIT_USAGE, Run(['-headless', '-soundrecord']));
  Assert.IsTrue(Output.Contains('usage:'), Output);
end;

procedure TTestDoom3Application.DovrebbeRifiutareGuiEventsConUnaSecondaSorgente(const AOption, ASecond,
  AThird: string);
var
  LArguments: TArray<string>;
begin
  // the union of the input (-events), the menus (-guievents) and the saves: one source of events, and the menus
  // start the game when they like (no frame to save at, no map to restore into)
  LArguments := ['-headless', '-guievents', '1 press ESCAPE', AOption, ASecond];
  if AThird <> '' then
    LArguments := LArguments + [AThird];
  Assert.AreEqual(D3_EXIT_USAGE, Run(LArguments + ['+set', 'fs_basepath', SBase]), Output);
  Assert.IsTrue(Output.Contains('usage:'), Output);
end;

procedure TTestDoom3Application.ConEventsDovrebbeRicominciareDalMenuDiRiavvioDopoLaMorte;
begin
  TTestDoom3SyntheticGame.AddGame(FDisk);
  TTestDoom3SyntheticGame.AddClick(FDisk, 40);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '80',
    '+map', 'a', '+wait', '20', '+script', TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('session command: died' + sLineBreak), Output);
  Assert.IsFalse(Output.Contains('the game ended the session'), Output);
  Assert.IsTrue(Output.Contains('map: maps/a' + sLineBreak), 'the summary of the map restarted: ' + Output);
  Assert.IsTrue(Output.Contains('session maps: 80 frames of the program, '), Output);
  Assert.IsTrue(Output.Contains('; 2 maps loaded, 1 restarts, '), Output);
  Assert.IsFalse(Output.Contains('frames: 80' + sLineBreak), 'no game frame with the restart menu up: ' + Output);
end;

procedure TTestDoom3Application.ConEventsSenzaClicDovrebbeFinireConIlMenuDiRiavvio;
begin
  TTestDoom3SyntheticGame.AddGame(FDisk);
  TTestDoom3SyntheticGame.AddClick(FDisk, 500);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '60',
    '+map', 'a', '+wait', '20', '+script', TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('session command: died' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('the game ended the session after '), Output);
  Assert.IsTrue(Output.Contains('session maps: 60 frames of the program, '), Output);
  Assert.IsTrue(Output.Contains('; 1 maps loaded, 0 restarts, '), Output);
end;

procedure TTestDoom3Application.ConEventsDovrebbeRifiutareIlSalvataggioSenzaMappa;
begin
  TTestDoom3SyntheticGame.AddGame(FDisk);
  TTestDoom3SyntheticGame.AddClick(FDisk, 40);
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '60',
    '-savegame', '30', 'c:\save\a.sav', '+map', 'a', '+wait', '20', '+script', TTestDoom3SyntheticGame.DIE_SCRIPT]),
    Output);
  Assert.IsTrue(Output.Contains('savegame: frame 30, refused: no map is running'), Output);
  Assert.IsTrue(Output.Contains('map: maps/a' + sLineBreak), 'the run goes on: ' + Output);
end;

procedure TTestDoom3Application.ConEventsDovrebbeSalvareECaricareDalMenuPrincipale;
const
  // a button saves as 'slot one' and closes the menu, the other loads the first save of the list; the button the
  // cursor clicks is on the upper part of the screen
  SUpper = '0, 0, 640, 200';
  SLower = '0, 280, 640, 200';
  SMainMenu = 'windowDef Desktop {'#10 +
    '  rect 0, 0, 640, 480'#10 +
    '  backcolor 0, 0, 0, 1'#10 +
    '  menugui 1'#10 +
    '  windowDef SaveButton {'#10 +
    '    rect %s'#10 +
    '    backcolor 0, 0, 1, 1'#10 +
    '    onAction {'#10 +
    '      set "gui::saveGameName" "slot one" ;'#10 +
    '      set "cmd" "saveGame ; close" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '  windowDef LoadButton {'#10 +
    '    rect %s'#10 +
    '    backcolor 0, 1, 0, 1'#10 +
    '    onAction {'#10 +
    '      set "gui::loadgame_sel_0" "0" ;'#10 +
    '      set "cmd" "loadGame" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '}'#10;
  SSaveEvents = '20 key ESCAPE down'#10'21 key ESCAPE up'#10'24 mouse 0 -1000'#10'25 mouse 0 100'#10 +
    '30 button 1 down'#10'31 button 1 up'#10;
  // the same moves of the mouse as the first run: usercmd_t.mx and my are the sum of every move (continuousMouseX
  // and Y, which no map change clears), and the player reads them
  SLoadEvents = '4 mouse 0 -1000'#10'5 mouse 0 100'#10'10 button 1 down'#10'11 button 1 up'#10;
  SEventsFile = 'c:\input\menu.events';
  SSaveFile = 'c:\save\base\savegames\slot_one.save';
  SAutosave = 'c:\save\base\savegames\AutoSave__s.save';
var
  LSaved: string;
  LLoaded: string;
  LSaveLine: string;
  LLoadLine: string;
  LStream: TStream;
  LText: AnsiString;
begin
  AddSaveMap;
  FDisk.AddText(SGameFolder + 'guis\mainmenu.gui', Format(SMainMenu, [SUpper, SLower]));
  FDisk.AddText(SEventsFile, SSaveEvents);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', SEventsFile, '-frames', '60', '-gamedigest', '+map', 's']),
    Output);
  LSaved := Output;
  // the lines of the scripts end with #10 only: the line of the save is looked for in the whole text
  LSaveLine := DigestAfter(LSaved, 'session save ''slot one'': ');
  Assert.AreNotEqual('', LSaveLine, LSaved);
  Assert.IsTrue(LSaved.Contains('map: maps/s' + sLineBreak), 'the menu closed and the game went on: ' + LSaved);
  // the description of the save: the name, the map (no mapDef), no screenshot
  LStream := FDisk.OpenRead('c:\save\base\savegames\slot_one.txt');
  Assert.IsNotNull(LStream, 'the description');
  try
    SetLength(LText, LStream.Size);
    LStream.ReadBuffer(LText[1], Length(LText));
  finally
    LStream.Free;
  end;
  Assert.AreEqual('"slot one"'#10'"s"'#10'""'#10, string(LText));
  LStream := FDisk.OpenRead(SSaveFile);
  Assert.IsNotNull(LStream, 'the save');
  LStream.Free;
  // -headless has no renderer: no .tga, as CaptureRenderToFile without OpenGL
  Assert.IsNull(FDisk.OpenRead('c:\save\base\savegames\slot_one.tga'), 'no screenshot without a renderer');
  // only the save of the menu in the list of the second run
  Assert.IsTrue(FDisk.RemoveFile(SAutosave), 'the autosave of the start of the map');
  FOutput.Clear;
  FDisk.AddText(SGameFolder + 'guis\mainmenu.gui', Format(SMainMenu, [SLower, SUpper]));
  FDisk.AddText(SEventsFile, SLoadEvents);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', SEventsFile, '-frames', '40', '-gamedigest', '+set',
    'fs_basepath', SBase]), Output);
  LLoaded := Output;
  LLoadLine := DigestAfter(LLoaded, 'session load ''slot_one'': ');
  Assert.AreNotEqual('', LLoadLine, LLoaded);
  Assert.IsTrue(LLoaded.Contains('map: maps/s' + sLineBreak), 'the map of the header: ' + LLoaded);
  Assert.AreEqual(LSaveLine, LLoadLine, 'the state at the save');
  // the frames of the game after the load are those after the save in the first run (50 - 19)
  Assert.IsTrue(LLoaded.Contains('frames: 31' + sLineBreak), LLoaded);
  Assert.AreEqual(LineOf(LSaved, 'game digest: '), LineOf(LLoaded, 'game digest: '), 'the state at the end');
  // the same clicks on a save of another version
  SetSaveVersion(SSaveFile, 17);
  FDisk.RemoveFile(SAutosave);
  FOutput.Clear;
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', SEventsFile, '-frames', '40', '-gamedigest', '+set',
    'fs_basepath', SBase]), Output);
  Assert.IsTrue(Output.Contains('the save has version 17'), Output);
  Assert.IsFalse(Output.Contains('session load'), 'nothing is restored: ' + Output);
  Assert.IsTrue(Output.Contains('map: maps/s' + sLineBreak), 'the menu closed, the map runs: ' + Output);
end;

// the console key, the characters of "echo consoleworks", ENTER and the console key again, from frame 10
function ConsoleEvents: string;
const
  SLine: AnsiString = 'echo consoleworks';
var
  LIndex: Integer;
  LFrame: Integer;
begin
  Result := '10 key 0x60 down'#10'11 key 0x60 up'#10;
  LFrame := 12;
  for LIndex := 1 to Length(SLine) do
  begin
    Result := Result + Format('%d char %d'#10, [LFrame, Ord(SLine[LIndex])]);
    Inc(LFrame);
  end;
  Result := Result + Format('%d key ENTER down'#10'%d key ENTER up'#10, [LFrame, LFrame + 1]);
  Result := Result + Format('%d key 0x60 down'#10'%d key 0x60 up'#10, [LFrame + 4, LFrame + 5]);
end;

function CountOf(const AText, APart: string): Integer;
var
  LPosition: Integer;
begin
  Result := 0;
  LPosition := Pos(APart, AText);
  while LPosition > 0 do
  begin
    Inc(Result);
    LPosition := Pos(APart, AText, LPosition + Length(APart));
  end;
end;

procedure TTestDoom3Application.ConEventsLaConsoleDovrebbeEseguireUnaRigaScritta;
begin
  TTestDoom3SyntheticGame.AddGame(FDisk);
  FDisk.AddText(TTestDoom3SyntheticGame.EVENTS_FILE, ConsoleEvents);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '60',
    '+set', 'com_allowConsole', '1', '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains(']echo consoleworks'), 'the line printed by the console: ' + Output);
  Assert.AreEqual(2, CountOf(Output, 'consoleworks'), 'the line and its echo: ' + Output);
end;

procedure TTestDoom3Application.SenzaAllowConsoleLaConsoleNonDovrebbeAprirsi;
begin
  TTestDoom3SyntheticGame.AddGame(FDisk);
  FDisk.AddText(TTestDoom3SyntheticGame.EVENTS_FILE, ConsoleEvents);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '60',
    '+map', 'a']), Output);
  Assert.AreEqual(0, CountOf(Output, 'consoleworks'), Output);
end;

procedure TTestDoom3Application.ConLaConsoleApertaIlGiocatoreNonDovrebbeMuoversi;
const
  SConsoleOpen = '10 key 0x60 down'#10'11 key 0x60 up'#10;
  SConsoleClose = '45 key 0x60 down'#10'46 key 0x60 up'#10;
  SWalk = '12 key w down'#10'40 key w up'#10;

  function DigestOf(const AEvents: string): string;
  begin
    FOutput.Clear;
    FDisk.AddText(TTestDoom3SyntheticGame.EVENTS_FILE, AEvents);
    Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '60',
      '-gamedigest', '+set', 'com_allowConsole', '1', '+bind', 'w', '_forward', '+map', 'a']), Output);
    Result := LineOf(Output, 'game digest: ');
    Assert.AreNotEqual('', Result, Output);
  end;

var
  LOpenWalk: string;
  LOpenStill: string;
  LClosedWalk: string;
begin
  TTestDoom3SyntheticGame.AddGame(FDisk);
  LOpenWalk := DigestOf(SConsoleOpen + SWalk + SConsoleClose);
  LOpenStill := DigestOf(SConsoleOpen + SConsoleClose);
  LClosedWalk := DigestOf(SWalk);
  Assert.AreEqual(LOpenStill, LOpenWalk, 'the key held with the console open does not move the player');
  Assert.AreNotEqual(LOpenStill, LClosedWalk, 'the same key with the console closed moves the player');
end;

class function TTestDoom3Application.DigestAfter(const AOutput, APrefix: string): string;
var
  LStart: Integer;
  LEnd: Integer;
begin
  Result := '';
  LStart := AOutput.IndexOf(APrefix);
  if LStart < 0 then
    Exit;
  Inc(LStart, Length(APrefix));
  LEnd := AOutput.IndexOfAny([#10, #13], LStart);
  if LEnd < 0 then
    LEnd := Length(AOutput);
  Result := AOutput.Substring(LStart, LEnd - LStart);
end;

end.
