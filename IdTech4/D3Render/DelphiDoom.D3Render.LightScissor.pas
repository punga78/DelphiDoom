{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - screen rectangles from the view frustum   }
{                                                                              }
{  Port of R_ScreenRectFromViewFrustumBounds (tr_main.cpp),                    }
{  R_CalcLightScissorRectangle and R_ClippedLightScissorRectangle             }
{  (tr_light.cpp) of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id   }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public    }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightScissor;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Frustum, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.ViewSetup;

type
  /// <summary>
  ///   The screen rectangles of the frontend from the bounds of a projection in the view frustum (x is the depth,
  ///   y and z go from -1 to 1 across the frustum) or from the volume of a light. The depth range of the rectangles
  ///   is not computed (r_useDepthBoundsTest): it stays 0..1. Cvars at their defaults: r_useClippedLightScissors 1
  /// </summary>
  TD3LightScissor = class sealed
  strict private
    class function FtoiFast(const AValue: Single): Integer; static;
    class procedure AddWindowPoint(var ARect: TD3ScreenRect; const ASetup: TD3ViewSetup;
      const AClip: array of Single); static;
    class procedure TransformModelToClip(const ASetup: TD3ViewSetup; const APoint: TGeoVec3;
      out AClip: array of Single); static;
  public
    /// <summary>R_ScreenRectFromViewFrustumBounds for a viewport</summary>
    class function ScreenRectFromViewFrustumBounds(const ABounds: TGeoBounds;
      const AViewport: TD3ScreenRect): TD3ScreenRect; static;
    /// <summary>
    ///   R_CalcLightScissorRectangle: for a point light the projection of its box (origin, radius, axis) in the view
    ///   frustum; for a projected light the vertices of its volume on the screen, or, when one is near clipped, its
    ///   back faces clipped to the view (R_ClippedLightScissorRectangle). A light without a volume gives the
    ///   whole viewport
    /// </summary>
    class function CalcLightScissorRectangle(const ALight: TD3RenderLightLocal; const ASetup: TD3ViewSetup;
      const AViewFrustum: TGeoFrustum): TD3ScreenRect; static;
    /// <summary>
    ///   R_ClippedLightScissorRectangle: the faces of the volume that look away from the eye, clipped to the five
    ///   planes of the view, on the screen, one pixel wider on each side
    /// </summary>
    class function ClippedLightScissorRectangle(const ALight: TD3RenderLightLocal;
      const ASetup: TD3ViewSetup): TD3ScreenRect; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Winding, DelphiDoom.Geometry.Box;

const
  // a vertex this close to the eye plane (clip w) is near clipped
  NEAR_CLIP_W: Single = 1;
  MIN_CLIP_W: Single = 0.01;

{ TD3LightScissor }

class function TD3LightScissor.FtoiFast(const AValue: Single): Integer;
begin
  // the conversion of the x87 rounds to the nearest; out of range it gives the "integer indefinite" value
  if (AValue >= 2147483647.0) or (AValue <= -2147483648.0) or (AValue <> AValue) then
    Exit(Low(Integer));
  Result := Round(AValue);
end;

class function TD3LightScissor.ScreenRectFromViewFrustumBounds(const ABounds: TGeoBounds;
  const AViewport: TD3ScreenRect): TD3ScreenRect;
var
  LWidth, LHeight: Single;
begin
  LWidth := AViewport.X2 - AViewport.X1;
  LHeight := AViewport.Y2 - AViewport.Y1;
  Result := TD3ScreenRect.Make(0, 0, 0, 0);
  // the fields are shorts: the integer is cut to 16 bits as in the original
  Result.X1 := SmallInt(FtoiFast(0.5 * (1.0 - ABounds.Maxs.Y) * LWidth));
  Result.X2 := SmallInt(FtoiFast(0.5 * (1.0 - ABounds.Mins.Y) * LWidth));
  Result.Y1 := SmallInt(FtoiFast(0.5 * (1.0 + ABounds.Mins.Z) * LHeight));
  Result.Y2 := SmallInt(FtoiFast(0.5 * (1.0 + ABounds.Maxs.Z) * LHeight));
end;

class procedure TD3LightScissor.TransformModelToClip(const ASetup: TD3ViewSetup; const APoint: TGeoVec3;
  out AClip: array of Single);
var
  LEye: array[0..3] of Single;
  LIndex: Integer;
  LModelView, LProjection: TD3Matrix4;
