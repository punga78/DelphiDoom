{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - arithmetic of the curves for a      }
{  Single value                                                                }
{                                                                              }
{  Port of idCurve<float> (idlib\math\Curve.h) of the Doom 3 GPL Source Code.  }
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
unit DelphiDoom.MathCore.Float.Curve.Arithmetic.Scalar;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Float.Curve.Intf;

type
  /// <summary>
  ///   The arithmetic of a curve of Singles (<c>idCurve&lt;float&gt;</c>): one component. A Single
  ///   is divided, not multiplied by the reciprocal as the vectors are. The original cannot use
  ///   the arc length functions on a float curve (they need <c>GetDimension</c>); here they work.
  /// </summary>
  TIdCurveScalarArithmetic = class(TInterfacedObject, IIdCurveArithmetic<Single>)
  public
    /// <summary>The sum ALeft + ARight</summary>
    function Add(const ALeft, ARight: Single): Single;
    /// <summary>The difference ALeft - ARight</summary>
    function Subtract(const ALeft, ARight: Single): Single;
    /// <summary>AValue scaled by AFactor</summary>
    function Multiply(const AValue: Single; const AFactor: Single): Single;
    /// <summary>AValue divided by ADivisor</summary>
    function Divide(const AValue: Single; const ADivisor: Single): Single;
    /// <summary>The number of components of AValue</summary>
    function GetDimension(const AValue: Single): Integer;
    /// <summary>The component AIndex of AValue</summary>
    function GetComponent(const AValue: Single; const AIndex: Integer): Single;
    /// <summary>Sets the component AIndex of AValue to AComponent</summary>
    procedure SetComponent(var AValue: Single; const AIndex: Integer; const AComponent: Single);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Curve.Types;

{ TIdCurveScalarArithmetic }

function TIdCurveScalarArithmetic.Add(const ALeft, ARight: Single): Single;
begin
  Result := ALeft + ARight;
end;

function TIdCurveScalarArithmetic.Subtract(const ALeft, ARight: Single): Single;
begin
  Result := ALeft - ARight;
end;

function TIdCurveScalarArithmetic.Multiply(const AValue: Single; const AFactor: Single): Single;
begin
  Result := AFactor * AValue;
end;

function TIdCurveScalarArithmetic.Divide(const AValue: Single; const ADivisor: Single): Single;
begin
  Result := AValue / ADivisor;
end;

function TIdCurveScalarArithmetic.GetDimension(const AValue: Single): Integer;
begin
  Result := 1;
end;

function TIdCurveScalarArithmetic.GetComponent(const AValue: Single; const AIndex: Integer): Single;
begin
  if AIndex <> 0 then
    raise EIdCurveException.CreateFmt(SIdCurveComponentRange, [AIndex]);
  Result := AValue;
end;

procedure TIdCurveScalarArithmetic.SetComponent(var AValue: Single; const AIndex: Integer;
  const AComponent: Single);
begin
  if AIndex <> 0 then
    raise EIdCurveException.CreateFmt(SIdCurveComponentRange, [AIndex]);
  AValue := AComponent;
end;

end.
