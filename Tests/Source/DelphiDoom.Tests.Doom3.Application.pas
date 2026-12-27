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
    class function LineOf(const AOutput, APrefix: string): string; static;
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
    [Test]
    procedure DovrebbeRifiutareSoundRecordSenzaFile;
    [Test]
    procedure DovrebbeRifiutareIlSalvataggioContandoLeClassiCheLoImpediscono;
    [Test]
    procedure DovrebbeProseguireDopoIlCaricamentoComeLaCorsaSenzaInterruzione;
    [Test]
    procedure DovrebbeUscireConErroreSeIlSalvataggioDaCaricareNonEsiste;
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
  end;

implementation

uses
  DelphiDoom.Clock.ManualClock, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.Doom3.Application,
  DelphiDoom.Tests.D3Sound.FakePcmOutput,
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

procedure TTestDoom3Application.DovrebbeRifiutareIlSalvataggioContandoLeClassiCheLoImpediscono;
const
  SFile = 'c:\save\a.sav';
var
  LStream: TStream;
begin
  // the map of the tests with a plat, which cannot be saved yet (the door and the empty weapon of the player can, T33;
  // the keys of the map win over the entityDef of func_door)
  FDisk.AddText(SGameFolder + 'maps\p.map', string(TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_door"'#10'"spawnclass" "idPlat"'#10'"name" "plat1"'#10'"origin" "0 200 64"'#10 +
    '"size" "32 32 8"'#10'}'#10));
  FDisk.AddText(SGameFolder + 'maps\p.script', string(TD3MapRig.DoorScript('P')));
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-frames', '10', '-savegame', '5', SFile, '+map', 'p']), Output);
  Assert.IsTrue(Output.Contains('savegame: frame 5, refused: idGameLocal::SaveGame: these classes cannot be saved: ' +
    'idPlat' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('savegame: cannot be saved: idPlat 1' + sLineBreak), Output);
  // the run goes on to the summary; nothing is written
  Assert.IsTrue(Output.Contains('frames: 10' + sLineBreak), Output);
  LStream := FDisk.OpenRead(SFile);
  try
    Assert.IsNull(LStream, 'the save file');
  finally
    LStream.Free;
  end;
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

end.
