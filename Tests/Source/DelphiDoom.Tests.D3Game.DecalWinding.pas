{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the winding of a decal and   }
{  the planes of an overlay                                                    }
{                                                                              }
{  Expected values worked out by hand from Game_local.cpp                      }
{  (idGameLocal::ProjectDecal) and Entity.cpp (idEntity::ProjectOverlay),      }
{  with the approximations of idMath::SinCos16 and InvSqrt in the tolerance.   }
{  No C++ parity.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.DecalWinding;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameDecalWinding = class
  public
    [Test]
    procedure DovrebbeMettereIlQuadratoDavantiEProiettareDaDietro;
    [Test]
    procedure DovrebbeProiettareDallOrigineSenzaParallelo;
    [Test]
    procedure DovrebbeNormalizzareLaDirezione;
    [Test]
    procedure DovrebbeFareIPianiDellOverlayNelloSpazioDellEntita;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.Decal.Types,
  DelphiDoom.D3Game.DecalWinding;

const
  // SinCos16 and InvSqrt are approximations
  TOLERANCE = 0.01;
  HALF_PI = Pi / 2;

procedure CheckPoint(const APoint: TIdVec3; const AX, AY, AZ: Single; const AWhat: string);
begin
  Assert.AreEqual(AX, APoint.X, TOLERANCE, AWhat + ' x');
  Assert.AreEqual(AY, APoint.Y, TOLERANCE, AWhat + ' y');
  Assert.AreEqual(AZ, APoint.Z, TOLERANCE, AWhat + ' z');
end;

{ TTestD3GameDecalWinding }

procedure TTestD3GameDecalWinding.DovrebbeMettereIlQuadratoDavantiEProiettareDaDietro;
var
  LProjection: TD3DecalProjection;
begin
  // straight down, turned a quarter: the normal vectors of (0, 0, -1) are (1, 0, 0) and (0, 1, 0), the axes
  // (0, -1, 0) and (-1, 0, 0)
  LProjection := TD3DecalWinding.Decal(TIdVec3.Create(10, 20, 30), TIdVec3.Create(0, 0, -1), 8, True, 16, HALF_PI);
  // the square is depth along the direction, the projection depth before it
  CheckPoint(LProjection.Winding[0].Xyz, 2, 12, 22, 'punto 0');
  CheckPoint(LProjection.Winding[1].Xyz, 2, 28, 22, 'punto 1');
  CheckPoint(LProjection.Winding[2].Xyz, 18, 28, 22, 'punto 2');
  CheckPoint(LProjection.Winding[3].Xyz, 18, 12, 22, 'punto 3');
  CheckPoint(LProjection.ProjectionOrigin, 10, 20, 38, 'origine');
  Assert.AreEqual(Single(1), LProjection.Winding[0].S);
  Assert.AreEqual(Single(1), LProjection.Winding[0].T);
  Assert.AreEqual(Single(0), LProjection.Winding[1].S);
  Assert.AreEqual(Single(1), LProjection.Winding[1].T);
  Assert.AreEqual(Single(0), LProjection.Winding[2].S);
  Assert.AreEqual(Single(0), LProjection.Winding[2].T);
  Assert.AreEqual(Single(1), LProjection.Winding[3].S);
  Assert.AreEqual(Single(0), LProjection.Winding[3].T);
  // the decal fades over half the depth
  Assert.AreEqual(Single(4), LProjection.FadeDepth);
end;

procedure TTestD3GameDecalWinding.DovrebbeProiettareDallOrigineSenzaParallelo;
var
  LProjection: TD3DecalProjection;
begin
  LProjection := TD3DecalWinding.Decal(TIdVec3.Create(10, 20, 30), TIdVec3.Create(0, 0, -1), 8, False, 16, HALF_PI);
  CheckPoint(LProjection.ProjectionOrigin, 10, 20, 30, 'origine');
  CheckPoint(LProjection.Winding[0].Xyz, 2, 12, 22, 'punto 0');
end;

procedure TTestD3GameDecalWinding.DovrebbeNormalizzareLaDirezione;
var
  LUnit, LLong: TD3DecalProjection;
  LIndex: Integer;
begin
  LUnit := TD3DecalWinding.Decal(TIdVec3.Create(1, 2, 3), TIdVec3.Create(0, 0, -1), 128, True, 96, 1);
  LLong := TD3DecalWinding.Decal(TIdVec3.Create(1, 2, 3), TIdVec3.Create(0, 0, -1066), 128, True, 96, 1);
  for LIndex := 0 to 3 do
    CheckPoint(LLong.Winding[LIndex].Xyz, LUnit.Winding[LIndex].Xyz.X, LUnit.Winding[LIndex].Xyz.Y,
      LUnit.Winding[LIndex].Xyz.Z, 'gravita''');
end;

procedure TTestD3GameDecalWinding.DovrebbeFareIPianiDellOverlayNelloSpazioDellEntita;
var
  LAxes: TD3OverlayAxes;
begin
  // hit along +x at (100, 64, 32) on an entity at (100, 0, 0): the axes are (0, 0, 1) and (0, 1, 0), scaled by
  // 1 / 20, and the planes put the hit point at s = t = 0.5
  LAxes := TD3DecalWinding.OverlayAxes(TIdVec3.Create(100, 64, 32), TIdVec3.Create(1, 0, 0), 20, HALF_PI,
    TIdVec3.Create(100, 0, 0), TIdMat3.Identity);
  Assert.AreEqual(0, LAxes[0].A, TOLERANCE);
  Assert.AreEqual(0, LAxes[0].B, TOLERANCE);
  Assert.AreEqual(0.05, LAxes[0].C, TOLERANCE);
  Assert.AreEqual(-1.1, LAxes[0].D, TOLERANCE);
  Assert.AreEqual(0, LAxes[1].A, TOLERANCE);
  Assert.AreEqual(0.05, LAxes[1].B, TOLERANCE);
  Assert.AreEqual(0, LAxes[1].C, TOLERANCE);
  Assert.AreEqual(-2.7, LAxes[1].D, TOLERANCE);
  // the hit point itself: s = t = 0.5
  Assert.AreEqual(0.5, LAxes[0].A * 0 + LAxes[0].B * 64 + LAxes[0].C * 32 + LAxes[0].D, TOLERANCE);
  Assert.AreEqual(0.5, LAxes[1].A * 0 + LAxes[1].B * 64 + LAxes[1].C * 32 + LAxes[1].D, TOLERANCE);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameDecalWinding);

end.
