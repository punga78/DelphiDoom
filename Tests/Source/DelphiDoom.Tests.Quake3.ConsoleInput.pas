{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the keys of the client console}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleInput;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.Classes, DelphiDoom.Console.Q3.Factory, DelphiDoom.GameHost.Types,
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Platform.Clipboard.Intf,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>The input of the game and the console output: they only write down what comes</summary>
  TQ3FakeConsoleNeighbour = class(TInterfacedObject, IGameHostEventSink, IQ3HostConsole)
  strict private
    FEvents: TStrings;
    FPrinted: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const AEvents, APrinted: TStrings);
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
    /// <inheritdoc/>
    procedure Print(const AText: AnsiString);
  end;

  /// <summary>Notify lines that count how often they are cleared</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3CountingConsoleNotify = class(TInterfacedObject, IQ3ConsoleNotify)
  public
    /// <summary>The calls of ClearNotify</summary>
    Clears: Integer;
    /// <inheritdoc/>
    procedure ClearNotify;
  end;

  /// <summary>The view of the printed text: it writes down what it is asked</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleScrolling = class(TInterfacedObject, IQ3ConsoleScrolling)
  public
    /// <summary>One letter for each call: u, d, t, b</summary>
    Calls: string;
    /// <inheritdoc/>
    procedure PageUp;
    /// <inheritdoc/>
    procedure PageDown;
    /// <inheritdoc/>
    procedure ScrollTop;
    /// <inheritdoc/>
    procedure ScrollBottom;
  end;

  /// <summary>A completer that writes down the line it gets and answers with a fixed one</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleCompleter = class(TInterfacedObject, IQ3ConsoleCompleter)
  public
    /// <summary>The text of each call, each followed by "|"</summary>
    Seen: string;
    /// <inheritdoc/>
    procedure Complete(var AState: TQ3ConsoleFieldState);
  end;

  /// <summary>A clipboard in memory: the one of the machine is never read</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeClipboardText = class(TInterfacedObject, IClipboardText)
  public
    /// <summary>What is in the clipboard; empty: there is no text</summary>
    Text: AnsiString;
    /// <summary>How often it has been read</summary>
    Reads: Integer;
    /// <inheritdoc/>
    function TryGetText(out AText: AnsiString): Boolean;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3ConsoleInput = class
  strict private
    FConsole: TQ3Console;
    FEvents: TStringList;
    FPrinted: TStringList;
    FPhase: TQ3DummyClientPhase;
    FSink: IGameHostEventSink;
    FLine: IQ3ConsoleLine;
    FNotify: TQ3CountingConsoleNotify;
    FNotifyKeeper: IQ3ConsoleNotify;
    FScrolling: TQ3FakeConsoleScrolling;
    FScrollingKeeper: IQ3ConsoleScrolling;
    FCompleter: TQ3FakeConsoleCompleter;
    FCompleterKeeper: IQ3ConsoleCompleter;
    FClipboard: TQ3FakeClipboardText;
    FClipboardKeeper: IClipboardText;
    procedure Turn(ADelta: Integer; AModifiers: TGameHostModifiers = []);
    procedure Chord(AKey: Integer; AModifiers: TGameHostModifiers);
    procedure Enter(const AText: string);
    procedure Send(AKind: TGameHostEventKind; AKey: Integer; AScanCode: Integer = 0; ACharacter: Cardinal = 0);
    procedure Toggle;
    procedure Press(AKey: Integer; ACharacter: Cardinal = 0);
    procedure Write(const AText: string);
    function Line: string;
    function Pending: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ChiusaDovrebbeLasciarePassareTutto;
    [Test]
    procedure IlTastoSottoEscDovrebbeAprireEChiudereSenzaScrivere;
    [Test]
    procedure IlTastoTenutoNonDovrebbeAprireEChiudereAOgniRipetizione;
    [Test]
    procedure ApertaDovrebbeAssorbireTastiMouseERotellaMaNonIRilasci;
    [Test]
    procedure RiaprireDovrebbeSvuotareLaRiga;
    [Test]
    procedure ILaTastieraDovrebbeScrivereEModificareLaRiga;
    [Test]
    procedure ApiceETildeNonDovrebberoEntrare;
    [Test]
    procedure UnTastoTenutoDovrebbeScrivereAOgniRipetizione;
    [Test]
    procedure EscDovrebbeChiudereSenzaArrivareAlGioco;
    [Test]
    procedure InvioConBarraDovrebbeDareUnComando;
    [Test]
    procedure InvioSenzaBarraInPartitaDovrebbeDareUnSay;
    [Test]
    procedure InvioSenzaBarraFuoriPartitaDovrebbeDareUnComando;
    [Test]
    procedure InvioSuRigaVuotaNonDovrebbeEseguireNulla;
    [Test]
    procedure AprireEChiudereDovrebbeTogliereLeNotifiche;
    [Test]
    procedure FrecciaSuEGiuDovrebberoScorrereLoStorico;
    [Test]
    procedure CtrlPECtrlNELaRotellaConMaiuscDovrebberoScorrereLoStorico;
    [Test]
    procedure LaRigaRichiamataDovrebbeAvereLaBarraMessaDavantiEPotersiRieseguire;
    [Test]
    procedure UnaRigaVuotaInPartitaNonDovrebbeEntrareNelloStorico;
    [Test]
    procedure LoStoricoDovrebbeRestareDopoAverChiusoLaConsole;
    [Test]
    procedure PagSuPagGiuERotellaDovrebberoScorrereIlTesto;
    [Test]
    procedure CtrlHomeECtrlFineDovrebberoAndareAgliEstremi;
    [Test]
    procedure ChiusaPagSuNonDovrebbeScorrere;
    [Test]
    procedure TabDovrebbeMettereNellaRigaQuelloCheDaIlCompletamento;
    [Test]
    procedure ChiusaTabDovrebbeAndareAlGioco;
    [Test]
    procedure CtrlLDovrebbeAccodareClearSenzaToccareLaRiga;
    [Test]
    procedure LaLDaSolaEConAltGrNonDovrebbeAccodareClear;
    [Test]
    procedure CtrlVDovrebbeIncollareGliAppunti;
    [Test]
    procedure MaiuscInsDovrebbeIncollareEInsDaSoloNo;
    [Test]
    procedure VDaSolaConAltGrOAConsoleChiusaNonDovrebbeLeggereGliAppunti;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.Console.Input;

