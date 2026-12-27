{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumento game_run (DUnitX)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.GameRunTool;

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
  DelphiDoom.Mcp.ContentTool.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Tests.Mcp.FakeProcessRunner;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpGameRunTool = class
  strict private
    FBase: string;
    FRoot: string;
    FIwads: string;
    FGameFolder: string;
    FWorkspace: IMcpWorkspace;
    FRunner: TFakeMcpProcessRunner;
    FRunnerRef: IInterface;
    function Tool(const AGames: TArray<TMcpGameExecutable>): IMcpContentTool; overload;
    function Tool: IMcpContentTool; overload;
    function Call(const AArguments: string): TMcpToolContent;
    function Report(const AArguments: string): TJSONObject;
    function CallError(const AArguments: string): string;
    function Executable: string;
    class procedure SaveMapWad(const AFileName: string; AKind: TWadKind; const AMap: string); static;
    function Arguments(const AExtra: string = ''): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDireComeConfigurareIlServerSenzaGiochi;
    [Test]
    procedure DovrebbeRifiutareUnGiocoNonConfigurato;
    [Test]
    procedure DovrebbeDareEsitoFotogrammaEStatoDiUnaCorsaRiuscita;
    [Test]
    procedure DovrebbeAvviareSoloLEseguibileConfiguratoNellaCartellaDiLavoro;
    [Test]
    procedure DovrebbeRifiutareUnPwadCheNonCeSenzaAvviareIlGioco;
    [Test]
    procedure DovrebbeTrattareComeErroreUnFileCheIlGiocoNonTrova;
    [Test]
    procedure DovrebbeRiportareIErroriDelGiocoEIlCodiceDiUscita;
    [Test]
    procedure DovrebbeRiportareLaScadenza;
    [Test]
    procedure DovrebbeRiportareUnCrash;
    [Test]
    procedure DovrebbeRifiutareUnaCartellaFuoriDallAreaDiLavoro;
    [Test]
    procedure DovrebbeRifiutareUnaMappaScrittaMale;
    [Test]
    procedure DovrebbeRifiutareUnaMappaCheNessunWadHa;
    [Test]
    procedure DovrebbeDireDaQualeWadVieneLaMappa;
    [Test]
    procedure DovrebbeTogliereIlFotogrammaDiUnaCorsaPrecedente;
    [Test]
    procedure DovrebbeEssereElencatoTraGliStrumentiDelServer;
  end;

implementation

uses
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Mcp.Tools.GameRun;

{ TTestMcpGameRunTool }

procedure TTestMcpGameRunTool.Setup;
var
  LOptions: TMcpOptions;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-run-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'area di lavoro');
  FIwads := TPath.Combine(FBase, 'iwad');
  FGameFolder := TPath.Combine(FBase, 'gioco');
  TDirectory.CreateDirectory(FRoot);
  TDirectory.CreateDirectory(FIwads);
  TDirectory.CreateDirectory(FGameFolder);
  // the fake runner starts nothing: the executable only has to be there
  TFile.WriteAllBytes(Executable, TBytes.Create(0));
  SaveMapWad(TPath.Combine(FIwads, 'FREEDOOM2.WAD'), TWadKind.IWad, 'MAP01');
  SaveMapWad(TPath.Combine(FRoot, 'prova.wad'), TWadKind.PWad, 'MAP07');
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  LOptions.ReadOnlyRoots := [FIwads];
  FWorkspace := TMcpFactory.CreateWorkspace(LOptions);
  FRunner := TFakeMcpProcessRunner.Create;
  FRunnerRef := FRunner;
end;

procedure TTestMcpGameRunTool.TearDown;
begin
  FWorkspace := nil;
  FRunnerRef := nil;
  TDirectory.Delete(FBase, True);
end;

class procedure TTestMcpGameRunTool.SaveMapWad(const AFileName: string; AKind: TWadKind; const AMap: string);
var
  LBuilder: IWadBuilder;
begin
  // a map is a marker followed by THINGS: enough for game_run to find it
  LBuilder := TWadFactory.CreateBuilder(AKind);
  LBuilder.AddLump(AMap, nil);
  LBuilder.AddLump('THINGS', nil);
  LBuilder.SaveToFile(AFileName);
