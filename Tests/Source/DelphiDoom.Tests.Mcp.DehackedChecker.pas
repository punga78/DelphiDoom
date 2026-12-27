{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - controllo DehackedChecker (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.DehackedChecker;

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
  TTestMcpDehackedChecker = class
  strict private
    FChecker: IMcpDefinitionChecker;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAccettareUnaPatchGiusta;
    [Test]
    procedure DovrebbeDareLAvvisoDelParserPerUnCampoSconosciuto;
    [Test]
    procedure DovrebbeDireCheUnTestoSenzaBlocchiNonEUnaPatch;
    [Test]
    procedure DovrebbeRifiutareUnGiocoSconosciuto;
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

{ TTestMcpDehackedChecker }

procedure TTestMcpDehackedChecker.Setup;
begin
  FChecker := TMcpDehackedChecker.Create;
end;

procedure TTestMcpDehackedChecker.TearDown;
begin
  FChecker := nil;
end;

procedure TTestMcpDehackedChecker.DovrebbeAccettareUnaPatchGiusta;
begin
  Assert.AreEqual('DEHACKED', FChecker.GetLumpName);
  Assert.AreEqual(0, Integer(Length(FChecker.Check(GOOD_PATCH, 'doom', nil))));
end;

procedure TTestMcpDehackedChecker.DovrebbeDareLAvvisoDelParserPerUnCampoSconosciuto;
var
  LWarnings: TArray<string>;
begin
  LWarnings := FChecker.Check(GOOD_PATCH + 'Punti ferita = 5'#13#10, 'doom', nil);
  Assert.AreEqual(1, Integer(Length(LWarnings)), string.Join('|', LWarnings));
  Assert.StartsWith('I_Warning: ', LWarnings[0]);
  Assert.Contains(UpperCase(LWarnings[0]), 'PUNTI FERITA');
end;

procedure TTestMcpDehackedChecker.DovrebbeDireCheUnTestoSenzaBlocchiNonEUnaPatch;
begin
  Assert.AreEqual(1, Integer(Length(FChecker.Check('solo un commento'#13#10, 'heretic', nil))));
end;

procedure TTestMcpDehackedChecker.DovrebbeRifiutareUnGiocoSconosciuto;
begin
  Assert.WillRaise(
    procedure
    begin
      FChecker.Check(GOOD_PATCH, 'quake', nil);
    end, EMcpToolException);
end;

end.
