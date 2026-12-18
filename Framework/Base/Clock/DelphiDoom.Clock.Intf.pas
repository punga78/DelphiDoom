{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - the contracts                                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.Intf;

interface

type
  /// <summary>
  ///   Where time comes from: a counter that only goes forward, the number of its steps in a
  ///   second, and a way to let the thread rest
  /// </summary>
  IClockSource = interface
    ['{6D2B1F40-9A3C-4E57-B8D1-3C70A5E92F14}']
    /// <summary>Steps of the counter in one second; it may change if the source has to switch to a worse counter</summary>
    function GetFrequency: Int64;
    /// <summary>The counter now</summary>
    function Read: Int64;
    /// <summary>
    /// Rests the thread through the counters of the system; the real source calls the Sleep of Windows.
    /// </summary>
    procedure Sleep(AMilliseconds: Integer);
    /// <summary>
    /// Counter steps per second: the performance frequency, or 1000 once the source has fallen back to
    /// milliseconds.
    /// </summary>
    property Frequency: Int64 read GetFrequency;
  end;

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

  /// <summary>The calls of the system that change how fine its timer is (timeBeginPeriod and timeEndPeriod)</summary>
  ITimerResolutionSystem = interface
    ['{B3A5C8E1-4D27-4F90-8A16-7E02D95C4B38}']
    /// <summary>Asks for a timer of this many milliseconds; false if the system refuses</summary>
    function BeginPeriod(AMilliseconds: Integer): Boolean;
    /// <summary>Gives back a period that BeginPeriod granted</summary>
    procedure EndPeriod(AMilliseconds: Integer);
  end;

  /// <summary>What a request for a finer timer gives back: the timer stays fine until the last reference goes</summary>
  ITimerResolutionLease = interface
    /// <summary>
    /// True if the system accepted the request when the lease was made, so a period is held until it is
    /// released.
    /// </summary>
    ['{5E91D7B2-0C34-48A6-B2F5-1A8C60E39D74}']
    function IsGranted: Boolean;
    /// <summary>
    /// The timer period that was asked for, in milliseconds (at least 1).
    /// </summary>
    function Milliseconds: Integer;
  end;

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
