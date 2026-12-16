{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - how much of every pixel SVG outlines     }
{  cover (issue 217): a fixed grid of samples, whole numbers only              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgCoverage;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.SvgTypes;

type
  /// <summary>
  ///   The coverage of closed outlines on a picture: every pixel is looked at in a grid of SAMPLES x SAMPLES points
  ///   (the centers of the cells of the grid) and its coverage is how many of them are inside, 0..FULL. A point is
  ///   inside by the fill rule (nonzero or even-odd). The crossings of the outlines with every row of samples are
  ///   computed with whole numbers: the same coverage on every platform, at every run
  /// </summary>
  TXcomSvgCoverage = class
  public
    const
      /// <summary>Samples on each side of a pixel</summary>
      SAMPLES = 16;
      /// <summary>The coverage of a pixel all inside</summary>
      FULL = SAMPLES * SAMPLES;
  strict private
    type
      TCrossing = record
        X: Int64;
        Winding: Integer;
      end;
    class procedure SortCrossings(var ACrossings: TArray<TCrossing>; ACount: Integer); static;
  public
    /// <summary>
    ///   The coverage of every pixel of an AWidth x AHeight picture (rows from the top), 0..FULL. The outlines are in
    ///   the pixels of the picture (fixed, 16 bits of fraction), each closed from its last point to its first
    /// </summary>
    class function Rasterize(const APolygons: TXcomSvgPolygons; ARule: TXcomSvgFillRule; AWidth,
      AHeight: Integer): TArray<Word>; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed;

const
  // the distance between two samples and from the edge of the pixel to the first, in fixed units
  SAMPLE_STEP = TXcomSvgFixed.ONE div TXcomSvgCoverage.SAMPLES;
  SAMPLE_OFFSET = SAMPLE_STEP div 2;

class procedure TXcomSvgCoverage.SortCrossings(var ACrossings: TArray<TCrossing>; ACount: Integer);
var
  LIndex: Integer;
  LPlace: Integer;
  LValue: TCrossing;
begin
  // by insertion: a row crosses few edges, and equal X keep their order (a stable sort, the same on every run)
  for LIndex := 1 to ACount - 1 do
  begin
    LValue := ACrossings[LIndex];
    LPlace := LIndex - 1;
    while (LPlace >= 0) and (ACrossings[LPlace].X > LValue.X) do
    begin
      ACrossings[LPlace + 1] := ACrossings[LPlace];
      Dec(LPlace);
    end;
    ACrossings[LPlace + 1] := LValue;
  end;
end;

class function TXcomSvgCoverage.Rasterize(const APolygons: TXcomSvgPolygons; ARule: TXcomSvgFillRule; AWidth,
  AHeight: Integer): TArray<Word>;
var
  LEdgesFrom: TArray<TXcomSvgPoint>;
  LEdgesTo: TArray<TXcomSvgPoint>;
  LEdgeCount: Integer;
  LPolygon: TXcomSvgPolygon;
  LIndex: Integer;
  LNext: Integer;
  LCrossings: TArray<TCrossing>;
  LCount: Integer;
  LRow: Integer;
  LSubRow: Integer;
  LSampleY: Int64;
  LEdge: Integer;
  LFrom: TXcomSvgPoint;
  LTo: TXcomSvgPoint;
  LWinding: Integer;
  LInside: Boolean;
  LSpanStart: Int64;
  LFirstSample: Int64;
  LLastSample: Int64;
  LPixel: Int64;
  LCells: TArray<Integer>;
  LSampleCount: Int64;
  LCell: Integer;
begin
  SetLength(Result, AWidth * AHeight);
  if (AWidth <= 0) or (AHeight <= 0) then
    Exit;
  // the edges that are not horizontal, from the top down
  LEdgeCount := 0;
  for LPolygon in APolygons do
  begin
    if Length(LPolygon) < 2 then
      Continue;
    SetLength(LEdgesFrom, LEdgeCount + Length(LPolygon));
    SetLength(LEdgesTo, LEdgeCount + Length(LPolygon));
    for LIndex := 0 to High(LPolygon) do
    begin
      LNext := (LIndex + 1) mod Length(LPolygon);
      if LPolygon[LIndex].Y = LPolygon[LNext].Y then
        Continue;
      LEdgesFrom[LEdgeCount] := LPolygon[LIndex];
      LEdgesTo[LEdgeCount] := LPolygon[LNext];
      Inc(LEdgeCount);
    end;
  end;
  SetLength(LCrossings, LEdgeCount);
  SetLength(LCells, AWidth);
  for LRow := 0 to AHeight - 1 do
  begin
    for LCell := 0 to AWidth - 1 do
      LCells[LCell] := 0;
    for LSubRow := 0 to SAMPLES - 1 do
    begin
      LSampleY := Int64(LRow) * TXcomSvgFixed.ONE + LSubRow * SAMPLE_STEP + SAMPLE_OFFSET;
      LCount := 0;
      for LEdge := 0 to LEdgeCount - 1 do
      begin
        LFrom := LEdgesFrom[LEdge];
        LTo := LEdgesTo[LEdge];
        // an edge holds the rows from its top (included) to its bottom (not included)
        if LFrom.Y < LTo.Y then
        begin
          if (LSampleY < LFrom.Y) or (LSampleY >= LTo.Y) then
            Continue;
          LCrossings[LCount].Winding := 1;
        end
        else
        begin
          if (LSampleY < LTo.Y) or (LSampleY >= LFrom.Y) then
            Continue;
          LCrossings[LCount].Winding := -1;
        end;
        LCrossings[LCount].X := LFrom.X + ((LSampleY - LFrom.Y) * (LTo.X - LFrom.X)) div (LTo.Y - LFrom.Y);
        Inc(LCount);
      end;
      if LCount < 2 then
        Continue;
      SortCrossings(LCrossings, LCount);
      LWinding := 0;
      for LIndex := 0 to LCount - 2 do
      begin
        LWinding := LWinding + LCrossings[LIndex].Winding;
        if ARule = frEvenOdd then
          LInside := Odd(LIndex + 1)
        else
          LInside := LWinding <> 0;
        if not LInside then
          Continue;
        // the samples of the row whose centers are in [this crossing, the next one)
        LSpanStart := LCrossings[LIndex].X;
        LFirstSample := TXcomSvgFixed.CeilDiv(LSpanStart - SAMPLE_OFFSET, SAMPLE_STEP);
        LLastSample := TXcomSvgFixed.CeilDiv(LCrossings[LIndex + 1].X - SAMPLE_OFFSET, SAMPLE_STEP);
        if LFirstSample < 0 then
          LFirstSample := 0;
        if LLastSample > Int64(AWidth) * SAMPLES then
          LLastSample := Int64(AWidth) * SAMPLES;
        while LFirstSample < LLastSample do
        begin
          LPixel := LFirstSample div SAMPLES;
          LSampleCount := (LPixel + 1) * SAMPLES;
          if LSampleCount > LLastSample then
            LSampleCount := LLastSample;
          Inc(LCells[LPixel], LSampleCount - LFirstSample);
          LFirstSample := LSampleCount;
        end;
      end;
    end;
    for LCell := 0 to AWidth - 1 do
      Result[LRow * AWidth + LCell] := Word(LCells[LCell]);
  end;
end;

end.
