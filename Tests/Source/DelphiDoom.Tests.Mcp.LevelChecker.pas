{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - controllo di una mappa (DUnitX)           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelChecker;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Level.Types,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelChecker,
  DelphiDoom.Tests.Mcp.MapBuilder;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelChecker = class
  strict private
    FMap: TMcpTestMap;
    FChecker: TMcpLevelChecker;
    function Check: TMcpLevelReport;
    class function HasIssue(const AReport: TMcpLevelReport; const ACode: string;
      AObjectIndex: Integer = -2): Boolean; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonTrovareProblemiNellaStanzaGiusta;
    [Test]
    procedure DovrebbeContareGliOggetti;
    [Test]
    procedure DovrebbeTrovareLaMappaSenzaBadareAlleMaiuscole;
    [Test]
    procedure DovrebbeElencareLeMappe;
    [Test]
    procedure DovrebbeDareErroreSeLaMappaNonCe;
    [Test]
    procedure DovrebbeSegnalareUnVerticeFuoriIntervallo;
    [Test]
    procedure DovrebbeSegnalareUnaLineaSenzaLatoDestro;
    [Test]
    procedure DovrebbeSegnalareUnLatoFuoriIntervallo;
    [Test]
    procedure DovrebbeSegnalareIlFlagDueLatiSenzaLatoSinistro;
    [Test]
    procedure DovrebbeSegnalareUnSettoreFuoriIntervallo;
    [Test]
    procedure DovrebbeSegnalareLaMancanzaDellaPartenza;
    [Test]
    procedure DovrebbeSegnalareUnaCosaFuoriDallaMappa;
    [Test]
    procedure DovrebbeSegnalareUnLumpMancante;
    [Test]
    procedure DovrebbeSegnalareUnaDimensioneSbagliata;
    [Test]
    procedure DovrebbeAvvisareSenzaNodi;
    [Test]
    procedure DovrebbeAvvisareSenzaUscita;
    [Test]
    procedure DovrebbeAvvisareDiUnaLineaDiLunghezzaZero;
    [Test]
    procedure DovrebbeAvvisareDiUnSettoreConSoffittoSottoIlPavimento;
    [Test]
    procedure DovrebbeRiconoscereLeMappeDiHexen;
    [Test]
    procedure DovrebbeDireCheUdmfNonEControllato;
    [Test]
    procedure DovrebbeLimitareIProblemiElencatiMaContarliTutti;
    [Test]
    procedure DovrebbeAvvisareDiUnaBlockmapInutilizzabile;
    [Test]
    procedure DovrebbeContareUsatiIVerticiDeiSeg;
    [Test]
    procedure DovrebbeDareISettoriRaggiungibiliEIlGioco;
    [Test]
    procedure DovrebbeUsareLeUsciteDelGiocoChiesto;
    [Test]
    procedure DovrebbeRifiutareUnGiocoSconosciuto;
    [Test]
    procedure DovrebbeSaltareLaGeometriaSeCiSonoErrori;
    [Test]
    procedure DovrebbeAccettareUnSoloSottosettoreSenzaNodi;
  end;

implementation

uses
  DelphiDoom.Wad.Factory,
  DelphiDoom.Blockmap.Factory;

{ TTestMcpLevelChecker }

procedure TTestMcpLevelChecker.Setup;
begin
  FMap := TMcpTestMap.Create;
  FChecker := TMcpLevelChecker.Create(TBlockmapFactory.CreateBuilder, TBlockmapFactory.CreateLumpReader);
end;

procedure TTestMcpLevelChecker.TearDown;
begin
  FChecker.Free;
  FMap.Free;
end;

function TTestMcpLevelChecker.Check: TMcpLevelReport;
begin
  Result := FChecker.Check(FMap.ToSource, 'MAP01');
end;

class function TTestMcpLevelChecker.HasIssue(const AReport: TMcpLevelReport; const ACode: string;
  AObjectIndex: Integer): Boolean;
var
  LIssue: TMcpLevelIssue;
begin
  for LIssue in AReport.Issues do
    if (LIssue.Code = ACode) and ((AObjectIndex = -2) or (LIssue.ObjectIndex = AObjectIndex)) then
      Exit(True);
  Result := False;
end;

procedure TTestMcpLevelChecker.DovrebbeNonTrovareProblemiNellaStanzaGiusta;
var
  LReport: TMcpLevelReport;
begin
  LReport := Check;
  Assert.AreEqual(0, LReport.ErrorCount);
  Assert.AreEqual(0, LReport.WarningCount);
  Assert.AreEqual(0, Integer(Length(LReport.Issues)));
  Assert.IsTrue(LReport.HasNodes);
  Assert.AreEqual(Ord(TMcpLevelFormat.Doom), Ord(LReport.Format));
end;

procedure TTestMcpLevelChecker.DovrebbeContareGliOggetti;
var
  LReport: TMcpLevelReport;
begin
  LReport := Check;
  Assert.AreEqual('MAP01', LReport.MapName);
  Assert.AreEqual(1, LReport.ThingCount);
  Assert.AreEqual(4, LReport.LinedefCount);
  Assert.AreEqual(4, LReport.SidedefCount);
  Assert.AreEqual(4, LReport.VertexCount);
  Assert.AreEqual(1, LReport.SectorCount);
end;

procedure TTestMcpLevelChecker.DovrebbeTrovareLaMappaSenzaBadareAlleMaiuscole;
begin
  Assert.AreEqual('E1M1', FChecker.Check(FMap.ToSource('E1M1'), 'e1m1').MapName);
end;

procedure TTestMcpLevelChecker.DovrebbeElencareLeMappe;
var
  LBuilder: IWadBuilder;
  LSource: IWadSource;
  LMaps: TArray<string>;
begin
  LSource := FMap.ToSource('MAP07');
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.LoadFrom(LSource);
  LBuilder.InsertLump(0, 'PLAYPAL', TBytes.Create(1, 2, 3));
  LBuilder.AddLump('MAP02', nil);
  LBuilder.AddLump('TEXTMAP', TBytes.Create(Ord('{')));
  LBuilder.AddLump('ENDMAP', nil);
  LMaps := TMcpLevelChecker.ListMaps(TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes));
  Assert.AreEqual(2, Integer(Length(LMaps)));
  Assert.AreEqual('MAP07', LMaps[0]);
  Assert.AreEqual('MAP02', LMaps[1]);
