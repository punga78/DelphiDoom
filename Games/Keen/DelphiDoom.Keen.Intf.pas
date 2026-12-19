{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The clock of the game (TimeCount, 70 tics a second)</summary>
  IKeenClock = interface
    /// <summary>Returns the current time counter.</summary>
    ['{8A46D1F3-0B97-4E25-83C1-B5F02E9D7A61}']
    function GetTimeCount: Integer;
    /// <summary>Sets the time counter.</summary>
    procedure SetTimeCount(AValue: Integer);
    /// <summary>
    ///   What a loop that waits for TimeCount does between two looks (the C spins; the real clock sleeps, a
    ///   clock of a test moves the time on)
    /// </summary>
    procedure Idle;
    /// <summary>Time counter.</summary>
    property TimeCount: Integer read GetTimeCount write SetTimeCount;
  end;

implementation

end.
