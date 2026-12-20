{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a primitive interaction                        }
{                                                                              }
{  Port of drawInteraction_t and of the program parameters (programParameter_t }
{  of tr_local.h) that RB_ARB2_DrawInteraction loads, of the Doom 3 GPL Source }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Interaction.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.View.Types;

const
  // programParameter_t after PP_LIGHT_ORIGIN (4, D3_PP_LIGHT_ORIGIN of DelphiDoom.D3Backend.Shadow.Types)
  /// <summary>PP_VIEW_ORIGIN</summary>
  D3_PP_VIEW_ORIGIN = 5;
  /// <summary>PP_LIGHT_PROJECT_S</summary>
  D3_PP_LIGHT_PROJECT_S = 6;
  /// <summary>PP_LIGHT_PROJECT_T</summary>
  D3_PP_LIGHT_PROJECT_T = 7;
  /// <summary>PP_LIGHT_PROJECT_Q</summary>
  D3_PP_LIGHT_PROJECT_Q = 8;
  /// <summary>PP_LIGHT_FALLOFF_S</summary>
  D3_PP_LIGHT_FALLOFF_S = 9;
  /// <summary>PP_BUMP_MATRIX_S</summary>
  D3_PP_BUMP_MATRIX_S = 10;
  /// <summary>PP_BUMP_MATRIX_T</summary>
  D3_PP_BUMP_MATRIX_T = 11;
  /// <summary>PP_DIFFUSE_MATRIX_S</summary>
  D3_PP_DIFFUSE_MATRIX_S = 12;
  /// <summary>PP_DIFFUSE_MATRIX_T</summary>
  D3_PP_DIFFUSE_MATRIX_T = 13;
  /// <summary>PP_SPECULAR_MATRIX_S</summary>
  D3_PP_SPECULAR_MATRIX_S = 14;
  /// <summary>PP_SPECULAR_MATRIX_T</summary>
  D3_PP_SPECULAR_MATRIX_T = 15;
  /// <summary>PP_COLOR_MODULATE</summary>
  D3_PP_COLOR_MODULATE = 16;
  /// <summary>PP_COLOR_ADD</summary>
  D3_PP_COLOR_ADD = 17;

type
  /// <summary>idVec4: four floats, as the program parameters take them</summary>
  TD3Vector4 = array[0..3] of Single;

  /// <summary>The two rows (S and T) of a texture matrix of an interaction (bumpMatrix, diffuseMatrix...)</summary>
  TD3InteractionMatrix = array[0..1] of TD3Vector4;

  /// <summary>
  ///   drawInteraction_t: a light stage on a bump, diffuse and specular of a surface, decomposed by
  ///   RB_CreateSingleDrawInteractions. The images are nil where the original has NULL; RB_SubmittInteraction changes
  ///   them in the record it is given, and the record goes on to the next stage of the surface (the colours and the
  ///   matrices are not cleared by a new bump stage, only the images)
  /// </summary>
  TD3DrawInteraction = record
    /// <summary>surf->geo: the light triangles, on the vertex cache of their ambient surface</summary>
    Geometry: TD3BackendTriangles;
    /// <summary>lightImage: the image of the light stage</summary>
    LightImage: ID3BackendImage;
    /// <summary>lightFalloffImage</summary>
    LightFalloffImage: ID3BackendImage;
    /// <summary>bumpImage</summary>
    BumpImage: ID3BackendImage;
    /// <summary>diffuseImage</summary>
    DiffuseImage: ID3BackendImage;
    /// <summary>specularImage</summary>
    SpecularImage: ID3BackendImage;
    /// <summary>diffuseColor: the colour of the stage times the colour of the light</summary>
    DiffuseColor: TD3Vector4;
    /// <summary>specularColor</summary>
    SpecularColor: TD3Vector4;
    /// <summary>vertexColor: applies to both diffuse and specular</summary>
    VertexColor: TMaterialVertexColor;
    /// <summary>ambientLight: the ambient normal map instead of the normalization cube map</summary>
    AmbientLight: Boolean;
    /// <summary>localLightOrigin (W 0)</summary>
    LocalLightOrigin: TD3Vector4;
    /// <summary>localViewOrigin (W 1)</summary>
    LocalViewOrigin: TD3Vector4;
    /// <summary>lightProjection: S, T, Q and the falloff in the space of the surface, the texture matrix in</summary>
    LightProjection: array[0..3] of TD3Vector4;
    /// <summary>bumpMatrix</summary>
    BumpMatrix: TD3InteractionMatrix;
    /// <summary>diffuseMatrix</summary>
    DiffuseMatrix: TD3InteractionMatrix;
    /// <summary>specularMatrix</summary>
    SpecularMatrix: TD3InteractionMatrix;
  end;

  /// <summary>The DrawInteraction function of a backend (RB_ARB2_DrawInteraction)</summary>
  TD3DrawInteractionProcedure = procedure(const AInteraction: TD3DrawInteraction) of object;

implementation

end.
