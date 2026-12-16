{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - screen rectangles from the view frustum   }
{                                                                              }
{  Port of R_ScreenRectFromViewFrustumBounds (tr_main.cpp) and of the point    }
{  light branch of R_CalcLightScissorRectangle (tr_light.cpp) of the Doom 3    }
{  GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media   }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightScissor;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Frustum, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   The screen rectangles of the frontend from the bounds of a projection in the view frustum (x is the depth,
  ///   y and z go from -1 to 1 across the frustum). The depth range of the rectangles is not computed
  ///   (r_useDepthBoundsTest): it stays 0..1
  /// </summary>
  TD3LightScissor = class sealed
  strict private
    class function FtoiFast(const AValue: Single): Integer; static;
  public
    /// <summary>R_ScreenRectFromViewFrustumBounds for a viewport</summary>
    class function ScreenRectFromViewFrustumBounds(const ABounds: TGeoBounds;
      const AViewport: TD3ScreenRect): TD3ScreenRect; static;
    /// <summary>
    ///   R_CalcLightScissorRectangle for a point light: the projection of the box of the light (its origin, radius
    ///   and axis) in the view frustum. A light without a volume gives the whole viewport
    /// </summary>
    class function CalcLightScissorRectangle(const ALight: TD3RenderLightLocal; const AViewFrustum: TGeoFrustum;
      const AViewport: TD3ScreenRect): TD3ScreenRect; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Box;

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

class function TD3LightScissor.CalcLightScissorRectangle(const ALight: TD3RenderLightLocal;
  const AViewFrustum: TGeoFrustum; const AViewport: TD3ScreenRect): TD3ScreenRect;
var
  LBounds: TGeoBounds;
begin
  if not ALight.HasVolume then
    Exit(TD3ScreenRect.Make(0, 0, AViewport.X2 - AViewport.X1 - 1, AViewport.Y2 - AViewport.Y1 - 1));
  AViewFrustum.ProjectionBounds(TGeoBox.Make(ALight.Parms.Origin, ALight.Parms.LightRadius, ALight.Parms.Axis),
    LBounds);
  Result := ScreenRectFromViewFrustumBounds(LBounds, AViewport);
end;

end.
