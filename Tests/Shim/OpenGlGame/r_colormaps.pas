{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_colormaps for the per-game OpenGL scene tests     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_colormaps.pas in DelphiDoom.Tests.OpenGl.<Game> only: the fog fields of the
// custom colormap (the fields of customcolormap_t that the OpenGL renderer reads) and the current one.
unit r_colormaps; // stile-ok: S03 test shim, built without the engine include

interface

uses
  d_delphi;

type
  customcolormap_t = record // stile-ok: S06 historical name, same as the real unit
    fog_r, fog_g, fog_b: float;
    fog_density: float;
  end;
  Pcustomcolormap_t = ^customcolormap_t;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererColormapsState = class sealed // stile-ok: S05 test shim, same class as the real unit
  public
    class var
      customcolormap: Pcustomcolormap_t;
  end;

implementation

end.
