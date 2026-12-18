{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - when the cgame of the client   }
{  starts and draws, with a client game that records                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ClientGameDriver;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientGame.Intf,
  DelphiDoom.Quake3.ClientGameDriver, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Quake3.LocalGame.Intf,
  DelphiDoom.Console.Q3.Intf;

type
  /// <summary>A client game that only writes down what it is asked</summary>
  TQ3FakeClientGame = class(TInterfacedObject, IQ3ClientGame)
  strict private
    FCalls: TStrings;
    FRunning: Boolean;
    FFailsDrawing: Boolean;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings; AFailsDrawing: Boolean = False);
    /// <inheritdoc/>
    procedure Start(AServerMessageNumber: Integer);
    /// <inheritdoc/>
    procedure Draw;
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    function ConsoleCommand: Boolean;
    /// <inheritdoc/>
    function CrosshairPlayer: Integer;
    /// <inheritdoc/>
    function LastAttacker: Integer;
    /// <inheritdoc/>
    function IsRunning: Boolean;
  end;

  /// <summary>The frames of a renderer that only writes down what it is asked</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeRenderFrames = class(TInterfacedObject, IQ3RenderFrames)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure BeginFrame;
    /// <inheritdoc/>
    procedure EndFrame(const ALabel: string);
    /// <inheritdoc/>
    procedure AbortFrame;
    /// <inheritdoc/>
    function Totals: TQ3RenderTotals;
  end;

  /// <summary>An overlay that only writes down that it was drawn</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleOverlay = class(TInterfacedObject, IQ3ConsoleOverlay)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure Draw;
  end;

  /// <summary>Notify lines that only write down that they were cleared</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleNotify = class(TInterfacedObject, IQ3ConsoleNotify)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure ClearNotify;
  end;

  /// <summary>A client sound that only writes down what the driver asks</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeClientSound = class(TInterfacedObject, IQ3ClientSound)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    function GetHost: IQ3HostSound;
    /// <inheritdoc/>
    procedure BeginLevel;
    /// <inheritdoc/>
    procedure Update;
    /// <inheritdoc/>
    procedure Shutdown;
    /// <inheritdoc/>
    function Startup: Boolean;
  end;

  /// <summary>A local game that is where the test says</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeLocalGame = class(TInterfacedObject, IQ3LocalGame)
  public
    /// <summary>The answer of Situation</summary>
    Place: TQ3Situation;
    /// <inheritdoc/>
    function Situation: TQ3Situation;
    /// <inheritdoc/>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <inheritdoc/>
    procedure Frame;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3ClientGameDriver = class
  strict private
    FConsole: TQ3Console;
    FState: TQ3ClientState;
    FStateKeeper: IQ3HostClientState;
    FCalls: TStringList;
    FDriver: TQ3ClientGameDriver;
    procedure GiveGamestate;
    procedure GiveSnapshot(ANumber: Integer);
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaGamestateNonDovrebbeFareNulla;
    [Test]
    procedure SenzaPartitaDovrebbeAprireIlMenuPrincipaleEDisegnarloAOgniGiro;
    [Test]
    procedure UnMenuPrincipaleChiusoDovrebbeRiaprirsi;
    [Test]
    procedure DuranteIlCaricamentoDovrebbeDisegnareLaConnessione;
    [Test]
    procedure IlGamestateDovrebbeAvviareCgameUnaVolta;
    [Test]
    procedure OgniSnapshotNuovoDovrebbeEssereDisegnatoUnaVolta;
    [Test]
    procedure ConUnServerTimeDovrebbeDisegnareAOgniGiro;
    [Test]
    procedure UnNuovoGamestateDovrebbeRiavviareCgame;
    [Test]
    procedure IlDisegnoDovrebbeStareDentroUnFrameDelRenderer;
    [Test]
    procedure UnDisegnoCheFallisceDovrebbeAnnullareIlFrame;
    [Test]
    procedure LaConsoleDovrebbeEssereDisegnataSopraCgameNelloStessoFrame;
    [Test]
    procedure LeNotificheDovrebberoSparireDopoLAvvioDiCgame;
    [Test]
    procedure IlSuonoDovrebbeRicominciarePrimaDiCgameAOgniGamestate;
    [Test]
    procedure IMenuDovrebberoPartirePrimaDiCgame;
    [Test]
    procedure ConIlMenuOgniGiroDovrebbeDisegnareGiocoMenuEConsole;
    [Test]
    procedure UnMenuCheCopreNonDovrebbeDisegnareCgame;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.ClientUi.Intf,
  DelphiDoom.Tests.Quake3.ClientUiFake;

