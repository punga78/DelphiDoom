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
//  Rendering debug
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_debug;

{$I Doom32.inc}

interface

{$IFDEF DEBUG}
uses
  d_delphi,
  r_visplanes;

//==============================================================================
//
// R_DebugCheckVisPlane
//
//==============================================================================
procedure R_DebugCheckVisPlane(const APl: Pvisplane_t);

//==============================================================================
//
// R_CheckClipTable
//
//==============================================================================
procedure R_CheckClipTable(const ATbl: PSmallIntArray; const AA1, AA2: integer);

//==============================================================================
//
// R_CheckClipItem
//
//==============================================================================
procedure R_CheckClipItem(const AX: PSmallInt);
{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererDebug = class sealed
  public
{$IFDEF DEBUG}
    /// <summary>Checks the integrity of a visplane</summary>
    class procedure R_DebugCheckVisPlane(const APl: Pvisplane_t); static;
    /// <summary>Checks the integrity of a clipping table</summary>
    class procedure R_CheckClipTable(const ATbl: PSmallIntArray; const AA1, AA2: integer); static;
    /// <summary>Checks one item of a clipping table</summary>
    class procedure R_CheckClipItem(const AX: PSmallInt); static;
{$ENDIF}
  end;

implementation

{$IFDEF DEBUG}
uses
  i_system,
  r_draw;

{$IFDEF DEBUG}
procedure R_DebugCheckVisPlane(const APl: Pvisplane_t);
begin
  TRendererDebug.R_DebugCheckVisPlane(APl);
end;

procedure R_CheckClipTable(const ATbl: PSmallIntArray; const AA1, AA2: integer);
begin
  TRendererDebug.R_CheckClipTable(ATbl, AA1, AA2);
end;

procedure R_CheckClipItem(const AX: PSmallInt);
begin
  TRendererDebug.R_CheckClipItem(AX);
end;

{$ENDIF}

//==============================================================================
//
// R_DebugCheckVisPlane
//
//==============================================================================
class procedure TRendererDebug.R_DebugCheckVisPlane(const APl: Pvisplane_t);
{$IFNDEF OPENGL}
var
  LI: integer;
{$ENDIF}
begin
  // The OpenGL visplane has no top/bottom columns: there is nothing to check.
{$IFNDEF OPENGL}
  for LI := APl.minx - 1 to APl.maxx + 1 do
  begin
    if APl.top[LI] > TRendererDraw.viewheight then
      if APl.top[LI] <> VISEND then
      begin
        I_Warning('R_DebugCheckVisPlane(): Invalid visplane'#13#10);
        exit;
      end;
    if APl.bottom[LI] > TRendererDraw.viewheight then
      if APl.bottom[LI] <> VISEND then
      begin
        I_Warning('R_DebugCheckVisPlane(): Invalid visplane'#13#10);
        exit;
      end;
  end;
{$ENDIF}
end;

//==============================================================================
//
// R_CheckClipTable
//
//==============================================================================
class procedure TRendererDebug.R_CheckClipTable(const ATbl: PSmallIntArray; const AA1, AA2: integer);
var
  LI: integer;
begin
  if AA1 < 0 then
  begin
    I_Warning('R_CheckClipTable(): Invalid cliptable'#13#10);
    exit;
  end;

  if AA2 >= TRendererDraw.viewwidth then
  begin
    I_Warning('R_CheckClipTable(): Invalid cliptable'#13#10);
    exit;
  end;

  for LI := AA1 to AA2 do
    if ATbl[LI] > TRendererDraw.viewheight then
    begin
      I_Warning('R_CheckClipTable(): Invalid cliptable'#13#10);
      exit;
    end;
end;

//==============================================================================
//
// R_CheckClipItem
//
//==============================================================================
class procedure TRendererDebug.R_CheckClipItem(const AX: PSmallInt);
begin
  if AX^ > TRendererDraw.viewheight then
    I_Warning('R_CheckClipItem(): Invalid clipitem'#13#10);
end;

{$ENDIF}
end.
