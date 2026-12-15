{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the colors of the pixels of an 8 bit     }
{  picture that are a blend and so are no color of its palette (issue 183:     }
{  smoke, fire and shadows of the battle shown in true color) Derived from     }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomSurface.BlendOverlay;

interface

uses
  System.SysUtils, System.Math, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomSurface.Types;

type
  /// <summary>
  ///   Goes with an 8 bit surface that is drawn sprite after sprite (the map of the battle) and keeps, for the
  ///   pixels where a sprite was laid as a veil and not as a solid, the color the pixel really has: the blend of
  ///   what was under it and the sprite. The surface itself is drawn as always (its indexes do not change); who
  ///   shows it in true color takes the colors kept here in place of the ones of the palette.
  ///   The order of the drawing is kept by telling the overlay every sprite: a veil blends with the color under it
  ///   (a blend too, when a veil is laid on a veil), a solid sprite takes away the blend of the pixels it covers
  /// </summary>
  TXcomBlendOverlay = class
  public
    const
      /// <summary>The opacity of a solid sprite</summary>
      OPAQUE = 256;
  strict private
    FWidth: Integer;
    FHeight: Integer;
    FValid: TBytes;
    FColors: TArray<Cardinal>;
    FPalette: array[0..255] of Cardinal;
    FBefore: TBytes;
    FBeforeX: Integer;
    FBeforeY: Integer;
    FBeforeWidth: Integer;
    FBeforeHeight: Integer;
    FCount: Integer;
    FLeft: Integer;
    FTop: Integer;
    FRight: Integer;
    FBottom: Integer;
    procedure Keep(AIndex, AX, AY: Integer; AColor: Cardinal);
    function Outside(AX, AY, AWidth, AHeight: Integer): Boolean;
    class function Mix(AUnder, AOver: Cardinal; AOpacity: Integer): Cardinal; static;
  public
    /// <summary>An overlay for a surface of this size, with no blends</summary>
    constructor Create(AWidth, AHeight: Integer);
    /// <summary>The palette of the surface: the colors its indexes have</summary>
    procedure SetPalette(const AColors: array of TXcomColor);
    /// <summary>Forgets every blend (the surface is drawn again from nothing)</summary>
    procedure Clear;
    /// <summary>
    ///   A solid sprite was drawn on the surface at (AX, AY): the pixels it has (not 0) are colors of the palette
    ///   again. With AHalf only its right half was drawn (blitNShade)
    /// </summary>
    procedure Cover(ASprite: TXcomSurface; AX, AY: Integer; AHalf: Boolean = False); overload;
    /// <summary>The same for a sprite drawn only inside ARange</summary>
    procedure Cover(ASprite: TXcomSurface; AX, AY: Integer; const ARange: TXcomGraphSubset); overload;
    /// <summary>One pixel of the surface was written</summary>
    procedure CoverPixel(AX, AY: Integer);
    /// <summary>Before a sprite is drawn as a veil: the rectangle of the surface it is going to be drawn on</summary>
    procedure BeginVeil(ASurface: TXcomSurface; AX, AY, AWidth, AHeight: Integer);
    /// <summary>
    ///   After the sprite was drawn (solid, as the game does) at (AX, AY), the same as given to BeginVeil: every
    ///   pixel of it inside ARange keeps the blend of what was there and the color the sprite left, AOpacity parts
    ///   of 256 of the latter
    /// </summary>
    procedure EndVeil(ASurface, ASprite: TXcomSurface; AX, AY, AOpacity: Integer; const ARange: TXcomGraphSubset);
    /// <summary>
    ///   A shadow on what is drawn so far: the pixels of the ellipse are made darker, AOpacity parts of 256 of
    ///   black. The surface is not touched
    /// </summary>
    procedure Darken(ASurface: TXcomSurface; ACenterX, ACenterY, ARadiusX, ARadiusY, AOpacity: Integer);
    /// <summary>
    ///   Darken with a soft edge: full up to about six tenths of the ellipse, then fading to nothing at its border.
    ///   Only the pixels inside ARange
    /// </summary>
    procedure DarkenSoft(ASurface: TXcomSurface; ACenterX, ACenterY, ARadiusX, ARadiusY, AOpacity: Integer;
      const ARange: TXcomGraphSubset);
    /// <summary>The color ($FFRRGGBB) of an index of the palette of the screen</summary>
    function PaletteColor(AIndex: Byte): Cardinal;
    /// <summary>The color a pixel of the surface has now: its blend if it is one, else the one of the palette</summary>
    function ColorAt(ASurface: TXcomSurface; AX, AY: Integer): Cardinal;
    /// <summary>The pixel has this color in place of the one of the palette (ignored outside the surface)</summary>
    procedure SetColor(AX, AY: Integer; AColor: Cardinal);
    /// <summary>
    ///   SetColor for ACount pixels of a row from (AX, AY): the pixel AX + n takes AColors[n] where AMask[n] is not 0.
    ///   The same as SetColor pixel by pixel, in one call (the pixels outside the surface are ignored)
    /// </summary>
    procedure SetRowColors(AX, AY, ACount: Integer; AColors: PCardinal; AMask: PByte);
    /// <summary>
    ///   SetColor for every pixel of ARunCount runs, in their order, the colors taken from AColors (the field First
    ///   of a run is the index of its first color). The same as SetColor pixel by pixel, in one call (the pixels
    ///   outside the surface are ignored)
    /// </summary>
    procedure SetColorRuns(ARuns: PXcomColorRun; ARunCount: Integer; AColors: PCardinal);
    /// <summary>
    ///   The 256 colors of the palette ($FFRRGGBB), for who works out many colors at once (ShadedColor): valid
    ///   until the next SetPalette or the end of the overlay
    /// </summary>
    function PaletteColors: PCardinal;
    /// <summary>
    ///   The color of a shade between two of the ramp of a color group: APosition is in parts of 256 of a shade
    ///   level, from the lightest color of the group (0). Over 15 it goes to color 15 of the palette, as the shading
    ///   of the game does
    /// </summary>
    function ShadedColor(AGroup, APosition: Integer): Cardinal;
    /// <summary>The pixels of the rectangle are no longer blends</summary>
    procedure Uncover(ALeft, ATop, AWidth, AHeight: Integer);
    /// <summary>True when at least one pixel is a blend</summary>
    function HasBlends: Boolean;
    /// <summary>1 for the pixels that are a blend, row after row</summary>
    property Valid: TBytes read FValid;
    /// <summary>The colors ($FFRRGGBB) of the pixels that are a blend</summary>
    property Colors: TArray<Cardinal> read FColors;
    /// <summary>The width of the surface</summary>
    property Width: Integer read FWidth;
    /// <summary>The height of the surface</summary>
    property Height: Integer read FHeight;
    /// <summary>The whole surface as a range</summary>
    function Everything: TXcomGraphSubset;
  end;

