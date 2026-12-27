{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - rapporto del pilota (DUnitX)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.PilotReportReader;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpPilotReportReader = class
  public
    [Test]
    procedure DovrebbeLeggereUnCopioneCompletato;
    [Test]
    procedure DovrebbeLeggereUnCopioneRinunciato;
  end;

implementation

uses
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.PilotReportReader;

{ TTestMcpPilotReportReader }

procedure TTestMcpPilotReportReader.DovrebbeLeggereUnCopioneCompletato;
var
  LReport: TMcpPilotReport;
begin
  LReport := TMcpPilotReportReader.Read('line 1 goto: done at tic 12 after 12 tics, player at 1 2 0'#13#10 +
    'script complete at tic 411'#13#10);
  Assert.IsTrue(LReport.Completed);
  Assert.AreEqual(411, LReport.EndTic);
  Assert.AreEqual(2, Integer(Length(LReport.Lines)));
end;

procedure TTestMcpPilotReportReader.DovrebbeLeggereUnCopioneRinunciato;
var
  LReport: TMcpPilotReport;
begin
  LReport := TMcpPilotReportReader.Read('line 1 goto: GAVE UP at tic 700 after 700 tics, player at 1 2 0'#10 +
    'script stopped at tic 700'#10);
  Assert.IsFalse(LReport.Completed);
  Assert.AreEqual(700, LReport.EndTic);
end;

end.
