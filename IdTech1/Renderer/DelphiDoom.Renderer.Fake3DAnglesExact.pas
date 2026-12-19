{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - the angles of the "fake 3D" view with the    }
{  result of the 32 bit code                                                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The expressions are those of TRendererFake3DAngles                          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Renderer.Fake3DAnglesExact;

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The table of TRendererFake3DAngles computed without the FPU: every intermediate has the 64 bits of
  ///   mantissa of the x87 and the result is stored in a Double, so it is the table of the 32 bit code (issue
  ///   #40). The 64 bit renderer calls it (there Extended is a Double); the 32 bit one never links it
  /// </summary>
  TRendererFake3DAnglesExact = class
  public
    /// <summary>The cosines of the angles of AMinIndex..AMaxIndex of the look direction</summary>
    class function Cosines(AMinIndex, AMaxIndex: Integer): TArray<Double>; static;
  end;

implementation

uses
  DelphiDoom.MathCore.SoftExtended;

const
  // Pi of the System unit as an Extended
  PI_MANTISSA = UInt64($C90FDAA22168C235);
  PI_EXPONENT = -62;

class function TRendererFake3DAnglesExact.Cosines(AMinIndex, AMaxIndex: Integer): TArray<Double>;
var
  LPi, LAngleScale, LEpsilon, LRangeEpsilon, LTwo: TSoftExtended;
  LA1, LA2, LB1, LB2, LC1, LC2: TSoftExtended;
  LDeterminant, LU, LV: TSoftExtended;
  LX, LY, LR: TSoftExtended;
  LRoot, LDelta, LV1, LV2: TSoftExtended;
  LLow, LHigh: TSoftExtended;
  LIndex: Integer;
  LInside: Boolean;
begin
  if AMaxIndex < AMinIndex then
    raise EArgumentException.Create('AMaxIndex');
  SetLength(Result, AMaxIndex - AMinIndex + 1);
  LPi := TSoftExtended.FromMantissa(PI_MANTISSA, PI_EXPONENT);
  LAngleScale := TSoftExtended.FromRatio(1, 32); // 0.5 / 16
  LRangeEpsilon := TSoftExtended.FromRatio(1, 1000);
  LEpsilon := TSoftExtended.FromRatio(1, 10000000000);
  LTwo := TSoftExtended.FromInt64(2);
  LA1 := TSoftExtended.FromInt64(AMinIndex);
  LA2 := LA1 * LAngleScale * LPi / TSoftExtended.FromInt64(270);
  LLow := LA2 - LRangeEpsilon;
  LB1 := TSoftExtended.FromInt64(0);
  LB2 := TSoftExtended.FromInt64(0);
  LC1 := TSoftExtended.FromInt64(AMaxIndex);
  LC2 := LC1 * LAngleScale * LPi / TSoftExtended.FromInt64(180);
  LHigh := LC2 + LRangeEpsilon;
  LDeterminant := (LA1 - LB1) * (LB2 - LC2) - (LB1 - LC1) * (LA2 - LB2);
  if (LDeterminant > -LEpsilon) and (LDeterminant < LEpsilon) then
  begin
    // unreachable with the real range: the points are not collinear
    for LIndex := 0 to High(Result) do
      Result[LIndex] := 1.0;
    Exit;
  end;
  LU := (LA1 * LA1 - LB1 * LB1 + LA2 * LA2 - LB2 * LB2) / LTwo;
  LV := (LB1 * LB1 - LC1 * LC1 + LB2 * LB2 - LC2 * LC2) / LTwo;
  LX := (LU * (LB2 - LC2) - LV * (LA2 - LB2)) / LDeterminant;
  LY := (LV * (LA1 - LB1) - LU * (LB1 - LC1)) / LDeterminant;
  LR := TSoftExtended.Sqrt((LX - LA1) * (LX - LA1) + (LY - LA2) * (LY - LA2));
  for LIndex := AMinIndex to AMaxIndex do
  begin
    LDelta := TSoftExtended.FromInt64(LIndex) - LX;
    LRoot := TSoftExtended.Sqrt(LR * LR - LDelta * LDelta);
    LV1 := LY - LRoot;
    LV2 := LY + LRoot;
    if LLow < LHigh then
      LInside := (LV1 >= LLow) and (LV1 <= LHigh)
    else
      LInside := (LV1 >= LHigh) and (LV1 <= LLow);
    if LInside then
      Result[LIndex - AMinIndex] := TSoftExtended.Cos(LV1).ToDouble
    else
      Result[LIndex - AMinIndex] := TSoftExtended.Cos(LV2).ToDouble;
  end;
end;

end.
