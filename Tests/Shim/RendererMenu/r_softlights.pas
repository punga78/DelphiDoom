{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_softlights for the menus of the renderers        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_softlights.pas
// in DelphiDoom.Tests.RendererMenu only: the options the menus change, same names and initial values as the real ones
// (keep them aligned).
unit r_softlights;

{$I Doom32.inc}

interface

const
  MINLIGHTWIDTHFACTOR = 0;
  DEFLIGHTWIDTHFACTOR = 5;
  MAXLIGHTWIDTHFACTOR = 10;
  MINLMCOLORSENSITIVITY = 32;
  DEFLMCOLORSENSITIVITY = 128;
  MAXLMCOLORSENSITIVITY = 256;
  NUMLIGHTMAPFADEOUTFUNCS = 5;

type
  /// <summary>The options of the real class that the menus use</summary>
  TRendererSoftLights = class sealed
  public
    // writable typed constants: initialized data, as in the real unit
{$WRITEABLECONST ON}
    const
      /// <summary>The option of the real unit</summary>
      r_uselightmaps: Boolean = True;
      /// <summary>The option of the real unit</summary>
      r_lightmaponmasked: Boolean = True;
      /// <summary>The option of the real unit</summary>
      r_lightmaponemitters: Boolean = False;
      /// <summary>The option of the real unit</summary>
      lightmapcolorintensity: Integer = 128;
      /// <summary>The option of the real unit</summary>
      lightwidthfactor: Integer = 5;
      /// <summary>The option of the real unit</summary>
      r_lightmapfadeoutfunc: Integer = 0;
{$WRITEABLECONST OFF}
  end;

implementation

end.