{ TQ3FakeClientGame }

constructor TQ3FakeClientGame.Create(const ACalls: TStrings; AFailsDrawing: Boolean);
begin
  inherited Create;
  FCalls := ACalls;
  FFailsDrawing := AFailsDrawing;
end;

procedure TQ3FakeClientGame.Start(AServerMessageNumber: Integer);
begin
  FCalls.Add('start ' + IntToStr(AServerMessageNumber));
  FRunning := True;
end;

procedure TQ3FakeClientGame.Draw;
begin
  FCalls.Add('draw');
  if FFailsDrawing then
    raise EAbort.Create('draw');
end;

procedure TQ3FakeClientGame.Stop;
begin
  FCalls.Add('stop');
  FRunning := False;
end;

function TQ3FakeClientGame.ConsoleCommand: Boolean;
begin
  FCalls.Add('command');
  Result := False;
end;

function TQ3FakeClientGame.CrosshairPlayer: Integer;
begin
  Result := -1;
end;

function TQ3FakeClientGame.LastAttacker: Integer;
begin
  Result := -1;
end;

function TQ3FakeClientGame.IsRunning: Boolean;
begin
  Result := FRunning;
end;

{ TQ3FakeRenderFrames }

constructor TQ3FakeRenderFrames.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeRenderFrames.BeginFrame;
begin
  FCalls.Add('begin');
end;

procedure TQ3FakeRenderFrames.EndFrame(const ALabel: string);
begin
  FCalls.Add('end ' + ALabel);
end;

procedure TQ3FakeRenderFrames.AbortFrame;
begin
  FCalls.Add('abort');
end;

function TQ3FakeRenderFrames.Totals: TQ3RenderTotals;
begin
  Result := Default(TQ3RenderTotals);
end;

{ TQ3FakeConsoleOverlay }

constructor TQ3FakeConsoleOverlay.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeConsoleOverlay.Draw;
begin
  FCalls.Add('console');
end;

{ TQ3FakeConsoleNotify }

constructor TQ3FakeConsoleNotify.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeConsoleNotify.ClearNotify;
begin
  FCalls.Add('clear');
end;

{ TQ3FakeClientSound }

constructor TQ3FakeClientSound.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TQ3FakeClientSound.GetHost: IQ3HostSound;
begin
  Result := nil;
end;

procedure TQ3FakeClientSound.BeginLevel;
begin
  FCalls.Add('sound');
end;

procedure TQ3FakeClientSound.Update;
begin
  FCalls.Add('update');
end;

procedure TQ3FakeClientSound.Shutdown;
begin
  FCalls.Add('shutdown');
end;

function TQ3FakeClientSound.Startup: Boolean;
begin
  FCalls.Add('startup');
  Result := True;
end;

{ TQ3FakeLocalGame }

function TQ3FakeLocalGame.Situation: TQ3Situation;
begin
  Result := Place;
end;

procedure TQ3FakeLocalGame.Register(const ACommands: IQ3CommandRegistry);
begin
end;

procedure TQ3FakeLocalGame.Frame;
begin
end;

{ TTestQ3ClientGameDriver }

procedure TTestQ3ClientGameDriver.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FState := TQ3ClientState.Create(FConsole.Arguments);
  FStateKeeper := FState;
  FCalls := TStringList.Create;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls));
end;

