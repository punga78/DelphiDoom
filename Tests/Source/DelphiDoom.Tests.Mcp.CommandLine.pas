{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - riga di comando (DUnitX)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.CommandLine;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.CommandLine;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpCommandLine = class
  strict private
    class procedure AssertRefused(const AArguments: TArray<string>); static;
  public
    [Test]
    procedure DovrebbeLeggereLaCartellaDiLavoro;
    [Test]
    procedure DovrebbeLeggerePiuCartelleDiSolaLettura;
    [Test]
    procedure DovrebbeChiedereLAiuto;
    [Test]
    procedure DovrebbeRifiutareSenzaCartellaDiLavoro;
    [Test]
    procedure DovrebbeRifiutareUnOpzioneSenzaValore;
    [Test]
    procedure DovrebbeRifiutareUnOpzioneSconosciuta;
    [Test]
    procedure DovrebbeRifiutareDueCartelleDiLavoro;
  end;

implementation

{ TTestMcpCommandLine }

class procedure TTestMcpCommandLine.AssertRefused(const AArguments: TArray<string>);
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpCommandLine.Parse(AArguments);
    end, EMcpException);
end;

procedure TTestMcpCommandLine.DovrebbeLeggereLaCartellaDiLavoro;
var
  LOptions: TMcpOptions;
begin
  LOptions := TMcpCommandLine.Parse(['--workspace', 'C:\lavoro']);
  Assert.AreEqual('C:\lavoro', LOptions.WorkspaceRoot);
  Assert.AreEqual(0, Integer(Length(LOptions.ReadOnlyRoots)));
  Assert.IsFalse(LOptions.ShowHelp);
end;

procedure TTestMcpCommandLine.DovrebbeLeggerePiuCartelleDiSolaLettura;
var
  LOptions: TMcpOptions;
begin
  LOptions := TMcpCommandLine.Parse(['--read-only', 'C:\iwad', '--WORKSPACE', 'C:\lavoro',
    '--read-only', 'D:\altri']);
  Assert.AreEqual('C:\lavoro', LOptions.WorkspaceRoot);
  Assert.AreEqual(2, Integer(Length(LOptions.ReadOnlyRoots)));
  Assert.AreEqual('C:\iwad', LOptions.ReadOnlyRoots[0]);
  Assert.AreEqual('D:\altri', LOptions.ReadOnlyRoots[1]);
end;

procedure TTestMcpCommandLine.DovrebbeChiedereLAiuto;
begin
  Assert.IsTrue(TMcpCommandLine.Parse(['--help']).ShowHelp);
  Assert.IsTrue(TMcpCommandLine.Parse(['/?']).ShowHelp);
  Assert.Contains(TMcpCommandLine.Usage, '--workspace');
end;

procedure TTestMcpCommandLine.DovrebbeRifiutareSenzaCartellaDiLavoro;
begin
  AssertRefused([]);
  AssertRefused(['--read-only', 'C:\iwad']);
end;

procedure TTestMcpCommandLine.DovrebbeRifiutareUnOpzioneSenzaValore;
begin
  AssertRefused(['--workspace']);
end;

procedure TTestMcpCommandLine.DovrebbeRifiutareUnOpzioneSconosciuta;
begin
  AssertRefused(['--workspace', 'C:\lavoro', '--rete']);
end;

procedure TTestMcpCommandLine.DovrebbeRifiutareDueCartelleDiLavoro;
begin
  AssertRefused(['--workspace', 'C:\a', '--workspace', 'C:\b']);
end;

end.
