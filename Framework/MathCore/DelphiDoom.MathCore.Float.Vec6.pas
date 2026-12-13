{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdVec6, the 6D vector              }
{                                                                              }
{  Port of idVec6 (idlib\math\Vector.h and Vector.cpp) of the Doom 3 GPL       }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. Based on the Doom 3 GPL Source Code (id Software).                 }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit DelphiDoom.MathCore.Float.Vec6;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>A 6D vector of Singles (idVec6: spatial vectors of the articulated figures), 24 bytes</summary>
  TIdVec6 = record
    P: array[0..5] of Single;
  private
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
  public
    /// <summary>A vector from its six components</summary>
    class function Create(const AValue1, AValue2, AValue3, AValue4, AValue5, AValue6: Single): TIdVec6; static;
    /// <summary>Sets the six components</summary>
    procedure SetValues(const AValue1, AValue2, AValue3, AValue4, AValue5, AValue6: Single);
    /// <summary>Sets every component to zero</summary>
    procedure Zero;
    /// <summary>The component number AIndex, starting from zero</summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>The value with every component negated</summary>
    class operator Negative(const AValue: TIdVec6): TIdVec6;
    /// <summary>The sum ALeft + ARight, component by component</summary>
    class operator Add(const ALeft, ARight: TIdVec6): TIdVec6;
    /// <summary>The difference ALeft - ARight, component by component</summary>
    class operator Subtract(const ALeft, ARight: TIdVec6): TIdVec6;
    /// <summary>The dot product</summary>
    class operator Multiply(const ALeft, ARight: TIdVec6): Single;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdVec6; const ARight: Single): TIdVec6;
    /// <summary>ARight scaled by ALeft</summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdVec6): TIdVec6;
    /// <summary>Multiplies by the reciprocal of the divisor, as the C++ does</summary>
    class operator Divide(const ALeft: TIdVec6; const ARight: Single): TIdVec6;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdVec6): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdVec6): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdVec6; const AEpsilon: Single): Boolean;
    /// <summary>The Euclidean length</summary>
    function Length: Single;
    /// <summary>The squared length</summary>
    function LengthSqr: Single;
    /// <summary>Scales to unit length and returns the previous length</summary>
    function Normalize: Single;
    /// <summary>Like Normalize with the faster reciprocal square root; returns the length</summary>
    function NormalizeFast: Single;
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
    /// <summary>The first (0) or second (1) three components (a copy)</summary>
    function GetSubVec3(const AIndex: Integer): TIdVec3;
    /// <summary>Writes AValue in the three components starting at AIndex * 3</summary>
    procedure SetSubVec3(const AIndex: Integer; const AValue: TIdVec3);
    /// <summary>The components as text, with APrecision decimals</summary>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

{ TIdVec6 }

class function TIdVec6.Create(const AValue1, AValue2, AValue3, AValue4, AValue5, AValue6: Single): TIdVec6;
begin
  Result.SetValues(AValue1, AValue2, AValue3, AValue4, AValue5, AValue6);
end;

procedure TIdVec6.SetValues(const AValue1, AValue2, AValue3, AValue4, AValue5, AValue6: Single);
begin
  P[0] := AValue1;
  P[1] := AValue2;
  P[2] := AValue3;
  P[3] := AValue4;
  P[4] := AValue5;
  P[5] := AValue6;
end;

procedure TIdVec6.Zero;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
  begin
    P[LIndex] := 0.0;
  end;
end;

function TIdVec6.GetItem(const AIndex: Integer): Single;
begin
  Result := P[AIndex];
end;

procedure TIdVec6.SetItem(const AIndex: Integer; const AValue: Single);
begin
  P[AIndex] := AValue;
end;

class operator TIdVec6.Negative(const AValue: TIdVec6): TIdVec6;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
  begin
    Result.P[LIndex] := -AValue.P[LIndex];
  end;
end;

