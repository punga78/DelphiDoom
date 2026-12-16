{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the color of an SVG gradient at a pixel  }
{  of the picture (issue 217): linear and radial, pad, reflect, repeat         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgGradientPaint;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.SvgTypes;

type
  /// <summary>
  ///   A gradient laid on the picture: the color ($AARRGGBB, not premultiplied) of the center of a pixel. The pixel
  ///   is taken back to the space of the gradient (the inverse of the transform from it to the picture) and its place
  ///   along the gradient, 0..ONE, picks the color between two stops. The focus of a radial gradient is its center
  /// </summary>
  TXcomSvgGradientPaint = class
  strict private
    FGradient: TXcomSvgGradient;
    FInverse: TXcomSvgMatrix;
    FValid: Boolean;
    function PlaceOf(const APoint: TXcomSvgPoint): Int64;
    function Spread(APlace: Int64): Int64;
    function ColorOf(APlace: Int64): Cardinal;
  public
    /// <summary>
    ///   The gradient AGradient drawn with AToPicture: from the space of the gradient (its units and its
    ///   gradientTransform included) to the pixels of the picture
    /// </summary>
    constructor Create(const AGradient: TXcomSvgGradient; const AToPicture: TXcomSvgMatrix);
    /// <summary>The color at the center of the pixel (AX, AY); 0 (transparent) for a gradient without stops</summary>
    function ColorAt(AX, AY: Integer): Cardinal;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed;

const
  // the dot products are halved until they fit in a multiplication by ONE
  PRODUCT_LIMIT = Int64(1) shl 45;

constructor TXcomSvgGradientPaint.Create(const AGradient: TXcomSvgGradient; const AToPicture: TXcomSvgMatrix);
begin
  inherited Create;
  FGradient := AGradient;
  FValid := AToPicture.TryInvert(FInverse);
end;

function TXcomSvgGradientPaint.PlaceOf(const APoint: TXcomSvgPoint): Int64;
var
  LDot: Int64;
  LSquare: Int64;
  LDeltaX: Int64;
  LDeltaY: Int64;
begin
  if FGradient.Kind = gkRadial then
  begin
    if FGradient.R <= 0 then
      Exit(TXcomSvgFixed.ONE);
    Result := TXcomSvgFixed.Divide(TXcomSvgFixed.Length(APoint.X - FGradient.CX, APoint.Y - FGradient.CY),
      FGradient.R);
    Exit;
  end;
  // linear: the projection on the vector of the gradient, (p - p1) . d / d . d
  LDeltaX := FGradient.X2 - FGradient.X1;
  LDeltaY := FGradient.Y2 - FGradient.Y1;
  LDot := (APoint.X - FGradient.X1) * LDeltaX + (APoint.Y - FGradient.Y1) * LDeltaY;
  LSquare := LDeltaX * LDeltaX + LDeltaY * LDeltaY;
  if LSquare = 0 then
    Exit(TXcomSvgFixed.ONE);
  while (Abs(LDot) > PRODUCT_LIMIT) or (LSquare > PRODUCT_LIMIT) do
  begin
    LDot := LDot div 2;
    LSquare := LSquare div 2;
  end;
  if LSquare = 0 then
    Exit(TXcomSvgFixed.ONE);
  Result := (LDot * TXcomSvgFixed.ONE) div LSquare;
end;

function TXcomSvgGradientPaint.Spread(APlace: Int64): Int64;
begin
  case FGradient.Spread of
    spRepeat:
      begin
        Result := APlace mod TXcomSvgFixed.ONE;
        if Result < 0 then
          Inc(Result, TXcomSvgFixed.ONE);
      end;
    spReflect:
      begin
        Result := APlace mod (2 * TXcomSvgFixed.ONE);
        if Result < 0 then
          Inc(Result, 2 * TXcomSvgFixed.ONE);
        if Result > TXcomSvgFixed.ONE then
          Result := 2 * TXcomSvgFixed.ONE - Result;
      end;
  else
    if APlace < 0 then
      Result := 0
    else if APlace > TXcomSvgFixed.ONE then
      Result := TXcomSvgFixed.ONE
    else
      Result := APlace;
  end;
end;

function TXcomSvgGradientPaint.ColorOf(APlace: Int64): Cardinal;
var
  LStops: TArray<TXcomSvgStop>;
  LIndex: Integer;
  LSpan: Int64;
  LFrom: Cardinal;
  LTo: Cardinal;
  LWeight: Int64;
  LShift: Integer;
  LChannel: Int64;
begin
  LStops := FGradient.Stops;
  if Length(LStops) = 0 then
    Exit(0);
  if APlace <= LStops[0].Offset then
    Exit(LStops[0].Color);
  if APlace >= LStops[High(LStops)].Offset then
    Exit(LStops[High(LStops)].Color);
  LIndex := 0;
  while (LIndex < High(LStops)) and (LStops[LIndex + 1].Offset <= APlace) do
    Inc(LIndex);
  LSpan := LStops[LIndex + 1].Offset - LStops[LIndex].Offset;
  if LSpan <= 0 then
    Exit(LStops[LIndex + 1].Color);
  LFrom := LStops[LIndex].Color;
  LTo := LStops[LIndex + 1].Color;
  LWeight := APlace - LStops[LIndex].Offset;
  // every channel, alpha too, between the two colors, rounded to the nearest
  Result := 0;
  for LShift := 0 to 3 do
  begin
    LChannel := (Int64((LFrom shr (LShift * 8)) and $FF) * (LSpan - LWeight)
      + Int64((LTo shr (LShift * 8)) and $FF) * LWeight + LSpan div 2) div LSpan;
    Result := Result or (Cardinal(LChannel) shl (LShift * 8));
  end;
end;

function TXcomSvgGradientPaint.ColorAt(AX, AY: Integer): Cardinal;
var
  LCenter: TXcomSvgPoint;
begin
  if not FValid then
    Exit(0);
  LCenter := TXcomSvgPoint.Make(Int64(AX) * TXcomSvgFixed.ONE + TXcomSvgFixed.ONE div 2,
    Int64(AY) * TXcomSvgFixed.ONE + TXcomSvgFixed.ONE div 2);
  Result := ColorOf(Spread(PlaceOf(FInverse.Apply(LCenter))));
end;

end.
