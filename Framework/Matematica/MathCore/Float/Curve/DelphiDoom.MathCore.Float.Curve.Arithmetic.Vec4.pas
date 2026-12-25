{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - arithmetic of the curves for a      }
{  TIdVec4 value                                                               }
{                                                                              }
{  Port of idCurve<idVec4> (idlib\math\Curve.h) of the Doom 3 GPL Source       }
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
unit DelphiDoom.MathCore.Float.Curve.Arithmetic.Vec4;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Curve.Intf;

type
  /// <summary>The arithmetic of a curve of 4D vectors (<c>idCurve&lt;idVec4&gt;</c>)</summary>
  TIdCurveVec4Arithmetic = class(TInterfacedObject, IIdCurveArithmetic<TIdVec4>)
  public
    /// <summary>The sum ALeft + ARight</summary>
    function Add(const ALeft, ARight: TIdVec4): TIdVec4;
    /// <summary>The difference ALeft - ARight</summary>
    function Subtract(const ALeft, ARight: TIdVec4): TIdVec4;
    /// <summary>AValue scaled by AFactor</summary>
    function Multiply(const AValue: TIdVec4; const AFactor: Single): TIdVec4;
    /// <summary>AValue multiplied by the reciprocal of ADivisor</summary>
    function Divide(const AValue: TIdVec4; const ADivisor: Single): TIdVec4;
    /// <summary>The number of components of AValue</summary>
    function GetDimension(const AValue: TIdVec4): Integer;
    /// <summary>The component AIndex of AValue</summary>
    function GetComponent(const AValue: TIdVec4; const AIndex: Integer): Single;
    /// <summary>Sets the component AIndex of AValue to AComponent</summary>
    procedure SetComponent(var AValue: TIdVec4; const AIndex: Integer; const AComponent: Single);
  end;

implementation

{ TIdCurveVec4Arithmetic }

function TIdCurveVec4Arithmetic.Add(const ALeft, ARight: TIdVec4): TIdVec4;
begin
  Result := ALeft + ARight;
end;

function TIdCurveVec4Arithmetic.Subtract(const ALeft, ARight: TIdVec4): TIdVec4;
begin
  Result := ALeft - ARight;
end;

function TIdCurveVec4Arithmetic.Multiply(const AValue: TIdVec4; const AFactor: Single): TIdVec4;
begin
  Result := AFactor * AValue;
end;

function TIdCurveVec4Arithmetic.Divide(const AValue: TIdVec4; const ADivisor: Single): TIdVec4;
begin
  Result := AValue / ADivisor;
end;

function TIdCurveVec4Arithmetic.GetDimension(const AValue: TIdVec4): Integer;
begin
  Result := 4;
end;

function TIdCurveVec4Arithmetic.GetComponent(const AValue: TIdVec4; const AIndex: Integer): Single;
begin
  Result := AValue[AIndex];
end;

procedure TIdCurveVec4Arithmetic.SetComponent(var AValue: TIdVec4; const AIndex: Integer;
  const AComponent: Single);
begin
  AValue[AIndex] := AComponent;
end;

end.
