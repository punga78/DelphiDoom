{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TGreedTerrain, TGreedSlopes and TGreedWorld             }
{                                                                              }
{  The oracles are RF_GetFloorZ, RF_GetCeilingZ and ActivateSlopes of xGreed    }
{  as they were (arrays instead of the globals, padded with zeros after the     }
{  last tile: the original read what came after them)                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Greed.Terrain;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Greed.Types, DelphiDoom.Greed.Intf,
  DelphiDoom.Greed.World.Intf;

type
  [TestFixture]
  [Category('greed')]
  TTestGreedTerrain = class(TObject)
  private
    FWorld: IGreedWorld;
    function RandomMap(var ASeed: Cardinal): IGreedMap;
  public
    [Test]
    procedure DovrebbeDareLAltezzaDiUnPavimentoPiano;
    [Test]
    procedure DovrebbeAbbassareIlPavimentoNellAcqua;
    [Test]
    procedure DovrebbeDareLAltezzaDiUnPavimentoInPendenza;
    [Test]
    procedure DovrebbeDareLAltezzaDelSoffittoPiano;
    [Test]
    procedure DovrebbeDareGliStessiValoriDelCodiceOriginale;
  end;

  [TestFixture]
  [Category('greed')]
  TTestGreedSlopes = class(TObject)
  public
    [Test]
    procedure DovrebbeDareLeForme;
    [Test]
    procedure DovrebbeDareZeroFuoriDa49A63;
    [Test]
    procedure DovrebbeDareGliStessiFlagDelCodiceOriginale;
  end;

  [TestFixture]
  [Category('greed')]
  TTestGreedWorld = class(TObject)
  private
    FWorld: IGreedWorld;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeCopiareIPiani;
    [Test]
    procedure DovrebbeDareZeroFuoriDallaMappa;
    [Test]
    procedure DovrebbeSostituireLeDefinizioniVuoteCon56;
    [Test]
    procedure DovrebbeAttivarePendenzeEMappaFlags;
    [Test]
    procedure DovrebbeAggiungereUnaPortaEMarcareLaCasella;
    [Test]
    procedure DovrebbeSollevareConPiuDi32Porte;
    [Test]
    procedure DovrebbeSollevareConUnaPortaFuoriDallaMappa;
    [Test]
    procedure DovrebbeSollevareConPiuDi96AreeDiSpawn;
    [Test]
    procedure DovrebbeSvuotareLeListeCaricandoUnaMappa;
    [Test]
    procedure DovrebbeModificareUnaPortaUnaAreaEUnaCasella;
    [Test]
    procedure DovrebbeSollevareConUnIndiceSbagliato;
    [Test]
    procedure DovrebbeSollevareSenzaMappa;
    [Test]
    procedure DovrebbeDareConLaVistaGliStessiValoriDellInterfaccia;
    [Test]
    procedure DovrebbeDareZeroConLaVistaFuoriDallaMappa;
    [Test]
    procedure DovrebbeTenereValidaLaVistaDopoUnAltraMappa;
    [Test]
    procedure DovrebbeMostrareNellaVistaLeScrittureELePorte;
    [Test]
    procedure DovrebbeDareConLaVistaLeStesseAltezze;
  end;

implementation

uses
  DelphiDoom.Greed.Factory, DelphiDoom.Greed.World, DelphiDoom.Greed.Slopes, DelphiDoom.Greed.Terrain,
  DelphiDoom.Tests.Greed.Builders;

const
  FRACUNIT = 65536;
  TILEUNIT = 64 * FRACUNIT;
  MAPSIZE = 64;
  FL_FLOOR = 7;
  FL_CEILING = 56;
  FLS_FLOOR = 0;
  FLS_CEILING = 3;
  POLY_FLAT = 0;
  POLY_SLOPE = 1;
  POLY_ULTOLR = 2;
  POLY_URTOLL = 3;
  PAD = 80;

type
  TOldPlane = array[0..4095 + PAD] of Byte;

var
  OFloorPic, OFloorHeight, OCeilingHeight, OMapSlopes, OMapFlags: TOldPlane;

function OldFixedMul(const AA, AB: Integer): Integer;
begin
  Result := Integer((Int64(AA) * AB) shr 16);
end;

function OldShr(const AX, AN: Integer): Integer;
begin
  Result := AX shr AN;
  if (AX < 0) and (AN > 0) then
    Result := Result or (-1 shl (32 - AN));
end;

// ActivateSlopes of utils.pas
procedure OldActivateSlopes;
var
  LI, LJ, LMapspot: integer;
begin
  for LI := 0 to 63 do
    for LJ := 0 to 63 do
    begin
      LMapspot := LI * 64 + LJ;
      case OMapSlopes[LMapspot] of
      49:
        OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_SLOPE shl FLS_CEILING);
      50:
        OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_URTOLL shl FLS_CEILING);
      51:
        OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_ULTOLR shl FLS_CEILING);
      52:
        OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_SLOPE;
      53:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_SLOPE;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_URTOLL shl FLS_CEILING);
        end;
      54:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_SLOPE;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_ULTOLR shl FLS_CEILING);
        end;
      55:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_URTOLL;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_SLOPE shl FLS_CEILING);
        end;
      56:
         OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_URTOLL;
      57:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_URTOLL;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_ULTOLR shl FLS_CEILING);
        end;
      58:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_ULTOLR;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_SLOPE shl FLS_CEILING);
        end;
      59:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_ULTOLR;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_URTOLL shl FLS_CEILING);
        end;
      60:
        OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_ULTOLR;
      61:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_SLOPE;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_SLOPE shl FLS_CEILING);
        end;
      62:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_URTOLL;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_URTOLL shl FLS_CEILING);
        end;
      63:
        begin
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or POLY_ULTOLR;
          OMapFlags[LMapspot] := OMapFlags[LMapspot] or (POLY_ULTOLR shl FLS_CEILING);
        end;
      end;
    end;
