{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Track.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The path that the cars of the computer follow, and the laps (the old speed_path)</summary>
  IRacingTrack = interface
    ['{5E91B7D3-C406-4A28-8F5D-0B3A7C2E9164}']
    /// <summary>Takes the points of the track in the order of the map and orders them as a lap. False if there are none</summary>
    function Load(const APoints: array of TRacingPathPoint): Boolean;
    /// <summary>Returns the number of points of the path.</summary>
    function PathCount: Integer;
    /// <summary>A point of the path (the record belongs to the track and stays valid until the next Load)</summary>
    function GetPath(AIndex: Integer): PRacingPath;
    /// <summary>The index of the point of the path that a car at (AX, AY) has to go to (the old SH_GetNextPath)</summary>
    function GetNextPath(AX, AY: TFixed): Integer;
    /// <summary>Counts the laps and the times of a car (the old SH_NotifyPath)</summary>
    procedure Notify(var ACar: TRacingCarState);
    /// <summary>The times of the laps of a car (the old SH_GetTimeLaps)</summary>
    procedure GetLapTimes(const ACar: TRacingCarState; out ATimes: TRacingLapTimes);
    /// <summary>
    ///   Puts the cars in order and gives the position (from 1) of each (the old
    ///   SH_CalculatePositions); the items are in the order of the race
    /// </summary>
    function CalculatePositions(const ACars: array of TRacingPositionInput): TArray<TRacingPositionItem>;
  end;

implementation

end.
