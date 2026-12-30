{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of v_video for the per-game OpenGL scene tests        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\v_video.pas in DelphiDoom.Tests.OpenGl.<Game> only: the number of gamma levels.
unit v_video;

{$I Doom32.inc}

interface

const
  GAMMASIZE = 5;

type
  /// <summary>
  ///   The class of the real unit (issue #277): only the stretch of the status bar and the measures of
  ///   the screens, given by the test
  /// </summary>
  TVideoRoutines = class sealed
  public
    class var
      /// <summary>What V_GetScreenWidth gives, for every screen</summary>
      ScreenWidth: Integer;
      /// <summary>What V_GetScreenHeight gives, for every screen</summary>
      ScreenHeight: Integer;
{$WRITEABLECONST ON}
    const
      statusbarstretch: boolean = true;
{$WRITEABLECONST OFF}
    /// <summary>ScreenWidth</summary>
    class function V_GetScreenWidth(const AScreen: Integer): Integer; static;
    /// <summary>ScreenHeight</summary>
    class function V_GetScreenHeight(const AScreen: Integer): Integer; static;
  end;

implementation

class function TVideoRoutines.V_GetScreenWidth(const AScreen: Integer): Integer;
begin
  Result := ScreenWidth;
end;

class function TVideoRoutines.V_GetScreenHeight(const AScreen: Integer): Integer;
begin
  Result := ScreenHeight;
end;

end.