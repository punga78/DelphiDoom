{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of doomdef for the per-game OpenGL scene tests        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\<Game>\doomdef.pas in DelphiDoom.Tests.OpenGl.<Game> only: the size of the screen.
unit doomdef;

// the screen size is a writable typed constant, as in the real unit ({$I Doom32.inc} has $J+)
{$J+}

interface

type
  /// <summary>The size of the screen, as the writable typed constants of the real unit</summary>
  TGameDefState = class sealed
  public
    const
      SCREENWIDTH: Integer = 640;
      SCREENHEIGHT: Integer = 400;
      zaxisshift: boolean = true;
  end;

implementation

end.