{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - the counters of Windows                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.WindowsCounters;

{$I DelphiDoom.Clock.inc}

interface

uses
  DelphiDoom.Clock.Intf,
  DelphiDoom.Clock.ClockCounters.Intf;

type
  /// <summary>QueryPerformanceFrequency, QueryPerformanceCounter, GetTickCount and Sleep</summary>
  TWindowsClockCounters = class(TInterfacedObject, IClockCounters)
  public
    /// <summary>
    /// Reads the frequency of the high resolution counter; AFrequency is 0 and the result False if
    /// there is none.
    /// </summary>
    function QueryFrequency(out AFrequency: Int64): Boolean;
    /// <summary>
    /// Reads the high resolution counter; ACounter is 0 and the result False if the read fails.
    /// </summary>
    function QueryCounter(out ACounter: Int64): Boolean;
    /// <summary>
    /// Milliseconds since the system started, a 32-bit value that wraps around after about 49 days.
    /// </summary>
    function TickCount: Cardinal;
    /// <summary>
    /// Calls the Sleep of Windows; the precision depends on the timer period in force.
    /// </summary>
    procedure Sleep(AMilliseconds: Integer);
  end;

implementation

uses
  Winapi.Windows;

{ TWindowsClockCounters }

function TWindowsClockCounters.QueryFrequency(out AFrequency: Int64): Boolean;
begin
  AFrequency := 0;
  Result := QueryPerformanceFrequency(AFrequency);
end;

function TWindowsClockCounters.QueryCounter(out ACounter: Int64): Boolean;
begin
  ACounter := 0;
  Result := QueryPerformanceCounter(ACounter);
end;

function TWindowsClockCounters.TickCount: Cardinal;
begin
  Result := GetTickCount;
end;

procedure TWindowsClockCounters.Sleep(AMilliseconds: Integer);
begin
  Winapi.Windows.Sleep(AMilliseconds);
end;

end.
