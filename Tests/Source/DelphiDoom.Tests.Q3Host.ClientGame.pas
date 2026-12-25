{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the cgame of a client,    }
{  with a machine and a clipmap that record                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ClientGame;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Qvm.Types, DelphiDoom.Qvm.Intf,
  DelphiDoom.Collision.Q3.Intf, DelphiDoom.Console.Q3.Factory, DelphiDoom.Q3Host.Intf,
  DelphiDoom.Q3Host.Services.Intf, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientState,
  DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Q3Host.ClientGame;

type
  /// <summary>An IQvmMachine that only writes down the calls of its entry point</summary>
  TQ3FakeCgameMachine = class(TInterfacedObject, IQvmMachine)
  strict private
    FCalls: TStrings;
    FReply: Integer;
  public
    /// <summary>The lines are not owned; every call of the entry point answers AReply</summary>
    constructor Create(const ACalls: TStrings; AReply: Integer = 0);
    /// <inheritdoc/>
    function GetName: AnsiString;
    /// <inheritdoc/>
    function GetMemory: IQvmMemory;
    /// <inheritdoc/>
    function GetSymbols: IQvmSymbols;
    /// <inheritdoc/>
    function GetInfo: TQvmInfo;
    /// <inheritdoc/>
    function GetInstructionCount: Integer;
    /// <inheritdoc/>
    function GetJumpTargets: TArray<Integer>;
    /// <inheritdoc/>
    function GetProgramStack: Integer;
    /// <inheritdoc/>
    function GetStackBottom: Integer;
    /// <inheritdoc/>
    function GetCallDepth: Integer;
    /// <inheritdoc/>
    function GetInstructionsExecuted: Int64;
    /// <inheritdoc/>
    function GetSystemCallCount: Int64;
    /// <inheritdoc/>
    function GetBreakCount: Integer;
    /// <inheritdoc/>
    function GetProfiling: Boolean;
    /// <inheritdoc/>
    procedure SetProfiling(AValue: Boolean);
    /// <inheritdoc/>
    function Call(ACommand: Integer; const AArguments: array of Integer): Integer;
    /// <inheritdoc/>
    procedure Restart(const AFileData: TBytes);
    /// <inheritdoc/>
    function StackTrace(AProgramCounter, AProgramStack: Integer): TArray<AnsiString>;
  end;

  /// <summary>A clipmap with no map that writes down what it was asked to load</summary>
  // stile-ok: S05 finti usati solo da questa fixture
  TQ3FakeCgameClipMap = class(TInterfacedObject, IQ3HostClipMap)
  strict private
    FLoads: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ALoads: TStrings);
    /// <inheritdoc/>
    function GetModel: IQ3CollisionModel;
    /// <inheritdoc/>
    function GetName: AnsiString;
    /// <inheritdoc/>
    procedure Load(const AName: AnsiString);
    /// <inheritdoc/>
    procedure SetModel(const AModel: IQ3CollisionModel; const AName: AnsiString);
  end;

  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ClientGame = class
  strict private
    FConsole: TQ3Console;
    FState: TQ3ClientState;
    FStateKeeper: IQ3HostClientState;
    FCalls: TStringList;
    FLoads: TStringList;
    FHost: IQvmHost;
    FGame: IQ3ClientGame;
    FReply: Integer;
    procedure GiveGamestate(const AServerInfo: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure StartDovrebbeCaricareLaMappaDelServerInfoEFareCgInit;
    [Test]
    procedure LHostDiCgameDovrebbeServireStatoCollisioneERenderer;
    [Test]
    procedure SenzaMapnameStartDovrebbeSollevare;
    [Test]
    procedure DrawSenzaStartNonDovrebbeChiamareCgame;
    [Test]
    procedure DrawDovrebbePassareIlTempoDellUltimoSnapshot;
    [Test]
    procedure DrawConUnServerTimeDovrebbePassareQuello;
    [Test]
    procedure StopDovrebbeFareCgShutdownUnaVoltaSola;
    [Test]
    procedure UnSecondoStartDovrebbeSpegnereIlCgamePrecedente;
    [Test]
    procedure OgniGamestateDovrebbeAumentareIlContatore;
    [Test]
    procedure SenzaStatoIlCostruttoreDovrebbeSollevare;
    [Test]
    procedure GliEventiSenzaCgameNonDovrebberoFareNulla;
    [Test]
    procedure GliEventiDovrebberoChiamareLeVociDiCgame;
    [Test]
    procedure ConsoleCommandSenzaCgameDovrebbeDareFalso;
    [Test]
    procedure ConsoleCommandDovrebbeChiamareCgConsoleCommandEDareLaRisposta;
    [Test]
    procedure IBersagliDellaChatSenzaCgameDovrebberoEssereMenoUno;
    [Test]
    procedure IBersagliDellaChatDovrebberoChiederliACgame;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.Types, DelphiDoom.Q3Host.Opcodes,
  DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.ClientRecordingRenderer;

procedure TTestQ3ClientGame.GliEventiSenzaCgameNonDovrebberoFareNulla;
var
  LInput: IQ3ClientGameInput;
begin
  Assert.IsTrue(Supports(FGame, IQ3ClientGameInput, LInput));
  LInput.KeyEvent(13, True);
  LInput.MouseEvent(1, 2);
  LInput.StopEventHandling;
  Assert.AreEqual<Integer>(0, FCalls.Count);
end;

procedure TTestQ3ClientGame.GliEventiDovrebberoChiamareLeVociDiCgame;
var
  LInput: IQ3ClientGameInput;
begin
  GiveGamestate('\mapname\oa_dm1');
  FGame.Start(7);
  FCalls.Clear;
  Assert.IsTrue(Supports(FGame, IQ3ClientGameInput, LInput));
  LInput.KeyEvent(13, True);
  LInput.KeyEvent(13, False);
  LInput.MouseEvent(3, -4);
  LInput.StopEventHandling;
  Assert.AreEqual(Format('%0:d 13 1,%0:d 13 0,%1:d 3 -4,%2:d 0', [CG_KEY_EVENT, CG_MOUSE_EVENT, CG_EVENT_HANDLING]),
    string.Join(',', FCalls.ToStringArray));
end;

{ TQ3FakeCgameMachine }

constructor TQ3FakeCgameMachine.Create(const ACalls: TStrings; AReply: Integer);
begin
  inherited Create;
  FCalls := ACalls;
  FReply := AReply;
end;

function TQ3FakeCgameMachine.Call(ACommand: Integer; const AArguments: array of Integer): Integer;
var
  LText: string;
  LIndex: Integer;
begin
  LText := IntToStr(ACommand);
  for LIndex := 0 to High(AArguments) do
    LText := LText + ' ' + IntToStr(AArguments[LIndex]);
  FCalls.Add(LText);
  Result := FReply;
end;

function TQ3FakeCgameMachine.GetName: AnsiString;
begin
  Result := 'cgame';
end;

function TQ3FakeCgameMachine.GetMemory: IQvmMemory;
begin
  Result := nil;
end;

function TQ3FakeCgameMachine.GetSymbols: IQvmSymbols;
begin
  Result := nil;
end;

function TQ3FakeCgameMachine.GetInfo: TQvmInfo;
begin
  Result := Default(TQvmInfo);
end;

function TQ3FakeCgameMachine.GetInstructionCount: Integer;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetJumpTargets: TArray<Integer>;
begin
  Result := nil;
end;

function TQ3FakeCgameMachine.GetProgramStack: Integer;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetStackBottom: Integer;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetCallDepth: Integer;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetInstructionsExecuted: Int64;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetSystemCallCount: Int64;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetBreakCount: Integer;
begin
  Result := 0;
end;

function TQ3FakeCgameMachine.GetProfiling: Boolean;
begin
  Result := False;
end;

procedure TQ3FakeCgameMachine.SetProfiling(AValue: Boolean);
begin
  // nothing to profile
end;

procedure TQ3FakeCgameMachine.Restart(const AFileData: TBytes);
begin
  // no image
end;

function TQ3FakeCgameMachine.StackTrace(AProgramCounter, AProgramStack: Integer): TArray<AnsiString>;
begin
  Result := nil;
end;

{ TQ3FakeCgameClipMap }

constructor TQ3FakeCgameClipMap.Create(const ALoads: TStrings);
begin
  inherited Create;
  FLoads := ALoads;
end;

function TQ3FakeCgameClipMap.GetModel: IQ3CollisionModel;
begin
  Result := nil;
end;

function TQ3FakeCgameClipMap.GetName: AnsiString;
begin
  Result := '';
end;

procedure TQ3FakeCgameClipMap.Load(const AName: AnsiString);
begin
  FLoads.Add(string(AName));
end;

procedure TQ3FakeCgameClipMap.SetModel(const AModel: IQ3CollisionModel; const AName: AnsiString);
begin
  // the client never sets a map
end;

{ TTestQ3ClientGame }

procedure TTestQ3ClientGame.Setup;
var
  LSettings: TQ3ClientGameSettings;
  LCalls: TStringList;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FState := TQ3ClientState.Create(FConsole.Arguments);
  FStateKeeper := FState;
  FCalls := TStringList.Create;
  FLoads := TStringList.Create;
  LCalls := FCalls;
  LSettings := Default(TQ3ClientGameSettings);
  LSettings.State := FState;
  LSettings.CVars := FConsole.CVars;
  LSettings.Arguments := FConsole.Arguments;
  LSettings.Buffer := FConsole.Buffer;
  LSettings.Commands := FConsole.Commands;
  LSettings.ClipMap := TQ3FakeCgameClipMap.Create(FLoads);
  LSettings.Renderer := TQ3RecordingRenderer.Create;
  LSettings.Loader :=
    function(const AHost: IQvmHost): IQvmMachine
    begin
      FHost := AHost;
      Result := TQ3FakeCgameMachine.Create(LCalls, FReply);
    end;
  FGame := TQ3ClientGame.Create(LSettings);
end;

procedure TTestQ3ClientGame.TearDown;
begin
  FGame := nil;
  FHost := nil;
  FStateKeeper := nil;
  FConsole.Free;
  FLoads.Free;
  FCalls.Free;
end;

procedure TTestQ3ClientGame.GiveGamestate(const AServerInfo: AnsiString);
begin
  FState.ClearState;
  FState.GamestateConfigString(0, AServerInfo);
  FState.GamestateEnd(3, 0);
end;

procedure TTestQ3ClientGame.StartDovrebbeCaricareLaMappaDelServerInfoEFareCgInit;
begin
  GiveGamestate('\mapname\oa_dm1\sv_maxclients\8');
  FGame.Start(7);
  Assert.AreEqual('maps/oa_dm1.bsp', Trim(FLoads.Text));
  // CG_INIT( serverMessageSequence, lastExecutedServerCommand, clientNum )
  Assert.AreEqual(Format('%d 7 0 3', [CG_INIT]), Trim(FCalls.Text));
  Assert.IsTrue(FGame.IsRunning);
end;

procedure TTestQ3ClientGame.LHostDiCgameDovrebbeServireStatoCollisioneERenderer;
var
  LHost: IQ3SyscallHost;
begin
  GiveGamestate('\mapname\oa_dm1');
  FGame.Start(1);
  Assert.IsTrue(Supports(FHost, IQ3SyscallHost, LHost));
  Assert.IsTrue(LHost.Registry.IsRegistered(CG_GETSNAPSHOT), 'lo stato del client');
  Assert.IsTrue(LHost.Registry.IsRegistered(CG_CM_BOXTRACE), 'la collisione');
  Assert.IsTrue(LHost.Registry.IsRegistered(CG_R_RENDERSCENE), 'il renderer');
end;

procedure TTestQ3ClientGame.SenzaMapnameStartDovrebbeSollevare;
begin
  GiveGamestate('\sv_maxclients\8');
  Assert.WillRaise(
    procedure
    begin
      FGame.Start(1);
    end, EQ3HostException);
  Assert.IsFalse(FGame.IsRunning);
end;

procedure TTestQ3ClientGame.DrawSenzaStartNonDovrebbeChiamareCgame;
begin
  FGame.Draw;
  FGame.Stop;
  Assert.AreEqual<Integer>(0, FCalls.Count);
end;

procedure TTestQ3ClientGame.DrawDovrebbePassareIlTempoDellUltimoSnapshot;
var
  LSnapshot: TQ3ClientSnapshot;
begin
  GiveGamestate('\mapname\oa_dm1');
  FGame.Start(1);
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := 5;
  LSnapshot.ServerTime := 1234;
  FState.AddSnapshot(LSnapshot, nil);
  FCalls.Clear;
  FGame.Draw;
  Assert.AreEqual(Format('%d 1234 0 0', [CG_DRAW_ACTIVE_FRAME]), Trim(FCalls.Text));
end;

procedure TTestQ3ClientGame.DrawConUnServerTimeDovrebbePassareQuello;
var
  LSnapshot: TQ3ClientSnapshot;
begin
  GiveGamestate('\mapname\oa_dm1');
  FGame.Start(1);
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := 5;
  LSnapshot.ServerTime := 1234;
  FState.AddSnapshot(LSnapshot, nil);
  FState.SetServerTime(1210);
  FCalls.Clear;
  FGame.Draw;
  Assert.AreEqual(Format('%d 1210 0 0', [CG_DRAW_ACTIVE_FRAME]), Trim(FCalls.Text));
end;

procedure TTestQ3ClientGame.StopDovrebbeFareCgShutdownUnaVoltaSola;
begin
  GiveGamestate('\mapname\oa_dm1');
  FGame.Start(1);
  FCalls.Clear;
  FGame.Stop;
  FGame.Stop;
  Assert.AreEqual(IntToStr(CG_SHUTDOWN), Trim(FCalls.Text));
  Assert.IsFalse(FGame.IsRunning);
end;

procedure TTestQ3ClientGame.UnSecondoStartDovrebbeSpegnereIlCgamePrecedente;
begin
  GiveGamestate('\mapname\oa_dm1');
  FGame.Start(1);
  GiveGamestate('\mapname\oa_dm2');
  FCalls.Clear;
  FGame.Start(9);
  Assert.AreEqual<Integer>(2, FCalls.Count);
  Assert.AreEqual(IntToStr(CG_SHUTDOWN), FCalls[0]);
  Assert.AreEqual(Format('%d 9 0 3', [CG_INIT]), FCalls[1]);
  Assert.AreEqual('maps/oa_dm2.bsp', FLoads[1]);
end;

procedure TTestQ3ClientGame.OgniGamestateDovrebbeAumentareIlContatore;
begin
  Assert.AreEqual<Integer>(0, FState.GamestateCount);
  GiveGamestate('\mapname\oa_dm1');
  GiveGamestate('\mapname\oa_dm1');
  Assert.AreEqual<Integer>(2, FState.GamestateCount);
end;

procedure TTestQ3ClientGame.SenzaStatoIlCostruttoreDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ClientGame.Create(Default(TQ3ClientGameSettings)).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3ClientGame.ConsoleCommandSenzaCgameDovrebbeDareFalso;
begin
  Assert.IsFalse(FGame.ConsoleCommand);
  Assert.AreEqual<Integer>(0, FCalls.Count);
end;

procedure TTestQ3ClientGame.ConsoleCommandDovrebbeChiamareCgConsoleCommandEDareLaRisposta;
begin
  GiveGamestate('\mapname\oa_dm1');
  FReply := 1;
  FGame.Start(1);
  FCalls.Clear;
  Assert.IsTrue(FGame.ConsoleCommand);
  Assert.AreEqual(IntToStr(CG_CONSOLE_COMMAND), Trim(FCalls.Text));
end;

procedure TTestQ3ClientGame.IBersagliDellaChatSenzaCgameDovrebberoEssereMenoUno;
begin
  FReply := 5;
  Assert.AreEqual<Integer>(-1, FGame.CrosshairPlayer);
  Assert.AreEqual<Integer>(-1, FGame.LastAttacker);
  Assert.AreEqual<Integer>(0, FCalls.Count);
end;

procedure TTestQ3ClientGame.IBersagliDellaChatDovrebberoChiederliACgame;
begin
  GiveGamestate('\mapname\oa_dm1');
  FReply := 5;
  FGame.Start(1);
  FCalls.Clear;
  Assert.AreEqual<Integer>(5, FGame.CrosshairPlayer);
  Assert.AreEqual<Integer>(5, FGame.LastAttacker);
  // cgameExport_t di cg_public.h
  Assert.AreEqual('4', FCalls[0]);
  Assert.AreEqual('5', FCalls[1]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientGame);

end.
