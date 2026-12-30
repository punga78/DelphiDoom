{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_shadows for the menus of the renderers          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_shadows.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit gl_shadows;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TGlShadowRoutines = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      gl_drawshadows: Boolean = True;
{$WRITEABLECONST OFF}
  end;

implementation

end.
