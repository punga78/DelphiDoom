{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the collision library - the model of the triangles of  }
{  a render model (synthetic cubes)                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Collision.RenderModel;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.Collision.Model, DelphiDoom.Geometry.TraceModel;

type
  [TestFixture]
  [Category('Collision')]
  TTestCollisionRenderModel = class
  strict private
    FMaterials: TObjectList<TCollisionMaterial>;
    FManager: ICollisionModelManager;
    function Material(AContents: Integer; ACollisionSurface: Boolean = False): TCollisionMaterial;
    function Cube(AMaterial: TCollisionMaterial; AHalf: Single): TCollisionRenderSurface;
    function Add(const ASurfaces: TArray<TCollisionRenderSurface>): Integer;
  public
    /// <summary>A manager with no model</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the manager and the materials</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>Twelve triangles become six faces on eight vertices</summary>
    [Test]
    procedure DovrebbeFondereITriangoliDelleFacceDiUnCubo;
    /// <summary>The model is an enclosed convex hull with the planes outwards</summary>
    [Test]
    procedure DovrebbeDareUnTraceModelConvesso;
    /// <summary>With a collision surface the other surfaces are not read</summary>
    [Test]
    procedure DovrebbeUsareSoloLeSuperficiDiCollisione;
    /// <summary>A surface without contents is skipped</summary>
    [Test]
    procedure DovrebbeSaltareLeSuperficiSenzaContenuti;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Builder,
  DelphiDoom.Collision.Factory, DelphiDoom.Tests.Collision.Support;

const
  // the corner i has x, y and z positive where the bits 0, 1 and 2 of i are set; clockwise seen from outside
  CUBE_INDEXES: array[0..35] of Integer = (
    0, 3, 2, 0, 1, 3,
    4, 7, 5, 4, 6, 7,
    0, 5, 1, 0, 4, 5,
    2, 7, 6, 2, 3, 7,
    0, 6, 4, 0, 2, 6,
    1, 7, 3, 1, 5, 7);
  CUBE_HALF = 8;
  CUBE_MODEL = 'models/cube.lwo';

procedure TTestCollisionRenderModel.Setup;
begin
  FMaterials := TObjectList<TCollisionMaterial>.Create(True);
  FManager := TCollisionFactory.CreateManager(CreateDoom3Catalog, nil);
end;

procedure TTestCollisionRenderModel.TearDown;
begin
  FManager := nil;
  FreeAndNil(FMaterials);
end;

function TTestCollisionRenderModel.Material(AContents: Integer; ACollisionSurface: Boolean): TCollisionMaterial;
begin
  Result := TCollisionMaterial.Create(Format('material%d', [FMaterials.Count]), AContents, False, ACollisionSurface);
  FMaterials.Add(Result);
end;

function TTestCollisionRenderModel.Cube(AMaterial: TCollisionMaterial; AHalf: Single): TCollisionRenderSurface;
var
  LIndex: Integer;
  LSign: array[Boolean] of Single;
begin
  LSign[False] := -AHalf;
  LSign[True] := AHalf;
  Result.Material := AMaterial;
  SetLength(Result.Positions, 8);
  for LIndex := 0 to 7 do
    Result.Positions[LIndex] := TIdVec3.Create(LSign[(LIndex and 1) <> 0], LSign[(LIndex and 2) <> 0],
      LSign[(LIndex and 4) <> 0]);
  SetLength(Result.Indexes, Length(CUBE_INDEXES));
  for LIndex := 0 to High(CUBE_INDEXES) do
    Result.Indexes[LIndex] := CUBE_INDEXES[LIndex];
end;

function TTestCollisionRenderModel.Add(const ASurfaces: TArray<TCollisionRenderSurface>): Integer;
var
  LBuilder: TCollisionModelBuilder;
  LBounds: TGeoBounds;
begin
  LBounds := Bounds3(-16, -16, -16, 16, 16, 16);
  LBuilder := TCollisionFactory.CreateBuilder(nil);
  try
    Result := FManager.AddModel(LBuilder.BuildFromRenderModel(CUBE_MODEL, LBounds, ASurfaces));
  finally
    LBuilder.Free;
  end;
end;

procedure TTestCollisionRenderModel.DovrebbeFondereITriangoliDelleFacceDiUnCubo;
var
  LHandle: Integer;
  LTraceModel: TTraceModel;
begin
  LHandle := Add([Cube(Material(CONTENTS_SOLID), CUBE_HALF)]);
  LTraceModel := TTraceModel.Create;
  try
    Assert.IsTrue(FManager.TrmFromModel(LHandle, LTraceModel));
    Assert.AreEqual(6, Integer(LTraceModel.NumPolys));
    Assert.AreEqual(8, Integer(LTraceModel.NumVerts));
    Assert.AreEqual(12, Integer(LTraceModel.NumEdges));
  finally
    LTraceModel.Free;
  end;
end;

procedure TTestCollisionRenderModel.DovrebbeDareUnTraceModelConvesso;
var
  LHandle: Integer;
  LContents: Integer;
  LBounds: TGeoBounds;
  LTraceModel: TTraceModel;
begin
  LHandle := Add([Cube(Material(CONTENTS_SOLID), CUBE_HALF)]);
  Assert.AreEqual(CUBE_MODEL, FManager.GetModelName(LHandle));
  Assert.IsTrue(FManager.GetModelContents(LHandle, LContents));
  Assert.AreEqual(Integer(CONTENTS_SOLID), LContents);
  Assert.IsTrue(FManager.GetModelBounds(LHandle, LBounds));
  Assert.AreEqual<Single>(-CUBE_HALF, LBounds.Mins.X);
  Assert.AreEqual<Single>(CUBE_HALF, LBounds.Maxs.Z);
  LTraceModel := TTraceModel.Create;
  try
    Assert.IsTrue(FManager.TrmFromModel(LHandle, LTraceModel));
    Assert.IsTrue(LTraceModel.IsConvex);
  finally
    LTraceModel.Free;
  end;
end;

procedure TTestCollisionRenderModel.DovrebbeUsareSoloLeSuperficiDiCollisione;
var
  LHandle: Integer;
  LBounds: TGeoBounds;
begin
  LHandle := Add([Cube(Material(CONTENTS_SOLID), 12), Cube(Material(CONTENTS_SOLID, True), CUBE_HALF)]);
  Assert.IsTrue(FManager.GetModelBounds(LHandle, LBounds));
  Assert.AreEqual<Single>(CUBE_HALF, LBounds.Maxs.X);
end;

procedure TTestCollisionRenderModel.DovrebbeSaltareLeSuperficiSenzaContenuti;
var
  LHandle: Integer;
  LBounds: TGeoBounds;
begin
  LHandle := Add([Cube(Material(0), 12), Cube(Material(CONTENTS_SOLID), CUBE_HALF)]);
  Assert.IsTrue(FManager.GetModelBounds(LHandle, LBounds));
  Assert.AreEqual<Single>(CUBE_HALF, LBounds.Maxs.X);
end;

end.