implementation

const
  SBlendOverlaySize = 'XcomBlendOverlay: the size';

constructor TXcomBlendOverlay.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  if (AWidth <= 0) or (AHeight <= 0) then
    raise EArgumentException.Create(SBlendOverlaySize);
  FWidth := AWidth;
  FHeight := AHeight;
  SetLength(FValid, AWidth * AHeight);
  SetLength(FColors, AWidth * AHeight);
  Clear;
end;

procedure TXcomBlendOverlay.SetPalette(const AColors: array of TXcomColor);
var
  LIndex: Integer;
begin
  for LIndex := 0 to Min(255, High(AColors)) do
    FPalette[LIndex] := $FF000000 or (Cardinal(AColors[LIndex].Red) shl 16) or
      (Cardinal(AColors[LIndex].Green) shl 8) or Cardinal(AColors[LIndex].Blue);
end;

procedure TXcomBlendOverlay.Clear;
begin
  if FCount > 0 then
    FillChar(FValid[0], Length(FValid), 0);
  FCount := 0;
  FLeft := FWidth;
  FTop := FHeight;
  FRight := -1;
  FBottom := -1;
end;

function TXcomBlendOverlay.HasBlends: Boolean;
begin
  Result := FCount > 0;
end;

function TXcomBlendOverlay.Everything: TXcomGraphSubset;
begin
  Result := TXcomGraphSubset.Make(0, FWidth, 0, FHeight);
