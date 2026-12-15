{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the cache of the colors of the smooth light       }
{  (issue 211)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.LightPaintCache;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Types,
  DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.BlendOverlay, DelphiDoom.XcomBattlescape.TileLight,
  DelphiDoom.XcomBattlescape.LightPainter, DelphiDoom.XcomBattlescape.LightPaintCache;

type
  /// <summary>
  ///   The cache against the painter: frame after frame the overlay must be the one the painter gives, whatever
  ///   changes between two frames
  /// </summary>
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomLightPaintCache = class
  strict private
    type
      /// <summary>One lit sprite of a frame</summary>
      TCall = record
        Sprite: Integer;
        X: Integer;
        Y: Integer;
        Shade: Integer;
        Center: Integer;
        Side: Integer;
      end;
    var
      FCache: TXcomLightPaintCache;
      FCached: TXcomBlendOverlay;
      FDirect: TXcomBlendOverlay;
      FSprites: array[0..1] of TXcomSurface;
      FPalette: array[0..255] of TXcomColor;
      FCover: TXcomSurface;
    procedure SetPalette(AShift: Integer);
    function Light(const ACall: TCall): TXcomTileLight;
    procedure DrawFrame(const ACalls: array of TCall);
    procedure AssertSame;
    class function Call(ASprite, AX, AY, AShade, ACenter, ASide: Integer): TCall; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaStessaScenaDovrebbeDareIColoriDallaCache;
    [Test]
    procedure UnaPalettaNuovaDovrebbeRifareTuttiIColori;
    [Test]
    procedure UnaLuceOUnPostoCambiatoDovrebbeRifareSoloQuelloSprite;
    [Test]
    procedure UnoSpriteInPiuDovrebbeDareGliStessiPixelDelPittore;
    [Test]
    procedure UnaSuperficieDiAltraMisuraDovrebbeRifareTuttiIColori;
  end;

implementation

procedure TTestXcomLightPaintCache.Setup;
var
  LIndex: Integer;
  LPixel: Integer;
  LPixels: TBytes;
begin
  FCache :=TXcomLightPaintCache.Create;
  FCached := TXcomBlendOverlay.Create(80, 60);
  FDirect := TXcomBlendOverlay.Create(80, 60);
  FSprites[0] := TXcomSurface.Create(32, 40);
  FSprites[1] := TXcomSurface.Create(32, 48);
  FCover := TXcomSurface.Create(20, 10);
  for LIndex := 0 to High(FSprites) do
  begin
    LPixels := FSprites[LIndex].Pixels;
    // stripes of colors and holes
    for LPixel := 0 to High(LPixels) do
      if LPixel mod 7 = 3 then
        LPixels[LPixel] := 0
      else
        LPixels[LPixel] := Byte(16 + (LPixel * 13 + LIndex) mod 200);
  end;
  FCover.DrawRect(0, 0, 20, 10, 9);
  SetPalette(0);
end;

procedure TTestXcomLightPaintCache.TearDown;
begin
  FCover.Free;
  FSprites[1].Free;
  FSprites[0].Free;
  FDirect.Free;
  FCached.Free;
  FCache.Free;
end;

procedure TTestXcomLightPaintCache.SetPalette(AShift: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(LIndex + AShift);
    FPalette[LIndex].Green := Byte(255 - LIndex);
    FPalette[LIndex].Blue := Byte(LIndex * 3);
    FPalette[LIndex].Alpha := 255;
  end;
  FCached.SetPalette(FPalette);
  FDirect.SetPalette(FPalette);
end;

class function TTestXcomLightPaintCache.Call(ASprite, AX, AY, AShade, ACenter, ASide: Integer): TCall;
begin
  Result.Sprite := ASprite;
  Result.X := AX;
  Result.Y := AY;
  Result.Shade := AShade;
  Result.Center := ACenter;
  Result.Side := ASide;
end;

function TTestXcomLightPaintCache.Light(const ACall: TCall): TXcomTileLight;
var
  LNeighbours: TXcomLightNeighbours;
  LX: Integer;
  LY: Integer;
begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
      LNeighbours[LX, LY] := TXcomTileLight.NOT_LIT;
  LNeighbours[1, 1] := ACall.Center;
  LNeighbours[2, 1] := ACall.Side;
  LNeighbours[1, 0] := ACall.Side div 2;
  Result.Build(LNeighbours);
end;

procedure TTestXcomLightPaintCache.DrawFrame(const ACalls: array of TCall);
var
  LIndex: Integer;
  LLight: TXcomTileLight;
begin
  // a frame as the map draws it: the overlay from nothing, every lit sprite, a solid sprite over some of them
  FCached.Clear;
  FDirect.Clear;
  FCache.BeginFrame(FCached);
  for LIndex := 0 to High(ACalls) do
  begin
    LLight := Light(ACalls[LIndex]);
    FCache.PaintField(FCached, FSprites[ACalls[LIndex].Sprite], ACalls[LIndex].X, ACalls[LIndex].Y,
      ACalls[LIndex].Shade, FCached.Everything, LLight, ACalls[LIndex].X, ACalls[LIndex].Y);
    TXcomLightPainter.PaintField(FDirect, FSprites[ACalls[LIndex].Sprite], ACalls[LIndex].X, ACalls[LIndex].Y,
      ACalls[LIndex].Shade, FDirect.Everything, LLight, ACalls[LIndex].X, ACalls[LIndex].Y);
    FCached.Cover(FCover, ACalls[LIndex].X + 5, ACalls[LIndex].Y + 30);
    FDirect.Cover(FCover, ACalls[LIndex].X + 5, ACalls[LIndex].Y + 30);
  end;
  AssertSame;
end;

procedure TTestXcomLightPaintCache.AssertSame;
var
  LIndex: Integer;
begin
  Assert.AreEqual(FDirect.HasBlends, FCached.HasBlends, 'HasBlends');
  for LIndex := 0 to FDirect.Width * FDirect.Height - 1 do
  begin
    Assert.AreEqual(FDirect.Valid[LIndex], FCached.Valid[LIndex], 'blend at ' + IntToStr(LIndex));
    if FDirect.Valid[LIndex] <> 0 then
      Assert.AreEqual(FDirect.Colors[LIndex], FCached.Colors[LIndex], 'color at ' + IntToStr(LIndex));
  end;
end;

procedure TTestXcomLightPaintCache.LaStessaScenaDovrebbeDareIColoriDallaCache;
const
  SCENE: array[0..2, 0..5] of Integer = ((0, 0, 0, 4, 4, 12), (1, 30, 5, 4, 4, 0), (0, 50, 20, 7, 7, 2));
var
  LCalls: array[0..2] of TCall;
  LIndex: Integer;
begin
  for LIndex := 0 to 2 do
    LCalls[LIndex] := Call(SCENE[LIndex, 0], SCENE[LIndex, 1], SCENE[LIndex, 2], SCENE[LIndex, 3], SCENE[LIndex, 4],
      SCENE[LIndex, 5]);
  DrawFrame(LCalls);
  Assert.AreEqual<Int64>(3, FCache.Misses);
  DrawFrame(LCalls);
  DrawFrame(LCalls);
  Assert.AreEqual<Int64>(3, FCache.Misses);
  Assert.AreEqual<Int64>(6, FCache.Hits);
end;

procedure TTestXcomLightPaintCache.UnaPalettaNuovaDovrebbeRifareTuttiIColori;
var
  LCalls: array[0..1] of TCall;
begin
  LCalls[0] := Call(0, 0, 0, 4, 4, 12);
  LCalls[1] := Call(1, 30, 5, 4, 4, 0);
  DrawFrame(LCalls);
  // a fade: the overlay of the next frame has other colors for the same indexes
  SetPalette(40);
  DrawFrame(LCalls);
  Assert.AreEqual<Int64>(4, FCache.Misses);
  Assert.AreEqual<Int64>(0, FCache.Hits);
end;

procedure TTestXcomLightPaintCache.UnaLuceOUnPostoCambiatoDovrebbeRifareSoloQuelloSprite;
var
  LCalls: array[0..3] of TCall;
begin
  LCalls[0] := Call(0, 0, 0, 4, 4, 12);
  LCalls[1] := Call(1, 30, 5, 4, 4, 0);
  LCalls[2] := Call(0, 50, 20, 7, 7, 2);
  LCalls[3] := Call(1, 10, 25, 3, 3, 9);
  DrawFrame(LCalls);
  // a neighbour seen (the field), the camera (the place), a door opened (the shade of the sprite)
  LCalls[0].Side := 13;
  LCalls[1].X := 31;
  LCalls[2].Shade := 6;
  DrawFrame(LCalls);
  Assert.AreEqual<Int64>(4 + 3, FCache.Misses);
  Assert.AreEqual<Int64>(1, FCache.Hits);
  // the sprite of the tile changes with the animation
  LCalls[3].Sprite := 0;
  DrawFrame(LCalls);
  Assert.AreEqual<Int64>(4 + 3 + 1, FCache.Misses);
end;

procedure TTestXcomLightPaintCache.UnoSpriteInPiuDovrebbeDareGliStessiPixelDelPittore;
var
  LBefore: array[0..2] of TCall;
  LAfter: array[0..3] of TCall;
begin
  LBefore[0] := Call(0, 0, 0, 4, 4, 12);
  LBefore[1] := Call(1, 30, 5, 4, 4, 0);
  LBefore[2] := Call(0, 50, 20, 7, 7, 2);
  DrawFrame(LBefore);
  // a unit walks into view: every call after it is the one before of the frame before
  LAfter[0] := LBefore[0];
  LAfter[1] := Call(1, 20, 10, 5, 5, 15);
  LAfter[2] := LBefore[1];
  LAfter[3] := LBefore[2];
  DrawFrame(LAfter);
  DrawFrame(LAfter);
  DrawFrame(LBefore);
  Assert.Pass;
end;

procedure TTestXcomLightPaintCache.UnaSuperficieDiAltraMisuraDovrebbeRifareTuttiIColori;
var
  LCalls: array[0..0] of TCall;
begin
  LCalls[0] := Call(0, 60, 40, 4, 4, 12);
  DrawFrame(LCalls);
  // the window is made smaller: the sprite on the edge is cut in another place
  FCached.Free;
  FDirect.Free;
  FCached := TXcomBlendOverlay.Create(70, 50);
  FDirect := TXcomBlendOverlay.Create(70, 50);
  FCached.SetPalette(FPalette);
  FDirect.SetPalette(FPalette);
  DrawFrame(LCalls);
  Assert.AreEqual<Int64>(2, FCache.Misses);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLightPaintCache);

end.