begin
  // R_TransformModelToClip with the world space of the view
  LModelView := ASetup.ModelViewMatrix;
  LProjection := ASetup.ProjectionMatrix;
  for LIndex := 0 to 3 do
    LEye[LIndex] := APoint.X * LModelView[LIndex + 0 * 4] + APoint.Y * LModelView[LIndex + 1 * 4] +
      APoint.Z * LModelView[LIndex + 2 * 4] + 1 * LModelView[LIndex + 3 * 4];
  for LIndex := 0 to 3 do
    AClip[LIndex] := LEye[0] * LProjection[LIndex + 0 * 4] + LEye[1] * LProjection[LIndex + 1 * 4] +
      LEye[2] * LProjection[LIndex + 2 * 4] + LEye[3] * LProjection[LIndex + 3 * 4];
end;

class procedure TD3LightScissor.AddWindowPoint(var ARect: TD3ScreenRect; const ASetup: TD3ViewSetup;
  const AClip: array of Single);
var
  LNdcX, LNdcY, LWindowX, LWindowY: Single;
  LViewport, LScissor: TD3ScreenRect;
begin
  // R_TransformClipToDevice
  LNdcX := AClip[0] / AClip[3];
  LNdcY := AClip[1] / AClip[3];
  LViewport := ASetup.View.Viewport;
  LScissor := ASetup.Scissor;
  LWindowX := 0.5 * (1.0 + LNdcX) * (LViewport.X2 - LViewport.X1);
  LWindowY := 0.5 * (1.0 + LNdcY) * (LViewport.Y2 - LViewport.Y1);
  if LWindowX > LScissor.X2 then
    LWindowX := LScissor.X2
  else if LWindowX < LScissor.X1 then
    LWindowX := LScissor.X1;
  if LWindowY > LScissor.Y2 then
    LWindowY := LScissor.Y2
  else if LWindowY < LScissor.Y1 then
    LWindowY := LScissor.Y1;
  ARect.AddPoint(LWindowX, LWindowY);
end;

class function TD3LightScissor.ClippedLightScissorRectangle(const ALight: TD3RenderLightLocal;
  const ASetup: TD3ViewSetup): TD3ScreenRect;
var
  LSide, LPlane, LPoint: Integer;
  LWinding: TGeoWinding;
  LClip: array[0..3] of Single;
begin
  Result.Clear;
  for LSide := 0 to 5 do
  begin
    // projected lights may have one of the frustums degenerated
    if not Assigned(ALight.FrustumWindings[LSide]) then
      Continue;
    // the light frustum planes face out from the light, so the planes that have the view origin on the negative
    // side will be the "back" faces of the light, which must have some fragment inside the portal stack to be
    // visible
    if ALight.FrustumPlanes[LSide].Distance(ASetup.View.ViewOrigin) >= 0 then
      Continue;
    LWinding := ALight.FrustumWindings[LSide].Copy;
    try
      // now check the winding against each of the frustum planes
      for LPlane := 0 to 4 do
        if not LWinding.ClipInPlace(-ASetup.FrustumPlanes[LPlane]) then
          Break;
      // project these points to the screen and add to bounds
      for LPoint := 0 to LWinding.NumPoints - 1 do
      begin
        TransformModelToClip(ASetup, LWinding[LPoint], LClip);
        if LClip[3] <= MIN_CLIP_W then
          LClip[3] := MIN_CLIP_W;
        AddWindowPoint(Result, ASetup, LClip);
      end;
    finally
      LWinding.Free;
    end;
  end;
  // add the fudge boundary
  Result.Expand;
end;

class function TD3LightScissor.CalcLightScissorRectangle(const ALight: TD3RenderLightLocal;
  const ASetup: TD3ViewSetup; const AViewFrustum: TGeoFrustum): TD3ScreenRect;
var
  LBounds: TGeoBounds;
  LViewport: TD3ScreenRect;
  LVerts: TArray<TGeoVec3>;
  LIndex: Integer;
  LClip: array[0..3] of Single;
begin
  LViewport := ASetup.View.Viewport;
  if not ALight.HasVolume then
    Exit(TD3ScreenRect.Make(0, 0, LViewport.X2 - LViewport.X1 - 1, LViewport.Y2 - LViewport.Y1 - 1));
  if ALight.Parms.PointLight then
  begin
    AViewFrustum.ProjectionBounds(TGeoBox.Make(ALight.Parms.Origin, ALight.Parms.LightRadius, ALight.Parms.Axis),
      LBounds);
    Exit(ScreenRectFromViewFrustumBounds(LBounds, LViewport));
  end;

  Result.Clear;
  LVerts := ALight.FrustumVerts;
  for LIndex := 0 to High(LVerts) do
  begin
    TransformModelToClip(ASetup, LVerts[LIndex], LClip);
    // if it is near clipped, clip the winding polygons to the view frustum (r_useClippedLightScissors 1)
    if LClip[3] <= NEAR_CLIP_W then
      Exit(ClippedLightScissorRectangle(ALight, ASetup));
    AddWindowPoint(Result, ASetup, LClip);
  end;
  // add the fudge boundary
  Result.Expand;
end;

end.
