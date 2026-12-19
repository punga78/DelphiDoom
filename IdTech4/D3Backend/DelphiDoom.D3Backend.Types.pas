{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - shared types and constants                     }
{                                                                              }
{  Port of the GL state of the Doom 3 GPL Source Code: tr_local.h (the GLS_*   }
{  bits that IdTech4\Decl does not have, MAX_MULTITEXTURE_UNITS) and the       }
{  members of glconfig_t that the state machine reads (RenderSystem.h), and    }
{  textureType_t (Image.h).                                                    }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Types;

{$I DelphiDoom.D3Backend.inc}
{$SCOPEDENUMS ON}

interface

uses
  System.SysUtils;

const
  // the GLS_* bits of tr_local.h that the material does not use (the others are in DelphiDoom.Decl.Material.Types)
  GLS_POLYMODE_LINE = $00002000;
  GLS_ATEST_EQ_255 = $10000000;
  GLS_ATEST_LT_128 = $20000000;
  GLS_ATEST_GE_128 = $40000000;
  GLS_ATEST_BITS = $70000000;
  /// <summary>GLS_DEFAULT: GLS_DEPTHFUNC_ALWAYS</summary>
  GLS_DEFAULT = $00010000;

  /// <summary>
  ///   MAX_MULTITEXTURE_UNITS: the texture units the state vector follows (glConfig.maxTextureUnits is clamped to
  ///   it)
  /// </summary>
  MAX_MULTITEXTURE_UNITS = 8;

type
  /// <summary>Base class of the errors of the backend (common->Error of the original)</summary>
  ED3BackendException = class(Exception);

  /// <summary>
  ///   textureType_t (Image.h): the kind of an image, and the kind a texture unit has enabled (tmu_t.textureType)
  /// </summary>
  TD3TextureType = (Disabled, Texture2D, Texture3D, Cubic, Rect);

  /// <summary>The members of glconfig_t that the GL state machine reads, fixed when the context is made</summary>
  TD3GlConfig = record
    /// <summary>glConfig.vidWidth: the width of the window in pixels</summary>
    VidWidth: Integer;
    /// <summary>glConfig.vidHeight: the height of the window in pixels</summary>
    VidHeight: Integer;
    /// <summary>glConfig.maxTextureUnits: the units of the fixed pipeline, 1..MAX_MULTITEXTURE_UNITS</summary>
    MaxTextureUnits: Integer;
    /// <summary>glConfig.maxTextureImageUnits: the units a fragment program can sample</summary>
    MaxTextureImageUnits: Integer;
    /// <summary>glConfig.texture3DAvailable</summary>
    Texture3DAvailable: Boolean;
    /// <summary>glConfig.cubeMapAvailable</summary>
    CubeMapAvailable: Boolean;
    /// <summary>
    ///   glConfig.stencilBits: the bits of the stencil buffer (RB_BeginDrawingView clears it to the top bit)
    /// </summary>
    StencilBits: Integer;
    /// <summary>
    ///   glConfig.depthBoundsTestAvailable (GL_EXT_depth_bounds_test, slice 3): the shadow volumes are clipped to the
    ///   depth range of their scissor
    /// </summary>
    DepthBoundsTestAvailable: Boolean;
    /// <summary>
    ///   GL_EXT_stencil_wrap (slice 3): tr.stencilIncr and tr.stencilDecr are GL_INCR_WRAP_EXT and GL_DECR_WRAP_EXT,
    ///   otherwise GL_INCR and GL_DECR
    /// </summary>
    StencilWrapAvailable: Boolean;
    /// <summary>
    ///   A configuration with the given size and units; 3D and cube textures available (as on every card that has the
    ///   ARB2 path), an 8 bit stencil buffer, the stencil wrap and no depth bounds test
    /// </summary>
    class function Make(const AVidWidth, AVidHeight, AMaxTextureUnits, AMaxTextureImageUnits: Integer): TD3GlConfig;
      static;
  end;

implementation

{ TD3GlConfig }

class function TD3GlConfig.Make(const AVidWidth, AVidHeight, AMaxTextureUnits,
  AMaxTextureImageUnits: Integer): TD3GlConfig;
begin
  Result.VidWidth := AVidWidth;
  Result.VidHeight := AVidHeight;
  Result.MaxTextureUnits := AMaxTextureUnits;
  Result.MaxTextureImageUnits := AMaxTextureImageUnits;
  Result.Texture3DAvailable := True;
  Result.CubeMapAvailable := True;
  Result.StencilBits := 8;
  Result.DepthBoundsTestAvailable := False;
  Result.StencilWrapAvailable := True;
end;

end.
