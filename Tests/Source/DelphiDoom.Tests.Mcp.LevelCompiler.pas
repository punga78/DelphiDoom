{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - dalle stanze alla mappa (DUnitX)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelCompiler;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelCompiler = class
  strict private
    class function FrontSector(const AMap: TMcpLevelMap; ALine: Integer): Integer; static;
    class function BackSector(const AMap: TMcpLevelMap; ALine: Integer): Integer; static;
    class procedure ExpectError(const AText, AMessagePart: string); static;
  public
    [Test]
    procedure DovrebbeFareUnaStanzaQuadrata;
    [Test]
    procedure DovrebbeGirareInSensoOrarioUnaStanzaAntioraria;
    [Test]
    procedure DovrebbeUnireDueStanzeConUnaLineaADueLati;
    [Test]
    procedure DovrebbeSpezzareUnMuroSuUnAngoloDiUnAltraStanza;
    [Test]
    procedure DovrebbeFareUnaPedanaDentroUnaStanza;
    [Test]
    procedure DovrebbeFareUnPilastroVuoto;
    [Test]
    procedure DovrebbeFareUnaPedanaControUnMuro;
    [Test]
    procedure DovrebbeMettereLeTextureDeiGradini;
    [Test]
    procedure DovrebbeApplicareUnaLineaEGirarlaSeADueLati;
    [Test]
    procedure DovrebbeApplicareUnaLineaATuttiIPezziDelMuro;
    [Test]
    procedure DovrebbeTenereIlFlagDueLatiDellaGeometria;
    [Test]
    procedure DovrebbeRifiutareUnaLineaFuoriDaiMuri;
    [Test]
    procedure DovrebbeRifiutareIlRetroDiUnMuroAUnLato;
    [Test]
    procedure DovrebbeRifiutareMuriCheSiIncrociano;
    [Test]
    procedure DovrebbeRifiutareUnaStanzaCheIncrociaSeStessa;
    [Test]
    procedure DovrebbeRifiutareUnaStanzaSenzaArea;
    [Test]
    procedure DovrebbeRifiutareUnaStanzaNascosta;
    [Test]
    procedure DovrebbeRifiutareUnPilastroFuoriDaOgniStanza;
    [Test]
    procedure DovrebbeTogliereLUltimoPuntoUgualeAlPrimo;
  end;

implementation

uses
  DelphiDoom.Tests.Mcp.Levels;

const
  DEFAULTS_ONLY = '{"sectors":[';

{ TTestMcpLevelCompiler }

class function TTestMcpLevelCompiler.FrontSector(const AMap: TMcpLevelMap; ALine: Integer): Integer;
begin
  Result := AMap.Sides[AMap.Lines[ALine].FrontSide].Sector;
end;

class function TTestMcpLevelCompiler.BackSector(const AMap: TMcpLevelMap; ALine: Integer): Integer;
begin
  if AMap.Lines[ALine].BackSide = MCP_MAP_NONE then
    Exit(MCP_MAP_NONE);
  Result := AMap.Sides[AMap.Lines[ALine].BackSide].Sector;
end;

class procedure TTestMcpLevelCompiler.ExpectError(const AText, AMessagePart: string);
var
  LMessage: string;
begin
  LMessage := '';
  try
    TMcpTestLevels.Compile(AText);
  except
    on E: EMcpToolException do
      LMessage := E.Message;
  end;
  Assert.IsTrue(Pos(AMessagePart, LMessage) > 0, Format('Messaggio "%s" senza "%s"', [LMessage, AMessagePart]));
end;

procedure TTestMcpLevelCompiler.DovrebbeFareUnaStanzaQuadrata;
var
  LMap: TMcpLevelMap;
  LIndex: Integer;
begin
  LMap := TMcpTestLevels.Compile(TEST_ROOM);
  Assert.AreEqual(Ord(TMcpLevelFormat.Doom), Ord(LMap.Format));
  Assert.AreEqual(4, Integer(Length(LMap.Vertices)));
  Assert.AreEqual(4, Integer(Length(LMap.Lines)));
  Assert.AreEqual(4, Integer(Length(LMap.Sides)));
  Assert.AreEqual(1, Integer(Length(LMap.Sectors)));
  for LIndex := 0 to 3 do
  begin
    Assert.AreEqual(MCP_MAP_NONE, LMap.Lines[LIndex].BackSide);
    Assert.AreEqual(MCP_LINE_BLOCKING, LMap.Lines[LIndex].Flags);
    Assert.AreEqual('STARTAN3', LMap.Sides[LMap.Lines[LIndex].FrontSide].MiddleTexture);
  end;
  // la linea a ovest e' l'uscita della descrizione
  Assert.AreEqual(11, LMap.Lines[TMcpTestLevels.FindLine(LMap, 0, 0, 0, 256)].Special);
end;

procedure TTestMcpLevelCompiler.DovrebbeGirareInSensoOrarioUnaStanzaAntioraria;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[256,0],[256,256],[0,256]]}]}');
  LLine := TMcpTestLevels.FindLine(LMap, 0, 0, 256, 0);
  // il muro a sud va da est a ovest: l'interno (a nord) e' a destra
  Assert.AreEqual(256, LMap.Vertices[LMap.Lines[LLine].Vertex1].X);
  Assert.AreEqual(0, LMap.Vertices[LMap.Lines[LLine].Vertex2].X);
