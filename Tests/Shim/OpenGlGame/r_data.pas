{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_data for the per-game OpenGL scene tests          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_data.pas in DelphiDoom.Tests.OpenGl.<Game> only: whether the level has the
// fog of Hexen.
unit r_data;

interface

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererData = class sealed
  public
    class var
      LevelUseFog: boolean;
      firstspritelump: integer;
  end;

implementation

end.
