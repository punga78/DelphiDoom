{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - lettura della descrizione (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelDescriptionReader;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelDescription.Types;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelDescriptionReader = class
  strict private
    class procedure ExpectError(const AText, AMessagePart: string); static;
  public
    [Test]
    procedure DovrebbeLeggereStanzaLineeECose;
    [Test]
    procedure DovrebbeUsareIValoriPredefinitiDiDoom;
    [Test]
    procedure DovrebbeUsareIValoriDiDefaults;
    [Test]
    procedure DovrebbeAccettareIPuntiComeOggetti;
    [Test]
    procedure DovrebbeDireDoveEUnPuntoSbagliato;
    [Test]
    procedure DovrebbeRifiutareSenzaStanze;
    [Test]
    procedure DovrebbeRifiutareUnaStanzaConDuePunti;
    [Test]
    procedure DovrebbeVolereLeTextureFuoriDaDoom;
    [Test]
    procedure DovrebbeRifiutareICampiDiHexenInDoom;
    [Test]
    procedure DovrebbeLeggereAttivazioneERipetizioneDiHexen;
    [Test]
    procedure DovrebbeDareAlleCoseDiHexenTutteLeClassi;
    [Test]
    procedure DovrebbeDareUnBehaviorVuotoAHexen;
    [Test]
    procedure DovrebbeRifiutareUnGiocoSconosciuto;
  end;

implementation

uses
  DelphiDoom.Mcp.LevelDescriptionReader,
  DelphiDoom.Tests.Mcp.Levels;

const
  SQUARE = '[[0,0],[0,128],[128,128],[128,0]]';

{ TTestMcpLevelDescriptionReader }

class procedure TTestMcpLevelDescriptionReader.ExpectError(const AText, AMessagePart: string);
var
  LMessage: string;
begin
  LMessage := '';
  try
    TMcpTestLevels.Describe(AText);
  except
    on E: EMcpToolException do
      LMessage := E.Message;
  end;
  Assert.IsTrue(Pos(AMessagePart, LMessage) > 0, Format('Messaggio "%s" senza "%s"', [LMessage, AMessagePart]));
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeLeggereStanzaLineeECose;
var
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe(TEST_ROOM);
  Assert.AreEqual('doom', LDescription.Profile.Name);
  Assert.AreEqual(1, Integer(Length(LDescription.Rooms)));
  Assert.AreEqual('stanza', LDescription.Rooms[0].Id);
  Assert.AreEqual(4, Integer(Length(LDescription.Rooms[0].Points)));
  Assert.AreEqual(256, LDescription.Rooms[0].Points[2].X);
  Assert.AreEqual(1, Integer(Length(LDescription.Lines)));
  Assert.IsTrue(LDescription.Lines[0].HasSpecial);
  Assert.AreEqual(11, LDescription.Lines[0].Special);
  Assert.IsFalse(LDescription.Lines[0].HasTag);
  Assert.AreEqual(256, LDescription.Lines[0].EndPoint.Y);
  Assert.AreEqual(1, Integer(Length(LDescription.Things)));
  Assert.AreEqual(90, LDescription.Things[0].Angle);
  Assert.AreEqual(0, Integer(Length(LDescription.Behavior)));
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeUsareIValoriPredefinitiDiDoom;
var
  LRoom: TMcpRoomDescription;
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe(TEST_ROOM);
  LRoom := LDescription.Rooms[0];
  Assert.AreEqual('STARTAN3', LRoom.WallTexture);
  Assert.AreEqual('FLOOR4_8', LRoom.Sector.FloorTexture);
  Assert.AreEqual('CEIL3_5', LRoom.Sector.CeilingTexture);
  Assert.AreEqual(0, LRoom.Sector.FloorHeight);
  Assert.AreEqual(128, LRoom.Sector.CeilingHeight);
  Assert.AreEqual(160, LRoom.Sector.LightLevel);
  // ogni abilita'
  Assert.AreEqual(7, LDescription.Things[0].Flags);
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeUsareIValoriDiDefaults;
var
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe('{"defaults":{"wall":"BROWN1","light":200,"ceilingHeight":96},' +
    '"sectors":[{"points":' + SQUARE + '},{"points":' + SQUARE + ',"light":100,"wall":"GRAY1"}]}');
  Assert.AreEqual('BROWN1', LDescription.Rooms[0].WallTexture);
  Assert.AreEqual(200, LDescription.Rooms[0].Sector.LightLevel);
  Assert.AreEqual(96, LDescription.Rooms[0].Sector.CeilingHeight);
  Assert.AreEqual('GRAY1', LDescription.Rooms[1].WallTexture);
  Assert.AreEqual(100, LDescription.Rooms[1].Sector.LightLevel);
  Assert.AreEqual('1', LDescription.Rooms[1].Id);
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeAccettareIPuntiComeOggetti;
var
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe('{"sectors":[{"points":[{"x":1,"y":2},{"x":3,"y":4},[5,6]]}]}');
  Assert.AreEqual(1, LDescription.Rooms[0].Points[0].X);
  Assert.AreEqual(4, LDescription.Rooms[0].Points[1].Y);
  Assert.AreEqual(5, LDescription.Rooms[0].Points[2].X);
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeDireDoveEUnPuntoSbagliato;
begin
  ExpectError('{"sectors":[{"points":' + SQUARE + '},{"points":[[0,0],[0,1],[1]]}]}', 'sectors[1].points[2]');
  ExpectError('{"sectors":[{"points":[[0,0],[0,1],[40000,1]]}]}', 'sectors[0].points[2]');
  ExpectError('{"sectors":[{"points":' + SQUARE + '}],"lines":[{"from":[0,0]}]}', 'lines[0]: to');
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeRifiutareSenzaStanze;
begin
  ExpectError('{"sectors":[]}', '"sectors" is required');
  ExpectError('{}', '"sectors" is required');
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeRifiutareUnaStanzaConDuePunti;
begin
  ExpectError('{"sectors":[{"points":[[0,0],[0,1]]}]}', 'at least 3 points');
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeVolereLeTextureFuoriDaDoom;
begin
  ExpectError('{"game":"heretic","sectors":[{"points":' + SQUARE + '}]}', 'no wall texture');
  TMcpTestLevels.Describe('{"game":"heretic","defaults":{"wall":"GRSTNPB","floorTexture":"FLOOR04",' +
    '"ceilingTexture":"FLAT520"},"sectors":[{"points":' + SQUARE + '}]}');
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeRifiutareICampiDiHexenInDoom;
begin
  ExpectError('{"sectors":[{"points":' + SQUARE + '}],"things":[{"type":1,"x":0,"y":0,"tid":4}]}', '"tid"');
  ExpectError('{"sectors":[{"points":' + SQUARE + '}],"lines":[{"from":[0,0],"to":[0,128],"args":[1]}]}',
    '"args"');
  ExpectError('{"sectors":[{"points":' + SQUARE + '}],"behavior":{"hex":"00"}}', '"behavior"');
  ExpectError('{"game":"hexen","defaults":{"wall":"W","floorTexture":"F","ceilingTexture":"C"},' +
    '"sectors":[{"points":' + SQUARE + '}],"lines":[{"from":[0,0],"to":[0,128],"tag":3}]}', 'no tag');
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeLeggereAttivazioneERipetizioneDiHexen;
var
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe('{"game":"hexen","defaults":{"wall":"W","floorTexture":"F",' +
    '"ceilingTexture":"C"},"sectors":[{"points":' + SQUARE + '}],"lines":[{"from":[0,0],"to":[0,128],' +
    '"special":12,"args":[0,16,0,0,0],"activation":"use","repeat":true,"flags":1}]}');
  // blocca (1), SPAC_USE (1 shl 10), ripetuta ($200)
  Assert.AreEqual(1 or $400 or $200, LDescription.Lines[0].Flags);
  Assert.AreEqual(16, Integer(LDescription.Lines[0].Arguments[1]));
  ExpectError('{"game":"hexen","defaults":{"wall":"W","floorTexture":"F","ceilingTexture":"C"},' +
    '"sectors":[{"points":' + SQUARE + '}],"lines":[{"from":[0,0],"to":[0,128],"activation":"jump"}]}',
    'unknown activation');
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeDareAlleCoseDiHexenTutteLeClassi;
var
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe('{"game":"hexen","defaults":{"wall":"W","floorTexture":"F",' +
    '"ceilingTexture":"C"},"sectors":[{"points":' + SQUARE + '}],"things":[{"type":10,"x":5,"y":5,' +
    '"tid":3,"z":8}]}');
  Assert.AreEqual($7E7, LDescription.Things[0].Flags);
  Assert.AreEqual(3, LDescription.Things[0].Tid);
  Assert.AreEqual(8, LDescription.Things[0].Z);
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeDareUnBehaviorVuotoAHexen;
var
  LDescription: TMcpLevelDescription;
begin
  LDescription := TMcpTestLevels.Describe('{"game":"hexen","defaults":{"wall":"W","floorTexture":"F",' +
    '"ceilingTexture":"C"},"sectors":[{"points":' + SQUARE + '}]}');
  Assert.AreEqual(16, Integer(Length(LDescription.Behavior)));
  Assert.AreEqual(Ord('A'), Integer(LDescription.Behavior[0]));
  Assert.AreEqual(8, Integer(LDescription.Behavior[4]));
  LDescription := TMcpTestLevels.Describe('{"game":"hexen","defaults":{"wall":"W","floorTexture":"F",' +
    '"ceilingTexture":"C"},"sectors":[{"points":' + SQUARE + '}],"behavior":{"hex":"41435300"}}');
  Assert.AreEqual(4, Integer(Length(LDescription.Behavior)));
end;

procedure TTestMcpLevelDescriptionReader.DovrebbeRifiutareUnGiocoSconosciuto;
begin
  ExpectError('{"game":"quake","sectors":[{"points":' + SQUARE + '}]}', 'Unknown game');
end;

end.