class operator TIdVec6.Add(const ALeft, ARight: TIdVec6): TIdVec6;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
  begin
    Result.P[LIndex] := ALeft.P[LIndex] + ARight.P[LIndex];
  end;
end;

class operator TIdVec6.Subtract(const ALeft, ARight: TIdVec6): TIdVec6;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
  begin
    Result.P[LIndex] := ALeft.P[LIndex] - ARight.P[LIndex];
  end;
end;

class operator TIdVec6.Multiply(const ALeft, ARight: TIdVec6): Single;
begin
  Result := ALeft.P[0] * ARight.P[0] + ALeft.P[1] * ARight.P[1] + ALeft.P[2] * ARight.P[2] + ALeft.P[3] * ARight.P[3] +
    ALeft.P[4] * ARight.P[4] + ALeft.P[5] * ARight.P[5];
end;

class operator TIdVec6.Multiply(const ALeft: TIdVec6; const ARight: Single): TIdVec6;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
  begin
    Result.P[LIndex] := ALeft.P[LIndex] * ARight;
  end;
end;

class operator TIdVec6.Multiply(const ALeft: Single; const ARight: TIdVec6): TIdVec6;
begin
  Result := ARight * ALeft;
end;

class operator TIdVec6.Divide(const ALeft: TIdVec6; const ARight: Single): TIdVec6;
var
  LInverse: Single;
begin
  LInverse := 1.0 / ARight;
  Result := ALeft * LInverse;
end;

class operator TIdVec6.Equal(const ALeft, ARight: TIdVec6): Boolean;
var
  LIndex: Integer;
begin
  Result := True;
  for LIndex := 0 to 5 do
  begin
    if ALeft.P[LIndex] <> ARight.P[LIndex] then
    begin
      Result := False;
      Break;
    end;
  end;
end;

class operator TIdVec6.NotEqual(const ALeft, ARight: TIdVec6): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdVec6.Compare(const AOther: TIdVec6; const AEpsilon: Single): Boolean;
var
  LIndex: Integer;
begin
  Result := True;
  for LIndex := 0 to 5 do
  begin
    if TIdMath.Fabs(P[LIndex] - AOther.P[LIndex]) > AEpsilon then
    begin
      Result := False;
      Break;
    end;
  end;
end;

function TIdVec6.Length: Single;
begin
  Result := TIdMath.Sqrt(LengthSqr);
end;

function TIdVec6.LengthSqr: Single;
begin
  Result := P[0] * P[0] + P[1] * P[1] + P[2] * P[2] + P[3] * P[3] + P[4] * P[4] + P[5] * P[5];
end;

function TIdVec6.Normalize: Single;
var
  LSqrLength, LInvLength: Single;
  LIndex: Integer;
begin
  LSqrLength := LengthSqr;
  LInvLength := TIdMath.InvSqrt(LSqrLength);
  for LIndex := 0 to 5 do
  begin
    P[LIndex] := P[LIndex] * LInvLength;
  end;
  Result := LInvLength * LSqrLength;
end;

function TIdVec6.NormalizeFast: Single;
var
  LSqrLength, LInvLength: Single;
  LIndex: Integer;
begin
  LSqrLength := LengthSqr;
  LInvLength := TIdMath.RSqrt(LSqrLength);
  for LIndex := 0 to 5 do
  begin
    P[LIndex] := P[LIndex] * LInvLength;
  end;
  Result := LInvLength * LSqrLength;
end;

function TIdVec6.GetDimension: Integer;
begin
  Result := 6;
end;

function TIdVec6.GetSubVec3(const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(P[AIndex * 3], P[AIndex * 3 + 1], P[AIndex * 3 + 2]);
end;

procedure TIdVec6.SetSubVec3(const AIndex: Integer; const AValue: TIdVec3);
begin
  P[AIndex * 3] := AValue.X;
  P[AIndex * 3 + 1] := AValue.Y;
  P[AIndex * 3 + 2] := AValue.Z;
end;

function TIdVec6.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString(P, APrecision);
end;

end.
