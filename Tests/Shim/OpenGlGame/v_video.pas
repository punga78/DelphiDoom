{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of v_video for the per-game OpenGL scene tests        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\v_video.pas in DelphiDoom.Tests.OpenGl.<Game> only: the number of gamma levels.
unit v_video;

interface

const
  GAMMASIZE = 5;

type
  /// <summary>The class of the real unit (issue #277): only the stretch of the status bar</summary>
  TVideoRoutines = class sealed
  public
{$WRITEABLECONST ON}
    const
      statusbarstretch: boolean = true;
{$WRITEABLECONST OFF}
  end;

implementation

end.