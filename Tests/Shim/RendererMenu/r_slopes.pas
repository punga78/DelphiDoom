{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_slopes for the menus of the renderers            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_slopes.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit r_slopes;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TRendererSlopes = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      preciseslopedrawing: Boolean = False;
{$WRITEABLECONST OFF}
  end;

implementation

end.
