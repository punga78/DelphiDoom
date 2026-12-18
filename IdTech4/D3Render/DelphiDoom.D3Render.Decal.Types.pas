{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the types of decals and overlays          }
{                                                                              }
{  Port of decalInfo_t (Material.h), decalProjectionInfo_t (ModelDecal.h),     }
{  overlayVertex_t and overlaySurface_t (ModelOverlay.h) of the Doom 3 GPL     }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Decal.Types;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds;

const
  /// <summary>
  ///   The planes of a decal volume: one for every edge of the winding, the far plane and the winding plane
  ///   (NUM_DECAL_BOUNDING_PLANES)
  /// </summary>
  D3_NUM_DECAL_BOUNDING_PLANES = 6;
  /// <summary>The overlay surfaces one material keeps (MAX_OVERLAY_SURFACES): the oldest go</summary>
  D3_MAX_OVERLAY_SURFACES = 16;

type
  /// <summary>
  ///   decalInfo_t: the milliseconds a decal stays as it is, the milliseconds it fades over, and the vertex color at
  ///   the start and at the end of the fading
  /// </summary>
  TD3DecalInfo = record
    StayTime: Integer;
    FadeTime: Integer;
    Start: array[0..3] of Single;
    Finish: array[0..3] of Single;
    /// <summary>The values of a material without decalInfo (CommonInit): 10 s, 4 s, white to black</summary>
    class function Standard: TD3DecalInfo; static;
  end;

  /// <summary>The two fade planes of a projection (const idPlane fadePlanes[2])</summary>
  TD3DecalFadePlanes = array[0..1] of TGeoPlane;

  /// <summary>
  ///   decalProjectionInfo_t: the volume a decal is projected in (positive sides outside), the two planes it fades
  ///   from, the two texture axes, the material by name with how its decals fade, and how the decal is made
  /// </summary>
  TD3DecalProjectionInfo = record
    ProjectionOrigin: TGeoVec3;
    ProjectionBounds: TGeoBounds;
    BoundingPlanes: array[0..D3_NUM_DECAL_BOUNDING_PLANES - 1] of TGeoPlane;
    FadePlanes: TD3DecalFadePlanes;
    TextureAxis: array[0..1] of TGeoPlane;
    MaterialName: AnsiString;
    DecalInfo: TD3DecalInfo;
    Parallel: Boolean;
    FadeDepth: Single;
    StartTime: Integer;
    /// <summary>The decal goes also on surfaces that do not allow overlays (the entity has a custom shader)</summary>
    Force: Boolean;
  end;

  /// <summary>The two texture axes of an overlay in the space of the model (localTextureAxis[2])</summary>
  TD3OverlayAxes = array[0..1] of TGeoPlane;

  /// <summary>The texture coordinates of a vertex under an overlay (idVec2)</summary>
  TD3OverlayTexCoord = record
    S, T: Single;
  end;

  /// <summary>overlayVertex_t: a vertex of the model and its texture coordinates</summary>
  TD3OverlayVertex = record
    VertexNum: Integer;
    S, T: Single;
  end;

  /// <summary>overlaySurface_t: the triangles of one surface of the model under one overlay</summary>
  TD3OverlaySurface = record
    SurfaceNum: Integer;
    SurfaceId: Integer;
    Verts: TArray<TD3OverlayVertex>;
    Indexes: TArray<Integer>;
  end;

  /// <summary>
  ///   The triangles of an overlay material on a pose of the model (the surface AddOverlaySurfacesToModel makes,
  ///   with the id -1 - k): positions of the pose, texture coordinates of the overlay, indexes and bounds
  /// </summary>
  TD3OverlayGeometry = record
    Id: Integer;
    MaterialName: AnsiString;
    Verts: TArray<TGeoVec3>;
    St: TArray<TD3OverlayTexCoord>;
    Indexes: TArray<Integer>;
    Bounds: TGeoBounds;
  end;

  /// <summary>What an entity has of decals and overlays (counts for the tests and the headless summary)</summary>
  TD3DecalStats = record
    /// <summary>Blocks of the decal chain (an empty head counts)</summary>
    Blocks: Integer;
    Vertexes: Integer;
    Indexes: Integer;
    OverlayMaterials: Integer;
    OverlaySurfaces: Integer;
  end;

implementation

{ TD3DecalInfo }

class function TD3DecalInfo.Standard: TD3DecalInfo;
var
  LIndex: Integer;
begin
  Result.StayTime := 10000;
  Result.FadeTime := 4000;
  for LIndex := 0 to 3 do
  begin
    Result.Start[LIndex] := 1;
    Result.Finish[LIndex] := 0;
  end;
end;

end.
