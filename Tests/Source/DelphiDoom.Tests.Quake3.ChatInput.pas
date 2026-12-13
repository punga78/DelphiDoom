{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the chat line typed in game    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ChatInput;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.Classes, DelphiDoom.Console.Q3.Factory, DelphiDoom.GameHost.Types,
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Platform.Clipboard.Intf, DelphiDoom.Quake3.Chat.Input,
  DelphiDoom.Tests.Quake3.ConsoleInput;

type
  /// <summary>
  ///   The chain of the program: the chat, the console of the client behind it and a fake input of the game. The
  ///   expected values are the ones of Message_Key, CL_KeyEvent and Con_MessageMode_f
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ChatInput = class
  strict private
    FConsole: TQ3Console;
    FEvents: TStringList;
    FPrinted: TStringList;
    FSent: string;
    FPhase: TQ3DummyClientPhase;
    FKeys: IQ3HostKeys;
    FChat: TQ3ChatInput;
    FSink: IGameHostEventSink;
    FConsoleState: IQ3ConsoleState;
    FClipboard: TQ3FakeClipboardText;
    FClipboardKeeper: IClipboardText;
    FCrosshair: Integer;
    FAttacker: Integer;
    procedure Send(AKind: TGameHostEventKind; AKey: Integer; AScanCode: Integer = 0; ACharacter: Cardinal = 0;
      AModifiers: TGameHostModifiers = []);
    procedure Press(AKey: Integer; ACharacter: Cardinal = 0);
    procedure Write(const AText: string);
    procedure ToggleConsole;
    function Line(out AColumn: Integer): string;
    function Text: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ChiusaDovrebbeLasciarePassareTutto;
    [Test]
    procedure MessageModeDovrebbeAprireERichiusaDallaStessaChiamata;
    [Test]
    procedure MessageModeConLaChatDiSquadraApertaDovrebbeChiuderla;
    [Test]
    procedure InvioDovrebbeMandareSayEChiudere;
    [Test]
    procedure InvioNellaChatDiSquadraDovrebbeMandareSayTeam;
    [Test]
    procedure InvioSuRigaVuotaDovrebbeSoloChiudere;
    [Test]
    procedure InvioFuoriPartitaNonDovrebbeMandareNulla;
    [Test]
    procedure RiaprireDovrebbeSvuotareLaRiga;
    [Test]
    procedure EscDovrebbeAnnullareSenzaArrivareAlGiocoNemmenoRipetuto;
    [Test]
    procedure ApertaDovrebbeAssorbireTastiMouseERotellaMaNonIRilasci;
    [Test]
    procedure ITastiDiModificaDovrebberoAgireSullaRiga;
    [Test]
    procedure ApiceETildeNonDovrebberoEntrare;
    [Test]
    procedure LaRigaDovrebbeScorrereDopo30Colonne;
    [Test]
    procedure LaRigaDiSquadraDovrebbeScorrereDopo25Colonne;
    [Test]
    procedure CtrlVDovrebbeIncollareGliAppunti;
    [Test]
    procedure ConLaConsoleApertaITastiDovrebberoEssereDellaConsole;
    [Test]
    procedure EscConLaConsoleApertaDovrebbeChiuderePrimaLaChat;
    [Test]
    procedure IlFuocoPersoNonDovrebbeChiudereLaChat;
    [Test]
    procedure MessageMode3DovrebbeMandareTellAChiStaNelMirino;
    [Test]
    procedure MessageMode4DovrebbeMandareTellAChiHaColpito;
    [TestCase('nessuno', '-1,False')]
    [TestCase('primo', '0,True')]
    [TestCase('ultimo', '63,True')]
    [TestCase('oltre', '64,False')]
    procedure MessageMode3DovrebbeAprireSoloConUnClientValido(APlayer: Integer; AOpens: Boolean);
    [Test]
    procedure UnBersaglioNonValidoDovrebbeLasciareLaChatDiSquadra;
    [Test]
    procedure UnBersaglioNonValidoDovrebbeTogliereIlDestinatarioAllaRigaAperta;
    [Test]
    procedure MessageMode3ConLaChatApertaDovrebbeChiuderla;
    [Test]
    procedure MessageModeDopoMessageMode3DovrebbeTornareATutti;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.ClientKeys,
  DelphiDoom.Quake3.Console.Input;

{ TTestQ3ChatInput }

procedure TTestQ3ChatInput.Setup;
var
  LNeighbour: TQ3FakeConsoleNeighbour;
  LNeighbourSink: IGameHostEventSink;
  LConsoleInput: TQ3ConsoleInput;
  LPhase: TFunc<TQ3DummyClientPhase>;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FEvents := TStringList.Create;
  FPrinted := TStringList.Create;
  FSent := '';
  FPhase := TQ3DummyClientPhase.Playing;
  FKeys := TQ3ClientKeys.Create(nil);
  FClipboard := TQ3FakeClipboardText.Create;
  FClipboardKeeper := FClipboard;
  LPhase :=
    function: TQ3DummyClientPhase
    begin
      Result := FPhase;
    end;
  LNeighbour := TQ3FakeConsoleNeighbour.Create(FEvents, FPrinted);
  LNeighbourSink := LNeighbour;
  LConsoleInput := TQ3ConsoleInput.Create(LNeighbourSink, FConsole.Buffer, LNeighbour, LPhase);
  FConsoleState := LConsoleInput;
  FChat := TQ3ChatInput.Create(LConsoleInput, FKeys, FConsoleState, LPhase,
    procedure(AText: AnsiString)
    begin
      FSent := FSent + string(AText);
    end, FClipboardKeeper,
    function: Integer
    begin
      Result := FCrosshair;
    end,
    function: Integer
    begin
      Result := FAttacker;
    end);
  FSink := FChat;
end;

procedure TTestQ3ChatInput.TearDown;
begin
  FSink := nil;
  FConsoleState := nil;
  FKeys := nil;
  FClipboardKeeper := nil;
  FConsole.Free;
  FEvents.Free;
  FPrinted.Free;
end;

procedure TTestQ3ChatInput.Send(AKind: TGameHostEventKind; AKey, AScanCode: Integer; ACharacter: Cardinal;
  AModifiers: TGameHostModifiers);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  LEvent.ScanCode := AScanCode;
  LEvent.Character := ACharacter;
  LEvent.Modifiers := AModifiers;
  FSink.Post(LEvent);
end;

procedure TTestQ3ChatInput.Press(AKey: Integer; ACharacter: Cardinal);
begin
  Send(hekKeyDown, AKey, 0, ACharacter);
  Send(hekKeyUp, AKey);
end;

procedure TTestQ3ChatInput.Write(const AText: string);
var
  LChar: Char;
begin
  for LChar in AText do
    Press(Ord(UpCase(LChar)), Ord(LChar));
end;

procedure TTestQ3ChatInput.ToggleConsole;
begin
  Send(hekKeyDown, VK_OEM_5, Q3_SCAN_CONSOLE, Ord('\'));
  Send(hekKeyUp, VK_OEM_5, Q3_SCAN_CONSOLE);
end;

function TTestQ3ChatInput.Line(out AColumn: Integer): string;
begin
  Result := string(FChat.VisibleText(AColumn));
end;

function TTestQ3ChatInput.Text: string;
var
  LColumn: Integer;
begin
  Result := Line(LColumn);
end;

procedure TTestQ3ChatInput.ChiusaDovrebbeLasciarePassareTutto;
begin
  Send(hekKeyDown, Ord('W'), $11, Ord('w'));
  Send(hekMouseDown, 0);
  Send(hekMouseWheel, 0);
  Send(hekKeyDown, VK_ESCAPE, 1);
  Assert.IsFalse(FChat.IsActive);
  Assert.AreEqual<Integer>(4, FEvents.Count);
  Assert.AreEqual('', Text);
end;

procedure TTestQ3ChatInput.MessageModeDovrebbeAprireERichiusaDallaStessaChiamata;
begin
  FChat.MessageMode;
  Assert.IsTrue(FChat.IsActive);
  Assert.IsFalse(FChat.IsTeam);
  // KEYCATCH_MESSAGE, which cgame reads
  Assert.AreEqual<Integer>(4, FKeys.GetCatcher);
  FChat.MessageMode;
  Assert.IsFalse(FChat.IsActive);
  Assert.AreEqual<Integer>(0, FKeys.GetCatcher);
end;

procedure TTestQ3ChatInput.MessageModeConLaChatDiSquadraApertaDovrebbeChiuderla;
begin
  FChat.MessageModeTeam;
  Assert.IsTrue(FChat.IsTeam);
  FChat.MessageMode;
  Assert.IsFalse(FChat.IsActive);
end;

procedure TTestQ3ChatInput.InvioDovrebbeMandareSayEChiudere;
begin
  FChat.MessageMode;
  Write('ciao a "tutti"');
  Press(VK_RETURN, 13);
  Assert.AreEqual('say "ciao a "tutti""'#10, FSent);
  Assert.IsFalse(FChat.IsActive);
  Assert.AreEqual('', Text);
  Assert.AreEqual<Integer>(0, FPrinted.Count, 'non passa dalla console');
  Assert.AreEqual('', string(FConsole.Buffer.Pending));
end;

procedure TTestQ3ChatInput.InvioNellaChatDiSquadraDovrebbeMandareSayTeam;
begin
  FChat.MessageModeTeam;
  Write('qui');
  Press(VK_RETURN, 13);
  Assert.AreEqual('say_team "qui"'#10, FSent);
end;

procedure TTestQ3ChatInput.InvioSuRigaVuotaDovrebbeSoloChiudere;
begin
  FChat.MessageMode;
  Press(VK_RETURN, 13);
  Assert.AreEqual('', FSent);
  Assert.IsFalse(FChat.IsActive);
end;

procedure TTestQ3ChatInput.InvioFuoriPartitaNonDovrebbeMandareNulla;
begin
  FPhase := TQ3DummyClientPhase.Connecting;
  FChat.MessageMode;
  Write('x');
  Press(VK_RETURN, 13);
  Assert.AreEqual('', FSent);
  Assert.IsFalse(FChat.IsActive);
end;

procedure TTestQ3ChatInput.RiaprireDovrebbeSvuotareLaRiga;
begin
  FChat.MessageMode;
  Write('abc');
  FChat.MessageMode;
  FChat.MessageMode;
  Assert.AreEqual('', Text);
end;

procedure TTestQ3ChatInput.EscDovrebbeAnnullareSenzaArrivareAlGiocoNemmenoRipetuto;
begin
  FChat.MessageMode;
  Write('abc');
  FEvents.Clear;
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Assert.IsFalse(FChat.IsActive);
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Assert.AreEqual<Integer>(0, FEvents.Count, 'la ripetizione fermerebbe il programma');
  Send(hekKeyUp, VK_ESCAPE, 1);
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Assert.AreEqual<Integer>(2, FEvents.Count, 'rilasciato, Esc torna del gioco');
  Assert.AreEqual('', FSent);
end;

procedure TTestQ3ChatInput.ApertaDovrebbeAssorbireTastiMouseERotellaMaNonIRilasci;
begin
  FChat.MessageMode;
  FEvents.Clear;
  Send(hekKeyDown, Ord('W'), $11, Ord('w'));
  Send(hekMouseDown, 0);
  Send(hekMouseWheel, 0);
  Assert.AreEqual<Integer>(0, FEvents.Count);
  Send(hekKeyUp, Ord('W'));
  Send(hekMouseUp, 0);
  Assert.AreEqual<Integer>(2, FEvents.Count);
end;

procedure TTestQ3ChatInput.ITastiDiModificaDovrebberoAgireSullaRiga;
begin
  FChat.MessageMode;
  Write('ac');
  Press(VK_LEFT);
  Write('bb');
  Press(VK_BACK, 8);
  Press(VK_HOME);
  Press(VK_DELETE);
  Press(VK_END);
  Write('d');
  Press(VK_UP);
  Press(VK_TAB, 9);
  Assert.AreEqual('bcd', Text);
end;

procedure TTestQ3ChatInput.ApiceETildeNonDovrebberoEntrare;
begin
  FChat.MessageMode;
  Write('a`~b');
  Assert.AreEqual('ab', Text);
end;

// chatField.widthInChars = 30: with 35 typed the line starts at the seventh character
procedure TTestQ3ChatInput.LaRigaDovrebbeScorrereDopo30Colonne;
var
  LColumn: Integer;
begin
  FChat.MessageMode;
  Write('abcdefghijklmnopqrstuvwxyz012345678');
  Assert.AreEqual('ghijklmnopqrstuvwxyz012345678', Line(LColumn));
  Assert.AreEqual(29, LColumn);
end;

procedure TTestQ3ChatInput.LaRigaDiSquadraDovrebbeScorrereDopo25Colonne;
var
  LColumn: Integer;
begin
  FChat.MessageModeTeam;
  Write('abcdefghijklmnopqrstuvwxyz0123');
  Assert.AreEqual('ghijklmnopqrstuvwxyz0123', Line(LColumn));
  Assert.AreEqual(24, LColumn);
end;

procedure TTestQ3ChatInput.CtrlVDovrebbeIncollareGliAppunti;
begin
  FClipboard.Text := 'incollato'#13#10'no';
  FChat.MessageMode;
  Send(hekKeyDown, Ord('V'), 0, 22, [hmControl]);
  Assert.AreEqual('incollato', Text);
end;

// KEYCATCH_CONSOLE comes before KEYCATCH_MESSAGE, and the console key before both
procedure TTestQ3ChatInput.ConLaConsoleApertaITastiDovrebberoEssereDellaConsole;
begin
  FChat.MessageMode;
  Write('ab');
  ToggleConsole;
  Assert.IsTrue(FConsoleState.IsOpen);
  Write('zz');
  Send(hekMouseDown, 0);
  Assert.AreEqual('ab', Text);
  ToggleConsole;
  Assert.IsFalse(FConsoleState.IsOpen);
  Assert.IsTrue(FChat.IsActive, 'la console non chiude la chat');
  Write('c');
  Assert.AreEqual('abc', Text);
end;

procedure TTestQ3ChatInput.EscConLaConsoleApertaDovrebbeChiuderePrimaLaChat;
begin
  ToggleConsole;
  FChat.MessageMode;
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Send(hekKeyDown, VK_ESCAPE, 1, 27);
  Assert.IsFalse(FChat.IsActive);
  Assert.IsTrue(FConsoleState.IsOpen, 'ne'' Esc ne'' la sua ripetizione arrivano alla console');
  Send(hekKeyUp, VK_ESCAPE, 1);
  Press(VK_ESCAPE, 27);
  Assert.IsFalse(FConsoleState.IsOpen);
end;

procedure TTestQ3ChatInput.IlFuocoPersoNonDovrebbeChiudereLaChat;
var
  LEvent: TGameHostEvent;
begin
  FChat.MessageMode;
  FEvents.Clear;
  LEvent := TGameHostEvent.Make(hekActive);
  LEvent.Focused := False;
  FSink.Post(LEvent);
  Assert.IsTrue(FChat.IsActive);
  Assert.AreEqual<Integer>(1, FEvents.Count);
end;

procedure TTestQ3ChatInput.MessageMode3DovrebbeMandareTellAChiStaNelMirino;
begin
  FCrosshair := 3;
  FAttacker := 7;
  FChat.MessageModeCrosshair;
  Assert.IsTrue(FChat.IsActive);
  // il prompt resta "say:"
  Assert.IsFalse(FChat.IsTeam);
  Write('ciao');
  Press(VK_RETURN, 13);
  Assert.AreEqual('tell 3 "ciao"'#10, FSent);
  Assert.IsFalse(FChat.IsActive);
end;

procedure TTestQ3ChatInput.MessageMode4DovrebbeMandareTellAChiHaColpito;
begin
  FCrosshair := 3;
  FAttacker := 7;
  FChat.MessageModeAttacker;
  Write('ahi');
  Press(VK_RETURN, 13);
  Assert.AreEqual('tell 7 "ahi"'#10, FSent);
end;

procedure TTestQ3ChatInput.MessageMode3DovrebbeAprireSoloConUnClientValido(APlayer: Integer; AOpens: Boolean);
begin
  FCrosshair := APlayer;
  FChat.MessageModeCrosshair;
  Assert.AreEqual(AOpens, FChat.IsActive);
end;

procedure TTestQ3ChatInput.UnBersaglioNonValidoDovrebbeLasciareLaChatDiSquadra;
begin
  FChat.MessageModeTeam;
  Write('qui');
  FCrosshair := -1;
  FChat.MessageModeCrosshair;
  Assert.IsTrue(FChat.IsActive);
  Assert.IsTrue(FChat.IsTeam);
  Assert.AreEqual('qui', Text);
  Press(VK_RETURN, 13);
  Assert.AreEqual('say_team "qui"'#10, FSent);
end;

procedure TTestQ3ChatInput.UnBersaglioNonValidoDovrebbeTogliereIlDestinatarioAllaRigaAperta;
begin
  FCrosshair := 3;
  FChat.MessageModeCrosshair;
  Write('a');
  FAttacker := -1;
  FChat.MessageModeAttacker;
  Press(VK_RETURN, 13);
  Assert.AreEqual('say "a"'#10, FSent);
end;

procedure TTestQ3ChatInput.MessageMode3ConLaChatApertaDovrebbeChiuderla;
begin
  FChat.MessageMode;
  FCrosshair := 2;
  FChat.MessageModeCrosshair;
  Assert.IsFalse(FChat.IsActive);
end;

procedure TTestQ3ChatInput.MessageModeDopoMessageMode3DovrebbeTornareATutti;
begin
  FCrosshair := 3;
  FChat.MessageModeCrosshair;
  Press(VK_ESCAPE, 27);
  FChat.MessageMode;
  Write('b');
  Press(VK_RETURN, 13);
  Assert.AreEqual('say "b"'#10, FSent);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ChatInput);

end.
