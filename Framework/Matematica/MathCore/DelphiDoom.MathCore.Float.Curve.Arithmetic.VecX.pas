{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - arithmetic of the curves on idVecX  }
{                                                                              }
{  Port of idCurve (idlib\math\Curve.h) of the Doom 3 GPL Source Code.         }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. Based on  }
{  the Doom 3 GPL Source Code (id Software).                                   }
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
unit DelphiDoom.MathCore.Float.Curve.Arithmetic.VecX;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Float.Curve.Intf;

type
  /// <summary>
  ///   A value of a curve of vectors of any size: the floats of an <c>idVecX</c> as a value
  ///   (a copy, so that a curve owns its values; <c>TIdVecX</c> is a class and cannot be the
  ///   type argument of a curve)
  /// </summary>
  TIdVecXValue = TArray<Single>;

  /// <summary>
  ///   The arithmetic of a curve of vectors of any size (<c>idCurve&lt;idVecX&gt;</c>). The
  ///   operands of a sum or a difference must have the same size (the C++ asserts it):
  ///   <c>EArgumentException</c> otherwise; an empty value is a zero vector of any size (the
  ///   solver of the natural spline starts from default values, which in the C++ have no memory). The result has the size of the operands and the
  ///   dimension of a value is its length.
  /// </summary>
  TIdCurveVecXArithmetic = class(TInterfacedObject, IIdCurveArithmetic<TIdVecXValue>)
  public
    /// <summary>The sum ALeft + ARight</summary>
    function Add(const ALeft, ARight: TIdVecXValue): TIdVecXValue;
    /// <summary>The difference ALeft - ARight</summary>
    function Subtract(const ALeft, ARight: TIdVecXValue): TIdVecXValue;
    /// <summary>AValue scaled by AFactor</summary>
    function Multiply(const AValue: TIdVecXValue; const AFactor: Single): TIdVecXValue;
    /// <summary>AValue multiplied by the reciprocal of ADivisor</summary>
    function Divide(const AValue: TIdVecXValue; const ADivisor: Single): TIdVecXValue;
    /// <summary>The number of components of AValue</summary>
    function GetDimension(const AValue: TIdVecXValue): Integer;
    /// <summary>The component AIndex of AValue</summary>
    function GetComponent(const AValue: TIdVecXValue; const AIndex: Integer): Single;
    /// <summary>Sets the component AIndex of AValue to AComponent</summary>
    procedure SetComponent(var AValue: TIdVecXValue; const AIndex: Integer; const AComponent: Single);
  end;

implementation

uses
  System.SysUtils;

const
  SSizeMismatch = 'The vectors of a curve must have the same size';

{ TIdCurveVecXArithmetic }

function TIdCurveVecXArithmetic.Add(const ALeft, ARight: TIdVecXValue): TIdVecXValue;
var
  LIndex: Integer;
begin
  if Length(ALeft) = 0 then
    Exit(Copy(ARight));
  if Length(ARight) = 0 then
    Exit(Copy(ALeft));
  if Length(ALeft) <> Length(ARight) then
    raise EArgumentException.Create(SSizeMismatch);
  SetLength(Result, Length(ALeft));
  for LIndex := 0 to High(ALeft) do
  begin
    Result[LIndex] := ALeft[LIndex] + ARight[LIndex];
  end;
end;

function TIdCurveVecXArithmetic.Subtract(const ALeft, ARight: TIdVecXValue): TIdVecXValue;
var
  LIndex: Integer;
begin
  if Length(ARight) = 0 then
    Exit(Copy(ALeft));
  if (Length(ALeft) = 0) then
    Exit(Multiply(ARight, -1.0));
  if Length(ALeft) <> Length(ARight) then
    raise EArgumentException.Create(SSizeMismatch);
  SetLength(Result, Length(ALeft));
  for LIndex := 0 to High(ALeft) do
  begin
    Result[LIndex] := ALeft[LIndex] - ARight[LIndex];
  end;
end;

function TIdCurveVecXArithmetic.Multiply(const AValue: TIdVecXValue; const AFactor: Single): TIdVecXValue;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AValue));
  for LIndex := 0 to High(AValue) do
  begin
    Result[LIndex] := AValue[LIndex] * AFactor;
  end;
end;

function TIdCurveVecXArithmetic.Divide(const AValue: TIdVecXValue; const ADivisor: Single): TIdVecXValue;
var
  LIndex: Integer;
  LInverse: Single;
begin
  // idVecX::operator/( float ) multiplies by the reciprocal
  LInverse := 1.0 / ADivisor;
  SetLength(Result, Length(AValue));
  for LIndex := 0 to High(AValue) do
  begin
    Result[LIndex] := AValue[LIndex] * LInverse;
  end;
end;

function TIdCurveVecXArithmetic.GetDimension(const AValue: TIdVecXValue): Integer;
begin
  Result := Length(AValue);
end;

function TIdCurveVecXArithmetic.GetComponent(const AValue: TIdVecXValue; const AIndex: Integer): Single;
begin
  Result := AValue[AIndex];
end;

procedure TIdCurveVecXArithmetic.SetComponent(var AValue: TIdVecXValue; const AIndex: Integer;
  const AComponent: Single);
begin
  AValue[AIndex] := AComponent;
end;

end.
