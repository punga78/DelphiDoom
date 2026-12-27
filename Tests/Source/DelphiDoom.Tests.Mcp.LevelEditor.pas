{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - operazioni di level_edit (DUnitX)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelEditor;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelEditor = class
  strict private
    FMap: TMcpLevelMap;
    function Apply(const AOperations: string): Boolean;
    function ApplyError(const AOperations: string): string;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeAggiungereUnaCosaConIFlagPredefiniti;
    [Test]
    procedure DovrebbeCambiareETogliereUnaCosa;
    [Test]
    procedure DovrebbeCambiareUnSettore;
    [Test]
    procedure DovrebbeCambiareUnaLineaEISuoiLati;
    [Test]
    procedure DovrebbeSpostareUnVerticeEDirlo;
    [Test]
    procedure DovrebbeDireQualeOperazioneESbagliata;
    [Test]
    procedure DovrebbeLasciareLaMappaComeEraDopoUnErrore;
    [Test]
    procedure DovrebbeRifiutareUnCampoScrittoMale;
    [Test]
    procedure DovrebbeRifiutareIlLatoCheNonCe;
  end;

implementation

uses
  DelphiDoom.Mcp.GameProfiles,
  DelphiDoom.Mcp.LevelEditor,
  DelphiDoom.Tests.Mcp.Levels;

{ TTestMcpLevelEditor }

procedure TTestMcpLevelEditor.Setup;
begin
  FMap := TMcpTestLevels.Compile(TEST_THREE_ROOMS);
end;

function TTestMcpLevelEditor.Apply(const AOperations: string): Boolean;
var
  LOperations: TJSONArray;
begin
  LOperations := TJSONObject.ParseJSONValue(AOperations) as TJSONArray;
  try
    Result := TMcpLevelEditor.Apply(FMap, LOperations, TMcpGameProfiles.Find('doom'));
  finally
    LOperations.Free;
  end;
end;

function TTestMcpLevelEditor.ApplyError(const AOperations: string): string;
begin
  Result := '';
  try
    Apply(AOperations);
  except
    on E: EMcpToolException do
      Result := E.Message;
  end;
end;

procedure TTestMcpLevelEditor.DovrebbeAggiungereUnaCosaConIFlagPredefiniti;
begin
  Apply('[{"op":"add_thing","type":2001,"x":300,"y":40,"angle":180}]');
  Assert.AreEqual(3, Integer(Length(FMap.Things)));
  Assert.AreEqual(2001, FMap.Things[2].ThingType);
  Assert.AreEqual(180, FMap.Things[2].Angle);
  Assert.AreEqual(7, FMap.Things[2].Flags);
end;

procedure TTestMcpLevelEditor.DovrebbeCambiareETogliereUnaCosa;
begin
  Apply('[{"op":"set_thing","index":1,"x":700,"flags":15},{"op":"remove_thing","index":0}]');
  Assert.AreEqual(1, Integer(Length(FMap.Things)));
  Assert.AreEqual(3004, FMap.Things[0].ThingType);
  Assert.AreEqual(700, FMap.Things[0].X);
  Assert.AreEqual(128, FMap.Things[0].Y);
  Assert.AreEqual(15, FMap.Things[0].Flags);
end;

procedure TTestMcpLevelEditor.DovrebbeCambiareUnSettore;
begin
  Apply('[{"op":"set_sector","index":2,"floorHeight":-16,"ceilingTexture":"F_SKY1","light":255,"tag":9}]');
  Assert.AreEqual(-16, FMap.Sectors[2].FloorHeight);
  Assert.AreEqual(128, FMap.Sectors[2].CeilingHeight);
  Assert.AreEqual('F_SKY1', FMap.Sectors[2].CeilingTexture);
  Assert.AreEqual(255, FMap.Sectors[2].LightLevel);
  Assert.AreEqual(9, FMap.Sectors[2].Tag);
end;

procedure TTestMcpLevelEditor.DovrebbeCambiareUnaLineaEISuoiLati;
var
  LLine: Integer;
begin
  LLine := TMcpTestLevels.FindLine(FMap, 512, 96, 512, 160);
  Apply(Format('[{"op":"set_line","index":%d,"special":26,"flags":0,"front":{"upper":"DOORBLU",' +
    '"offsetY":4},"back":{"lower":"STEP1"}}]', [LLine]));
  Assert.AreEqual(26, FMap.Lines[LLine].Special);
  // il flag due lati resta: la linea ha ancora il suo lato dietro
  Assert.AreEqual(MCP_LINE_TWO_SIDED, FMap.Lines[LLine].Flags);
  Assert.AreEqual('DOORBLU', FMap.Sides[FMap.Lines[LLine].FrontSide].UpperTexture);
  Assert.AreEqual(4, FMap.Sides[FMap.Lines[LLine].FrontSide].OffsetY);
  Assert.AreEqual('STEP1', FMap.Sides[FMap.Lines[LLine].BackSide].LowerTexture);
end;

procedure TTestMcpLevelEditor.DovrebbeSpostareUnVerticeEDirlo;
begin
  Assert.IsFalse(Apply('[{"op":"set_sector","index":0,"light":100}]'));
  Assert.IsTrue(Apply('[{"op":"move_vertex","index":0,"x":-8,"y":-8}]'));
  Assert.AreEqual(-8, FMap.Vertices[0].X);
end;

procedure TTestMcpLevelEditor.DovrebbeDireQualeOperazioneESbagliata;
begin
  Assert.AreEqual('operations[1]: the map has 2 things: index must be from 0 to 1',
    ApplyError('[{"op":"set_sector","index":0,"light":100},{"op":"remove_thing","index":5}]'));
  Assert.IsTrue(Pos('unknown op "teleport"', ApplyError('[{"op":"teleport"}]')) > 0);
  Assert.IsTrue(Pos('operations[0]', ApplyError('[3]')) > 0);
end;

procedure TTestMcpLevelEditor.DovrebbeLasciareLaMappaComeEraDopoUnErrore;
begin
  ApplyError('[{"op":"set_sector","index":0,"light":10},{"op":"remove_thing","index":9}]');
  Assert.AreEqual(160, FMap.Sectors[0].LightLevel);
end;

procedure TTestMcpLevelEditor.DovrebbeRifiutareUnCampoScrittoMale;
begin
  Assert.IsTrue(Pos('unknown field "floorheight"',
    ApplyError('[{"op":"set_sector","index":0,"floorheight":8}]')) > 0);
end;

procedure TTestMcpLevelEditor.DovrebbeRifiutareIlLatoCheNonCe;
var
  LLine: Integer;
begin
  LLine := TMcpTestLevels.FindLine(FMap, 0, 0, 0, 256);
  Assert.IsTrue(Pos('has no back side', ApplyError(Format('[{"op":"set_line","index":%d,' +
    '"back":{"middle":"X"}}]', [LLine]))) > 0);
end;

end.
