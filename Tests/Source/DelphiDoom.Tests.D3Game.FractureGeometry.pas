{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the cut of a brittle pane    }
{                                                                              }
{  This program is free software; you can redistribute it and/or               }
{  modify it under the terms of the GNU General Public License                 }
{  as published by the Free Software Foundation; either version 2              }
{  of the License, or (at your option) any later version.                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FractureGeometry;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.TexturedWinding, DelphiDoom.D3Game.Fracture.Shard;

type
  /// <summary>
  ///   Fracture_r, FindNeighbours, the islands of DropFloatingIslands, the projection of ProjectDecal and the fading
  ///   (attesi ricavati a mano da BrittleFracture.cpp; nessun oracolo del C++)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFractureGeometry = class
  strict private
    FShards: TObjectList<TD3FractureShard>;
    FRandomCount: Integer;
    class function Square(const ASize: Single): TGeoTexturedWinding; static;
    procedure CutSquare(const ASize, AMaxShardArea, ARandom: Single);
    procedure AddGrid(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Smaller than the area: one shard around its center, no random number</summary>
    [Test]
    procedure SottoLAreaMassimaDovrebbeDareUnaSolaScheggia;
    /// <summary>Every cut draws one number and adds one shard; nothing of the pane is lost</summary>
    [Test]
    [TestCase('asse', '0')]
    [TestCase('obliquo', '0.13')]
    [TestCase('oltre mezzo giro', '0.77')]
    procedure IlTaglioDovrebbeConservareLAreaEConsumareUnNumeroPerTaglio(const ARandom: Single);
    /// <summary>The texture coordinates of a point follow its position</summary>
    [Test]
    procedure IlTaglioDovrebbeConservareLeCoordinateDiTexture;
    /// <summary>A grid of 3 by 3: the middle one has four neighbours and is not at the edge, the corners have two</summary>
    [Test]
    procedure DovrebbeTrovareIVicini;
    /// <summary>With the ring around it dropped the middle one floats; the whole grid holds to the frame</summary>
    [Test]
    procedure LIsolaSenzaBordoDovrebbeCadere;
    /// <summary>The point of the hit is the middle of the texture; the shards out of the square get nothing</summary>
    [Test]
    procedure LaDecalcomaniaDovrebbeStareSoloSulleScheggeVicine;
    /// <summary>1 for two seconds after the drop, a half after 3.5, nothing after 5</summary>
    [Test]
    procedure DovrebbeSvanireTraDueECinqueSecondi;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Game.Fracture.Geometry,
  DelphiDoom.D3Game.Fracture.Decals, DelphiDoom.D3Game.Fracture.RenderModel;

const
  CELL: Single = 10;
  TOLERANCE: Single = 0.01;

procedure TTestD3GameFractureGeometry.Setup;
begin
  FShards := TObjectList<TD3FractureShard>.Create;
  FRandomCount := 0;
end;

procedure TTestD3GameFractureGeometry.TearDown;
begin
  FreeAndNil(FShards);
end;

// on the plane x = 0, around the origin; s and t are y and z
class function TTestD3GameFractureGeometry.Square(const ASize: Single): TGeoTexturedWinding;
var
  LHalf: Single;
begin
  LHalf := ASize / 2;
  Result := TGeoTexturedWinding.Create;
  Result.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(0, -LHalf, -LHalf), -LHalf, -LHalf));
  Result.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(0, -LHalf, LHalf), -LHalf, LHalf));
  Result.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(0, LHalf, LHalf), LHalf, LHalf));
  Result.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(0, LHalf, -LHalf), LHalf, -LHalf));
end;

procedure TTestD3GameFractureGeometry.CutSquare(const ASize, AMaxShardArea, ARandom: Single);
var
  LSelf: TTestD3GameFractureGeometry;
  LRandom: Single;
  LGeometry: TD3FractureGeometry;
  LWinding: TGeoTexturedWinding;
begin
  LSelf := Self;
  LRandom := ARandom;
  LWinding := Square(ASize);
  LGeometry := TD3FractureGeometry.Create(AMaxShardArea,
    function: Single
    begin
      Inc(LSelf.FRandomCount);
      Result := LRandom;
    end);
  try
    LGeometry.Fracture(LWinding,
      procedure(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3)
      begin
        LSelf.FShards.Add(TD3FractureShard.Create(AWinding, ACenter, TIdMat3.Identity));
      end);
  finally
    LGeometry.Free;
    LWinding.Free;
  end;
end;

procedure TTestD3GameFractureGeometry.AddGrid(const ACount: Integer);
var
  LRow, LColumn: Integer;
  LWinding: TGeoTexturedWinding;
begin
  LWinding := Square(CELL);
  try
    for LRow := 0 to ACount - 1 do
      for LColumn := 0 to ACount - 1 do
        FShards.Add(TD3FractureShard.Create(LWinding, TIdVec3.Create(0, LColumn * CELL, LRow * CELL),
          TIdMat3.Identity));
  finally
    LWinding.Free;
  end;
  TD3FractureGeometry.FindNeighbours(FShards);
end;

procedure TTestD3GameFractureGeometry.SottoLAreaMassimaDovrebbeDareUnaSolaScheggia;
begin
  CutSquare(20, 401, 0.5);
  Assert.AreEqual(NativeInt(1), FShards.Count);
  Assert.AreEqual(0, FRandomCount, 'no cut, no number');
  Assert.IsTrue(FShards[0].Origin.Compare(TIdVec3.Create(0, 0, 0), TOLERANCE));
  Assert.AreEqual(4, FShards[0].Winding.NumPoints);
