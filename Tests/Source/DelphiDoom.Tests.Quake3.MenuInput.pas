{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the keys and mouse of the      }
{  menus. The expected calls are those of CL_KeyEvent, CL_CharEvent            }
{  (cl_keys.c) and CL_MouseEvent (cl_input.c)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MenuInput;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.Menu.Input,
  DelphiDoom.Tests.Quake3.ClientUiFake;

type
  /// <summary>The input of the game, which only writes down the events that reach it</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeGameSink = class(TInterfacedObject, IGameHostEventSink)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 la fixture e il suo finto
  TTestQ3MenuInput = class
  strict private
    FUiCalls: TStringList;
    FGameCalls: TStringList;
    FUi: TQ3FakeClientUi;
    FPhase: TQ3DummyClientPhase;
    FMenu: TQ3MenuInput;
    FKeeper: IGameHostEventSink;
    procedure Send(AKind: TGameHostEventKind; AKey: Integer; AScanCode: Integer = 0; ACharacter: Cardinal = 0);
    procedure Deliver(const AMouse: IQ3MouseLook = nil);
    function UiCalls: string;
    function GameCalls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaUiGliEventiDovrebberoPassareSubito;
    [Test]
    procedure EscInPartitaDovrebbeAprireIlMenuDiGioco;
    [Test]
    procedure EscFuoriDallaPartitaDovrebbeArrivareAlGioco;
    [Test]
    procedure EscSenzaServerDovrebbeRiaprireIlMenuPrincipale;
    [Test]
    procedure GliEventiDovrebberoAspettareLaConsegna;
    [Test]
    procedure ConIlMenuEscDovrebbeAndareAUiComeTasto;
    [Test]
    procedure ConIlMenuITastiEICaratteriNonDovrebberoArrivareAlGioco;
    [Test]
    procedure BackspaceDovrebbeDareAncheIlCarattereOtto;
    [Test]
    procedure IlTastoCheChiudeIlMenuNonDovrebbeDareIlCarattere;
    [Test]
    procedure IRilasciDovrebberoArrivareAEntrambi;
    [Test]
    procedure IlTastoDelMouseELaRotellaDovrebberoAndareAUi;
    [Test]
    procedure IlMotoDelMouseDovrebbeAndareAUiSoloColMenu;
    [Test]
    procedure PerdereIlFuocoDovrebbeRilasciareITasti;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.Q3Host.ClientUi.Intf, DelphiDoom.Tests.Quake3.UserCmdBuilder;

{ TQ3FakeGameSink }

constructor TQ3FakeGameSink.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeGameSink.Post(const AEvent: TGameHostEvent);
const
  NAMES: array[TGameHostEventKind] of string = ('quit', 'down', 'up', 'motion', 'mouse down', 'mouse up', 'wheel',
    'active', 'resize');
begin
  FCalls.Add(NAMES[AEvent.Kind] + ' ' + IntToStr(AEvent.VirtualKey));
end;

{ TTestQ3MenuInput }

procedure TTestQ3MenuInput.Setup;
var
  LUi: IQ3ClientUi;
begin
  FUiCalls := TStringList.Create;
  FGameCalls := TStringList.Create;
  FUi := TQ3FakeClientUi.Create(FUiCalls);
  LUi := FUi;
  FUi.Running := True;
  FPhase := TQ3DummyClientPhase.Playing;
  FMenu := TQ3MenuInput.Create(TQ3FakeGameSink.Create(FGameCalls),
    function: IQ3ClientUi
    begin
      Result := LUi;
    end,
    function: TQ3DummyClientPhase
    begin
      Result := FPhase;
    end);
  FKeeper := FMenu;
end;

procedure TTestQ3MenuInput.TearDown;
begin
  FKeeper := nil;
  FUiCalls.Free;
  FGameCalls.Free;
end;

procedure TTestQ3MenuInput.Send(AKind: TGameHostEventKind; AKey, AScanCode: Integer; ACharacter: Cardinal);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  LEvent.ScanCode := AScanCode;
  LEvent.Character := ACharacter;
  FKeeper.Post(LEvent);
end;

procedure TTestQ3MenuInput.Deliver(const AMouse: IQ3MouseLook);
begin
  FMenu.Deliver(AMouse);
end;

function TTestQ3MenuInput.UiCalls: string;
begin
  Result := string.Join(',', FUiCalls.ToStringArray);
end;

function TTestQ3MenuInput.GameCalls: string;
begin
  Result := string.Join(',', FGameCalls.ToStringArray);
end;

procedure TTestQ3MenuInput.SenzaUiGliEventiDovrebberoPassareSubito;
begin
  FUi.Running := False;
  Send(hekKeyDown, VK_ESCAPE);
  Assert.AreEqual('down 27', GameCalls);
  Assert.AreEqual('', UiCalls);
end;

// "escape is always handled special": without KEYCATCH_UI and with CA_ACTIVE, UIMENU_INGAME (2)
procedure TTestQ3MenuInput.EscInPartitaDovrebbeAprireIlMenuDiGioco;
begin
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Deliver;
  Assert.AreEqual('menu 2', UiCalls);
  Assert.AreEqual('', GameCalls);
end;

procedure TTestQ3MenuInput.EscFuoriDallaPartitaDovrebbeArrivareAlGioco;
begin
  FPhase := TQ3DummyClientPhase.Loading;
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Deliver;
  Assert.AreEqual('', UiCalls);
  Assert.AreEqual('down 27', GameCalls);
end;

procedure TTestQ3MenuInput.EscSenzaServerDovrebbeRiaprireIlMenuPrincipale;
begin
  FPhase := TQ3DummyClientPhase.Waiting;
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Deliver;
  Assert.AreEqual('menu 1', UiCalls);
  Assert.AreEqual('', GameCalls);
end;

procedure TTestQ3MenuInput.GliEventiDovrebberoAspettareLaConsegna;
begin
  Send(hekKeyDown, Ord('W'));
  Assert.AreEqual('', GameCalls);
  Deliver;
  Assert.AreEqual('down 87', GameCalls);
end;

// Windows gives WM_CHAR 27 too: SE_CHAR 27 | K_CHAR_FLAG while the menu stays up
procedure TTestQ3MenuInput.ConIlMenuEscDovrebbeAndareAUiComeTasto;
begin
  FUi.Active := True;
  Send(hekKeyDown, VK_ESCAPE, 1);
  Deliver;
  Assert.AreEqual('key 27 1,key 1051 1', UiCalls);
  Assert.AreEqual('', GameCalls);
end;

// WM_KEYDOWN then WM_CHAR: the key number, then the character with K_CHAR_FLAG (1024)
procedure TTestQ3MenuInput.ConIlMenuITastiEICaratteriNonDovrebberoArrivareAlGioco;
begin
  FUi.Active := True;
  Send(hekKeyDown, Ord('A'), $1E, Ord('A'));
  Send(hekKeyDown, VK_UP, $48);
  Deliver;
  Assert.AreEqual('key 97 1,key 1089 1,key 132 1', UiCalls);
  Assert.AreEqual('', GameCalls);
end;

procedure TTestQ3MenuInput.BackspaceDovrebbeDareAncheIlCarattereOtto;
begin
  FUi.Active := True;
  Send(hekKeyDown, VK_BACK, $0E);
  Deliver;
  Assert.AreEqual('key 127 1,key 1032 1', UiCalls);
end;

procedure TTestQ3MenuInput.IlTastoCheChiudeIlMenuNonDovrebbeDareIlCarattere;
begin
  FUi.Active := True;
  FUi.ClosingKey := 13;
  Send(hekKeyDown, VK_RETURN, $1C, 32);
  Deliver;
  Assert.AreEqual('key 13 1', UiCalls);
end;

// "key up events only perform actions if the game key binding is a button command": always to the bindings, and to ui
procedure TTestQ3MenuInput.IRilasciDovrebberoArrivareAEntrambi;
begin
  FUi.Active := True;
  Send(hekKeyUp, Ord('W'));
  Deliver;
  Assert.AreEqual('key 119 0', UiCalls);
  Assert.AreEqual('up 87', GameCalls);
end;

procedure TTestQ3MenuInput.IlTastoDelMouseELaRotellaDovrebberoAndareAUi;
var
  LEvent: TGameHostEvent;
begin
  FUi.Active := True;
  LEvent := TGameHostEvent.Make(hekMouseDown);
  LEvent.Button := hmbLeft;
  FKeeper.Post(LEvent);
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := -120;
  FKeeper.Post(LEvent);
  Deliver;
  // K_MOUSE1 = 178, K_MWHEELDOWN = 183
  Assert.AreEqual('key 178 1,key 183 1,key 183 0', UiCalls);
  Assert.AreEqual('', GameCalls);
end;

procedure TTestQ3MenuInput.IlMotoDelMouseDovrebbeAndareAUiSoloColMenu;
var
  LMouse: TQ3FakeMouseLook;
  LKeeper: IQ3MouseLook;
begin
  LMouse := TQ3FakeMouseLook.Create;
  LKeeper := LMouse;
  LMouse.X := 3;
  LMouse.Y := -4;
  Deliver(LKeeper);
  Assert.AreEqual('', UiCalls, 'senza menu il moto resta alla vista');
  FUi.Active := True;
  Deliver(LKeeper);
  Assert.AreEqual('mouse 3 -4', UiCalls);
end;

procedure TTestQ3MenuInput.PerdereIlFuocoDovrebbeRilasciareITasti;
var
  LEvent: TGameHostEvent;
begin
  FUi.Active := True;
  Send(hekKeyDown, VK_SHIFT, $2A);
  LEvent := TGameHostEvent.Make(hekActive);
  LEvent.Focused := False;
  FKeeper.Post(LEvent);
  Deliver;
  // K_SHIFT = 138
  Assert.AreEqual('key 138 1,key 138 0', UiCalls);
  Assert.AreEqual('active 0', GameCalls);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MenuInput);

end.
