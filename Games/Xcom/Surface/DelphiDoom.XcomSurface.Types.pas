{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - rectangles, subsets and the exception    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.Types;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Base of the errors of the xcom surface library</summary>
  EXcomSurfaceException = class(Exception);

  /// <summary>
  ///   SDL_Rect of SDL 1.2: the position is signed 16 bit and the size unsigned 16 bit, so a negative size
  ///   given by the caller becomes a large one, as in the C++
  /// </summary>
  TXcomRect = record
    X: SmallInt;
    Y: SmallInt;
    W: Word;
    H: Word;
    /// <summary>A rectangle whose values are cut to 16 bits as the C++ assignment to the SDL_Rect fields does</summary>
    class function Make(AX, AY, AW, AH: Integer): TXcomRect; static;
  end;

  PXcomRect = ^TXcomRect;

  /// <summary>The part of a blit that is left after the clipping of SDL_UpperBlit</summary>
  TXcomBlitClip = record
    SourceX, SourceY, DestX, DestY, Width, Height: Integer;
  end;

  /// <summary>GraphSubset of OpenXcom: a rectangle given as two half open ranges</summary>
  TXcomGraphSubset = record
    BegX: Integer;
    EndX: Integer;
    BegY: Integer;
    EndY: Integer;
    /// <summary>The subset [ABegX, AEndX) x [ABegY, AEndY)</summary>
    class function Make(ABegX, AEndX, ABegY, AEndY: Integer): TXcomGraphSubset; static;
    /// <summary>GraphSubset::offset: the same subset moved by AX, AY</summary>
    function Offset(AX, AY: Integer): TXcomGraphSubset;
    /// <summary>The width: EndX - BegX (negative if the range is reversed)</summary>
    function SizeX: Integer;
    /// <summary>The height: EndY - BegY (negative if the range is reversed)</summary>
    function SizeY: Integer;
    /// <summary>GraphSubset::intersection: an empty intersection keeps the start and ends there</summary>
    class function Intersection(const AFirst, ASecond: TXcomGraphSubset): TXcomGraphSubset; static;
    strict private
      class procedure IntersectRange(var ABeginA, AEndA: Integer; ABeginB, AEndB: Integer); static;
  end;

  /// <summary>
  ///   Pixels of a row that take colors one after the other (TXcomBlendOverlay.SetColorRuns): Count pixels from
  ///   (X, Y), the colors from the one with index First of the array given with the runs
  /// </summary>
  TXcomColorRun = record
    X: Integer;
    Y: Integer;
    Count: Integer;
    First: Integer;
  end;

  PXcomColorRun = ^TXcomColorRun;

const
  /// <summary>Number of colors of the palette of a surface</summary>
  XCOM_SURFACE_COLORS = 256;

implementation

{ TXcomRect }

class function TXcomRect.Make(AX, AY, AW, AH: Integer): TXcomRect;
begin
  Result.X := SmallInt(AX and $FFFF);
  Result.Y := SmallInt(AY and $FFFF);
  Result.W := Word(AW and $FFFF);
  Result.H := Word(AH and $FFFF);
end;

{ TXcomGraphSubset }

class function TXcomGraphSubset.Make(ABegX, AEndX, ABegY, AEndY: Integer): TXcomGraphSubset;
begin
  Result.BegX := ABegX;
  Result.EndX := AEndX;
  Result.BegY := ABegY;
  Result.EndY := AEndY;
end;

function TXcomGraphSubset.Offset(AX, AY: Integer): TXcomGraphSubset;
begin
  Result := Make(BegX + AX, EndX + AX, BegY + AY, EndY + AY);
end;

function TXcomGraphSubset.SizeX: Integer;
begin
  Result := EndX - BegX;
end;

function TXcomGraphSubset.SizeY: Integer;
begin
  Result := EndY - BegY;
end;

class procedure TXcomGraphSubset.IntersectRange(var ABeginA, AEndA: Integer; ABeginB, AEndB: Integer);
begin
  if (ABeginA >= AEndB) or (ABeginB >= AEndA) then
    AEndA := ABeginA
  else
  begin
    if ABeginB > ABeginA then
      ABeginA := ABeginB;
    if AEndB < AEndA then
      AEndA := AEndB;
  end;
end;

class function TXcomGraphSubset.Intersection(const AFirst, ASecond: TXcomGraphSubset): TXcomGraphSubset;
begin
  Result := AFirst;
  IntersectRange(Result.BegX, Result.EndX, ASecond.BegX, ASecond.EndX);
  IntersectRange(Result.BegY, Result.EndY, ASecond.BegY, ASecond.EndY);
end;

end.
