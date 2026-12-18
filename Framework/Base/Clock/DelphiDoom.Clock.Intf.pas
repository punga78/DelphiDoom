{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - the contracts                                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.Intf;

{$I DelphiDoom.Clock.inc}

interface

type
  /// <summary>The time of the program: seconds from the first time somebody asked</summary>
  IClock = interface
    ['{A04E7C93-5B1D-4F28-9C66-D8E31B7A0F52}']
    /// <summary>Seconds from the first reading; the first reading is 0</summary>
    function Seconds: Double;
    /// <summary>Whole steps of a rate (for example 35 tics per second) since the first reading</summary>
    function Steps(ARate: Integer): Integer;
    /// <summary>Steps of a rate with a fixed point part: Seconds * ARate * AScale, truncated</summary>
    function ScaledSteps(ARate, AScale: Integer): Integer;
    /// <summary>
    /// Rests the thread through the source; the manual clock only advances its time instead.
    /// </summary>
    procedure Sleep(AMilliseconds: Integer);
    /// <summary>Waits for a number of milliseconds, giving the processor back all the time</summary>
    procedure Wait(AMilliseconds: Integer);
  end;

implementation

end.
