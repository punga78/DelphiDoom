{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - copione del pilota (DUnitX)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.PilotScript;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpPilotScript = class
  public
    [Test]
    procedure DovrebbeRiscrivereIPassiSenzaCommentiERigheVuote;
    [Test]
    [TestCase('tasto', 'key 96')]
    [TestCase('tasto maiuscolo', 'KEY 27')]
    [TestCase('salvataggio', 'save 0')]
    [TestCase('caricamento', 'load 0')]
    [TestCase('parola sconosciuta', 'quit')]
    [TestCase('percorso', 'shot ..\x')]
    procedure DovrebbeRifiutare(const ALine: string);
    [Test]
    procedure DovrebbeRifiutareUnCopioneSenzaPassi;
    [Test]
    procedure DovrebbeRifiutareTroppiPassi;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.PilotScript;

{ TTestMcpPilotScript }

procedure TTestMcpPilotScript.DovrebbeRiscrivereIPassiSenzaCommentiERigheVuote;
begin
  Assert.AreEqual('goto 192 64'#13#10'hold 6 use'#13#10,
    TMcpPilotScript.Normalize('# il giro'#10#10'  GOTO'#9'192  64 # la chiave'#13#10'hold 6 use'#13));
end;

procedure TTestMcpPilotScript.DovrebbeRifiutare(const ALine: string);
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpPilotScript.Normalize('hold 1'#10 + ALine);
    end, EMcpToolException);
end;

procedure TTestMcpPilotScript.DovrebbeRifiutareUnCopioneSenzaPassi;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpPilotScript.Normalize('# niente'#10);
    end, EMcpToolException);
end;

procedure TTestMcpPilotScript.DovrebbeRifiutareTroppiPassi;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpPilotScript.Normalize(DupeString('hold 1'#10, MCP_MAX_SCRIPT_LINES + 1));
    end, EMcpToolException);
end;

end.
