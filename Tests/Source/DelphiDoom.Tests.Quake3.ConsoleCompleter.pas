{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - Tab on the client console      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleCompleter;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Factory, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>Com_Printf kept as it is, spaces and line feeds included</summary>
  TQ3RawConsoleLog = class(TInterfacedObject, IQ3ConsoleLog)
  public
    /// <summary>All that was printed</summary>
    Text: string;
    /// <inheritdoc/>
    procedure Print(const AText: string);
    /// <inheritdoc/>
    procedure DevPrint(const AText: string);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3ConsoleCompleter = class
  strict private
    FConsole: TQ3Console;
    FLog: TQ3RawConsoleLog;
    FLogKeeper: IQ3ConsoleLog;
    FCompleter: IQ3ConsoleCompleter;
    function Completed(const AText: AnsiString): TQ3ConsoleFieldState;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaSolaCorrispondenzaDovrebbeDareIlNomeConBarraESpazio;
    [Test]
    procedure PiuCorrispondenzeDovrebberoDareLaParteComuneEStamparle;
    [Test]
    procedure GliArgomentiDovrebberoRestareDopoIlNome;
    [Test]
    procedure SenzaCorrispondenzeLaRigaNonDovrebbeCambiare;
    [Test]
    procedure UnaRigaVuotaNonDovrebbeCambiare;
    [Test]
    procedure LaPrimaColonnaMostrataDovrebbeRestare;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.Console.Completer;

{ TQ3RawConsoleLog }

procedure TQ3RawConsoleLog.Print(const AText: string);
begin
  Text := Text + AText;
end;

procedure TQ3RawConsoleLog.DevPrint(const AText: string);
begin
end;

{ TTestQ3ConsoleCompleter }

procedure TTestQ3ConsoleCompleter.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FLog := TQ3RawConsoleLog.Create;
  FLogKeeper := FLog;
  FCompleter := TQ3ConsoleCompleter.Create(FConsole.Arguments, FConsole.Commands, FConsole.CVars, FLogKeeper);
end;

procedure TTestQ3ConsoleCompleter.TearDown;
begin
  FCompleter := nil;
  FConsole.Free;
  FLogKeeper := nil;
end;

function TTestQ3ConsoleCompleter.Completed(const AText: AnsiString): TQ3ConsoleFieldState;
begin
  Result.Text := AText;
  Result.Cursor := Length(AText);
  Result.Scroll := 0;
  FCompleter.Complete(Result);
end;

procedure TTestQ3ConsoleCompleter.UnaSolaCorrispondenzaDovrebbeDareIlNomeConBarraESpazio;
var
  LState: TQ3ConsoleFieldState;
begin
  LState := Completed('CVARL');
  Assert.AreEqual('\cvarlist ', string(LState.Text));
  Assert.AreEqual<Integer>(10, LState.Cursor);
  Assert.AreEqual('', FLog.Text);
end;

procedure TTestQ3ConsoleCompleter.PiuCorrispondenzeDovrebberoDareLaParteComuneEStamparle;
var
  LState: TQ3ConsoleFieldState;
  LExpected: string;
  LName: AnsiString;
begin
  FConsole.CVars.Get('zz_uno', '1', 0);
  FConsole.CVars.Get('zz_due', '2', 0);
  LState := Completed('/zz');
  Assert.AreEqual('\zz_', string(LState.Text));
  Assert.AreEqual<Integer>(4, LState.Cursor);
  // le variabili nell'ordine della lista: l'ultima creata per prima
  LExpected := ']\zz_'#10;
  for LName in [AnsiString('zz_due'), AnsiString('zz_uno')] do
    LExpected := LExpected + '    ' + string(LName) + #10;
  Assert.AreEqual(LExpected, FLog.Text);
end;

procedure TTestQ3ConsoleCompleter.GliArgomentiDovrebberoRestareDopoIlNome;
var
  LState: TQ3ConsoleFieldState;
begin
  LState := Completed('cvarl sv_*');
  Assert.AreEqual('\cvarlist sv_*', string(LState.Text));
  Assert.AreEqual<Integer>(14, LState.Cursor);
end;

procedure TTestQ3ConsoleCompleter.SenzaCorrispondenzeLaRigaNonDovrebbeCambiare;
var
  LState: TQ3ConsoleFieldState;
begin
  LState := Completed('pippo');
  Assert.AreEqual('pippo', string(LState.Text));
  Assert.AreEqual<Integer>(5, LState.Cursor);
  Assert.AreEqual('', FLog.Text);
end;

procedure TTestQ3ConsoleCompleter.UnaRigaVuotaNonDovrebbeCambiare;
var
  LState: TQ3ConsoleFieldState;
begin
  LState := Completed('');
  Assert.AreEqual('', string(LState.Text));
  Assert.AreEqual<Integer>(0, LState.Cursor);
end;

procedure TTestQ3ConsoleCompleter.LaPrimaColonnaMostrataDovrebbeRestare;
var
  LState: TQ3ConsoleFieldState;
begin
  LState.Text := 'cvarl';
  LState.Cursor := 5;
  LState.Scroll := 3;
  FCompleter.Complete(LState);
  Assert.AreEqual<Integer>(3, LState.Scroll);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleCompleter);

end.
