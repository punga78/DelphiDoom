{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the pixels of a drawing                           }
{                                                                              }
{  Port of war1 (acoto87/war1), the use the renderer makes of SDL3             }
{  (SDL_RenderTexture, SDL_RenderTextureRotated, SDL_RenderFillRect,           }
{  SDL_RenderRect: software renderer on a 320 x 200 RGBA surface), (c) 2019    }
{  Alejandro Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). The }
{  pixels follow the software renderer of SDL3 (zlib License, (c) Sam Lantinga)}
{  as it behaves, proved against the real SDL3.dll. This is an altered version,}
{  not the original.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Render.Blitter;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  System.SysUtils, System.Math, DelphiDoom.War.Types, DelphiDoom.War.Graphics.Types, DelphiDoom.War.Render.Types;

type
  /// <summary>
  ///   An image of RGBA bytes that drawings are made on, as the software renderer of SDL3 makes them. A blit takes a
  ///   part of a source image to a rectangle of the canvas with the nearest pixel, flipped as the blit says, multiplied
  ///   by its color (the color mod of the texture: 255 leaves a channel as it is) and by its opacity (the alpha mod),
  ///   and blended on what is there with the alpha of the source (SDL_BLENDMODE_BLEND). The rectangles are cut to
  ///   integers as SDL does ((int) of each float), so a drawing is the same as the real renderer
  /// </summary>
  TWarImageBlitter = class
  strict private
    FWidth: Integer;
    FHeight: Integer;
    FPixels: TBytes;
    /// <summary>The canvas was cleared with an opaque colour, so the alpha of every pixel is 255 (blends keep it)</summary>
    FOpaque: Boolean;
    FDrawing: Boolean;
    procedure BlendPixel(AOffset: Integer; ARed, AGreen, ABlue, AAlpha: Integer); inline;
    procedure BlendLinePixel(AOffset: Integer; const AColor: TWarRgba); inline;
    procedure BlendPacked(AOffset: Integer; ARed, AGreen, ABlue, AAlpha: Cardinal);
    procedure DrawCopy(const ASource: TWarImage; ASourceX, ASourceY, ADestX, ADestY, AWidth, AHeight: Integer);
    procedure BlendSum(AOffset: Integer; ARed, AGreen, ABlue, AAlpha: Integer);
    procedure DrawLineHorizontal(AX1, AX2, AY: Integer; const AColor: TWarRgba);
    procedure DrawLineVertical(AX, AY1, AY2: Integer; const AColor: TWarRgba);
    procedure PlotLinePoint(AX, AY: Integer; const AColor: TWarRgba); inline;
    procedure DrawLineWalk(AX1, AY1, AX2, AY2: Integer; const AColor: TWarRgba);
  public
    /// <summary>A transparent canvas of AWidth x AHeight pixels</summary>
    constructor Create(AWidth, AHeight: Integer);
    /// <summary>Every pixel to the color (SDL_RenderClear)</summary>
    procedure Clear(const AColor: TWarRgba);
    /// <summary>Draws one blit from the source (Width * Height * 4 bytes); EWarException if the part is outside the source</summary>
    procedure Draw(const ASource: TWarImage; const ABlit: TWarBlit);
    /// <summary>SDL_RenderFillRect with the blend mode SDL_BLENDMODE_BLEND (wr_fillRect)</summary>
    procedure FillRect(const ARect: TWarRectF; const AColor: TWarRgba);
    /// <summary>SDL_RenderRect with the blend mode SDL_BLENDMODE_BLEND (wr_strokeRect): one pixel of outline</summary>
    procedure StrokeRect(const ARect: TWarRectF; const AColor: TWarRgba);
    /// <summary>
    ///   SDL_RenderLine with the blend mode SDL_BLENDMODE_BLEND (wr_strokeLine): both ends are drawn. Along a row or a
    ///   column the ends are cut with floor; any other line is cut with (int) and walked one pixel at a time (4-connected,
    ///   from the end with the smaller x). Same pixels as the real SDL3 when the alpha is 255, except for an oblique line
    ///   with a coordinate in (-1, 0), that SDL draws another way (not kept)
    /// </summary>
    procedure StrokeLine(AX1, AY1, AX2, AY2: Single; const AColor: TWarRgba);
    /// <summary>The width of the canvas, in pixels</summary>
    property Width: Integer read FWidth;
    /// <summary>The height of the canvas, in pixels</summary>
    property Height: Integer read FHeight;
    /// <summary>The pixels, row by row, R G B A</summary>
    property Pixels: TBytes read FPixels;
    /// <summary>
    ///   True (the default) writes the pixels. False leaves them as they are in every drawing, while the arguments are
    ///   checked as ever: for frames that nobody sees, as the ones played again to load a saved game
    /// </summary>
    property Drawing: Boolean read FDrawing write FDrawing;
  end;

implementation

{ TWarImageBlitter }

constructor TWarImageBlitter.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
  FDrawing := True;
  SetLength(FPixels, AWidth * AHeight * WAR_PIXEL_SIZE);
end;

procedure TWarImageBlitter.Clear(const AColor: TWarRgba);
var
  LIndex: Integer;
begin
  // every blend of an opaque canvas leaves it opaque (alpha + 255 * (255 - alpha) / 255 is 255): a copy then needs no read
  FOpaque := AColor.A = 255;
  if not FDrawing then
    Exit;
  for LIndex := 0 to FWidth * FHeight - 1 do
  begin
    FPixels[LIndex * 4] := AColor.R;
    FPixels[LIndex * 4 + 1] := AColor.G;
    FPixels[LIndex * 4 + 2] := AColor.B;
    FPixels[LIndex * 4 + 3] := AColor.A;
  end;
end;

procedure TWarImageBlitter.BlendPixel(AOffset: Integer; ARed, AGreen, ABlue, AAlpha: Integer);
var
  LInverse: Integer;
begin
  // SDL_Blit_Slow / SDL_BlendFillRect: every product is divided by 255 and cut on its own
  LInverse := 255 - AAlpha;
  FPixels[AOffset] := Byte((ARed * AAlpha) div 255 + (FPixels[AOffset] * LInverse) div 255);
  FPixels[AOffset + 1] := Byte((AGreen * AAlpha) div 255 + (FPixels[AOffset + 1] * LInverse) div 255);
  FPixels[AOffset + 2] := Byte((ABlue * AAlpha) div 255 + (FPixels[AOffset + 2] * LInverse) div 255);
  FPixels[AOffset + 3] := Byte(AAlpha + (FPixels[AOffset + 3] * LInverse) div 255);
end;

procedure TWarImageBlitter.BlendPacked(AOffset: Integer; ARed, AGreen, ABlue, AAlpha: Cardinal);
var
  LSourceRedBlue: Cardinal;
  LDestRedBlue: Cardinal;
  LSourceGreen: Cardinal;
  LDestGreen: Cardinal;
  LDestAlpha: Cardinal;
begin
  // BlitRGBtoRGBPixelAlpha of SDL_blit_A.c (no color or alpha mod): red and blue are calculated together in one word
  // and the products are divided by 256, so the result is not the one of the generic blit; opaque pixels are copied
  // (the alpha of the canvas is kept) and transparent ones skipped
  if AAlpha = 0 then
    Exit;
  if AAlpha = 255 then
  begin
    FPixels[AOffset] := ARed;
    FPixels[AOffset + 1] := AGreen;
    FPixels[AOffset + 2] := ABlue;
    Exit;
  end;
  LDestAlpha := FPixels[AOffset + 3];
  LSourceRedBlue := ARed or (ABlue shl 16);
  LDestRedBlue := FPixels[AOffset] or (Cardinal(FPixels[AOffset + 2]) shl 16);
  LDestRedBlue := (LDestRedBlue + (((LSourceRedBlue - LDestRedBlue) * AAlpha) shr 8)) and $00FF00FF;
  LSourceGreen := AGreen shl 8;
  LDestGreen := Cardinal(FPixels[AOffset + 1]) shl 8;
  LDestGreen := (LDestGreen + (((LSourceGreen - LDestGreen) * AAlpha) shr 8)) and $0000FF00;
  LDestAlpha := AAlpha + (LDestAlpha * (255 - AAlpha)) div 255;
  FPixels[AOffset] := Byte(LDestRedBlue);
  FPixels[AOffset + 1] := Byte(LDestGreen shr 8);
  FPixels[AOffset + 2] := Byte(LDestRedBlue shr 16);
  FPixels[AOffset + 3] := Byte(LDestAlpha);
end;

procedure TWarImageBlitter.BlendSum(AOffset: Integer; ARed, AGreen, ABlue, AAlpha: Integer);
var
  LInverse: Integer;
begin
  // the copy of a flipped picture: every channel is one division of the sum
  LInverse := 255 - AAlpha;
  FPixels[AOffset] := Byte((ARed * AAlpha + FPixels[AOffset] * LInverse) div 255);
  FPixels[AOffset + 1] := Byte((AGreen * AAlpha + FPixels[AOffset + 1] * LInverse) div 255);
  FPixels[AOffset + 2] := Byte((ABlue * AAlpha + FPixels[AOffset + 2] * LInverse) div 255);
  FPixels[AOffset + 3] := Byte(AAlpha + (FPixels[AOffset + 3] * LInverse) div 255);
end;

procedure TWarImageBlitter.BlendLinePixel(AOffset: Integer; const AColor: TWarRgba);
var
  LInverse: Integer;
begin
  // SDL_BlendLine: one division of the sum, not the sum of two divisions
  LInverse := 255 - AColor.A;
  FPixels[AOffset] := Byte((AColor.R * AColor.A + FPixels[AOffset] * LInverse) div 255);
  FPixels[AOffset + 1] := Byte((AColor.G * AColor.A + FPixels[AOffset + 1] * LInverse) div 255);
  FPixels[AOffset + 2] := Byte((AColor.B * AColor.A + FPixels[AOffset + 2] * LInverse) div 255);
  FPixels[AOffset + 3] := Byte(AColor.A + (FPixels[AOffset + 3] * LInverse) div 255);
end;

procedure TWarImageBlitter.DrawCopy(const ASource: TWarImage; ASourceX, ASourceY, ADestX, ADestY, AWidth, AHeight: Integer);
var
  LRow: Integer;
  LColumn: Integer;
  LSource: PCardinal;
  LDest: PCardinal;
  LValue: Cardinal;
  LAlpha: Cardinal;
begin
  // BlendPacked for every pixel of a rectangle that is copied as it is: the pixel is one word, an opaque one replaces the
  // colour of the canvas (its alpha stays), a transparent one is skipped and the rest is blended
  for LRow := 0 to AHeight - 1 do
  begin
    LSource := PCardinal(@ASource.Pixels[((ASourceY + LRow) * ASource.Width + ASourceX) * WAR_PIXEL_SIZE]);
    LDest := PCardinal(@FPixels[((ADestY + LRow) * FWidth + ADestX) * WAR_PIXEL_SIZE]);
    LColumn := 0;
    if FOpaque then
      // four opaque pixels in a row (the usual terrain) go as they are
      while LColumn + 3 < AWidth do
      begin
        if (PCardinal(NativeUInt(LSource))^ and PCardinal(NativeUInt(LSource) + 4)^ and
          PCardinal(NativeUInt(LSource) + 8)^ and PCardinal(NativeUInt(LSource) + 12)^) shr 24 <> 255 then
          Break;
        PCardinal(NativeUInt(LDest))^ := PCardinal(NativeUInt(LSource))^;
        PCardinal(NativeUInt(LDest) + 4)^ := PCardinal(NativeUInt(LSource) + 4)^;
        PCardinal(NativeUInt(LDest) + 8)^ := PCardinal(NativeUInt(LSource) + 8)^;
        PCardinal(NativeUInt(LDest) + 12)^ := PCardinal(NativeUInt(LSource) + 12)^;
        Inc(LSource, 4);
        Inc(LDest, 4);
        Inc(LColumn, 4);
      end;
    while LColumn < AWidth do
    begin
      Inc(LColumn);
      LValue := LSource^;
      LAlpha := LValue shr 24;
      if LAlpha = 255 then
      begin
        if FOpaque then
          LDest^ := LValue
        else
          LDest^ := (LDest^ and $FF000000) or (LValue and $00FFFFFF);
      end
      else if LAlpha <> 0 then
        BlendPacked(Integer(NativeUInt(LDest) - NativeUInt(@FPixels[0])), LValue and $FF, (LValue shr 8) and $FF,
          (LValue shr 16) and $FF, LAlpha);
      Inc(LSource);
      Inc(LDest);
    end;
  end;
end;

procedure TWarImageBlitter.Draw(const ASource: TWarImage; const ABlit: TWarBlit);
var
  LSourceX: Integer;
  LSourceY: Integer;
  LSourceWidth: Integer;
  LSourceHeight: Integer;
  LDestX: Integer;
  LDestY: Integer;
  LDestWidth: Integer;
  LDestHeight: Integer;
  LStepX: Integer;
  LStepY: Integer;
  LX: Integer;
  LY: Integer;
  LRow: Integer;
  LColumn: Integer;
  LSourceRow: Integer;
  LSourceColumn: Integer;
  LSource: Integer;
  LAlpha: Integer;
  LRed: Integer;
  LGreen: Integer;
  LBlue: Integer;
  LPacked: Boolean;
  LSummed: Boolean;
begin
  if (ABlit.Source.X < 0) or (ABlit.Source.Y < 0) or (ABlit.Source.X + ABlit.Source.Width > ASource.Width) or
    (ABlit.Source.Y + ABlit.Source.Height > ASource.Height) or
    (Length(ASource.Pixels) < ASource.Width * ASource.Height * WAR_PIXEL_SIZE) then
    raise EWarException.CreateFmt(SWarRenderImageSize, [Length(ASource.Pixels), ASource.Width, ASource.Height,
      ASource.Width * ASource.Height * WAR_PIXEL_SIZE]);
  // after the check: a part outside the source is an error also in a frame that is not drawn
  if not FDrawing then
    Exit;
  // SW_QueueCopy: (int) of every float
  LSourceX := Trunc(ABlit.Source.X);
  LSourceY := Trunc(ABlit.Source.Y);
  LSourceWidth := Trunc(ABlit.Source.Width);
  LSourceHeight := Trunc(ABlit.Source.Height);
  LDestX := Trunc(ABlit.Destination.X);
  LDestY := Trunc(ABlit.Destination.Y);
  LDestWidth := Trunc(ABlit.Destination.Width);
  LDestHeight := Trunc(ABlit.Destination.Height);
  if (LDestWidth <= 0) or (LDestHeight <= 0) or (LSourceWidth <= 0) or (LSourceHeight <= 0) then
    Exit;
  // without a color or alpha mod SDL picks a blitter by the shape of the copy: a 1:1 copy (cut or not) uses the packed
  // blit; a flipped one and a scaled one cut by the canvas (a scaled picture is made first and then copied) the one with
  // one division of the sum (issue #253: the scaled and cut copy was packed, one off in a channel with a partial alpha);
  // a scaled one all inside the canvas the generic blit that modulates and divides every product
  LPacked := False;
  LSummed := False;
  if (ABlit.Color.A = 255) and (ABlit.Color.R = 255) and (ABlit.Color.G = 255) and (ABlit.Color.B = 255) then
  begin
    LSummed := ABlit.FlipHorizontal or ABlit.FlipVertical or (((LSourceWidth <> LDestWidth) or
      (LSourceHeight <> LDestHeight)) and ((LDestX < 0) or (LDestY < 0) or (LDestX + LDestWidth > FWidth) or
      (LDestY + LDestHeight > FHeight)));
    LPacked := (not LSummed) and (LSourceWidth = LDestWidth) and (LSourceHeight = LDestHeight);
  end;
  // the common case: a 1:1 copy that is all inside the canvas goes pixel by pixel on pointers (the same packed blit)
  if LPacked and (LSourceWidth = LDestWidth) and (LSourceHeight = LDestHeight) and (LDestX >= 0) and (LDestY >= 0) and
    (LDestX + LDestWidth <= FWidth) and (LDestY + LDestHeight <= FHeight) then
  begin
    DrawCopy(ASource, LSourceX, LSourceY, LDestX, LDestY, LDestWidth, LDestHeight);
    Exit;
  end;
  // the nearest scale of SDL_Blit_Slow: 16.16 steps starting in the middle of the first pixel
  LStepX := (LSourceWidth shl 16) div LDestWidth;
  LStepY := (LSourceHeight shl 16) div LDestHeight;
  for LRow := 0 to LDestHeight - 1 do
  begin
    LY := LDestY + LRow;
    if (LY < 0) or (LY >= FHeight) then
      Continue;
    if ABlit.FlipVertical then
      LSourceRow := ((LDestHeight - 1 - LRow) * LStepY + LStepY div 2) shr 16
    else
      LSourceRow := (LRow * LStepY + LStepY div 2) shr 16;
    for LColumn := 0 to LDestWidth - 1 do
    begin
      LX := LDestX + LColumn;
      if (LX < 0) or (LX >= FWidth) then
        Continue;
      if ABlit.FlipHorizontal then
        LSourceColumn := ((LDestWidth - 1 - LColumn) * LStepX + LStepX div 2) shr 16
      else
        LSourceColumn := (LColumn * LStepX + LStepX div 2) shr 16;
      LSource := ((LSourceY + LSourceRow) * ASource.Width + LSourceX + LSourceColumn) * WAR_PIXEL_SIZE;
      if LPacked then
      begin
        BlendPacked((LY * FWidth + LX) * WAR_PIXEL_SIZE, ASource.Pixels[LSource], ASource.Pixels[LSource + 1],
          ASource.Pixels[LSource + 2], ASource.Pixels[LSource + 3]);
        Continue;
      end;
      if LSummed then
      begin
        BlendSum((LY * FWidth + LX) * WAR_PIXEL_SIZE, ASource.Pixels[LSource], ASource.Pixels[LSource + 1],
          ASource.Pixels[LSource + 2], ASource.Pixels[LSource + 3]);
        Continue;
      end;
      LAlpha := (ASource.Pixels[LSource + 3] * ABlit.Color.A) div 255;
      LRed := (ASource.Pixels[LSource] * ABlit.Color.R) div 255;
      LGreen := (ASource.Pixels[LSource + 1] * ABlit.Color.G) div 255;
      LBlue := (ASource.Pixels[LSource + 2] * ABlit.Color.B) div 255;
      BlendPixel((LY * FWidth + LX) * WAR_PIXEL_SIZE, LRed, LGreen, LBlue, LAlpha);
    end;
  end;
end;

procedure TWarImageBlitter.FillRect(const ARect: TWarRectF; const AColor: TWarRgba);
var
  LX: Integer;
  LY: Integer;
  LWidth: Integer;
  LHeight: Integer;
  LColumn: Integer;
  LRow: Integer;
begin
  if not FDrawing then
    Exit;
  LX := Trunc(ARect.X);
  LY := Trunc(ARect.Y);
  LWidth := Trunc(ARect.Width);
  LHeight := Trunc(ARect.Height);
  for LRow := Max(LY, 0) to Min(LY + LHeight, FHeight) - 1 do
    for LColumn := Max(LX, 0) to Min(LX + LWidth, FWidth) - 1 do
      BlendPixel((LRow * FWidth + LColumn) * WAR_PIXEL_SIZE, AColor.R, AColor.G, AColor.B, AColor.A);
end;

procedure TWarImageBlitter.DrawLineHorizontal(AX1, AX2, AY: Integer; const AColor: TWarRgba);
var
  LColumn: Integer;
begin
  if (AY < 0) or (AY >= FHeight) then
    Exit;
  for LColumn := Max(Min(AX1, AX2), 0) to Min(Max(AX1, AX2), FWidth - 1) do
    BlendLinePixel((AY * FWidth + LColumn) * WAR_PIXEL_SIZE, AColor);
end;

procedure TWarImageBlitter.DrawLineVertical(AX, AY1, AY2: Integer; const AColor: TWarRgba);
var
  LRow: Integer;
begin
  if (AX < 0) or (AX >= FWidth) then
    Exit;
  for LRow := Max(Min(AY1, AY2), 0) to Min(Max(AY1, AY2), FHeight - 1) do
    BlendLinePixel((LRow * FWidth + AX) * WAR_PIXEL_SIZE, AColor);
end;

procedure TWarImageBlitter.PlotLinePoint(AX, AY: Integer; const AColor: TWarRgba);
begin
  if (AX >= 0) and (AX < FWidth) and (AY >= 0) and (AY < FHeight) then
    BlendLinePixel((AY * FWidth + AX) * WAR_PIXEL_SIZE, AColor);
end;

procedure TWarImageBlitter.DrawLineWalk(AX1, AY1, AX2, AY2: Integer; const AColor: TWarRgba);
var
  LTemp: Integer;
  LDeltaX: Integer;
  LDeltaY: Integer;
  LStepY: Integer;
  LX: Integer;
  LY: Integer;
  LCountX: Integer;
  LCountY: Integer;
begin
  // the line of the software renderer of SDL3: always walked from the end with the smaller x, one pixel at a time and never
  // along a diagonal (dx + dy + 1 pixels); the next step is along x when the line crosses the next column before the
  // next row, (0.5 + countX) / dx < (0.5 + countY) / dy, and along y when it is a tie
  if AX1 > AX2 then
  begin
    LTemp := AX1;
    AX1 := AX2;
    AX2 := LTemp;
    LTemp := AY1;
    AY1 := AY2;
    AY2 := LTemp;
  end;
  LDeltaX := AX2 - AX1;
  LDeltaY := Abs(AY2 - AY1);
  if AY2 > AY1 then
    LStepY := 1
  else
    LStepY := -1;
  LX := AX1;
  LY := AY1;
  LCountX := 0;
  LCountY := 0;
  PlotLinePoint(LX, LY, AColor);
  while (LCountX < LDeltaX) or (LCountY < LDeltaY) do
  begin
    if Int64(1 + 2 * LCountX) * LDeltaY < Int64(1 + 2 * LCountY) * LDeltaX then
    begin
      Inc(LX);
      Inc(LCountX);
    end
    else
    begin
      Inc(LY, LStepY);
      Inc(LCountY);
    end;
    PlotLinePoint(LX, LY, AColor);
  end;
end;

procedure TWarImageBlitter.StrokeLine(AX1, AY1, AX2, AY2: Single; const AColor: TWarRgba);
const
  // the cut to an int of a float beyond this is undefined in C; the line is far outside the canvas anyway
  LIMIT = 1000000;
var
  LX1: Integer;
  LY1: Integer;
  LX2: Integer;
  LY2: Integer;
begin
  if not FDrawing then
    Exit;
  AX1 := Max(-LIMIT, Min(LIMIT, AX1));
  AY1 := Max(-LIMIT, Min(LIMIT, AY1));
  AX2 := Max(-LIMIT, Min(LIMIT, AX2));
  AY2 := Max(-LIMIT, Min(LIMIT, AY2));
  // SDL_RenderLine: a line along a row or a column (the same float for both ends) is cut to ints with floor and drawn as
  // a rectangle of one pixel (the grids of the debug drawing); any other line is cut with (int), toward zero, and walked.
  // Not kept: an oblique line with a coordinate in (-1, 0) (SDL draws it another way), and the pixels that SDL blends
  // more than once when the alpha is less than 255 (the debug drawing is always opaque)
  if (AX1 = AX2) or (AY1 = AY2) then
  begin
    LX1 := Floor(AX1);
    LY1 := Floor(AY1);
    LX2 := Floor(AX2);
    LY2 := Floor(AY2);
    if LY1 = LY2 then
      DrawLineHorizontal(LX1, LX2, LY1, AColor)
    else
      DrawLineVertical(LX1, LY1, LY2, AColor);
    Exit;
  end;
  LX1 := Trunc(AX1);
  LY1 := Trunc(AY1);
  LX2 := Trunc(AX2);
  LY2 := Trunc(AY2);
  DrawLineWalk(LX1, LY1, LX2, LY2, AColor);
end;

procedure TWarImageBlitter.StrokeRect(const ARect: TWarRectF; const AColor: TWarRgba);
const
  // the blends of an outline of one pixel (SDL_RenderRect of a 1 x 1 rectangle, measured with alpha 16)
  SINGLE_PIXEL_BLENDS = 8;
var
  LRight: Single;
  LBottom: Single;
  LX0: Integer;
  LY0: Integer;
  LX1: Integer;
  LY1: Integer;
  LLeft: Integer;
  LTop: Integer;
  LRightColumn: Integer;
  LBottomRow: Integer;
  LX: Integer;
  LY: Integer;
  LTimes: Integer;
begin
  if not FDrawing then
    Exit;
  // SDL_RenderRect draws the five points x, x + w - 1, y, y + h - 1 as a line strip; each end is cut to an int
  LRight := ARect.X + ARect.Width;
  LRight := LRight - 1;
  LBottom := ARect.Y + ARect.Height;
  LBottom := LBottom - 1;
  LX0 := Floor(ARect.X);
  LY0 := Floor(ARect.Y);
  LX1 := Floor(LRight);
  LY1 := Floor(LBottom);
  // the corners swapped (a rectangle with no area, the one that the mouse drags before it moves) give the outline of the
  // box between them, as the line strip goes back from corner to corner
  LLeft := Min(LX0, LX1);
  LTop := Min(LY0, LY1);
  LRightColumn := Max(LX0, LX1);
  LBottomRow := Max(LY0, LY1);
  // how many times SDL blends a pixel (issue #253, measured on the real SDL3 with a translucent color): once with two
  // columns and two rows or more; a single row or column twice and its two ends three times; a single pixel eight
  // times. The pixels are the same in every case, so an opaque outline does not depend on it
  if (LLeft < LRightColumn) and (LTop < LBottomRow) then
  begin
    DrawLineHorizontal(LLeft, LRightColumn, LTop, AColor);
    DrawLineHorizontal(LLeft, LRightColumn, LBottomRow, AColor);
    if LBottomRow - LTop > 1 then
    begin
      DrawLineVertical(LLeft, LTop + 1, LBottomRow - 1, AColor);
      DrawLineVertical(LRightColumn, LTop + 1, LBottomRow - 1, AColor);
    end;
    Exit;
  end;
  if (LLeft = LRightColumn) and (LTop = LBottomRow) then
  begin
    for LTimes := 1 to SINGLE_PIXEL_BLENDS do
      PlotLinePoint(LLeft, LTop, AColor);
    Exit;
  end;
  for LY := LTop to LBottomRow do
    for LX := LLeft to LRightColumn do
    begin
      PlotLinePoint(LX, LY, AColor);
      PlotLinePoint(LX, LY, AColor);
      if ((LX = LLeft) and (LY = LTop)) or ((LX = LRightColumn) and (LY = LBottomRow)) then
        PlotLinePoint(LX, LY, AColor);
    end;
end;

end.