procedure TTestQ3ClientGameDriver.TearDown;
begin
  FDriver.Free;
  FStateKeeper := nil;
  FConsole.Free;
  FCalls.Free;
end;

procedure TTestQ3ClientGameDriver.GiveGamestate;
begin
  FState.ClearState;
  FState.GamestateConfigString(0, '\mapname\oa_dm1');
  FState.GamestateEnd(0, 0);
end;

procedure TTestQ3ClientGameDriver.GiveSnapshot(ANumber: Integer);
var
  LSnapshot: TQ3ClientSnapshot;
begin
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := ANumber;
  LSnapshot.ServerTime := ANumber * 50;
  FState.AddSnapshot(LSnapshot, nil);
end;

function TTestQ3ClientGameDriver.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3ClientGameDriver.SenzaGamestateNonDovrebbeFareNulla;
begin
  FDriver.Update(1);
  Assert.AreEqual('', Calls);
end;

procedure TTestQ3ClientGameDriver.SenzaPartitaDovrebbeAprireIlMenuPrincipaleEDisegnarloAOgniGiro;
var
  LGame: TQ3FakeLocalGame;
begin
  LGame := TQ3FakeLocalGame.Create;
  LGame.Place := TQ3Situation.Disconnected;
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil,
    TQ3FakeConsoleOverlay.Create(FCalls), nil, nil, TQ3FakeClientUi.Create(FCalls), LGame);
  FDriver.Update(0);
  FDriver.Update(0);
  Assert.AreEqual('ui start 0,menu 1,refresh,console,refresh,console', Calls);
  Assert.AreEqual<Integer>(0, FDriver.Draws, 'il menu non e'' un fotogramma di cgame');
end;

procedure TTestQ3ClientGameDriver.UnMenuPrincipaleChiusoDovrebbeRiaprirsi;
var
  LGame: TQ3FakeLocalGame;
  LUi: TQ3FakeClientUi;
begin
  LGame := TQ3FakeLocalGame.Create;
  LGame.Place := TQ3Situation.Disconnected;
  LUi := TQ3FakeClientUi.Create(FCalls);
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil, nil, nil, nil, LUi, LGame);
  FDriver.Update(0);
  LUi.Active := False;
  FCalls.Clear;
  FDriver.Update(0);
  Assert.AreEqual('menu 1,refresh', Calls);
end;

procedure TTestQ3ClientGameDriver.DuranteIlCaricamentoDovrebbeDisegnareLaConnessione;
var
  LGame: TQ3FakeLocalGame;
  LUi: TQ3FakeClientUi;
begin
  LGame := TQ3FakeLocalGame.Create;
  LGame.Place := TQ3Situation.Connecting;
  LUi := TQ3FakeClientUi.Create(FCalls);
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil, nil, nil, nil, LUi, LGame);
  // ui non gira ancora (+map all'avvio): non si disegna nulla
  FDriver.Update(0);
  Assert.AreEqual('', Calls);
  LUi.Running := True;
  FDriver.Update(0);
  Assert.AreEqual('connect 0', Calls);
end;

procedure TTestQ3ClientGameDriver.IlGamestateDovrebbeAvviareCgameUnaVolta;
begin
  GiveGamestate;
  FDriver.Update(4);
  FDriver.Update(5);
  Assert.AreEqual('start 4', Calls, 'senza snapshot non si disegna');
  Assert.AreEqual<Integer>(1, FDriver.Starts);
end;

procedure TTestQ3ClientGameDriver.ConUnServerTimeDovrebbeDisegnareAOgniGiro;
begin
  GiveGamestate;
  GiveSnapshot(1);
  FDriver.Update(1);
  Assert.AreEqual<Integer>(1, FDriver.Draws);
  // a server across the network: the time runs between the snapshots and every frame is drawn
  FState.SetServerTime(60);
  FDriver.Update(1);
  FDriver.Update(1);
  Assert.AreEqual<Integer>(3, FDriver.Draws);
end;

