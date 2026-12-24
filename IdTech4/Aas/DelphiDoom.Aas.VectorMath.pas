{******************************************************************************}
{                                                                              }
{  DelphiDoom: AAS library - the vector operations of q_shared.h and q_math.c  }
{                                                                              }
{  Port of DotProduct, VectorSubtract, CrossProduct, VectorLength and          }
{  VectorNormalize. Based on the Quake III Arena GPL Source Code (id Software).}
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Aas.VectorMath;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Types;

type
  /// <summary>
  ///   The operations of the original on vec3_t, each one rounded to a float on its own: the
  ///   C code is compiled for SSE, where every operation gives a float, while the x87 of the
  ///   32 bit compiler would keep the intermediate results in extended precision if a whole
  ///   expression were written in one statement. Same reason why TVectorMath of MathCore
  ///   (made to give the bits of the old Win32 code) is not used.
  /// </summary>
  TAasVectorMath = class
  public
    /// <summary>The dot product of the two vectors, rounded to Single at each operation as the C code does</summary>
    class function Dot(const AA, AB: TVec3): Single; static;
    /// <summary>AOut is A minus B, component by component</summary>
    class procedure Subtract(const AA, AB: TVec3; var AOut: TVec3); static;
    /// <summary>CrossProduct: AOut must not be A or B</summary>
    class procedure Cross(const AA, AB: TVec3; var AOut: TVec3); static;
    /// <summary>VectorLength: the square root is taken in double precision</summary>
    class function Length(const AA: TVec3): Single; static;
    /// <summary>VectorNormalize: returns the length, a vector of length 0 is left as it is</summary>
    class function Normalize(var AA: TVec3): Single; static;
    /// <summary>VectorMA with a double scale (the macro receives a literal such as -0.125): AOut = A + B * AScale</summary>
    class procedure MultiplyAdd(const AA, AB: TVec3; const AScale: Double; var AOut: TVec3); static;
  end;

implementation

uses
  System.Math;

{ TAasVectorMath }

class function TAasVectorMath.Dot(const AA, AB: TVec3): Single;
var
  LProduct0, LProduct1, LProduct2: Single;
begin
  LProduct0 := AA[0] * AB[0];
  LProduct1 := AA[1] * AB[1];
  LProduct0 := LProduct0 + LProduct1;
  LProduct2 := AA[2] * AB[2];
  Result := LProduct0 + LProduct2;
end;

class procedure TAasVectorMath.Subtract(const AA, AB: TVec3; var AOut: TVec3);
begin
  AOut[0] := AA[0] - AB[0];
  AOut[1] := AA[1] - AB[1];
  AOut[2] := AA[2] - AB[2];
end;

class procedure TAasVectorMath.Cross(const AA, AB: TVec3; var AOut: TVec3);
var
  LLeft, LRight: Single;
begin
  LLeft := AA[1] * AB[2];
  LRight := AA[2] * AB[1];
  AOut[0] := LLeft - LRight;
  LLeft := AA[2] * AB[0];
  LRight := AA[0] * AB[2];
  AOut[1] := LLeft - LRight;
  LLeft := AA[0] * AB[1];
  LRight := AA[1] * AB[0];
  AOut[2] := LLeft - LRight;
end;

class function TAasVectorMath.Length(const AA: TVec3): Single;
var
  LSum: Single;
  LRoot: Double;
begin
  LSum := Dot(AA, AA);
  LRoot := Sqrt(Double(LSum));
  Result := LRoot;
end;

class function TAasVectorMath.Normalize(var AA: TVec3): Single;
var
  LSum, LInverse: Single;
  LRoot: Double;
begin
  LSum := Dot(AA, AA);
  LRoot := Sqrt(Double(LSum));
  Result := LRoot;
  if Result <> 0 then
  begin
    LInverse := 1 / Result;
    AA[0] := AA[0] * LInverse;
    AA[1] := AA[1] * LInverse;
    AA[2] := AA[2] * LInverse;
  end;
end;

class procedure TAasVectorMath.MultiplyAdd(const AA, AB: TVec3; const AScale: Double; var AOut: TVec3);
var
  LProduct, LSum: Double;
  LIndex: Integer;
begin
  for LIndex := 0 to 2 do
  begin
    LProduct := AB[LIndex] * AScale;
    LSum := AA[LIndex] + LProduct;
    AOut[LIndex] := LSum;
  end;
end;

end.