end;

function OldGetFloorZ(const AX, AY: Integer): Integer;
var
  LH1, LH2, LH3, LH4: Integer;
  LTilex, LTiley, LMapspot: integer;
  LPolytype: integer;
  LFx, LFy: Integer;
  LTop, LBottom, LWater: Integer;
begin
  LTilex := OldShr(AX, (16 + 6));
  LTiley := OldShr(AY, (16 + 6));
  LMapspot := LTiley * MAPSIZE + LTilex;
  LPolytype := (OMapFlags[LMapspot] and FL_FLOOR) shr FLS_FLOOR;
  if (OFloorPic[LMapspot] >= 57) and (OFloorPic[LMapspot] <= 59) then
    LWater := -(20 * FRACUNIT)
  else
    LWater := 0;
  if LPolytype = POLY_FLAT then
  begin
    result := (OFloorHeight[LMapspot] * FRACUNIT) + LWater;
    exit;
  end;
  LH1 := OFloorHeight[LMapspot] * FRACUNIT;
  LH2 := OFloorHeight[LMapspot + 1] * FRACUNIT;
  LH3 := OFloorHeight[LMapspot + MAPSIZE] * FRACUNIT;
  LH4 := OFloorHeight[LMapspot + MAPSIZE + 1] * FRACUNIT;
  LFx := (AX and (TILEUNIT - 1)) div 64;
  LFy := (AY and (TILEUNIT - 1)) div 64;
  if LPolytype = POLY_SLOPE then
  begin
    if LH1 = LH2 then
      result := LH1 + OldFixedMul(LH3 - LH1, LFy) + LWater
    else
      result := LH1 + OldFixedMul(LH2 - LH1, LFx) + LWater;
    exit;
  end;
  if LPolytype = POLY_ULTOLR then
  begin
    if LFx > LFy then
      LH3 := LH1 - (LH2 - LH1)
    else
      LH2 := LH1 + (LH1 - LH3);
  end
  else
  begin
    if LFx < FRACUNIT - LFy then
      LH4 := LH2 + (LH2 - LH1)
    else
      LH1 := LH2 - (LH4 - LH2);
  end;
  LTop := LH1 + OldFixedMul(LH2 - LH1, LFx);
  LBottom := LH3 + OldFixedMul(LH4 - LH3, LFx);
  result := LTop + OldFixedMul(LBottom - LTop, LFy) + LWater;
