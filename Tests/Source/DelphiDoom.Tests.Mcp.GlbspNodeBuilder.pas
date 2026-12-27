{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - nodi con glBSP in memoria (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.GlbspNodeBuilder;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.NodeBuilder.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpGlbspNodeBuilder = class
  strict private
    FBuilder: IMcpNodeBuilder;
    class function IndexOfLump(const ALumps: TArray<TMcpLump>; const AName: string): Integer; static;
    class function SameLumps(const ALeft, ARight: TArray<TMcpLump>): Boolean; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCostruireNodiRejectEBlockmap;
    [Test]
    procedure DovrebbeDareINodiGlSoloSeChiesti;
    [Test]
    procedure DovrebbeDareGliStessiByteDueVolte;
    [Test]
    procedure DovrebbeRifareINodiVecchi;
    [Test]
    procedure DovrebbeTenereBehaviorELumpSconosciuti;
    [Test]
    procedure DovrebbeDareUnErroreDelloStrumentoPerUnaMappaRotta;
    [Test]
    procedure DovrebbeRifiutareUnaLibreriaNil;
  end;

implementation

uses
  DelphiDoom.Mcp.LevelLumps,
  DelphiDoom.Mcp.WadLibrary,
  DelphiDoom.Mcp.GlbspNodeBuilder,
  DelphiDoom.Tests.Mcp.Levels;

const
  MAP_LUMPS: array[0..9] of string = ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS', 'SSECTORS',
    'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP');

{ TTestMcpGlbspNodeBuilder }

procedure TTestMcpGlbspNodeBuilder.Setup;
begin
  FBuilder := TMcpGlbspNodeBuilder.Create(TMcpWadLibrary.Create, 'test');
end;

procedure TTestMcpGlbspNodeBuilder.TearDown;
begin
  FBuilder := nil;
end;

class function TTestMcpGlbspNodeBuilder.IndexOfLump(const ALumps: TArray<TMcpLump>; const AName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(ALumps) do
    if ALumps[LIndex].Name = AName then
      Exit(LIndex);
  Result := -1;
end;

class function TTestMcpGlbspNodeBuilder.SameLumps(const ALeft, ARight: TArray<TMcpLump>): Boolean;
var
  LIndex: Integer;
begin
  Result := Length(ALeft) = Length(ARight);
  for LIndex := 0 to High(ALeft) do
    if Result then
      Result := (ALeft[LIndex].Name = ARight[LIndex].Name) and
        (Length(ALeft[LIndex].Data) = Length(ARight[LIndex].Data)) and
        ((Length(ALeft[LIndex].Data) = 0) or
        CompareMem(@ALeft[LIndex].Data[0], @ARight[LIndex].Data[0], Length(ALeft[LIndex].Data)));
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeCostruireNodiRejectEBlockmap;
var
  LResult: TMcpNodeBuildResult;
  LName: string;
begin
  LResult := FBuilder.Build('MAP01', TMcpLevelLumps.Encode(TMcpTestLevels.Compile(TEST_THREE_ROOMS)), False);
  for LName in MAP_LUMPS do
  begin
    Assert.AreNotEqual(-1, IndexOfLump(LResult.MapLumps, LName), LName);
    Assert.IsTrue(Length(LResult.MapLumps[IndexOfLump(LResult.MapLumps, LName)].Data) > 0, LName);
  end;
  // l'ordine del WAD: THINGS per primo, BLOCKMAP dopo REJECT
  Assert.AreEqual(0, IndexOfLump(LResult.MapLumps, 'THINGS'));
  Assert.IsTrue(IndexOfLump(LResult.MapLumps, 'BLOCKMAP') > IndexOfLump(LResult.MapLumps, 'REJECT'));
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeDareINodiGlSoloSeChiesti;
var
  LLumps: TArray<TMcpLump>;
  LResult: TMcpNodeBuildResult;
begin
  LLumps := TMcpLevelLumps.Encode(TMcpTestLevels.Compile(TEST_ROOM));
  LResult := FBuilder.Build('MAP01', LLumps, False);
  Assert.AreEqual(0, Integer(Length(LResult.GlLumps)));
  LResult := FBuilder.Build('MAP01', LLumps, True);
  Assert.AreEqual('GL_MAP01', LResult.GlLumps[0].Name);
  Assert.AreNotEqual(-1, IndexOfLump(LResult.GlLumps, 'GL_VERT'));
  Assert.AreNotEqual(-1, IndexOfLump(LResult.GlLumps, 'GL_NODES'));
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeDareGliStessiByteDueVolte;
var
  LLumps: TArray<TMcpLump>;
  LFirst: TMcpNodeBuildResult;
  LSecond: TMcpNodeBuildResult;
begin
  LLumps := TMcpLevelLumps.Encode(TMcpTestLevels.Compile(TEST_THREE_ROOMS));
  LFirst := FBuilder.Build('MAP01', LLumps, True);
  LSecond := FBuilder.Build('MAP01', LLumps, True);
  Assert.IsTrue(SameLumps(LFirst.MapLumps, LSecond.MapLumps));
  // la riga TIME del marcatore GL e' quella data al costruttore, non l'ora
  Assert.IsTrue(SameLumps(LFirst.GlLumps, LSecond.GlLumps));
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeRifareINodiVecchi;
var
  LMap: TMcpLevelMap;
  LFirst: TMcpNodeBuildResult;
  LSecond: TMcpNodeBuildResult;
  LMoved: TArray<TMcpLump>;
  LIndex: Integer;
begin
  LMap := TMcpTestLevels.Compile(TEST_THREE_ROOMS);
  LFirst := FBuilder.Build('MAP01', TMcpLevelLumps.Encode(LMap), False);
  // la geometria cambia (la stanza dell'uscita si allunga), i nodi vecchi restano tra i lump in
  // ingresso: vanno rifatti
  for LIndex := 0 to High(LMap.Vertices) do
    if LMap.Vertices[LIndex].X = 784 then
      LMap.Vertices[LIndex].X := 900;
  LMoved := TMcpLevelLumps.Encode(LMap) + [LFirst.MapLumps[IndexOfLump(LFirst.MapLumps, 'NODES')],
    LFirst.MapLumps[IndexOfLump(LFirst.MapLumps, 'SEGS')]];
  LSecond := FBuilder.Build('MAP01', LMoved, False);
  Assert.IsFalse(SameLumps([LFirst.MapLumps[IndexOfLump(LFirst.MapLumps, 'NODES')]],
    [LSecond.MapLumps[IndexOfLump(LSecond.MapLumps, 'NODES')]]));
  // un solo NODES e un solo SEGS: i vecchi non passano come lump sconosciuti
  Assert.AreEqual(Length(LFirst.MapLumps), Length(LSecond.MapLumps));
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeTenereBehaviorELumpSconosciuti;
var
  LDescription: string;
  LLumps: TArray<TMcpLump>;
  LResult: TMcpNodeBuildResult;
begin
  LDescription := '{"game":"hexen","defaults":{"wall":"W","floorTexture":"F","ceilingTexture":"C"},' +
    '"sectors":[{"points":[[0,0],[0,256],[256,256],[256,0]]}],"things":[{"type":1,"x":64,"y":64}]}';
  LLumps := TMcpLevelLumps.Encode(TMcpTestLevels.Compile(LDescription)) +
    [TMcpLump.Create('DIALOGUE', TBytes.Create(1, 2, 3))];
  LResult := FBuilder.Build('MAP01', LLumps, False);
  Assert.AreEqual(16, Integer(Length(LResult.MapLumps[IndexOfLump(LResult.MapLumps, 'BEHAVIOR')].Data)));
  Assert.AreEqual(Integer(High(LResult.MapLumps)), IndexOfLump(LResult.MapLumps, 'DIALOGUE'));
  // il formato Hexen resta: 16 byte per linea
  Assert.AreEqual(0, Integer(Length(LResult.MapLumps[IndexOfLump(LResult.MapLumps, 'LINEDEFS')].Data)) mod 16);
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeDareUnErroreDelloStrumentoPerUnaMappaRotta;
var
  LLumps: TArray<TMcpLump>;
begin
  LLumps := TMcpLevelLumps.Encode(TMcpTestLevels.Compile(TEST_ROOM));
  // LINEDEFS di 3 byte: glBSP non puo' leggerla
  LLumps[1].Data := TBytes.Create(1, 2, 3);
  Assert.WillRaise(
    procedure
    begin
      FBuilder.Build('MAP01', LLumps, False);
    end, EMcpToolException);
end;

procedure TTestMcpGlbspNodeBuilder.DovrebbeRifiutareUnaLibreriaNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpGlbspNodeBuilder.Create(nil, '');
    end, EArgumentNilException);
end;

end.
