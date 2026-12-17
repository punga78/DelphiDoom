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
// DESCRIPTION:
//  Change display mode
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit v_displaymode;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Console.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TDisplayModeRoutines = class sealed
  strict private
    class function V_Console: IEngineConsole; static;
  public
    /// <summary>Changes the resolution of the screen, clamped to the limits; false when nothing changes</summary>
    class function V_SetDisplayMode(const ANewwidth, ANewheight: integer): boolean; static;
    /// <summary>Recreates screens and renderer buffers at the given resolution</summary>
    class function V_DoSetDisplayMode(const ANewwidth, ANewheight: integer): boolean; static;
    /// <summary>Receives the console from the composition root</summary>
    class procedure V_ConfigureConsole(const AConsole: IEngineConsole); static;
  end;

implementation

uses
  DelphiDoom.Video.DisplayModeClamp,
  am_map,
  doomdef,
  i_system,
  mt_utils,
  i_video,
  psi_overlay,
  r_main,
{$IFDEF DOOM}
  r_defs,
{$ENDIF}
  r_depthbuffer,
  r_cache_main,
  r_slopes,
  r_3dfloors,
  r_col_fz,
  r_data,
  r_fake3d,
  r_things,
  r_plane,
  v_video;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TDisplayModeData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root
      v_console_ref: IEngineConsole = nil;
  end;

//==============================================================================
//
// V_ConfigureConsole
//
//==============================================================================
class procedure TDisplayModeRoutines.V_ConfigureConsole(const AConsole: IEngineConsole);
begin
  TDisplayModeData.v_console_ref := AConsole;
end;

//==============================================================================
//
// V_Console
//
//==============================================================================
class function TDisplayModeRoutines.V_Console: IEngineConsole;
begin
  if not Assigned(TDisplayModeData.v_console_ref) then
    I_Error('V_ConfigureConsole() was not called: the console is missing');
  result := TDisplayModeData.v_console_ref;
end;


//==============================================================================
//
// V_SetDisplayMode
//
//==============================================================================
class function TDisplayModeRoutines.V_SetDisplayMode(const ANewwidth, ANewheight: integer): boolean;
var
  LNwidth, LNheight: integer;
begin
  result := false;

  if (TGameDefState.SCREENWIDTH = ANewwidth) and (TGameDefState.SCREENHEIGHT = ANewheight) then
    exit;

  TVideoDisplayModeClamp.Clamp(ANewwidth, ANewheight, MINWIDTH, MINHEIGHT, MAXWIDTH, MAXHEIGHT, LNwidth, LNheight);

  if (TGameDefState.SCREENWIDTH <> LNwidth) or (TGameDefState.SCREENHEIGHT <> LNheight) then
    result := V_DoSetDisplayMode(LNwidth, LNheight);
end;

//==============================================================================
//
// V_DoSetDisplayMode
//
//==============================================================================
class function TDisplayModeRoutines.V_DoSetDisplayMode(const ANewwidth, ANewheight: integer): boolean;
begin
  TWorkerRoutines.MT_WaitTasks;            // Wait for running tasks to stop
  TRendererDepthBuffer.R_ShutDownDepthBuffer;   // Shut down depthbuffer
  TRendererPlane.R_ClearVisPlanes;        // Clear visplanes (free ::top & ::bottom arrays)
  TRendererSlopes.R_ClearVisSlopes;        // Clear vissplopes (free screenleft, screenright, ds_zleft & ds_zright arrays)
  TRenderer3dFloors.R_ClearVisPlanes3d;      // Clear arrays
  TRendererFake3D.R_ShutDownFake3D;        // Clear fake 3d planes
  TRendererCacheMain.R_Clear32Cache;          // JVAL: unneeded ?
  TAutomapRoutines.AM_Stop;                 // Stop the automap

  TVideoOutputRoutines.I_ShutDownGraphics;      // Shut down graphics

  TGameDefState.SCREENWIDTH := ANewwidth;
  TGameDefState.SCREENHEIGHT := ANewheight;

  TVideoRoutines.V_ReInit;                // Recreate screens

  TVideoOutputRoutines.I_InitGraphics;          // Initialize graphics

{$IFDEF DOOM}
  TRendererDefsState.needsstatusbarback := True;
{$ENDIF}
  TAutomapRoutines.AM_Start;                // Start the automap
  TDisplayModeRoutines.V_Console.AdjustScreenSize;      // Notify console for screen resolution change
  TRendererMain.setsizeneeded := true;   // Set-up new SCREENWIDTH & SCREENHEIGHT
  TRendererDepthBuffer.R_InitDepthBuffer;       // Initialize the depth-buffer
  TRendererFake3D.R_InitFake3D;            // Initialize fake 3d
  TRendererData.R_GameRules.InitFuzzTable;         // Re-calculate fuzz tabble offsets
  TRendererThings.R_InitNegoArray;         // Re-calculate the nego-array
  TScriptOverlayImports.overlay.ReCalcOverlayLookUp;
  result := true;
end;

end.

