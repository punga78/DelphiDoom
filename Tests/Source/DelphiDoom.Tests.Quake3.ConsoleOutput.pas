{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the text of the console        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleOutput;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ConsoleOutput = class
  public
    [Test]
    procedure IColoriDovrebberoSparire;
    [Test]
    procedure UnaCirconflessoSeguitoDaUnaCirconflessoNonDovrebbeEssereUnColore;
    [Test]
    procedure UnaCirconflessoInFondoDovrebbeRestare;
    [Test]
    procedure IlTestoDelLogDellaConsoleDovrebbeArrivareAlloScrittore;
    [Test]
    procedure IlDevPrintNonDovrebbeScrivereNiente;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.ConsoleOutput, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf;

{ TTestQ3ConsoleOutput }

procedure TTestQ3ConsoleOutput.IColoriDovrebberoSparire;
begin
  Assert.AreEqual('Sarge entered the game', TQ3ConsoleOutput.CleanText('^1Sarge^7 entered the game'));
end;

procedure TTestQ3ConsoleOutput.UnaCirconflessoSeguitoDaUnaCirconflessoNonDovrebbeEssereUnColore;
begin
  // Q_CleanStr: il primo ^ resta, il secondo apre il colore "^b" e va via; in fondo resta tutto
  Assert.AreEqual('a^', TQ3ConsoleOutput.CleanText('a^^b'));
  Assert.AreEqual('a^^', TQ3ConsoleOutput.CleanText('a^^'));
end;

procedure TTestQ3ConsoleOutput.UnaCirconflessoInFondoDovrebbeRestare;
begin
  Assert.AreEqual('end^', TQ3ConsoleOutput.CleanText('end^'));
end;

procedure TTestQ3ConsoleOutput.IlTestoDelLogDellaConsoleDovrebbeArrivareAlloScrittore;
var
  LWritten: string;
  LHost: IQ3HostConsole;
  LLog: IQ3ConsoleLog;
begin
  LWritten := '';
  LHost := TQ3ConsoleOutput.Create(
    procedure(AText: string)
    begin
      LWritten := LWritten + AText;
    end);
  LHost.Print('^2uno'#10);
  LLog := LHost as IQ3ConsoleLog;
  LLog.Print('due'#10);
  Assert.AreEqual('uno'#10'due'#10, LWritten);
end;

procedure TTestQ3ConsoleOutput.IlDevPrintNonDovrebbeScrivereNiente;
var
  LWritten: string;
  LLog: IQ3ConsoleLog;
begin
  LWritten := '';
  LLog := TQ3ConsoleOutput.Create(
    procedure(AText: string)
    begin
      LWritten := LWritten + AText;
    end);
  LLog.DevPrint('niente');
  Assert.AreEqual('', LWritten);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleOutput);

end.