end;

function TTestMcpGameRunTool.Executable: string;
begin
  Result := TPath.Combine(FGameFolder, 'Doom32.exe');
end;

function TTestMcpGameRunTool.Tool(const AGames: TArray<TMcpGameExecutable>): IMcpContentTool;
begin
  Result := TMcpGameRunTool.Create(FWorkspace, TMcpFactory.CreateWadLibrary, FRunner,
    TMcpFactory.CreateFrameConverter, AGames);
end;

function TTestMcpGameRunTool.Tool: IMcpContentTool;
var
  LGame: TMcpGameExecutable;
begin
  LGame.Game := 'doom';
  LGame.Path := Executable;
  Result := Tool([LGame]);
end;

function TTestMcpGameRunTool.Arguments(const AExtra: string): string;
var
  LIwad: TJSONString;
begin
  LIwad := TJSONString.Create(TPath.Combine(FIwads, 'FREEDOOM2.WAD'));
  try
    Result := '{"game":"doom","iwad":' + LIwad.ToJSON + ',"map":"MAP01","files":["prova.wad"],"tics":100' +
      AExtra + '}';
  finally
    LIwad.Free;
  end;
end;

function TTestMcpGameRunTool.Call(const AArguments: string): TMcpToolContent;
var
  LArguments: TJSONObject;
begin
  LArguments := TJSONObject.ParseJSONValue(AArguments) as TJSONObject;
  try
    Result := Tool.ExecuteContent(LArguments);
  finally
    LArguments.Free;
  end;
end;

function TTestMcpGameRunTool.Report(const AArguments: string): TJSONObject;
begin
  Result := TJSONObject.ParseJSONValue(Call(AArguments).Text) as TJSONObject;
end;

function TTestMcpGameRunTool.CallError(const AArguments: string): string;
begin
  Result := '';
  try
    Call(AArguments);
  except
    on E: EMcpToolException do
      Result := E.Message;
    on E: EMcpPathException do
      Result := E.Message;
  end;
  Assert.AreNotEqual('', Result, 'nessun errore');
end;

procedure TTestMcpGameRunTool.DovrebbeDireComeConfigurareIlServerSenzaGiochi;
var
  LArguments: TJSONObject;
  LMessage: string;
begin
  LArguments := TJSONObject.ParseJSONValue(Arguments) as TJSONObject;
  try
    LMessage := '';
    try
      Tool([]).ExecuteContent(LArguments);
    except
      on E: EMcpToolException do
        LMessage := E.Message;
    end;
  finally
    LArguments.Free;
  end;
  Assert.Contains(LMessage, '--game');
  Assert.AreEqual(0, FRunner.Calls);
end;

procedure TTestMcpGameRunTool.DovrebbeRifiutareUnGiocoNonConfigurato;
begin
  Assert.Contains(CallError(Arguments.Replace('"doom"', '"hexen"')), 'doom');
  Assert.Contains(CallError(Arguments.Replace('"doom"', '"quake"')), 'quake');
  Assert.AreEqual(0, FRunner.Calls);
end;

procedure TTestMcpGameRunTool.DovrebbeDareEsitoFotogrammaEStatoDiUnaCorsaRiuscita;
var
  LContent: TMcpToolContent;
  LReport: TJSONObject;
begin
  LContent := Call(Arguments);
  LReport := TJSONObject.ParseJSONValue(LContent.Text) as TJSONObject;
  try
    Assert.AreEqual('ok', LReport.GetValue<string>('outcome'));
    Assert.IsTrue(LReport.GetValue<Boolean>('passed'));
    Assert.AreEqual(0, LReport.GetValue<Integer>('errorCount'));
    Assert.AreEqual(2, LReport.GetValue<Integer>('state.ticCount'));
    Assert.AreEqual(87, LReport.GetValue<Integer>('state.health'));
    Assert.AreEqual(-223, LReport.GetValue<Integer>('state.x'));
    Assert.AreEqual(98, LReport.GetValue<Integer>('frame.tic'), 'il penultimo tic');
    Assert.AreEqual(2, LReport.GetValue<Integer>('frame.width'));
    Assert.AreEqual('game_run\frame.png', LReport.GetValue<string>('frame.png'));
    Assert.AreEqual('Halt(0)', LReport.GetValue<TJSONArray>('outputTail').Items[1].Value);
  finally
    LReport.Free;
  end;
  Assert.AreEqual(1, Integer(Length(LContent.Images)));
  Assert.AreEqual('image/png', LContent.Images[0].MimeType);
  Assert.AreEqual($89, Integer(LContent.Images[0].Data[0]));
  Assert.AreEqual(Integer(Length(LContent.Images[0].Data)),
    Integer(Length(TFile.ReadAllBytes(TPath.Combine(FRoot, 'game_run\frame.png')))));
