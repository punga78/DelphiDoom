{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.RaceState.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The state of the race that the cars read (the old race and the clocks of the game)</summary>
  IRacingRaceState = interface
    /// <summary>Returns the status of the race.</summary>
    ['{4C1E7A52-91B3-4D68-8F20-5A6B3D9E1C07}']
    function GetStatus: TRacingStatus;
    /// <summary>Returns the type of car of the race.</summary>
    function GetCarType: TRacingCarType;
    /// <summary>Returns the type of game.</summary>
    function GetGameType: TRacingGameType;
    /// <summary>Returns the type of transmission.</summary>
    function GetTransmissionType: Integer;
    /// <summary>Returns the number of laps.</summary>
    function GetNumLaps: Integer;
    /// <summary>Returns the time of the race.</summary>
    function GetRaceTime: Integer;
    /// <summary>Returns the time of the level.</summary>
    function GetLevelTime: Integer;
    /// <summary>Returns the skill.</summary>
    function GetSkill: TRacingSkill;
    /// <summary>Returns the episode.</summary>
    function GetEpisode: Integer;
    /// <summary>Returns the map.</summary>
    function GetMap: Integer;
    /// <summary>Waiting at the start, racing, or the player has finished</summary>
    property Status: TRacingStatus read GetStatus;
    /// <summary>The family of cars of the race</summary>
    property CarType: TRacingCarType read GetCarType;
    /// <summary>The type of game.</summary>
    property GameType: TRacingGameType read GetGameType;
    /// <summary>RACING_TRANSMISSION_AUTOMATIC or RACING_TRANSMISSION_MANUAL</summary>
    property TransmissionType: Integer read GetTransmissionType;
    /// <summary>The number of laps of the race.</summary>
    property NumLaps: Integer read GetNumLaps;
    /// <summary>The tics since the start of the race</summary>
    property RaceTime: Integer read GetRaceTime;
    /// <summary>The tics since the start of the level</summary>
    property LevelTime: Integer read GetLevelTime;
    /// <summary>The skill of the race.</summary>
    property Skill: TRacingSkill read GetSkill;
    /// <summary>The episode of the race.</summary>
    property Episode: Integer read GetEpisode;
    /// <summary>The map of the episode.</summary>
    property Map: Integer read GetMap;
  end;

implementation

end.
