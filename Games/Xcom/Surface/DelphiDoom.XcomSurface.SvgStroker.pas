{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the stroke of an SVG outline as filled   }
{  pieces (issue 217): segments, joins and caps                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgStroker;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.SvgTypes;

type
  /// <summary>
  ///   Turns the lines of a path (in the pixels of the picture) into pieces to fill: a quadrilateral for every
  ///   segment, a piece for every join (miter within the limit, else bevel; round) and for the caps (round, square;
  ///   butt has none). Every piece turns the same way, so that filling them all with the nonzero rule fills their
  ///   union. No dashes
  /// </summary>
  TXcomSvgStroker = class
  strict private
    FPieces: TList<TXcomSvgPolygon>;
    FHalfWidth: Int64;
    FCap: TXcomSvgLineCap;
    FJoin: TXcomSvgLineJoin;
    FMiterLimit: Int64;
    procedure Add(const APoints: array of TXcomSvgPoint);
    procedure AddDisk(const ACenter: TXcomSvgPoint);
    procedure AddJoin(const AVertex, ANormal1, ANormal2: TXcomSvgPoint);
    function Normal(const AFrom, ATo: TXcomSvgPoint): TXcomSvgPoint;
    procedure StrokeLine(const APoints: TXcomSvgPolygon; AClosed: Boolean);
    class function Cleaned(const APoints: TXcomSvgPolygon; AClosed: Boolean): TXcomSvgPolygon; static;
    constructor Create(AHalfWidth: Int64; ACap: TXcomSvgLineCap; AJoin: TXcomSvgLineJoin; AMiterLimit: Int64);
  public
    destructor Destroy; override;
    /// <summary>The pieces of the stroke of APolylines</summary>
    /// <param name="AClosed">For every line: closed by Z (joined at its start) or open (caps at the ends)</param>
    /// <param name="AHalfWidth">Half the width of the stroke, in pixels of the picture (fixed)</param>
    /// <param name="AMiterLimit">stroke-miterlimit (fixed, 4 by default)</param>
    class function Stroke(const APolylines: TXcomSvgPolygons; const AClosed: TArray<Boolean>; AHalfWidth: Int64;
      ACap: TXcomSvgLineCap; AJoin: TXcomSvgLineJoin; AMiterLimit: Int64): TXcomSvgPolygons; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed;

const
  MIN_DISK_SIDES = 8;
  MAX_DISK_SIDES = 64;

constructor TXcomSvgStroker.Create(AHalfWidth: Int64; ACap: TXcomSvgLineCap; AJoin: TXcomSvgLineJoin;
  AMiterLimit: Int64);
begin
  inherited Create;
  FPieces := TList<TXcomSvgPolygon>.Create;
  FHalfWidth := AHalfWidth;
  FCap := ACap;
  FJoin := AJoin;
  FMiterLimit := AMiterLimit;
end;

destructor TXcomSvgStroker.Destroy;
begin
  FPieces.Free;
  inherited Destroy;
end;

class function TXcomSvgStroker.Stroke(const APolylines: TXcomSvgPolygons; const AClosed: TArray<Boolean>;
  AHalfWidth: Int64; ACap: TXcomSvgLineCap; AJoin: TXcomSvgLineJoin; AMiterLimit: Int64): TXcomSvgPolygons;
var
  LStroker: TXcomSvgStroker;
  LIndex: Integer;
begin
  Result := nil;
  if AHalfWidth <= 0 then
    Exit;
  LStroker := TXcomSvgStroker.Create(AHalfWidth, ACap, AJoin, AMiterLimit);
  try
    for LIndex := 0 to High(APolylines) do
      LStroker.StrokeLine(APolylines[LIndex], (LIndex <= High(AClosed)) and AClosed[LIndex]);
    Result := LStroker.FPieces.ToArray;
  finally
    LStroker.Free;
  end;
end;

procedure TXcomSvgStroker.Add(const APoints: array of TXcomSvgPoint);
var
  LPiece: TXcomSvgPolygon;
  LIndex: Integer;
  LArea: Int64;
  LNext: Integer;
begin
  // twice the signed area: a piece that turns the other way is reversed
  LArea := 0;
  for LIndex := 0 to High(APoints) do
  begin
    LNext := (LIndex + 1) mod Length(APoints);
    LArea := LArea + (APoints[LIndex].X div 16) * (APoints[LNext].Y div 16)
      - (APoints[LNext].X div 16) * (APoints[LIndex].Y div 16);
  end;
  if LArea = 0 then
    Exit;
  SetLength(LPiece, Length(APoints));
  for LIndex := 0 to High(APoints) do
    if LArea > 0 then
      LPiece[LIndex] := APoints[LIndex]
    else
      LPiece[LIndex] := APoints[High(APoints) - LIndex];
  FPieces.Add(LPiece);
end;

procedure TXcomSvgStroker.AddDisk(const ACenter: TXcomSvgPoint);
var
  LSides: Int64;
  LIndex: Integer;
  LAngle: Int64;
  LPoints: TXcomSvgPolygon;
begin
  // about one pixel of the picture a side
  LSides := TXcomSvgFixed.CeilDiv(2 * TXcomSvgFixed.Mul(TXcomSvgFixed.PI, FHalfWidth), TXcomSvgFixed.ONE);
  if LSides < MIN_DISK_SIDES then
    LSides := MIN_DISK_SIDES
  else if LSides > MAX_DISK_SIDES then
    LSides := MAX_DISK_SIDES;
  SetLength(LPoints, LSides);
  for LIndex := 0 to LSides - 1 do
  begin
    LAngle := (2 * TXcomSvgFixed.PI * LIndex) div LSides;
    LPoints[LIndex].X := ACenter.X + TXcomSvgFixed.Mul(FHalfWidth, TXcomSvgFixed.Cos(LAngle));
    LPoints[LIndex].Y := ACenter.Y + TXcomSvgFixed.Mul(FHalfWidth, TXcomSvgFixed.Sin(LAngle));
  end;
  Add(LPoints);
end;

function TXcomSvgStroker.Normal(const AFrom, ATo: TXcomSvgPoint): TXcomSvgPoint;
var
  LLength: Int64;
begin
  LLength := TXcomSvgFixed.Length(ATo.X - AFrom.X, ATo.Y - AFrom.Y);
  if LLength = 0 then
    Exit(TXcomSvgPoint.Make(0, 0));
  // to the left of the direction, half the width long
  Result.X := -((ATo.Y - AFrom.Y) * FHalfWidth) div LLength;
  Result.Y := ((ATo.X - AFrom.X) * FHalfWidth) div LLength;
end;

procedure TXcomSvgStroker.AddJoin(const AVertex, ANormal1, ANormal2: TXcomSvgPoint);
var
  LSum: TXcomSvgPoint;
  LSumLength: Int64;
  LTip: TXcomSvgPoint;
  LSign: Integer;
  LFactor: Int64;
begin
  if FJoin = ljRound then
  begin
    AddDisk(AVertex);
    Exit;
  end;
  LSum := TXcomSvgPoint.Make(ANormal1.X + ANormal2.X, ANormal1.Y + ANormal2.Y);
  LSumLength := TXcomSvgFixed.Length(LSum.X, LSum.Y);
  // the miter is 2 h / |n1 + n2| times the half width long: within the limit it is a point, else a bevel
  if (FJoin = ljMiter) and (LSumLength > 0) and (2 * FHalfWidth <= TXcomSvgFixed.Mul(FMiterLimit, LSumLength)) then
  begin
    LFactor := TXcomSvgFixed.Divide(2 * TXcomSvgFixed.Mul(FHalfWidth, FHalfWidth),
      TXcomSvgFixed.Mul(LSumLength, LSumLength));
    LTip := TXcomSvgPoint.Make(TXcomSvgFixed.Mul(LSum.X, LFactor), TXcomSvgFixed.Mul(LSum.Y, LFactor));
    for LSign := -1 to 1 do
      if LSign <> 0 then
        Add([AVertex, TXcomSvgPoint.Make(AVertex.X + LSign * ANormal1.X, AVertex.Y + LSign * ANormal1.Y),
          TXcomSvgPoint.Make(AVertex.X + LSign * LTip.X, AVertex.Y + LSign * LTip.Y),
          TXcomSvgPoint.Make(AVertex.X + LSign * ANormal2.X, AVertex.Y + LSign * ANormal2.Y)]);
    Exit;
  end;
  // bevel: on both sides, the inner one is under the segments
  for LSign := -1 to 1 do
    if LSign <> 0 then
      Add([AVertex, TXcomSvgPoint.Make(AVertex.X + LSign * ANormal1.X, AVertex.Y + LSign * ANormal1.Y),
        TXcomSvgPoint.Make(AVertex.X + LSign * ANormal2.X, AVertex.Y + LSign * ANormal2.Y)]);
end;

class function TXcomSvgStroker.Cleaned(const APoints: TXcomSvgPolygon; AClosed: Boolean): TXcomSvgPolygon;
var
  LIndex: Integer;
  LCount: Integer;
begin
  // the points equal to the one before do not make a segment
  SetLength(Result, Length(APoints));
  LCount := 0;
  for LIndex := 0 to High(APoints) do
    if (LCount = 0) or (APoints[LIndex].X <> Result[LCount - 1].X) or (APoints[LIndex].Y <> Result[LCount - 1].Y) then
    begin
      Result[LCount] := APoints[LIndex];
      Inc(LCount);
    end;
  if AClosed and (LCount > 1) and (Result[LCount - 1].X = Result[0].X) and (Result[LCount - 1].Y = Result[0].Y) then
    Dec(LCount);
  SetLength(Result, LCount);
end;

procedure TXcomSvgStroker.StrokeLine(const APoints: TXcomSvgPolygon; AClosed: Boolean);
var
  LPoints: TXcomSvgPolygon;
  LCount: Integer;
  LSegments: Integer;
  LIndex: Integer;
  LFrom: TXcomSvgPoint;
  LTo: TXcomSvgPoint;
  LNormal: TXcomSvgPoint;
  LPrevious: TXcomSvgPoint;
  LFirst: TXcomSvgPoint;
  LLength: Int64;
  LExtendX: Int64;
  LExtendY: Int64;
begin
  LPoints := Cleaned(APoints, AClosed);
  LCount := Length(LPoints);
  if LCount = 0 then
    Exit;
  if LCount = 1 then
  begin
    // a line without length shows only its caps
    if FCap = lcRound then
      AddDisk(LPoints[0])
    else if FCap = lcSquare then
      Add([TXcomSvgPoint.Make(LPoints[0].X - FHalfWidth, LPoints[0].Y - FHalfWidth),
        TXcomSvgPoint.Make(LPoints[0].X + FHalfWidth, LPoints[0].Y - FHalfWidth),
        TXcomSvgPoint.Make(LPoints[0].X + FHalfWidth, LPoints[0].Y + FHalfWidth),
        TXcomSvgPoint.Make(LPoints[0].X - FHalfWidth, LPoints[0].Y + FHalfWidth)]);
    Exit;
  end;
  if AClosed then
    LSegments := LCount
  else
    LSegments := LCount - 1;
  for LIndex := 0 to LSegments - 1 do
  begin
    LFrom := LPoints[LIndex];
    LTo := LPoints[(LIndex + 1) mod LCount];
    LNormal := Normal(LFrom, LTo);
    if (not AClosed) and (FCap = lcSquare) and ((LIndex = 0) or (LIndex = LSegments - 1)) then
    begin
      // the square cap: the segment goes half the width further
      LLength := TXcomSvgFixed.Length(LTo.X - LFrom.X, LTo.Y - LFrom.Y);
      LExtendX := ((LTo.X - LFrom.X) * FHalfWidth) div LLength;
      LExtendY := ((LTo.Y - LFrom.Y) * FHalfWidth) div LLength;
      if LIndex = 0 then
        LFrom := TXcomSvgPoint.Make(LFrom.X - LExtendX, LFrom.Y - LExtendY);
      if LIndex = LSegments - 1 then
        LTo := TXcomSvgPoint.Make(LTo.X + LExtendX, LTo.Y + LExtendY);
    end;
    Add([TXcomSvgPoint.Make(LFrom.X + LNormal.X, LFrom.Y + LNormal.Y),
      TXcomSvgPoint.Make(LTo.X + LNormal.X, LTo.Y + LNormal.Y),
      TXcomSvgPoint.Make(LTo.X - LNormal.X, LTo.Y - LNormal.Y),
      TXcomSvgPoint.Make(LFrom.X - LNormal.X, LFrom.Y - LNormal.Y)]);
    if LIndex = 0 then
      LFirst := LNormal
    else
      AddJoin(LPoints[LIndex], LPrevious, LNormal);
    LPrevious := LNormal;
  end;
  if AClosed then
    AddJoin(LPoints[0], LPrevious, LFirst)
  else if FCap = lcRound then
  begin
    AddDisk(LPoints[0]);
    AddDisk(LPoints[LCount - 1]);
  end;
end;

end.
