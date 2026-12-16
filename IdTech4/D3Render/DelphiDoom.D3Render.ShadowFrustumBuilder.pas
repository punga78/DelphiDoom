{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the shadow frustums of a light            }
{                                                                              }
{  Port of R_MakeShadowFrustums (tr_stencilshadow.cpp, the exact projection    }
{  of a point light and the projected light) of the Doom 3 GPL Source Code.   }
{  Copyright (C) 1999-2011 id                                                  }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public    }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ShadowFrustumBuilder;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Geometry.Types;

type
  /// <summary>The frustums the shadows of a light are projected in (R_MakeShadowFrustums)</summary>
  TD3ShadowFrustumBuilder = class sealed
  public
    /// <summary>
    ///   For a point light, one frustum for every side of its box that the center of projection sees: the side is
    ///   plane 4 and 5, the four planes through its edges and the center of projection are 0..3 (positive side in);
    ///   when the center is outside the box, an adjacent side plane is used where the center is behind it and the
    ///   frustum makes clipped planes. A projected light has none here: see <c>MakeProjected</c>
    /// </summary>
    class function Make(const AParms: TD3RenderLightParms;
      const AGlobalLightOrigin: TGeoVec3): TArray<TD3ShadowFrustum>; static;
    /// <summary>
    ///   For a projected light, one frustum: the six planes of its volume flipped so the positive side faces in,
    ///   with clipped planes (projected lights do not share frustums)
    /// </summary>
    class function MakeProjected(const AFrustum: array of TGeoPlane): TArray<TD3ShadowFrustum>; static;
  end;

implementation

const
  FACE_CORNERS: array[0..5, 0..3] of Integer = (
    (7, 5, 1, 3), // positive X side
    (4, 6, 2, 0), // negative X side
    (6, 7, 3, 2), // positive Y side
    (5, 4, 0, 1), // negative Y side
    (6, 4, 5, 7), // positive Z side
    (3, 1, 0, 2)); // negative Z side
  FACE_EDGE_ADJACENT: array[0..5, 0..3] of Integer = (
    (4, 4, 2, 2), // positive X side
    (7, 7, 1, 1), // negative X side
    (5, 5, 0, 0), // positive Y side
    (6, 6, 3, 3), // negative Y side
    (0, 0, 3, 3), // positive Z side
    (5, 5, 6, 6)); // negative Z side

{ TD3ShadowFrustumBuilder }

class function TD3ShadowFrustumBuilder.Make(const AParms: TD3RenderLightParms;
  const AGlobalLightOrigin: TGeoVec3): TArray<TD3ShadowFrustum>;
var
  LCenterOutside: Boolean;
  LCorners: array[0..7] of TGeoVec3;
  LTemp, LP1, LP2: TGeoVec3;
  LCorner, LAxis, LSide, LEdge, LCount: Integer;
  LBackPlane, LSidePlane: TGeoPlane;
  LFrustum: TD3ShadowFrustum;
  LDistance: Single;
begin
  Result := nil;
  if not AParms.PointLight then
    Exit;

  // if the light center of projection is outside the light bounds, we will need to build the planes a little
  // differently
  LCenterOutside := (Abs(AParms.LightCenter.X) > AParms.LightRadius.X) or
    (Abs(AParms.LightCenter.Y) > AParms.LightRadius.Y) or (Abs(AParms.LightCenter.Z) > AParms.LightRadius.Z);

  // make the corners
  for LCorner := 0 to 7 do
  begin
    for LAxis := 0 to 2 do
      if LCorner and (1 shl LAxis) <> 0 then
        LTemp[LAxis] := AParms.LightRadius[LAxis]
      else
        LTemp[LAxis] := -AParms.LightRadius[LAxis];
    // transform to global space
    LCorners[LCorner] := AParms.Origin + LTemp * AParms.Axis;
  end;

  SetLength(Result, 6);
  LCount := 0;
  for LSide := 0 to 5 do
  begin
    LFrustum := Default(TD3ShadowFrustum);
    // plane will have positive side inward
    LBackPlane.FromPoints(LCorners[FACE_CORNERS[LSide, 0]], LCorners[FACE_CORNERS[LSide, 1]],
      LCorners[FACE_CORNERS[LSide, 2]]);

    // if center of projection is on the wrong side, skip
    LDistance := LBackPlane.Distance(AGlobalLightOrigin);
    if LDistance < 0 then
      Continue;

    LFrustum.NumPlanes := 6;
    LFrustum.Planes[5] := LBackPlane;
    // we don't really need the extra plane
    LFrustum.Planes[4] := LBackPlane;

    // make planes with positive side facing inwards in light local coordinates
    for LEdge := 0 to 3 do
    begin
      LP1 := LCorners[FACE_CORNERS[LSide, LEdge]];
      LP2 := LCorners[FACE_CORNERS[LSide, (LEdge + 1) and 3]];

      // create a plane that goes through the center of projection
      LFrustum.Planes[LEdge].FromPoints(LP2, LP1, AGlobalLightOrigin);

      // see if we should use an adjacent plane instead
      if LCenterOutside then
      begin
        LSidePlane.FromPoints(LP2, LP1, LCorners[FACE_EDGE_ADJACENT[LSide, LEdge]]);
        LDistance := LSidePlane.Distance(AGlobalLightOrigin);
        // use this plane instead of the edged plane
        if LDistance < 0 then
          LFrustum.Planes[LEdge] := LSidePlane;
        // we can't guarantee a neighbor, so add sill planes at edge
        LFrustum.MakeClippedPlanes := True;
      end;
    end;
    Result[LCount] := LFrustum;
    Inc(LCount);
  end;
  SetLength(Result, LCount);
end;

class function TD3ShadowFrustumBuilder.MakeProjected(const AFrustum: array of TGeoPlane): TArray<TD3ShadowFrustum>;
var
  LIndex: Integer;
begin
  SetLength(Result, 1);
  Result[0] := Default(TD3ShadowFrustum);
  // flip the frustum planes so the positive side faces inward; it is important to clip against even the near
  // clip plane, because many projected lights that are faking area lights have their origin behind solid surfaces
  for LIndex := 0 to 5 do
  begin
    Result[0].Planes[LIndex].SetNormal(-AFrustum[LIndex].Normal);
    Result[0].Planes[LIndex].SetDist(-AFrustum[LIndex].Dist);
  end;
  Result[0].NumPlanes := 6;
  // any clipped edges right on the planes must have a sil plane created for them
  Result[0].MakeClippedPlanes := True;
end;

end.
