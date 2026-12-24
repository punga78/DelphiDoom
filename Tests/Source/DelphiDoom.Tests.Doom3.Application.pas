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
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Write.Intf,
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
  end;

implementation

uses
  DelphiDoom.Clock.ManualClock, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.Doom3.Application,
  DelphiDoom.Tests.D3Sound.FakePcmOutput,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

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

procedure TTestDoom3Application.DovrebbeRifiutareSoundRecordSenzaFile;
begin
  Assert.AreEqual(D3_EXIT_USAGE, Run(['-headless', '-soundrecord']));
  Assert.IsTrue(Output.Contains('usage:'), Output);
end;
end.
