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
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Console.Intf;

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
  LInput := TQ3ConsoleInput.Create(LNeighbour, FConsole.Buffer, LNeighbour,
    function: TQ3DummyClientPhase
    begin
      Result := FPhase;
    end, FNotifyKeeper);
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

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleInput);

end.
