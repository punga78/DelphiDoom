{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the overlay of blended pixels (issue 183)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.BlendOverlay;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomSurface.BlendOverlay, DelphiDoom.XcomSurface.Types, DelphiDoom.XcomSurface.Intf,
  DelphiDoom.XcomSurface.ShadeFunction.Intf,
  DelphiDoom.XcomSurface.Shade;

type
  [TestFixture]
  [Category('XcomSurface')]
  TTestXcomBlendOverlay = class
  strict private
    FOverlay: TXcomBlendOverlay;
    FSurface: TXcomSurface;
    FSprite: TXcomSurface;
    FPalette: array[0..255] of TXcomColor;
    function Valid(AX, AY: Integer): Boolean;
    function ColorAt(AX, AY: Integer): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaVelinoNonCiDovrebbeEssereNessunaSfumatura;
    [Test]
    procedure UnVelinoDovrebbeMescolareILColoriSottoEIlColoreDelloSprite;
    [Test]
    procedure UnVelinoOpacoDovrebbeEssereUnPienoDellaPaletta;
    [Test]
    procedure UnVelinoDovrebbeSaltareIPixelTrasparentiDelloSprite;
    [Test]
    procedure UnVelinoSuUnVelinoDovrebbeMescolareConLaSfumatura;
    [Test]
    procedure UnoSpriteSolidoDopoDovrebbeToglierelaSfumatura;
    [Test]
    procedure UnPixelScrittoDopoDovrebbeToglierelaSfumatura;
    [Test]
    procedure LaMezzaMetaDovrebbeCoprireSoloLaDestra;
    [Test]
    procedure UnaOmbraDovrebbeScurireLEllisse;
    [Test]
    procedure ClearDovrebbeDimenticareTutto;
    [Test]
    procedure UnaMisuraSbagliataDovrebbeSollevare;
    [Test]
    procedure UnaSfumaturaInteraDovrebbeEssereIlColoreDellOmbraDelGioco;
    [Test]
    procedure AMetaTraDueOmbreDovrebbeEssereLaMediaDeiDueColori;
    [Test]
    procedure UnaOmbraMorbidaDovrebbeSfumareVersoIlBordo;
    [Test]
    procedure UnaOmbraMorbidaDovrebbeRestareNelRiquadro;
    [Test]
    procedure UncoverDovrebbeTogliereSoloIlRiquadro;
    [Test]
    procedure FuoriDallaSuperficieNonDovrebbeScrivere;
    [Test]
    procedure UnaRigaDovrebbeDareGliStessiPixelDiSetColorUnoAUno;
    [Test]
    procedure IPezziDiRigaDovrebberoDareGliStessiPixelDiSetColorUnoAUno;
    [Test]
    procedure IColoriDellaPalettaDovrebberoEssereQuelliDiPaletteColor;
  end;

implementation

procedure TTestXcomBlendOverlay.Setup;
var
  LIndex: Integer;
begin
  FOverlay := TXcomBlendOverlay.Create(32, 24);
  FSurface := TXcomSurface.Create(32, 24);
  FSprite := TXcomSurface.Create(4, 4);
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(LIndex);
    FPalette[LIndex].Green := Byte(255 - LIndex);
    FPalette[LIndex].Blue := 100;
    FPalette[LIndex].Alpha := 255;
  end;
  FOverlay.SetPalette(FPalette);
end;

procedure TTestXcomBlendOverlay.TearDown;
begin
  FSprite.Free;
  FSurface.Free;
  FOverlay.Free;
end;

function TTestXcomBlendOverlay.Valid(AX, AY: Integer): Boolean;
begin
  Result := FOverlay.Valid[AY * FOverlay.Width + AX] <> 0;
end;

function TTestXcomBlendOverlay.ColorAt(AX, AY: Integer): Cardinal;
begin
  Result := FOverlay.Colors[AY * FOverlay.Width + AX];
end;

procedure TTestXcomBlendOverlay.SenzaVelinoNonCiDovrebbeEssereNessunaSfumatura;
begin
  Assert.IsFalse(FOverlay.HasBlends);
  FOverlay.Cover(FSprite, 1, 1);
  FOverlay.CoverPixel(2, 2);
  Assert.IsFalse(FOverlay.HasBlends);
end;

procedure TTestXcomBlendOverlay.UnVelinoDovrebbeMescolareILColoriSottoEIlColoreDelloSprite;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  // the picture of the game gets the sprite as a solid
  FSurface.DrawRect(5, 6, 4, 4, 200);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  Assert.IsTrue(FOverlay.HasBlends);
  Assert.IsTrue(Valid(5, 6));
  Assert.IsTrue(Valid(8, 9));
  Assert.IsFalse(Valid(9, 6));
  Assert.IsFalse(Valid(4, 6));
  // half of the color 100 and half of the color 200 (red 100 and 200, green 155 and 55, blue 100)
  Assert.AreEqual(Cardinal($FF000000 or (150 shl 16) or (105 shl 8) or 100), ColorAt(5, 6));
end;

procedure TTestXcomBlendOverlay.UnVelinoOpacoDovrebbeEssereUnPienoDellaPaletta;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FSurface.DrawRect(5, 6, 4, 4, 200);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, TXcomBlendOverlay.OPAQUE, FOverlay.Everything);
  Assert.IsFalse(FOverlay.HasBlends);
