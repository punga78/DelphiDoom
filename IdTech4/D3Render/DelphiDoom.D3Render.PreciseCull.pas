{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the precise cull of a surface             }
{                                                                              }
{  Port of R_PreciseCullSurface (tr_subview.cpp) of the Doom 3 GPL Source      }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.PreciseCull;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ViewSetup;

type
  /// <summary>R_PreciseCullSurface: the visibility of a surface triangle by triangle (static methods)</summary>
  TD3PreciseCull = class sealed
  public
    /// <summary>
    ///   True when the surface is not seen: every vertex off the same side of the clip volume, or any triangle turned
    ///   away from the eye (the original returns at the first one), or nothing left of the triangles clipped by the
    ///   four side planes of the view. Otherwise ANdcBounds are the bounds of the clipped triangles in normalized
    ///   device coordinates. The vertexes are in the space of the model matrix (the point goes to the world, then
    ///   through the view and the projection: the original multiplies the two matrices first)
    /// </summary>
    class function CullSurface(const ASetup: TD3ViewSetup; const AModelMatrix: TD3Matrix4;
      const AVerts: TArray<TGeoVec3>; const AIndexes: TArray<Integer>; out ANdcBounds: TGeoBounds): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding, DelphiDoom.D3Render.Transform;

{ TD3PreciseCull }

class function TD3PreciseCull.CullSurface(const ASetup: TD3ViewSetup; const AModelMatrix: TD3Matrix4;
  const AVerts: TArray<TGeoVec3>; const AIndexes: TArray<Integer>; out ANdcBounds: TGeoBounds): Boolean;
var
  LPointOr, LPointAnd, LPointFlags: Cardinal;
  LIndex, LAxis, LPlane: Integer;
  LGlobal, LLocalView, LV1, LV2, LV3, LD1, LD2, LNormal, LDir: TGeoVec3;
  LEye, LClip: array[0..3] of Single;
  LModelView, LProjection: TD3Matrix4;
  LWinding: TGeoWinding;
begin
  LPointOr := 0;
  LPointAnd := not Cardinal(0);
  // get an exact bounds of the triangles for scissor cropping
  ANdcBounds.Clear;
  LModelView := ASetup.ModelViewMatrix;
  LProjection := ASetup.ProjectionMatrix;

  for LIndex := 0 to High(AVerts) do
  begin
    // R_TransformModelToClip
    LGlobal := TD3Transform.LocalPointToGlobal(AModelMatrix, AVerts[LIndex]);
    for LAxis := 0 to 3 do
      LEye[LAxis] := LGlobal.X * LModelView[LAxis + 0 * 4] + LGlobal.Y * LModelView[LAxis + 1 * 4] +
        LGlobal.Z * LModelView[LAxis + 2 * 4] + LModelView[LAxis + 3 * 4];
    for LAxis := 0 to 3 do
      LClip[LAxis] := LEye[0] * LProjection[LAxis + 0 * 4] + LEye[1] * LProjection[LAxis + 1 * 4] +
        LEye[2] * LProjection[LAxis + 2 * 4] + LEye[3] * LProjection[LAxis + 3 * 4];

    LPointFlags := 0;
    for LAxis := 0 to 2 do
      if LClip[LAxis] >= LClip[3] then
        LPointFlags := LPointFlags or (1 shl (LAxis * 2))
      else if LClip[LAxis] <= -LClip[3] then
        LPointFlags := LPointFlags or (1 shl (LAxis * 2 + 1));
    LPointAnd := LPointAnd and LPointFlags;
    LPointOr := LPointOr or LPointFlags;
  end;

  // trivially reject
  if LPointAnd <> 0 then
    Exit(True);

  // backface and frustum cull
  LLocalView := TD3Transform.GlobalPointToLocal(AModelMatrix, ASetup.View.ViewOrigin);
  LWinding := TGeoWinding.Create;
  try
    LIndex := 0;
    while LIndex + 2 < Length(AIndexes) do
    begin
      LV1 := AVerts[AIndexes[LIndex]];
      LV2 := AVerts[AIndexes[LIndex + 1]];
      LV3 := AVerts[AIndexes[LIndex + 2]];
      // we don't care that it isn't normalized, all we want is the sign
      LD1 := LV2 - LV1;
      LD2 := LV3 - LV1;
      LNormal := LD2.Cross(LD1);
      LDir := LV1 - LLocalView;
      if LNormal.Dot(LDir) >= 0 then
        Exit(True);

      // now find the exact screen bounds of the clipped triangle
      LWinding.Clear;
      LWinding.AddPoint(TD3Transform.LocalPointToGlobal(AModelMatrix, LV1));
      LWinding.AddPoint(TD3Transform.LocalPointToGlobal(AModelMatrix, LV2));
      LWinding.AddPoint(TD3Transform.LocalPointToGlobal(AModelMatrix, LV3));
      for LPlane := 0 to 3 do
        if not LWinding.ClipInPlace(-ASetup.FrustumPlanes[LPlane], 0.1) then
          Break;
      for LAxis := 0 to LWinding.NumPoints - 1 do
        ANdcBounds.AddPoint(ASetup.GlobalToNormalizedDeviceCoordinates(LWinding[LAxis]));
      Inc(LIndex, 3);
    end;
  finally
    LWinding.Free;
  end;

  // if we don't enclose any area, return
  Result := ANdcBounds.IsCleared;
end;

end.
