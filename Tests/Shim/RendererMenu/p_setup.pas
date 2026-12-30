{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of p_setup for the menus of the renderers             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\p_setup.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit p_setup;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TSetupBaseRoutines = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      useglnodesifavailable: Boolean = False;
{$WRITEABLECONST OFF}
  end;

implementation

end.
