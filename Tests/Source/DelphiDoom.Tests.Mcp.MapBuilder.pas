{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - mappe costruite in memoria                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.MapBuilder;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Level.Types;

type
  /// <summary>
  ///   Una stanza quadrata di 256 unita' (4 vertici, 4 linee a un lato, 4 lati, 1 settore), con la
  ///   partenza del giocatore 1 al centro e un'uscita (special 11) sulla prima linea. I test
  ///   cambiano i record e poi chiedono il WAD
  /// </summary>
  TMcpTestMap = class
  public
    Things: TArray<TWadThing>;
    Linedefs: TArray<TWadLinedef>;
    Sidedefs: TArray<TWadSidedef>;
    Vertexes: TArray<TWadVertex>;
    Sectors: TArray<TWadSector>;
    WithNodes: Boolean;
    Omit: string;
    constructor Create;
    /// <summary>I byte di un PWAD con il marcatore AMapName e i lump della mappa</summary>
    function ToBytes(const AMapName: string = 'MAP01'): TBytes;
    /// <summary>Il WAD aperto in memoria</summary>
    function ToSource(const AMapName: string = 'MAP01'): IWadSource;
    class function Name8(const AText: string): TWadName8; static;
  end;

implementation

uses
  DelphiDoom.Wad.Factory;

{ TMcpTestMap }

class function TMcpTestMap.Name8(const AText: string): TWadName8;
var
  LIndex: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  for LIndex := 1 to Length(AText) do
    Result[LIndex - 1] := AnsiChar(AText[LIndex]);
end;

constructor TMcpTestMap.Create;
const
  CORNERS: array[0..3, 0..1] of SmallInt = ((0, 0), (0, 256), (256, 256), (256, 0));
var
  LIndex: Integer;
begin
  inherited Create;
  WithNodes := True;
  SetLength(Vertexes, 4);
  SetLength(Linedefs, 4);
  SetLength(Sidedefs, 4);
  for LIndex := 0 to 3 do
  begin
    Vertexes[LIndex].X := CORNERS[LIndex, 0];
    Vertexes[LIndex].Y := CORNERS[LIndex, 1];
    Linedefs[LIndex] := Default(TWadLinedef);
    Linedefs[LIndex].Vertex1 := LIndex;
    Linedefs[LIndex].Vertex2 := (LIndex + 1) mod 4;
    Linedefs[LIndex].Flags := 1;
    Linedefs[LIndex].SideNumber[0] := LIndex;
    Linedefs[LIndex].SideNumber[1] := -1;
    Sidedefs[LIndex] := Default(TWadSidedef);
    Sidedefs[LIndex].MiddleTexture := Name8('STARTAN3');
    Sidedefs[LIndex].TopTexture := Name8('-');
    Sidedefs[LIndex].BottomTexture := Name8('-');
    Sidedefs[LIndex].Sector := 0;
  end;
  Linedefs[0].Special := 11;
  SetLength(Sectors, 1);
  Sectors[0] := Default(TWadSector);
  Sectors[0].FloorHeight := 0;
  Sectors[0].CeilingHeight := 128;
  Sectors[0].FloorTexture := Name8('FLOOR4_8');
  Sectors[0].CeilingTexture := Name8('CEIL3_5');
  Sectors[0].LightLevel := 160;
  SetLength(Things, 1);
  Things[0] := Default(TWadThing);
  Things[0].X := 128;
  Things[0].Y := 128;
  Things[0].Angle := 90;
  Things[0].ThingType := 1;
  Things[0].Options := 7;
end;

function TMcpTestMap.ToBytes(const AMapName: string): TBytes;
var
  LBuilder: IWadBuilder;

  procedure AddLump(const AName: string; const AData: Pointer; ASize: Integer);
  var
    LBytes: TBytes;
  begin
    if SameText(AName, Omit) then
      Exit;
    SetLength(LBytes, ASize);
    if ASize > 0 then
      Move(AData^, LBytes[0], ASize);
    LBuilder.AddLump(AName, LBytes);
  end;

var
  LFake: TBytes;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.AddLump(AMapName, nil);
  AddLump(LEVEL_LUMP_THINGS, Pointer(Things), Length(Things) * SizeOf(TWadThing));
  AddLump(LEVEL_LUMP_LINEDEFS, Pointer(Linedefs), Length(Linedefs) * SizeOf(TWadLinedef));
  AddLump(LEVEL_LUMP_SIDEDEFS, Pointer(Sidedefs), Length(Sidedefs) * SizeOf(TWadSidedef));
  AddLump(LEVEL_LUMP_VERTEXES, Pointer(Vertexes), Length(Vertexes) * SizeOf(TWadVertex));
  // i nodi non sono veri: il controllo guarda solo che ci siano
  SetLength(LFake, 28);
  FillChar(LFake[0], Length(LFake), 0);
  if WithNodes then
  begin
    AddLump(LEVEL_LUMP_SEGS, Pointer(LFake), SizeOf(TWadSeg));
    AddLump(LEVEL_LUMP_SSECTORS, Pointer(LFake), SizeOf(TWadSubsector));
    AddLump(LEVEL_LUMP_NODES, Pointer(LFake), SizeOf(TWadNode));
  end;
  AddLump(LEVEL_LUMP_SECTORS, Pointer(Sectors), Length(Sectors) * SizeOf(TWadSector));
  Result := LBuilder.ToBytes;
end;

function TMcpTestMap.ToSource(const AMapName: string): IWadSource;
begin
  Result := TWadFactory.OpenBytes('test.wad', ToBytes(AMapName));
end;

end.