end;

function OldGetCeilingZ(const AX, AY: Integer): Integer;
var
  LH1, LH2, LH3, LH4: Integer;
  LTilex, LTiley, LMapspot: integer;
  LPolytype: integer;
  LFx, LFy: Integer;
  LTop, LBottom: Integer;
begin
  LTilex := OldShr(AX, (16 + 6));
  LTiley := OldShr(AY, (16 + 6));
  LMapspot := LTiley * MAPSIZE + LTilex;
  LPolytype := (OMapFlags[LMapspot] and FL_CEILING) shr FLS_CEILING;
  if LPolytype = POLY_FLAT then
  begin
    result := OCeilingHeight[LMapspot] * FRACUNIT;
    exit;
  end;
  if LPolytype = POLY_SLOPE then
  begin
    LH1 := OCeilingHeight[LMapspot] * FRACUNIT;
    LH2 := OCeilingHeight[LMapspot + 1] * FRACUNIT;
    if LH1 = LH2 then
    begin
      LH3 := OCeilingHeight[LMapspot + MAPSIZE] * FRACUNIT;
      LFy := (AY and (TILEUNIT - 1)) div 64;
      result := LH1 + OldFixedMul(LH3 - LH1, LFy);
      exit;
    end
    else
    begin
      LFx := (AX and (TILEUNIT - 1)) div 64;
      result := LH1 + OldFixedMul(LH2 - LH1, LFx);
      exit;
    end;
  end;
  LH1 := OCeilingHeight[LMapspot] * FRACUNIT;
  LH2 := OCeilingHeight[LMapspot + 1] * FRACUNIT;
  LH3 := OCeilingHeight[LMapspot + MAPSIZE] * FRACUNIT;
  LH4 := OCeilingHeight[LMapspot + MAPSIZE + 1] * FRACUNIT;
  LFx := (AX and (TILEUNIT - 1)) div 64;
  LFy := (AY and (TILEUNIT - 1)) div 64;
  if LPolytype = POLY_ULTOLR then
  begin
    if LFx > LFy then
      LH3 := LH1 - (LH2 - LH1)
    else
      LH2 := LH1 + (LH1 - LH3);
  end
  else
  begin
    if LFx < FRACUNIT - LFy then
      LH4 := LH2 + (LH2 - LH1)
    else
      LH1 := LH2 - (LH4 - LH2);
  end;
  LTop := LH1 + OldFixedMul(LH2 - LH1, LFx);
  LBottom := LH3 + OldFixedMul(LH4 - LH3, LFx);
  result := LTop + OldFixedMul(LBottom - LTop, LFy);
end;

function Next(var ASeed: Cardinal): Cardinal;
begin
  ASeed := ASeed * 1664525 + 1013904223;
  Result := ASeed shr 8;
end;

function MapWith(const AValues: array of Byte; APlane: TGreedPlane; AFill: Byte): IGreedMap;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  LBytes := TGreedLumps.MapBytes(nil);
  FillChar(LBytes[Ord(APlane) * 4096], 4096, AFill);
  for LIndex := 0 to High(AValues) do
    LBytes[Ord(APlane) * 4096 + LIndex] := AValues[LIndex];
  Result := TGreedFactory.CreateMapReader.Read(LBytes);
end;

{ TTestGreedTerrain }

