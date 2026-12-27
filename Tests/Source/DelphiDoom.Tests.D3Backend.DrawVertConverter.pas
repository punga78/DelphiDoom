{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the vertexes for the cache        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.DrawVertConverter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Backend')]
  TTestD3BackendDrawVertConverter = class
  public
    [Test]
    procedure DovrebbeCopiareOgniCampoDiUnVerticeIntero;
    [Test]
    procedure DovrebbeDareIVerticiInteriDiUnaSuperficieCheLiHa;
    [Test]
    procedure DovrebbeDarePosizioniECoordinateDiUnaSuperficieCheNonLiHa;
    [Test]
    procedure DovrebbeDareLePosizioniSoltanto;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.Models.Static.Types,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.TriSurface,
  DelphiDoom.D3Render.TexturedTriSurface,
  DelphiDoom.D3Render.DrawVertsCleanup.Types,
  DelphiDoom.D3Render.DrawVertsCleanup.Intf,
  DelphiDoom.D3Render.ModelsSurfaceCleanup,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.DrawVertConverter;

{ TTestD3BackendDrawVertConverter }

procedure TTestD3BackendDrawVertConverter.DovrebbeCopiareOgniCampoDiUnVerticeIntero;
var
  LSource: TStaticDrawVert;
  LVertex: TD3DrawVert;
begin
  LSource.Clear;
  LSource.Xyz.SetValues(1, 2, 3);
  LSource.St := TIdVec2.Create(4, 5);
  LSource.Normal.SetValues(6, 7, 8);
  LSource.Tangents[0].SetValues(9, 10, 11);
  LSource.Tangents[1].SetValues(12, 13, 14);
  LSource.Color.R := 15;
  LSource.Color.G := 16;
  LSource.Color.B := 17;
  LSource.Color.A := 18;
  LVertex := TD3DrawVertConverter.FromStatic(LSource);
  Assert.AreEqual(Single(3), LVertex.Xyz[2]);
  Assert.AreEqual(Single(5), LVertex.St[1]);
  Assert.AreEqual(Single(6), LVertex.Normal[0]);
  Assert.AreEqual(Single(11), LVertex.Tangents[0, 2]);
  Assert.AreEqual(Single(12), LVertex.Tangents[1, 0]);
  Assert.AreEqual(15, Integer(LVertex.Color[0]));
  Assert.AreEqual(18, Integer(LVertex.Color[3]));
end;

procedure TTestD3BackendDrawVertConverter.DovrebbeDareIVerticiInteriDiUnaSuperficieCheLiHa;
var
  LVerts: TArray<TD3SourceDrawVertex>;
  LCleanup: ID3SurfaceDrawVertsCleanup;
  LSurface: ID3TriSurface;
  LResult: TArray<TD3DrawVert>;
  LWhole: Boolean;
  LIndex: Integer;
begin
  SetLength(LVerts, 3);
  for LIndex := 0 to 2 do
  begin
    LVerts[LIndex] := Default(TD3SourceDrawVertex);
    LVerts[LIndex].Xyz := TIdVec3.Create(LIndex * 16, (LIndex mod 2) * 16, 0);
    LVerts[LIndex].S := LIndex;
    LVerts[LIndex].T := LIndex mod 2;
    LVerts[LIndex].Normal := TIdVec3.Create(0, 0, 1);
    LVerts[LIndex].Tangents[0] := TIdVec3.Create(1, 0, 0);
    LVerts[LIndex].Color[1] := 77;
  end;
  LCleanup := TD3ModelsSurfaceCleanup.Create(nil);
  LSurface := LCleanup.CleanupDrawVerts(LVerts, [0, 1, 2], TD3SurfaceTangents.Keep);
  LResult := TD3DrawVertConverter.FromSurface(LSurface, LWhole);
  Assert.IsTrue(LWhole);
  Assert.AreEqual(3, Integer(Length(LResult)));
  Assert.AreEqual(Single(32), LResult[2].Xyz[0]);
  Assert.AreEqual(Single(1), LResult[1].Normal[2]);
  Assert.AreEqual(Single(1), LResult[0].Tangents[0, 0]);
  Assert.AreEqual(77, Integer(LResult[2].Color[1]));
end;

procedure TTestD3BackendDrawVertConverter.DovrebbeDarePosizioniECoordinateDiUnaSuperficieCheNonLiHa;
var
  LResult: TArray<TD3DrawVert>;
  LWhole: Boolean;
begin
  LResult := TD3DrawVertConverter.FromSurface(TD3TexturedTriSurface.Create([TIdVec3.Create(1, 2, 3),
    TIdVec3.Create(4, 5, 6)], [TIdVec2.Create(0.5, 0.25), TIdVec2.Create(1, 2)], [0, 1, 1], [0, 1, 1], nil, False),
    LWhole);
  Assert.IsFalse(LWhole);
  Assert.AreEqual(Single(6), LResult[1].Xyz[2]);
  Assert.AreEqual(Single(0.25), LResult[0].St[1]);
  Assert.AreEqual(Single(0), LResult[0].Normal[2]);
  Assert.AreEqual(0, Integer(LResult[1].Color[3]));
  // without texture coordinates they are zero
  LResult := TD3DrawVertConverter.FromSurface(TD3TriSurface.Create([TIdVec3.Create(7, 8, 9)], [0, 0, 0], [0, 0, 0],
    nil, False), LWhole);
  Assert.IsFalse(LWhole);
  Assert.AreEqual(Single(7), LResult[0].Xyz[0]);
  Assert.AreEqual(Single(0), LResult[0].St[0]);
end;

procedure TTestD3BackendDrawVertConverter.DovrebbeDareLePosizioniSoltanto;
var
  LResult: TArray<TD3DrawVert>;
begin
  LResult := TD3DrawVertConverter.FromPositions([TIdVec3.Create(-1, -2, -3)]);
  Assert.AreEqual(1, Integer(Length(LResult)));
  Assert.AreEqual(Single(-2), LResult[0].Xyz[1]);
  Assert.AreEqual(Single(0), LResult[0].St[0]);
  Assert.AreEqual(Single(0), LResult[0].Tangents[1, 2]);
end;

end.
