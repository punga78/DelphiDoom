{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - controllo ActorDefChecker (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.ActorDefChecker;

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
  TTestMcpActorDefChecker = class
  strict private
    FChecker: IMcpDefinitionChecker;
    function Check(const AText: string): TArray<string>;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAccettareUnAttoreGiusto;
    [Test]
    procedure DovrebbeTrovareUnaGraffaDiTroppo;
    [Test]
    procedure DovrebbeTrovareUnaGraffaNonChiusa;
    [Test]
    procedure DovrebbeTrovareUnaStringaNonChiusa;
    [Test]
    procedure DovrebbeIgnorareGraffeNeiCommentiENelleStringhe;
    [Test]
    procedure DovrebbeVolereAlmenoUnActor;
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

{ TTestMcpActorDefChecker }

procedure TTestMcpActorDefChecker.Setup;
begin
  FChecker := TMcpActorDefChecker.Create('decorate', 'DECORATE');
end;

procedure TTestMcpActorDefChecker.TearDown;
begin
  FChecker := nil;
end;

function TTestMcpActorDefChecker.Check(const AText: string): TArray<string>;
begin
  Result := FChecker.Check(AText, 'doom', nil);
end;

procedure TTestMcpActorDefChecker.DovrebbeAccettareUnAttoreGiusto;
begin
  Assert.AreEqual('DECORATE', FChecker.GetLumpName);
  Assert.AreEqual(0, Integer(Length(Check(GOOD_ACTOR))));
end;

procedure TTestMcpActorDefChecker.DovrebbeTrovareUnaGraffaDiTroppo;
var
  LWarnings: TArray<string>;
begin
  LWarnings := Check(GOOD_ACTOR + '}'#13#10);
  Assert.AreEqual(1, Integer(Length(LWarnings)));
  Assert.Contains(LWarnings[0], 'line 11');
end;

procedure TTestMcpActorDefChecker.DovrebbeTrovareUnaGraffaNonChiusa;
var
  LWarnings: TArray<string>;
begin
  LWarnings := Check('ACTOR Uno'#13#10'{'#13#10'  Health 5'#13#10);
  Assert.AreEqual(1, Integer(Length(LWarnings)));
  Assert.Contains(LWarnings[0], 'line 2');
end;

procedure TTestMcpActorDefChecker.DovrebbeTrovareUnaStringaNonChiusa;
var
  LWarnings: TArray<string>;
begin
  LWarnings := Check('ACTOR Uno'#13#10'{'#13#10'  Obituary "testo'#13#10'}'#13#10);
  Assert.AreEqual(1, Integer(Length(LWarnings)), string.Join('|', LWarnings));
  Assert.Contains(LWarnings[0], 'line 3');
end;

procedure TTestMcpActorDefChecker.DovrebbeIgnorareGraffeNeiCommentiENelleStringhe;
begin
  Assert.AreEqual(0, Integer(Length(Check('// } commento'#13#10'/* { */ ACTOR Uno'#13#10'{'#13#10 +
    '  Obituary "}{"'#13#10'}'#13#10))));
end;

procedure TTestMcpActorDefChecker.DovrebbeVolereAlmenoUnActor;
begin
  Assert.AreEqual(1, Integer(Length(Check('Uno'#13#10'{'#13#10'}'#13#10))));
  Assert.AreEqual(1, Integer(Length(Check('"ACTOR" {}'))));
end;

end.
