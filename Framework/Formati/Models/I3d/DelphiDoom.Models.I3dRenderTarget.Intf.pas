{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - II3dRenderTarget                            }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.I3dRenderTarget.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Types, DelphiDoom.Models.Intf;

type
  /// <summary>
  ///   Where an I3D model is drawn: the calls of IModelRenderer for the faces (a triangle fan for
  ///   each, with the colors, the matrices of the tires) and the choice of the texture. A texture
  ///   is the position in the textures of the model: the engine keeps the textures of the GPU.
  /// </summary>
  II3dRenderTarget = interface(IModelRenderer)
    ['{E1A7C3B9-5F02-4D84-B6A1-97C0D2E4F538}']
    /// <summary>Turns the texturing on or off (glEnable and glDisable of GL_TEXTURE_2D)</summary>
    procedure SetTexturing(const AEnabled: Boolean);
    /// <summary>Selects a texture of the model for the next faces</summary>
    procedure BindTexture(const ATextureIndex: Integer);
    /// <summary>The target forgets the texture it last used (the model changed it behind its back)</summary>
    procedure ResetTextureCache;
  end;

implementation

end.
