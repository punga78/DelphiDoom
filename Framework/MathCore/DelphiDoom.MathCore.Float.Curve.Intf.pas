{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - arithmetic strategy of the curves   }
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
unit DelphiDoom.MathCore.Float.Curve.Intf;

{$Q-}
{$R-}

interface

type
  /// <summary>
  ///   The arithmetic a curve needs on its value type (the C++ template calls the operators of
  ///   <c>type</c>: <c>+</c>, <c>-</c>, <c>float *</c>, <c>/ float</c>, <c>GetDimension</c> and
  ///   <c>[]</c>). It is injected in the constructor of every curve; strategies exist for
  ///   Single, TIdVec2, TIdVec3 and TIdVec4. The division is a separate operation because the
  ///   vectors multiply by the reciprocal while a Single divides. Implementations must not change
  ///   their arguments.
  /// </summary>
  IIdCurveArithmetic<T> = interface
    /// <summary>ALeft + ARight</summary>
    function Add(const ALeft, ARight: T): T;
    /// <summary>ALeft - ARight</summary>
    function Subtract(const ALeft, ARight: T): T;
    /// <summary>AFactor * AValue</summary>
    function Multiply(const AValue: T; const AFactor: Single): T;
    /// <summary>AValue / ADivisor</summary>
    function Divide(const AValue: T; const ADivisor: Single): T;
    /// <summary>The number of components of a value (GetDimension)</summary>
    function GetDimension(const AValue: T): Integer;
    /// <summary>AValue[AIndex]</summary>
    function GetComponent(const AValue: T; const AIndex: Integer): Single;
    /// <summary>AValue[AIndex] = AComponent</summary>
    procedure SetComponent(var AValue: T; const AIndex: Integer; const AComponent: Single);
  end;

implementation

end.
