{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - IClockCounters                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.ClockCounters.Intf;

{$I DelphiDoom.Clock.inc}

interface

type
  /// <summary>
  ///   The counters of the system that a performance source reads: the high resolution one,
  ///   which may be missing or fail, and the one of the milliseconds, which is always there
  /// </summary>
  IClockCounters = interface
    ['{3F8E6C21-7D45-4B9A-A0E3-9C51D2B47F06}']
    /// <summary>Steps of the high resolution counter in a second; False if there is none</summary>
    function QueryFrequency(out AFrequency: Int64): Boolean;
    /// <summary>The high resolution counter now; False if it could not be read</summary>
    function QueryCounter(out ACounter: Int64): Boolean;
    /// <summary>Milliseconds since the system started</summary>
    function TickCount: Cardinal;
    /// <summary>
    /// Passes the wait to the Sleep of Windows; the real resolution depends on the timer period in
    /// force.
    /// </summary>
    procedure Sleep(AMilliseconds: Integer);
  end;

implementation

end.
