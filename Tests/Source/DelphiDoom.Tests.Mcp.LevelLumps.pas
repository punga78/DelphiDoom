{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - mappa in memoria e lump binari (DUnitX)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelLumps;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelLumps;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelLumps = class
  strict private
    FMap: TMcpLevelMap;
    class function FindLump(const ALumps: TArray<TMcpLump>; const AName: string): TBytes; static;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeScrivereILumpNellOrdineDelWad;
    [Test]
    procedure DovrebbeDareLeDimensioniDeiRecordDoom;
    [Test]
    procedure DovrebbeRileggereUnaMappaDoomUgualeAPrima;
    [Test]
    procedure DovrebbeRileggereUnaMappaHexenConArgomentiETid;
    [Test]
    procedure DovrebbeRifiutareUnaCoordinataFuoriFormato;
    [Test]
    procedure DovrebbeRifiutareUnaTextureTroppoLunga;
    [Test]
    procedure DovrebbeRifiutareUnLumpMancanteInLettura;
    [Test]
    procedure DovrebbeLeggereIlLatoFFFFComeNessuno;
  end;

implementation

{ TTestMcpLevelLumps }

class function TTestMcpLevelLumps.FindLump(const ALumps: TArray<TMcpLump>; const AName: string): TBytes;
var
  LLump: TMcpLump;
begin
  for LLump in ALumps do
    if LLump.Name = AName then
      Exit(LLump.Data);
  Result := nil;
end;

procedure TTestMcpLevelLumps.Setup;
begin
  FMap := Default(TMcpLevelMap);
  FMap.Format := TMcpLevelFormat.Doom;
  SetLength(FMap.Vertices, 2);
  FMap.Vertices[0].X := -32768;
  FMap.Vertices[0].Y := 10;
  FMap.Vertices[1].X := 32767;
  FMap.Vertices[1].Y := -10;
  SetLength(FMap.Sectors, 1);
  FMap.Sectors[0].FloorHeight := -16;
  FMap.Sectors[0].CeilingHeight := 200;
  FMap.Sectors[0].FloorTexture := 'FLOOR4_8';
  FMap.Sectors[0].CeilingTexture := 'F_SKY1';
  FMap.Sectors[0].LightLevel := 255;
  FMap.Sectors[0].Special := 9;
  FMap.Sectors[0].Tag := 7;
  SetLength(FMap.Sides, 1);
  FMap.Sides[0].OffsetX := 3;
  FMap.Sides[0].OffsetY := -4;
  FMap.Sides[0].UpperTexture := '-';
  FMap.Sides[0].MiddleTexture := 'STARTAN3';
  FMap.Sides[0].LowerTexture := 'step1';
  FMap.Sides[0].Sector := 0;
  SetLength(FMap.Lines, 1);
  FMap.Lines[0] := Default(TMcpMapLine);
  FMap.Lines[0].Vertex1 := 0;
  FMap.Lines[0].Vertex2 := 1;
  FMap.Lines[0].Flags := 1;
  FMap.Lines[0].Special := 52000;
  FMap.Lines[0].Tag := 40000;
  FMap.Lines[0].FrontSide := 0;
  FMap.Lines[0].BackSide := MCP_MAP_NONE;
  SetLength(FMap.Things, 1);
  FMap.Things[0] := Default(TMcpMapThing);
  FMap.Things[0].X := 5;
  FMap.Things[0].Y := 6;
  FMap.Things[0].Angle := 270;
  FMap.Things[0].ThingType := 3004;
  FMap.Things[0].Flags := $8007;
end;

procedure TTestMcpLevelLumps.DovrebbeScrivereILumpNellOrdineDelWad;
var
  LLumps: TArray<TMcpLump>;
begin
  LLumps := TMcpLevelLumps.Encode(FMap);
  Assert.AreEqual(5, Integer(Length(LLumps)));
  Assert.AreEqual('THINGS', LLumps[0].Name);
  Assert.AreEqual('LINEDEFS', LLumps[1].Name);
  Assert.AreEqual('SIDEDEFS', LLumps[2].Name);
  Assert.AreEqual('VERTEXES', LLumps[3].Name);
  Assert.AreEqual('SECTORS', LLumps[4].Name);
  FMap.Format := TMcpLevelFormat.Hexen;
  FMap.Lines[0].Special := 74;
  FMap.Behavior := TBytes.Create(1, 2, 3);
  LLumps := TMcpLevelLumps.Encode(FMap);
  Assert.AreEqual('BEHAVIOR', LLumps[5].Name);
  Assert.AreEqual(3, Integer(Length(LLumps[5].Data)));
end;

procedure TTestMcpLevelLumps.DovrebbeDareLeDimensioniDeiRecordDoom;
var
  LLumps: TArray<TMcpLump>;
begin
  LLumps := TMcpLevelLumps.Encode(FMap);
  Assert.AreEqual(10, Integer(Length(FindLump(LLumps, 'THINGS'))));
  Assert.AreEqual(14, Integer(Length(FindLump(LLumps, 'LINEDEFS'))));
  Assert.AreEqual(30, Integer(Length(FindLump(LLumps, 'SIDEDEFS'))));
  Assert.AreEqual(8, Integer(Length(FindLump(LLumps, 'VERTEXES'))));
  Assert.AreEqual(26, Integer(Length(FindLump(LLumps, 'SECTORS'))));
end;

procedure TTestMcpLevelLumps.DovrebbeRileggereUnaMappaDoomUgualeAPrima;
var
  LMap: TMcpLevelMap;
begin
  LMap := TMcpLevelLumps.Decode(TMcpLevelLumps.Encode(FMap));
  Assert.AreEqual(Ord(TMcpLevelFormat.Doom), Ord(LMap.Format));
  Assert.AreEqual(-32768, LMap.Vertices[0].X);
  Assert.AreEqual(32767, LMap.Vertices[1].X);
  Assert.AreEqual(52000, LMap.Lines[0].Special);
  Assert.AreEqual(40000, LMap.Lines[0].Tag);
  Assert.AreEqual(MCP_MAP_NONE, LMap.Lines[0].BackSide);
  Assert.AreEqual('STEP1', LMap.Sides[0].LowerTexture);
  Assert.AreEqual('STARTAN3', LMap.Sides[0].MiddleTexture);
  Assert.AreEqual(-4, LMap.Sides[0].OffsetY);
  Assert.AreEqual('F_SKY1', LMap.Sectors[0].CeilingTexture);
  Assert.AreEqual(7, LMap.Sectors[0].Tag);
  Assert.AreEqual($8007, LMap.Things[0].Flags);
  Assert.AreEqual(270, LMap.Things[0].Angle);
end;

procedure TTestMcpLevelLumps.DovrebbeRileggereUnaMappaHexenConArgomentiETid;
var
  LMap: TMcpLevelMap;
  LLumps: TArray<TMcpLump>;
begin
  FMap.Format := TMcpLevelFormat.Hexen;
  FMap.Lines[0].Special := 12;
  FMap.Lines[0].Arguments[0] := 5;
  FMap.Lines[0].Arguments[4] := 255;
  FMap.Things[0].Tid := 33;
  FMap.Things[0].Z := 16;
  FMap.Things[0].Special := 80;
  FMap.Things[0].Arguments[1] := 9;
  FMap.Behavior := TBytes.Create(65, 67, 83, 0);
  LLumps := TMcpLevelLumps.Encode(FMap);
  Assert.AreEqual(20, Integer(Length(FindLump(LLumps, 'THINGS'))));
  Assert.AreEqual(16, Integer(Length(FindLump(LLumps, 'LINEDEFS'))));
  LMap := TMcpLevelLumps.Decode(LLumps);
  Assert.AreEqual(Ord(TMcpLevelFormat.Hexen), Ord(LMap.Format));
  Assert.AreEqual(12, LMap.Lines[0].Special);
  Assert.AreEqual(5, Integer(LMap.Lines[0].Arguments[0]));
  Assert.AreEqual(255, Integer(LMap.Lines[0].Arguments[4]));
  Assert.AreEqual(33, LMap.Things[0].Tid);
  Assert.AreEqual(16, LMap.Things[0].Z);
  Assert.AreEqual(80, LMap.Things[0].Special);
  Assert.AreEqual(9, Integer(LMap.Things[0].Arguments[1]));
  Assert.AreEqual(4, Integer(Length(LMap.Behavior)));
end;

procedure TTestMcpLevelLumps.DovrebbeRifiutareUnaCoordinataFuoriFormato;
begin
  FMap.Vertices[1].X := 32768;
  Assert.WillRaiseWithMessage(
    procedure
    begin
      TMcpLevelLumps.Encode(FMap);
    end, EMcpToolException, 'The vertex 1 has x = 32768, outside -32768..32767 of the binary format');
end;

procedure TTestMcpLevelLumps.DovrebbeRifiutareUnaTextureTroppoLunga;
begin
  FMap.Sides[0].MiddleTexture := 'STARTAN33';
  Assert.WillRaise(
    procedure
    begin
      TMcpLevelLumps.Encode(FMap);
    end, EMcpToolException);
end;

procedure TTestMcpLevelLumps.DovrebbeRifiutareUnLumpMancanteInLettura;
var
  LLumps: TArray<TMcpLump>;
begin
  LLumps := TMcpLevelLumps.Encode(FMap);
  Delete(LLumps, 2, 1);
  Assert.WillRaiseWithMessage(
    procedure
    begin
      TMcpLevelLumps.Decode(LLumps);
    end, EMcpToolException, 'The map has no SIDEDEFS lump');
end;

procedure TTestMcpLevelLumps.DovrebbeLeggereIlLatoFFFFComeNessuno;
begin
  Assert.AreEqual(MCP_MAP_NONE, TMcpLevelLumps.SideFromWord(-1));
  Assert.AreEqual(MCP_MAP_NONE, TMcpLevelLumps.SideFromWord($FFFF));
  Assert.AreEqual(40000, TMcpLevelLumps.SideFromWord(40000));
end;

end.
