{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the executable without the     }
{  process around it, on a folder with no game (nothing of OpenArena needed)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.Application;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3Application = class
  strict private
    FFolder: string;
    FOutput: TStringBuilder;
    function Run(const AArguments: array of string): Integer;
    function Text: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaRigaSbagliataDovrebbeDareIlCodiceDiUso;
    [Test]
    procedure HelpDovrebbeStampareLUsoEDareZero;
    [Test]
    procedure UnaCartellaCheNonCEDovrebbeDareIlCodiceDiFallimento;
    [Test]
    procedure IFrameDelLimiteDovrebberoGirareSenzaMappa;
    [Test]
    procedure QuitDovrebbeFermareESenzaMappaDareZero;
    [Test]
    procedure EchoDovrebbeScrivereSullaConsole;
    [Test]
    procedure StatusSenzaMappaDovrebbeDirloEDarZero;
    [Test]
    procedure ClientKickSenzaMappaDovrebbeDirlo;
    [Test]
    procedure UnaMappaCheNonCEDovrebbeDareIlCodiceDiFallimento;
    [Test]
    procedure IComandiSetDovrebberoEssereEseguitiPrimaDelServer;
    [Test]
    procedure ExecDovrebbeEseguireUnCfgDellaCartellaDelGioco;
    [Test]
    procedure ExecDiUnFileCheNonCEDovrebbeDirlo;
    [Test]
    procedure ConHomepathNellaCartellaDeiDatiNonSiDovrebbeScrivereLi;
    [Test]
    procedure IlProtocolloPredefinitoDovrebbeEssereIl68;
    [Test]
    procedure ComProtocol71DovrebbeValerePerServerEClient;
    [Test]
    procedure ComLegacyProtocol68DovrebbeDareIlProfiloDiIoquake3;
    [Test]
    procedure UnComLegacyProtocolSconosciutoDovrebbeDirloEUsareIl68;
    [Test]
    procedure UnComProtocolSconosciutoDovrebbeDirloEUsareIl68;
    [Test]
    procedure UnaDemoSenzaEstensioneDovrebbeCercarePrimaIlProtocolloDelProfilo;
    [Test]
    procedure IoQuake3DovrebbeCercarePrimaLaDemoDelLegacy;
    [Test]
    procedure UnaDemoDiOpenArenaDovrebbeAprirsiAncheColProtocollo68;
    [Test]
    procedure ColProtocollo68IlGiroDelleDemoDovrebbeEssereQuelloDi132;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Application,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.CommandLine,
  DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Quake3.DummyClient;

// the program of the command line with the manual clock; its output goes to AOutput
function CreateServer(const AArguments: array of string; const AOutput: TStringBuilder): TQ3DedicatedServer;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(AArguments, LOptions, LError), LError);
  LClock := TManualClock.Create;
  Result := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      AOutput.Append(AText);
    end);
end;

{ TTestQ3Application }

procedure TTestQ3Application.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddq3app_' + TGUID.NewGuid.ToString.Substring(1, 8));
  TDirectory.CreateDirectory(FFolder);
  FOutput := TStringBuilder.Create;
end;

procedure TTestQ3Application.TearDown;
begin
  FOutput.Free;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

function TTestQ3Application.Run(const AArguments: array of string): Integer;
var
  LClock: IClock;