end;

class function TXcomBlendOverlay.Mix(AUnder, AOver: Cardinal; AOpacity: Integer): Cardinal;
var
  LRest: Cardinal;
  LPart: Cardinal;
begin
  LPart := Cardinal(AOpacity);
  LRest := Cardinal(OPAQUE - AOpacity);
  Result := $FF000000
    or (((((AUnder shr 16) and $FF) * LRest + ((AOver shr 16) and $FF) * LPart) shr 8) shl 16)
    or (((((AUnder shr 8) and $FF) * LRest + ((AOver shr 8) and $FF) * LPart) shr 8) shl 8)
    or (((AUnder and $FF) * LRest + (AOver and $FF) * LPart) shr 8);
end;

procedure TXcomBlendOverlay.Keep(AIndex, AX, AY: Integer; AColor: Cardinal);
begin
  if FValid[AIndex] = 0 then
  begin
    FValid[AIndex] := 1;
    Inc(FCount);
  end;
  FColors[AIndex] := AColor;
  if AX < FLeft then
    FLeft := AX;
  if AX > FRight then
    FRight := AX;
  if AY < FTop then
    FTop := AY;
  if AY > FBottom then
    FBottom := AY;
end;

function TXcomBlendOverlay.Outside(AX, AY, AWidth, AHeight: Integer): Boolean;
begin
  // nothing is a blend there: most of the sprites of a frame are told to the overlay for nothing
  Result := (FCount = 0) or (AX > FRight) or (AY > FBottom) or (AX + AWidth <= FLeft) or (AY + AHeight <= FTop);
end;

procedure TXcomBlendOverlay.Cover(ASprite: TXcomSurface; AX, AY: Integer; AHalf: Boolean);
var
  LRange: TXcomGraphSubset;
begin
  LRange := Everything;
  if AHalf then
    LRange.BegX := AX + ASprite.Width div 2;
  Cover(ASprite, AX, AY, LRange);
end;

procedure TXcomBlendOverlay.Cover(ASprite: TXcomSurface; AX, AY: Integer; const ARange: TXcomGraphSubset);
var
  LX: Integer;
  LY: Integer;
  LWidth: Integer;
  LFirstX: Integer;
  LLastX: Integer;
  LFirstY: Integer;
  LLastY: Integer;
  LPixels: TBytes;
  LSource: PByte;
  LValid: PByte;
begin
  if not Assigned(ASprite) then
    Exit;
  LWidth := ASprite.Width;
  if Outside(AX, AY, LWidth, ASprite.Height) then
    Exit;
  // the pixels of the sprite that are in the range and in the rectangle that holds every blend (inside the surface)
  LFirstX := Max(Max(AX, FLeft), ARange.BegX);
  LLastX := Min(Min(AX + LWidth, FRight + 1), ARange.EndX) - 1;
  LFirstY := Max(Max(AY, FTop), ARange.BegY);
  LLastY := Min(Min(AY + ASprite.Height, FBottom + 1), ARange.EndY) - 1;
  if (LFirstX > LLastX) or (LFirstY > LLastY) then
    Exit;
  LPixels := ASprite.Pixels;
  for LY := LFirstY to LLastY do
  begin
    LSource := @LPixels[(LY - AY) * LWidth + LFirstX - AX];
    LValid := @FValid[LY * FWidth + LFirstX];
    LX := LFirstX;
    while LX <= LLastX do
    begin
      // most of a sprite is transparent, or has no blend under it: four pixels at a time where it is so
      if (LX + 3 <= LLastX) and ((PCardinal(LSource)^ = 0) or (PCardinal(LValid)^ = 0)) then
      begin
        Inc(LSource, 4);
        Inc(LValid, 4);
        Inc(LX, 4);
        Continue;
      end;
      if (LSource^ <> 0) and (LValid^ <> 0) then
      begin
        LValid^ := 0;
        Dec(FCount);
      end;
      Inc(LSource);
      Inc(LValid);
      Inc(LX);
    end;
  end;
end;

procedure TXcomBlendOverlay.CoverPixel(AX, AY: Integer);
var
  LIndex: Integer;
