//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//   Notifications
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit d_notifications;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Video.Intf;

//==============================================================================
//
// D_ConfigureNotifications
// The deferred notifications (composition root): D_NotifyVideoModeChange and
// D_RunNotifications need them
//
//==============================================================================
procedure D_ConfigureNotifications(const ANotifications: IDeferredNotifications);

//==============================================================================
//
// D_NotifyVideoModeChange
//
//==============================================================================
procedure D_NotifyVideoModeChange(const ANewWidth, ANewHeight: integer);

//==============================================================================
//
// D_NotifyGLDisplayMode
// Declared in the two programs (issue #252): only the OpenGL renderer calls it
//
//==============================================================================
procedure D_NotifyGLDisplayMode;

//==============================================================================
//
// D_RunNotifications
//
//==============================================================================
procedure D_RunNotifications;

implementation

uses
  i_system;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TDNotificationsData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      deferrednotifications: IDeferredNotifications = nil;
  end;

//==============================================================================
//
// D_ConfigureNotifications
//
//==============================================================================
procedure D_ConfigureNotifications(const ANotifications: IDeferredNotifications);
begin
  TDNotificationsData.deferrednotifications := ANotifications;
end;

//==============================================================================
//
// D_CheckNotifications
//
//==============================================================================
procedure D_CheckNotifications;
begin
  if not Assigned(TDNotificationsData.deferrednotifications) then
    I_Error('The notifications are not configured (ComposeEngine was not called)');
end;

//==============================================================================
//
// D_NotifyVideoModeChange
//
//==============================================================================
procedure D_NotifyVideoModeChange(const ANewWidth, ANewHeight: integer);
begin
  D_CheckNotifications;
  TDNotificationsData.deferrednotifications.NotifyVideoModeChange(ANewWidth, ANewHeight);
end;

//==============================================================================
//
// D_NotifyGLDisplayMode
//
//==============================================================================
procedure D_NotifyGLDisplayMode;
begin
  D_CheckNotifications;
  TDNotificationsData.deferrednotifications.NotifyGLDisplayMode;
end;

//==============================================================================
//
// D_RunNotifications
//
//==============================================================================
procedure D_RunNotifications;
begin
  D_CheckNotifications;
  TDNotificationsData.deferrednotifications.Run;
end;

end.