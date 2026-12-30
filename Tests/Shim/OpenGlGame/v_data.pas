{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of v_data for the per-game OpenGL tests               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\v_data.pas in DelphiDoom.Tests.OpenGl.<Game> only
unit v_data;

{$I Doom32.inc}

interface

const
  SCN_FG = 0;

type
  /// <summary>The class of the real unit: only the 32 bit screen, given by the test</summary>
  TVideoDataRoutines = class sealed
  public
    class var
      screen32: PCardinal;
  end;

implementation

end.
