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

{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererDebug = class sealed
  public
{$IFDEF DEBUG}
    /// <summary>
    ///   Checks the integrity of the columns ATop and ABottom of a visplane from AMinX - 1 to AMaxX + 1 (the
    ///   columns and the limits are given, not the visplane: the OpenGL visplane has none of them)
    /// </summary>
    class procedure R_DebugCheckVisPlane(const ATop, ABottom: Pvisindex_tArray; const AMinX, AMaxX: integer); static;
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

//==============================================================================
//
// R_DebugCheckVisPlane
//
//==============================================================================
class procedure TRendererDebug.R_DebugCheckVisPlane(const ATop, ABottom: Pvisindex_tArray;
  const AMinX, AMaxX: integer);
var
  LI: integer;
begin
  for LI := AMinX - 1 to AMaxX + 1 do
  begin
    if ATop[LI] > TRendererDraw.viewheight then
      if ATop[LI] <> VISEND then
      begin
        I_Warning('R_DebugCheckVisPlane(): Invalid visplane'#13#10);
        exit;
      end;
    if ABottom[LI] > TRendererDraw.viewheight then
      if ABottom[LI] <> VISEND then
      begin
        I_Warning('R_DebugCheckVisPlane(): Invalid visplane'#13#10);
        exit;
      end;
  end;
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