end;

procedure TTestMcpGameRunTool.DovrebbeAvviareSoloLEseguibileConfiguratoNellaCartellaDiLavoro;
var
  LText: string;
begin
  Call(Arguments(',"folder":"corse\\uno","skill":4,"seed":9'));
  Assert.AreEqual(1, FRunner.Calls);
  Assert.AreEqual(Executable, FRunner.LastRequest.Executable);
  Assert.AreEqual(TPath.Combine(FRoot, 'corse\uno'), FRunner.LastRequest.WorkingFolder);
  LText := string.Join(' ', FRunner.LastRequest.Arguments);
  Assert.StartsWith('-nowindow -data ' + TPath.Combine(FRoot, 'corse\uno') + ' -config ', LText);
  Assert.Contains(LText, '-file ' + TPath.Combine(FRoot, 'prova.wad') + ' -warp 1 -skill 4 -autodemo 9 100 ');
  Assert.Contains(string.Join(';', FRunner.LastRequest.Environment), 'DOOMWADDIR=' + FIwads);
  Assert.AreEqual(Cardinal(60000), FRunner.LastRequest.TimeoutMilliseconds);
  Assert.IsTrue(TFile.Exists(TPath.Combine(FRoot, 'corse\uno\run.ini')));
end;

procedure TTestMcpGameRunTool.DovrebbeRifiutareUnPwadCheNonCeSenzaAvviareIlGioco;
begin
  Assert.Contains(CallError(Arguments.Replace('prova.wad', 'manca.wad')), 'manca.wad');
  Assert.AreEqual(0, FRunner.Calls);
end;

procedure TTestMcpGameRunTool.DovrebbeTrattareComeErroreUnFileCheIlGiocoNonTrova;
var
  LReport: TJSONObject;
begin
  FRunner.ErrorLog := 'I_Warning: W_AddFile(): File C:\X\NONCE.WAD does not exist'#13#10;
  LReport := Report(Arguments);
  try
    Assert.AreEqual('error', LReport.GetValue<string>('outcome'));
    Assert.IsFalse(LReport.GetValue<Boolean>('passed'));
    Assert.AreEqual(1, LReport.GetValue<Integer>('missingFileCount'));
    Assert.AreEqual('C:\X\NONCE.WAD', LReport.GetValue<TJSONArray>('missingFiles').Items[0].Value);
    Assert.AreEqual(0, LReport.GetValue<Integer>('warningCount'));
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpGameRunTool.DovrebbeRiportareIErroriDelGiocoEIlCodiceDiUscita;
var
  LReport: TJSONObject;
begin
  FRunner.ExitCode := 1;
  FRunner.WriteFrame := False;
  FRunner.StateText := '';
  FRunner.ErrorLog := 'I_Warning: qualcosa'#13#10'I_Error: P_LoadBlockMap(): the level has no vertexes'#13#10;
  LReport := Report(Arguments);
  try
    Assert.AreEqual('error', LReport.GetValue<string>('outcome'));
    Assert.AreEqual(1, LReport.GetValue<Integer>('exitCode'));
    Assert.AreEqual(1, LReport.GetValue<Integer>('errorCount'));
    Assert.Contains(LReport.GetValue<TJSONArray>('errors').Items[0].Value, 'no vertexes');
    Assert.AreEqual(1, LReport.GetValue<Integer>('warningCount'));
    Assert.IsTrue(LReport.GetValue('frame') is TJSONNull);
    Assert.IsTrue(LReport.GetValue('state') is TJSONNull);
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpGameRunTool.DovrebbeRiportareLaScadenza;
var
  LReport: TJSONObject;