end;

procedure TTestXcomBlendOverlay.UnVelinoDovrebbeSaltareIPixelTrasparentiDelloSprite;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FSprite.SetPixel(1, 1, 0);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  Assert.IsTrue(Valid(5, 6));
  Assert.IsFalse(Valid(6, 7));
end;

procedure TTestXcomBlendOverlay.UnVelinoSuUnVelinoDovrebbeMescolareConLaSfumatura;
var
  LFirst: Cardinal;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FSurface.DrawRect(5, 6, 4, 4, 200);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  LFirst := ColorAt(5, 6);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  // the second veil is laid on the blend, not on the color of the palette under the first one
  Assert.AreEqual(Cardinal($FF000000 or (175 shl 16) or (80 shl 8) or 100), ColorAt(5, 6));
  Assert.AreNotEqual(LFirst, ColorAt(5, 6));
end;

procedure TTestXcomBlendOverlay.UnoSpriteSolidoDopoDovrebbeToglierelaSfumatura;
var
  LSolid: TXcomSurface;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  LSolid := TXcomSurface.Create(2, 2);
  try
    LSolid.DrawRect(0, 0, 2, 2, 50);
    FOverlay.Cover(LSolid, 6, 7);
    Assert.IsFalse(Valid(6, 7));
    Assert.IsFalse(Valid(7, 8));
    Assert.IsTrue(Valid(5, 6));
    Assert.IsTrue(Valid(8, 9));
  finally
    LSolid.Free;
  end;
end;

procedure TTestXcomBlendOverlay.UnPixelScrittoDopoDovrebbeToglierelaSfumatura;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  FOverlay.CoverPixel(5, 6);
  FOverlay.CoverPixel(-1, 3);
  FOverlay.CoverPixel(500, 3);
  Assert.IsFalse(Valid(5, 6));
  Assert.IsTrue(Valid(6, 6));
end;

procedure TTestXcomBlendOverlay.LaMezzaMetaDovrebbeCoprireSoloLaDestra;
var
  LSolid: TXcomSurface;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FSprite.DrawRect(0, 0, 4, 4, 200);
  FOverlay.BeginVeil(FSurface, 5, 6, 4, 4);
  FOverlay.EndVeil(FSurface, FSprite, 5, 6, 128, FOverlay.Everything);
  LSolid := TXcomSurface.Create(4, 4);
  try
    LSolid.DrawRect(0, 0, 4, 4, 50);
    FOverlay.Cover(LSolid, 5, 6, True);
    Assert.IsTrue(Valid(5, 6));
    Assert.IsTrue(Valid(6, 6));
    Assert.IsFalse(Valid(7, 6));
    Assert.IsFalse(Valid(8, 6));
  finally
    LSolid.Free;
  end;
end;

procedure TTestXcomBlendOverlay.UnaOmbraDovrebbeScurireLEllisse;
begin
  FSurface.DrawRect(0, 0, 32, 24, 200);
  FOverlay.Darken(FSurface, 16, 12, 6, 3, 128);
  Assert.IsTrue(Valid(16, 12));
  Assert.IsTrue(Valid(22, 12));
  Assert.IsTrue(Valid(16, 15));
  Assert.IsFalse(Valid(23, 12));
  Assert.IsFalse(Valid(22, 15), 'fuori dall''ellisse');
  // half black over red 200, green 55, blue 100
  Assert.AreEqual(Cardinal($FF000000 or (100 shl 16) or (27 shl 8) or 50), ColorAt(16, 12));
end;

procedure TTestXcomBlendOverlay.ClearDovrebbeDimenticareTutto;
begin
  FSurface.DrawRect(0, 0, 32, 24, 200);
  FOverlay.Darken(FSurface, 16, 12, 6, 3, 128);
  Assert.IsTrue(FOverlay.HasBlends);
  FOverlay.Clear;
  Assert.IsFalse(FOverlay.HasBlends);
  Assert.IsFalse(Valid(16, 12));
end;

procedure TTestXcomBlendOverlay.UnaMisuraSbagliataDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomBlendOverlay.Create(0, 4);
    end, EArgumentException);
end;

