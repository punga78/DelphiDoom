{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - the angles of the "fake 3D" view             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of R_CalculateAnglesTable of r_fake3d.pas                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Renderer.Fake3DAngles;

interface

uses
  System.SysUtils, DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   The table of the cosines of the angles of the view when the player looks up and down
  ///   (usefake3d): done once, when the renderer starts
  /// </summary>
  TRendererFake3DAngles = class(TInterfacedObject, IRendererFake3DAngles)
{$IFDEF CPUX86}
  strict private
    class function CircleFromPoints(const A1, A2, AB1, AB2, AC1, AC2: Extended;
      out AX, AY, AR: Extended): Boolean; static;
    class procedure PointsInCircle(AL: Integer; const AX, AY, AR: Extended;
      out AV1, AV2: Extended); static;
{$ENDIF}
  public
    /// <summary>
    /// Returns the cosine of the view angle for each look direction from AMinIndex to AMaxIndex, following a circle through the extremes and the middle
    /// </summary>
    function Cosines(AMinIndex, AMaxIndex: Integer): TArray<Double>;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.Fake3DAnglesExact,
{$ENDIF}
  System.Math;

// Extended on purpose: the old code used it, and the angles of the frames depend on every bit
// (on Win64 Extended is a Double, as it was)
const
  LOOK_DIRECTION_TO_ANGLE = 0.5 / 16;
  COLLINEAR_EPSILON = 0.0000000001;
  RANGE_EPSILON = 0.001;

{ TRendererFake3DAngles }

{$IFDEF CPUX86}
class function TRendererFake3DAngles.CircleFromPoints(const A1, A2, AB1, AB2, AC1, AC2: Extended;
  out AX, AY, AR: Extended): Boolean;
var
  LDeterminant: Extended;
  LU: Extended;
  LV: Extended;
begin
  AX := 0;
  AY := 0;
  AR := 0;
  LDeterminant := (A1 - AB1) * (AB2 - AC2) - (AB1 - AC1) * (A2 - AB2);
  if (LDeterminant > -COLLINEAR_EPSILON) and (LDeterminant < COLLINEAR_EPSILON) then
    Exit(False);
  LU := (A1 * A1 - AB1 * AB1 + A2 * A2 - AB2 * AB2) / 2;
  LV := (AB1 * AB1 - AC1 * AC1 + AB2 * AB2 - AC2 * AC2) / 2;
  AX := (LU * (AB2 - AC2) - LV * (A2 - AB2)) / LDeterminant;
  AY := (LV * (A1 - AB1) - LU * (AB1 - AC1)) / LDeterminant;
  AR := Sqrt((AX - A1) * (AX - A1) + (AY - A2) * (AY - A2));
  Result := True;
end;

class procedure TRendererFake3DAngles.PointsInCircle(AL: Integer; const AX, AY, AR: Extended;
  out AV1, AV2: Extended);
var
  LRoot: Extended;
begin
  LRoot := Sqrt(AR * AR - (AL - AX) * (AL - AX));
  AV1 := AY - LRoot;
  AV2 := AY + LRoot;
end;
{$ENDIF}

{$IFNDEF CPUX86}
// issue #40: the 32 bit FPU keeps 64 bits of mantissa, here Extended is a Double
function TRendererFake3DAngles.Cosines(AMinIndex, AMaxIndex: Integer): TArray<Double>;
begin
  Result := TRendererFake3DAnglesExact.Cosines(AMinIndex, AMaxIndex);
end;
{$ELSE}
function TRendererFake3DAngles.Cosines(AMinIndex, AMaxIndex: Integer): TArray<Double>;
var
  LA1, LA2, LB1, LB2, LC1, LC2: Extended;
  LX, LY, LR: Extended;
  LV1, LV2: Extended;
  LLow, LHigh: Extended;
  LIndex: Integer;
begin
  if AMaxIndex < AMinIndex then
    raise EArgumentException.Create('AMaxIndex');
  SetLength(Result, AMaxIndex - AMinIndex + 1);
  LA1 := AMinIndex;
  LA2 := LA1 * LOOK_DIRECTION_TO_ANGLE * Pi / 270;
  LLow := LA2 - RANGE_EPSILON;
  LB1 := 0.0;
  LB2 := 0.0;
  LC1 := AMaxIndex;
  LC2 := LC1 * LOOK_DIRECTION_TO_ANGLE * Pi / 180;
  LHigh := LC2 + RANGE_EPSILON;
  if CircleFromPoints(LA1, LA2, LB1, LB2, LC1, LC2, LX, LY, LR) then
  begin
    for LIndex := AMinIndex to AMaxIndex do
    begin
      PointsInCircle(LIndex, LX, LY, LR, LV1, LV2);
      // the root of the circle that is inside the range of the angles
      if ((LLow < LHigh) and (LV1 >= LLow) and (LV1 <= LHigh)) or
        ((not (LLow < LHigh)) and (LV1 >= LHigh) and (LV1 <= LLow)) then
        Result[LIndex - AMinIndex] := Cos(LV1)
      else
        Result[LIndex - AMinIndex] := Cos(LV2);
    end;
  end
  else // unreachable with the real range: the points are not collinear
    for LIndex := 0 to High(Result) do
      Result[LIndex] := 1.0;
end;
{$ENDIF}

end.