function TTestGreedTerrain.RandomMap(var ASeed: Cardinal): IGreedMap;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  LBytes := TGreedLumps.MapBytes(nil);
  for LIndex := 0 to High(LBytes) do
    LBytes[LIndex] := Byte(Next(ASeed));
  // the shapes and the water are common enough to be tried
  for LIndex := 0 to 4095 do
  begin
    case Next(ASeed) mod 4 of
      0: LBytes[Ord(gpMapSlopes) * 4096 + LIndex] := Byte(48 + Next(ASeed) mod 17);
      1: LBytes[Ord(gpMapSlopes) * 4096 + LIndex] := 0;
    end;
    if Next(ASeed) mod 3 = 0 then
      LBytes[Ord(gpFloorPic) * 4096 + LIndex] := Byte(55 + Next(ASeed) mod 6);
    // heights are small: a wall of 255 would overflow the products in a way that does not matter here
    LBytes[Ord(gpFloorHeight) * 4096 + LIndex] := LBytes[Ord(gpFloorHeight) * 4096 + LIndex] mod 100;
    LBytes[Ord(gpCeilingHeight) * 4096 + LIndex] := LBytes[Ord(gpCeilingHeight) * 4096 + LIndex] mod 100;
  end;
  Result := TGreedFactory.CreateMapReader.Read(LBytes);
end;

procedure TTestGreedTerrain.DovrebbeDareLAltezzaDiUnPavimentoPiano;
begin
  FWorld := TGreedWorld.Create;
  FWorld.Load(MapWith([], gpFloorHeight, 5));
  Assert.AreEqual(5 * FRACUNIT, TGreedTerrain.FloorZ(FWorld, 10 * 65536, 20 * 65536));
  Assert.AreEqual(5 * FRACUNIT, TGreedTerrain.FloorZ(FWorld, 63 * TILEUNIT + 1000, 63 * TILEUNIT + 1000));
end;

procedure TTestGreedTerrain.DovrebbeAbbassareIlPavimentoNellAcqua;
begin
  FWorld := TGreedWorld.Create;
  FWorld.Load(MapWith([], gpFloorHeight, 30));
  FWorld.SetValue(gpFloorPic, 0, 57);
  FWorld.SetValue(gpFloorPic, 1, 60);
  Assert.AreEqual(10 * FRACUNIT, TGreedTerrain.FloorZ(FWorld, 100, 100));
  Assert.AreEqual(30 * FRACUNIT, TGreedTerrain.FloorZ(FWorld, TILEUNIT + 100, 100));
end;

procedure TTestGreedTerrain.DovrebbeDareLAltezzaDiUnPavimentoInPendenza;
begin
  FWorld := TGreedWorld.Create;
  FWorld.Load(MapWith([0, 10], gpFloorHeight, 10));
  // the slope of the tile 0 goes from 0 on the west side to 10 on the east side: the middle is 5
  FWorld.SetMapFlags(0, GREED_POLY_SLOPE);
  Assert.AreEqual(5 * FRACUNIT, TGreedTerrain.FloorZ(FWorld, TILEUNIT div 2, 100));
  Assert.AreEqual(0, TGreedTerrain.FloorZ(FWorld, 0, 100));
end;

procedure TTestGreedTerrain.DovrebbeDareLAltezzaDelSoffittoPiano;
begin
  FWorld := TGreedWorld.Create;
  FWorld.Load(MapWith([], gpCeilingHeight, 64));
  Assert.AreEqual(64 * FRACUNIT, TGreedTerrain.CeilingZ(FWorld, 5000, 5000));
end;

procedure TTestGreedTerrain.DovrebbeDareGliStessiValoriDelCodiceOriginale;
var
  LSeed: Cardinal;
  LMap, LPoint, LSpot: Integer;
  LMapIntf: IGreedMap;
  LX, LY: Integer;