const
  SCAN_BELOW_ESCAPE = $29;

{ TQ3FakeConsoleNeighbour }

constructor TQ3FakeConsoleNeighbour.Create(const AEvents, APrinted: TStrings);
begin
  inherited Create;
  FEvents := AEvents;
  FPrinted := APrinted;
end;

procedure TQ3FakeConsoleNeighbour.Post(const AEvent: TGameHostEvent);
begin
  FEvents.Add(IntToStr(Ord(AEvent.Kind)) + ':' + IntToStr(AEvent.VirtualKey));
end;

procedure TQ3FakeConsoleNeighbour.Print(const AText: AnsiString);
begin
  FPrinted.Add(Trim(string(AText)));
end;

{ TQ3CountingConsoleNotify }

procedure TQ3CountingConsoleNotify.ClearNotify;
begin
  Inc(Clears);
end;

{ TQ3FakeConsoleScrolling }

procedure TQ3FakeConsoleScrolling.PageUp;
begin
  Calls := Calls + 'u';
end;

procedure TQ3FakeConsoleScrolling.PageDown;
begin
  Calls := Calls + 'd';
end;

procedure TQ3FakeConsoleScrolling.ScrollTop;
begin
  Calls := Calls + 't';
end;

procedure TQ3FakeConsoleScrolling.ScrollBottom;
begin
  Calls := Calls + 'b';
end;

{ TQ3FakeConsoleCompleter }

procedure TQ3FakeConsoleCompleter.Complete(var AState: TQ3ConsoleFieldState);
begin
  Seen := Seen + string(AState.Text) + '|';
  AState.Text := '\cvarlist ';
  AState.Cursor := Length(AState.Text);
end;

