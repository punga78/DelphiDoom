{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the keys and mouse of cgame.   }
{  The expected calls are those of CL_KeyEvent (cl_keys.c) and CL_MouseEvent   }
{  (cl_input.c)                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.CgameInput;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Quake3.Cgame.Input,
  DelphiDoom.Quake3.Menu.Intf, DelphiDoom.Quake3.Menu.Input, DelphiDoom.Tests.Quake3.ClientUiFake,
  DelphiDoom.Tests.Quake3.UserCmdBuilder;

type
  /// <summary>A cgame that writes down the events it is given</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeCgameEvents = class(TInterfacedObject, IQ3ClientGameInput)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure KeyEvent(AKey: Integer; ADown: Boolean);
    /// <inheritdoc/>
    procedure MouseEvent(ADeltaX, ADeltaY: Integer);
    /// <inheritdoc/>
    procedure StopEventHandling;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 la fixture e il suo finto
  TTestQ3CgameInput = class
  strict private
    FCgameCalls: TStringList;
    FGameCalls: TStringList;
    FCgame: IQ3ClientGameInput;
    FKeys: IQ3HostKeys;
    FInput: TQ3CgameInput;
    FSink: IGameHostEventSink;
    FCatcher: IQ3CgameCatcher;
    procedure Send(AKind: TGameHostEventKind; AKey: Integer);
    procedure Button(AKind: TGameHostEventKind);
    function CgameCalls: string;
    function GameCalls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaKeycatchGliEventiDovrebberoAndareAlGioco;
    [Test]
    procedure ConKeycatchLePressioniDovrebberoAndareSoloACgame;
    [Test]
    procedure IRilasciDovrebberoArrivareAEntrambi;
    [Test]
    procedure ColMenuDiUiCgameNonDovrebbeRicevereNulla;
    [Test]
    procedure SenzaCgameGliEventiDovrebberoAndareAlGioco;
    [Test]
    procedure EscDovrebbeTogliereIlBitEDirloACgame;
    [Test]
    procedure ButtoniERotellaDovrebberoAndareACgame;
    [Test]
    procedure IlMotoDelMouseDovrebbeAndareACgame;
    [Test]
    procedure EscInPartitaNonDovrebbeAprireIlMenuSeCgamePrende;
    [Test]
    procedure IlComandoDovrebbeDireCheSiParla;
    [Test]
    procedure SenzaDipendenzeNonDovrebbeNascere;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.Q3Host.ClientKeys, DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Q3Host.ClientUi.Intf, DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Input.Intf,
  DelphiDoom.Net.Q3.Types, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.Input.KeyNumbers, DelphiDoom.Quake3.Input.UserCmdBuilder, DelphiDoom.Quake3.Input.CenterViewCommand,
  DelphiDoom.Tests.Quake3.InputRig, DelphiDoom.Tests.Quake3.MenuInput;

const
  // usercmd buttons: BUTTON_TALK
  BUTTON_TALK = 2;

{ TQ3FakeCgameEvents }

constructor TQ3FakeCgameEvents.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeCgameEvents.KeyEvent(AKey: Integer; ADown: Boolean);
begin
  FCalls.Add(Format('key %d %d', [AKey, Ord(ADown)]));
end;

procedure TQ3FakeCgameEvents.MouseEvent(ADeltaX, ADeltaY: Integer);
begin
  FCalls.Add(Format('mouse %d %d', [ADeltaX, ADeltaY]));
end;

procedure TQ3FakeCgameEvents.StopEventHandling;
begin
  FCalls.Add('stop');
end;

{ TTestQ3CgameInput }

procedure TTestQ3CgameInput.Setup;
var
  LCgame: IQ3ClientGameInput;
begin
  FCgameCalls := TStringList.Create;
  FGameCalls := TStringList.Create;
  FCgame := TQ3FakeCgameEvents.Create(FCgameCalls);
  FKeys := TQ3ClientKeys.Create(nil);
  FKeys.SetCatcher(Q3_KEYCATCH_CGAME);
  LCgame := FCgame;
  FInput := TQ3CgameInput.Create(TQ3FakeGameSink.Create(FGameCalls),
    function: IQ3ClientGameInput
    begin
      Result := LCgame;
    end, FKeys);
  FSink := FInput;
  FCatcher := FInput;
end;

procedure TTestQ3CgameInput.TearDown;
begin
  FCatcher := nil;
  FSink := nil;
  FKeys := nil;
  FCgame := nil;
  FCgameCalls.Free;
  FGameCalls.Free;
end;

procedure TTestQ3CgameInput.Send(AKind: TGameHostEventKind; AKey: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  FSink.Post(LEvent);
end;

procedure TTestQ3CgameInput.Button(AKind: TGameHostEventKind);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.Button := hmbLeft;
  FSink.Post(LEvent);
end;

function TTestQ3CgameInput.CgameCalls: string;
begin
  Result := string.Join(',', FCgameCalls.ToStringArray);
end;

function TTestQ3CgameInput.GameCalls: string;
begin
  Result := string.Join(',', FGameCalls.ToStringArray);
end;

procedure TTestQ3CgameInput.SenzaKeycatchGliEventiDovrebberoAndareAlGioco;
begin
  FKeys.SetCatcher(0);
  Send(hekKeyDown, Ord('W'));
  Send(hekKeyUp, Ord('W'));
  Assert.AreEqual('', CgameCalls);
  Assert.AreEqual('down 87,up 87', GameCalls);
  Assert.IsFalse(FCatcher.IsCatching);
end;

procedure TTestQ3CgameInput.ConKeycatchLePressioniDovrebberoAndareSoloACgame;
begin
  Send(hekKeyDown, Ord('W'));
  Assert.AreEqual(Format('key %d 1', [Ord('w')]), CgameCalls);
  Assert.AreEqual('', GameCalls);
  Assert.IsTrue(FCatcher.IsCatching);
end;

procedure TTestQ3CgameInput.IRilasciDovrebberoArrivareAEntrambi;
begin
  Send(hekKeyUp, Ord('W'));
  Assert.AreEqual(Format('key %d 0', [Ord('w')]), CgameCalls);
  Assert.AreEqual('up 87', GameCalls);
end;

procedure TTestQ3CgameInput.ColMenuDiUiCgameNonDovrebbeRicevereNulla;
begin
  FKeys.SetCatcher(Q3_KEYCATCH_CGAME or Q3_KEYCATCH_UI);
  Send(hekKeyDown, Ord('W'));
  Assert.AreEqual('', CgameCalls);
  Assert.AreEqual('down 87', GameCalls);
  Assert.IsFalse(FCatcher.IsCatching);
end;

procedure TTestQ3CgameInput.SenzaCgameGliEventiDovrebberoAndareAlGioco;
var
  LInput: IGameHostEventSink;
  LEvent: TGameHostEvent;
begin
  LInput := TQ3CgameInput.Create(TQ3FakeGameSink.Create(FGameCalls),
    function: IQ3ClientGameInput
    begin
      Result := nil;
    end, FKeys);
  LEvent := TGameHostEvent.Make(hekKeyDown);
  LEvent.VirtualKey := VK_ESCAPE;
  LInput.Post(LEvent);
  Assert.AreEqual('down 27', GameCalls);
  Assert.AreEqual<Integer>(Q3_KEYCATCH_CGAME, FKeys.GetCatcher);
end;

procedure TTestQ3CgameInput.EscDovrebbeTogliereIlBitEDirloACgame;
begin
  FKeys.SetCatcher(Q3_KEYCATCH_CGAME or Q3_KEYCATCH_UI);
  Send(hekKeyDown, VK_ESCAPE);
  Assert.AreEqual('stop', CgameCalls);
  Assert.AreEqual('', GameCalls);
  Assert.AreEqual<Integer>(Q3_KEYCATCH_UI, FKeys.GetCatcher);
end;

procedure TTestQ3CgameInput.ButtoniERotellaDovrebberoAndareACgame;
var
  LEvent: TGameHostEvent;
begin
  Button(hekMouseDown);
  Button(hekMouseUp);
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := -120;
  FSink.Post(LEvent);
  Assert.AreEqual(Format('key %0:d 1,key %0:d 0,key %1:d 1,key %1:d 0',
    [TQ3KeyNumbers.OfButton(hmbLeft), TQ3KeyNumbers.WHEEL_DOWN]), CgameCalls);
end;

procedure TTestQ3CgameInput.IlMotoDelMouseDovrebbeAndareACgame;
var
  LMouse: TQ3FakeMouseLook;
  LKeeper: IQ3MouseLook;
begin
  LMouse := TQ3FakeMouseLook.Create;
  LKeeper := LMouse;
  LMouse.X := 3;
  LMouse.Y := -4;
  FCatcher.MoveMouse(LKeeper);
  Assert.AreEqual('mouse 3 -4', CgameCalls);
  FKeys.SetCatcher(0);
  LMouse.X := 9;
  FCatcher.MoveMouse(LKeeper);
  Assert.AreEqual('mouse 3 -4', CgameCalls);
end;

procedure TTestQ3CgameInput.EscInPartitaNonDovrebbeAprireIlMenuSeCgamePrende;
var
  LUiCalls: TStringList;
  LFakeUi: TQ3FakeClientUi;
  LUi: IQ3ClientUi;
  LMenu: TQ3MenuInput;
  LKeeper: IGameHostEventSink;
  LMouse: TQ3FakeMouseLook;
  LMouseKeeper: IQ3MouseLook;
  LEvent: TGameHostEvent;
begin
  LUiCalls := TStringList.Create;
  try
    LFakeUi := TQ3FakeClientUi.Create(LUiCalls);
    LUi := LFakeUi;
    LFakeUi.Running := True;
    LMenu := TQ3MenuInput.Create(FSink,
      function: IQ3ClientUi
      begin
        Result := LUi;
      end,
      function: TQ3DummyClientPhase
      begin
        Result := TQ3DummyClientPhase.Playing;
      end, nil, nil, nil, FCatcher);
    LKeeper := LMenu;
    LMouse := TQ3FakeMouseLook.Create;
    LMouseKeeper := LMouse;
    LMouse.X := 1;
    LEvent := TGameHostEvent.Make(hekKeyDown);
    LEvent.VirtualKey := VK_ESCAPE;
    LKeeper.Post(LEvent);
    LMenu.Deliver(LMouseKeeper);
    Assert.AreEqual('mouse 1 0,stop', CgameCalls);
    Assert.AreEqual('', string.Join(',', LUiCalls.ToStringArray));
    // the second Esc finds cgame without the keys: the menu of the game opens
    LKeeper.Post(LEvent);
    LMenu.Deliver(LMouseKeeper);
    Assert.IsTrue(LUiCalls.Count > 0);
    LKeeper := nil;
  finally
    LUi := nil;
    LUiCalls.Free;
  end;
end;

procedure TTestQ3CgameInput.IlComandoDovrebbeDireCheSiParla;
var
  LRig: TQ3InputRig;
  LSource: IQ3UserCmdSource;
  LContext: TQ3CommandContext;
  LMouse: TQ3FakeMouseLook;
  LRaw: TQ3HostUserCmd;
  LCommand: TQ3UserCmd;
begin
  LRig := TQ3InputRig.Create;
  try
    LRig.Startup;
    LMouse := TQ3FakeMouseLook.Create;
    LMouse.X := 100;
    LSource := TQ3UserCmdBuilder.Create(LRig.State, LRig.Buttons, LMouse, nil, nil, nil, nil, nil, FCatcher);
    LContext := Default(TQ3CommandContext);
    LContext.Milliseconds := 50;
    LContext.Sensitivity := 1;
    LContext.Gamestate := 1;
    LRaw := LSource.CreateCommand(LContext);
    Move(LRaw, LCommand, SizeOf(LCommand));
    Assert.AreEqual<Integer>(BUTTON_TALK, LCommand.Buttons);
    Assert.AreEqual<Integer>(0, LCommand.Angles[1], 'il mouse e'' di cgame');
    LSource := nil;
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3CgameInput.SenzaDipendenzeNonDovrebbeNascere;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3CgameInput.Create(nil, nil, nil).Free;
    end, EArgumentNilException);
end;

end.