end;

procedure TTestMcpLevelChecker.DovrebbeDareErroreSeLaMappaNonCe;
begin
  Assert.WillRaise(
    procedure
    begin
      FChecker.Check(FMap.ToSource, 'MAP02');
    end, EMcpToolException);
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnVerticeFuoriIntervallo;
var
  LReport: TMcpLevelReport;
begin
  FMap.Linedefs[2].Vertex2 := 9;
  LReport := Check;
  Assert.IsTrue(HasIssue(LReport, 'LINEDEF_VERTEX', 2));
  Assert.AreEqual(Ord(TMcpLevelSeverity.Error), Ord(LReport.Issues[0].Severity));
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnaLineaSenzaLatoDestro;
begin
  FMap.Linedefs[1].SideNumber[0] := -1;
  Assert.IsTrue(HasIssue(Check, 'LINEDEF_NO_FRONT', 1));
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnLatoFuoriIntervallo;
var
  LReport: TMcpLevelReport;
begin
  FMap.Linedefs[3].SideNumber[0] := 4;
  FMap.Linedefs[3].SideNumber[1] := 40;
  FMap.Linedefs[3].Flags := 4;
  LReport := Check;
  Assert.IsTrue(HasIssue(LReport, 'LINEDEF_SIDE', 3));
  Assert.AreEqual(2, LReport.ErrorCount);
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareIlFlagDueLatiSenzaLatoSinistro;
var
  LReport: TMcpLevelReport;