begin
  if (FCount = 0) or (AX < 0) or (AY < 0) or (AX >= FWidth) or (AY >= FHeight) then
    Exit;
  LIndex := AY * FWidth + AX;
  if FValid[LIndex] <> 0 then
  begin
    FValid[LIndex] := 0;
    Dec(FCount);
  end;
end;

procedure TXcomBlendOverlay.BeginVeil(ASurface: TXcomSurface; AX, AY, AWidth, AHeight: Integer);
var
  LRow: Integer;
begin
  // the part of the rectangle that is on the surface
  FBeforeX := AX;
  FBeforeY := AY;
  FBeforeWidth := AWidth;
  FBeforeHeight := AHeight;
  if FBeforeX < 0 then
  begin
    Inc(FBeforeWidth, FBeforeX);
    FBeforeX := 0;
  end;
  if FBeforeY < 0 then
  begin
    Inc(FBeforeHeight, FBeforeY);
    FBeforeY := 0;
  end;
  if FBeforeX + FBeforeWidth > FWidth then
    FBeforeWidth := FWidth - FBeforeX;
  if FBeforeY + FBeforeHeight > FHeight then
    FBeforeHeight := FHeight - FBeforeY;
  if (FBeforeWidth <= 0) or (FBeforeHeight <= 0) or (ASurface.Width <> FWidth) or (ASurface.Height <> FHeight) then
  begin
    FBeforeWidth := 0;
    Exit;
  end;
  if Length(FBefore) < FBeforeWidth * FBeforeHeight then
    SetLength(FBefore, FBeforeWidth * FBeforeHeight);
  for LRow := 0 to FBeforeHeight - 1 do
    Move(ASurface.Pixels[(FBeforeY + LRow) * FWidth + FBeforeX], FBefore[LRow * FBeforeWidth], FBeforeWidth);
end;

procedure TXcomBlendOverlay.EndVeil(ASurface, ASprite: TXcomSurface; AX, AY, AOpacity: Integer;
  const ARange: TXcomGraphSubset);
var
  LX: Integer;
  LY: Integer;
  LTargetX: Integer;
  LTargetY: Integer;
  LIndex: Integer;
  LUnder: Cardinal;
  LSprite: TBytes;
  LSurface: TBytes;
begin
  if (FBeforeWidth <= 0) or (not Assigned(ASprite)) then
    Exit;
  if AOpacity >= OPAQUE then
  begin
    Cover(ASprite, AX, AY, ARange);
    Exit;
  end;
  if AOpacity < 0 then
    AOpacity := 0;
  LSprite := ASprite.Pixels;
  LSurface := ASurface.Pixels;
  for LY := 0 to ASprite.Height - 1 do
  begin
    LTargetY := AY + LY;
    if (LTargetY < FBeforeY) or (LTargetY >= FBeforeY + FBeforeHeight) or (LTargetY < ARange.BegY)
      or (LTargetY >= ARange.EndY) then
      Continue;
    for LX := 0 to ASprite.Width - 1 do
    begin
      LTargetX := AX + LX;
      if (LTargetX < FBeforeX) or (LTargetX >= FBeforeX + FBeforeWidth) or (LTargetX < ARange.BegX)
        or (LTargetX >= ARange.EndX) or (LSprite[LY * ASprite.Width + LX] = 0) then
        Continue;
      LIndex := LTargetY * FWidth + LTargetX;
      // what was under the veil: a blend when a veil was already there, else the color of the palette
      if FValid[LIndex] <> 0 then
        LUnder := FColors[LIndex]
      else
        LUnder := FPalette[FBefore[(LTargetY - FBeforeY) * FBeforeWidth + LTargetX - FBeforeX]];
      Keep(LIndex, LTargetX, LTargetY, Mix(LUnder, FPalette[LSurface[LIndex]], AOpacity));
    end;
  end;
  FBeforeWidth := 0;
end;

procedure TXcomBlendOverlay.Darken(ASurface: TXcomSurface; ACenterX, ACenterY, ARadiusX, ARadiusY,
  AOpacity: Integer);
var
  LX: Integer;
  LY: Integer;
  LIndex: Integer;
  LUnder: Cardinal;
  LSurface: TBytes;