begin
  LSeed := 424242;
  for LMap := 1 to 12 do
  begin
    LMapIntf := RandomMap(LSeed);
    FWorld := TGreedWorld.Create;
    FWorld.Load(LMapIntf);
    FillChar(OFloorPic, SizeOf(OFloorPic), 0);
    FillChar(OFloorHeight, SizeOf(OFloorHeight), 0);
    FillChar(OCeilingHeight, SizeOf(OCeilingHeight), 0);
    FillChar(OMapSlopes, SizeOf(OMapSlopes), 0);
    FillChar(OMapFlags, SizeOf(OMapFlags), 0);
    Move(LMapIntf.Planes[gpFloorPic][0], OFloorPic, 4096);
    Move(LMapIntf.Planes[gpFloorHeight][0], OFloorHeight, 4096);
    Move(LMapIntf.Planes[gpCeilingHeight][0], OCeilingHeight, 4096);
    Move(LMapIntf.Planes[gpMapSlopes][0], OMapSlopes, 4096);
    OldActivateSlopes;
    for LSpot := 0 to 4095 do
      Assert.AreEqual<Integer>(OMapFlags[LSpot], FWorld.GetMapFlags(LSpot), 'flags ' + IntToStr(LSpot));
    for LPoint := 1 to 4000 do
    begin
      LX := Integer(Next(LSeed) mod (64 * Cardinal(TILEUNIT)));
      LY := Integer(Next(LSeed) mod (64 * Cardinal(TILEUNIT)));
      Assert.AreEqual(OldGetFloorZ(LX, LY), TGreedTerrain.FloorZ(FWorld, LX, LY),
        Format('floor %d, %d', [LX, LY]));
      Assert.AreEqual(OldGetCeilingZ(LX, LY), TGreedTerrain.CeilingZ(FWorld, LX, LY),
        Format('ceiling %d, %d', [LX, LY]));
    end;
  end;
end;

{ TTestGreedSlopes }

procedure TTestGreedSlopes.DovrebbeDareLeForme;
begin
  // 49: flat floor, sloped ceiling; 52: sloped floor, flat ceiling; 63: both from the upper left to the lower right
  Assert.AreEqual<Integer>(POLY_SLOPE shl FLS_CEILING, TGreedSlopes.FlagsOf(49));
  Assert.AreEqual<Integer>(POLY_SLOPE, TGreedSlopes.FlagsOf(52));
  Assert.AreEqual<Integer>(POLY_ULTOLR or (POLY_ULTOLR shl FLS_CEILING), TGreedSlopes.FlagsOf(63));
  Assert.AreEqual<Integer>(POLY_URTOLL, TGreedSlopes.FlagsOf(56));
end;

procedure TTestGreedSlopes.DovrebbeDareZeroFuoriDa49A63;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 255 do
    if (LIndex < 49) or (LIndex > 63) then
      Assert.AreEqual<Integer>(0, TGreedSlopes.FlagsOf(LIndex));
end;

procedure TTestGreedSlopes.DovrebbeDareGliStessiFlagDelCodiceOriginale;
var
  LValue, LSpot: Integer;
begin
  for LValue := 0 to 255 do
  begin
    FillChar(OMapSlopes, SizeOf(OMapSlopes), LValue);
    FillChar(OMapFlags, SizeOf(OMapFlags), 0);
    OldActivateSlopes;
    for LSpot := 0 to 4095 do
      Assert.AreEqual<Integer>(OMapFlags[LSpot], TGreedSlopes.FlagsOf(LValue), 'value ' + IntToStr(LValue));
  end;
end;

{ TTestGreedWorld }

procedure TTestGreedWorld.Setup;
begin
  FWorld := TGreedWorld.Create;
  FWorld.Load(MapWith([], gpFloorHeight, 0));
end;

procedure TTestGreedWorld.DovrebbeDareConLaVistaGliStessiValoriDellInterfaccia;
var
  LSeed: Cardinal;
  LBytes: TBytes;
  LIndex, LSpot: Integer;
  LPlane: TGreedPlane;
  LView: PGreedWorldView;
begin
  LSeed := 175;
  LBytes := TGreedLumps.MapBytes(nil);
  for LIndex := 0 to High(LBytes) do
    LBytes[LIndex] := Byte(Next(LSeed));
  FWorld.Load(TGreedFactory.CreateMapReader.Read(LBytes));
  LView := FWorld.View;
  for LPlane := Low(TGreedPlane) to High(TGreedPlane) do
    for LSpot := 0 to 4095 do
      if LView^.Value(LPlane, LSpot) <> FWorld.GetValue(LPlane, LSpot) then
        Assert.Fail(Format('plane %d spot %d', [Ord(LPlane), LSpot]));
  for LSpot := 0 to 4095 do
    if LView^.Flags(LSpot) <> FWorld.GetMapFlags(LSpot) then
      Assert.Fail(Format('mapflags spot %d', [LSpot]));
  Assert.IsTrue(LView = FWorld.View, 'the same view at every call');
