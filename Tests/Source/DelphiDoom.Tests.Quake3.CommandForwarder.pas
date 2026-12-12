{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the commands the client sends  }
{  to the server                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.CommandForwarder;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory, DelphiDoom.Q3Host.Intf,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.CommandForwarder;

type
  /// <summary>A console of the host that only writes down the lines</summary>
  TQ3FakeForwardPrint = class(TInterfacedObject, IQ3HostConsole)
  strict private
    FLines: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ALines: TStrings);
    /// <inheritdoc/>
    procedure Print(const AText: AnsiString);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3CommandForwarder = class
  strict private
    FConsole: TQ3Console;
    FPrinted: TStringList;
    FSent: TStringList;
    FPhase: TQ3DummyClientPhase;
    FForwarder: IQ3CommandForwarder;
    procedure Forward(const AText: AnsiString);
    procedure ForwardArguments(const AText: AnsiString);
    function Sent: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnComandoSenzaArgomentiDovrebbeAndareColSoloNome;
    [Test]
    procedure UnComandoConArgomentiDovrebbeAndareConLaRigaIntera;
    [Test]
    procedure IlRilascioDiUnTastoDovrebbeEssereIgnorato;
    [Test]
    procedure UnComandoConIlPiuDovrebbeEssereSconosciuto;
    [Test]
    procedure PrimaDellaConnessioneDovrebbeEssereSconosciuto;
    [Test]
    procedure DuranteIlCaricamentoIlComandoDovrebbePartire;
    [Test]
    procedure CmdDovrebbeMandareSoloGliArgomenti;
    [Test]
    procedure CmdFuoriDalGiocoDovrebbeDireCheNonEConnesso;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter;

{ TQ3FakeForwardPrint }

constructor TQ3FakeForwardPrint.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TQ3FakeForwardPrint.Print(const AText: AnsiString);
begin
  FLines.Add(Trim(string(AText)));
end;

{ TTestQ3CommandForwarder }

procedure TTestQ3CommandForwarder.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FPrinted := TStringList.Create;
  FSent := TStringList.Create;
  FPhase := TQ3DummyClientPhase.Playing;
  FForwarder := TQ3CommandForwarder.Create(FConsole.Arguments, TQ3FakeForwardPrint.Create(FPrinted),
    function: TQ3DummyClientPhase
    begin
      Result := FPhase;
    end,
    procedure(AText: AnsiString)
    begin
      FSent.Add(string(AText));
    end);
end;

procedure TTestQ3CommandForwarder.TearDown;
begin
  FForwarder := nil;
  FConsole.Free;
  FSent.Free;
  FPrinted.Free;
end;

procedure TTestQ3CommandForwarder.Forward(const AText: AnsiString);
begin
  // as Cmd_ExecuteString leaves it: the line is tokenized
  FConsole.Arguments.Tokenize(AText);
  FForwarder.Forward(AText);
end;

procedure TTestQ3CommandForwarder.ForwardArguments(const AText: AnsiString);
begin
  FConsole.Arguments.Tokenize(AText);
  FForwarder.ForwardArguments;
end;

function TTestQ3CommandForwarder.Sent: string;
begin
  Result := string.Join(',', FSent.ToStringArray);
end;

procedure TTestQ3CommandForwarder.UnComandoSenzaArgomentiDovrebbeAndareColSoloNome;
begin
  Forward('kill   ');
  Assert.AreEqual('kill', Sent);
end;

procedure TTestQ3CommandForwarder.UnComandoConArgomentiDovrebbeAndareConLaRigaIntera;
begin
  Forward('say "hello there"');
  Assert.AreEqual('say "hello there"', Sent);
end;

procedure TTestQ3CommandForwarder.IlRilascioDiUnTastoDovrebbeEssereIgnorato;
begin
  Forward('-attack');
  Assert.AreEqual('', Sent);
  Assert.AreEqual<Integer>(0, FPrinted.Count);
end;

procedure TTestQ3CommandForwarder.UnComandoConIlPiuDovrebbeEssereSconosciuto;
begin
  Forward('+scores');
  Assert.AreEqual('', Sent);
  Assert.AreEqual('Unknown command "+scores"', Trim(FPrinted.Text));
end;

procedure TTestQ3CommandForwarder.PrimaDellaConnessioneDovrebbeEssereSconosciuto;
begin
  FPhase := TQ3DummyClientPhase.Connecting;
  Forward('kill');
  Assert.AreEqual('', Sent);
  Assert.AreEqual('Unknown command "kill"', Trim(FPrinted.Text));
end;

procedure TTestQ3CommandForwarder.DuranteIlCaricamentoIlComandoDovrebbePartire;
begin
  FPhase := TQ3DummyClientPhase.Loading;
  Forward('team s');
  Assert.AreEqual('team s', Sent);
end;

procedure TTestQ3CommandForwarder.CmdDovrebbeMandareSoloGliArgomenti;
begin
  ForwardArguments('cmd give all');
  ForwardArguments('cmd');
  Assert.AreEqual('give all', Sent);
end;

procedure TTestQ3CommandForwarder.CmdFuoriDalGiocoDovrebbeDireCheNonEConnesso;
begin
  FPhase := TQ3DummyClientPhase.Loading;
  ForwardArguments('cmd give all');
  Assert.AreEqual('', Sent);
  Assert.AreEqual('Not connected to a server.', Trim(FPrinted.Text));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3CommandForwarder);

end.
