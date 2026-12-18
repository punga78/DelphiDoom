{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the collision models of a    }
{  map                                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MapCollision;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.MapFile.Map, DelphiDoom.D3Game.MapCollision.Intf,
  DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMapCollision = class
  strict private
    FRig: TD3MapRig;
    FMap: TMapFile;
    FCollision: ID3MapCollision;
    procedure PutModelFile(const ACrc: Cardinal);
    function WorldTop: Single;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCostruireIModelliDallaMappa;
    [Test]
    procedure DovrebbeLeggereIlFileCmDellaStessaGeometria;
    [Test]
    procedure DovrebbeScartareIlFileCmDiUnaltraGeometria;
    [Test]
    procedure DovrebbeLiberareIModelli;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Geometry.Bounds, DelphiDoom.MapFile.Factory,
  DelphiDoom.D3Game.MapCollision, DelphiDoom.Tests.Shared.Files;

const
  // the map file CRC written in Tests\Data\Collision\Doom3\room.cm
  SRoomCrc = '3275716229';
  // the floor of the map of the rig ends at 0, the room of room.cm is much taller
  FLOOR_TOP_LIMIT = 10;
  ROOM_TOP_LIMIT = 100;

procedure TTestD3GameMapCollision.Setup;
var
  LFiles: IIdLibFileSystem;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap('a', '');
  LFiles := FRig.Scripts.Files;
  FMap := TMapFileFactory.CreateReader(LFiles).Parse('maps/a');
  FCollision := TD3MapCollision.Create(FRig.Collision, FRig.Catalog, LFiles, nil, nil);
end;

procedure TTestD3GameMapCollision.TearDown;
begin
  FCollision := nil;
  FreeAndNil(FMap);
  FreeAndNil(FRig);
end;

procedure TTestD3GameMapCollision.PutModelFile(const ACrc: Cardinal);
var
  LText: string;
begin
  LText := TFile.ReadAllText(TTestFiles.DataFile('Collision', 'Doom3\room.cm'));
  Assert.IsTrue(LText.Contains(SRoomCrc), 'il CRC di room.cm');
  FRig.Scripts.Files.SetFile('maps/a.cm', AnsiString(LText.Replace(SRoomCrc, UIntToStr(ACrc))));
end;

function TTestD3GameMapCollision.WorldTop: Single;
var
  LHandle: Integer;
  LBounds: TGeoBounds;
begin
  LHandle := FRig.Collision.FindModel('worldMap');
  Assert.IsTrue(LHandle >= 0, 'worldMap');
  Assert.IsTrue(FRig.Collision.GetModelBounds(LHandle, LBounds));
  Result := LBounds.Maxs.Z;
end;

procedure TTestD3GameMapCollision.DovrebbeCostruireIModelliDallaMappa;
begin
  FCollision.LoadMap(FMap);
  Assert.IsTrue(WorldTop < FLOOR_TOP_LIMIT);
end;

procedure TTestD3GameMapCollision.DovrebbeLeggereIlFileCmDellaStessaGeometria;
begin
  PutModelFile(FMap.GeometryCrc);
  FCollision.LoadMap(FMap);
  Assert.IsTrue(WorldTop > ROOM_TOP_LIMIT);
end;

procedure TTestD3GameMapCollision.DovrebbeScartareIlFileCmDiUnaltraGeometria;
begin
  PutModelFile(FMap.GeometryCrc + 1);
  FCollision.LoadMap(FMap);
  Assert.IsTrue(WorldTop < FLOOR_TOP_LIMIT);
end;

procedure TTestD3GameMapCollision.DovrebbeLiberareIModelli;
begin
  FCollision.LoadMap(FMap);
  FCollision.FreeMap;
  Assert.AreEqual(-1, FRig.Collision.FindModel('worldMap'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMapCollision);

end.
