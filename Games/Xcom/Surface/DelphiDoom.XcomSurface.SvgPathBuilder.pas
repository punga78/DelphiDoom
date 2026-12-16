{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the outline of an SVG shape made of      }
{  straight pieces in the pixels of the picture (issue 217): lines, Bezier     }
{  curves, elliptical arcs                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgPathBuilder;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.SvgTypes;

type
  /// <summary>
  ///   Collects the pieces of a path in the units of the user and gives them back as straight lines in the pixels
  ///   of the picture (the transform of the shape is applied to every point). The curves are cut in pieces about
  ///   one pixel long on the picture, a number that depends only on the points: the same at every run and on every
  ///   platform. Every subpath is an outline; Closed says which ones Close ended. The box of the shape (the points
  ///   of the outline in the units of the user) is kept for the gradients
  /// </summary>
  TXcomSvgPathBuilder = class
  strict private
    FMatrix: TXcomSvgMatrix;
    FScale: Int64;
    FPolylines: TList<TXcomSvgPolygon>;
    FClosed: TList<Boolean>;
    FCurrent: TList<TXcomSvgPoint>;
    FCurrentPoint: TXcomSvgPoint;
    FStartPoint: TXcomSvgPoint;
    FHasBox: Boolean;
    FMinimum: TXcomSvgPoint;
    FMaximum: TXcomSvgPoint;
    procedure AddPoint(const APoint: TXcomSvgPoint);
    procedure Finish(AClosed: Boolean);
    function DeviceLength(const APoints: array of TXcomSvgPoint): Int64;
    class function RoundDiv(ANumerator, ADenominator: Int64): Int64; static;
  public
    /// <summary>A path drawn with AMatrix (from the units of the user to the pixels of the picture)</summary>
    constructor Create(const AMatrix: TXcomSvgMatrix);
    destructor Destroy; override;
    /// <summary>M: a new subpath starts at APoint</summary>
    procedure MoveTo(const APoint: TXcomSvgPoint);
    /// <summary>L</summary>
    procedure LineTo(const APoint: TXcomSvgPoint);
    /// <summary>C: a cubic Bezier curve</summary>
    procedure CubicTo(const AControl1, AControl2, APoint: TXcomSvgPoint);
    /// <summary>Q: a quadratic Bezier curve</summary>
    procedure QuadTo(const AControl, APoint: TXcomSvgPoint);
    /// <summary>A: an elliptical arc (radii, rotation of the ellipse in degrees, the two flags of SVG, end)</summary>
    procedure ArcTo(ARadiusX, ARadiusY, ARotation: Int64; ALargeArc, ASweep: Boolean; const APoint: TXcomSvgPoint);
    /// <summary>Z: the subpath is closed and the current point goes back to its start</summary>
    procedure Close;
    /// <summary>The outlines in the pixels of the picture (the open subpath too)</summary>
    function Polylines: TXcomSvgPolygons;
    /// <summary>For every outline, whether Close ended it</summary>
    function ClosedFlags: TArray<Boolean>;
    /// <summary>The box of the points in the units of the user; false for an empty path</summary>
    function TryGetBox(out AMinimum, AMaximum: TXcomSvgPoint): Boolean;
    /// <summary>The current point, in the units of the user</summary>
    property CurrentPoint: TXcomSvgPoint read FCurrentPoint;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed;

const
  MIN_CURVE_STEPS = 2;
  MAX_CURVE_STEPS = 128;
  MIN_ARC_STEPS = 4;
  MAX_ARC_STEPS = 256;

constructor TXcomSvgPathBuilder.Create(const AMatrix: TXcomSvgMatrix);
begin
  inherited Create;
  FMatrix := AMatrix;
  FScale := AMatrix.MeanScale;
  FPolylines := TList<TXcomSvgPolygon>.Create;
  FClosed := TList<Boolean>.Create;
  FCurrent := TList<TXcomSvgPoint>.Create;
end;

destructor TXcomSvgPathBuilder.Destroy;
begin
  FCurrent.Free;
  FClosed.Free;
  FPolylines.Free;
  inherited Destroy;
end;

class function TXcomSvgPathBuilder.RoundDiv(ANumerator, ADenominator: Int64): Int64;
begin
  // half away from zero, the denominator positive
  if ANumerator >= 0 then
    Result := (ANumerator + ADenominator div 2) div ADenominator
  else
    Result := -((-ANumerator + ADenominator div 2) div ADenominator);
end;

procedure TXcomSvgPathBuilder.AddPoint(const APoint: TXcomSvgPoint);
begin
  if not FHasBox then
  begin
    FMinimum := APoint;
    FMaximum := APoint;
    FHasBox := True;
  end
  else
  begin
    if APoint.X < FMinimum.X then
      FMinimum.X := APoint.X;
    if APoint.Y < FMinimum.Y then
      FMinimum.Y := APoint.Y;
    if APoint.X > FMaximum.X then
      FMaximum.X := APoint.X;
    if APoint.Y > FMaximum.Y then
      FMaximum.Y := APoint.Y;
  end;
  FCurrent.Add(FMatrix.Apply(APoint));
end;

procedure TXcomSvgPathBuilder.Finish(AClosed: Boolean);
begin
  if FCurrent.Count > 1 then
  begin
    FPolylines.Add(FCurrent.ToArray);
    FClosed.Add(AClosed);
  end;
  FCurrent.Clear;
end;

function TXcomSvgPathBuilder.DeviceLength(const APoints: array of TXcomSvgPoint): Int64;
var
  LIndex: Integer;
  LFrom: TXcomSvgPoint;
  LTo: TXcomSvgPoint;
begin
  Result := 0;
  LFrom := FMatrix.Apply(APoints[0]);
  for LIndex := 1 to High(APoints) do
  begin
    LTo := FMatrix.Apply(APoints[LIndex]);
    Inc(Result, TXcomSvgFixed.Length(LTo.X - LFrom.X, LTo.Y - LFrom.Y));
    LFrom := LTo;
  end;
end;

procedure TXcomSvgPathBuilder.MoveTo(const APoint: TXcomSvgPoint);
begin
  Finish(False);
  FStartPoint := APoint;
  FCurrentPoint := APoint;
  AddPoint(APoint);
end;

procedure TXcomSvgPathBuilder.LineTo(const APoint: TXcomSvgPoint);
begin
  if FCurrent.Count = 0 then
    AddPoint(FCurrentPoint);
  AddPoint(APoint);
  FCurrentPoint := APoint;
end;

procedure TXcomSvgPathBuilder.CubicTo(const AControl1, AControl2, APoint: TXcomSvgPoint);
var
  LSteps: Int64;
  LStep: Int64;
  LRest: Int64;
  LCube: Int64;
  LStart: TXcomSvgPoint;
  LPoint: TXcomSvgPoint;
begin
  if FCurrent.Count = 0 then
    AddPoint(FCurrentPoint);
  LStart := FCurrentPoint;
  LSteps := TXcomSvgFixed.CeilDiv(DeviceLength([LStart, AControl1, AControl2, APoint]), TXcomSvgFixed.ONE);
  if LSteps < MIN_CURVE_STEPS then
    LSteps := MIN_CURVE_STEPS
  else if LSteps > MAX_CURVE_STEPS then
    LSteps := MAX_CURVE_STEPS;
  LCube := LSteps * LSteps * LSteps;
  // the Bernstein form with t = step / steps, in whole numbers: (u^3 P0 + 3 u^2 t P1 + 3 u t^2 P2 + t^3 P3) / n^3
  for LStep := 1 to LSteps - 1 do
  begin
    LRest := LSteps - LStep;
    LPoint.X := RoundDiv(LRest * LRest * LRest * LStart.X + 3 * LRest * LRest * LStep * AControl1.X
      + 3 * LRest * LStep * LStep * AControl2.X + LStep * LStep * LStep * APoint.X, LCube);
    LPoint.Y := RoundDiv(LRest * LRest * LRest * LStart.Y + 3 * LRest * LRest * LStep * AControl1.Y
      + 3 * LRest * LStep * LStep * AControl2.Y + LStep * LStep * LStep * APoint.Y, LCube);
    AddPoint(LPoint);
  end;
  AddPoint(APoint);
  FCurrentPoint := APoint;
end;

procedure TXcomSvgPathBuilder.QuadTo(const AControl, APoint: TXcomSvgPoint);
var
  LSteps: Int64;
  LStep: Int64;
  LRest: Int64;
  LSquare: Int64;
  LStart: TXcomSvgPoint;
  LPoint: TXcomSvgPoint;
begin
  if FCurrent.Count = 0 then
    AddPoint(FCurrentPoint);
  LStart := FCurrentPoint;
  LSteps := TXcomSvgFixed.CeilDiv(DeviceLength([LStart, AControl, APoint]), TXcomSvgFixed.ONE);
  if LSteps < MIN_CURVE_STEPS then
    LSteps := MIN_CURVE_STEPS
  else if LSteps > MAX_CURVE_STEPS then
    LSteps := MAX_CURVE_STEPS;
  LSquare := LSteps * LSteps;
  for LStep := 1 to LSteps - 1 do
  begin
    LRest := LSteps - LStep;
    LPoint.X := RoundDiv(LRest * LRest * LStart.X + 2 * LRest * LStep * AControl.X + LStep * LStep * APoint.X,
      LSquare);
    LPoint.Y := RoundDiv(LRest * LRest * LStart.Y + 2 * LRest * LStep * AControl.Y + LStep * LStep * APoint.Y,
      LSquare);
    AddPoint(LPoint);
  end;
  AddPoint(APoint);
  FCurrentPoint := APoint;
end;

procedure TXcomSvgPathBuilder.ArcTo(ARadiusX, ARadiusY, ARotation: Int64; ALargeArc, ASweep: Boolean;
  const APoint: TXcomSvgPoint);
var
  LSine: Int64;
  LCosine: Int64;
  LHalfX: Int64;
  LHalfY: Int64;
  LPrimeX: Int64;
  LPrimeY: Int64;
  LNormalX: Int64;
  LNormalY: Int64;
  LLambda: Int64;
  LRoot: Int64;
  LSquare: Int64;
  LCoefficient: Int64;
  LCenterPrimeX: Int64;
  LCenterPrimeY: Int64;
  LCenterX: Int64;
  LCenterY: Int64;
  LStartAngle: Int64;
  LEndAngle: Int64;
  LDelta: Int64;
  LSteps: Int64;
  LStep: Int64;
  LAngle: Int64;
  LEllipseX: Int64;
  LEllipseY: Int64;
  LPoint: TXcomSvgPoint;
  LStart: TXcomSvgPoint;
begin
  LStart := FCurrentPoint;
  ARadiusX := Abs(ARadiusX);
  ARadiusY := Abs(ARadiusY);
  // SVG F.6.2: an arc without radius is a line, an arc to the same point is nothing
  if (APoint.X = LStart.X) and (APoint.Y = LStart.Y) then
    Exit;
  if (ARadiusX = 0) or (ARadiusY = 0) then
  begin
    LineTo(APoint);
    Exit;
  end;
  if FCurrent.Count = 0 then
    AddPoint(FCurrentPoint);
  LSine := TXcomSvgFixed.Sin(TXcomSvgFixed.Radians(ARotation));
  LCosine := TXcomSvgFixed.Cos(TXcomSvgFixed.Radians(ARotation));
  // F.6.5: the middle of the chord in the frame of the ellipse, then divided by the radii (the unit circle)
  LHalfX := (LStart.X - APoint.X) div 2;
  LHalfY := (LStart.Y - APoint.Y) div 2;
  LPrimeX := TXcomSvgFixed.Mul(LCosine, LHalfX) + TXcomSvgFixed.Mul(LSine, LHalfY);
  LPrimeY := TXcomSvgFixed.Mul(LCosine, LHalfY) - TXcomSvgFixed.Mul(LSine, LHalfX);
  LNormalX := TXcomSvgFixed.Divide(LPrimeX, ARadiusX);
  LNormalY := TXcomSvgFixed.Divide(LPrimeY, ARadiusY);
  // F.6.6: radii too small to reach are made larger
  LLambda := TXcomSvgFixed.Mul(LNormalX, LNormalX) + TXcomSvgFixed.Mul(LNormalY, LNormalY);
  if LLambda > TXcomSvgFixed.ONE then
  begin
    LRoot := TXcomSvgFixed.Sqrt(LLambda);
    ARadiusX := TXcomSvgFixed.Mul(ARadiusX, LRoot);
    ARadiusY := TXcomSvgFixed.Mul(ARadiusY, LRoot);
    LNormalX := TXcomSvgFixed.Divide(LNormalX, LRoot);
    LNormalY := TXcomSvgFixed.Divide(LNormalY, LRoot);
    LLambda := TXcomSvgFixed.Mul(LNormalX, LNormalX) + TXcomSvgFixed.Mul(LNormalY, LNormalY);
  end;
  LCoefficient := 0;
  if (LLambda > 0) and (LLambda < TXcomSvgFixed.ONE) then
  begin
    LSquare := TXcomSvgFixed.Divide(TXcomSvgFixed.ONE - LLambda, LLambda);
    LCoefficient := TXcomSvgFixed.Sqrt(LSquare);
  end;
  if ALargeArc = ASweep then
    LCoefficient := -LCoefficient;
  // the center on the unit circle is (coefficient * y, -coefficient * x): back to the ellipse and to the user
  LCenterPrimeX := TXcomSvgFixed.Mul(TXcomSvgFixed.Mul(LCoefficient, LNormalY), ARadiusX);
  LCenterPrimeY := -TXcomSvgFixed.Mul(TXcomSvgFixed.Mul(LCoefficient, LNormalX), ARadiusY);
  LCenterX := TXcomSvgFixed.Mul(LCosine, LCenterPrimeX) - TXcomSvgFixed.Mul(LSine, LCenterPrimeY)
    + (LStart.X + APoint.X) div 2;
  LCenterY := TXcomSvgFixed.Mul(LSine, LCenterPrimeX) + TXcomSvgFixed.Mul(LCosine, LCenterPrimeY)
    + (LStart.Y + APoint.Y) div 2;
  LStartAngle := TXcomSvgFixed.ArcTan2(LNormalY + TXcomSvgFixed.Mul(LCoefficient, LNormalX),
    LNormalX - TXcomSvgFixed.Mul(LCoefficient, LNormalY));
  LEndAngle := TXcomSvgFixed.ArcTan2(-LNormalY + TXcomSvgFixed.Mul(LCoefficient, LNormalX),
    -LNormalX - TXcomSvgFixed.Mul(LCoefficient, LNormalY));
  LDelta := LEndAngle - LStartAngle;
  if ASweep and (LDelta < 0) then
    Inc(LDelta, 2 * TXcomSvgFixed.PI)
  else if (not ASweep) and (LDelta > 0) then
    Dec(LDelta, 2 * TXcomSvgFixed.PI);
  // about one pixel of the picture a step
  if ARadiusX > ARadiusY then
    LSteps := TXcomSvgFixed.Mul(TXcomSvgFixed.Mul(Abs(LDelta), ARadiusX), FScale)
  else
    LSteps := TXcomSvgFixed.Mul(TXcomSvgFixed.Mul(Abs(LDelta), ARadiusY), FScale);
  LSteps := TXcomSvgFixed.CeilDiv(LSteps, TXcomSvgFixed.ONE);
  if LSteps < MIN_ARC_STEPS then
    LSteps := MIN_ARC_STEPS
  else if LSteps > MAX_ARC_STEPS then
    LSteps := MAX_ARC_STEPS;
  for LStep := 1 to LSteps - 1 do
  begin
    LAngle := LStartAngle + (LDelta * LStep) div LSteps;
    LEllipseX := TXcomSvgFixed.Mul(ARadiusX, TXcomSvgFixed.Cos(LAngle));
    LEllipseY := TXcomSvgFixed.Mul(ARadiusY, TXcomSvgFixed.Sin(LAngle));
    LPoint.X := LCenterX + TXcomSvgFixed.Mul(LCosine, LEllipseX) - TXcomSvgFixed.Mul(LSine, LEllipseY);
    LPoint.Y := LCenterY + TXcomSvgFixed.Mul(LSine, LEllipseX) + TXcomSvgFixed.Mul(LCosine, LEllipseY);
    AddPoint(LPoint);
  end;
  AddPoint(APoint);
  FCurrentPoint := APoint;
end;

procedure TXcomSvgPathBuilder.Close;
begin
  Finish(True);
  FCurrentPoint := FStartPoint;
end;

function TXcomSvgPathBuilder.Polylines: TXcomSvgPolygons;
var
  LOpen: TXcomSvgPolygon;
begin
  Result := FPolylines.ToArray;
  if FCurrent.Count > 1 then
  begin
    LOpen := FCurrent.ToArray;
    Result := Result + [LOpen];
  end;
end;

function TXcomSvgPathBuilder.ClosedFlags: TArray<Boolean>;
begin
  Result := FClosed.ToArray;
  if FCurrent.Count > 1 then
    Result := Result + [False];
end;

function TXcomSvgPathBuilder.TryGetBox(out AMinimum, AMaximum: TXcomSvgPoint): Boolean;
begin
  Result := FHasBox;
  AMinimum := FMinimum;
  AMaximum := FMaximum;
end;

end.