procedure TTestXcomBlendOverlay.UnaSfumaturaInteraDovrebbeEssereIlColoreDellOmbraDelGioco;
var
  LShading: IXcomShadeFunction;
  LSource: Integer;
  LShade: Integer;
  LPixel: Byte;
begin
  LShading := TXcomStandardShade.Create;
  for LSource := 1 to 255 do
    for LShade := 0 to 16 do
    begin
      LPixel := 0;
      LShading.Apply(LPixel, Byte(LSource), LShade, 0);
      Assert.AreEqual(FOverlay.PaletteColor(LPixel),
        FOverlay.ShadedColor(LSource, ((LSource and 15) + LShade) * 256),
        Format('source %d shade %d', [LSource, LShade]));
    end;
end;

procedure TTestXcomBlendOverlay.AMetaTraDueOmbreDovrebbeEssereLaMediaDeiDueColori;
begin
  // group 32, between shade 4 (color 36) and 5 (color 37): red 36.5 and green 218.5, cut to whole numbers
  Assert.AreEqual(Cardinal($FF000000 or (36 shl 16) or (218 shl 8) or 100), FOverlay.ShadedColor(32, 4 * 256 + 128));
  // between the last shade of the group (47) and black (15)
  Assert.AreEqual(Cardinal($FF000000 or (31 shl 16) or (224 shl 8) or 100), FOverlay.ShadedColor(32, 15 * 256 + 128));
  Assert.AreEqual(FOverlay.PaletteColor(15), FOverlay.ShadedColor(32, 20 * 256));
  Assert.AreEqual(FOverlay.PaletteColor(32), FOverlay.ShadedColor(32, -300));
end;

procedure TTestXcomBlendOverlay.UnaOmbraMorbidaDovrebbeSfumareVersoIlBordo;
begin
  FSurface.DrawRect(0, 0, 32, 24, 200);
  FOverlay.DarkenSoft(FSurface, 16, 12, 10, 5, 128, FOverlay.Everything);
  // the center: half black over red 200, green 55, blue 100
  Assert.AreEqual(Cardinal($FF000000 or (100 shl 16) or (27 shl 8) or 50), ColorAt(16, 12));
  Assert.IsTrue(Valid(25, 12));
  Assert.IsTrue(((ColorAt(25, 12) shr 16) and $FF) > 150, 'vicino al bordo deve essere quasi chiaro');
  Assert.IsFalse(Valid(26, 12), 'il bordo non si tocca');
end;

procedure TTestXcomBlendOverlay.UnaOmbraMorbidaDovrebbeRestareNelRiquadro;
begin
  FSurface.DrawRect(0, 0, 32, 24, 200);
  FOverlay.DarkenSoft(FSurface, 16, 12, 10, 5, 128, TXcomGraphSubset.Make(16, 32, 0, 24));
  Assert.IsTrue(Valid(16, 12));
  Assert.IsFalse(Valid(15, 12));
end;

procedure TTestXcomBlendOverlay.UncoverDovrebbeTogliereSoloIlRiquadro;
begin
  FSurface.DrawRect(0, 0, 32, 24, 200);
  FOverlay.Darken(FSurface, 16, 12, 6, 3, 128);
  FOverlay.Uncover(16, 0, 100, 24);
  Assert.IsFalse(Valid(16, 12));
  Assert.IsTrue(Valid(15, 12));
end;

procedure TTestXcomBlendOverlay.FuoriDallaSuperficieNonDovrebbeScrivere;
begin
  FSurface.DrawRect(0, 0, 32, 24, 100);
  FOverlay.SetColor(-1, 0, $FF112233);
  FOverlay.SetColor(32, 0, $FF112233);
  FOverlay.SetColor(0, 24, $FF112233);
  Assert.IsFalse(FOverlay.HasBlends);
  Assert.AreEqual(Cardinal($FF000000), FOverlay.ColorAt(FSurface, 40, 0));
  Assert.AreEqual(FOverlay.PaletteColor(100), FOverlay.ColorAt(FSurface, 3, 3));
  FOverlay.SetColor(3, 3, $FF112233);
  Assert.AreEqual(Cardinal($FF112233), FOverlay.ColorAt(FSurface, 3, 3));
end;

procedure TTestXcomBlendOverlay.UnaRigaDovrebbeDareGliStessiPixelDiSetColorUnoAUno;
const
  // rows inside, across the left and the right side, above, below, all masked
  ROWS: array[0..5, 0..2] of Integer = ((2, 3, 10), (-5, 7, 12), (25, 20, 12), (0, -1, 8), (0, 24, 8), (4, 9, 6));
var
  LByPixel: TXcomBlendOverlay;
  LColors: array[0..11] of Cardinal;
  LMask: array[0..11] of Byte;
  LRow: Integer;
  LIndex: Integer;
  LCover: TXcomSurface;
