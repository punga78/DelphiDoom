{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - decals and overlays (contract)            }
{                                                                              }
{  The part of idRenderWorld that puts decals and overlays on entities         }
{  (ProjectDecalOntoWorld, ProjectDecal, ProjectOverlay, RemoveDecals).        }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Decals.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Decal.Types;

type
  /// <summary>
  ///   Decals (light marks clipped to the surfaces of static models, fading with time) and overlays (marks on the
  ///   triangles of animated models) of the entities of a world. The winding of a decal has four points with their
  ///   texture coordinates; the material is a name (its decal info comes from ID3RenderDecalMaterial)
  /// </summary>
  ID3RenderDecals = interface
    ['{5E2B7C91-0A34-4F68-9D17-8B3E6C2A4F05}']
    /// <summary>
    ///   ProjectDecalOntoWorld: on every static entity without a callback in the areas the projection touches (an
    ///   entity in two of those areas gets the decal twice, as in the original)
    /// </summary>
    procedure ProjectDecalOntoWorld(const AWinding: array of TGeoTexturedPoint; const AProjectionOrigin: TGeoVec3;
      const AParallel: Boolean; const AFadeDepth: Single; const AMaterialName: AnsiString; const AStartTime: Integer);
    /// <summary>ProjectDecal: on one entity (a handle out of range is an error, a free handle does nothing)</summary>
    procedure ProjectDecal(const AEntityHandle: Integer; const AWinding: array of TGeoTexturedPoint;
      const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
      const AMaterialName: AnsiString; const AStartTime: Integer);
    /// <summary>ProjectOverlay: on an entity whose model is made once per change (an animated model)</summary>
    procedure ProjectOverlay(const AEntityHandle: Integer; const ALocalTextureAxis: TD3OverlayAxes;
      const AMaterialName: AnsiString);
    /// <summary>RemoveDecals: the decals and the overlays of an entity go</summary>
    procedure RemoveDecals(const AEntityHandle: Integer);
    /// <summary>How many decal blocks, vertexes, indexes and overlay surfaces an entity has (zero for a free one)</summary>
    function DecalStats(const AEntityHandle: Integer): TD3DecalStats;
  end;

implementation

end.