begin
  FMap.Linedefs[0].Flags := 4;
  FMap.Linedefs[1].SideNumber[1] := 2;
  LReport := Check;
  Assert.IsTrue(HasIssue(LReport, 'LINEDEF_TWOSIDED', 0));
  Assert.IsTrue(HasIssue(LReport, 'LINEDEF_TWOSIDED', 1));
  Assert.AreEqual(1, LReport.ErrorCount);
  Assert.AreEqual(1, LReport.WarningCount);
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnSettoreFuoriIntervallo;
begin
  FMap.Sidedefs[2].Sector := 5;
  Assert.IsTrue(HasIssue(Check, 'SIDEDEF_SECTOR', 2));
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareLaMancanzaDellaPartenza;
begin
  FMap.Things[0].ThingType := 2;
  Assert.IsTrue(HasIssue(Check, 'NO_PLAYER_START'));
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnaCosaFuoriDallaMappa;
var
  LReport: TMcpLevelReport;
begin
  SetLength(FMap.Things, 2);
  FMap.Things[1] := FMap.Things[0];
  FMap.Things[1].ThingType := 3004;
  FMap.Things[1].X := 1000;
  LReport := Check;
  Assert.IsTrue(HasIssue(LReport, 'THING_OUTSIDE', 1));
  Assert.AreEqual(0, LReport.ErrorCount);
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnLumpMancante;
var
  LReport: TMcpLevelReport;
begin
  FMap.Omit := LEVEL_LUMP_SECTORS;
  LReport := Check;
  Assert.IsTrue(HasIssue(LReport, 'MISSING_LUMP'));
  // senza settori ogni lato punta a un settore che non c'e'
  Assert.IsTrue(HasIssue(LReport, 'SIDEDEF_SECTOR', 0));
end;

procedure TTestMcpLevelChecker.DovrebbeSegnalareUnaDimensioneSbagliata;
var
  LBuilder: IWadBuilder;
  LSource: IWadSource;
  LIndex: Integer;
  LReport: TMcpLevelReport;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.LoadFrom(FMap.ToSource);
  LIndex := LBuilder.IndexOf(LEVEL_LUMP_VERTEXES);
  LBuilder.ReplaceLump(LIndex, Copy(LBuilder.LumpData[LIndex], 0, 15));
  LSource := TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes);
  LReport := FChecker.Check(LSource, 'MAP01');
  Assert.IsTrue(HasIssue(LReport, 'BAD_LUMP_SIZE'));
  Assert.AreEqual(3, LReport.VertexCount);
  Assert.IsTrue(HasIssue(LReport, 'LINEDEF_VERTEX'));
end;

procedure TTestMcpLevelChecker.DovrebbeAvvisareSenzaNodi;
var
  LReport: TMcpLevelReport;
begin
  FMap.WithNodes := False;
  LReport := Check;
  Assert.IsFalse(LReport.HasNodes);
  Assert.IsTrue(HasIssue(LReport, 'NODES_MISSING'));
  Assert.AreEqual(0, LReport.ErrorCount);
end;

procedure TTestMcpLevelChecker.DovrebbeAvvisareSenzaUscita;
begin
  FMap.Linedefs[0].Special := 0;
  Assert.IsTrue(HasIssue(Check, 'NO_EXIT'));
end;

procedure TTestMcpLevelChecker.DovrebbeAvvisareDiUnaLineaDiLunghezzaZero;
begin
  FMap.Vertexes[1] := FMap.Vertexes[0];
  Assert.IsTrue(HasIssue(Check, 'LINEDEF_ZERO_LENGTH', 0));
end;

procedure TTestMcpLevelChecker.DovrebbeAvvisareDiUnSettoreConSoffittoSottoIlPavimento;
begin
  FMap.Sectors[0].CeilingHeight := -8;
  Assert.IsTrue(HasIssue(Check, 'SECTOR_HEIGHT', 0));
end;

