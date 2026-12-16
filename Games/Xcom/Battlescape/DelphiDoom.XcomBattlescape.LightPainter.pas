{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the colors of the pixels of  }
{  a shaded sprite when the light changes between the shades of the palette    }
{  (issue 211)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.LightPainter;

interface

uses
  System.Math, DelphiDoom.XcomSurface.Types, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.BlendOverlay,
  DelphiDoom.XcomBattlescape.LightGeometry, DelphiDoom.XcomBattlescape.TileLight;

type
  /// <summary>
  ///   Goes over a sprite that was just drawn with a shade (blitNShade) and, where the light there is not that
  ///   shade, gives the overlay the color between the two shades of the ramp of the pixel. The picture of the game
  ///   is not touched. A later sprite drawn over it takes the colors away as it does with any blend.
  ///   It runs on every lit sprite of every frame: the pixels are worked out a row at a time, with the points of
  ///   the light taken from TXcomLightGeometry and the colors from the palette of the overlay, and given to the
  ///   overlay a row at a time (the colors are the ones of TXcomBlendOverlay.ShadedColor)
  /// </summary>
  TXcomLightPainter = class
  public
    type
      /// <summary>
      ///   Where the colors of a row go (TXcomBlendOverlay.SetRowColors, or who keeps them): ACount pixels from
      ///   (AX, AY), the pixel AX + n takes AColors[n] where AMask[n] is not 0. ACount is never over ROW_CHUNK
      /// </summary>
      TRowSink = procedure(AX, AY, ACount: Integer; AColors: PCardinal; AMask: PByte) of object;

    const
      /// <summary>The most pixels of a row given to the sink in one call</summary>
      ROW_CHUNK = 128;
  public
    /// <summary>
    ///   A sprite of a tile: the light is the field ALight of the tile whose sprite has its corner at (ATileX, ATileY)
    /// </summary>
    /// <param name="AShade">The shade the sprite was drawn with: where the field is the same nothing is done</param>
    /// <param name="ARange">The part of the surface the sprite was drawn in</param>
    class procedure PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, AShade: Integer;
      const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer); overload; static;
    /// <summary>
    ///   PaintField with the colors given to ASink instead of the overlay (the overlay gives the size of the surface
    ///   and the palette): the same calls the overlay would get, in the same order
    /// </summary>
    class procedure PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, AShade: Integer;
      const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer;
      ASink: TRowSink); overload; static;
    /// <summary>A sprite with one light for all its pixels (a unit), in parts of 256 of a shade level</summary>
    class procedure PaintLevel(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, ALevel: Integer;
      const ARange: TXcomGraphSubset); static;
  end;

implementation

uses
  System.SysUtils;

const
  ROW_CHUNK = TXcomLightPainter.ROW_CHUNK;
  // the last shade of a ramp: further on the shading of the game gives color 15 of the palette
  LAST_SHADE = 15;

type
  TPaletteColors = array[0..255] of Cardinal;
  PPaletteColors = ^TPaletteColors;

/// <summary>TXcomBlendOverlay.ShadedColor on the palette of the overlay (the same color, bit by bit)</summary>
function ShadedColor(APalette: PPaletteColors; AGroup, APosition: Integer): Cardinal; inline;
var
  LShade: Integer;
  LFraction: Cardinal;
  LFirst: Cardinal;
  LSecond: Cardinal;
begin
  if APosition < 0 then
    APosition := 0;
  LShade := APosition shr 8;
  LFraction := Cardinal(APosition and $FF);
  if LShade > LAST_SHADE then
    Result := APalette[LAST_SHADE]
  else
  begin
    LFirst := APalette[(AGroup and $F0) + LShade];
    if LFraction = 0 then
      Result := LFirst
    else
    begin
      if LShade = LAST_SHADE then
        LSecond := APalette[LAST_SHADE]
      else
        LSecond := APalette[(AGroup and $F0) + LShade + 1];
      // TXcomBlendOverlay.Mix with red and blue in one product: each channel stays under 65536, none carries over
      Result := $FF000000
        or ((((LFirst and $FF00FF) * (256 - LFraction) + (LSecond and $FF00FF) * LFraction) shr 8) and $FF00FF)
        or ((((LFirst and $FF00) * (256 - LFraction) + (LSecond and $FF00) * LFraction) shr 8) and $FF00);
    end;
  end;
end;

class procedure TXcomLightPainter.PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY,
  AShade: Integer; const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer);
begin
  PaintField(AOverlay, ASprite, AX, AY, AShade, ARange, ALight, ATileX, ATileY, AOverlay.SetRowColors);
end;

class procedure TXcomLightPainter.PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY,
  AShade: Integer; const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer;
  ASink: TRowSink);
