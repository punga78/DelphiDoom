{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_voxels for the menus of the renderers            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_voxels.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit r_voxels;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TRendererVoxels = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      r_voxellightmapaccuracy: Integer = 1;
{$WRITEABLECONST OFF}
  end;

implementation

end.
