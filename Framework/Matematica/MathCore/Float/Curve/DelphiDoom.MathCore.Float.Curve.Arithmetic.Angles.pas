{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - arithmetic of the curves for a      }
{  TIdAngles value                                                             }
{                                                                              }
{  Port of the arithmetic that idExtrapolate<idAngles> and                     }
{  idInterpolateAccelDecelLinear<idAngles> (idlib\math\Extrapolate.h,          }
{  Interpolate.h) of the Doom 3 GPL Source Code do on an idAngles: component   }
{  by component, in Single.                                                    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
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
unit DelphiDoom.MathCore.Float.Curve.Arithmetic.Angles;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Curve.Intf;

type
  /// <summary>The arithmetic of a curve of Euler angles (<c>idExtrapolate&lt;idAngles&gt;</c>)</summary>
  TIdCurveAnglesArithmetic = class(TInterfacedObject, IIdCurveArithmetic<TIdAngles>)
  public
    /// <summary>The sum ALeft + ARight</summary>
    function Add(const ALeft, ARight: TIdAngles): TIdAngles;
    /// <summary>The difference ALeft - ARight</summary>
    function Subtract(const ALeft, ARight: TIdAngles): TIdAngles;
    /// <summary>AValue scaled by AFactor</summary>
    function Multiply(const AValue: TIdAngles; const AFactor: Single): TIdAngles;
    /// <summary>AValue multiplied by the reciprocal of ADivisor</summary>
    function Divide(const AValue: TIdAngles; const ADivisor: Single): TIdAngles;
    /// <summary>The number of components of AValue</summary>
    function GetDimension(const AValue: TIdAngles): Integer;
    /// <summary>The component AIndex of AValue</summary>
    function GetComponent(const AValue: TIdAngles; const AIndex: Integer): Single;
    /// <summary>Sets the component AIndex of AValue to AComponent</summary>
    procedure SetComponent(var AValue: TIdAngles; const AIndex: Integer; const AComponent: Single);
  end;

implementation

{ TIdCurveAnglesArithmetic }

function TIdCurveAnglesArithmetic.Add(const ALeft, ARight: TIdAngles): TIdAngles;
begin
  Result := ALeft + ARight;
end;

function TIdCurveAnglesArithmetic.Subtract(const ALeft, ARight: TIdAngles): TIdAngles;
begin
  Result := ALeft - ARight;
end;

function TIdCurveAnglesArithmetic.Multiply(const AValue: TIdAngles; const AFactor: Single): TIdAngles;
begin
  Result := AFactor * AValue;
end;

function TIdCurveAnglesArithmetic.Divide(const AValue: TIdAngles; const ADivisor: Single): TIdAngles;
begin
  Result := AValue / ADivisor;
end;

function TIdCurveAnglesArithmetic.GetDimension(const AValue: TIdAngles): Integer;
begin
  Result := 3;
end;

function TIdCurveAnglesArithmetic.GetComponent(const AValue: TIdAngles; const AIndex: Integer): Single;
begin
  Result := AValue[AIndex];
end;

procedure TIdCurveAnglesArithmetic.SetComponent(var AValue: TIdAngles; const AIndex: Integer;
  const AComponent: Single);
begin
  AValue[AIndex] := AComponent;
end;

end.