end;

procedure TTestGreedWorld.DovrebbeDareZeroConLaVistaFuoriDallaMappa;
var
  LView: PGreedWorldView;
begin
  FWorld.Load(MapWith([], gpNorthWall, 9));
  FWorld.AddDoor(63, 63);
  LView := FWorld.View;
  Assert.AreEqual<Integer>(9, LView^.Value(gpNorthWall, 0));
  Assert.AreEqual<Integer>(9, LView^.Value(gpNorthWall, 4095));
  Assert.AreEqual<Integer>(0, LView^.Value(gpNorthWall, -1));
  Assert.AreEqual<Integer>(0, LView^.Value(gpNorthWall, 4096));
  Assert.AreEqual<Integer>(0, LView^.Value(gpNorthWall, Low(Integer)));
  Assert.AreEqual<Integer>(0, LView^.Value(gpNorthWall, High(Integer)));
  Assert.AreEqual<Integer>(GREED_FL_DOOR, LView^.Flags(4095));
  Assert.AreEqual<Integer>(0, LView^.Flags(-5));
  Assert.AreEqual<Integer>(0, LView^.Flags(4096));
end;

procedure TTestGreedWorld.DovrebbeTenereValidaLaVistaDopoUnAltraMappa;
var
  LView: PGreedWorldView;
  LTiles: PGreedTiles;
begin
  LView := FWorld.View;
  LTiles := LView^.Planes[gpNorthWall];
  FWorld.Load(MapWith([1, 2, 3], gpNorthWall, 9));
  Assert.IsTrue(LTiles = LView^.Planes[gpNorthWall], 'the plane did not move');
  Assert.AreEqual<Integer>(2, LView^.Value(gpNorthWall, 1));
  FWorld.Load(MapWith([4], gpNorthWall, 7));
  Assert.IsTrue(LTiles = LView^.Planes[gpNorthWall], 'the plane did not move');
  Assert.AreEqual<Integer>(4, LTiles^[0]);
  Assert.AreEqual<Integer>(7, LTiles^[4095]);
  Assert.AreEqual<Integer>(0, LView^.DoorCount^);
end;

procedure TTestGreedWorld.DovrebbeMostrareNellaVistaLeScrittureELePorte;
var
  LView: PGreedWorldView;
  LIndex: Integer;
  LDoor: TGreedDoor;
begin
  LView := FWorld.View;
  FWorld.SetValue(gpMapSprites, 130, 64);
  Assert.AreEqual<Integer>(64, LView^.Value(gpMapSprites, 130));
  LView^.Planes[gpMapSprites]^[131] := 5;
  Assert.AreEqual<Integer>(5, FWorld.GetValue(gpMapSprites, 131));
  FWorld.SetMapFlags(7, 3);
  Assert.AreEqual<Integer>(3, LView^.Flags(7));
  FWorld.AddDoor(1, 1);
  LIndex := FWorld.AddDoor(10, 20);
  Assert.AreEqual<Integer>(2, LView^.DoorCount^);
  Assert.AreEqual(10, LView^.Doors^[LIndex].TileX);
  Assert.AreEqual(20, LView^.Doors^[LIndex].TileY);
  LView^.Doors^[LIndex].Opening := True;
  LView^.Doors^[LIndex].Timer := 33;
  LDoor := FWorld.GetDoor(LIndex);
  Assert.IsTrue(LDoor.Opening);
  Assert.AreEqual(33, LDoor.Timer);
  LDoor.Position := 12345;
  FWorld.SetDoor(LIndex, LDoor);
  Assert.AreEqual(12345, LView^.Doors^[LIndex].Position);
end;

procedure TTestGreedWorld.DovrebbeDareConLaVistaLeStesseAltezze;
var
  LSeed: Cardinal;
  LBytes: TBytes;
  LIndex, LX, LY: Integer;