begin
  if (ARadiusX <= 0) or (ARadiusY <= 0) or (ASurface.Width <> FWidth) or (ASurface.Height <> FHeight) then
    Exit;
  LSurface := ASurface.Pixels;
  for LY := ACenterY - ARadiusY to ACenterY + ARadiusY do
  begin
    if (LY < 0) or (LY >= FHeight) then
      Continue;
    for LX := ACenterX - ARadiusX to ACenterX + ARadiusX do
    begin
      if (LX < 0) or (LX >= FWidth) then
        Continue;
      // inside the ellipse, in whole numbers
      if Sqr(LX - ACenterX) * Sqr(ARadiusY) + Sqr(LY - ACenterY) * Sqr(ARadiusX) > Sqr(ARadiusX) * Sqr(ARadiusY) then
        Continue;
      LIndex := LY * FWidth + LX;
      if FValid[LIndex] <> 0 then
        LUnder := FColors[LIndex]
      else
        LUnder := FPalette[LSurface[LIndex]];
      Keep(LIndex, LX, LY, Mix(LUnder, $FF000000, AOpacity));
    end;
  end;
end;

procedure TXcomBlendOverlay.DarkenSoft(ASurface: TXcomSurface; ACenterX, ACenterY, ARadiusX, ARadiusY,
  AOpacity: Integer; const ARange: TXcomGraphSubset);
const
  // the part of the ellipse that has the whole opacity, as a squared distance in parts of 256
  CORE = 96;
var
  LX: Integer;
  LY: Integer;
  LDistance: Integer;
  LOpacity: Integer;
begin
  if (ARadiusX <= 0) or (ARadiusY <= 0) or (ASurface.Width <> FWidth) or (ASurface.Height <> FHeight) then
    Exit;
  for LY := Max(Max(ACenterY - ARadiusY, ARange.BegY), 0) to Min(Min(ACenterY + ARadiusY, ARange.EndY - 1),
    FHeight - 1) do
    for LX := Max(Max(ACenterX - ARadiusX, ARange.BegX), 0) to Min(Min(ACenterX + ARadiusX, ARange.EndX - 1),
      FWidth - 1) do
    begin
      LDistance := (OPAQUE * (Sqr(LX - ACenterX) * Sqr(ARadiusY) + Sqr(LY - ACenterY) * Sqr(ARadiusX))) div
        (Sqr(ARadiusX) * Sqr(ARadiusY));
      if LDistance >= OPAQUE then
        Continue;
      LOpacity := AOpacity;
      if LDistance > CORE then
        LOpacity := AOpacity * (OPAQUE - LDistance) div (OPAQUE - CORE);
      Keep(LY * FWidth + LX, LX, LY, Mix(ColorAt(ASurface, LX, LY), $FF000000, LOpacity));
    end;
end;

function TXcomBlendOverlay.PaletteColor(AIndex: Byte): Cardinal;
begin
  Result := FPalette[AIndex];
end;

function TXcomBlendOverlay.ColorAt(ASurface: TXcomSurface; AX, AY: Integer): Cardinal;
var
  LIndex: Integer;
begin
  if (AX < 0) or (AY < 0) or (AX >= FWidth) or (AY >= FHeight) then
    Exit($FF000000);
  LIndex := AY * FWidth + AX;
  if FValid[LIndex] <> 0 then
    Result := FColors[LIndex]
  else
    Result := FPalette[ASurface.Pixels[LIndex]];
end;

procedure TXcomBlendOverlay.SetColor(AX, AY: Integer; AColor: Cardinal);
begin
  if (AX < 0) or (AY < 0) or (AX >= FWidth) or (AY >= FHeight) then
    Exit;
  Keep(AY * FWidth + AX, AX, AY, AColor);
end;

procedure TXcomBlendOverlay.SetRowColors(AX, AY, ACount: Integer; AColors: PCardinal; AMask: PByte);
var
  LX: Integer;
  LFirst: Integer;
  LLast: Integer;
  LValid: PByte;
  LTarget: PCardinal;