begin
  LClock := TManualClock.Create;
  Result := TQ3Application.Run(AArguments, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
end;

function TTestQ3Application.Text: string;
begin
  Result := FOutput.ToString;
end;

procedure TTestQ3Application.UnaRigaSbagliataDovrebbeDareIlCodiceDiUso;
begin
  Assert.AreEqual(Q3_EXIT_USAGE, Run(['oa_dm1']));
  Assert.IsTrue(Text.Contains('Unknown argument'), Text);
  Assert.IsTrue(Text.Contains('-frames'), 'anche l''uso');
end;

procedure TTestQ3Application.HelpDovrebbeStampareLUsoEDareZero;
begin
  Assert.AreEqual(Q3_EXIT_OK, Run(['-help']));
  Assert.IsTrue(Text.Contains('Quake3Server'), Text);
end;

procedure TTestQ3Application.UnaCartellaCheNonCEDovrebbeDareIlCodiceDiFallimento;
begin
  Assert.AreEqual(Q3_EXIT_FAILURE, Run(['-fs_basepath', TPath.Combine(FFolder, 'non_c_e'), '-frames', '1']));
  Assert.IsTrue(Text.Contains('does not exist'), Text);
end;

procedure TTestQ3Application.IFrameDelLimiteDovrebberoGirareSenzaMappa;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', FFolder, '-frames', '12'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(Q3_EXIT_OK, LServer.Run);
    Assert.AreEqual(12, LServer.Parts.Loop.Frames);
    Assert.IsFalse(LServer.Parts.Server.IsRunning, 'nessuna mappa: il server non gira');
    // il client senza schermo aspetta una mappa
    Assert.AreEqual(Ord(TQ3DummyClientPhase.Waiting), Ord(LServer.Parts.Dummy.Phase));
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.QuitDovrebbeFermareESenzaMappaDareZero;
begin
  // senza -frames il ciclo girerebbe per sempre: "quit" lo ferma
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '+quit']));
end;

procedure TTestQ3Application.EchoDovrebbeScrivereSullaConsole;
begin
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '+echo', 'ciao', 'mondo', '-frames', '2']));
  Assert.IsTrue(Text.Contains('ciao mondo'), Text);
end;

procedure TTestQ3Application.StatusSenzaMappaDovrebbeDirloEDarZero;
begin
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '+status', '-frames', '2']));
  Assert.IsTrue(Text.Contains('Server is not running.'), Text);
end;

procedure TTestQ3Application.ClientKickSenzaMappaDovrebbeDirlo;
begin
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '+clientkick', '1', '-frames', '2']));
  Assert.IsTrue(Text.Contains('Server is not running.'), Text);
end;

procedure TTestQ3Application.UnaMappaCheNonCEDovrebbeDareIlCodiceDiFallimento;
begin
  Assert.AreEqual(Q3_EXIT_FAILURE, Run(['-fs_basepath', FFolder, '+map', 'oa_non_c_e', '-frames', '3']));
  Assert.IsTrue(Text.Contains('Can''t find map maps/oa_non_c_e.bsp'), Text);
end;

procedure TTestQ3Application.IComandiSetDovrebberoEssereEseguitiPrimaDelServer;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
begin
  // g_gametype e sv_maxclients sono LATCH: se il set arrivasse dopo il server resterebbero "in attesa del riavvio"
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', FFolder, '+set', 'g_gametype', '1', '+set', 'sv_maxclients',
    '12', '-frames', '1'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(1, LServer.Parts.Console.CVars.VariableIntegerValue('g_gametype'));
    Assert.AreEqual(12, LServer.Parts.Console.CVars.VariableIntegerValue('sv_maxclients'));
    Assert.IsFalse(Text.Contains('will be changed upon restarting'), Text);
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.ExecDovrebbeEseguireUnCfgDellaCartellaDelGioco;
var
  LGame: string;
begin
  LGame := TPath.Combine(FFolder, 'baseoa');
  TDirectory.CreateDirectory(LGame);
  TFile.WriteAllText(TPath.Combine(LGame, 'prova.cfg'), 'echo dal file'#13#10'quit'#13#10, TEncoding.ASCII);
  // senza il quit del file il ciclo si fermerebbe solo al limite
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'), '+exec', 'prova',
    '-frames', '5']));
  Assert.IsTrue(Text.Contains('execing prova'), Text);
  Assert.IsTrue(Text.Contains('dal file'), Text);
end;

procedure TTestQ3Application.ExecDiUnFileCheNonCEDovrebbeDirlo;
begin
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'), '+exec', 'manca',
    '-frames', '2']));
  Assert.IsTrue(Text.Contains('couldn''t exec manca'), Text);
