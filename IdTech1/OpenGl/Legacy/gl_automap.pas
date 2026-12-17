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
//   OpenGL AutoMap
//   Facade: the items of a frame are kept by IdTech1\GlAutomap (IGlAutomapDisplayList)
//   and drawn by TEngineGlAutomapPainter (IGlAutomapPainter)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_automap;

{$I Doom32.inc}

interface

uses
  r_defs,
  DelphiDoom.GlAutomap.Intf;

//==============================================================================
//
// gld_ConfigureAutomap
//
// The list of the items of a frame (IdTech1\GlAutomap) and what draws them: the
// composition root calls this, without it gld_InitAutomap stops with I_Error
//
//==============================================================================
procedure gld_ConfigureAutomap(const AList: IGlAutomapDisplayList; const APainter: IGlAutomapPainter);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlAutomapRoutines = class sealed
  public
    /// <summary>Prepares the list of the automap items</summary>
    class procedure gld_InitAutomap; static;
    /// <summary>Releases the list of the automap items</summary>
    class procedure gld_ShutDownAutomap; static;
    /// <summary>Starts the automap of a frame with its background</summary>
    class procedure gld_ClearAMBuffer(const AFw, AFh: integer; const ACc: Cardinal); static;
    /// <summary>Adds a line to the automap of the frame</summary>
    class procedure gld_AddAutomapLine(const AX1, AY1, AX2, AY2: integer; const ACc: Cardinal); static;
    /// <summary>Adds a patch to the automap of the frame</summary>
    class procedure gld_AddAutomapPatch(const AX, AY: integer; const ALump: integer); static;
    /// <summary>Adds a textured triangle to the automap of the frame</summary>
    class procedure gld_AddAutomapTriangle(
      const AX1, AY1, AU1, AV1: integer;
      const AX2, AY2, AU2, AV2: integer;
      const AX3, AY3, AU3, AV3: integer;
      const ACc: Cardinal; const ALump: integer; const ASec: Psector_t); static;
    /// <summary>Draws the automap of the frame</summary>
    class procedure gld_DrawAutomap; static;
  end;


implementation

uses
  i_system,
  DelphiDoom.GlAutomap.Types;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TGlAutomapData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (gld_ConfigureAutomap)
      gld_automaplist: IGlAutomapDisplayList = nil;
      gld_automappainter: IGlAutomapPainter = nil;
  end;

//==============================================================================
//
// gld_ConfigureAutomap
//
//==============================================================================
procedure gld_ConfigureAutomap(const AList: IGlAutomapDisplayList; const APainter: IGlAutomapPainter);
begin
  TGlAutomapData.gld_automaplist := AList;
  TGlAutomapData.gld_automappainter := APainter;
end;

//==============================================================================
//
// gld_InitAutomap
//
//==============================================================================
class procedure TGlAutomapRoutines.gld_InitAutomap;
begin
  // checked here, once, and not at every line of the map
  if (not Assigned(TGlAutomapData.gld_automaplist)) or (not Assigned(TGlAutomapData.gld_automappainter)) then
    I_Error('gld_InitAutomap(): the automap is not configured (ComposeEngine was not called)');
  TGlAutomapData.gld_automaplist.Clear;
end;

//==============================================================================
//
// gld_ShutDownAutomap
//
//==============================================================================
class procedure TGlAutomapRoutines.gld_ShutDownAutomap;
begin
  if Assigned(TGlAutomapData.gld_automaplist) then
    TGlAutomapData.gld_automaplist.Release;
end;

//==============================================================================
//
// gld_ClearAMBuffer
//
//==============================================================================
class procedure TGlAutomapRoutines.gld_ClearAMBuffer(const AFw, AFh: integer; const ACc: Cardinal);
begin
  TGlAutomapData.gld_automaplist.AddBackground(AFw, AFh, ACc);
end;

//==============================================================================
//
// gld_AddAutomapLine
//
//==============================================================================
class procedure TGlAutomapRoutines.gld_AddAutomapLine(const AX1, AY1, AX2, AY2: integer; const ACc: Cardinal);
begin
  TGlAutomapData.gld_automaplist.AddLine(AX1, AY1, AX2, AY2, ACc);
end;

//==============================================================================
//
// gld_AddAutomapPatch
//
//==============================================================================
class procedure TGlAutomapRoutines.gld_AddAutomapPatch(const AX, AY: integer; const ALump: integer);
begin
  TGlAutomapData.gld_automaplist.AddPatch(AX, AY, ALump);
end;

class procedure TGlAutomapRoutines.gld_AddAutomapTriangle(
  const AX1, AY1, AU1, AV1: integer;
  const AX2, AY2, AU2, AV2: integer;
  const AX3, AY3, AU3, AV3: integer;
  const ACc: Cardinal; const ALump: integer; const ASec: Psector_t);
var
  LFloor: TGlAutomapFloor;
begin
  // what the drawing read from the sector is read here: nothing moves between the two in a frame
  LFloor.Flat := ASec.floorpic;
  LFloor.Ripples := ASec.renderflags and SRF_RIPPLE_FLOOR <> 0;
{$IFDEF DOOM_OR_STRIFE}
  LFloor.OffsetX := ASec.floor_xoffs;
  LFloor.OffsetY := ASec.floor_yoffs;
{$ELSE}
  LFloor.OffsetX := 0;
  LFloor.OffsetY := 0;
{$ENDIF}
  LFloor.Angle := ASec.floorangle;
  LFloor.AngleX := ASec.flooranglex;
  LFloor.AngleY := ASec.floorangley;

  TGlAutomapData.gld_automaplist.AddTriangle(
    AX1, AY1, AU1, AV1,
    AX2, AY2, AU2, AV2,
    AX3, AY3, AU3, AV3,
    ACc, ALump, LFloor);
end;

//==============================================================================
//
// gld_DrawAutomap
//
//==============================================================================
class procedure TGlAutomapRoutines.gld_DrawAutomap;
begin
  TGlAutomapData.gld_automappainter.Paint(TGlAutomapData.gld_automaplist.First, TGlAutomapData.gld_automaplist.Count);
  TGlAutomapData.gld_automaplist.Clear;
end;

end.
