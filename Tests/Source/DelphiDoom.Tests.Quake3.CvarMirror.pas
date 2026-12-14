{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the variables of the server    }
{  copied into the console of the client for the menus                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.CvarMirror;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Console.Q3.Factory, DelphiDoom.Quake3.LocalGame.Intf,
  DelphiDoom.Quake3.LocalGame.CvarMirror;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ServerCvarMirror = class
  strict private
    FClient: TQ3Console;
    FServer: TQ3Console;
    FMirror: IQ3ServerCvarMirror;
    FRunning: Boolean;
    function ClientValue(const AName: AnsiString): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaServerDovrebbeDireCheNonGira;
    [Test]
    procedure ColServerDovrebbeCopiareLeVariabiliDelleVociDelMenu;
    [Test]
    procedure UnaSceltaDelClientNonDovrebbeEssereSovrascrittaFinoAUnCambioDelServer;
    [Test]
    procedure FermatoIlServerDovrebbeAzzerareSvRunningENonToccareLaPartita;
    [Test]
    procedure UnNuovoServerDovrebbeRidireLeSueVariabili;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter;

{ TTestQ3ServerCvarMirror }

procedure TTestQ3ServerCvarMirror.Setup;
begin
  FClient := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FClient.Init;
  FServer := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FServer.Init;
  FServer.CVars.SetValueText('bot_enable', '1');
  FServer.CVars.SetValueText('g_gametype', '0');
  FRunning := False;
  FMirror := TQ3ServerCvarMirror.Create(FClient.CVars, FServer.CVars,
    function: Boolean
    begin
      Result := FRunning;
    end);
end;

procedure TTestQ3ServerCvarMirror.TearDown;
begin
  FMirror := nil;
  FServer.Free;
  FClient.Free;
end;

function TTestQ3ServerCvarMirror.ClientValue(const AName: AnsiString): string;
begin
  Result := string(FClient.CVars.VariableString(AName));
end;

procedure TTestQ3ServerCvarMirror.SenzaServerDovrebbeDireCheNonGira;
begin
  FClient.CVars.SetValueText('g_gametype', '3');
  FMirror.Update;
  Assert.AreEqual('0', ClientValue('sv_running'));
  Assert.AreEqual('', ClientValue('bot_enable'));
  Assert.AreEqual('3', ClientValue('g_gametype'), 'la scelta del menu principale resta');
end;

procedure TTestQ3ServerCvarMirror.ColServerDovrebbeCopiareLeVariabiliDelleVociDelMenu;
begin
  FRunning := True;
  FMirror.Update;
  Assert.AreEqual('1', ClientValue('sv_running'));
  Assert.AreEqual('1', ClientValue('bot_enable'));
  Assert.AreEqual('0', ClientValue('g_gametype'));
end;

procedure TTestQ3ServerCvarMirror.UnaSceltaDelClientNonDovrebbeEssereSovrascrittaFinoAUnCambioDelServer;
begin
  FRunning := True;
  FMirror.Update;
  FClient.CVars.SetValueText('g_gametype', '3');
  FMirror.Update;
  Assert.AreEqual('3', ClientValue('g_gametype'));
  FServer.CVars.SetValueText('g_gametype', '2');
  FMirror.Update;
  Assert.AreEqual('2', ClientValue('g_gametype'));
end;

procedure TTestQ3ServerCvarMirror.FermatoIlServerDovrebbeAzzerareSvRunningENonToccareLaPartita;
begin
  FRunning := True;
  FMirror.Update;
  FRunning := False;
  FMirror.Update;
  Assert.AreEqual('0', ClientValue('sv_running'));
  Assert.AreEqual('0', ClientValue('g_gametype'));
end;

procedure TTestQ3ServerCvarMirror.UnNuovoServerDovrebbeRidireLeSueVariabili;
begin
  FRunning := True;
  FMirror.Update;
  FRunning := False;
  FMirror.Update;
  FClient.CVars.SetValueText('g_gametype', '4');
  FRunning := True;
  FMirror.Update;
  Assert.AreEqual('0', ClientValue('g_gametype'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerCvarMirror);

end.
