{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_models for the menus of the renderers           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_models.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit gl_models;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TGlModelRoutines = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      gl_drawmodels: Boolean = True;
      /// <summary>The option of the real unit</summary>
      gl_smoothmodelmovement: Boolean = True;
      /// <summary>The option of the real unit</summary>
      gl_precachemodeltextures: Boolean = True;
{$WRITEABLECONST OFF}
  end;

implementation

end.