end;

procedure TTestQ3Application.ConHomepathNellaCartellaDeiDatiNonSiDovrebbeScrivereLi;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError, LWritten: string;
  LClock: IClock;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', FFolder, '-fs_homepath', FFolder, '-frames', '1'], LOptions,
    LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    LWritten := LServer.Parts.Writer.RelativePathToOSPath('games.log');
    Assert.IsFalse(LWritten.StartsWith(FFolder, True), LWritten);
    Assert.IsTrue(Text.Contains('fs_homepath is in the data of the game'), Text);
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.IlProtocolloPredefinitoDovrebbeEssereIl68;
var
  LServer: TQ3DedicatedServer;
begin
  LServer := CreateServer(['-fs_basepath', FFolder, '-frames', '1'], FOutput);
  try
    Assert.AreEqual(68, LServer.Parts.Server.Protocol);
    Assert.AreEqual(68, LServer.Parts.Dummy.Protocol);
    Assert.AreEqual('68', string(LServer.Parts.Console.CVars.VariableString('protocol')));
    Assert.AreEqual(68, LServer.Parts.Console.CVars.VariableIntegerValue('com_protocol'));
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.ComProtocol71DovrebbeValerePerServerEClient;
var
  LServer: TQ3DedicatedServer;
begin
  // i server e i client di OpenArena 0.8.8 dicono 71 nella serverinfo e nella userinfo
  LServer := CreateServer(['-fs_basepath', FFolder, '+set', 'com_protocol', '71', '-frames', '1'], FOutput);
  try
    Assert.AreEqual(71, LServer.Parts.Server.Protocol);
    Assert.AreEqual(71, LServer.Parts.Dummy.Protocol);
    Assert.AreEqual('71', string(LServer.Parts.Console.CVars.VariableString('protocol')));
    Assert.IsFalse(Text.Contains('not supported'), Text);
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.ComLegacyProtocol68DovrebbeDareIlProfiloDiIoquake3;
var
  LServer: TQ3DedicatedServer;
begin
  LServer := CreateServer(['-fs_basepath', FFolder, '+set', 'com_protocol', '71', '+set', 'com_legacyprotocol', '68',
    '-frames', '1'], FOutput);
  try
    Assert.AreEqual(71, LServer.Parts.Server.Protocol);
    Assert.AreEqual(68, LServer.Parts.Dummy.LegacyProtocol);
    Assert.AreEqual('71', string(LServer.Parts.Console.CVars.VariableString('protocol')));
    Assert.IsFalse(Text.Contains('not supported'), Text);
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.UnComLegacyProtocolSconosciutoDovrebbeDirloEUsareIl68;
var
  LServer: TQ3DedicatedServer;
begin
  LServer := CreateServer(['-fs_basepath', FFolder, '+set', 'com_protocol', '71', '+set', 'com_legacyprotocol', '67',
    '-frames', '1'], FOutput);
  try
    Assert.IsTrue(Text.Contains('com_protocol 71 is not supported'), Text);
    Assert.AreEqual(68, LServer.Parts.Server.Protocol);
    Assert.AreEqual(0, LServer.Parts.Dummy.LegacyProtocol);
    Assert.AreEqual(0, LServer.Parts.Console.CVars.VariableIntegerValue('com_legacyprotocol'));
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Application.UnComProtocolSconosciutoDovrebbeDirloEUsareIl68;
var
  LServer: TQ3DedicatedServer;
begin
  LServer := CreateServer(['-fs_basepath', FFolder, '+set', 'com_protocol', '69', '-frames', '1'], FOutput);
  try
    Assert.IsTrue(Text.Contains('com_protocol 69 is not supported'), Text);
    Assert.AreEqual(68, LServer.Parts.Server.Protocol);
    Assert.AreEqual(68, LServer.Parts.Dummy.Protocol);
    Assert.AreEqual(68, LServer.Parts.Console.CVars.VariableIntegerValue('com_protocol'));
  finally
    LServer.Free;
  end;
