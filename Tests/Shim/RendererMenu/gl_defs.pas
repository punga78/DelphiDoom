{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_defs for the menus of the renderers             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_defs.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit gl_defs;

{$I Doom32.inc}

interface

type
  gl_filter_t = (
    FLT_NEAREST,
    FLT_LINEAR,
    FLT_LINEAR_MIPMAP_NEAREST,
    FLT_NEAREST_MIPMAP_NEAREST,
    FLT_NEAREST_MIPMAP_LINEAR,
    FLT_LINEAR_MIPMAP_LINEAR,
    NUM_GL_FILTERS
  );

type
  /// <summary>The options of the real class that the menus use</summary>
  TGlDefsState = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      gl_drawsky: Boolean = True;
      /// <summary>The option of the real unit</summary>
      gl_stencilsky: Boolean = True;
      /// <summary>The option of the real unit</summary>
      gl_renderwireframe: Boolean = False;
      /// <summary>The option of the real unit</summary>
      gl_add_all_lines: Boolean = False;
      /// <summary>The option of the real unit</summary>
      gl_screensync: Boolean = True;
      /// <summary>The option of the real unit</summary>
      gl_texture_filter_anisotropic: Boolean = False;
      /// <summary>The option of the real unit</summary>
      gl_linear_hud: Boolean = True;
      /// <summary>The option of the real unit</summary>
      use_fog: Boolean = False;
      /// <summary>The option of the real unit</summary>
      use_white_fog: Boolean = True;
      /// <summary>The option of the real unit</summary>
      fog_density: Integer = 100;
      /// <summary>The option of the real unit</summary>
      white_fog_density: Integer = 200;
      /// <summary>The option of the real unit</summary>
      gl_tex_filter_string: string = '';
{$WRITEABLECONST OFF}
  end;

implementation

end.
