{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - ITimerResolutionSystem                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.TimerResolutionSystem.Intf;

{$I DelphiDoom.Clock.inc}

interface

type
  /// <summary>The calls of the system that change how fine its timer is (timeBeginPeriod and timeEndPeriod)</summary>
  ITimerResolutionSystem = interface
    ['{B3A5C8E1-4D27-4F90-8A16-7E02D95C4B38}']
    /// <summary>Asks for a timer of this many milliseconds; false if the system refuses</summary>
    function BeginPeriod(AMilliseconds: Integer): Boolean;
    /// <summary>Gives back a period that BeginPeriod granted</summary>
    procedure EndPeriod(AMilliseconds: Integer);
  end;

implementation

end.