end;

// a demo with no message: only its end (sequence 0, length -1)
procedure WriteEmptyDemo(const AFileName: string);
var
  LStream: TFileStream;
  LValue: Integer;
begin
  TDirectory.CreateDirectory(TPath.GetDirectoryName(AFileName));
  LStream := TFileStream.Create(AFileName, fmCreate);
  try
    LValue := 0;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LValue := -1;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
  finally
    LStream.Free;
  end;
end;

procedure TTestQ3Application.IoQuake3DovrebbeCercarePrimaLaDemoDelLegacy;
begin
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\giro.dm_71'));
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\giro.dm_68'));
  // CL_WalkDemoExt di ioquake3: com_legacyprotocol prima di com_protocol
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+set', 'com_protocol', '71', '+set', 'com_legacyprotocol', '68', '+demo', 'giro', '-frames', '3']));
  Assert.IsTrue(Text.Contains('Demo file: demos/giro.dm_68'), Text);
  Assert.IsFalse(Text.Contains('demos/giro.dm_71'), Text);
end;

procedure TTestQ3Application.UnaDemoSenzaEstensioneDovrebbeCercarePrimaIlProtocolloDelProfilo;
var
  LNotFound, LFound: Integer;
begin
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\prova.dm_70'));
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\prova.dm_66'));
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+set', 'com_protocol', '70', '+demo', 'prova', '-frames', '3']));
  // CL_WalkDemoExt di ioquake3: com_protocol prima degli altri (il 66 c'e' ma viene dopo)
  Assert.IsTrue(Text.Contains('Demo file: demos/prova.dm_70'), Text);
  Assert.IsFalse(Text.Contains('demos/prova.dm_66'), Text);
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+set', 'com_protocol', '71', '+demo', 'prova', '-frames', '3']));
  LNotFound := Text.IndexOf('Not found: demos/prova.dm_71');
  LFound := Text.IndexOf('Demo file: demos/prova.dm_66');
  Assert.IsTrue((LNotFound >= 0) and (LFound > LNotFound), Text);
end;

procedure TTestQ3Application.ColProtocollo68IlGiroDelleDemoDovrebbeEssereQuelloDi132;
var
  LMissing66, LMissing67, LFound: Integer;
begin
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\prova.dm_68'));
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+demo', 'prova', '-frames', '3']));
  // CL_WalkDemoExt di 1.32: 66, 67, 68
  LMissing66 := Text.IndexOf('Not found: demos/prova.dm_66');
  LMissing67 := Text.IndexOf('Not found: demos/prova.dm_67');
  LFound := Text.IndexOf('Demo file: demos/prova.dm_68');
  Assert.IsTrue((LMissing66 >= 0) and (LMissing67 > LMissing66) and (LFound > LMissing67), Text);
  // con un .dm_66 accanto vince il 66, come in 1.32
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\prova.dm_66'));
  FOutput.Clear;
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+demo', 'prova', '-frames', '3']));
  Assert.IsTrue(Text.Contains('Demo file: demos/prova.dm_66'), Text);
end;

procedure TTestQ3Application.UnaDemoDiOpenArenaDovrebbeAprirsiAncheColProtocollo68;
begin
  WriteEmptyDemo(TPath.Combine(FFolder, 'baseoa\demos\flyby.dm_71'));
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+demo', 'flyby.dm_71', '-frames', '3']));
  Assert.IsFalse(Text.Contains('not supported for demos'), Text);
  Assert.IsFalse(Text.Contains('couldn''t open'), Text);
  // e il giro senza estensione arriva al 71 dopo 66, 67, 68 e 70
  Assert.AreEqual(Q3_EXIT_OK, Run(['-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'),
    '+demo', 'flyby', '-frames', '3']));
  Assert.IsTrue(Text.Contains('Not found: demos/flyby.dm_70'), Text);
  Assert.IsTrue(Text.Contains('Demo file: demos/flyby.dm_71'), Text);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Application);

end.
