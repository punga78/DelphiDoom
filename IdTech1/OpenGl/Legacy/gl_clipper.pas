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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    Handles visibility checks (loosely based on the JDoom clipper, Copyright
//    2003 Tim Stump, see IdTech1\GlMath\DelphiDoom.GlMath.AngleClipper.pas for the
//    notice). The facade of IdTech1\GlMath (IGlAngleClipper): the ranges of angles
//    are in the library, the unit only reads the view of the player.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_clipper;

{$I Doom32.inc}

interface

uses
  tables,
  DelphiDoom.GlMath.Intf;

//==============================================================================
//
// GL_ConfigureClipper
//
//==============================================================================
procedure GL_ConfigureClipper(const AClipper: IGlAngleClipper);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlClipperRoutines = class sealed
  public
    /// <summary>True if a range of view angles is still visible</summary>
    class function gld_clipper_SafeCheckRange(const AStartAngle, AEndAngle: angle_t): boolean; static;
    /// <summary>Marks a range of view angles as hidden</summary>
    class procedure gld_clipper_SafeAddClipRange(const AStartAngle, AEndAngle: angle_t); static;
    /// <summary>Hides the angles outside the view</summary>
    class procedure gld_ClipperAddViewRange; static;
    /// <summary>Releases the clipper</summary>
    class procedure gld_ClipperDone; static;
  end;


implementation

uses
  DelphiDoom.GlMath.ViewAngle,
  i_system,
  r_main;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TGlClipperData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      clipper_service: IGlAngleClipper = nil;
  end;

//==============================================================================
//
// GL_ConfigureClipper
//
//==============================================================================
procedure GL_ConfigureClipper(const AClipper: IGlAngleClipper);
begin
  TGlClipperData.clipper_service := AClipper;
end;

//==============================================================================
//
// gld_clipper_SafeCheckRange
//
//==============================================================================
class function TGlClipperRoutines.gld_clipper_SafeCheckRange(const AStartAngle, AEndAngle: angle_t): boolean;
begin
  result := TGlClipperData.clipper_service.SafeCheckRange(AStartAngle, AEndAngle);
end;

//==============================================================================
//
// gld_clipper_SafeAddClipRange
//
//==============================================================================
class procedure TGlClipperRoutines.gld_clipper_SafeAddClipRange(const AStartAngle, AEndAngle: angle_t);
begin
  TGlClipperData.clipper_service.SafeAddRange(AStartAngle, AEndAngle);
end;

//==============================================================================
//
// gld_ClipperAddViewRange
//
//==============================================================================
class procedure TGlClipperRoutines.gld_ClipperAddViewRange;
var
  LA1: angle_t;
begin
  if not Assigned(TGlClipperData.clipper_service) then
    I_Error('gld_ClipperAddViewRange(): the clipper is not configured (call ComposeEngine first)');

  // JVAL Smooth Look Up/Down: lookdir16 is in 1/32 of a degree
  LA1 := TGlViewAngle.FrustumAngle(TRendererMain.viewplayer.lookdir16, TRendererMain.monitor_relative_aspect);
  TGlClipperData.clipper_service.Clear;
  TGlClipperData.clipper_service.SafeAddRange(TRendererMain.viewangle + LA1, TRendererMain.viewangle - LA1);
end;

//==============================================================================
//
// gld_ClipperDone
//
//==============================================================================
class procedure TGlClipperRoutines.gld_ClipperDone;
begin
  if Assigned(TGlClipperData.clipper_service) then
    TGlClipperData.clipper_service.Release;
end;

end.
