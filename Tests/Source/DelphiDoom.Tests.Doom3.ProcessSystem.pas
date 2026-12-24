{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the Sys_ functions
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.ProcessSystem;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Clock.ManualClock, DelphiDoom.Doom3.ProcessSystem;

type
  /// <summary>The <c>Sys_*</c> functions over a clock that only the test moves</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestD3ProcessSystem = class
  strict private
    FClock: TManualClock;
    FSystem: TD3ProcessSystem;
    FClockReference: IInterface;
    FReference: IInterface;
    FOutput: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeContareIMillisecondiDallaCreazione;
    [Test]
    procedure DovrebbeMandareIlTestoAllUscita;
    [Test]
    procedure DovrebbeUscireConZeroAllaChiusura;
    [Test]
    procedure DovrebbeStampareLErroreEUscireConUno;
    [Test]
    procedure DovrebbeNonAvereAltreIstanzeNePilaDellaFpuSporca;
    [Test]
    procedure DovrebbeAccettareLeOperazioniSenzaEffettoSenzaScrivere;
    [Test]
    procedure DovrebbeDareLOraComeAsctime;
  end;

implementation

uses
  DelphiDoom.Doom3.Types;

procedure TTestD3ProcessSystem.Setup;
begin
  FOutput := '';
  FClock := TManualClock.Create(5000);
  FClockReference := FClock;
  FSystem := TD3ProcessSystem.Create(FClock,
    procedure(const AText: string)
    begin
      FOutput := FOutput + AText;
    end);
  FReference := FSystem;
end;

procedure TTestD3ProcessSystem.TearDown;
begin
  FReference := nil;
  FClockReference := nil;
end;

procedure TTestD3ProcessSystem.DovrebbeContareIMillisecondiDallaCreazione;
begin
  Assert.AreEqual(0, FSystem.Milliseconds);
  FClock.Advance(1500);
  Assert.AreEqual(1500, FSystem.Milliseconds);
end;

procedure TTestD3ProcessSystem.DovrebbeMandareIlTestoAllUscita;
begin
  FSystem.Printf('one');
  FSystem.Printf(' two');
  Assert.AreEqual('one two', FOutput);
end;

procedure TTestD3ProcessSystem.DovrebbeUscireConZeroAllaChiusura;
var
  LCode: Integer;
begin
  LCode := -1;
  try
    FSystem.Quit;
  except
    on E: ED3ProgramExit do
      LCode := E.ExitCode;
  end;
  Assert.AreEqual(D3_EXIT_OK, LCode);
end;

procedure TTestD3ProcessSystem.DovrebbeStampareLErroreEUscireConUno;
var
  LCode: Integer;
  LMessage: string;
begin
  LCode := -1;
  LMessage := '';
  try
    FSystem.Error('boom');
  except
    on E: ED3ProgramExit do
    begin
      LCode := E.ExitCode;
      LMessage := E.Message;
    end;
  end;
  Assert.AreEqual(D3_EXIT_FAILURE, LCode);
  Assert.AreEqual('boom', LMessage);
  Assert.AreEqual('Sys_Error: boom' + sLineBreak, FOutput);
end;

procedure TTestD3ProcessSystem.DovrebbeNonAvereAltreIstanzeNePilaDellaFpuSporca;
begin
  Assert.IsFalse(FSystem.AlreadyRunning);
  Assert.IsTrue(FSystem.FPUStackIsEmpty);
  Assert.AreEqual('', string(FSystem.FPUState));
end;

procedure TTestD3ProcessSystem.DovrebbeAccettareLeOperazioniSenzaEffettoSenzaScrivere;
begin
  FSystem.Init;
  FSystem.InitNetworking;
  FSystem.SetClipboardData('x');
  FSystem.SetFatalError('x');
  FSystem.DoPreferences;
  FSystem.GenerateEvents;
  FSystem.EnterCriticalSection;
  FSystem.LeaveCriticalSection;
  FSystem.EnableLeakTest('x');
  FSystem.Shutdown;
  Assert.AreEqual('', FOutput);
end;

procedure TTestD3ProcessSystem.DovrebbeDareLOraComeAsctime;
var
  LText: string;
begin
  // only the shape: the time of the day is not injected
  LText := string(FSystem.CurrentTimeText);
  Assert.AreEqual(25, Integer(Length(LText)), LText);
  Assert.AreEqual(#10, string(LText[25]));
end;

end.
