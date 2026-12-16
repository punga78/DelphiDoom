{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the types of the light and shadow         }
{  geometry                                                                    }
{                                                                              }
{  Port of silEdge_t, shadowCache_t and SHADOW_CAP_INFINITE (Model.h), of      }
{  srfCullInfo_t and LIGHT_CLIP_EPSILON (Interaction.h) and of shadowFrustum_t }
{  (tr_local.h) of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id      }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public    }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Geometry.Types;

{$I DelphiDoom.D3Render.inc}
{$SCOPEDENUMS ON}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds;

const
  /// <summary>LIGHT_CLIP_EPSILON: the slop of the culling against the planes of a light</summary>
  D3_LIGHT_CLIP_EPSILON: Single = 0.1;
  /// <summary>SHADOW_CAP_INFINITE: the cap bits of a turbo shadow (projected to infinity)</summary>
  D3_SHADOW_CAP_INFINITE = 64;

type
  /// <summary>
  ///   An edge between two vertexes (as the silhouette indexes name them) and the two triangles that share it
  ///   (silEdge_t): P2 is the number of triangles when the edge has one side only (the fake dangling face)
  /// </summary>
  TD3SilEdge = record
    P1: Integer;
    P2: Integer;
    V1: Integer;
    V2: Integer;
  end;

  /// <summary>A vertex of a shadow volume in homogeneous coordinates (shadowCache_t): W 0 is at infinity</summary>
  TD3ShadowVertex = record
    X: Single;
    Y: Single;
    Z: Single;
    W: Single;
  end;

  /// <summary>
  ///   What a surface knows of a light while its interaction is made (srfCullInfo_t): for each triangle whether it
  ///   faces the light origin (one more, set, for the dangling edges; empty until computed), for each vertex the bits
  ///   0..5 of the planes of the light it is behind (empty until computed, or <c>CullBitsAllFront</c> when the whole
  ///   surface is inside: LIGHT_CULL_ALL_FRONT) and the planes of the light in the space of the surface
  /// </summary>
  TD3CullInfo = record
    Facing: TArray<Byte>;
    CullBits: TArray<Byte>;
    CullBitsAllFront: Boolean;
    LocalClipPlanes: array[0..5] of TGeoPlane;
    /// <summary>The facing was computed</summary>
    function HasFacing: Boolean;
    /// <summary>The cull bits were computed (or the surface is all inside)</summary>
    function HasCullBits: Boolean;
    /// <summary>R_FreeInteractionCullInfo: nothing computed</summary>
    procedure Clear;
  end;

  /// <summary>
  ///   The light surface of a surface (the srfTriangles_t of R_CreateLightTris): a subset of the indexes of the
  ///   ambient surface, whose vertexes it shares, and the bounds of the vertexes it uses
  /// </summary>
  TD3LightTriangles = record
    Indexes: TArray<Integer>;
    Bounds: TGeoBounds;
  end;

  /// <summary>
  ///   A shadow volume (the srfTriangles_t of R_CreateShadowVolume and of the turbo shadows): its vertexes (none when
  ///   the volume indexes the vertexes of the ambient surface doubled, as the vertex program does: vertex 2i is
  ///   vertex i with W 1, 2i + 1 the same with W 0), the indexes with the silhouette planes first, then the rear caps,
  ///   then the front caps, the counts without the caps and without the front caps, the planes of the light that
  ///   have caps (SHADOW_CAP_INFINITE for the turbo shadows) and the bounds (cleared, as in the original)
  /// </summary>
  TD3ShadowVolume = record
    NumVerts: Integer;
    Verts: TArray<TD3ShadowVertex>;
    Indexes: TArray<Integer>;
    NumShadowIndexesNoCaps: Integer;
    NumShadowIndexesNoFrontCaps: Integer;
    ShadowCapPlaneBits: Integer;
    Bounds: TGeoBounds;
    /// <summary>The volume indexes the vertexes of the ambient surface doubled (no own vertexes)</summary>
    function UsesAmbientVertexes: Boolean;
  end;

  /// <summary>
  ///   A frustum a shadow is projected in (shadowFrustum_t): six planes with the positive side inward, in global
  ///   coordinates, plane 5 the one the projection goes to; MakeClippedPlanes when the edges clipped by its side
  ///   planes need silhouette planes (no neighbour frustum closes them)
  /// </summary>
  TD3ShadowFrustum = record
    NumPlanes: Integer;
    Planes: array[0..5] of TGeoPlane;
    MakeClippedPlanes: Boolean;
  end;

  /// <summary>
  ///   How the dynamic shadows are made (r_useShadowVertexProgram): indexes on the doubled vertexes of the surface
  ///   that a vertex program projects (the default of the game), or own vertexes projected on the CPU
  /// </summary>
  TD3TurboShadowKind = (VertexProgram, Cpu);

  /// <summary>A vertex as a model file gives it: the position and the texture point</summary>
  TD3SourceVertex = record
    Xyz: TGeoVec3;
    S: Single;
    T: Single;
  end;

  /// <summary>
  ///   The triangles of a polytope (frustumTris of a light, R_PolytopeSurface): the vertices of every face in turn (a
  ///   vertex shared by three faces is there three times), a fan of triangles per face and the bounds of the vertices
  /// </summary>
  TD3PolytopeSurface = record
    Verts: TArray<TGeoVec3>;
    Indexes: TArray<Integer>;
    Bounds: TGeoBounds;
  end;

implementation

{ TD3CullInfo }

function TD3CullInfo.HasFacing: Boolean;
begin
  Result := Length(Facing) > 0;
end;

function TD3CullInfo.HasCullBits: Boolean;
begin
  Result := CullBitsAllFront or (Length(CullBits) > 0);
end;

procedure TD3CullInfo.Clear;
begin
  Facing := nil;
  CullBits := nil;
  CullBitsAllFront := False;
end;

{ TD3ShadowVolume }

function TD3ShadowVolume.UsesAmbientVertexes: Boolean;
begin
  Result := Length(Verts) = 0;
end;

end.
