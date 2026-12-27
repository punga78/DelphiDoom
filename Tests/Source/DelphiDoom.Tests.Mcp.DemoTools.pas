{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - demo_record, demo_play e copione (DUnitX) }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.DemoTools;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  System.IOUtils,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Factory,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Tests.Mcp.FakeProcessRunner;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpDemoTools = class
  strict private
    FBase: string;
    FRoot: string;
    FTools: IMcpToolRegistry;
    FRunner: TFakeMcpProcessRunner;
    FRunnerRef: IInterface;
    function Report(const ATool, AExtra: string): TJSONObject;
    function CallError(const ATool, AExtra: string): string;
    function Line: string;
    class function Recorded: string; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeConsiderareRiuscitaLaRegistrazioneCheFinisceConIErrorRecorded;
    [Test]
    procedure DovrebbeFallireSeLaDemoNonEScritta;
    [Test]
    procedure DovrebbeNonSovrascrivereUnaDemoSenzaOverwrite;
    [Test]
    procedure DovrebbeRifiutareUnaDemoCheNonELmp;
    [Test]
    procedure DovrebbeSuonareUnaDemoSenzaMappaNePilota;
    [Test]
    procedure DovrebbeDireCheLoStatoEUguale;
    [Test]
    procedure DovrebbeDireIlPrimoTicDiverso;
    [Test]
    procedure DovrebbeRifiutareUnaDemoCheNonCe;
    [Test]
    procedure DovrebbeEseguireIlCopioneRiscrittoEDareLeFoto;
    [Test]
    procedure DovrebbeFallireSeIlCopioneRinuncia;
    [Test]
    procedure DovrebbeRifiutareCopioneConTics;
  end;

implementation

uses
  DelphiDoom.Mcp.Factory;

const
  STATE = 'T 0 aa px=1 py=2 hp=100 lt=1'#10'T 1 bb px=3 py=4 hp=90 lt=2'#10;

{ TTestMcpDemoTools }

class function TTestMcpDemoTools.Recorded: string;
begin
  Result := 'I_Error: G_CheckDemoStatus(): Demo C:/X/A.LMP recorded'#13#10;
end;

procedure TTestMcpDemoTools.Setup;
var
  LOptions: TMcpOptions;
  LGame: TMcpGameExecutable;
  LBuilder: IWadBuilder;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-demo-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'area');
  TDirectory.CreateDirectory(FRoot);
  LBuilder := TWadFactory.CreateBuilder(TWadKind.IWad);
  LBuilder.AddLump('MAP01', nil);
  LBuilder.AddLump('THINGS', nil);
  LBuilder.SaveToFile(TPath.Combine(FRoot, 'iwad.wad'));
  LGame.Game := 'doom';
  LGame.Path := TPath.Combine(FBase, 'Doom32.exe');
  TFile.WriteAllBytes(LGame.Path, TBytes.Create(0));
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  FRunner := TFakeMcpProcessRunner.Create;
  FRunnerRef := FRunner;
  FRunner.StateText := STATE;
  FTools := TMcpFactory.CreateTools(TMcpFactory.CreateWorkspace(LOptions), TMcpFactory.CreateWadLibrary,
    [LGame], FRunner);
end;

procedure TTestMcpDemoTools.TearDown;
begin
  FTools := nil;
  FRunnerRef := nil;
  TDirectory.Delete(FBase, True);
end;

function TTestMcpDemoTools.Line: string;
begin
  Result := string.Join(' ', FRunner.LastRequest.Arguments);
end;

function TTestMcpDemoTools.Report(const ATool, AExtra: string): TJSONObject;
var
  LArguments: TJSONObject;
  LIwad: TJSONString;
begin
  LIwad := TJSONString.Create(TPath.Combine(FRoot, 'iwad.wad'));
  try
    LArguments := TJSONObject.ParseJSONValue('{"game":"doom","iwad":' + LIwad.ToJSON + AExtra + '}')
      as TJSONObject;
  finally
    LIwad.Free;
  end;
  try
    Result := TJSONObject.ParseJSONValue(FTools.Find(ATool).Execute(LArguments)) as TJSONObject;
  finally
    LArguments.Free;
  end;
end;

function TTestMcpDemoTools.CallError(const ATool, AExtra: string): string;
begin
  Result := '';
  try
    Report(ATool, AExtra).Free;
  except
    on E: EMcpToolException do
      Result := E.Message;
  end;
  Assert.AreNotEqual('', Result, 'nessun errore');
  Assert.AreEqual(0, FRunner.Calls);
end;

procedure TTestMcpDemoTools.DovrebbeConsiderareRiuscitaLaRegistrazioneCheFinisceConIErrorRecorded;
var
  LReport: TJSONObject;
begin
  FRunner.WriteDemo := True;
  FRunner.ExitCode := 1;
  FRunner.ErrorLog := Recorded;
  LReport := Report('demo_record', ',"map":"MAP01","demo":"a.lmp","tics":50');
  try
    Assert.AreEqual('ok', LReport.GetValue<string>('outcome'));
    Assert.AreEqual(0, LReport.GetValue<Integer>('errorCount'));
    Assert.AreEqual('a.lmp', LReport.GetValue<string>('demo.file'));
    Assert.AreEqual(3, LReport.GetValue<Integer>('demo.bytes'));
  finally
    LReport.Free;
  end;
  Assert.Contains(Line, '-record ' + TPath.Combine(FRoot, 'a.lmp') + ' -autodemo 1 50 ');
end;

procedure TTestMcpDemoTools.DovrebbeFallireSeLaDemoNonEScritta;
var
  LReport: TJSONObject;
