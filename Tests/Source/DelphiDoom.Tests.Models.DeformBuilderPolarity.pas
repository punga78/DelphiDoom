{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the texture polarity of a      }
{  face (R_FaceNegativePolarity)                                               }
{                                                                              }
{  Regression of a difference found by the parity of the vertexes of the .proc }
{  of mars_city1 against the real R_CleanupTriangles (Build-Harness-           }
{  BackendScene.ps1): a face whose texture points are collinear had a negative }
{  area in Delphi and 0 in the C++ (whose differences are floats), so the      }
{  mirrored vertexes were split three more times.                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.DeformBuilderPolarity;

{$I DelphiDoom.Models.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Models')]
  TTestModelsDeformBuilderPolarity = class
  public
    [Test]
    procedure DovrebbeDarePolaritaPositivaAUnaFacciaConLeCoordinateAllineate;
    [Test]
    procedure DovrebbeDarePolaritaNegativaAUnaFacciaRovesciata;
  end;

implementation

uses
  DelphiDoom.Models.Static.Types,
  DelphiDoom.Models.Static.DeformBuilder;

function FromBits(const ABits: Cardinal): Single;
var
  LBits: Cardinal;
begin
  LBits := ABits;
  Result := PSingle(@LBits)^;
end;

function Vertex(const ASBits, ATBits: Cardinal): TStaticDrawVert;
begin
  Result.Clear;
  Result.St.X := FromBits(ASBits);
  Result.St.Y := FromBits(ATBits);
end;

{ TTestModelsDeformBuilderPolarity }

procedure TTestModelsDeformBuilderPolarity.DovrebbeDarePolaritaPositivaAUnaFacciaConLeCoordinateAllineate;
var
  LVerts: TArray<TStaticDrawVert>;
  LIndexes, LMirrored: TArray<Integer>;
begin
  // the triangle 6 5 2 of the surface 43 of _area12 of mars_city1: (0.25, 0.75), (1, 0), (0.8947368, 0.1052632), and
  // a face of positive polarity on its first two vertexes: a positive face splits nothing
  LVerts := [Vertex($3E800000, $3F400000), Vertex($3F800000, $00000000), Vertex($3F650D79, $3DD79436),
    Vertex($3F800000, $3F800000)];
  LIndexes := [0, 1, 2, 0, 1, 3];
  TStaticDeformBuilder.SplitMirroredVertexes(LVerts, LIndexes, LMirrored);
  Assert.AreEqual(4, Integer(Length(LVerts)));
  Assert.AreEqual(0, Integer(Length(LMirrored)));
end;

procedure TTestModelsDeformBuilderPolarity.DovrebbeDarePolaritaNegativaAUnaFacciaRovesciata;
var
  LVerts: TArray<TStaticDrawVert>;
  LIndexes, LMirrored: TArray<Integer>;
begin
  // a face of negative polarity in place of the aligned one: its two vertexes used by both polarities are split
  LVerts := [Vertex($3E800000, $3F400000), Vertex($3F800000, $00000000), Vertex($00000000, $00000000),
    Vertex($3F800000, $3F800000)];
  LIndexes := [0, 1, 2, 0, 1, 3];
  TStaticDeformBuilder.SplitMirroredVertexes(LVerts, LIndexes, LMirrored);
  Assert.AreEqual(6, Integer(Length(LVerts)));
end;

end.