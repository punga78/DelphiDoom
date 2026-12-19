{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.RaceSettings.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types,
  DelphiDoom.Racing.RaceState.Intf;

type
  /// <summary>The state of the race with the writing side: what the game does when a race starts and at every tic</summary>
  IRacingRaceSettings = interface(IRacingRaceState)
    /// <summary>Sets the status of the race.</summary>
    ['{91D40B7E-3C58-4F12-A6E9-D07B5C2A8E31}']
    procedure SetStatus(AValue: TRacingStatus);
    /// <summary>Sets the type of car.</summary>
    procedure SetCarType(AValue: TRacingCarType);
    /// <summary>Sets the type of game.</summary>
    procedure SetGameType(AValue: TRacingGameType);
    /// <summary>Sets the type of transmission.</summary>
    procedure SetTransmissionType(AValue: Integer);
    /// <summary>Sets the number of laps.</summary>
    procedure SetNumLaps(AValue: Integer);
    /// <summary>Sets the time of the race.</summary>
    procedure SetRaceTime(AValue: Integer);
    /// <summary>Sets the time of the level.</summary>
    procedure SetLevelTime(AValue: Integer);
    /// <summary>Sets the skill.</summary>
    procedure SetSkill(AValue: TRacingSkill);
    /// <summary>Sets the episode.</summary>
    procedure SetEpisode(AValue: Integer);
    /// <summary>Sets the map.</summary>
    procedure SetMap(AValue: Integer);
  end;

implementation

end.
