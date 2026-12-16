{******************************************************************************}
{                                                                              }
{  DelphiDoom: the smooth light made faster gives the same pixels as before    }
{  (issue 211)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.LightParity;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Types,
  DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.BlendOverlay, DelphiDoom.XcomBattlescape.LightGeometry,
  DelphiDoom.XcomBattlescape.TileLight, DelphiDoom.XcomBattlescape.LightPainter,
  DelphiDoom.Tests.XcomBattlescape.LightReference;

type
  /// <summary>
  ///   The new TXcomLightGeometry, TXcomTileLight, TXcomLightPainter and TXcomBlendOverlay.Cover against the code
  ///   they replace (TReferenceLightOverlay), on random fields, sprites, palettes and sequences of drawing
  /// </summary>
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomLightParity = class
  strict private
    const
      OVERLAY_WIDTH = 96;
      OVERLAY_HEIGHT = 80;
    var
      FSeed: Cardinal;
      FPalette: array[0..255] of TXcomColor;
      FSprites: array[0..5] of TXcomSurface;
      FOverlay: TXcomBlendOverlay;
      FReference: TReferenceLightOverlay;
    function Next(ACount: Integer): Integer;
    function Between(ALow, AHigh: Integer): Integer;
    function RandomNeighbours: TXcomLightNeighbours;
    function RandomRange(ASprite: TXcomSurface; AX, AY: Integer): TXcomGraphSubset;
    procedure RandomPalette;
    procedure AssertSame(const AStep: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlPuntoDellaTabellaDovrebbeDareLaStessaOmbraDellaVecchiaFormula;
    [Test]
    procedure IlColoreDiOgniLivelloDovrebbeEssereQuelloDiShadedColor;
    [Test]
    procedure UnaSequenzaDiCopertureEPittureDovrebbeDareGliStessiPixelDiPrima;
    [Test]
    procedure UnoSpriteFuoriDallaSuperficieDovrebbeDareGliStessiPixelDiPrima;
  end;

implementation

const
  SIZES: array[0..5, 0..1] of Integer = ((32, 40), (32, 48), (13, 7), (64, 40), (1, 1), (40, 90));

procedure TTestXcomLightParity.Setup;
var
  LIndex: Integer;
  LPixel: Integer;
  LPixels: TBytes;
begin
  FSeed := 211;
  for LIndex := 0 to High(FSprites) do
  begin
    FSprites[LIndex] := TXcomSurface.Create(SIZES[LIndex, 0], SIZES[LIndex, 1]);
    LPixels := FSprites[LIndex].Pixels;
    // about a third of the pixels are transparent
    for LPixel := 0 to High(LPixels) do
      if Next(3) = 0 then
        LPixels[LPixel] := 0
      else
        LPixels[LPixel] := Byte(Between(1, 255));
  end;
  FOverlay := TXcomBlendOverlay.Create(OVERLAY_WIDTH, OVERLAY_HEIGHT);
  FReference := TReferenceLightOverlay.Create(OVERLAY_WIDTH, OVERLAY_HEIGHT);
  RandomPalette;
end;

procedure TTestXcomLightParity.TearDown;
var
  LIndex: Integer;
begin
  FReference.Free;
  FOverlay.Free;
  for LIndex := 0 to High(FSprites) do
    FSprites[LIndex].Free;
end;

function TTestXcomLightParity.Next(ACount: Integer): Integer;
begin
  // a fixed sequence (the constants of Numerical Recipes): the same pixels at every run
  FSeed := FSeed * 1664525 + 1013904223;
  Result := Integer((FSeed shr 8) mod Cardinal(ACount));
end;

function TTestXcomLightParity.Between(ALow, AHigh: Integer): Integer;
begin
  Result := ALow + Next(AHigh - ALow + 1);
end;

procedure TTestXcomLightParity.RandomPalette;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(Next(256));
    FPalette[LIndex].Green := Byte(Next(256));
    FPalette[LIndex].Blue := Byte(Next(256));
    FPalette[LIndex].Alpha := 255;
  end;
  FOverlay.SetPalette(FPalette);
  FReference.SetPalette(FPalette);
end;

function TTestXcomLightParity.RandomNeighbours: TXcomLightNeighbours;
var
  LX: Integer;
  LY: Integer;
begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
      if Next(4) = 0 then
        Result[LX, LY] := TXcomTileLight.NOT_LIT
      else
        Result[LX, LY] := Between(0, 16);
  // the tile itself always takes part
  Result[1, 1] := Between(0, 16);
end;

function TTestXcomLightParity.RandomRange(ASprite: TXcomSurface; AX, AY: Integer): TXcomGraphSubset;
begin
  case Next(3) of
    0:
      Result := FOverlay.Everything;
    1:
      begin
        // the right half of the sprite (blitNShade of a north wall next to a west wall)
        Result := FOverlay.Everything;
        Result.BegX := AX + ASprite.Width div 2;
      end;
  else
    Result := TXcomGraphSubset.Make(Between(-10, 60), Between(20, 110), Between(-10, 50), Between(20, 90));
  end;
end;

procedure TTestXcomLightParity.AssertSame(const AStep: string);
var
  LIndex: Integer;
begin
  Assert.AreEqual(FReference.HasBlends, FOverlay.HasBlends, AStep + ': HasBlends');
  for LIndex := 0 to OVERLAY_WIDTH * OVERLAY_HEIGHT - 1 do
  begin
    if FReference.Valid[LIndex] <> FOverlay.Valid[LIndex] then
      Assert.Fail(Format('%s: pixel %d,%d blend %d instead of %d', [AStep, LIndex mod OVERLAY_WIDTH,
        LIndex div OVERLAY_WIDTH, FOverlay.Valid[LIndex], FReference.Valid[LIndex]]));
    // the colors of the pixels that are not a blend are never shown
    if (FReference.Valid[LIndex] <> 0) and (FReference.Colors[LIndex] <> FOverlay.Colors[LIndex]) then
      Assert.Fail(Format('%s: pixel %d,%d color %.8x instead of %.8x', [AStep, LIndex mod OVERLAY_WIDTH,
        LIndex div OVERLAY_WIDTH, FOverlay.Colors[LIndex], FReference.Colors[LIndex]]));
  end;
end;

procedure TTestXcomLightParity.IlPuntoDellaTabellaDovrebbeDareLaStessaOmbraDellaVecchiaFormula;
var
  LField: Integer;
  LX: Integer;
  LY: Integer;
  LNeighbours: TXcomLightNeighbours;
  LLight: TXcomTileLight;
  LExpected: Integer;
begin
  for LField := 1 to 60 do
  begin
    LNeighbours := RandomNeighbours;
    LLight.Build(LNeighbours);
    FReference.Build(LNeighbours);
    for LX := -40 to 72 do
      for LY := -80 to 120 do
      begin
        LExpected := FReference.ShadeAt(LX, LY);
        if LLight.ShadeAt(LX, LY) <> LExpected then
          Assert.Fail(Format('field %d: ShadeAt(%d, %d) = %d instead of %d', [LField, LX, LY,
            LLight.ShadeAt(LX, LY), LExpected]));
        if (LX >= 0) and (LX < TXcomLightGeometry.COLUMNS) and
          (LLight.ShadeOf(TXcomLightGeometry.Point(LX, LY)) <> LExpected) then
          Assert.Fail(Format('field %d: the table at (%d, %d) = %d instead of %d', [LField, LX, LY,
            LLight.ShadeOf(TXcomLightGeometry.Point(LX, LY)), LExpected]));
      end;
  end;
  Assert.Pass;
end;

procedure TTestXcomLightParity.IlColoreDiOgniLivelloDovrebbeEssereQuelloDiShadedColor;
var
  LSprite: TXcomSurface;
  LPixels: TBytes;
  LIndex: Integer;
  LLevel: Integer;
  LSource: Integer;
begin
  // every index of the palette once, on a sprite of 16x16 (index 0 is transparent)
  LSprite := TXcomSurface.Create(16, 16);
  try
    LPixels := LSprite.Pixels;
    for LIndex := 0 to 255 do
      LPixels[LIndex] := Byte(LIndex);
    for LLevel := 0 to 18 * TXcomTileLight.LEVEL do
    begin
      FOverlay.Clear;
      TXcomLightPainter.PaintLevel(FOverlay, LSprite, 0, 0, LLevel, FOverlay.Everything);
      for LSource := 1 to 255 do
        if FOverlay.Colors[(LSource div 16) * OVERLAY_WIDTH + LSource mod 16] <>
          FReference.ShadedColor(LSource, (LSource and 15) * TXcomTileLight.LEVEL + LLevel) then
          Assert.Fail(Format('index %d at level %d', [LSource, LLevel]));
    end;
  finally
    LSprite.Free;
  end;
  Assert.Pass;
end;

procedure TTestXcomLightParity.UnaSequenzaDiCopertureEPittureDovrebbeDareGliStessiPixelDiPrima;
var
  LRound: Integer;
  LStep: Integer;
  LSprite: TXcomSurface;
  LX: Integer;
  LY: Integer;
  LRange: TXcomGraphSubset;
  LNeighbours: TXcomLightNeighbours;
  LLight: TXcomTileLight;
  LShade: Integer;
  LTileX: Integer;
  LTileY: Integer;
  LLevel: Integer;
begin
  for LRound := 1 to 30 do
  begin
    // a new overlay for every round: the two start with no blends
    FOverlay.Free;
    FReference.Free;
    FOverlay := TXcomBlendOverlay.Create(OVERLAY_WIDTH, OVERLAY_HEIGHT);
    FReference := TReferenceLightOverlay.Create(OVERLAY_WIDTH, OVERLAY_HEIGHT);
    RandomPalette;
    for LStep := 1 to 120 do
    begin
      LSprite := FSprites[Next(Length(FSprites))];
      LX := Between(-50, OVERLAY_WIDTH + 10);
      LY := Between(-60, OVERLAY_HEIGHT + 10);
      LRange := RandomRange(LSprite, LX, LY);
      case Next(5) of
        0, 1:
          begin
            LNeighbours := RandomNeighbours;
            LLight.Build(LNeighbours);
            FReference.Build(LNeighbours);
            // mostly the shade of the tile, the case where only some pixels change
            if Next(3) = 0 then
              LShade := Between(0, 16)
            else
              LShade := LNeighbours[1, 1];
            // the sprites of a tile start at its corner, lifted by their offset; sometimes far from it
            LTileX := LX + Between(-6, 6) * Ord(Next(4) = 0);
            LTileY := LY + Between(-24, 24);
            TXcomLightPainter.PaintField(FOverlay, LSprite, LX, LY, LShade, LRange, LLight, LTileX, LTileY);
            FReference.PaintField(LSprite, LX, LY, LShade, LRange, LTileX, LTileY);
          end;
        2:
          begin
            LLevel := Between(0, 17 * TXcomTileLight.LEVEL);
            TXcomLightPainter.PaintLevel(FOverlay, LSprite, LX, LY, LLevel, LRange);
            FReference.PaintLevel(LSprite, LX, LY, LLevel, LRange);
          end;
      else
        FOverlay.Cover(LSprite, LX, LY, LRange);
        FReference.Cover(LSprite, LX, LY, LRange);
      end;
      AssertSame(Format('round %d step %d', [LRound, LStep]));
    end;
  end;
  Assert.Pass;
end;

procedure TTestXcomLightParity.UnoSpriteFuoriDallaSuperficieDovrebbeDareGliStessiPixelDiPrima;
const
  PLACES: array[0..7, 0..1] of Integer = ((-100, -100), (-31, 5), (95, 5), (96, 5), (5, -47), (5, 79), (5, 80),
    (200, 200));
var
  LIndex: Integer;
  LNeighbours: TXcomLightNeighbours;
  LLight: TXcomTileLight;
begin
  LNeighbours := RandomNeighbours;
  LLight.Build(LNeighbours);
  FReference.Build(LNeighbours);
  TXcomLightPainter.PaintLevel(FOverlay, FSprites[3], 20, 20, 300, FOverlay.Everything);
  FReference.PaintLevel(FSprites[3], 20, 20, 300, FOverlay.Everything);
  for LIndex := 0 to High(PLACES) do
  begin
    TXcomLightPainter.PaintField(FOverlay, FSprites[1], PLACES[LIndex, 0], PLACES[LIndex, 1], 17, FOverlay.Everything,
      LLight, PLACES[LIndex, 0], PLACES[LIndex, 1]);
    FReference.PaintField(FSprites[1], PLACES[LIndex, 0], PLACES[LIndex, 1], 17, FOverlay.Everything,
      PLACES[LIndex, 0], PLACES[LIndex, 1]);
    FOverlay.Cover(FSprites[0], PLACES[LIndex, 0] + 3, PLACES[LIndex, 1], FOverlay.Everything);
    FReference.Cover(FSprites[0], PLACES[LIndex, 0] + 3, PLACES[LIndex, 1], FOverlay.Everything);
    AssertSame(Format('place %d', [LIndex]));
  end;
  Assert.Pass;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLightParity);

end.