end;

procedure TTestD3GameFractureGeometry.IlTaglioDovrebbeConservareLAreaEConsumareUnNumeroPerTaglio(
  const ARandom: Single);
var
  LShard: TD3FractureShard;
  LArea: Single;
begin
  CutSquare(40, 200, ARandom);
  LArea := 0;
  for LShard in FShards do
  begin
    Assert.IsTrue(LShard.Winding.GetArea < 200, 'smaller than the area');
    Assert.IsTrue(LShard.Winding.GetCenter.Length < TOLERANCE, 'around its center');
    LArea := LArea + LShard.Winding.GetArea;
  end;
  Assert.AreEqual(Single(1600), LArea, Single(1), 'the whole pane');
  Assert.IsTrue(FShards.Count > 8, 'more than area / maxShardArea');
  Assert.AreEqual(FRandomCount, Integer(FShards.Count - 1), 'a number for every cut');
end;

procedure TTestD3GameFractureGeometry.IlTaglioDovrebbeConservareLeCoordinateDiTexture;
var
  LShard: TD3FractureShard;
  LPoint: TGeoTexturedPoint;
  LWorld: TIdVec3;
  LIndex: Integer;
begin
  CutSquare(40, 200, 0.3);
  for LShard in FShards do
    for LIndex := 0 to LShard.Winding.NumPoints - 1 do
    begin
      LPoint := LShard.Winding[LIndex];
      LWorld := LShard.Origin + LPoint.Xyz;
      Assert.AreEqual(LWorld.Y, LPoint.S, TOLERANCE, 's');
      Assert.AreEqual(LWorld.Z, LPoint.T, TOLERANCE, 't');
    end;
end;

procedure TTestD3GameFractureGeometry.DovrebbeTrovareIVicini;
begin
  AddGrid(3);
  Assert.AreEqual(NativeInt(4), FShards[4].Neighbours.Count, 'the middle');
  Assert.IsFalse(FShards[4].AtEdge, 'the middle holds to nothing but the others');
  Assert.AreEqual(NativeInt(2), FShards[0].Neighbours.Count, 'a corner');
  Assert.IsTrue(FShards[0].AtEdge, 'a corner is at the edge');
  Assert.AreEqual(NativeInt(3), FShards[1].Neighbours.Count, 'a side');
  Assert.IsTrue(FShards[1].AtEdge);
end;

procedure TTestD3GameFractureGeometry.LIsolaSenzaBordoDovrebbeCadere;
var
  LIndex: Integer;
  LFloating: TArray<TD3FractureShard>;
begin
  AddGrid(3);
  Assert.AreEqual(0, Integer(Length(TD3FractureGeometry.FloatingIslands(FShards))), 'the whole pane holds');
  Assert.AreEqual(1, FShards[8].IslandNum, 'one island');
  for LIndex := 0 to FShards.Count - 1 do
    if LIndex <> 4 then
    begin
      FShards[LIndex].Leave;
      FShards[LIndex].DroppedTime := 0;
    end;
  Assert.AreEqual(NativeInt(0), FShards[4].Neighbours.Count, 'the neighbours left it too');
  LFloating := TD3FractureGeometry.FloatingIslands(FShards);
  Assert.AreEqual(1, Integer(Length(LFloating)));
  Assert.AreSame(FShards[4], LFloating[0]);
end;

procedure TTestD3GameFractureGeometry.LaDecalcomaniaDovrebbeStareSoloSulleScheggeVicine;
var
  LDecals: TD3FractureDecals;
  LDecal: TGeoTexturedWinding;
  LIndex: Integer;
  LSumS, LSumT: Single;
begin
  AddGrid(5);
  // on the first corner: a square of 10 turned by nothing reaches its cell and touches the next ones
  LDecals := TD3FractureDecals.Create(FShards[0].Origin, TIdVec3.Create(1, 0, 0), CELL, 0);
  try
    Assert.IsTrue(LDecals.Project(FShards) < 5, 'not on the far ones');
  finally
    LDecals.Free;
  end;
  Assert.AreEqual(NativeInt(0), FShards[24].Decals.Count, 'the opposite corner');
  Assert.AreEqual(NativeInt(1), FShards[0].Decals.Count, 'the one that was hit');
  LDecal := FShards[0].Decals[0];
  LSumS := 0;
  LSumT := 0;
  for LIndex := 0 to 3 do
  begin
    LSumS := LSumS + LDecal[LIndex].S;
    LSumT := LSumT + LDecal[LIndex].T;
    Assert.IsTrue(LDecal[LIndex].Xyz.Compare(FShards[0].Winding[LIndex].Xyz), 'the points of the shard');
  end;
  Assert.AreEqual(Single(0.5), LSumS / 4, TOLERANCE, 's of the point of the hit');
  Assert.AreEqual(Single(0.5), LSumT / 4, TOLERANCE, 't of the point of the hit');
end;

procedure TTestD3GameFractureGeometry.DovrebbeSvanireTraDueECinqueSecondi;
begin
  AddGrid(1);
  Assert.AreEqual(Single(1), TD3FractureRenderModel.Fade(FShards[0], 10000), 'in the pane');
  FShards[0].DroppedTime := 1000;
  Assert.AreEqual(Single(1), TD3FractureRenderModel.Fade(FShards[0], 3000));
  Assert.AreEqual(Single(0.5), TD3FractureRenderModel.Fade(FShards[0], 4500), Single(0.0001));
  Assert.AreEqual(Single(0), TD3FractureRenderModel.Fade(FShards[0], 6000), Single(0.0001));
end;

end.