procedure TTestMcpLevelChecker.DovrebbeRiconoscereLeMappeDiHexen;
var
  LBuilder: IWadBuilder;
  LThings: TArray<TWadHexenThing>;
  LLines: TArray<TWadHexenLinedef>;
  LBytes: TBytes;
  LIndex: Integer;
  LReport: TMcpLevelReport;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.LoadFrom(FMap.ToSource);
  SetLength(LThings, 1);
  LThings[0] := Default(TWadHexenThing);
  LThings[0].X := 64;
  LThings[0].Y := 64;
  LThings[0].ThingType := 1;
  SetLength(LBytes, SizeOf(TWadHexenThing));
  Move(LThings[0], LBytes[0], SizeOf(TWadHexenThing));
  LBuilder.ReplaceLump(LBuilder.IndexOf(LEVEL_LUMP_THINGS), LBytes);
  SetLength(LLines, 4);
  for LIndex := 0 to 3 do
  begin
    LLines[LIndex] := Default(TWadHexenLinedef);
    LLines[LIndex].Vertex1 := LIndex;
    LLines[LIndex].Vertex2 := (LIndex + 1) mod 4;
    LLines[LIndex].Flags := 1;
    LLines[LIndex].SideNumber[0] := LIndex;
    LLines[LIndex].SideNumber[1] := -1;
  end;
  // Teleport_NewMap
  LLines[2].Special := 74;
  SetLength(LBytes, 4 * SizeOf(TWadHexenLinedef));
  Move(LLines[0], LBytes[0], Length(LBytes));
  LBuilder.ReplaceLump(LBuilder.IndexOf(LEVEL_LUMP_LINEDEFS), LBytes);
  LBuilder.AddLump(LEVEL_LUMP_BEHAVIOR, TBytes.Create(Ord('A'), Ord('C'), Ord('S'), 0));

  LReport := FChecker.Check(TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes), 'MAP01');
  Assert.AreEqual(Ord(TMcpLevelFormat.Hexen), Ord(LReport.Format));
  Assert.AreEqual(1, LReport.ThingCount);
  Assert.AreEqual(4, LReport.LinedefCount);
  Assert.AreEqual(0, LReport.ErrorCount);
  Assert.AreEqual(0, LReport.WarningCount);
end;

procedure TTestMcpLevelChecker.DovrebbeDireCheUdmfNonEControllato;
var
  LBuilder: IWadBuilder;
  LReport: TMcpLevelReport;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.AddLump('MAP01', nil);
  LBuilder.AddLump('TEXTMAP', TBytes.Create(Ord('n')));
  LBuilder.AddLump('ENDMAP', nil);
  LReport := FChecker.Check(TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes), 'MAP01');
  Assert.AreEqual(Ord(TMcpLevelFormat.Udmf), Ord(LReport.Format));
  Assert.IsTrue(HasIssue(LReport, 'UDMF_NOT_CHECKED'));
end;

procedure TTestMcpLevelChecker.DovrebbeLimitareIProblemiElencatiMaContarliTutti;
var
  LIndex: Integer;
  LReport: TMcpLevelReport;
begin
  SetLength(FMap.Things, 1 + MCP_MAX_LEVEL_ISSUES + 50);
  for LIndex := 1 to High(FMap.Things) do
  begin
    FMap.Things[LIndex] := FMap.Things[0];
    FMap.Things[LIndex].ThingType := 2001;
    FMap.Things[LIndex].X := -500;
  end;
  LReport := Check;
  Assert.AreEqual(MCP_MAX_LEVEL_ISSUES, Integer(Length(LReport.Issues)));
  Assert.AreEqual(MCP_MAX_LEVEL_ISSUES + 50, LReport.WarningCount);
end;

