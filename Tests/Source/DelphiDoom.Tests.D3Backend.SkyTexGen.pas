{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the texture coordinates of a sky  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.SkyTexGen;

{$I DelphiDoom.D3Backend.inc}

// R_SkyboxTexGen is proved against the real one by the parity of the shader passes (texgens.scn); R_WobbleskyTexGen is
// not in the harness (it needs idMath::InvSqrt and the operators of idVec3): these tests prove its expected values
// computed by hand (no wobble and no turn: the coordinates of the skybox; a quarter of a turn: a rotation of the axes).

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.View.Types;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendSkyTexGen = class(TObject)
  strict private
    class function Vertices: TArray<TD3DrawVert>; static;
  public
    [Test]
    procedure DovrebbeDareIVerticiDallOcchioNelloSpazioDellaSuperficie;
    [Test]
    procedure DovrebbeDareLeCoordinateDelCieloSenzaOndulazioneNeRotazione;
    [Test]
    procedure DovrebbeRuotareDiUnQuartoDiGiroInQuindiciSecondi;
    [Test]
    procedure DovrebbeImpacchettareLeCoordinateNeiBlocchiDellaCache;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.SkyTexGen;

const
  // the identity with a translation of (10, 20, 30)
  MODEL: TD3Matrix4 = (1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 10, 20, 30, 1);
  TOLERANCE = 1E-4;

{ TTestD3BackendSkyTexGen }

class function TTestD3BackendSkyTexGen.Vertices: TArray<TD3DrawVert>;
begin
  SetLength(Result, 2);
  Result[0] := Default(TD3DrawVert);
  Result[0].Xyz[0] := 100;
  Result[0].Xyz[1] := 0;
  Result[0].Xyz[2] := 50;
  Result[1] := Default(TD3DrawVert);
  Result[1].Xyz[0] := -4;
  Result[1].Xyz[1] := 8;
  Result[1].Xyz[2] := 2;
end;

procedure TTestD3BackendSkyTexGen.DovrebbeDareIVerticiDallOcchioNelloSpazioDellaSuperficie;
var
  LCoordinates: TArray<Single>;
begin
  // the eye (11, 22, 33) is (1, 2, 3) in the space of the surface
  LCoordinates := TD3SkyTexGen.Skybox(Vertices, MODEL, TIdVec3.Create(11, 22, 33));
  Assert.AreEqual<Integer>(6, Length(LCoordinates));
  Assert.AreEqual(Single(99), LCoordinates[0]);
  Assert.AreEqual(Single(-2), LCoordinates[1]);
  Assert.AreEqual(Single(47), LCoordinates[2]);
  Assert.AreEqual(Single(-5), LCoordinates[3]);
  Assert.AreEqual(Single(6), LCoordinates[4]);
  Assert.AreEqual(Single(-1), LCoordinates[5]);
end;

procedure TTestD3BackendSkyTexGen.DovrebbeDareLeCoordinateDelCieloSenzaOndulazioneNeRotazione;
var
  LSky, LWobble: TArray<Single>;
  LIndex: Integer;
begin
  LSky := TD3SkyTexGen.Skybox(Vertices, MODEL, TIdVec3.Create(11, 22, 33));
  LWobble := TD3SkyTexGen.Wobblesky(Vertices, MODEL, TIdVec3.Create(11, 22, 33), 0, 3, 0, 12.5);
  Assert.AreEqual<Integer>(Length(LSky), Length(LWobble));
  for LIndex := 0 to High(LSky) do
    Assert.AreEqual(LSky[LIndex], LWobble[LIndex], TOLERANCE);
end;

procedure TTestD3BackendSkyTexGen.DovrebbeRuotareDiUnQuartoDiGiroInQuindiciSecondi;
var
  LWobble: TArray<Single>;
begin
  // one turn a minute: after 15 seconds the axes have turned by a quarter, x goes to -y and y to x
  LWobble := TD3SkyTexGen.Wobblesky(Vertices, MODEL, TIdVec3.Create(10, 20, 30), 0, 0, 1, 15);
  Assert.AreEqual(Double(0), LWobble[0], TOLERANCE);
  Assert.AreEqual(Double(-100), LWobble[1], TOLERANCE);
  Assert.AreEqual(Double(50), LWobble[2], TOLERANCE);
  Assert.AreEqual(Double(8), LWobble[3], TOLERANCE);
  Assert.AreEqual(Double(4), LWobble[4], TOLERANCE);
end;

procedure TTestD3BackendSkyTexGen.DovrebbeImpacchettareLeCoordinateNeiBlocchiDellaCache;
var
  LCoordinates: TArray<Single>;
  LBlock: TArray<TD3DrawVert>;
  LIndex: Integer;
begin
  // 6 vertexes are 18 floats: two blocks of 15, the floats one after the other from the first byte, then zeros
  SetLength(LCoordinates, 18);
  for LIndex := 0 to High(LCoordinates) do
    LCoordinates[LIndex] := LIndex + 1;
  LBlock := TD3SkyTexGen.Pack(LCoordinates);
  Assert.AreEqual<Integer>(2, Length(LBlock));
  for LIndex := 0 to High(LCoordinates) do
    Assert.AreEqual(Single(LIndex + 1), PSingle(PByte(@LBlock[0]) + LIndex * SizeOf(Single))^);
  Assert.AreEqual(Single(0), PSingle(PByte(@LBlock[0]) + 18 * SizeOf(Single))^);
  Assert.AreEqual<Integer>(0, Length(TD3SkyTexGen.Pack(nil)));
end;

end.
