{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the passes of a view (types)              }
{                                                                              }
{  The kinds of the passes of RB_STD_DrawView (draw_common.cpp) and the        }
{  SS_POST_PROCESS sort of the Doom 3 GPL Source Code. Copyright (C)           }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DrawPass.Types;

{$I DelphiDoom.D3Render.inc}
{$SCOPEDENUMS ON}

interface

const
  /// <summary>The sort of the post processing surfaces (SS_POST_PROCESS): drawn after the fog lights</summary>
  D3_SS_POST_PROCESS = 100;

type
  /// <summary>
  ///   A pass of RB_STD_DrawView: the depth fill, the light passes of a light (stencil shadows, the interactions
  ///   with and without self shadows, the translucent interactions), the light scale, the ambient shader passes,
  ///   the fog and blend lights; SubviewView is the draw command of a subview, issued before the view (seventh slice)
  /// </summary>
  TD3DrawPassKind = (FillDepth, BeginLight, StencilShadows, Interactions, TranslucentInteractions, LightScale,
    ShaderPasses, FogLight, BlendLight, SubviewView);

  /// <summary>Which list of a light a pass draws</summary>
  TD3DrawPassList = (None, LocalInteractions, GlobalInteractions, TranslucentInteractions, LocalShadows,
    GlobalShadows, FogAndBlend);

  /// <summary>
  ///   A pass: its kind; for the passes of a light the index of the light in <c>TD3SceneResult.ViewLights</c>, the
  ///   list it draws (a fog or blend light draws its global and then its local interactions: <c>FogAndBlend</c>)
  ///   and, for <c>BeginLight</c>, whether the stencil is cleared to the scissor of the light (it has shadows); for
  ///   the depth fill and the shader passes the range of <c>DrawSurfs</c>
  /// </summary>
  TD3DrawPass = record
    Kind: TD3DrawPassKind;
    LightIndex: Integer;
    List: TD3DrawPassList;
    ClearStencil: Boolean;
    FirstSurface: Integer;
    NumSurfaces: Integer;
    /// <summary>For SubviewView: the index in <c>TD3SceneResult.Subviews</c> (-1 for the other passes)</summary>
    SubviewIndex: Integer;
  end;

implementation

end.
