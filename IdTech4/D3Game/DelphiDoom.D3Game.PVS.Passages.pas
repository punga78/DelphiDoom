{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the boundary planes of a PVS passage      }
{                                                                              }
{  Port of Doom 3 (id Software): game\Pvs.cpp (idPVS::AddPassageBoundaries).   }
{  Based on the Doom 3 GPL Source Code.                                        }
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
unit DelphiDoom.D3Game.PVS.Passages;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding;

type
  /// <summary>The planes that bound what can be seen from one portal through another</summary>
  TD3PVSPassageBoundaries = class sealed
  public
    /// <summary>
    ///   idPVS::AddPassageBoundaries: adds to <c>ABounds</c> (from <c>ANumBounds</c>) the separating planes between
    ///   the source winding and the pass winding, flipped when <c>AFlipClip</c>. Returns false when the array is full
    ///   (the original warns "max passage boundaries.")
    /// </summary>
    class function Add(const ASource, APass: TGeoWinding; const AFlipClip: Boolean; var ABounds: TArray<TGeoPlane>;
      var ANumBounds: Integer; const AMaxBounds: Integer): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Types;

class function TD3PVSPassageBoundaries.Add(const ASource, APass: TGeoWinding; const AFlipClip: Boolean;
  var ABounds: TArray<TGeoPlane>; var ANumBounds: Integer; const AMaxBounds: Integer): Boolean;
var
  LI, LJ, LK, LL: Integer;
  LV1, LV2, LNormal: TGeoVec3;
  LD, LDist: Single;
  LFlipTest, LFront: Boolean;
  LPlane: TGeoPlane;
begin
  Result := True;
  // check all combinations
  for LI := 0 to ASource.NumPoints - 1 do
  begin
    LL := (LI + 1) mod ASource.NumPoints;
    LV1 := ASource[LL] - ASource[LI];

    // find a vertex of pass that makes a plane that puts all of the vertices of pass on the front side and all of
    // the vertices of source on the back side
    for LJ := 0 to APass.NumPoints - 1 do
    begin
      LV2 := APass[LJ] - ASource[LI];
      LNormal := LV1.Cross(LV2);
      if LNormal.NormalizeSelf < 0.01 then
        Continue;
      LDist := LNormal.Dot(APass[LJ]);

      // find out which side of the generated separating plane has the source portal
      LFlipTest := False;
      LK := 0;
      while LK < ASource.NumPoints do
      begin
        if (LK <> LI) and (LK <> LL) then
        begin
          LD := ASource[LK].Dot(LNormal) - LDist;
          if LD < -ON_EPSILON then
          begin
            LFlipTest := False;
            Break;
          end
          else if LD > ON_EPSILON then
          begin
            LFlipTest := True;
            Break;
          end;
        end;
        Inc(LK);
      end;
      // planar with the source portal
      if LK = ASource.NumPoints then
        Continue;

      // flip the normal if the source portal is backwards
      if LFlipTest then
      begin
        LNormal := -LNormal;
        LDist := -LDist;
      end;

      // if all of the pass portal points are now on the positive side, this is the separating plane
      LFront := False;
      LK := 0;
      while LK < APass.NumPoints do
      begin
        if LK <> LJ then
        begin
          LD := APass[LK].Dot(LNormal) - LDist;
          if LD < -ON_EPSILON then
            Break
          else if LD > ON_EPSILON then
            LFront := True;
        end;
        Inc(LK);
      end;
      // points on the negative side: not a separating plane
      if LK < APass.NumPoints then
        Continue;
      // planar with the separating plane
      if not LFront then
        Continue;

      // flip the normal if we want the back side
      LPlane := Default(TGeoPlane);
      if AFlipClip then
      begin
        LPlane.SetNormal(-LNormal);
        LPlane.SetDist(-LDist);
      end
      else
      begin
        LPlane.SetNormal(LNormal);
        LPlane.SetDist(LDist);
      end;

      // check if the plane is already a passage boundary
      LK := 0;
      while LK < ANumBounds do
      begin
        if LPlane.Compare(ABounds[LK], 0.001, 0.01) then
          Break;
        Inc(LK);
      end;
      if LK < ANumBounds then
        Break;

      if ANumBounds >= AMaxBounds then
      begin
        Result := False;
        Break;
      end;
      ABounds[ANumBounds] := LPlane;
      Inc(ANumBounds);
      Break;
    end;
  end;
end;

end.
