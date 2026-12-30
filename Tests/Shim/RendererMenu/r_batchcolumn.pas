{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_batchcolumn for the menus of the renderers       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_batchcolumn.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit r_batchcolumn;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TRendererBatchColumnDrawers = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      optimizedthingsrendering: Boolean = True;
{$WRITEABLECONST OFF}
  end;

implementation

end.