end;

procedure TTestMcpLevelCompiler.DovrebbeUnireDueStanzeConUnaLineaADueLati;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[128,128],[128,0]]},' +
    '{"points":[[128,0],[128,128],[256,128],[256,0]]}]}');
  Assert.AreEqual(6, Integer(Length(LMap.Vertices)));
  Assert.AreEqual(7, Integer(Length(LMap.Lines)));
  LLine := TMcpTestLevels.FindLine(LMap, 128, 0, 128, 128);
  Assert.AreEqual(MCP_LINE_TWO_SIDED, LMap.Lines[LLine].Flags);
  Assert.AreNotEqual(MCP_MAP_NONE, BackSector(LMap, LLine));
  Assert.AreNotEqual(FrontSector(LMap, LLine), BackSector(LMap, LLine));
  Assert.AreEqual('-', LMap.Sides[LMap.Lines[LLine].FrontSide].MiddleTexture);
end;

procedure TTestMcpLevelCompiler.DovrebbeSpezzareUnMuroSuUnAngoloDiUnAltraStanza;
var
  LMap: TMcpLevelMap;
begin
  // una stanzetta di 64 a meta' del muro est della sala: il muro si spezza in tre
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,256],[256,256],[256,0]]},' +
    '{"points":[[256,96],[256,160],[320,160],[320,96]]}]}');
  Assert.AreEqual(-1, TMcpTestLevels.FindLine(LMap, 256, 0, 256, 256));
  Assert.AreNotEqual(-1, TMcpTestLevels.FindLine(LMap, 256, 0, 256, 96));
  Assert.AreNotEqual(-1, TMcpTestLevels.FindLine(LMap, 256, 160, 256, 256));
  Assert.AreEqual(1, BackSector(LMap, TMcpTestLevels.FindLine(LMap, 256, 96, 256, 160)) +
    FrontSector(LMap, TMcpTestLevels.FindLine(LMap, 256, 96, 256, 160)));
  // la sala: nord, sud, ovest e tre pezzi a est; la stanzetta: nord, est, sud
  Assert.AreEqual(9, Integer(Length(LMap.Lines)));
end;

procedure TTestMcpLevelCompiler.DovrebbeFareUnaPedanaDentroUnaStanza;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,512],[512,512],[512,0]]},' +
    '{"id":"pedana","points":[[192,192],[192,320],[320,320],[320,192]],"floorHeight":24}]}');
  Assert.AreEqual(8, Integer(Length(LMap.Lines)));
  LLine := TMcpTestLevels.FindLine(LMap, 192, 192, 192, 320);
  Assert.AreEqual(1, FrontSector(LMap, LLine));
  Assert.AreEqual(0, BackSector(LMap, LLine));
end;