begin
  LSeed := 20261114;
  LBytes := TGreedLumps.MapBytes(nil);
  for LIndex := 0 to High(LBytes) do
    LBytes[LIndex] := Byte(Next(LSeed));
  for LIndex := 0 to 4095 do
    LBytes[Ord(gpMapSlopes) * 4096 + LIndex] := Byte(48 + Next(LSeed) mod 17);
  FWorld.Load(TGreedFactory.CreateMapReader.Read(LBytes));
  for LIndex := 1 to 5000 do
  begin
    // from a tile before the map to a tile after it
    LX := (Integer(Next(LSeed) mod 66) - 1) * 64 * 65536;
    LX := LX + Integer(Next(LSeed) mod (64 * 65536));
    LY := (Integer(Next(LSeed) mod 66) - 1) * 64 * 65536;
    LY := LY + Integer(Next(LSeed) mod (64 * 65536));
    if TGreedTerrain.FloorZ(FWorld, LX, LY) <> TGreedTerrain.FloorZ(FWorld.View, LX, LY) then
      Assert.Fail(Format('floor %d %d', [LX, LY]));
    if TGreedTerrain.CeilingZ(FWorld, LX, LY) <> TGreedTerrain.CeilingZ(FWorld.View, LX, LY) then
      Assert.Fail(Format('ceiling %d %d', [LX, LY]));
  end;
end;

procedure TTestGreedWorld.DovrebbeCopiareIPiani;
begin
  FWorld.Load(MapWith([1, 2, 3], gpNorthWall, 9));
  Assert.AreEqual<Integer>(2, FWorld.GetValue(gpNorthWall, 1));
  Assert.AreEqual<Integer>(9, FWorld.GetValue(gpNorthWall, 4095));
end;

procedure TTestGreedWorld.DovrebbeDareZeroFuoriDallaMappa;
begin
  Assert.AreEqual<Integer>(0, FWorld.GetValue(gpNorthWall, -1));
  Assert.AreEqual<Integer>(0, FWorld.GetValue(gpNorthWall, 4096));
  Assert.AreEqual<Integer>(0, FWorld.GetMapFlags(-5));
  Assert.AreEqual<Integer>(0, FWorld.GetMapFlags(5000));
end;

procedure TTestGreedWorld.DovrebbeSostituireLeDefinizioniVuoteCon56;
begin
  FWorld.Load(MapWith([0, 7], gpFloorDef, 0));
  Assert.AreEqual<Integer>(56, FWorld.GetValue(gpFloorDef, 0));
  Assert.AreEqual<Integer>(7, FWorld.GetValue(gpFloorDef, 1));
  FWorld.Load(MapWith([], gpCeilingDef, 0));
  Assert.AreEqual<Integer>(56, FWorld.GetValue(gpCeilingDef, 100));
  FWorld.Load(MapWith([], gpCeilingDef, 3));
  Assert.AreEqual<Integer>(3, FWorld.GetValue(gpCeilingDef, 100));
end;

procedure TTestGreedWorld.DovrebbeAttivarePendenzeEMappaFlags;
begin
  FWorld.Load(MapWith([49, 56, 99], gpMapSlopes, 0));
  Assert.AreEqual<Integer>(POLY_SLOPE shl FLS_CEILING, FWorld.GetMapFlags(0));
  Assert.AreEqual<Integer>(POLY_URTOLL, FWorld.GetMapFlags(1));
  Assert.AreEqual<Integer>(0, FWorld.GetMapFlags(2));
end;

procedure TTestGreedWorld.DovrebbeAggiungereUnaPortaEMarcareLaCasella;
var
  LIndex: Integer;
  LDoor: TGreedDoor;
begin
  LIndex := FWorld.AddDoor(5, 3);
  Assert.AreEqual(0, LIndex);
  Assert.AreEqual(1, FWorld.DoorCount);
  LDoor := FWorld.GetDoor(0);
  Assert.AreEqual(5, LDoor.TileX);
  Assert.AreEqual(3, LDoor.TileY);
  Assert.AreEqual<Integer>(GREED_FL_DOOR, FWorld.GetMapFlags(3 * 64 + 5) and GREED_FL_DOOR);