begin
  if (AY < 0) or (AY >= FHeight) then
    Exit;
  // the part of the row on the surface
  if AX < 0 then
  begin
    Inc(AColors, -AX);
    Inc(AMask, -AX);
    Inc(ACount, AX);
    AX := 0;
  end;
  if AX + ACount > FWidth then
    ACount := FWidth - AX;
  if ACount <= 0 then
    Exit;
  LValid := @FValid[AY * FWidth + AX];
  LTarget := @FColors[AY * FWidth + AX];
  LFirst := -1;
  LLast := -1;
  for LX := 0 to ACount - 1 do
  begin
    if AMask^ <> 0 then
    begin
      if LValid^ = 0 then
      begin
        LValid^ := 1;
        Inc(FCount);
      end;
      LTarget^ := AColors^;
      if LFirst < 0 then
        LFirst := LX;
      LLast := LX;
    end;
    Inc(AMask);
    Inc(AColors);
    Inc(LValid);
    Inc(LTarget);
  end;
  if LFirst < 0 then
    Exit;
  // the rectangle of the blends grows as Keep makes it grow pixel by pixel
  if AX + LFirst < FLeft then
    FLeft := AX + LFirst;
  if AX + LLast > FRight then
    FRight := AX + LLast;
  if AY < FTop then
    FTop := AY;
  if AY > FBottom then
    FBottom := AY;
end;

procedure TXcomBlendOverlay.SetColorRuns(ARuns: PXcomColorRun; ARunCount: Integer; AColors: PCardinal);
var
  LRun: Integer;
  LX: Integer;
  LFirstX: Integer;
  LLastX: Integer;
  LIndex: Integer;
  LValid: PByte;
  LTarget: PCardinal;
  LSource: PCardinal;
begin
  for LRun := 0 to ARunCount - 1 do
  begin
    // the part of the run on the surface
    LFirstX := Max(ARuns.X, 0);
    LLastX := Min(ARuns.X + ARuns.Count, FWidth) - 1;
    if (ARuns.Y >= 0) and (ARuns.Y < FHeight) and (LFirstX <= LLastX) then
    begin
      LIndex := ARuns.Y * FWidth + LFirstX;
      LValid := @FValid[LIndex];
      LTarget := @FColors[LIndex];
      LSource := AColors;
      Inc(LSource, ARuns.First + LFirstX - ARuns.X);
      for LX := LFirstX to LLastX do
      begin
        if LValid^ = 0 then
        begin
          LValid^ := 1;
          Inc(FCount);
        end;
        LTarget^ := LSource^;
        Inc(LValid);
        Inc(LTarget);
        Inc(LSource);
      end;
      // the rectangle of the blends grows as Keep makes it grow pixel by pixel
      if LFirstX < FLeft then
        FLeft := LFirstX;
      if LLastX > FRight then
        FRight := LLastX;
      if ARuns.Y < FTop then
        FTop := ARuns.Y;
      if ARuns.Y > FBottom then
        FBottom := ARuns.Y;
    end;
    Inc(ARuns);
  end;
end;

function TXcomBlendOverlay.PaletteColors: PCardinal;
begin
  Result := @FPalette[0];
end;

function TXcomBlendOverlay.ShadedColor(AGroup, APosition: Integer): Cardinal;
const
  LAST = 15;
var
  LShade: Integer;
  LFraction: Integer;
  LFirst: Cardinal;
  LSecond: Cardinal;
begin
  if APosition < 0 then
    APosition := 0;
  LShade := APosition shr 8;
  LFraction := APosition and $FF;
  if LShade > LAST then
    Exit(FPalette[LAST]);
  LFirst := FPalette[(AGroup and $F0) + LShade];
  if LFraction = 0 then
    Exit(LFirst);
  if LShade = LAST then
    LSecond := FPalette[LAST]
  else
    LSecond := FPalette[(AGroup and $F0) + LShade + 1];
  Result := Mix(LFirst, LSecond, LFraction);
end;

procedure TXcomBlendOverlay.Uncover(ALeft, ATop, AWidth, AHeight: Integer);
var
  LX: Integer;
  LY: Integer;
begin
  for LY := Max(ATop, 0) to Min(ATop + AHeight, FHeight) - 1 do
    for LX := Max(ALeft, 0) to Min(ALeft + AWidth, FWidth) - 1 do
      CoverPixel(LX, LY);
end;

end.