procedure TTestMcpLevelCompiler.DovrebbeFareUnPilastroVuoto;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
  LStart: TMcpMapVertex;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,512],[512,512],[512,0]]},' +
    '{"id":"pilastro","void":true,"points":[[192,192],[192,320],[320,320],[320,192]]}]}');
  Assert.AreEqual(1, Integer(Length(LMap.Sectors)));
  LLine := TMcpTestLevels.FindLine(LMap, 192, 192, 192, 320);
  Assert.AreEqual(MCP_MAP_NONE, LMap.Lines[LLine].BackSide);
  Assert.AreEqual(0, FrontSector(LMap, LLine));
  // il lato davanti guarda fuori dal pilastro: la linea a ovest va verso sud
  LStart := LMap.Vertices[LMap.Lines[LLine].Vertex1];
  Assert.AreEqual(320, LStart.Y);
end;

procedure TTestMcpLevelCompiler.DovrebbeFareUnaPedanaControUnMuro;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
begin
  // la pedana tocca il muro ovest della sala: quel tratto e' un muro a un lato della pedana
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,512],[512,512],[512,0]]},' +
    '{"points":[[0,192],[0,320],[128,320],[128,192]],"floorHeight":16}]}');
  LLine := TMcpTestLevels.FindLine(LMap, 0, 192, 0, 320);
  Assert.AreEqual(MCP_MAP_NONE, LMap.Lines[LLine].BackSide);
  Assert.AreEqual(1, FrontSector(LMap, LLine));
  Assert.AreEqual(0, BackSector(LMap, TMcpTestLevels.FindLine(LMap, 128, 192, 128, 320)));
end;

procedure TTestMcpLevelCompiler.DovrebbeMettereLeTextureDeiGradini;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
  LLowSide: TMcpMapSide;
  LHighSide: TMcpMapSide;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[128,128],[128,0]],"wall":"BASSO"},' +
    '{"points":[[128,0],[128,128],[256,128],[256,0]],"floorHeight":24,"ceilingHeight":96,"wall":"ALTO"}]}');
  LLine := TMcpTestLevels.FindLine(LMap, 128, 0, 128, 128);
  if FrontSector(LMap, LLine) = 0 then
  begin
    LLowSide := LMap.Sides[LMap.Lines[LLine].FrontSide];
    LHighSide := LMap.Sides[LMap.Lines[LLine].BackSide];
  end
  else
  begin
    LLowSide := LMap.Sides[LMap.Lines[LLine].BackSide];
    LHighSide := LMap.Sides[LMap.Lines[LLine].FrontSide];
  end;
  // dalla stanza bassa si vedono il gradino e il soffitto che scende
  Assert.AreEqual('BASSO', LLowSide.LowerTexture);
  Assert.AreEqual('BASSO', LLowSide.UpperTexture);
  Assert.AreEqual('-', LHighSide.LowerTexture);
  Assert.AreEqual('-', LHighSide.UpperTexture);
  Assert.AreEqual('-', LLowSide.MiddleTexture);
end;

procedure TTestMcpLevelCompiler.DovrebbeApplicareUnaLineaEGirarlaSeADueLati;
var
  LMap: TMcpLevelMap;
  LLine: Integer;
begin
  LMap := TMcpTestLevels.Compile(TEST_THREE_ROOMS);
  // da [512,160] a [512,96]: a destra la sala, dietro la porta
  LLine := TMcpTestLevels.FindLine(LMap, 512, 96, 512, 160);
  Assert.AreEqual(1, LMap.Lines[LLine].Special);
  Assert.AreEqual(160, LMap.Vertices[LMap.Lines[LLine].Vertex1].Y);
  Assert.AreEqual(0, FrontSector(LMap, LLine));
  Assert.AreEqual(1, BackSector(LMap, LLine));
  Assert.AreEqual('BIGDOOR2', LMap.Sides[LMap.Lines[LLine].FrontSide].UpperTexture);
  LLine := TMcpTestLevels.FindLine(LMap, 528, 96, 528, 160);
  Assert.AreEqual(2, FrontSector(LMap, LLine));
  Assert.AreEqual(1, BackSector(LMap, LLine));
