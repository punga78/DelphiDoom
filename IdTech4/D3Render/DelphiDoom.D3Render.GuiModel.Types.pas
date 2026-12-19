{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the types of the gui model                }
{                                                                              }
{  Port of guiModelSurface_t (GuiModel.h) and of the surface that              }
{  idGuiModel::EmitSurface hands to R_AddDrawSurf, of the Doom 3 GPL Source    }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.GuiModel.Types;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Models.Static.Types, DelphiDoom.Gui.Material.Intf, DelphiDoom.D3Render.Types;

const
  /// <summary>The virtual width of a gui (SCREEN_WIDTH): x goes from 0 to 640</summary>
  D3_GUI_SCREEN_WIDTH = 640;
  /// <summary>The virtual height of a gui (SCREEN_HEIGHT): y goes from 0 to 480</summary>
  D3_GUI_SCREEN_HEIGHT = 480;

type
  /// <summary>The color of a gui surface (guiModelSurface_t::color): red, green, blue, alpha</summary>
  TD3GuiColor = array[0..3] of Single;

  /// <summary>
  ///   guiModelSurface_t: the material and the color of a run of draw calls, and where its vertexes and indexes are in
  ///   the lists of the model. The indexes count from the first vertex of the surface
  /// </summary>
  TD3GuiModelSurface = record
    Material: IGuiMaterial;
    Color: TD3GuiColor;
    FirstVert: Integer;
    NumVerts: Integer;
    FirstIndex: Integer;
    NumIndexes: Integer;
  end;

  /// <summary>
  ///   A surface of the gui model as idGuiModel::EmitSurface gives it to R_AddDrawSurf (not drawn here): a copy of
  ///   its vertexes and indexes, the material, the shader parameters 0..3 that the renderEntity takes from the color,
  ///   the space of the gui (the model matrix of the surface the gui is drawn on, and that matrix times the model view
  ///   matrix of the view) and weaponDepthHack
  /// </summary>
  TD3GuiEmittedSurface = record
    Material: IGuiMaterial;
    ShaderParms: TD3GuiColor;
    Verts: TArray<TStaticDrawVert>;
    Indexes: TArray<Integer>;
    ModelMatrix: TD3Matrix4;
    ModelViewMatrix: TD3Matrix4;
    WeaponDepthHack: Boolean;
  end;

implementation

end.
