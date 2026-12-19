{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_lights for the OpenGL light units                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_lights.pas in DelphiDoom.Tests.OpenGl only: the light painter reads
// just the switch uselightboost.
unit r_lights;

interface

type
  /// <summary>The class of the real unit (issue #277): only the switch</summary>
  TRendererLights = class sealed
  public
    class var
      uselightboost: Boolean;
  end;

implementation

end.
