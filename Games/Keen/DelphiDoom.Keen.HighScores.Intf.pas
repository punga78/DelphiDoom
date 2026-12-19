{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.HighScores.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>The scores (HighScore Scores[] of id_us.c) and their screen</summary>
  IKeenHighScores = interface
    /// <summary>Returns the high score at the given position.</summary>
    ['{F8D21B64-0C93-4A75-B1E8-6A3F47D0C592}']
    function GetScore(AIndex: Integer): TKeenHighScore;
    /// <summary>Sets the high score at the given position.</summary>
    procedure SetScore(AIndex: Integer; const AValue: TKeenHighScore);
    /// <summary>Tells whether the table was modified since it was loaded or saved.</summary>
    function GetDirty: Boolean;
    /// <summary>The place that a score takes in the table (the lower ones go down), -1 if it does not enter</summary>
    function Insert(AScore: Integer; ACompleted: Word): Integer;
    /// <summary>US_DisplayHighScores: AWhich -1 only shows; otherwise that line asks for a name</summary>
    procedure Display(AWhich: Integer);
    /// <summary>US_CheckHighScore</summary>
    procedure Check(AScore: Integer; ACompleted: Word);
    /// <summary>High score at the given position.</summary>
    property Scores[AIndex: Integer]: TKeenHighScore read GetScore write SetScore;
    /// <summary>Whether the table was modified since it was loaded or saved.</summary>
    property Dirty: Boolean read GetDirty;
  end;

implementation

end.
