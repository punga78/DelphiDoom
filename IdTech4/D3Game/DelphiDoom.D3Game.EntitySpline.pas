{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the spline of an entity                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::GetSpline).        }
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
unit DelphiDoom.D3Game.EntitySpline;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Curve.Spline, DelphiDoom.Scanner.IdDict;

type
  /// <summary>
  ///   idEntity::GetSpline: the curve of the first <c>curve_</c> key of an entity. The rest of the name is the kind of
  ///   the curve (<c>CatmullRomSpline</c>, <c>nubs</c>, <c>nurbs</c>, anything else a B-spline, without regard to case)
  ///   and the value its points: <c>4 ( x y z  x y z  ... )</c>, a knot every 100 milliseconds, clamped at the ends.
  /// </summary>
  TD3EntitySpline = class sealed
  strict private
    class function CreateCurve(const AKind: AnsiString): TIdCurveSpline<TIdVec3>; static;
    class procedure ReadPoints(const AValue: AnsiString; const ACurve: TIdCurveSpline<TIdVec3>); static;
  public
    /// <summary>
    ///   A new curve, which the caller frees; nil with no <c>curve_</c> key. A malformed value is an
    ///   <c>EIdLexerException</c>, the error of the lexer of the original.
    /// </summary>
    class function CreateFrom(const ASpawnArgs: TIdDict): TIdCurveSpline<TIdVec3>; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Types, DelphiDoom.IdLib.Text.Lexer, DelphiDoom.MathCore.Float.Curve.Types,
  DelphiDoom.MathCore.Float.Curve.BSpline, DelphiDoom.MathCore.Float.Curve.NonUniformBSpline,
  DelphiDoom.MathCore.Float.Curve.NURBS, DelphiDoom.MathCore.Float.Curve.CatmullRomSpline,
  DelphiDoom.MathCore.Float.Curve.Arithmetic.Vec3;

const
  CURVE_TAG: AnsiString = 'curve_';
  KNOT_MSEC = 100;
  SCatmullRom = 'CatmullRomSpline';
  SNubs = 'nubs';
  SNurbs = 'nurbs';

class function TD3EntitySpline.CreateCurve(const AKind: AnsiString): TIdCurveSpline<TIdVec3>;
begin
  if SameText(string(AKind), SCatmullRom) then
    Result := TIdCurveCatmullRomSpline<TIdVec3>.Create(TIdCurveVec3Arithmetic.Create)
  else if SameText(string(AKind), SNubs) then
    Result := TIdCurveNonUniformBSpline<TIdVec3>.Create(TIdCurveVec3Arithmetic.Create)
  else if SameText(string(AKind), SNurbs) then
    Result := TIdCurveNURBS<TIdVec3>.Create(TIdCurveVec3Arithmetic.Create)
  else
    Result := TIdCurveBSpline<TIdVec3>.Create(TIdCurveVec3Arithmetic.Create);
end;

class procedure TD3EntitySpline.ReadPoints(const AValue: AnsiString; const ACurve: TIdCurveSpline<TIdVec3>);
var
  LLexer: TIdLexer;
  LCount: Integer;
  LIndex: Integer;
  LPoint: TIdVec3;
begin
  LLexer := TIdLexer.Create(0);
  try
    LLexer.LoadMemory(AValue, CURVE_TAG);
    LCount := LLexer.ParseInt;
    LLexer.ExpectTokenString('(');
    for LIndex := 0 to LCount - 1 do
    begin
      LPoint.X := LLexer.ParseFloat;
      LPoint.Y := LLexer.ParseFloat;
      LPoint.Z := LLexer.ParseFloat;
      ACurve.AddValue(LIndex * KNOT_MSEC, LPoint);
    end;
    LLexer.ExpectTokenString(')');
  finally
    LLexer.Free;
  end;
end;

class function TD3EntitySpline.CreateFrom(const ASpawnArgs: TIdDict): TIdCurveSpline<TIdVec3>;
var
  LPair: TIdKeyValue;
  LIndex: Integer;
begin
  LIndex := ASpawnArgs.MatchPrefix(CURVE_TAG);
  if (LIndex < 0) or not ASpawnArgs.TryGetKeyVal(LIndex, LPair) then
    Exit(nil);
  Result := CreateCurve(Copy(LPair.Key, Length(CURVE_TAG) + 1, MaxInt));
  try
    Result.SetBoundaryType(TIdCurveBoundary.Clamped);
    ReadPoints(LPair.Value, Result);
  except
    Result.Free;
    raise;
  end;
end;

end.
