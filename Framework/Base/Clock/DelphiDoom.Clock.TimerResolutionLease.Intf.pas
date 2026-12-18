{******************************************************************************}
{                                                                              }
{  DelphiDoom: clock library - ITimerResolutionLease                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Clock.TimerResolutionLease.Intf;

{$I DelphiDoom.Clock.inc}

interface

type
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

implementation

end.
