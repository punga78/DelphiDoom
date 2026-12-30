{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_voxels for the menus of the renderers           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_voxels.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit gl_voxels;

{$I Doom32.inc}

interface

const
  MAX_VX_OPTIMIZE = 3;

type
  /// <summary>The options of the real class that the menus use</summary>
  TGlVoxelRoutines = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      gl_drawvoxels: Boolean = True;
      /// <summary>The option of the real unit</summary>
      gl_generatespritesfromvoxels: Boolean = True;
      /// <summary>The option of the real unit</summary>
      vx_maxoptimizerpasscount: Integer = 0;
{$WRITEABLECONST OFF}
  end;

implementation

end.