begin
  FRunner.TimedOut := True;
  LReport := Report(Arguments(',"timeoutSeconds":3'));
  try
    Assert.AreEqual('timeout', LReport.GetValue<string>('outcome'));
    Assert.IsTrue(LReport.GetValue<Boolean>('timedOut'));
    Assert.Contains(LReport.GetValue<TJSONArray>('errors').Items[0].Value, '3 seconds');
  finally
    LReport.Free;
  end;
  Assert.AreEqual(Cardinal(3000), FRunner.LastRequest.TimeoutMilliseconds);
end;

procedure TTestMcpGameRunTool.DovrebbeRiportareUnCrash;
var
  LReport: TJSONObject;
begin
  FRunner.ExitCode := 1;
  FRunner.CrashText := 'Exception EAccessViolation'#13#10'at 0040ABCD'#13#10;
  LReport := Report(Arguments);
  try
    Assert.AreEqual('crash', LReport.GetValue<string>('outcome'));
    Assert.AreEqual('at 0040ABCD', LReport.GetValue<TJSONArray>('crash').Items[1].Value);
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpGameRunTool.DovrebbeRifiutareUnaCartellaFuoriDallAreaDiLavoro;
begin
  CallError(Arguments(',"folder":"..\\fuori"'));
  CallError(Arguments(',"folder":"."'));
  Assert.AreEqual(0, FRunner.Calls);
end;

procedure TTestMcpGameRunTool.DovrebbeRifiutareUnaMappaScrittaMale;
begin
  Assert.Contains(CallError(Arguments.Replace('MAP01', 'MAP01 -devparm')), 'MAP01 -devparm');
  Assert.Contains(CallError(Arguments(',"frameTic":100')), 'frameTic');
  Assert.AreEqual(0, FRunner.Calls);
end;

procedure TTestMcpGameRunTool.DovrebbeRifiutareUnaMappaCheNessunWadHa;
var
  LMessage: string;
begin
  // -warp to a map nobody has: the engine would play another one and report no error
  LMessage := CallError(Arguments.Replace('MAP01', 'MAP09'));
  Assert.Contains(LMessage, 'MAP09');
  Assert.Contains(LMessage, 'MAP01 MAP07');
  Assert.AreEqual(0, FRunner.Calls);
  Call(Arguments.Replace('MAP01', 'MAP07'));
  Assert.AreEqual(1, FRunner.Calls, 'la mappa del PWAD');
end;

procedure TTestMcpGameRunTool.DovrebbeDireDaQualeWadVieneLaMappa;
var
  LReport: TJSONObject;
begin
  // the PWAD has no MAP01: the run plays the map of the IWAD, and says so
  LReport := Report(Arguments);
  try
    Assert.IsTrue(LReport.GetValue<Boolean>('mapFromIwad'));
    Assert.AreEqual(TPath.Combine(FIwads, 'FREEDOOM2.WAD'), LReport.GetValue<string>('mapFrom'));
  finally
    LReport.Free;
  end;
  LReport := Report(Arguments.Replace('MAP01', 'MAP07'));
  try
    Assert.IsFalse(LReport.GetValue<Boolean>('mapFromIwad'));
    Assert.AreEqual('prova.wad', LReport.GetValue<string>('mapFrom'));
  finally
    LReport.Free;
  end;
end;

procedure TTestMcpGameRunTool.DovrebbeTogliereIlFotogrammaDiUnaCorsaPrecedente;
var
  LReport: TJSONObject;
begin
  Call(Arguments);
  FRunner.WriteFrame := False;
  LReport := Report(Arguments);
  try
    Assert.IsTrue(LReport.GetValue('frame') is TJSONNull);
  finally
    LReport.Free;
  end;
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'game_run\frame.png')));
end;

procedure TTestMcpGameRunTool.DovrebbeEssereElencatoTraGliStrumentiDelServer;
var
  LTools: IMcpToolRegistry;
begin
  LTools := TMcpFactory.CreateTools(FWorkspace, TMcpFactory.CreateWadLibrary, nil, FRunner);
  Assert.IsNotNull(LTools.Find('game_run'));
  Assert.IsTrue(Supports(LTools.Find('game_run'), IMcpContentTool));
end;

end.
