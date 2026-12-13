{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdCQuat, the compressed quaternion }
{                                                                              }
{  Port of idCQuat (idlib\math\Quat.h and Quat.cpp) of the Doom 3 GPL Source   }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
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
unit DelphiDoom.MathCore.Float.CQuat;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Float.Quat;

type
  /// <summary>
  ///   A quaternion without w (idCQuat), 12 bytes: w is rebuilt as the square root of
  ///   |1 - (x*x + y*y + z*z)|, so the stored w must be non-negative.
  /// </summary>
  TIdCQuat = record
    X: Single;
    Y: Single;
    Z: Single;
  private
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
  public
    /// <summary>A compressed quaternion from its three stored components</summary>
    class function Create(const AX, AY, AZ: Single): TIdCQuat; static;
    /// <summary>Sets the components</summary>
    procedure SetValues(const AX, AY, AZ: Single);
    /// <summary>The component number AIndex, starting from zero</summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdCQuat): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdCQuat): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdCQuat; const AEpsilon: Single): Boolean;
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
    /// <summary>The quaternion, with w computed from the other three components</summary>
    function ToQuat: TIdQuat;
  end;

implementation

{ TIdCQuat }

class function TIdCQuat.Create(const AX, AY, AZ: Single): TIdCQuat;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.Z := AZ;
end;

procedure TIdCQuat.SetValues(const AX, AY, AZ: Single);
begin
  X := AX;
  Y := AY;
  Z := AZ;
end;

function TIdCQuat.GetItem(const AIndex: Integer): Single;
begin
  Result := PSingle(PByte(@X) + AIndex * SizeOf(Single))^;
end;

procedure TIdCQuat.SetItem(const AIndex: Integer; const AValue: Single);
begin
  PSingle(PByte(@X) + AIndex * SizeOf(Single))^ := AValue;
end;

class operator TIdCQuat.Equal(const ALeft, ARight: TIdCQuat): Boolean;
begin
  Result := (ALeft.X = ARight.X) and (ALeft.Y = ARight.Y) and (ALeft.Z = ARight.Z);
end;

class operator TIdCQuat.NotEqual(const ALeft, ARight: TIdCQuat): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdCQuat.Compare(const AOther: TIdCQuat; const AEpsilon: Single): Boolean;
var
  LDelta: Single;
begin
  Result := False;
  LDelta := X - AOther.X;
  if System.Abs(LDelta) > AEpsilon then
    Exit;
  LDelta := Y - AOther.Y;
  if System.Abs(LDelta) > AEpsilon then
    Exit;
  LDelta := Z - AOther.Z;
  if System.Abs(LDelta) > AEpsilon then
    Exit;
  Result := True;
end;

function TIdCQuat.GetDimension: Integer;
begin
  Result := 3;
end;

function TIdCQuat.ToQuat: TIdQuat;
var
  LValue: Single;
begin
  LValue := System.Abs(1.0 - (X * X + Y * Y + Z * Z));
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
  Result.W := System.Sqrt(LValue);
end;

end.
