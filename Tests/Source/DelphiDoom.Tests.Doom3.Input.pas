{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the headless Doom 3 program - recorded input events    }
{  through the bindings to the player, over a disk in memory                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.Input;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3Input = class
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    FOutput: TStringBuilder;
    function Run(const AArguments: TArray<string>): Integer;
    function Output: string;
    function PlayerPhysicsLine: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereGliEventiEContareITastiAssociati;
    [Test]
    procedure DovrebbeEseguireIlComandoDelTastoPremutoInGioco;
    [Test]
    procedure DovrebbeMuovereIlGiocatoreColTastoAvanti;
    [Test]
    procedure DovrebbeNonStampareLaRigaDellInputSenzaEventi;
    [Test]
    procedure DovrebbeUscireConErroreSeIlFileDegliEventiManca;
    [Test]
    procedure DovrebbeUscireConErroreSeIlFileDegliEventiESbagliato;
    [Test]
    procedure DovrebbeChiedereIlNomeDelFileDegliEventi;
  end;

implementation

uses
  DelphiDoom.Clock.ManualClock, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Application,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SBase = 'c:\doom3';
  SGameFolder = 'c:\doom3\base\';
  SEventsFile = 'c:\input\walk.events';
  SBindings = 'unbindall'#10'bind w "_forward"'#10'bind x "echo the key x ran its binding"'#10;

procedure TTestDoom3Input.Setup;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
  FDisk.AddText(SGameFolder + 'script\doom_defs.script', string(TD3SyntheticData.DOOM_DEFS));
  FDisk.AddText(SGameFolder + 'script\doom_main.script', string(TD3SyntheticData.DOOM_MAIN));
  FDisk.AddText(SGameFolder + 'def\maps.def', string(TD3SyntheticData.DECLS));
  FDisk.AddText(SGameFolder + 'materials\test.mtr', string(TD3SyntheticData.MATERIALS));
  FDisk.AddText(SGameFolder + 'maps\a.map', string(TD3MapRig.MapText(True)));
  FDisk.AddText(SGameFolder + 'maps\a.script', string(TD3MapRig.DoorScript('A')));
  // exec default.cfg of idCommonLocal::Init
  FDisk.AddText(SGameFolder + 'default.cfg', SBindings);
  FOutput := TStringBuilder.Create;
end;

procedure TTestDoom3Input.TearDown;
begin
  FreeAndNil(FOutput);
  FDiskRef := nil;
end;

function TTestDoom3Input.Run(const AArguments: TArray<string>): Integer;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
begin
  LOutput := FOutput;
  LOutput.Clear;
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
  Result := TD3HeadlessApplication.Run(AArguments, LEnvironment);
end;

function TTestDoom3Input.Output: string;
begin
  Result := FOutput.ToString;
end;

function TTestDoom3Input.PlayerPhysicsLine: string;
var
  LStart: Integer;
  LEnd: Integer;
begin
  Result := '';
  LStart := Output.IndexOf('player physics:');
  if LStart < 0 then
    Exit;
  LEnd := Output.IndexOf(sLineBreak, LStart);
  Result := Output.Substring(LStart, LEnd - LStart);
end;

procedure TTestDoom3Input.DovrebbeLeggereGliEventiEContareITastiAssociati;
begin
  FDisk.AddText(SEventsFile, '# two events'#10'5 key w down'#10'9 key w up'#10);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '20', '-events', SEventsFile, '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('input: 2 events of 2 read from ' + SEventsFile + ', 2 keys bound' + sLineBreak),
    Output);
end;

procedure TTestDoom3Input.DovrebbeEseguireIlComandoDelTastoPremutoInGioco;
begin
  // in game the binding of a key that goes down runs (idSessionLocal::ProcessEvent)
  FDisk.AddText(SEventsFile, '5 key x down'#10'6 key x up'#10);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '20', '-events', SEventsFile, '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('the key x ran its binding'), Output);
end;

procedure TTestDoom3Input.DovrebbeMuovereIlGiocatoreColTastoAvanti;
var
  LStill: string;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '60', '+map', 'a']), Output);
  LStill := PlayerPhysicsLine;
  Assert.IsFalse(LStill = '', Output);
  FDisk.AddText(SEventsFile, '5 key w down'#10'40 key w up'#10);
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '60', '-events', SEventsFile, '+map', 'a']), Output);
  // _forward through the usercmd generator: the player has walked
  Assert.AreNotEqual(LStill, PlayerPhysicsLine, Output);
  Assert.IsFalse(PlayerPhysicsLine.Contains('travelled 0.00'), PlayerPhysicsLine);
end;

procedure TTestDoom3Input.DovrebbeNonStampareLaRigaDellInputSenzaEventi;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-headless', '-frames', '10', '+map', 'a']), Output);
  Assert.IsFalse(Output.Contains('input: '), Output);
end;

procedure TTestDoom3Input.DovrebbeUscireConErroreSeIlFileDegliEventiManca;
begin
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-events', 'c:\nothing.events', '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('cannot read the events file c:\nothing.events'), Output);
end;

procedure TTestDoom3Input.DovrebbeUscireConErroreSeIlFileDegliEventiESbagliato;
begin
  FDisk.AddText(SEventsFile, '5 key nokey down'#10);
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-headless', '-events', SEventsFile, '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('input events, line 1: unknown key "nokey"'), Output);
end;

procedure TTestDoom3Input.DovrebbeChiedereIlNomeDelFileDegliEventi;
begin
  Assert.AreEqual(D3_EXIT_USAGE, Run(['-headless', '-events']));
  Assert.IsTrue(Output.Contains('usage:'), Output);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3Input);

end.
