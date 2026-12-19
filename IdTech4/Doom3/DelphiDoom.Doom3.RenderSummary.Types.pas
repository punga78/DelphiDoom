{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the counts of the render summary      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderSummary.Types;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>What the frontend makes of the definitions the game presented, from the eye of the player</summary>
  TD3RenderSummaryResult = record
    /// <summary>The views rendered (eight directions from the eye of the player)</summary>
    Views: Integer;
    /// <summary>Summed over the views: ambient surfaces, lights of the views, those that are projected lights</summary>
    AmbientSurfaces, ViewLights, ProjectedViewLights: Integer;
    /// <summary>Light surfaces, those with their triangles, lit indexes, light surfaces of projected lights</summary>
    LightSurfaces, LightSurfacesWithTriangles, LitIndexes, ProjectedLightSurfaces: Integer;
    /// <summary>
    ///   Shadows: with a volume, turbo, static, prelight, those of the MD5 models, those of projected lights
    /// </summary>
    Shadows, ShadowVolumes, TurboShadows, StaticShadows, PrelightShadows, Md5Shadows, ProjectedShadows: Integer;
    /// <summary>The view lights that are fog lights or blend lights</summary>
    FogLights, BlendLights: Integer;
    /// <summary>The interactions of the world after the views</summary>
    Interactions: Integer;
    /// <summary>
    ///   The lights of the world and their area references; those that flowed through the portals (a prelight model
    ///   and a material that casts shadows), their references and those of them with an area referenced twice
    /// </summary>
    LightDefs, LightRefs, FlowLights, FlowRefs, FlowDuplicateLights: Integer;
    /// <summary>
    ///   Summed over the views: the passes of the draw command (TD3DrawViewPlan), the lights with light passes, the
    ///   fog and blend passes
    /// </summary>
    DrawPasses, LightPasses, FogPasses, BlendPasses: Integer;
    /// <summary>
    ///   Summed over the views (seventh slice): the guis drawn on surfaces, those that are guis of the entity, the
    ///   subviews, those that are mirrors, and the decal surfaces
    /// </summary>
    GuiSurfaces, EntityGuiSurfaces, Subviews, MirrorSubviews, DecalSurfaces: Integer;
    /// <summary>
    ///   Eighth slice: the decals and overlays the game projected (idGameLocal::ProjectDecal, idEntity::ProjectOverlay),
    ///   the entity definitions with decals, their blocks and triangles, and the entities with overlays
    /// </summary>
    GameDecals, GameOverlays, DecalEntities, DecalBlocks, DecalTriangles, OverlayEntities: Integer;
    /// <summary>
    ///   Eighth slice, summed over the views: the views made for the subviews (at any depth) and the deepest level
    /// </summary>
    SubviewScenes, SubviewDepth: Integer;
    /// <summary>
    ///   The particle systems (idRenderModelPrt): the entity definitions with a particle model; summed over the views,
    ///   the ambient surfaces of particles, the particles alive in them and their indexes
    /// </summary>
    ParticleEntities, ParticleSurfaces, LiveParticles, ParticleIndexes: Integer;
    /// <summary>
    ///   The static models of the files (.ase, .lwo, .ma: idRenderModelStatic): the entity definitions with one, the
    ///   distinct models they use, how many of those are the default cube, and the surfaces, vertexes and indexes of
    ///   the distinct models (back sides included)
    /// </summary>
    StaticFileEntities, StaticFileModels, StaticFileDefaultModels, StaticFileSurfaces, StaticFileVertexes,
      StaticFileIndexes: Integer;
  end;

implementation

end.