end;

procedure TTestGreedWorld.DovrebbeSollevareConPiuDi32Porte;
var
  LIndex: Integer;
begin
  for LIndex := 1 to GREED_MAX_DOORS do
    FWorld.AddDoor(LIndex, 0);
  Assert.WillRaise(
    procedure
    begin
      FWorld.AddDoor(40, 0);
    end, EGreedException);
end;

procedure TTestGreedWorld.DovrebbeSollevareConUnaPortaFuoriDallaMappa;
begin
  Assert.WillRaise(
    procedure
    begin
      FWorld.AddDoor(64, 0);
    end, EGreedDataException);
  Assert.WillRaise(
    procedure
    begin
      FWorld.AddDoor(0, -1);
    end, EGreedDataException);
  Assert.AreEqual(0, FWorld.DoorCount);
end;

procedure TTestGreedWorld.DovrebbeSollevareConPiuDi96AreeDiSpawn;
var
  LIndex: Integer;
begin
  for LIndex := 1 to GREED_MAX_SPAWN_AREAS do
    FWorld.AddSpawnArea;
  Assert.WillRaise(
    procedure
    begin
      FWorld.AddSpawnArea;
    end, EGreedException);
end;

procedure TTestGreedWorld.DovrebbeSvuotareLeListeCaricandoUnaMappa;
begin
  FWorld.AddDoor(1, 1);
  FWorld.AddSpawnArea;
  FWorld.Load(MapWith([], gpFloorHeight, 0));
  Assert.AreEqual(0, FWorld.DoorCount);
  Assert.AreEqual(0, FWorld.SpawnAreaCount);
  // and the door flag of the old map is gone
  Assert.AreEqual<Integer>(0, FWorld.GetMapFlags(65));
end;

procedure TTestGreedWorld.DovrebbeModificareUnaPortaUnaAreaEUnaCasella;
var
  LDoor: TGreedDoor;
  LArea: TGreedSpawnArea;
begin
  FWorld.AddDoor(2, 2);
  LDoor := FWorld.GetDoor(0);
  LDoor.Open := True;
  LDoor.Position := 64 * FRACUNIT;
  FWorld.SetDoor(0, LDoor);
  Assert.IsTrue(FWorld.GetDoor(0).Open);
  Assert.AreEqual(64 * FRACUNIT, FWorld.GetDoor(0).Position);
  FWorld.AddSpawnArea;
  LArea := FWorld.GetSpawnArea(0);
  LArea.Kind := 12;
  FWorld.SetSpawnArea(0, LArea);
  Assert.AreEqual(12, FWorld.GetSpawnArea(0).Kind);
  FWorld.SetValue(gpFloorPic, 7, 33);
  Assert.AreEqual<Integer>(33, FWorld.GetValue(gpFloorPic, 7));
  FWorld.SetMapFlags(7, 3);
  Assert.AreEqual<Integer>(3, FWorld.GetMapFlags(7));
end;

procedure TTestGreedWorld.DovrebbeSollevareConUnIndiceSbagliato;
begin
  Assert.WillRaise(
    procedure
    begin
      FWorld.GetDoor(0);
    end, EGreedException);
  Assert.WillRaise(
    procedure
    begin
      FWorld.GetSpawnArea(0);
    end, EGreedException);
  Assert.WillRaise(
    procedure
    begin
      FWorld.SetValue(gpFloorPic, 4096, 1);
    end, EGreedDataException);
  Assert.WillRaise(
    procedure
    begin
      FWorld.SetMapFlags(-1, 1);
    end, EGreedDataException);
end;

procedure TTestGreedWorld.DovrebbeSollevareSenzaMappa;
begin
  Assert.WillRaise(
    procedure
    begin
      FWorld.Load(nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestGreedTerrain);
  TDUnitX.RegisterTestFixture(TTestGreedSlopes);
  TDUnitX.RegisterTestFixture(TTestGreedWorld);

end.
