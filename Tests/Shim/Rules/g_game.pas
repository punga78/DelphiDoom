{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of g_game for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real g_game in DelphiDoom.Tests.Rules only: the session values that the rules read (the real unit is the game loop).
{$I Doom32.inc}
unit g_game;

interface

uses
  d_player,
  doomdef;

type
  TGameSession = class sealed
  public
    class var NetGame: boolean;
    class var DeathMatch: integer;
    class var DemoPlayback: boolean;
    class var DemoRecording: boolean;
    class var GameState: gamestate_t;
    class var ConsolePlayer: integer;
    class var GameSkill: skill_t;
    class var Players: array[0..MAXPLAYERS - 1] of player_t;
  end;

  /// <summary>
  ///   The routines of the real g_game that the rules call (issue #273: no free delegate any more).
  /// </summary>
  // stile-ok: S05 lo shim imita la unit storica, che ha TGameSession e TGameRoutines
  TGameRoutines = class sealed
  public
    /// <summary>
    ///   No old demo is playing in the rule tests.
    /// </summary>
    class function G_IsOldDemoPlaying: boolean; static;
    /// <summary>
    ///   The engine version of the demo being played: shim_engineversion in the rule tests.
    /// </summary>
    class function G_PlayingEngineVersion: integer; static;
  end;

var
  shim_engineversion: integer = 203;

implementation

class function TGameRoutines.G_PlayingEngineVersion: integer;
begin
  Result := shim_engineversion;
end;

class function TGameRoutines.G_IsOldDemoPlaying: boolean;
begin
  Result := False;
end;

end.