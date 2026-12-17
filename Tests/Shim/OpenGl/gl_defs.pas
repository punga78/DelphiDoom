{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_defs for the OpenGL 2D mode and vsync units      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_defs.pas in DelphiDoom.Tests.OpenGl only: just the two options
// the units read (same names and same initial values as the real ones).
unit gl_defs;

interface

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TGlDefsState = class sealed
  public
    // writable typed constants: initialized data, as the former variables
{$WRITEABLECONST ON}
    const
      gl_no_glfinish_hack: Boolean = True;
{$WRITEABLECONST OFF}
  end;

var
  gl_screensync: Boolean = True;

implementation

end.