{ TQ3FakeClipboardText }

function TQ3FakeClipboardText.TryGetText(out AText: AnsiString): Boolean;
begin
  Inc(Reads);
  AText := Text;
  Result := Text <> '';
end;

{ TTestQ3ConsoleInput }

procedure TTestQ3ConsoleInput.Setup;
var
  LNeighbour: TQ3FakeConsoleNeighbour;
  LInput: TQ3ConsoleInput;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FEvents := TStringList.Create;
  FPrinted := TStringList.Create;
  FPhase := TQ3DummyClientPhase.Playing;
  LNeighbour := TQ3FakeConsoleNeighbour.Create(FEvents, FPrinted);
  FNotify := TQ3CountingConsoleNotify.Create;
  FNotifyKeeper := FNotify;
  FScrolling := TQ3FakeConsoleScrolling.Create;
  FScrollingKeeper := FScrolling;
  FCompleter := TQ3FakeConsoleCompleter.Create;
  FCompleterKeeper := FCompleter;
  FClipboard := TQ3FakeClipboardText.Create;
  FClipboardKeeper := FClipboard;
  LInput := TQ3ConsoleInput.Create(LNeighbour, FConsole.Buffer, LNeighbour,
    function: TQ3DummyClientPhase
    begin
      Result := FPhase;
    end, FNotifyKeeper, FScrollingKeeper, FCompleterKeeper, FClipboardKeeper);
  FSink := LInput;
  FLine := LInput;
end;

procedure TTestQ3ConsoleInput.TearDown;
begin
  FSink := nil;
  FLine := nil;
  FConsole.Free;
  FEvents.Free;
  FPrinted.Free;
end;

procedure TTestQ3ConsoleInput.Send(AKind: TGameHostEventKind; AKey, AScanCode: Integer; ACharacter: Cardinal);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  LEvent.ScanCode := AScanCode;
  LEvent.Character := ACharacter;
  FSink.Post(LEvent);
end;