begin
  LReport := Report('demo_record', ',"map":"MAP01","demo":"a.lmp"');
  try
    Assert.AreEqual('error', LReport.GetValue<string>('outcome'));
    Assert.IsTrue(LReport.GetValue('demo') is TJSONNull);
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpDemoTools.DovrebbeNonSovrascrivereUnaDemoSenzaOverwrite;
begin
  TFile.WriteAllBytes(TPath.Combine(FRoot, 'a.lmp'), TBytes.Create(1));
  Assert.Contains(CallError('demo_record', ',"map":"MAP01","demo":"a.lmp"'), 'overwrite');
end;

procedure TTestMcpDemoTools.DovrebbeRifiutareUnaDemoCheNonELmp;
begin
  Assert.Contains(CallError('demo_record', ',"map":"MAP01","demo":"a.wad"'), '.lmp');
end;

procedure TTestMcpDemoTools.DovrebbeSuonareUnaDemoSenzaMappaNePilota;
var
  LReport: TJSONObject;
begin
  TFile.WriteAllBytes(TPath.Combine(FRoot, 'a.lmp'), TBytes.Create(1));
  LReport := Report('demo_play', ',"demo":"a.lmp"');
  try
    Assert.AreEqual('ok', LReport.GetValue<string>('outcome'));
    Assert.IsNull(LReport.GetValue('mapFrom'));
    Assert.IsNull(LReport.GetValue('sameState'));
  finally
    LReport.Free;
  end;
  Assert.Contains(Line, '-playdemo ' + TPath.Combine(FRoot, 'a.lmp') + ' -statehash ');
  Assert.DoesNotContain(Line, '-warp');
  Assert.DoesNotContain(Line, '-autodemo');
  Assert.DoesNotContain(Line, '-framedump');
end;

procedure TTestMcpDemoTools.DovrebbeDireCheLoStatoEUguale;
var
  LReport: TJSONObject;
begin
  TFile.WriteAllBytes(TPath.Combine(FRoot, 'a.lmp'), TBytes.Create(1));
  // lo stato da confrontare sta nella cartella della corsa, che viene svuotata
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'demo_play'));
  TFile.WriteAllText(TPath.Combine(FRoot, 'demo_play\state.txt'), '# paritystate v1'#10 + STATE);
  LReport := Report('demo_play', ',"demo":"a.lmp","compareState":"demo_play\\state.txt"');
  try
    Assert.IsTrue(LReport.GetValue<Boolean>('sameState'));
    Assert.IsTrue(LReport.GetValue<Boolean>('passed'));
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpDemoTools.DovrebbeDireIlPrimoTicDiverso;
var
  LReport: TJSONObject;
begin
  TFile.WriteAllBytes(TPath.Combine(FRoot, 'a.lmp'), TBytes.Create(1));
  TFile.WriteAllText(TPath.Combine(FRoot, 'atteso.txt'), STATE.Replace('bb', 'cc'));
  LReport := Report('demo_play', ',"demo":"a.lmp","compareState":"atteso.txt"');
  try
    Assert.IsFalse(LReport.GetValue<Boolean>('sameState'));
    Assert.AreEqual(1, LReport.GetValue<Integer>('firstDifferentTic'));
    Assert.AreEqual('error', LReport.GetValue<string>('outcome'));
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpDemoTools.DovrebbeRifiutareUnaDemoCheNonCe;
begin
  Assert.Contains(CallError('demo_play', ',"demo":"manca.lmp"'), 'manca.lmp');
end;

procedure TTestMcpDemoTools.DovrebbeEseguireIlCopioneRiscrittoEDareLeFoto;
var
  LReport: TJSONObject;
begin
  FRunner.WriteShot := True;
  FRunner.PilotReport := 'line 1 hold: done at tic 9 after 9 tics, player at 1 2 0'#10 +
    'script complete at tic 40'#10;
  LReport := Report('game_run', ',"map":"MAP01","script":"HOLD 9 # x\nshot 1"');
  try
    Assert.AreEqual('ok', LReport.GetValue<string>('outcome'));
    Assert.IsTrue(LReport.GetValue<Boolean>('pilot.completed'));
    Assert.IsTrue(LReport.GetValue<Boolean>('pilot.levelLeft'), 'lo stato finisce al tic 1');
    Assert.AreEqual(1, LReport.GetValue<TJSONArray>('pilot.shots').Count);
    Assert.IsTrue(LReport.GetValue('frame') is TJSONNull);
  finally
    LReport.Free;
  end;
  Assert.AreEqual('hold 9'#13#10'shot 1'#13#10, TFile.ReadAllText(TPath.Combine(FRoot, 'game_run\pilot.script')));
  Assert.Contains(Line, '-autoscript ' + TPath.Combine(FRoot, 'game_run\pilot.script'));
  Assert.DoesNotContain(Line, '-autodemo');
end;

procedure TTestMcpDemoTools.DovrebbeFallireSeIlCopioneRinuncia;
var
  LReport: TJSONObject;
begin
  FRunner.PilotReport := 'line 1 goto: GAVE UP at tic 700 after 700 tics, player at 1 2 0'#10 +
    'script stopped at tic 700'#10;
  LReport := Report('game_run', ',"map":"MAP01","script":"goto 5 5"');
  try
    Assert.AreEqual('error', LReport.GetValue<string>('outcome'));
    Assert.Contains(LReport.GetValue<TJSONArray>('errors').Items[0].Value, 'GAVE UP');
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpDemoTools.DovrebbeRifiutareCopioneConTics;
begin
  Assert.Contains(CallError('game_run', ',"map":"MAP01","script":"hold 1","tics":10'), 'tics');
end;

end.
