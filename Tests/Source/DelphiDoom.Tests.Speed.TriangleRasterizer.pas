{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the rasterizer of the pictures of the cars             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.TriangleRasterizer;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework,
  DelphiDoom.Speed.TriangleRasterizer;

type
  [TestFixture]
  [Category('speed')]
  TTestSpeedTriangleRasterizer = class(TObject)
  strict private
    FRasterizer: TSpeedTriangleRasterizer;
    function Vertex(AX, AY, ADepth: Single): TSpeedRasterVertex;
    function Identity: TBytes;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePartireTuttoTrasparente;
    [Test]
    procedure DovrebbeColorareSoloIPixelDentroAlTriangolo;
    [Test]
    procedure DovrebbeTenereIlPiuVicinoDoveSiSovrappongono;
    [Test]
    procedure DovrebbeAccettareTriangoliConLOrdineInverso;
    [Test]
    procedure DovrebbeIgnorareITriangoliDegeneri;
    [Test]
    procedure DovrebbeTagliareQuelloCheEsceDallaImmagine;
    [Test]
    procedure DovrebbeLeggereLaTexturePassandoDallaMappaDeiColori;
    [Test]
    procedure DovrebbeScurireConLaMappaDellOmbra;
    [Test]
    procedure DovrebbeRifiutareUnaDimensioneNonPositiva;
  end;

implementation

const
  TRANSPARENT_INDEX = 255;

{ TTestSpeedTriangleRasterizer }

procedure TTestSpeedTriangleRasterizer.Setup;
begin
  FRasterizer := TSpeedTriangleRasterizer.Create(16, 16, TRANSPARENT_INDEX);
end;

procedure TTestSpeedTriangleRasterizer.TearDown;
begin
  FRasterizer.Free;
end;

function TTestSpeedTriangleRasterizer.Vertex(AX, AY, ADepth: Single): TSpeedRasterVertex;
begin
  Result := Default(TSpeedRasterVertex);
  Result.X := AX;
  Result.Y := AY;
  Result.Depth := ADepth;
end;

function TTestSpeedTriangleRasterizer.Identity: TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, 256);
  for LIndex := 0 to 255 do
    Result[LIndex] := LIndex;
end;

procedure TTestSpeedTriangleRasterizer.DovrebbePartireTuttoTrasparente;
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(16 * 16, Length(FRasterizer.Pixels));
  for LIndex := 0 to High(FRasterizer.Pixels) do
    Assert.AreEqual<Integer>(TRANSPARENT_INDEX, FRasterizer.Pixels[LIndex]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeColorareSoloIPixelDentroAlTriangolo;
begin
  FRasterizer.DrawFlat(Vertex(0, 0, 1), Vertex(8, 0, 1), Vertex(0, 8, 1), 7);
  Assert.AreEqual<Integer>(7, FRasterizer.Pixels[1 * 16 + 1]);
  Assert.AreEqual<Integer>(TRANSPARENT_INDEX, FRasterizer.Pixels[7 * 16 + 7]);
  Assert.AreEqual<Integer>(TRANSPARENT_INDEX, FRasterizer.Pixels[12 * 16 + 12]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeTenereIlPiuVicinoDoveSiSovrappongono;
begin
  FRasterizer.DrawFlat(Vertex(0, 0, 5), Vertex(16, 0, 5), Vertex(0, 16, 5), 1);
  FRasterizer.DrawFlat(Vertex(0, 0, 2), Vertex(16, 0, 2), Vertex(0, 16, 2), 2);
  FRasterizer.DrawFlat(Vertex(0, 0, 9), Vertex(16, 0, 9), Vertex(0, 16, 9), 3);
  Assert.AreEqual<Integer>(2, FRasterizer.Pixels[2 * 16 + 2]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeAccettareTriangoliConLOrdineInverso;
begin
  FRasterizer.DrawFlat(Vertex(0, 0, 1), Vertex(0, 8, 1), Vertex(8, 0, 1), 4);
  Assert.AreEqual<Integer>(4, FRasterizer.Pixels[1 * 16 + 1]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeIgnorareITriangoliDegeneri;
var
  LIndex: Integer;
begin
  FRasterizer.DrawFlat(Vertex(0, 0, 1), Vertex(8, 8, 1), Vertex(16, 16, 1), 9);
  for LIndex := 0 to High(FRasterizer.Pixels) do
    Assert.AreEqual<Integer>(TRANSPARENT_INDEX, FRasterizer.Pixels[LIndex]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeTagliareQuelloCheEsceDallaImmagine;
begin
  FRasterizer.DrawFlat(Vertex(-20, -20, 1), Vertex(40, -20, 1), Vertex(-20, 40, 1), 6);
  Assert.AreEqual<Integer>(6, FRasterizer.Pixels[0]);
  Assert.AreEqual<Integer>(6, FRasterizer.Pixels[5 * 16 + 5]);
  Assert.AreEqual<Integer>(16 * 16, Length(FRasterizer.Pixels));
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeLeggereLaTexturePassandoDallaMappaDeiColori;
var
  LTexture, LColors: TBytes;
  LA, LB, LC: TSpeedRasterVertex;
begin
  // a texture of 2 x 1 texels: the left one is index 10, the right one index 20
  LTexture := TBytes.Create(10, 20);
  LColors := Identity;
  LColors[10] := 100;
  LColors[20] := 200;
  LA := Vertex(0, 0, 1);
  LB := Vertex(16, 0, 1);
  LC := Vertex(0, 16, 1);
  LA.U := 0; LB.U := 1; LC.U := 0;
  FRasterizer.DrawTextured(LA, LB, LC, LTexture, 2, 1, LColors, nil);
  Assert.AreEqual<Integer>(100, FRasterizer.Pixels[1 * 16 + 1]);
  Assert.AreEqual<Integer>(200, FRasterizer.Pixels[1 * 16 + 12]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeScurireConLaMappaDellOmbra;
var
  LTexture, LColors, LShade: TBytes;
  LA, LB, LC: TSpeedRasterVertex;
begin
  LTexture := TBytes.Create(5);
  LColors := Identity;
  LShade := Identity;
  LShade[5] := 77;
  LA := Vertex(0, 0, 1);
  LB := Vertex(16, 0, 1);
  LC := Vertex(0, 16, 1);
  FRasterizer.DrawTextured(LA, LB, LC, LTexture, 1, 1, LColors, LShade);
  Assert.AreEqual<Integer>(77, FRasterizer.Pixels[2 * 16 + 2]);
end;

procedure TTestSpeedTriangleRasterizer.DovrebbeRifiutareUnaDimensioneNonPositiva;
begin
  Assert.WillRaise(
    procedure
    begin
      TSpeedTriangleRasterizer.Create(0, 4, 0).Free;
    end, EArgumentException);
end;

end.