procedure TTestQ3ClientGameDriver.OgniSnapshotNuovoDovrebbeEssereDisegnatoUnaVolta;
begin
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  FDriver.Update(5);
  GiveSnapshot(6);
  FDriver.Update(6);
  Assert.AreEqual('start 4,draw,draw', Calls);
  Assert.AreEqual<Integer>(2, FDriver.Draws);
end;

procedure TTestQ3ClientGameDriver.UnNuovoGamestateDovrebbeRiavviareCgame;
begin
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  GiveGamestate;
  FDriver.Update(8);
  // il numero dello snapshot ricomincia: lo stesso 5 si ridisegna
  GiveSnapshot(5);
  FDriver.Update(9);
  Assert.AreEqual('start 4,draw,start 8,draw', Calls);
  Assert.AreEqual<Integer>(2, FDriver.Starts);
end;

procedure TTestQ3ClientGameDriver.IlDisegnoDovrebbeStareDentroUnFrameDelRenderer;
begin
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), TQ3FakeRenderFrames.Create(FCalls));
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  FDriver.Update(5);
  Assert.AreEqual('start 4,begin,draw,end 5', Calls);
end;

procedure TTestQ3ClientGameDriver.UnDisegnoCheFallisceDovrebbeAnnullareIlFrame;
begin
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls, True),
    TQ3FakeRenderFrames.Create(FCalls));
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  Assert.WillRaise(
    procedure
    begin
      FDriver.Update(5);
    end, EAbort);
  Assert.AreEqual('start 4,begin,draw,abort', Calls);
end;

procedure TTestQ3ClientGameDriver.LaConsoleDovrebbeEssereDisegnataSopraCgameNelloStessoFrame;
begin
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls),
    TQ3FakeRenderFrames.Create(FCalls), TQ3FakeConsoleOverlay.Create(FCalls));
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  Assert.AreEqual('start 4,begin,draw,console,end 5', Calls);
end;

procedure TTestQ3ClientGameDriver.LeNotificheDovrebberoSparireDopoLAvvioDiCgame;
begin
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil, nil,
    TQ3FakeConsoleNotify.Create(FCalls));
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  Assert.AreEqual('start 4,clear,draw', Calls);
end;

procedure TTestQ3ClientGameDriver.IlSuonoDovrebbeRicominciarePrimaDiCgameAOgniGamestate;
begin
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil, nil, nil,
    TQ3FakeClientSound.Create(FCalls));
  GiveGamestate;
  FDriver.Update(4);
  FDriver.Update(5);
  GiveGamestate;
  FDriver.Update(8);
  Assert.AreEqual('sound,start 4,sound,start 8', Calls);
end;

procedure TTestQ3ClientGameDriver.IMenuDovrebberoPartirePrimaDiCgame;
begin
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil, nil, nil, nil,
    TQ3FakeClientUi.Create(FCalls));
  GiveGamestate;
  FDriver.Update(4);
  Assert.AreEqual('ui start 1,start 4', Calls);
end;

// a paused game sends no snapshot: the menu moves all the same
procedure TTestQ3ClientGameDriver.ConIlMenuOgniGiroDovrebbeDisegnareGiocoMenuEConsole;
var
  LUi: TQ3FakeClientUi;
begin
  LUi := TQ3FakeClientUi.Create(FCalls);
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil,
    TQ3FakeConsoleOverlay.Create(FCalls), nil, nil, LUi);
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  FCalls.Clear;
  LUi.Active := True;
  FDriver.Update(5);
  FDriver.Update(5);
  Assert.AreEqual('draw,refresh,console,draw,refresh,console', Calls);
end;

procedure TTestQ3ClientGameDriver.UnMenuCheCopreNonDovrebbeDisegnareCgame;
var
  LUi: TQ3FakeClientUi;
begin
  LUi := TQ3FakeClientUi.Create(FCalls);
  FDriver.Free;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), nil, nil, nil, nil, LUi);
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FCalls.Clear;
  LUi.Active := True;
  LUi.Fullscreen := True;
  FDriver.Update(5);
  Assert.AreEqual('refresh', Calls);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientGameDriver);

end.