var
  LX: Integer;
  LY: Integer;
  LIndex: Integer;
  LCount: Integer;
  LWidth: Integer;
  LFirstX: Integer;
  LLastX: Integer;
  LFirstY: Integer;
  LLastY: Integer;
  LLevel: Integer;
  LBase: Integer;
  LSource: Integer;
  LRelativeX: Integer;
  LRelativeY: Integer;
  LAny: Boolean;
  LPixels: TBytes;
  LRow: PByte;
  LPalette: PPaletteColors;
  LColors: array[0..ROW_CHUNK - 1] of Cardinal;
  LMask: array[0..ROW_CHUNK - 1] of Byte;
begin
  LWidth := ASprite.Width;
  // only the pixels that are both on the surface and in the range
  LFirstX := Max(Max(ARange.BegX, 0) - AX, 0);
  LLastX := Min(Min(ARange.EndX, AOverlay.Width) - AX, LWidth) - 1;
  LFirstY := Max(Max(ARange.BegY, 0) - AY, 0);
  LLastY := Min(Min(ARange.EndY, AOverlay.Height) - AY, ASprite.Height) - 1;
  if (LFirstX > LLastX) or (LFirstY > LLastY) then
    Exit;
  LPixels := ASprite.Pixels;
  LPalette := PPaletteColors(AOverlay.PaletteColors);
  LBase := AShade * TXcomTileLight.LEVEL;
  for LY := LFirstY to LLastY do
  begin
    LRow := @LPixels[LY * LWidth];
    LRelativeY := AY + LY - ATileY;
    LX := LFirstX;
    while LX <= LLastX do
    begin
      LCount := Min(LLastX - LX + 1, ROW_CHUNK);
      LAny := False;
      for LIndex := 0 to LCount - 1 do
      begin
        LMask[LIndex] := 0;
        LSource := LRow[LX + LIndex];
        if LSource = 0 then
          Continue;
        LRelativeX := AX + LX + LIndex - ATileX;
        if (LRelativeX >= 0) and (LRelativeX < TXcomLightGeometry.COLUMNS) then
          LLevel := ALight.ShadeOf(TXcomLightGeometry.Point(LRelativeX, LRelativeY))
        else
          LLevel := ALight.ShadeAt(LRelativeX, LRelativeY);
        if LLevel <> LBase then
        begin
          LColors[LIndex] := ShadedColor(LPalette, LSource, (LSource and 15) * TXcomTileLight.LEVEL + LLevel);
          LMask[LIndex] := 1;
          LAny := True;
        end;
      end;
      if LAny then
        ASink(AX + LX, AY + LY, LCount, @LColors[0], @LMask[0]);
      Inc(LX, LCount);
    end;
  end;
end;

class procedure TXcomLightPainter.PaintLevel(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY,
  ALevel: Integer; const ARange: TXcomGraphSubset);
var
  LX: Integer;
  LY: Integer;
  LIndex: Integer;
  LCount: Integer;
  LWidth: Integer;
  LFirstX: Integer;
  LLastX: Integer;
  LFirstY: Integer;
  LLastY: Integer;
  LSource: Integer;
  LAny: Boolean;
  LPixels: TBytes;
  LRow: PByte;
  LPalette: PPaletteColors;
  LColors: array[0..ROW_CHUNK - 1] of Cardinal;
  LMask: array[0..ROW_CHUNK - 1] of Byte;
begin
  LWidth := ASprite.Width;
  LFirstX := Max(Max(ARange.BegX, 0) - AX, 0);
  LLastX := Min(Min(ARange.EndX, AOverlay.Width) - AX, LWidth) - 1;
  LFirstY := Max(Max(ARange.BegY, 0) - AY, 0);
  LLastY := Min(Min(ARange.EndY, AOverlay.Height) - AY, ASprite.Height) - 1;
  if (LFirstX > LLastX) or (LFirstY > LLastY) then
    Exit;
  LPixels := ASprite.Pixels;
  LPalette := PPaletteColors(AOverlay.PaletteColors);
  for LY := LFirstY to LLastY do
  begin
    LRow := @LPixels[LY * LWidth];
    LX := LFirstX;
    while LX <= LLastX do
    begin
      LCount := Min(LLastX - LX + 1, ROW_CHUNK);
      LAny := False;
      for LIndex := 0 to LCount - 1 do
      begin
        LSource := LRow[LX + LIndex];
        LMask[LIndex] := Ord(LSource <> 0);
        if LSource <> 0 then
        begin
          LColors[LIndex] := ShadedColor(LPalette, LSource, (LSource and 15) * TXcomTileLight.LEVEL + ALevel);
          LAny := True;
        end;
      end;
      if LAny then
        AOverlay.SetRowColors(AX + LX, AY + LY, LCount, @LColors[0], @LMask[0]);
      Inc(LX, LCount);
    end;
  end;
end;

end.