begin
  LByPixel := TXcomBlendOverlay.Create(32, 24);
  LCover := TXcomSurface.Create(40, 30);
  try
    for LRow := 0 to High(ROWS) do
    begin
      for LIndex := 0 to High(LColors) do
      begin
        LColors[LIndex] := $FF000000 or Cardinal(LRow * 4096 + LIndex);
        // every third pixel is left as it is; the last row has none to write
        LMask[LIndex] := Ord((LIndex mod 3 <> 1) and (LRow <> 5));
        if (LIndex < ROWS[LRow, 2]) and (LMask[LIndex] <> 0) then
          LByPixel.SetColor(ROWS[LRow, 0] + LIndex, ROWS[LRow, 1], LColors[LIndex]);
      end;
      FOverlay.SetRowColors(ROWS[LRow, 0], ROWS[LRow, 1], ROWS[LRow, 2], @LColors[0], @LMask[0]);
    end;
    Assert.AreEqual(LByPixel.HasBlends, FOverlay.HasBlends);
    for LIndex := 0 to 32 * 24 - 1 do
    begin
      Assert.AreEqual(LByPixel.Valid[LIndex], FOverlay.Valid[LIndex], 'blend ' + IntToStr(LIndex));
      if LByPixel.Valid[LIndex] <> 0 then
        Assert.AreEqual(LByPixel.Colors[LIndex], FOverlay.Colors[LIndex], 'color ' + IntToStr(LIndex));
    end;
    // a sprite over everything takes every blend away from the two: the rectangle of the blends is right
    LCover.DrawRect(0, 0, 40, 30, 7);
    FOverlay.Cover(LCover, -4, -3);
    Assert.IsFalse(FOverlay.HasBlends);
  finally
    LCover.Free;
    LByPixel.Free;
  end;
end;

procedure TTestXcomBlendOverlay.IPezziDiRigaDovrebberoDareGliStessiPixelDiSetColorUnoAUno;
const
  // inside, across the left and the right side, above, below, empty, on another one
  RUNS: array[0..6, 0..2] of Integer = ((2, 3, 10), (-5, 7, 12), (25, 20, 12), (0, -1, 8), (0, 24, 8), (4, 9, 0),
    (6, 3, 4));
var
  LByPixel: TXcomBlendOverlay;
  LRuns: array[0..6] of TXcomColorRun;
  LColors: array[0..99] of Cardinal;
  LRun: Integer;
  LIndex: Integer;
  LCount: Integer;
  LCover: TXcomSurface;
begin
  LByPixel := TXcomBlendOverlay.Create(32, 24);
  LCover := TXcomSurface.Create(40, 30);
  try
    LCount := 0;
    for LRun := 0 to High(RUNS) do
    begin
      LRuns[LRun].X := RUNS[LRun, 0];
      LRuns[LRun].Y := RUNS[LRun, 1];
      LRuns[LRun].Count := RUNS[LRun, 2];
      LRuns[LRun].First := LCount;
      for LIndex := 0 to RUNS[LRun, 2] - 1 do
      begin
        LColors[LCount] := $FF000000 or Cardinal(LRun * 4096 + LIndex);
        LByPixel.SetColor(RUNS[LRun, 0] + LIndex, RUNS[LRun, 1], LColors[LCount]);
        Inc(LCount);
      end;
    end;
    FOverlay.SetColorRuns(@LRuns[0], Length(LRuns), @LColors[0]);
    Assert.AreEqual(LByPixel.HasBlends, FOverlay.HasBlends);
    for LIndex := 0 to 32 * 24 - 1 do
    begin
      Assert.AreEqual(LByPixel.Valid[LIndex], FOverlay.Valid[LIndex], 'blend ' + IntToStr(LIndex));
      if LByPixel.Valid[LIndex] <> 0 then
        Assert.AreEqual(LByPixel.Colors[LIndex], FOverlay.Colors[LIndex], 'color ' + IntToStr(LIndex));
    end;
    LCover.DrawRect(0, 0, 40, 30, 7);
    FOverlay.Cover(LCover, -4, -3);
    Assert.IsFalse(FOverlay.HasBlends);
  finally
    LCover.Free;
    LByPixel.Free;
  end;
end;

procedure TTestXcomBlendOverlay.IColoriDellaPalettaDovrebberoEssereQuelliDiPaletteColor;
var
  LColors: PCardinal;
  LIndex: Integer;
begin
  LColors := FOverlay.PaletteColors;
  for LIndex := 0 to 255 do
  begin
    Assert.AreEqual(FOverlay.PaletteColor(Byte(LIndex)), LColors^);
    Inc(LColors);
  end;
end;

end.
