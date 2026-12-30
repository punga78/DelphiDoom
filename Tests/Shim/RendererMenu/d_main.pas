{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of d_main for the menus of the renderers              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Doom\d_main.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit d_main;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the real class that the menus use</summary>
  TMainRoutines = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      autoloadgwafiles: Boolean = True;
{$WRITEABLECONST OFF}
  end;

implementation

end.
