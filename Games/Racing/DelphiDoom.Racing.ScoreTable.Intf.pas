{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.ScoreTable.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The tables of the best times (the old speed_score)</summary>
  IRacingScoreTable = interface
    /// <summary>Returns the table of the records.</summary>
    ['{F4A71E36-8B05-4D92-96C1-3E5B0D8A7F29}']
    function GetRecords: PRacingRecordTable;
    /// <summary>Empties the table of the records.</summary>
    procedure Clear;
    /// <summary>Puts the result of a race in the tables: the laps and the whole race (the old SH_UpdateScoreTable)</summary>
    procedure Update(const AScore: TRacingScore; const ADriverName: string; ASkill: TRacingSkill);
    /// <summary>True if a lap time would enter the table of the best laps (the old SH_CheckLapRecord)</summary>
    function CheckLapRecord(AEpisode, AMap: Integer; ACarType: TRacingCarType; ATime: Integer): Boolean;
    /// <summary>Reads the file of the records; False (and the tables are empty, as the old code left them) if its size is not the one of the table</summary>
    function LoadFromBytes(const ABytes: TBytes): Boolean;
    /// <summary>The file of the records</summary>
    function SaveToBytes: TBytes;
    /// <summary>The tables themselves (they belong to the object)</summary>
    property Records: PRacingRecordTable read GetRecords;
  end;

implementation

end.
