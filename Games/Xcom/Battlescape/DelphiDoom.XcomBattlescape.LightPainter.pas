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
  DelphiDoom.XcomBattlescape.TileLight;

type
  /// <summary>
  ///   Goes over a sprite that was just drawn with a shade (blitNShade) and, where the light there is not that
  ///   shade, gives the overlay the color between the two shades of the ramp of the pixel. The picture of the game
  ///   is not touched. A later sprite drawn over it takes the colors away as it does with any blend
  /// </summary>
  TXcomLightPainter = class
  public
    /// <summary>
    ///   A sprite of a tile: the light is the field ALight of the tile whose sprite has its corner at (ATileX, ATileY)
    /// </summary>
    /// <param name="AShade">The shade the sprite was drawn with: where the field is the same nothing is done</param>
    /// <param name="ARange">The part of the surface the sprite was drawn in</param>
    class procedure PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, AShade: Integer;
      const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer); static;
    /// <summary>A sprite with one light for all its pixels (a unit), in parts of 256 of a shade level</summary>
    class procedure PaintLevel(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, ALevel: Integer;
      const ARange: TXcomGraphSubset); static;
  end;

implementation

class procedure TXcomLightPainter.PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY,
  AShade: Integer; const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer);
var
  LX: Integer;
  LY: Integer;
  LLevel: Integer;
  LBase: Integer;
  LSource: Integer;
  LPixels: PByte;
begin
  LPixels := PByte(ASprite.Pixels);
  LBase := AShade * TXcomTileLight.LEVEL;
  // only the pixels that are both on the surface and in the range
  for LY := Max(Max(ARange.BegY, 0) - AY, 0) to Min(Min(ARange.EndY, AOverlay.Height) - AY, ASprite.Height) - 1 do
    for LX := Max(Max(ARange.BegX, 0) - AX, 0) to Min(Min(ARange.EndX, AOverlay.Width) - AX, ASprite.Width) - 1 do
    begin
      LSource := LPixels[LY * ASprite.Width + LX];
      if LSource = 0 then
        Continue;
      LLevel := ALight.ShadeAt(AX + LX - ATileX, AY + LY - ATileY);
      if LLevel <> LBase then
        AOverlay.SetColor(AX + LX, AY + LY,
          AOverlay.ShadedColor(LSource, (LSource and 15) * TXcomTileLight.LEVEL + LLevel));
    end;
end;

class procedure TXcomLightPainter.PaintLevel(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY,
  ALevel: Integer; const ARange: TXcomGraphSubset);
var
  LX: Integer;
  LY: Integer;
  LSource: Integer;
  LPixels: PByte;
begin
  LPixels := PByte(ASprite.Pixels);
  for LY := Max(Max(ARange.BegY, 0) - AY, 0) to Min(Min(ARange.EndY, AOverlay.Height) - AY, ASprite.Height) - 1 do
    for LX := Max(Max(ARange.BegX, 0) - AX, 0) to Min(Min(ARange.EndX, AOverlay.Width) - AX, ASprite.Width) - 1 do
    begin
      LSource := LPixels[LY * ASprite.Width + LX];
      if LSource <> 0 then
        AOverlay.SetColor(AX + LX, AY + LY,
          AOverlay.ShadedColor(LSource, (LSource and 15) * TXcomTileLight.LEVEL + ALevel));
    end;
end;

end.
