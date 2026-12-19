{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.RaceEvents.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The ground of the track, from the map of the ground (the old SH_GroundTypeAtXY and SH_SlipperFactorAtXY)</summary>
  /// <summary>What the game shows and does when the race goes on (the messages, the results, the exit)</summary>
  IRacingRaceEvents = interface
    ['{2B7D5E81-4A39-4C06-9F1D-83E6A0C57D24}']
    /// <summary>A step of the start: the message "Start your engines", the numbers and "GO!"</summary>
    procedure Countdown(AStep: TRacingCountdownStep);
    /// <summary>The lights are off: the cars can move</summary>
    procedure RaceStarted;
    /// <summary>The player has completed a lap; AIsRecord when it beats the table of the lap records</summary>
    procedure LapCompleted(const AScore: TRacingScore; AIsRecord: Boolean);
    /// <summary>The player has completed the last lap and the result is known (the first one wins)</summary>
    procedure RaceFinished(const AScore: TRacingScore; AWon: Boolean);
    /// <summary>Two cars touched hard enough to slow down: their keys</summary>
    procedure Collision(AKeyA, AKeyB: Cardinal);
    /// <summary>The result has been shown: the level is over</summary>
    procedure LeaveLevel;
  end;

implementation

end.
