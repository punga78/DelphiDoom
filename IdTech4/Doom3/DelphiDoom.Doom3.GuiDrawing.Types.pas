{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the counts of the guis drawn          }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiDrawing.Types;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>
  ///   What the guis of the views made: the gui surfaces the frontend decided, those drawn (R_RenderGuiSurf,
  ///   tr.pc.c_guiSurfs), those without a gui to draw (the gui of the entity did not load), without texture
  ///   coordinates (a surface with no triangles or a model that does not keep them) or of a decal (not drawn), and
  ///   what the gui model emitted: surfaces, vertexes and indexes
  /// </summary>
  TD3GuiDrawStats = record
    Surfaces: Integer;
    Drawn: Integer;
    WithoutGui: Integer;
    WithoutTextureCoordinates: Integer;
    Decals: Integer;
    EmittedSurfaces: Integer;
    EmittedVerts: Integer;
    EmittedIndexes: Integer;
  end;

implementation

end.
