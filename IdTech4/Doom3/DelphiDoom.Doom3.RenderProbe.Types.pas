{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the counts of the render probe        }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderProbe.Types;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>What the render probe put in the render world and what the frontend made of it</summary>
  TD3RenderProbeResult = record
    /// <summary>Point lights put in the world, those with a prelight model, projected lights put in the world</summary>
    Lights, PrelightLights, ProjectedLights: Integer;
    /// <summary>
    ///   Entities with a model of the .proc, with an MD5 model, with a model that has no render model here
    /// </summary>
    InlineModels, Md5Models, OtherModels: Integer;
    /// <summary>The views rendered (eight directions from the eye of the player)</summary>
    Views: Integer;
    /// <summary>Summed over the views: ambient surfaces, lights of the views</summary>
    AmbientSurfaces, ViewLights: Integer;
    /// <summary>Light surfaces, those with their triangles, lit indexes</summary>
    LightSurfaces, LightSurfacesWithTriangles, LitIndexes: Integer;
    /// <summary>Shadows: with a volume, turbo, static, prelight, those of the MD5 models</summary>
    Shadows, ShadowVolumes, TurboShadows, StaticShadows, PrelightShadows, Md5Shadows: Integer;
    /// <summary>The interactions of the world after the views</summary>
    Interactions: Integer;
  end;

implementation

end.
