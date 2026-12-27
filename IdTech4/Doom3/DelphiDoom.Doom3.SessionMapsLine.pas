{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the line of the maps of a run with -events     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionMapsLine;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.Session;

type
  /// <summary>
  ///   What a run with recorded events says of the session at the end: with them the program goes on when the map is
  ///   no longer in game (the restart menu, the main menu), so the frames of the program and of the game differ
  /// </summary>
  TD3SessionMapsLine = class
  public
    /// <summary>
    ///   <c>session maps: N frames of the program, G game frames; M maps loaded, R restarts, A autosaves</c>
    /// </summary>
    class function Line(const ASession: TD3Session; const AProgramFrames: Integer): string; static;
  end;

implementation

uses
  System.SysUtils;

const
  SSessionMaps = 'session maps: %d frames of the program, %d game frames; %d maps loaded, %d restarts, %d autosaves';

class function TD3SessionMapsLine.Line(const ASession: TD3Session; const AProgramFrames: Integer): string;
begin
  Result := Format(SSessionMaps, [AProgramFrames, ASession.GameFrames, ASession.MapLoads, ASession.Restarts,
    ASession.Autosaves]);
end;

end.
