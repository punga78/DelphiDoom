{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - controlli della geometria (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelAnalyzer;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelAnalyzer;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelAnalyzer = class
  strict private
    FAnalyzer: TMcpLevelAnalyzer;
    function Analyze(const AMap: TMcpLevelMap): TArray<TMcpLevelIssue>;
    class function HasIssue(const AIssues: TArray<TMcpLevelIssue>; const ACode: string;
      AObjectIndex: Integer = -2): Boolean; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonTrovareNullaNelleTreStanze;
    [Test]
    procedure DovrebbeSegnalareUnSettoreNonChiuso;
    [Test]
    procedure DovrebbeSegnalareUnaLineaGirataAlContrario;
    [Test]
    procedure DovrebbeSegnalareUnMuroSenzaTexture;
    [Test]
    procedure DovrebbeSegnalareUnGradinoSenzaTexture;
    [Test]
    procedure DovrebbeSegnalareUnaCosaSenzaAbilita;
    [Test]
    procedure DovrebbeSegnalareUnaPartenzaFuoriDaiSettori;
  end;

implementation

uses
  DelphiDoom.Mcp.GameProfiles,
  DelphiDoom.Tests.Mcp.Levels;

{ TTestMcpLevelAnalyzer }

procedure TTestMcpLevelAnalyzer.Setup;
begin
  FAnalyzer := TMcpLevelAnalyzer.Create;
end;

procedure TTestMcpLevelAnalyzer.TearDown;
begin
  FAnalyzer.Free;
end;

function TTestMcpLevelAnalyzer.Analyze(const AMap: TMcpLevelMap): TArray<TMcpLevelIssue>;
var
  LReachability: TMcpReachability;
begin
  Result := FAnalyzer.Analyze(AMap, TMcpGameProfiles.ForFormat(AMap.Format), LReachability);
end;

class function TTestMcpLevelAnalyzer.HasIssue(const AIssues: TArray<TMcpLevelIssue>; const ACode: string;
  AObjectIndex: Integer): Boolean;
var
  LIssue: TMcpLevelIssue;
begin
  for LIssue in AIssues do
    if (LIssue.Code = ACode) and ((AObjectIndex = -2) or (LIssue.ObjectIndex = AObjectIndex)) then
      Exit(True);
  Result := False;
end;

procedure TTestMcpLevelAnalyzer.DovrebbeNonTrovareNullaNelleTreStanze;
var
  LIssues: TArray<TMcpLevelIssue>;
  LIssue: TMcpLevelIssue;
  LCodes: string;
begin
  LIssues := Analyze(TMcpTestLevels.Compile(TEST_THREE_ROOMS));
  LCodes := '';
  for LIssue in LIssues do
    LCodes := LCodes + LIssue.Code + ' ' + LIssue.Message + '; ';
  Assert.AreEqual(0, Integer(Length(LIssues)), LCodes);
end;

procedure TTestMcpLevelAnalyzer.DovrebbeSegnalareUnSettoreNonChiuso;
var
  LMap: TMcpLevelMap;
begin
  LMap := TMcpTestLevels.Compile(TEST_ROOM);
  Delete(LMap.Lines, 2, 1);
  Assert.IsTrue(HasIssue(Analyze(LMap), 'SECTOR_NOT_CLOSED', 0));
end;

procedure TTestMcpLevelAnalyzer.DovrebbeSegnalareUnaLineaGirataAlContrario;
var
  LMap: TMcpLevelMap;
  LVertex: Integer;
begin
  LMap := TMcpTestLevels.Compile(TEST_ROOM);
  LVertex := LMap.Lines[1].Vertex1;
  LMap.Lines[1].Vertex1 := LMap.Lines[1].Vertex2;
  LMap.Lines[1].Vertex2 := LVertex;
  Assert.IsTrue(HasIssue(Analyze(LMap), 'LINEDEF_FACING', 1));
end;

procedure TTestMcpLevelAnalyzer.DovrebbeSegnalareUnMuroSenzaTexture;
var
  LMap: TMcpLevelMap;
begin
  LMap := TMcpTestLevels.Compile(TEST_ROOM);
  LMap.Sides[LMap.Lines[2].FrontSide].MiddleTexture := '-';
  Assert.IsTrue(HasIssue(Analyze(LMap), 'SIDEDEF_NO_MIDDLE', 2));
end;

procedure TTestMcpLevelAnalyzer.DovrebbeSegnalareUnGradinoSenzaTexture;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
  LIssues: TArray<TMcpLevelIssue>;
begin
  LMap := TMcpTestLevels.Compile('{"sectors":[{"points":[[0,0],[0,128],[128,128],[128,0]]},' +
    '{"points":[[128,0],[128,128],[256,128],[256,0]],"floorHeight":16,"ceilingHeight":100}]}');
  LLine := TMcpTestLevels.FindLine(LMap, 128, 0, 128, 128);
  LMap.Sides[LMap.Lines[LLine].FrontSide].LowerTexture := '-';
  LMap.Sides[LMap.Lines[LLine].FrontSide].UpperTexture := '-';
  LMap.Sides[LMap.Lines[LLine].BackSide].LowerTexture := '-';
  LMap.Sides[LMap.Lines[LLine].BackSide].UpperTexture := '-';
  LIssues := Analyze(LMap);
  Assert.IsTrue(HasIssue(LIssues, 'SIDEDEF_NO_LOWER', LLine));
  Assert.IsTrue(HasIssue(LIssues, 'SIDEDEF_NO_UPPER', LLine));
end;

procedure TTestMcpLevelAnalyzer.DovrebbeSegnalareUnaCosaSenzaAbilita;
var
  LMap: TMcpLevelMap;
  LIssues: TArray<TMcpLevelIssue>;
begin
  LMap := TMcpTestLevels.Compile('{"sectors":[{"points":[[0,0],[0,256],[256,256],[256,0]]}],' +
    '"things":[{"type":1,"x":64,"y":64,"flags":0},{"type":3004,"x":128,"y":128,"flags":16}]}');
  LIssues := Analyze(LMap);
  Assert.IsTrue(HasIssue(LIssues, 'THING_NO_SKILL', 1));
  // la partenza del giocatore non ha bisogno delle abilita'
  Assert.IsFalse(HasIssue(LIssues, 'THING_NO_SKILL', 0));
end;

procedure TTestMcpLevelAnalyzer.DovrebbeSegnalareUnaPartenzaFuoriDaiSettori;
var
  LMap: TMcpLevelMap;
begin
  LMap := TMcpTestLevels.Compile('{"sectors":[{"points":[[0,0],[0,256],[256,256],[256,0]]}],' +
    '"things":[{"type":1,"x":500,"y":64}]}');
  Assert.IsTrue(HasIssue(Analyze(LMap), 'PLAYER_START_OUTSIDE'));
end;

end.
