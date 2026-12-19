{******************************************************************************}
{                                                                              }
{  DelphiDoom: geometry library - the 3D vector (idVec3)                       }
{                                                                              }
{  Port of idVec3 (Vector.h) of Doom 3 GPL Source Code. Copyright (C)          }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Geometry.Vec3;

interface

type
  /// <summary>A vector of three Single, like idVec3 (12 bytes, no padding)</summary>
  TGeoVec3 = record
    X: Single;
    Y: Single;
    Z: Single;
  private
    function GetItem(AIndex: Integer): Single;
    procedure SetItem(AIndex: Integer; AValue: Single);
  public
    /// <summary>
    /// Builds a vector from three components.
    /// </summary>
    class function Make(AX, AY, AZ: Single): TGeoVec3; static;
    /// <summary>
    /// The zero vector.
    /// </summary>
    class function Origin: TGeoVec3; static;

    /// <summary>Component 0, 1 or 2 (idVec3::operator[])</summary>
    property Items[AIndex: Integer]: Single read GetItem write SetItem; default;

    /// <summary>
    /// Component-wise sum.
    /// </summary>
    class operator Add(const ALeft, ARight: TGeoVec3): TGeoVec3;
    /// <summary>
    /// Component-wise difference ALeft - ARight.
    /// </summary>
    class operator Subtract(const ALeft, ARight: TGeoVec3): TGeoVec3;
    /// <summary>
    /// All components negated.
    /// </summary>
    class operator Negative(const AValue: TGeoVec3): TGeoVec3;
    /// <summary>
    /// Every component multiplied by AScale.
    /// </summary>
    class operator Multiply(const AValue: TGeoVec3; AScale: Single): TGeoVec3;
    /// <summary>
    /// Every component multiplied by AScale.
    /// </summary>
    class operator Multiply(AScale: Single; const AValue: TGeoVec3): TGeoVec3;

    /// <summary>
    /// Sets the three components.
    /// </summary>
    procedure SetValues(AX, AY, AZ: Single);
    /// <summary>
    /// Sets the three components to zero.
    /// </summary>
    procedure Zero;
    /// <summary>Exact comparison, no epsilon (idVec3::Compare)</summary>
    function Compare(const AValue: TGeoVec3): Boolean; overload;
    /// <summary>
    /// True when each component differs from AValue by at most AEpsilon.
    /// </summary>
    function Compare(const AValue: TGeoVec3; AEpsilon: Single): Boolean; overload;
    /// <summary>
    /// Dot product, delegated to TIdVec3.
    /// </summary>
    function Dot(const AValue: TGeoVec3): Single;
    /// <summary>
    /// Cross product Self x AValue, delegated to TIdVec3.
    /// </summary>
    function Cross(const AValue: TGeoVec3): TGeoVec3;
    /// <summary>
    /// Euclidean length, delegated to TIdVec3.
    /// </summary>
    function Length: Single;
    /// <summary>
    /// Squared length, without the square root.
    /// </summary>
    function LengthSqr: Single;
    /// <summary>Normalises in place and returns the old length (idVec3::Normalize)</summary>
    function NormalizeSelf: Single;
    /// <summary>Makes an almost axial normal exactly axial; true when it changed (idVec3::FixDegenerateNormal)</summary>
    function FixDegenerateNormal: Boolean;
    /// <summary>Two vectors orthogonal to this one, which should be normalised (idVec3::NormalVectors)</summary>
    procedure NormalVectors(out ALeft, ADown: TGeoVec3);
  end;

  PGeoVec3 = ^TGeoVec3;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3;

{ TGeoVec3 }

class function TGeoVec3.Make(AX, AY, AZ: Single): TGeoVec3;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.Z := AZ;
end;

class function TGeoVec3.Origin: TGeoVec3;
begin
  Result.X := 0;
  Result.Y := 0;
  Result.Z := 0;
end;

function TGeoVec3.GetItem(AIndex: Integer): Single;
begin
  case AIndex of
    0: Result := X;
    1: Result := Y;
  else
    Result := Z;
  end;
end;

procedure TGeoVec3.SetItem(AIndex: Integer; AValue: Single);
begin
  case AIndex of
    0: X := AValue;
    1: Y := AValue;
  else
    Z := AValue;
  end;
end;

class operator TGeoVec3.Add(const ALeft, ARight: TGeoVec3): TGeoVec3;
begin
  Result.X := ALeft.X + ARight.X;
  Result.Y := ALeft.Y + ARight.Y;
  Result.Z := ALeft.Z + ARight.Z;
end;

class operator TGeoVec3.Subtract(const ALeft, ARight: TGeoVec3): TGeoVec3;
begin
  Result.X := ALeft.X - ARight.X;
  Result.Y := ALeft.Y - ARight.Y;
  Result.Z := ALeft.Z - ARight.Z;
end;

class operator TGeoVec3.Negative(const AValue: TGeoVec3): TGeoVec3;
begin
  Result.X := -AValue.X;
  Result.Y := -AValue.Y;
  Result.Z := -AValue.Z;
end;

class operator TGeoVec3.Multiply(const AValue: TGeoVec3; AScale: Single): TGeoVec3;
begin
  Result.X := AValue.X * AScale;
  Result.Y := AValue.Y * AScale;
  Result.Z := AValue.Z * AScale;
end;

class operator TGeoVec3.Multiply(AScale: Single; const AValue: TGeoVec3): TGeoVec3;
begin
  Result.X := AValue.X * AScale;
  Result.Y := AValue.Y * AScale;
  Result.Z := AValue.Z * AScale;
end;

procedure TGeoVec3.SetValues(AX, AY, AZ: Single);
begin
  X := AX;
  Y := AY;
  Z := AZ;
end;

procedure TGeoVec3.Zero;
begin
  X := 0;
  Y := 0;
  Z := 0;
end;

// The functions below are the ones of TIdVec3 (Framework\Matematica\IdLib\Math): the two records have the same
// layout (three Single), so they are called through a typecast and exist once.

function TGeoVec3.Compare(const AValue: TGeoVec3): Boolean;
begin
  Result := TIdVec3(Self) = TIdVec3(AValue);
end;

function TGeoVec3.Compare(const AValue: TGeoVec3; AEpsilon: Single): Boolean;
begin
  Result := TIdVec3(Self).Compare(TIdVec3(AValue), AEpsilon);
end;

function TGeoVec3.Dot(const AValue: TGeoVec3): Single;
begin
  Result := TIdVec3(Self) * TIdVec3(AValue);
end;

function TGeoVec3.Cross(const AValue: TGeoVec3): TGeoVec3;
begin
  TIdVec3(Result) := TIdVec3(Self).Cross(TIdVec3(AValue));
end;

function TGeoVec3.Length: Single;
begin
  Result := TIdVec3(Self).Length;
end;

function TGeoVec3.LengthSqr: Single;
begin
  Result := TIdVec3(Self).LengthSqr;
end;

function TGeoVec3.NormalizeSelf: Single;
begin
  Result := TIdVec3(Self).Normalize;
end;

function TGeoVec3.FixDegenerateNormal: Boolean;
begin
  Result := TIdVec3(Self).FixDegenerateNormal;
end;

procedure TGeoVec3.NormalVectors(out ALeft, ADown: TGeoVec3);
begin
  TIdVec3(Self).NormalVectors(TIdVec3(ALeft), TIdVec3(ADown));
end;
end.
