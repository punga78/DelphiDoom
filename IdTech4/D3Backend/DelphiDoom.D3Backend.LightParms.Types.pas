{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - what the light passes read of a light          }
{                                                                              }
{  Port of the members of viewLight_t and idRenderLightLocal (tr_local.h) that }
{  the interactions, the fog and the blend lights read, of the Doom 3 GPL      }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightParms.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.D3Render.ScreenRect;

type
  /// <summary>
  ///   The members of a view light (viewLight_t and its lightDef) that the passes after the depth read, beyond the
  ///   material, the registers and the lists of surfaces: the scissor and the view inside the light (the light loop),
  ///   the origin and the projection of the light (the interactions: PP_LIGHT_ORIGIN, PP_LIGHT_PROJECT_S/T/Q,
  ///   PP_LIGHT_FALLOFF_S), the fog plane and the frustum triangles in the vertex cache (a fog light). The only copy of
  ///   the scissor, the origin and viewInsideLight: the light loop and the stencil shadows read them here (2026-12-20)
  /// </summary>
  TD3BackendLightParms = record
    /// <summary>scissorRect</summary>
    ScissorRect: TD3ScreenRect;
    /// <summary>viewInsideLight</summary>
    ViewInsideLight: Boolean;
    /// <summary>viewSeesGlobalLightOrigin</summary>
    ViewSeesGlobalLightOrigin: Boolean;
    /// <summary>The light is projected (not a point light)</summary>
    ProjectedLight: Boolean;
    /// <summary>The shader is a fog light</summary>
    FogLight: Boolean;
    /// <summary>The shader is a blend light</summary>
    BlendLight: Boolean;
    /// <summary>globalLightOrigin</summary>
    GlobalLightOrigin: TIdVec3;
    /// <summary>lightProject: S, T, Q and the falloff, in the world</summary>
    LightProject: array[0..3] of TGeoPlane;
    /// <summary>fogPlane (frustum[5])</summary>
    FogPlane: TGeoPlane;
    /// <summary>frustumTris->ambientCache: a handle of the vertex cache (only for a fog light, 0 otherwise)</summary>
    FrustumTrisCache: Integer;
    /// <summary>frustumTris->numVerts</summary>
    FrustumTrisNumVerts: Integer;
    /// <summary>frustumTris->indexes</summary>
    FrustumTrisIndexes: TArray<Integer>;
  end;

implementation

end.
