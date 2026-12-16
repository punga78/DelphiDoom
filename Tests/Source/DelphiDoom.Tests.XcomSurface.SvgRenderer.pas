{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the SVG rasterizer (issue 217): small drawings    }
{  whose pixels are worked out by hand, and a fingerprint that must be the     }
{  same at 32 and at 64 bits                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.SvgRenderer;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.SvgTypes, DelphiDoom.XcomSurface.SvgFixed,
  DelphiDoom.XcomSurface.SvgElement, DelphiDoom.XcomSurface.SvgXmlReader, DelphiDoom.XcomSurface.SvgRenderer;

type
  [TestFixture]
  [Category('XcomSvg')]
  TTestXcomSvgRenderer = class
  strict private
    FPixels: TArray<Cardinal>;
    FWidth: Integer;
    procedure Draw(const ASvg: string; AWidth, AHeight: Integer);
    function At(AX, AY: Integer): Cardinal;
    class function Fingerprint(const APixels: TArray<Cardinal>): Cardinal; static;
  public
    [Test]
    procedure UnQuadratoDovrebbeRiempireEsattamenteISuoiPixel;
    [Test]
    procedure MezzoPixelDovrebbeEssereCopertoAMeta;
    [Test]
    procedure UnCerchioConGradienteRadialeDovrebbeDareIColoriCalcolati;
    [Test]
    procedure UnGradienteLineareDovrebbeAndareDaUnColoreAllAltro;
    [Test]
    procedure LAreaSottoUnaCurvaDovrebbeEssereDueTerziDelTriangolo;
    [Test]
    procedure UnaCurvaCubicaDrittaDovrebbeEssereUnaLinea;
    [Test]
    procedure UnArcoDovrebbeFareMezzoCerchio;
    [Test]
    procedure UnaRotazioneDiNovantaGradiDovrebbeEssereEsatta;
    [Test]
    procedure UnTrattoDovrebbeEssereLargoQuantoDetto;
    [Test]
    procedure LaRegolaPariDispariDovrebbeLasciareIlBuco;
    [Test]
    procedure LOpacitaDiUnGruppoDovrebbeValerePerIlGruppoIntero;
    [Test]
    procedure IlViewBoxDovrebbeRiempireIlDisegnoAOgniScala;
    [Test]
    procedure LeCoordinateRelativeDovrebberoPartireDalPuntoCorrente;
    [Test]
    procedure UnaRadiceCheNonESvgDovrebbeSollevare;
    [Test]
    procedure LImprontaDovrebbeEssereLaStessaA32EA64Bit;
  end;

implementation

const
  RED = $FFFF0000;
  GREEN = $FF00FF00;
  // the drawing with every part of the rasterizer: gradients, arcs, strokes with joins and caps, transforms, opacity
  COMPLETE_SVG =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 48">' +
    '<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">' +
    '<stop offset="0" stop-color="#1040a0"/><stop offset="60%" stop-color="#80c0ff" stop-opacity="0.8"/>' +
    '<stop offset="1" stop-color="rgb(255,255,255)"/></linearGradient>' +
    '<radialGradient id="sun" cx="0.4" cy="0.4" r="0.6" spreadMethod="reflect">' +
    '<stop offset="0" stop-color="yellow"/><stop offset="1" stop-color="orange" stop-opacity="0.2"/>' +
    '</radialGradient><linearGradient id="sun2" href="#sun"/></defs>' +
    '<rect x="1.5" y="1.25" width="61" height="45.5" rx="6" fill="url(#sky)" stroke="#203040" stroke-width="1.5"/>' +
    '<circle cx="44" cy="14" r="9.3" fill="url(#sun)" opacity="0.9"/>' +
    '<g transform="translate(8 30) rotate(-12) scale(1.2 0.9)" style="fill:#406020;stroke:navy;stroke-width:2">' +
    '<path d="M0 0 C 6 -14 18 -14 24 0 S 42 14 48 0 L 48 10 Q 24 22 0 10 Z" stroke-linejoin="round"/>' +
    '<path d="m4 4 a 6 3 30 1 1 10 2 t 8 -2 h 6 v 3" fill="none" stroke-linecap="round"/></g>' +
    '<polyline points="2,46 10,38 18,44 26,36" fill="none" stroke="#c03030" stroke-width="2.5" ' +
    'stroke-linejoin="miter" stroke-linecap="square"/>' +
    '<polygon points="50,40 60,30 62,46" fill="#ffffff" fill-opacity="0.5" stroke="black" stroke-linejoin="bevel"/>' +
    '<ellipse cx="20" cy="12" rx="8" ry="3.5" fill="white" transform="skewX(20)"/>' +
    '</svg>';
  // what the drawing above gives at 37 x 29 pixels, written once and checked on both platforms
  COMPLETE_FINGERPRINT = Cardinal($67DD7BB3);

procedure TTestXcomSvgRenderer.Draw(const ASvg: string; AWidth, AHeight: Integer);
var
  LRoot: TXcomSvgElement;
begin
  FWidth := AWidth;
  LRoot := TXcomSvgXmlReader.Parse(ASvg);
  try
    FPixels := TXcomSvgRenderer.Render(LRoot, AWidth, AHeight, TXcomSvgFixed.FromInt(AWidth),
      TXcomSvgFixed.FromInt(AHeight));
  finally
    LRoot.Free;
  end;
end;

function TTestXcomSvgRenderer.At(AX, AY: Integer): Cardinal;
begin
  Result := FPixels[AY * FWidth + AX];
end;

class function TTestXcomSvgRenderer.Fingerprint(const APixels: TArray<Cardinal>): Cardinal;
var
  LIndex: Integer;
  LByte: Integer;
  LHash: UInt64;
begin
  // FNV-1a on the bytes of the pixels, kept in 32 bits with a mask (no overflow to check)
  LHash := 2166136261;
  for LIndex := 0 to High(APixels) do
    for LByte := 0 to 3 do
      LHash := ((LHash xor ((APixels[LIndex] shr (LByte * 8)) and $FF)) * 16777619) and $FFFFFFFF;
  Result := Cardinal(LHash);
end;

procedure TTestXcomSvgRenderer.UnQuadratoDovrebbeRiempireEsattamenteISuoiPixel;
begin
  Draw('<svg viewBox="0 0 4 4"><rect x="1" y="1" width="2" height="2" fill="#ff0000"/></svg>', 4, 4);
  Assert.AreEqual(Cardinal(RED), At(1, 1));
  Assert.AreEqual(Cardinal(RED), At(2, 2));
  Assert.AreEqual(Cardinal(0), At(0, 0));
  Assert.AreEqual(Cardinal(0), At(3, 3));
  Assert.AreEqual(Cardinal(0), At(3, 1));
end;

procedure TTestXcomSvgRenderer.MezzoPixelDovrebbeEssereCopertoAMeta;
begin
  // 8 of the 16 samples of every row: alpha (255 x 128 + 128) div 256 = 128, the color stays red
  Draw('<svg viewBox="0 0 4 4"><rect x="0.5" y="1" width="2" height="2" fill="#ff0000"/></svg>', 4, 4);
  Assert.AreEqual(Cardinal($80FF0000), At(0, 1));
  Assert.AreEqual(Cardinal(RED), At(1, 1));
  Assert.AreEqual(Cardinal($80FF0000), At(2, 2));
end;

procedure TTestXcomSvgRenderer.UnCerchioConGradienteRadialeDovrebbeDareIColoriCalcolati;
begin
  // the box of the circle is 0.5..8.5: the gradient (center 0.5, radius 0.5 of the box) is the circle itself
  Draw('<svg viewBox="0 0 9 9"><defs><radialGradient id="g"><stop offset="0" stop-color="#ff0000"/>' +
    '<stop offset="1" stop-color="#0000ff"/></radialGradient></defs>' +
    '<circle cx="4.5" cy="4.5" r="4" fill="url(#g)"/></svg>', 9, 9);
  // the center of the pixel (4,4) is the center: the first stop
  Assert.AreEqual(Cardinal(RED), At(4, 4));
  // (4.5, 2.5) is half way to the edge: (255 x 0.5 + 0.5) = 128 of red and of blue
  Assert.AreEqual(Cardinal($FF800080), At(4, 2));
  Assert.AreEqual(Cardinal($FF800080), At(6, 4));
  // outside the circle: nothing
  Assert.AreEqual(Cardinal(0), At(0, 0));
  Assert.AreEqual(Cardinal(0), At(8, 8));
end;

procedure TTestXcomSvgRenderer.UnGradienteLineareDovrebbeAndareDaUnColoreAllAltro;
begin
  Draw('<svg viewBox="0 0 8 1"><linearGradient id="l"><stop offset="0" stop-color="black"/>' +
    '<stop offset="1" stop-color="white"/></linearGradient><rect width="8" height="1" fill="url(#l)"/></svg>', 8, 1);
  // the center of pixel k is at (k + 0.5) / 8 of the gradient: 255 x 1/16 = 15.9 and 255 x 15/16 = 239.1
  Assert.AreEqual(Cardinal($FF101010), At(0, 0));
  Assert.AreEqual(Cardinal($FFEFEFEF), At(7, 0));
end;

procedure TTestXcomSvgRenderer.LAreaSottoUnaCurvaDovrebbeEssereDueTerziDelTriangolo;
var
  LIndex: Integer;
  LSum: Int64;
  LArea: Double;
begin
  // a parabola from (0,8) to (8,8) with its vertex at y = 4: the segment is 2/3 of base x height = 64/3
  Draw('<svg viewBox="0 0 8 8"><path d="M0 8 Q4 0 8 8 Z" fill="#000000"/></svg>', 8, 8);
  LSum := 0;
  for LIndex := 0 to High(FPixels) do
    Inc(LSum, FPixels[LIndex] shr 24);
  LArea := LSum / 255;
  Assert.IsTrue(Abs(LArea - 64 / 3) < 0.2, Format('area %.3f', [LArea]));
  // and it is symmetric
  Assert.AreEqual(At(1, 6), At(6, 6));
  Assert.AreEqual(At(2, 5), At(5, 5));
end;

procedure TTestXcomSvgRenderer.UnaCurvaCubicaDrittaDovrebbeEssereUnaLinea;
var
  LCurve: TArray<Cardinal>;
begin
  Draw('<svg viewBox="0 0 8 8"><path d="M1 1 C 3 3 5 5 7 7 L 7 1 Z"/></svg>', 8, 8);
  LCurve := FPixels;
  Draw('<svg viewBox="0 0 8 8"><path d="M1 1 L 7 7 L 7 1 Z"/></svg>', 8, 8);
  Assert.AreEqual(Fingerprint(FPixels), Fingerprint(LCurve));
end;

procedure TTestXcomSvgRenderer.UnArcoDovrebbeFareMezzoCerchio;
var
  LIndex: Integer;
  LSum: Int64;
  LArea: Double;
begin
  // a half disc of radius 4 on the diameter from (0,4) to (8,4): area 8 pi
  Draw('<svg viewBox="0 0 8 8"><path d="M0 4 A 4 4 0 0 1 8 4 Z"/></svg>', 8, 8);
  LSum := 0;
  for LIndex := 0 to High(FPixels) do
    Inc(LSum, FPixels[LIndex] shr 24);
  LArea := LSum / 255;
  // the arc is a polygon inside the circle with a side of about one pixel: a little less than the area
  Assert.IsTrue(Abs(LArea - 8 * Pi) < 0.4, Format('area %.3f', [LArea]));
  // sweep 1 from left to right goes up (y smaller): the top half is drawn
  Assert.AreEqual(Cardinal($FF000000), At(4, 1));
  Assert.AreEqual(Cardinal(0), At(4, 6));
end;

procedure TTestXcomSvgRenderer.UnaRotazioneDiNovantaGradiDovrebbeEssereEsatta;
begin
  // a rectangle 2 x 1 turned a quarter: x 0..2 becomes y 0..2, y 0..1 becomes x -1..0, moved by 2: x 1..2
  Draw('<svg viewBox="0 0 4 4"><rect width="2" height="1" fill="#00ff00" transform="translate(2 0) rotate(90)"/>' +
    '</svg>', 4, 4);
  Assert.AreEqual(Cardinal(GREEN), At(1, 0));
  Assert.AreEqual(Cardinal(GREEN), At(1, 1));
  Assert.AreEqual(Cardinal(0), At(0, 0));
  Assert.AreEqual(Cardinal(0), At(2, 0));
  Assert.AreEqual(Cardinal(0), At(1, 2));
end;

procedure TTestXcomSvgRenderer.UnTrattoDovrebbeEssereLargoQuantoDetto;
begin
  // a line along y = 2 two wide: the rows 1 and 2, butt caps at x = 0 and 4
  Draw('<svg viewBox="0 0 4 4"><line x1="0" y1="2" x2="4" y2="2" stroke="#00ff00" stroke-width="2"/></svg>', 4, 4);
  Assert.AreEqual(Cardinal(GREEN), At(0, 1));
  Assert.AreEqual(Cardinal(GREEN), At(3, 2));
  Assert.AreEqual(Cardinal(0), At(0, 0));
  Assert.AreEqual(Cardinal(0), At(3, 3));
end;

procedure TTestXcomSvgRenderer.LaRegolaPariDispariDovrebbeLasciareIlBuco;
begin
  Draw('<svg viewBox="0 0 6 6"><path fill-rule="evenodd" d="M0 0H6V6H0Z M2 2H4V4H2Z"/></svg>', 6, 6);
  Assert.AreEqual(Cardinal(0), At(2, 2));
  Assert.AreEqual(Cardinal($FF000000), At(0, 0));
  Draw('<svg viewBox="0 0 6 6"><path d="M0 0H6V6H0Z M2 2H4V4H2Z"/></svg>', 6, 6);
  Assert.AreEqual(Cardinal($FF000000), At(2, 2));
end;

procedure TTestXcomSvgRenderer.LOpacitaDiUnGruppoDovrebbeValerePerIlGruppoIntero;
begin
  // the blue covers the red inside the group, then the group is laid at 0.5 (128): blue at 128, no red
  Draw('<svg viewBox="0 0 4 4"><g opacity="0.5"><rect width="4" height="4" fill="#ff0000"/>' +
    '<rect width="4" height="4" fill="#0000ff"/></g></svg>', 4, 4);
  Assert.AreEqual(Cardinal($800000FF), At(1, 1));
end;

procedure TTestXcomSvgRenderer.IlViewBoxDovrebbeRiempireIlDisegnoAOgniScala;
begin
  Draw('<svg viewBox="0 0 4 4"><rect x="1" y="1" width="2" height="2" fill="#ff0000"/></svg>', 8, 8);
  Assert.AreEqual(Cardinal(0), At(1, 1));
  Assert.AreEqual(Cardinal(RED), At(2, 2));
  Assert.AreEqual(Cardinal(RED), At(5, 5));
  Assert.AreEqual(Cardinal(0), At(6, 6));
end;

procedure TTestXcomSvgRenderer.LeCoordinateRelativeDovrebberoPartireDalPuntoCorrente;
var
  LAbsolute: TArray<Cardinal>;
begin
  Draw('<svg viewBox="0 0 8 8"><path d="M1 1 L 6 1 L 6 5 Q 3 7 1 5 Z"/></svg>', 8, 8);
  LAbsolute := FPixels;
  Draw('<svg viewBox="0 0 8 8"><path d="m1 1 h5 v4 q -3 2 -5 0 z"/></svg>', 8, 8);
  Assert.AreEqual(Fingerprint(LAbsolute), Fingerprint(FPixels));
end;

procedure TTestXcomSvgRenderer.UnaRadiceCheNonESvgDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      Draw('<html><rect/></html>', 4, 4);
    end, EXcomSvgException);
end;

procedure TTestXcomSvgRenderer.LImprontaDovrebbeEssereLaStessaA32EA64Bit;
begin
  // whole numbers only: the bytes do not depend on the x87 of Win32 or the SSE of Win64
  Draw(COMPLETE_SVG, 37, 29);
  Assert.AreEqual(COMPLETE_FINGERPRINT, Fingerprint(FPixels), Format('impronta %.8x', [Fingerprint(FPixels)]));
end;

end.