end;

procedure TTestMcpLevelCompiler.DovrebbeApplicareUnaLineaATuttiIPezziDelMuro;
var
  LMap: TMcpLevelMap;
begin
  // il muro est della sala e' spezzato dalla stanzetta: la linea della descrizione copre tutti i pezzi
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,256],[256,256],[256,0]]},' +
    '{"points":[[256,96],[256,160],[320,160],[320,96]]}],' +
    '"lines":[{"from":[256,256],"to":[256,0],"front":{"offsetX":8}}]}');
  Assert.AreEqual(8, LMap.Sides[LMap.Lines[TMcpTestLevels.FindLine(LMap, 256, 0, 256, 96)].FrontSide].OffsetX);
  Assert.AreEqual(8, LMap.Sides[LMap.Lines[TMcpTestLevels.FindLine(LMap, 256, 160, 256, 256)].FrontSide].OffsetX);
  Assert.AreEqual(8, LMap.Sides[LMap.Lines[TMcpTestLevels.FindLine(LMap, 256, 96, 256, 160)].FrontSide].OffsetX);
end;

procedure TTestMcpLevelCompiler.DovrebbeTenereIlFlagDueLatiDellaGeometria;
var
  LMap: TMcpLevelMap;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[128,128],[128,0]]},' +
    '{"points":[[128,0],[128,128],[256,128],[256,0]]}],' +
    '"lines":[{"from":[128,0],"to":[128,128],"flags":5},{"from":[0,0],"to":[0,128],"flags":12}]}');
  Assert.AreEqual(5, LMap.Lines[TMcpTestLevels.FindLine(LMap, 128, 0, 128, 128)].Flags);
  Assert.AreEqual(8, LMap.Lines[TMcpTestLevels.FindLine(LMap, 0, 0, 0, 128)].Flags);
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareUnaLineaFuoriDaiMuri;
begin
  ExpectError(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[128,128],[128,0]]}],' +
    '"lines":[{"from":[0,0],"to":[128,128],"special":11}]}', 'lines[0]: no wall');
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareIlRetroDiUnMuroAUnLato;
begin
  ExpectError(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[128,128],[128,0]]}],' +
    '"lines":[{"from":[0,0],"to":[0,128],"back":{"middle":"X"}}]}', 'has no back side');
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareMuriCheSiIncrociano;
begin
  ExpectError(DEFAULTS_ONLY + '{"id":"a","points":[[0,0],[0,128],[128,128],[128,0]]},' +
    '{"id":"b","points":[[64,64],[64,192],[192,192],[192,64]]}]}', 'cross');
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareUnaStanzaCheIncrociaSeStessa;
begin
  ExpectError(DEFAULTS_ONLY + '{"id":"farfalla","points":[[0,0],[128,128],[128,0],[0,64]]}]}', 'crosses itself');
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareUnaStanzaSenzaArea;
begin
  ExpectError(DEFAULTS_ONLY + '{"points":[[0,0],[64,0],[128,0]]}]}', 'no area');
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareUnaStanzaNascosta;
begin
  ExpectError(DEFAULTS_ONLY + '{"id":"a","points":[[0,0],[0,128],[128,128],[128,0]]},' +
    '{"id":"doppione","points":[[0,0],[0,128],[128,128],[128,0]]}]}', 'doppione');
end;

procedure TTestMcpLevelCompiler.DovrebbeRifiutareUnPilastroFuoriDaOgniStanza;
begin
  ExpectError(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[128,128],[128,0]]},' +
    '{"id":"fuori","void":true,"points":[[300,0],[300,64],[364,64],[364,0]]}]}', 'inside no room');
end;

procedure TTestMcpLevelCompiler.DovrebbeTogliereLUltimoPuntoUgualeAlPrimo;
var
  LMap: TMcpLevelMap;
begin
  LMap := TMcpTestLevels.Compile(DEFAULTS_ONLY + '{"points":[[0,0],[0,128],[0,128],[128,128],[128,0],[0,0]]}]}');
  Assert.AreEqual(4, Integer(Length(LMap.Lines)));
end;

end.
