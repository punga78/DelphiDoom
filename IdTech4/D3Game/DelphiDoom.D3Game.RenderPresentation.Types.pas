{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the presentation            }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderPresentation.Types;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>What the presentation put in the render world after the last frame</summary>
  TD3RenderPresentStats = record
    /// <summary>Point lights, those with a prelight model, projected lights</summary>
    PointLights, PrelightLights, ProjectedLights: Integer;
    /// <summary>Projected lights that the render world put in at least one area</summary>
    ProjectedLightsInAreas: Integer;
    /// <summary>
    ///   Entities with a model of the .proc, with an MD5 model, with a model that has no render model here
    /// </summary>
    InlineModels, Md5Models, OtherModels: Integer;
    /// <summary>
    ///   Calls to the render world since the map was loaded: adds, updates and frees of entities and lights
    /// </summary>
    EntityAdds, EntityUpdates, EntityFrees, LightAdds, LightUpdates, LightFrees: Integer;
    /// <summary>The presented models with a skin (the key "skin" of the entity)</summary>
    SkinnedModels: Integer;
  end;

implementation

end.