procedure TTestQ3ConsoleInput.Toggle;
begin
  // the Italian keyboard: the key types a backslash
  Send(hekKeyDown, VK_OEM_5, SCAN_BELOW_ESCAPE, Ord('\'));
  Send(hekKeyUp, VK_OEM_5, SCAN_BELOW_ESCAPE);
end;

procedure TTestQ3ConsoleInput.Press(AKey: Integer; ACharacter: Cardinal);
begin
  Send(hekKeyDown, AKey, 0, ACharacter);
  Send(hekKeyUp, AKey);
end;

procedure TTestQ3ConsoleInput.Write(const AText: string);
var
  LChar: Char;
begin
  for LChar in AText do
    Press(Ord(UpCase(LChar)), Ord(LChar));
end;

procedure TTestQ3ConsoleInput.Turn(ADelta: Integer; AModifiers: TGameHostModifiers);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := ADelta;
  LEvent.Modifiers := AModifiers;
  FSink.Post(LEvent);
end;

procedure TTestQ3ConsoleInput.Chord(AKey: Integer; AModifiers: TGameHostModifiers);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekKeyDown);
  LEvent.VirtualKey := AKey;
  LEvent.Modifiers := AModifiers;
  FSink.Post(LEvent);
  Send(hekKeyUp, AKey);
end;

procedure TTestQ3ConsoleInput.Enter(const AText: string);
begin
  Write(AText);
  Press(VK_RETURN);
end;

function TTestQ3ConsoleInput.Line: string;
var
  LColumn: Integer;
begin
  Result := string(FLine.VisibleText(LColumn));
end;

function TTestQ3ConsoleInput.Pending: string;
begin
  Result := string(FConsole.Buffer.Pending);
end;

procedure TTestQ3ConsoleInput.ChiusaDovrebbeLasciarePassareTutto;
begin
  Send(hekKeyDown, Ord('W'), $11, Ord('w'));
  Send(hekMouseDown, 0);
  Send(hekMouseWheel, 0);
  Send(hekKeyDown, VK_ESCAPE, 1);
  Assert.IsFalse(FLine.IsOpen);
  Assert.AreEqual<Integer>(4, FEvents.Count);
  Assert.AreEqual('', Line);
end;

procedure TTestQ3ConsoleInput.IlTastoSottoEscDovrebbeAprireEChiudereSenzaScrivere;
begin
  Toggle;
  Assert.IsTrue(FLine.IsOpen);
  Assert.AreEqual('', Line);
  Toggle;
  Assert.IsFalse(FLine.IsOpen);
end;

procedure TTestQ3ConsoleInput.IlTastoTenutoNonDovrebbeAprireEChiudereAOgniRipetizione;
begin
  Send(hekKeyDown, VK_OEM_5, SCAN_BELOW_ESCAPE);
  Send(hekKeyDown, VK_OEM_5, SCAN_BELOW_ESCAPE);
  Assert.IsTrue(FLine.IsOpen);
end;

procedure TTestQ3ConsoleInput.ApertaDovrebbeAssorbireTastiMouseERotellaMaNonIRilasci;
begin
  Toggle;
  FEvents.Clear;
  Send(hekKeyDown, Ord('W'), $11, Ord('w'));
  Send(hekMouseDown, 0);
  Send(hekMouseWheel, 0);
  Assert.AreEqual<Integer>(0, FEvents.Count);
  Send(hekKeyUp, Ord('W'));
  Send(hekMouseUp, 0);
  Assert.AreEqual<Integer>(2, FEvents.Count);
end;

procedure TTestQ3ConsoleInput.RiaprireDovrebbeSvuotareLaRiga;
begin
  Toggle;
  Write('abc');
  Toggle;
  Toggle;
  Assert.AreEqual('', Line);
end;

procedure TTestQ3ConsoleInput.ILaTastieraDovrebbeScrivereEModificareLaRiga;
begin
  Toggle;
  Write('ac');
  Press(VK_LEFT);
  Write('bb');
  Press(VK_BACK);
  Press(VK_HOME);
  Press(VK_DELETE);
  Press(VK_END);
  Write('d');
  Assert.AreEqual('bcd', Line);
end;

procedure TTestQ3ConsoleInput.ApiceETildeNonDovrebberoEntrare;
begin
  Toggle;
  Press(Ord('A'), Ord('`'));
  Press(Ord('B'), Ord('~'));
  Press(Ord('C'), $20AC);
  Assert.AreEqual('', Line);
end;

procedure TTestQ3ConsoleInput.EscDovrebbeChiudereSenzaArrivareAlGioco;
begin
  Toggle;
  FEvents.Clear;
  Send(hekKeyDown, VK_ESCAPE, 1);
  // the repeat of the same press
  Send(hekKeyDown, VK_ESCAPE, 1);
  Assert.IsFalse(FLine.IsOpen);
  Assert.AreEqual<Integer>(0, FEvents.Count);
  Send(hekKeyUp, VK_ESCAPE, 1);
  Send(hekKeyDown, VK_ESCAPE, 1);
  Assert.AreEqual<Integer>(2, FEvents.Count, 'il rilascio e la pressione nuova');
end;

procedure TTestQ3ConsoleInput.InvioConBarraDovrebbeDareUnComando;
begin
  Toggle;
  Write('/kill');
  Press(VK_RETURN);
  Write('\say ciao');
  Press(VK_RETURN);
  Assert.AreEqual('kill'#10'say ciao'#10, Pending);
  Assert.AreEqual(']/kill', FPrinted[0]);
  Assert.AreEqual('', Line);
  Assert.IsTrue(FLine.IsOpen, 'la console resta aperta');
end;

procedure TTestQ3ConsoleInput.InvioSenzaBarraInPartitaDovrebbeDareUnSay;
begin
  Toggle;
  Write('ciao');
  Press(VK_RETURN);
  Assert.AreEqual('cmd say ciao'#10, Pending);
end;

procedure TTestQ3ConsoleInput.InvioSenzaBarraFuoriPartitaDovrebbeDareUnComando;
begin
  FPhase := TQ3DummyClientPhase.Loading;
  Toggle;
  Write('kill');
  Press(VK_RETURN);
  Assert.AreEqual('kill'#10, Pending);
  Assert.AreEqual(']\kill', FPrinted[0]);
end;

procedure TTestQ3ConsoleInput.InvioSuRigaVuotaNonDovrebbeEseguireNulla;
begin
  Toggle;
  Press(VK_RETURN);
  Assert.AreEqual('', Pending);
  Assert.AreEqual(']', FPrinted[0]);
end;

procedure TTestQ3ConsoleInput.UnTastoTenutoDovrebbeScrivereAOgniRipetizione;
begin
  Toggle;
  Send(hekKeyDown, Ord('A'), 0, Ord('a'));
  Send(hekKeyDown, Ord('A'), 0, Ord('a'));
  Assert.AreEqual('aa', Line);
end;

procedure TTestQ3ConsoleInput.AprireEChiudereDovrebbeTogliereLeNotifiche;
begin
  Toggle;
  Assert.AreEqual<Integer>(1, FNotify.Clears);
  Press(VK_ESCAPE);
  Assert.AreEqual<Integer>(2, FNotify.Clears);
end;

procedure TTestQ3ConsoleInput.FrecciaSuEGiuDovrebberoScorrereLoStorico;
begin
  Toggle;
  Enter('/uno');
  Enter('/due');
  Press(VK_UP);
  Assert.AreEqual('/due', Line);
  Press(VK_UP);
  Assert.AreEqual('/uno', Line);
  Press(VK_UP);
  Assert.AreEqual('/uno', Line, 'sulla piu'' vecchia resta');
  Press(VK_DOWN);
  Assert.AreEqual('/due', Line);
  Press(VK_DOWN);
  Assert.AreEqual('', Line);
  Write('x');
  Press(VK_DOWN);
  Assert.AreEqual('x', Line, 'oltre la piu'' nuova la riga non cambia');
end;

procedure TTestQ3ConsoleInput.CtrlPECtrlNELaRotellaConMaiuscDovrebberoScorrereLoStorico;
begin
  Toggle;
  Enter('/uno');
  Chord(Ord('P'), [hmControl]);
  Assert.AreEqual('/uno', Line);
  Chord(Ord('N'), [hmControl]);
  Assert.AreEqual('', Line);
  Turn(120, [hmShift]);
  Assert.AreEqual('/uno', Line);
  Turn(-120, [hmShift]);
  Assert.AreEqual('', Line);
  Assert.AreEqual('', FScrolling.Calls);
end;

procedure TTestQ3ConsoleInput.LaRigaRichiamataDovrebbeAvereLaBarraMessaDavantiEPotersiRieseguire;
var
  LColumn: Integer;
begin
  FPhase := TQ3DummyClientPhase.Loading;
  Toggle;
  Write('kill');
  Press(VK_LEFT);
  Press(VK_RETURN);
  Press(VK_UP);
  Assert.AreEqual('\kill', Line);
  FLine.VisibleText(LColumn);
  Assert.AreEqual<Integer>(4, LColumn, 'il cursore dov''era, spostato dalla barra');
  Press(VK_RETURN);
  Assert.AreEqual('kill'#10'kill'#10, Pending);
end;

procedure TTestQ3ConsoleInput.UnaRigaVuotaInPartitaNonDovrebbeEntrareNelloStorico;
begin
  Toggle;
  Enter('ciao');
  Press(VK_RETURN);
  Press(VK_UP);
  Assert.AreEqual('ciao', Line);
end;

procedure TTestQ3ConsoleInput.LoStoricoDovrebbeRestareDopoAverChiusoLaConsole;
begin
  Toggle;
  Enter('/uno');
  Toggle;
  Toggle;
  Press(VK_UP);
  Assert.AreEqual('/uno', Line);
end;

procedure TTestQ3ConsoleInput.PagSuPagGiuERotellaDovrebberoScorrereIlTesto;
begin
  Toggle;
  FEvents.Clear;
  Press(VK_PRIOR);
  Press(VK_NEXT);
  Turn(120);
  Turn(-120);
  Turn(0);
  Assert.AreEqual('udud', FScrolling.Calls);
  FScrolling.Calls := '';
  Turn(120, [hmControl]);
  Turn(-120, [hmControl]);
  Assert.AreEqual('uuuddd', FScrolling.Calls);
  // to the game go the releases only
  Assert.AreEqual<Integer>(2, FEvents.Count);
end;

procedure TTestQ3ConsoleInput.CtrlHomeECtrlFineDovrebberoAndareAgliEstremi;
begin
  Toggle;
  Write('ab');
  Chord(VK_HOME, [hmControl]);
  Chord(VK_END, [hmControl]);
  Assert.AreEqual('tb', FScrolling.Calls);
  // the line is not touched: the cursor stays at the end
  Write('c');
  Assert.AreEqual('abc', Line);
end;

procedure TTestQ3ConsoleInput.ChiusaPagSuNonDovrebbeScorrere;
begin
  Press(VK_PRIOR);
  Turn(120);
  Assert.AreEqual('', FScrolling.Calls);
  Assert.AreEqual<Integer>(3, FEvents.Count);
end;

procedure TTestQ3ConsoleInput.TabDovrebbeMettereNellaRigaQuelloCheDaIlCompletamento;
var
  LColumn: Integer;
begin
  Toggle;
  FEvents.Clear;
  Write('cvarl');
  Press(VK_TAB, 9);
  Assert.AreEqual('cvarl|', FCompleter.Seen);
  Assert.AreEqual('\cvarlist ', Line);
  FLine.VisibleText(LColumn);
  Assert.AreEqual<Integer>(10, LColumn);
  // al gioco vanno solo i rilasci delle cinque lettere e di Tab
  Assert.AreEqual<Integer>(6, FEvents.Count);
  Assert.AreEqual('', Pending);
end;

procedure TTestQ3ConsoleInput.ChiusaTabDovrebbeAndareAlGioco;
begin
  Press(VK_TAB, 9);
  Assert.AreEqual('', FCompleter.Seen);
  Assert.AreEqual<Integer>(2, FEvents.Count);
end;

procedure TTestQ3ConsoleInput.CtrlLDovrebbeAccodareClearSenzaToccareLaRiga;
begin
  Toggle;
  Write('ab');
  Chord(Ord('L'), [hmControl]);
  Assert.AreEqual('clear'#10, Pending);
  Assert.AreEqual('ab', Line);
  Assert.AreEqual<Integer>(0, FPrinted.Count);
end;

procedure TTestQ3ConsoleInput.LaLDaSolaEConAltGrNonDovrebbeAccodareClear;
begin
  Toggle;
  Write('l');
  Chord(Ord('L'), [hmControl, hmAlt]);
  Assert.AreEqual('', Pending);
  Assert.AreEqual('l', Line);
end;

procedure TTestQ3ConsoleInput.CtrlVDovrebbeIncollareGliAppunti;
begin
  Toggle;
  Write('/');
  FClipboard.Text := 'say ciao'#13#10'quit';
  Chord(Ord('V'), [hmControl]);
  Assert.AreEqual('/say ciao', Line);
  Assert.AreEqual('', Pending, 'incollare non esegue');
  Press(VK_RETURN);
  Assert.AreEqual('say ciao'#10, Pending);
end;

procedure TTestQ3ConsoleInput.MaiuscInsDovrebbeIncollareEInsDaSoloNo;
begin
  Toggle;
  FClipboard.Text := 'ab';
  Press(VK_INSERT);
  Assert.AreEqual('', Line);
  Chord(VK_INSERT, [hmShift]);
  Assert.AreEqual('ab', Line);
end;

procedure TTestQ3ConsoleInput.VDaSolaConAltGrOAConsoleChiusaNonDovrebbeLeggereGliAppunti;
begin
  FClipboard.Text := 'zz';
  Chord(Ord('V'), [hmControl]);
  Toggle;
  Press(Ord('V'), Ord('v'));
  Chord(Ord('V'), [hmControl, hmAlt]);
  Assert.AreEqual<Integer>(0, FClipboard.Reads);
  Assert.AreEqual('v', Line);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleInput);

end.
