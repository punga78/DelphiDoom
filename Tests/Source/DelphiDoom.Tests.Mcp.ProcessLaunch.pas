{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - riga di comando e ambiente (DUnitX)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.ProcessLaunch;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ProcessLaunch;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpProcessLaunch = class
  strict private
    class procedure AssertRefused(const AArgument: string); static;
  public
    [Test]
    procedure DovrebbeLasciareSenzaVirgoletteGliArgomentiSenzaSpazi;
    [Test]
    procedure DovrebbeMettereTraVirgoletteUnPercorsoConSpazi;
    [Test]
    procedure DovrebbeRifiutareVirgoletteECaratteriDiControllo;
    [Test]
    procedure DovrebbeRifiutareUnArgomentoVuoto;
    [Test]
    procedure DovrebbeRifiutareUnaBarraFinaleTraVirgolette;
    [Test]
    procedure DovrebbeSostituireUnaVariabileSenzaMaiuscole;
    [Test]
    procedure DovrebbeAggiungereUnaVariabileNuovaInFondo;
    [Test]
    procedure DovrebbeTenereLeVariabiliDelleCartelleDeiDischi;
    [Test]
    procedure DovrebbeRifiutareUnaVariabileSenzaUguale;
    [Test]
    procedure DovrebbeChiudereIlBloccoConDueZeri;
  end;

implementation

{ TTestMcpProcessLaunch }

class procedure TTestMcpProcessLaunch.AssertRefused(const AArgument: string);
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpProcessLaunch.CommandLine('C:\giochi\Doom32.exe', ['-file', AArgument]);
    end, EMcpToolException, AArgument);
end;

procedure TTestMcpProcessLaunch.DovrebbeLasciareSenzaVirgoletteGliArgomentiSenzaSpazi;
begin
  Assert.AreEqual('C:\giochi\Doom32.exe -nowindow -warp 1 1',
    TMcpProcessLaunch.CommandLine('C:\giochi\Doom32.exe', ['-nowindow', '-warp', '1', '1']));
end;

procedure TTestMcpProcessLaunch.DovrebbeMettereTraVirgoletteUnPercorsoConSpazi;
begin
  Assert.AreEqual('"C:\i miei giochi\Doom32.exe" -data "C:\area di lavoro\corsa"',
    TMcpProcessLaunch.CommandLine('C:\i miei giochi\Doom32.exe', ['-data', 'C:\area di lavoro\corsa']));
end;

procedure TTestMcpProcessLaunch.DovrebbeRifiutareVirgoletteECaratteriDiControllo;
begin
  AssertRefused('a" -devparm "b');
  AssertRefused('prova'#13#10'.wad');
  AssertRefused('prova'#9'.wad');
end;

procedure TTestMcpProcessLaunch.DovrebbeRifiutareUnArgomentoVuoto;
begin
  AssertRefused('');
end;

procedure TTestMcpProcessLaunch.DovrebbeRifiutareUnaBarraFinaleTraVirgolette;
begin
  AssertRefused('C:\area di lavoro\');
end;

procedure TTestMcpProcessLaunch.DovrebbeSostituireUnaVariabileSenzaMaiuscole;
var
  LMerged: TArray<string>;
begin
  LMerged := TMcpProcessLaunch.MergeEnvironment(['PATH=C:\Windows', 'DoomWadDir=D:\vecchia'],
    ['DOOMWADDIR=C:\iwad']);
  Assert.AreEqual(2, Integer(Length(LMerged)));
  Assert.AreEqual('PATH=C:\Windows', LMerged[0]);
  Assert.AreEqual('DOOMWADDIR=C:\iwad', LMerged[1]);
end;

procedure TTestMcpProcessLaunch.DovrebbeAggiungereUnaVariabileNuovaInFondo;
var
  LMerged: TArray<string>;
begin
  LMerged := TMcpProcessLaunch.MergeEnvironment(['PATH=C:\Windows'], ['DOOMWADPATH=C:\a;C:\b']);
  Assert.AreEqual(2, Integer(Length(LMerged)));
  Assert.AreEqual('DOOMWADPATH=C:\a;C:\b', LMerged[1]);
end;

procedure TTestMcpProcessLaunch.DovrebbeTenereLeVariabiliDelleCartelleDeiDischi;
var
  LMerged: TArray<string>;
begin
  LMerged := TMcpProcessLaunch.MergeEnvironment(['=C:=C:\lavoro', 'PATH=x'], ['=D:=D:\altro']);
  Assert.AreEqual(3, Integer(Length(LMerged)));
  Assert.AreEqual('=C:=C:\lavoro', LMerged[0]);
  Assert.AreEqual('=D:=D:\altro', LMerged[2]);
end;

procedure TTestMcpProcessLaunch.DovrebbeRifiutareUnaVariabileSenzaUguale;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpProcessLaunch.MergeEnvironment([], ['DOOMWADDIR']);
    end, EMcpToolException);
end;

procedure TTestMcpProcessLaunch.DovrebbeChiudereIlBloccoConDueZeri;
begin
  Assert.AreEqual('A=1'#0'B=2'#0#0, TMcpProcessLaunch.EnvironmentBlock(['A=1', '', 'B=2']));
end;

end.
