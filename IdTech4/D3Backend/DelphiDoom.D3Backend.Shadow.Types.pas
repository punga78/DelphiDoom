{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the shadows that the backend draws             }
{                                                                              }
{  Port of the parts of srfTriangles_t, drawSurf_t and viewLight_t             }
{  (tr_local.h, Model.h) that RB_ARB2_DrawInteractions, RB_StencilShadowPass   }
{  and RB_T_Shadow read, and of their constants, of the Doom 3 GPL Source      }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Shadow.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Render.ScreenRect;

const
  /// <summary>No shadow cache (tri->shadowCache NULL): the surface is skipped after the light origin</summary>
  D3_NO_SHADOW_CACHE = 0;
  /// <summary>SizeOf(shadowCache_t): an idVec4, the stride of the vertex array of a shadow volume</summary>
  D3_SHADOW_CACHE_VERTEX_SIZE = 16;
  /// <summary>SHADOW_CAP_INFINITE (Model.h): the turbo shadows, projected to infinity</summary>
  D3_SHADOW_CAP_INFINITE = 64;
  /// <summary>VPROG_STENCIL_SHADOW (program_t): the name of the vertex program of the shadows</summary>
  D3_VPROG_STENCIL_SHADOW = 5;
  /// <summary>PP_LIGHT_ORIGIN: the program parameter of the light origin in the space of the surface</summary>
  D3_PP_LIGHT_ORIGIN = 4;
  /// <summary>INSIDE_LIGHT_FRUSTUM_SLOP (tr_light.cpp): the view sees a shadow plane closer than this</summary>
  D3_INSIDE_LIGHT_FRUSTUM_SLOP = 32;
  /// <summary>viewSeesShadowPlaneBits of a light the view is inside of (never read in that case)</summary>
  D3_ALL_SHADOW_PLANE_BITS = 63;

type
  /// <summary>
  ///   shadowCache_t: a vertex of a shadow volume, an idVec4 of 16 bytes (W 1 on the surface, 0 projected to
  ///   infinity by the vertex program), the same at 32 and 64 bit
  /// </summary>
  TD3ShadowCacheVertex = packed record
    X: Single;
    Y: Single;
    Z: Single;
    W: Single;
  end;
  PD3ShadowCacheVertex = ^TD3ShadowCacheVertex;

  /// <summary>
  ///   srfTriangles_t of a shadow volume as the backend draws it: the handle of its shadow cache, its indexes (the
  ///   silhouette planes first, then the rear caps, then the front caps) and the counts without the caps and without
  ///   the front caps, and the planes of the light that have caps (D3_SHADOW_CAP_INFINITE for a turbo shadow)
  /// </summary>
  TD3BackendShadowTriangles = record
    /// <summary>shadowCache: a handle of the shadow cache, D3_NO_SHADOW_CACHE if none</summary>
    ShadowCache: Integer;
    /// <summary>indexes (numIndexes is its length; no index buffer)</summary>
    Indexes: TArray<Integer>;
    /// <summary>numShadowIndexesNoCaps</summary>
    NumShadowIndexesNoCaps: Integer;
    /// <summary>numShadowIndexesNoFrontCaps</summary>
    NumShadowIndexesNoFrontCaps: Integer;
    /// <summary>shadowCapPlaneBits</summary>
    ShadowCapPlaneBits: Integer;
  end;

  /// <summary>
  ///   drawSurf_t of a shadow: its space, its scissor (with the depth range) and DSF_VIEW_INSIDE_SHADOW
  /// </summary>
  TD3BackendShadowSurface = record
    /// <summary>space: the index in TD3BackendView.Spaces</summary>
    Space: Integer;
    /// <summary>scissorRect, with zmin and zmax for the depth bounds test</summary>
    ScissorRect: TD3ScreenRect;
    /// <summary>dsFlags has DSF_VIEW_INSIDE_SHADOW: the view may be inside the shadow volume</summary>
    ViewInsideShadow: Boolean;
    /// <summary>geo</summary>
    Geometry: TD3BackendShadowTriangles;
  end;

  /// <summary>
  ///   The members of viewLight_t that RB_ARB2_DrawInteractions and the stencil shadows read: the scissor of the
  ///   light, its origin in the world, the shadow cap optimization states of R_SetLightDefViewLight and the two lists
  ///   of shadows (globalShadows, localShadows), in the order they are drawn
  /// </summary>
  TD3BackendLightShadows = record
    /// <summary>scissorRect</summary>
    ScissorRect: TD3ScreenRect;
    /// <summary>globalLightOrigin</summary>
    GlobalLightOrigin: TGeoVec3;
    /// <summary>viewInsideLight</summary>
    ViewInsideLight: Boolean;
    /// <summary>viewSeesShadowPlaneBits (D3_ALL_SHADOW_PLANE_BITS when the view is inside the light)</summary>
    ViewSeesShadowPlaneBits: Integer;
    /// <summary>globalShadows</summary>
    GlobalShadows: TArray<TD3BackendShadowSurface>;
    /// <summary>localShadows</summary>
    LocalShadows: TArray<TD3BackendShadowSurface>;
    /// <summary>The light has shadows (globalShadows || localShadows): the stencil is cleared to its scissor</summary>
    function HasShadows: Boolean;
  end;

implementation

{ TD3BackendLightShadows }

function TD3BackendLightShadows.HasShadows: Boolean;
begin
  Result := (Length(GlobalShadows) > 0) or (Length(LocalShadows) > 0);
end;

end.
