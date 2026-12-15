{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a rectangle of the screen (idScreenRect)  }
{                                                                              }
{  Port of idScreenRect (tr_local.h, tr_main.cpp) of the Doom 3 GPL Source     }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ScreenRect;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   A rectangle of pixels, inclusive on both ends (idScreenRect); <c>ZMin</c> and <c>ZMax</c> are the depth range
  ///   of the depth bounds test
  /// </summary>
  TD3ScreenRect = record
    X1: SmallInt;
    Y1: SmallInt;
    X2: SmallInt;
    Y2: SmallInt;
    ZMin: Single;
    ZMax: Single;
  public
    /// <summary>A rectangle with the four sides given (the depth range is 0..1)</summary>
    class function Make(AX1, AY1, AX2, AY2: Integer): TD3ScreenRect; static;
    /// <summary>Empty: 32000 / -32000 and the depth range 0..1 (idScreenRect::Clear)</summary>
    procedure Clear;
    /// <summary>Grows to hold the point, rounded to the nearest pixel (idScreenRect::AddPoint, FtoiFast)</summary>
    procedure AddPoint(AX, AY: Single);
    /// <summary>One pixel more on each side (idScreenRect::Expand)</summary>
    procedure Expand;
    /// <summary>Keeps only the part inside the other rectangle (idScreenRect::Intersect)</summary>
    procedure Intersect(const ARect: TD3ScreenRect);
    /// <summary>Grows to hold the other rectangle (idScreenRect::Union)</summary>
    procedure Union(const ARect: TD3ScreenRect);
    /// <summary>Same four sides (idScreenRect::Equals; the depth range is not compared)</summary>
    function Equals(const ARect: TD3ScreenRect): Boolean;
    /// <summary>No pixel inside (idScreenRect::IsEmpty)</summary>
    function IsEmpty: Boolean;
  end;

implementation

{ TD3ScreenRect }

class function TD3ScreenRect.Make(AX1, AY1, AX2, AY2: Integer): TD3ScreenRect;
begin
  Result.X1 := AX1;
  Result.Y1 := AY1;
  Result.X2 := AX2;
  Result.Y2 := AY2;
  Result.ZMin := 0;
  Result.ZMax := 1;
end;

procedure TD3ScreenRect.Clear;
begin
  X1 := 32000;
  Y1 := 32000;
  X2 := -32000;
  Y2 := -32000;
  ZMin := 0;
  ZMax := 1;
end;

procedure TD3ScreenRect.AddPoint(AX, AY: Single);
var
  LX, LY: Integer;
begin
  // FtoiFast rounds to the nearest, ties to even, like Round
  LX := Round(AX);
  LY := Round(AY);
  if LX < X1 then
    X1 := LX;
  if LX > X2 then
    X2 := LX;
  if LY < Y1 then
    Y1 := LY;
  if LY > Y2 then
    Y2 := LY;
end;

procedure TD3ScreenRect.Expand;
begin
  Dec(X1);
  Dec(Y1);
  Inc(X2);
  Inc(Y2);
end;

procedure TD3ScreenRect.Intersect(const ARect: TD3ScreenRect);
begin
  if ARect.X1 > X1 then
    X1 := ARect.X1;
  if ARect.X2 < X2 then
    X2 := ARect.X2;
  if ARect.Y1 > Y1 then
    Y1 := ARect.Y1;
  if ARect.Y2 < Y2 then
    Y2 := ARect.Y2;
end;

procedure TD3ScreenRect.Union(const ARect: TD3ScreenRect);
begin
  if ARect.X1 < X1 then
    X1 := ARect.X1;
  if ARect.X2 > X2 then
    X2 := ARect.X2;
  if ARect.Y1 < Y1 then
    Y1 := ARect.Y1;
  if ARect.Y2 > Y2 then
    Y2 := ARect.Y2;
end;

function TD3ScreenRect.Equals(const ARect: TD3ScreenRect): Boolean;
begin
  Result := (X1 = ARect.X1) and (X2 = ARect.X2) and (Y1 = ARect.Y1) and (Y2 = ARect.Y2);
end;

function TD3ScreenRect.IsEmpty: Boolean;
begin
  Result := (X1 > X2) or (Y1 > Y2);
end;

end.
