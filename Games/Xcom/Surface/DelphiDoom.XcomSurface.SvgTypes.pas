{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the types shared by the parts of the     }
{  SVG rasterizer (issue 217): points, matrices, paints, gradients             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgTypes;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The SVG cannot be drawn: the text is not one the rasterizer reads</summary>
  EXcomSvgException = class(Exception);

  /// <summary>A point, both coordinates fixed (16 bits of fraction, TXcomSvgFixed)</summary>
  TXcomSvgPoint = record
    X: Int64;
    Y: Int64;
    /// <summary>The point (AX, AY)</summary>
    class function Make(AX, AY: Int64): TXcomSvgPoint; static; inline;
  end;

  /// <summary>A closed outline of points, in the pixels of the picture</summary>
  TXcomSvgPolygon = TArray<TXcomSvgPoint>;

  /// <summary>Some outlines</summary>
  TXcomSvgPolygons = TArray<TXcomSvgPolygon>;

  /// <summary>
  ///   An affine transform as SVG writes it, matrix(a b c d e f): x' = A x + C y + E, y' = B x + D y + F. A, B, C,
  ///   D have 20 bits of fraction (a sprite drawn from a viewBox of a thousand units keeps a precision under a
  ///   thousandth of a pixel); E and F are coordinates (16 bits)
  /// </summary>
  // stile-ok: S05 the unit of the types the parts of the rasterizer share (records, as the *.Types of the libraries)
  TXcomSvgMatrix = record
    A: Int64;
    B: Int64;
    C: Int64;
    D: Int64;
    E: Int64;
    F: Int64;
    const
      /// <summary>1.0 for A, B, C, D</summary>
      UNIT_RATIO = Int64(1) shl 20;
    /// <summary>Nothing moves</summary>
    class function Identity: TXcomSvgMatrix; static;
    /// <summary>matrix(a b c d e f) from six fixed numbers</summary>
    class function Make(AA, AB, AC, AD, AE, AF: Int64): TXcomSvgMatrix; static;
    /// <summary>translate(x y)</summary>
    class function Translate(AX, AY: Int64): TXcomSvgMatrix; static;
    /// <summary>scale(x y)</summary>
    class function Scale(AX, AY: Int64): TXcomSvgMatrix; static;
    /// <summary>rotate(a) in degrees; the multiples of 90 are exact</summary>
    class function Rotate(ADegrees: Int64): TXcomSvgMatrix; static;
    /// <summary>skewX(a) and skewY(a) in degrees</summary>
    class function Skew(ADegreesX, ADegreesY: Int64): TXcomSvgMatrix; static;
    /// <summary>AOuter after AInner: the inner transform is applied first</summary>
    class function Multiply(const AOuter, AInner: TXcomSvgMatrix): TXcomSvgMatrix; static;
    /// <summary>The point moved by the transform</summary>
    function Apply(const APoint: TXcomSvgPoint): TXcomSvgPoint;
    /// <summary>The transform that undoes this one; false when it flattens everything</summary>
    function TryInvert(out AInverse: TXcomSvgMatrix): Boolean;
    /// <summary>How much a length grows on average: the square root of the area the transform gives a unit square</summary>
    function MeanScale: Int64;
  end;

  /// <summary>Which pixels a closed outline fills: fill-rule</summary>
  TXcomSvgFillRule = (frNonZero, frEvenOdd);

  /// <summary>stroke-linecap</summary>
  TXcomSvgLineCap = (lcButt, lcRound, lcSquare);

  /// <summary>stroke-linejoin</summary>
  TXcomSvgLineJoin = (ljMiter, ljRound, ljBevel);

  /// <summary>What fills a shape or its stroke</summary>
  TXcomSvgPaintKind = (pkNone, pkColor, pkGradient);

  /// <summary>fill or stroke: none, a color ($AARRGGBB) or the id of a gradient</summary>
  TXcomSvgPaint = record
    Kind: TXcomSvgPaintKind;
    Color: Cardinal;
    GradientId: string;
  end;

  /// <summary>The kind of a gradient</summary>
  TXcomSvgGradientKind = (gkLinear, gkRadial);

  /// <summary>spreadMethod: what is outside 0..1</summary>
  TXcomSvgSpread = (spPad, spReflect, spRepeat);

  /// <summary>A stop of a gradient: where (0..ONE) and which color ($AARRGGBB, stop-opacity in the alpha)</summary>
  TXcomSvgStop = record
    Offset: Int64;
    Color: Cardinal;
  end;

  /// <summary>
  ///   linearGradient (X1, Y1, X2, Y2) or radialGradient (CX, CY, R; the focus is not read). In the units of the
  ///   box of the shape (UserSpace false, the default: 0..ONE) or of the user (true)
  /// </summary>
  TXcomSvgGradient = record
    Kind: TXcomSvgGradientKind;
    UserSpace: Boolean;
    X1: Int64;
    Y1: Int64;
    X2: Int64;
    Y2: Int64;
    CX: Int64;
    CY: Int64;
    R: Int64;
    Spread: TXcomSvgSpread;
    Transform: TXcomSvgMatrix;
    Stops: TArray<TXcomSvgStop>;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed;

const
  // from 16 bits of fraction to 20
  RATIO_FACTOR = 16;

class function TXcomSvgPoint.Make(AX, AY: Int64): TXcomSvgPoint;
begin
  Result.X := AX;
  Result.Y := AY;
end;

class function TXcomSvgMatrix.Identity: TXcomSvgMatrix;
begin
  Result.A := UNIT_RATIO;
  Result.B := 0;
  Result.C := 0;
  Result.D := UNIT_RATIO;
  Result.E := 0;
  Result.F := 0;
end;

class function TXcomSvgMatrix.Make(AA, AB, AC, AD, AE, AF: Int64): TXcomSvgMatrix;
begin
  Result.A := AA * RATIO_FACTOR;
  Result.B := AB * RATIO_FACTOR;
  Result.C := AC * RATIO_FACTOR;
  Result.D := AD * RATIO_FACTOR;
  Result.E := AE;
  Result.F := AF;
end;

class function TXcomSvgMatrix.Translate(AX, AY: Int64): TXcomSvgMatrix;
begin
  Result := Identity;
  Result.E := AX;
  Result.F := AY;
end;

class function TXcomSvgMatrix.Scale(AX, AY: Int64): TXcomSvgMatrix;
begin
  Result := Identity;
  Result.A := AX * RATIO_FACTOR;
  Result.D := AY * RATIO_FACTOR;
end;

class function TXcomSvgMatrix.Rotate(ADegrees: Int64): TXcomSvgMatrix;
var
  LSine: Int64;
  LCosine: Int64;
  LQuarter: Int64;
begin
  if ADegrees mod (90 * TXcomSvgFixed.ONE) = 0 then
  begin
    // a quarter turn has no rounding: the sprites are often turned by one
    LQuarter := ((ADegrees div (90 * TXcomSvgFixed.ONE)) mod 4 + 4) mod 4;
    LSine := 0;
    LCosine := 0;
    case LQuarter of
      0:
        LCosine := TXcomSvgFixed.ONE;
      1:
        LSine := TXcomSvgFixed.ONE;
      2:
        LCosine := -TXcomSvgFixed.ONE;
    else
      LSine := -TXcomSvgFixed.ONE;
    end;
  end
  else
  begin
    LSine := TXcomSvgFixed.Sin(TXcomSvgFixed.Radians(ADegrees));
    LCosine := TXcomSvgFixed.Cos(TXcomSvgFixed.Radians(ADegrees));
  end;
  Result := Make(LCosine, LSine, -LSine, LCosine, 0, 0);
end;

class function TXcomSvgMatrix.Skew(ADegreesX, ADegreesY: Int64): TXcomSvgMatrix;
var
  LAngle: Int64;
begin
  Result := Identity;
  if ADegreesX <> 0 then
  begin
    LAngle := TXcomSvgFixed.Radians(ADegreesX);
    Result.C := TXcomSvgFixed.Divide(TXcomSvgFixed.Sin(LAngle), TXcomSvgFixed.Cos(LAngle)) * RATIO_FACTOR;
  end;
  if ADegreesY <> 0 then
  begin
    LAngle := TXcomSvgFixed.Radians(ADegreesY);
    Result.B := TXcomSvgFixed.Divide(TXcomSvgFixed.Sin(LAngle), TXcomSvgFixed.Cos(LAngle)) * RATIO_FACTOR;
  end;
end;

class function TXcomSvgMatrix.Multiply(const AOuter, AInner: TXcomSvgMatrix): TXcomSvgMatrix;
begin
  Result.A := (AOuter.A * AInner.A + AOuter.C * AInner.B) div UNIT_RATIO;
  Result.B := (AOuter.B * AInner.A + AOuter.D * AInner.B) div UNIT_RATIO;
  Result.C := (AOuter.A * AInner.C + AOuter.C * AInner.D) div UNIT_RATIO;
  Result.D := (AOuter.B * AInner.C + AOuter.D * AInner.D) div UNIT_RATIO;
  Result.E := (AOuter.A * AInner.E + AOuter.C * AInner.F) div UNIT_RATIO + AOuter.E;
  Result.F := (AOuter.B * AInner.E + AOuter.D * AInner.F) div UNIT_RATIO + AOuter.F;
end;

function TXcomSvgMatrix.Apply(const APoint: TXcomSvgPoint): TXcomSvgPoint;
begin
  Result.X := (A * APoint.X + C * APoint.Y) div UNIT_RATIO + E;
  Result.Y := (B * APoint.X + D * APoint.Y) div UNIT_RATIO + F;
end;

function TXcomSvgMatrix.TryInvert(out AInverse: TXcomSvgMatrix): Boolean;
var
  LDeterminant: Int64;
begin
  // the determinant with 20 bits of fraction
  LDeterminant := (A * D - B * C) div UNIT_RATIO;
  Result := LDeterminant <> 0;
  if not Result then
    Exit;
  AInverse.A := (D * UNIT_RATIO) div LDeterminant;
  AInverse.B := -(B * UNIT_RATIO) div LDeterminant;
  AInverse.C := -(C * UNIT_RATIO) div LDeterminant;
  AInverse.D := (A * UNIT_RATIO) div LDeterminant;
  AInverse.E := -(AInverse.A * E + AInverse.C * F) div UNIT_RATIO;
  AInverse.F := -(AInverse.B * E + AInverse.D * F) div UNIT_RATIO;
end;

function TXcomSvgMatrix.MeanScale: Int64;
var
  LDeterminant: Int64;
begin
  LDeterminant := Abs((A * D - B * C) div UNIT_RATIO);
  // the root of a number with 20 bits of fraction has 10: back to 16
  Result := TXcomSvgFixed.SqrtInt(LDeterminant) * (TXcomSvgFixed.ONE div 1024);
end;

end.
