{******************************************************************************}
{                                                                              }
{  DelphiDoom: geometry library - the mass properties of a trace model         }
{                                                                              }
{  Port of idTraceModel::GetMassProperties and of the integrals it uses        }
{  (ProjectionIntegrals, PolygonIntegrals, VolumeIntegrals) of the Doom 3 GPL  }
{  Source Code (idlib\geometry\TraceModel.cpp).                                }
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
unit DelphiDoom.Geometry.TraceModel.Mass;

{$I DelphiDoom.Geometry.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.TraceModel;

type
  /// <summary>Mass, center of mass and inertia tensor (about the center of mass) of a trace model</summary>
  TTraceModelMassProperties = record
    Mass: Single;
    CenterOfMass: TIdVec3;
    InertiaTensor: TIdMat3;
  end;

  /// <summary>The volume integrals of a trace model (B. Mirtich's method, as idTraceModel does it)</summary>
  // stile-ok: S05 il record e' il risultato dell'unica classe
  TTraceModelMass = class sealed
  strict private
    type
      TProjectionIntegrals = record
        P1: Single;
        Pa, Pb: Single;
        Paa, Pab, Pbb: Single;
        Paaa, Paab, Pabb, Pbbb: Single;
      end;

      TPolygonIntegrals = record
        Fa, Fb, Fc: Single;
        Faa, Fbb, Fcc: Single;
        Faaa, Fbbb, Fccc: Single;
        Faab, Fbbc, Fcca: Single;
      end;

      TVolumeIntegrals = record
        T0: Single;
        T1: TIdVec3;
        T2: TIdVec3;
        TP: TIdVec3;
      end;
    class procedure ProjectionIntegrals(const AModel: TTraceModel; const APoly, AAxisA, AAxisB: Integer;
      out AResult: TProjectionIntegrals); static;
    class procedure PolygonIntegrals(const AModel: TTraceModel; const APoly, AAxisA, AAxisB, AAxisC: Integer;
      out AResult: TPolygonIntegrals); static;
    class procedure VolumeIntegrals(const AModel: TTraceModel; out AResult: TVolumeIntegrals); static;
  public
    /// <summary>
    ///   idTraceModel::GetMassProperties. A polygon gets a thickness of 1 first; a model with no volume has mass 1,
    ///   its center at the origin and the identity as inertia tensor
    /// </summary>
    class function Compute(const AModel: TTraceModel; const ADensity: Single): TTraceModelMassProperties; static;
  end;

implementation

const
  ONE_HALF: Single = 0.5;
  ONE_THIRD: Single = 1.0 / 3.0;
  ONE_SIXTH: Single = 1.0 / 6.0;
  ONE_TWELFTH: Single = 1.0 / 12.0;
  ONE_TWENTIETH: Single = 1.0 / 20.0;
  ONE_TWENTY_FOURTH: Single = 1.0 / 24.0;
  ONE_SIXTIETH: Single = 1.0 / 60.0;
  // the original divides 1 by a negative number for these: the same values with the sign changed
  MINUS_ONE_SIXTH: Single = 1.0 / -6.0;
  MINUS_ONE_TWELFTH: Single = 1.0 / -12.0;
  MINUS_ONE_TWENTIETH: Single = 1.0 / -20.0;
  MINUS_ONE_SIXTIETH: Single = 1.0 / -60.0;

class procedure TTraceModelMass.ProjectionIntegrals(const AModel: TTraceModel; const APoly, AAxisA, AAxisB: Integer;
  out AResult: TProjectionIntegrals);
var
  LIndex: Integer;
  LEdgeNum: Integer;
  LFirst, LSecond: TIdVec3;
  A0, A1, DA: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  B0, B1, DB: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  A0_2, A0_3, A0_4, B0_2, B0_3, B0_4: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  A1_2, A1_3, B1_2, B1_3: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  C1, Ca, Caa, Caaa, Cb, Cbb, Cbbb: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  Cab, Kab, Caab, Kaab, Cabb, Kabb: Single; // stile-ok: S09 nomi delle formule di idTraceModel
begin
  AResult := Default(TProjectionIntegrals);
  for LIndex := 0 to AModel.Polys[APoly].NumEdges - 1 do
  begin
    LEdgeNum := AModel.Polys[APoly].Edges[LIndex];
    LFirst := AModel.Verts[AModel.Edges[Abs(LEdgeNum)].V[Ord(LEdgeNum < 0)]];
    LSecond := AModel.Verts[AModel.Edges[Abs(LEdgeNum)].V[Ord(LEdgeNum > 0)]];
    A0 := LFirst[AAxisA];
    B0 := LFirst[AAxisB];
    A1 := LSecond[AAxisA];
    B1 := LSecond[AAxisB];
    DA := A1 - A0;
    DB := B1 - B0;
    A0_2 := A0 * A0;
    A0_3 := A0_2 * A0;
    A0_4 := A0_3 * A0;
    B0_2 := B0 * B0;
    B0_3 := B0_2 * B0;
    B0_4 := B0_3 * B0;
    A1_2 := A1 * A1;
    A1_3 := A1_2 * A1;
    B1_2 := B1 * B1;
    B1_3 := B1_2 * B1;

    C1 := A1 + A0;
    Ca := A1 * C1 + A0_2;
    Caa := A1 * Ca + A0_3;
    Caaa := A1 * Caa + A0_4;
    Cb := B1 * (B1 + B0) + B0_2;
    Cbb := B1 * Cb + B0_3;
    Cbbb := B1 * Cbb + B0_4;
    Cab := 3 * A1_2 + 2 * A1 * A0 + A0_2;
    Kab := A1_2 + 2 * A1 * A0 + 3 * A0_2;
    Caab := A0 * Cab + 4 * A1_3;
    Kaab := A1 * Kab + 4 * A0_3;
    Cabb := 4 * B1_3 + 3 * B1_2 * B0 + 2 * B1 * B0_2 + B0_3;
    Kabb := B1_3 + 2 * B1_2 * B0 + 3 * B1 * B0_2 + 4 * B0_3;

    AResult.P1 := AResult.P1 + DB * C1;
    AResult.Pa := AResult.Pa + DB * Ca;
    AResult.Paa := AResult.Paa + DB * Caa;
    AResult.Paaa := AResult.Paaa + DB * Caaa;
    AResult.Pb := AResult.Pb + DA * Cb;
    AResult.Pbb := AResult.Pbb + DA * Cbb;
    AResult.Pbbb := AResult.Pbbb + DA * Cbbb;
    AResult.Pab := AResult.Pab + DB * (B1 * Cab + B0 * Kab);
    AResult.Paab := AResult.Paab + DB * (B1 * Caab + B0 * Kaab);
    AResult.Pabb := AResult.Pabb + DA * (A1 * Cabb + A0 * Kabb);
  end;

  AResult.P1 := AResult.P1 * ONE_HALF;
  AResult.Pa := AResult.Pa * ONE_SIXTH;
  AResult.Paa := AResult.Paa * ONE_TWELFTH;
  AResult.Paaa := AResult.Paaa * ONE_TWENTIETH;
  AResult.Pb := AResult.Pb * MINUS_ONE_SIXTH;
  AResult.Pbb := AResult.Pbb * MINUS_ONE_TWELFTH;
  AResult.Pbbb := AResult.Pbbb * MINUS_ONE_TWENTIETH;
  AResult.Pab := AResult.Pab * ONE_TWENTY_FOURTH;
  AResult.Paab := AResult.Paab * ONE_SIXTIETH;
  AResult.Pabb := AResult.Pabb * MINUS_ONE_SIXTIETH;
end;

class procedure TTraceModelMass.PolygonIntegrals(const AModel: TTraceModel; const APoly, AAxisA, AAxisB,
  AAxisC: Integer; out AResult: TPolygonIntegrals);
var
  LProjection: TProjectionIntegrals;
  LNormal: TIdVec3;
  LW, K1, K2, K3, K4: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  NA, NB: Single; // stile-ok: S09 nomi delle formule di idTraceModel
begin
  ProjectionIntegrals(AModel, APoly, AAxisA, AAxisB, LProjection);

  LNormal := AModel.Polys[APoly].Normal;
  LW := -AModel.Polys[APoly].Dist;
  K1 := 1 / LNormal[AAxisC];
  K2 := K1 * K1;
  K3 := K2 * K1;
  K4 := K3 * K1;
  NA := LNormal[AAxisA];
  NB := LNormal[AAxisB];

  AResult.Fa := K1 * LProjection.Pa;
  AResult.Fb := K1 * LProjection.Pb;
  AResult.Fc := -K2 * (NA * LProjection.Pa + NB * LProjection.Pb + LW * LProjection.P1);

  AResult.Faa := K1 * LProjection.Paa;
  AResult.Fbb := K1 * LProjection.Pbb;
  AResult.Fcc := K3 * (NA * NA * LProjection.Paa + 2 * NA * NB * LProjection.Pab + NB * NB * LProjection.Pbb +
    LW * (2 * (NA * LProjection.Pa + NB * LProjection.Pb) + LW * LProjection.P1));

  AResult.Faaa := K1 * LProjection.Paaa;
  AResult.Fbbb := K1 * LProjection.Pbbb;
  AResult.Fccc := -K4 * (NA * NA * NA * LProjection.Paaa + 3 * (NA * NA) * NB * LProjection.Paab +
    3 * NA * (NB * NB) * LProjection.Pabb + NB * NB * NB * LProjection.Pbbb +
    3 * LW * (NA * NA * LProjection.Paa + 2 * NA * NB * LProjection.Pab + NB * NB * LProjection.Pbb) +
    LW * LW * (3 * (NA * LProjection.Pa + NB * LProjection.Pb) + LW * LProjection.P1));

  AResult.Faab := K1 * LProjection.Paab;
  AResult.Fbbc := -K2 * (NA * LProjection.Pabb + NB * LProjection.Pbbb + LW * LProjection.Pbb);
  AResult.Fcca := K3 * (NA * NA * LProjection.Paaa + 2 * NA * NB * LProjection.Paab + NB * NB * LProjection.Pabb +
    LW * (2 * (NA * LProjection.Paa + NB * LProjection.Pab) + LW * LProjection.Pa));
end;

class procedure TTraceModelMass.VolumeIntegrals(const AModel: TTraceModel; out AResult: TVolumeIntegrals);
var
  LPolygon: TPolygonIntegrals; // stile-ok: S09 nomi delle formule di idTraceModel
  LIndex, A, B, C: Integer; // stile-ok: S09 nomi delle formule di idTraceModel
  NX, NY, NZ, LFirstMoment: Single; // stile-ok: S09 nomi delle formule di idTraceModel
  LNormal: TIdVec3;
begin
  AResult := Default(TVolumeIntegrals);
  for LIndex := 0 to AModel.NumPolys - 1 do
  begin
    LNormal := AModel.Polys[LIndex].Normal;
    NX := Abs(LNormal.X);
    NY := Abs(LNormal.Y);
    NZ := Abs(LNormal.Z);
    if (NX > NY) and (NX > NZ) then
      C := 0
    else if NY > NZ then
      C := 1
    else
      C := 2;
    A := (C + 1) mod 3;
    B := (A + 1) mod 3;

    PolygonIntegrals(AModel, LIndex, A, B, C, LPolygon);

    if A = 0 then
      LFirstMoment := LPolygon.Fa
    else if B = 0 then
      LFirstMoment := LPolygon.Fb
    else
      LFirstMoment := LPolygon.Fc;
    AResult.T0 := AResult.T0 + LNormal.X * LFirstMoment;

    AResult.T1[A] := AResult.T1[A] + LNormal[A] * LPolygon.Faa;
    AResult.T1[B] := AResult.T1[B] + LNormal[B] * LPolygon.Fbb;
    AResult.T1[C] := AResult.T1[C] + LNormal[C] * LPolygon.Fcc;
    AResult.T2[A] := AResult.T2[A] + LNormal[A] * LPolygon.Faaa;
    AResult.T2[B] := AResult.T2[B] + LNormal[B] * LPolygon.Fbbb;
    AResult.T2[C] := AResult.T2[C] + LNormal[C] * LPolygon.Fccc;
    AResult.TP[A] := AResult.TP[A] + LNormal[A] * LPolygon.Faab;
    AResult.TP[B] := AResult.TP[B] + LNormal[B] * LPolygon.Fbbc;
    AResult.TP[C] := AResult.TP[C] + LNormal[C] * LPolygon.Fcca;
  end;

  AResult.T1 := AResult.T1 * ONE_HALF;
  AResult.T2 := AResult.T2 * ONE_THIRD;
  AResult.TP := AResult.TP * ONE_HALF;
end;

class function TTraceModelMass.Compute(const AModel: TTraceModel; const ADensity: Single): TTraceModelMassProperties;
var
  LVolume: TTraceModel;
  LIntegrals: TVolumeIntegrals;
  LCenter: TIdVec3;
  LInverseVolume: Single;
  XX, YY, ZZ, XY, YZ, ZX: Single; // stile-ok: S09 nomi delle formule di idTraceModel
begin
  // a polygon trace model gets a thickness first
  if AModel.Kind = tmkPolygon then
  begin
    LVolume := TTraceModel.Create;
    try
      AModel.VolumeFromPolygon(LVolume, 1.0);
      Exit(Compute(LVolume, ADensity));
    finally
      LVolume.Free;
    end;
  end;

  VolumeIntegrals(AModel, LIntegrals);

  // if no volume
  if LIntegrals.T0 = 0 then
  begin
    Result.Mass := 1.0;
    Result.CenterOfMass := TIdVec3.Create(0, 0, 0);
    Result.InertiaTensor := TIdMat3.Identity;
    Exit;
  end;

  Result.Mass := ADensity * LIntegrals.T0;
  // idVec3::operator/ multiplies by the inverse
  LInverseVolume := 1.0 / LIntegrals.T0;
  LCenter := LIntegrals.T1 * LInverseVolume;
  Result.CenterOfMass := LCenter;

  XX := ADensity * (LIntegrals.T2.Y + LIntegrals.T2.Z);
  YY := ADensity * (LIntegrals.T2.Z + LIntegrals.T2.X);
  ZZ := ADensity * (LIntegrals.T2.X + LIntegrals.T2.Y);
  XY := -ADensity * LIntegrals.TP.X;
  YZ := -ADensity * LIntegrals.TP.Y;
  ZX := -ADensity * LIntegrals.TP.Z;
  // translate the inertia tensor to the center of mass
  XX := XX - Result.Mass * (LCenter.Y * LCenter.Y + LCenter.Z * LCenter.Z);
  YY := YY - Result.Mass * (LCenter.Z * LCenter.Z + LCenter.X * LCenter.X);
  ZZ := ZZ - Result.Mass * (LCenter.X * LCenter.X + LCenter.Y * LCenter.Y);
  XY := XY + Result.Mass * LCenter.X * LCenter.Y;
  YZ := YZ + Result.Mass * LCenter.Y * LCenter.Z;
  ZX := ZX + Result.Mass * LCenter.Z * LCenter.X;

  Result.InertiaTensor := TIdMat3.Create(XX, XY, ZX, XY, YY, YZ, ZX, YZ, ZZ);
end;

end.
