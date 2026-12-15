{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the glows of fire, plasma    }
{  and explosions in true color (issue 211)                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.GlowLayer;

interface

uses
  System.SysUtils, System.Math, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.BlendOverlay;

type
  /// <summary>
  ///   The lights of one frame of the battle: every sprite that glows is told while the map is drawn, and at the end
  ///   a round light of the color of its brightest pixels is added over the picture. Only the overlay changes
  /// </summary>
  TXcomGlowLayer = class
  strict private
    type
      TGlow = record
        X: Integer;
        Y: Integer;
        Radius: Integer;
        Color: Cardinal;
      end;
    var
      FGlows: TArray<TGlow>;
      FCount: Integer;
      // the light of every pixel while Paint runs ($00RRGGBB), all zero between two calls
      FLight: TArray<Cardinal>;
    class function Strongest(AFirst, ASecond: Cardinal): Cardinal; static;
    class function AddSaturated(AUnder, ALight: Cardinal): Cardinal; static;
    procedure Spread(AWidth, AHeight: Integer; const AGlow: TGlow);
    procedure Apply(AOverlay: TXcomBlendOverlay; ASurface: TXcomSurface; const AGlow: TGlow);
  public
    const
      /// <summary>The part of the color of a light added at its center, of 256</summary>
      STRENGTH = 112;
      /// <summary>How far apart the channels of a color have to be for it to be a colored one</summary>
      COLORFUL = 64;
    /// <summary>Forgets the lights of the frame before</summary>
    procedure Clear;
    /// <summary>
    ///   A sprite drawn at (AX, AY) glows with the mean color of its brightest pixels, around their mean place, with
    ///   radius ARadius. With AColorfulOnly a white or grey sprite (a plain bullet) does not glow. A light at the
    ///   same place as one already told is not added again
    /// </summary>
    /// <param name="AOverlay">The overlay that has the colors of the screen</param>
    procedure Add(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, ARadius: Integer;
      AColorfulOnly: Boolean = False);
    /// <summary>
    ///   Adds the lights over the picture. Where two lights meet a pixel takes the strongest of each channel, not
    ///   their sum: a row of burning tiles glows as one fire does and does not turn white
    /// </summary>
    procedure Paint(AOverlay: TXcomBlendOverlay; ASurface: TXcomSurface);
    /// <summary>The number of lights of the frame</summary>
    property Count: Integer read FCount;
  end;

implementation

procedure TXcomGlowLayer.Clear;
begin
  FCount := 0;
end;

procedure TXcomGlowLayer.Add(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, ARadius: Integer;
  AColorfulOnly: Boolean);
var
  LIndex: Integer;
  LBrightest: Integer;
  LPixels: TBytes;
  LCount: Integer;
  LSumX: Integer;
  LSumY: Integer;
  LRed: Integer;
  LGreen: Integer;
  LBlue: Integer;
  LGlow: TGlow;

  function Part(APixel: Byte; AShift: Cardinal): Integer;
  begin
    Result := (AOverlay.PaletteColor(APixel) shr AShift) and $FF;
  end;

  function Brightness(APixel: Byte): Integer;
  begin
    Result := (2 * Part(APixel, 16) + 5 * Part(APixel, 8) + Part(APixel, 0)) div 8;
  end;

begin
  if (not Assigned(AOverlay)) or (not Assigned(ASprite)) or (ARadius <= 0) then
    Exit;
  LPixels := ASprite.Pixels;
  LBrightest := 0;
  for LIndex := 0 to ASprite.Width * ASprite.Height - 1 do
    if LPixels[LIndex] <> 0 then
      LBrightest := Max(LBrightest, Brightness(LPixels[LIndex]));
  if LBrightest = 0 then
    Exit;
  LCount := 0;
  LSumX := 0;
  LSumY := 0;
  LRed := 0;
  LGreen := 0;
  LBlue := 0;
  for LIndex := 0 to ASprite.Width * ASprite.Height - 1 do
    if (LPixels[LIndex] <> 0) and (4 * Brightness(LPixels[LIndex]) >= 3 * LBrightest) then
    begin
      Inc(LCount);
      Inc(LSumX, LIndex mod ASprite.Width);
      Inc(LSumY, LIndex div ASprite.Width);
      Inc(LRed, Part(LPixels[LIndex], 16));
      Inc(LGreen, Part(LPixels[LIndex], 8));
      Inc(LBlue, Part(LPixels[LIndex], 0));
    end;
  LRed := LRed div LCount;
  LGreen := LGreen div LCount;
  LBlue := LBlue div LCount;
  if AColorfulOnly and (MaxIntValue([LRed, LGreen, LBlue]) - MinIntValue([LRed, LGreen, LBlue]) < COLORFUL) then
    Exit;
  LGlow.X := AX + LSumX div LCount;
  LGlow.Y := AY + LSumY div LCount;
  LGlow.Radius := ARadius;
  LGlow.Color := $FF000000 or (Cardinal(LRed) shl 16) or (Cardinal(LGreen) shl 8) or Cardinal(LBlue);
  for LIndex := 0 to FCount - 1 do
    if (FGlows[LIndex].X = LGlow.X) and (FGlows[LIndex].Y = LGlow.Y) then
      Exit;
  if FCount = Length(FGlows) then
    SetLength(FGlows, FCount + 16);
  FGlows[FCount] := LGlow;
  Inc(FCount);
end;

class function TXcomGlowLayer.Strongest(AFirst, ASecond: Cardinal): Cardinal;
begin
  Result := Max(AFirst and $FF0000, ASecond and $FF0000) or Max(AFirst and $FF00, ASecond and $FF00)
    or Max(AFirst and $FF, ASecond and $FF);
end;

class function TXcomGlowLayer.AddSaturated(AUnder, ALight: Cardinal): Cardinal;
begin
  Result := $FF000000 or Min((AUnder and $FF0000) + (ALight and $FF0000), Cardinal($FF0000))
    or Min((AUnder and $FF00) + (ALight and $FF00), Cardinal($FF00))
    or Min((AUnder and $FF) + (ALight and $FF), Cardinal($FF));
end;

procedure TXcomGlowLayer.Spread(AWidth, AHeight: Integer; const AGlow: TGlow);
var
  LX: Integer;
  LY: Integer;
  LSquare: Integer;
  LRest: Integer;
  LStrength: Cardinal;
  LLight: Cardinal;
begin
  LSquare := Sqr(AGlow.Radius);
  for LY := Max(AGlow.Y - AGlow.Radius, 0) to Min(AGlow.Y + AGlow.Radius, AHeight - 1) do
    for LX := Max(AGlow.X - AGlow.Radius, 0) to Min(AGlow.X + AGlow.Radius, AWidth - 1) do
    begin
      LRest := LSquare - Sqr(LX - AGlow.X) - Sqr(LY - AGlow.Y);
      if LRest <= 0 then
        Continue;
      // the light falls with the square of what is left of the radius
      LRest := (LRest * 256) div LSquare;
      LStrength := (STRENGTH * LRest * LRest) shr 16;
      LLight := (((AGlow.Color and $FF0000) * LStrength) shr 8) and $FF0000
        or (((AGlow.Color and $FF00) * LStrength) shr 8) and $FF00 or ((AGlow.Color and $FF) * LStrength) shr 8;
      FLight[LY * AWidth + LX] := Strongest(FLight[LY * AWidth + LX], LLight);
    end;
end;

procedure TXcomGlowLayer.Apply(AOverlay: TXcomBlendOverlay; ASurface: TXcomSurface; const AGlow: TGlow);
var
  LX: Integer;
  LY: Integer;
  LIndex: Integer;
begin
  // the square of one light: a pixel shared with another one is zero by then and is not lit twice
  for LY := Max(AGlow.Y - AGlow.Radius, 0) to Min(AGlow.Y + AGlow.Radius, AOverlay.Height - 1) do
    for LX := Max(AGlow.X - AGlow.Radius, 0) to Min(AGlow.X + AGlow.Radius, AOverlay.Width - 1) do
    begin
      LIndex := LY * AOverlay.Width + LX;
      if FLight[LIndex] = 0 then
        Continue;
      AOverlay.SetColor(LX, LY, AddSaturated(AOverlay.ColorAt(ASurface, LX, LY), FLight[LIndex]));
      FLight[LIndex] := 0;
    end;
end;

procedure TXcomGlowLayer.Paint(AOverlay: TXcomBlendOverlay; ASurface: TXcomSurface);
var
  LIndex: Integer;
begin
  if (not Assigned(AOverlay)) or (not Assigned(ASurface)) or (ASurface.Width <> AOverlay.Width)
    or (ASurface.Height <> AOverlay.Height) or (FCount = 0) then
    Exit;
  if Length(FLight) <> AOverlay.Width * AOverlay.Height then
  begin
    FLight := nil;
    SetLength(FLight, AOverlay.Width * AOverlay.Height);
  end;
  for LIndex := 0 to FCount - 1 do
    Spread(AOverlay.Width, AOverlay.Height, FGlows[LIndex]);
  for LIndex := 0 to FCount - 1 do
    Apply(AOverlay, ASurface, FGlows[LIndex]);
end;

end.