procedure TTestMcpLevelChecker.DovrebbeAvvisareDiUnaBlockmapInutilizzabile;
var
  LBuilder: IWadBuilder;
  LReport: TMcpLevelReport;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.LoadFrom(FMap.ToSource);
  // un'intestazione che promette 100 x 100 blocchi senza gli offset
  LBuilder.AddLump(LEVEL_LUMP_BLOCKMAP, TBytes.Create(0, 0, 0, 0, 100, 0, 100, 0));
  LReport := FChecker.Check(TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes), 'MAP01');
  Assert.IsTrue(HasIssue(LReport, 'BLOCKMAP_UNUSABLE'));
  Assert.AreEqual(0, LReport.ErrorCount);
end;

procedure TTestMcpLevelChecker.DovrebbeContareUsatiIVerticiDeiSeg;
var
  LBuilder: IWadBuilder;
  LSegs: TArray<TWadSeg>;
  LBytes: TBytes;
  LVertex: TWadVertex;
begin
  // un vertice di spezzatura del costruttore di nodi: lo usano solo i seg
  LVertex.X := 128;
  LVertex.Y := 0;
  FMap.Vertexes := FMap.Vertexes + [LVertex];
  Assert.IsTrue(HasIssue(Check, 'VERTEX_UNUSED'));

  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.LoadFrom(FMap.ToSource);
  SetLength(LSegs, 1);
  LSegs[0] := Default(TWadSeg);
  LSegs[0].Vertex1 := 3;
  LSegs[0].Vertex2 := 4;
  SetLength(LBytes, SizeOf(TWadSeg));
  Move(LSegs[0], LBytes[0], SizeOf(TWadSeg));
  LBuilder.ReplaceLump(LBuilder.IndexOf(LEVEL_LUMP_SEGS), LBytes);
  Assert.IsFalse(HasIssue(FChecker.Check(TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes), 'MAP01'),
    'VERTEX_UNUSED'));
end;

procedure TTestMcpLevelChecker.DovrebbeDareISettoriRaggiungibiliEIlGioco;
var
  LReport: TMcpLevelReport;
begin
  LReport := Check;
  Assert.AreEqual(1, LReport.ReachableSectors);
  Assert.AreEqual('doom', LReport.Game);
end;

procedure TTestMcpLevelChecker.DovrebbeUsareLeUsciteDelGiocoChiesto;
begin
  // 105 e' l'uscita segreta W1 di Heretic, in Doom e' una porta
  FMap.Linedefs[0].Special := 105;
  Assert.IsTrue(HasIssue(Check, 'NO_EXIT'));
  Assert.IsFalse(HasIssue(FChecker.Check(FMap.ToSource, 'MAP01', 'heretic'), 'NO_EXIT'));
end;

procedure TTestMcpLevelChecker.DovrebbeRifiutareUnGiocoSconosciuto;
begin
  Assert.WillRaise(
    procedure
    begin
      FChecker.Check(FMap.ToSource, 'MAP01', 'quake');
    end, EMcpToolException);
end;

procedure TTestMcpLevelChecker.DovrebbeSaltareLaGeometriaSeCiSonoErrori;
var
  LReport: TMcpLevelReport;
begin
  FMap.Linedefs[0].Vertex1 := 40;
  LReport := Check;
  Assert.IsTrue(HasIssue(LReport, 'LINEDEF_VERTEX'));
  // senza indici validi la geometria non si legge: niente cammino dalla partenza
  Assert.AreEqual(-1, LReport.ReachableSectors);
end;

procedure TTestMcpLevelChecker.DovrebbeAccettareUnSoloSottosettoreSenzaNodi;
var
  LBuilder: IWadBuilder;
  LReport: TMcpLevelReport;
begin
  // una stanza convessa: glBSP scrive un sottosettore e nessun nodo, il motore lo accetta
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.LoadFrom(FMap.ToSource);
  LBuilder.ReplaceLump(LBuilder.IndexOf(LEVEL_LUMP_NODES), nil);
  LReport := FChecker.Check(TWadFactory.OpenBytes('x.wad', LBuilder.ToBytes), 'MAP01');
  Assert.IsTrue(LReport.HasNodes);
  Assert.IsFalse(HasIssue(LReport, 'NODES_MISSING'));
end;

end.
