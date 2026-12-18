{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - IClockSource                                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.ClockSource.Intf;

{$I DelphiDoom.Clock.inc}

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

implementation

end.
