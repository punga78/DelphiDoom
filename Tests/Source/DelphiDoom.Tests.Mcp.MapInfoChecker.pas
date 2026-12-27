{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - controllo MapInfoChecker (DUnitX)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.MapInfoChecker;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.DefinitionChecker.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpMapInfoChecker = class
  strict private
    FChecker: IMcpDefinitionChecker;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAccettareUnaVoceGiusta;
    [Test]
    procedure DovrebbeAvvisareDiUnaMappaSeguenteSbagliata;
    [Test]
    procedure DovrebbeAvvisareDiUnaMusicaCheNonCe;
    [Test]
    procedure DovrebbeUsareLeRegoleDeiNomiDelGioco;
    [Test]
    procedure DovrebbeRifiutareHexen;
  end;

implementation

uses
  DelphiDoom.Mcp.DehackedChecker,
  DelphiDoom.Mcp.MapInfoChecker,
  DelphiDoom.Mcp.ActorDefChecker;

const
  GOOD_PATCH = 'Patch File for DeHackEd'#13#10'Doom version = 21'#13#10'Patch format = 6'#13#10#13#10 +
    'Thing 1 (Player)'#13#10'Hit points = 200'#13#10;
  GOOD_ACTOR = 'ACTOR Barile 30000'#13#10'{'#13#10'  Health 20'#13#10'  States'#13#10'  {'#13#10 +
    '  Spawn:'#13#10'    BAR1 AB 6'#13#10'    Loop'#13#10'  }'#13#10'}'#13#10;

{ TTestMcpMapInfoChecker }

procedure TTestMcpMapInfoChecker.Setup;
begin
  FChecker := TMcpMapInfoChecker.Create;
end;

procedure TTestMcpMapInfoChecker.TearDown;
begin
  FChecker := nil;
end;

procedure TTestMcpMapInfoChecker.DovrebbeAccettareUnaVoceGiusta;
var
  LWarnings: TArray<string>;
begin
  LWarnings := FChecker.Check('MAP MAP01'#13#10'{'#13#10'  levelname = "Tre stanze"'#13#10 +
    '  music = "D_RUNNIN"'#13#10'  next = "MAP02"'#13#10'}'#13#10, 'doom', ['D_RUNNIN']);
  Assert.AreEqual(0, Integer(Length(LWarnings)), string.Join('|', LWarnings));
end;

procedure TTestMcpMapInfoChecker.DovrebbeAvvisareDiUnaMappaSeguenteSbagliata;
var
  LWarnings: TArray<string>;
begin
  LWarnings := FChecker.Check('MAP MAP01'#13#10'{'#13#10'  next = "STANZA"'#13#10'}'#13#10, 'doom', nil);
  Assert.IsTrue(Length(LWarnings) > 0);
end;

procedure TTestMcpMapInfoChecker.DovrebbeAvvisareDiUnaMusicaCheNonCe;
var
  LWarnings: TArray<string>;
begin
  LWarnings := FChecker.Check('MAP MAP01'#13#10'{'#13#10'  music = "D_NONCE"'#13#10'}'#13#10, 'doom',
    ['D_RUNNIN']);
  Assert.AreEqual(1, Integer(Length(LWarnings)), string.Join('|', LWarnings));
  Assert.Contains(LWarnings[0], 'D_NONCE');
end;

procedure TTestMcpMapInfoChecker.DovrebbeUsareLeRegoleDeiNomiDelGioco;
begin
  Assert.AreEqual(0, Integer(Length(FChecker.Check('MAP E1M1'#13#10'{'#13#10'  next = "E1M2"'#13#10'}'#13#10,
    'heretic', nil))));
end;

procedure TTestMcpMapInfoChecker.DovrebbeRifiutareHexen;
begin
  Assert.WillRaise(
    procedure
    begin
      FChecker.Check('MAP MAP01 { }', 'hexen', nil);
    end, EMcpToolException);
end;

end.
