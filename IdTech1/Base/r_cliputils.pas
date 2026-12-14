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
//  Clipper utilities for 3d floors & slopes
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_cliputils;

interface

uses
  m_fixed,
  r_clipper,
  r_defs;

const
  POINTBITS = 13;
  POINTUNIT = 1 shl POINTBITS;

const
  MAXZ = FRACUNIT * 16384;

type
  /// <summary>Clipper points of the map vertexes, relative to the view point (3d floors and slopes)</summary>
  TClipperUtils = class sealed
  public
    /// <summary>Clipper point of a map vertex</summary>
    class function R_MakeClipperPoint(AVertex: Pvertex_t): TIntPoint; overload; static;
    /// <summary>Clipper point of a map position</summary>
    class function R_MakeClipperPoint(const AX, AY: fixed_t): TIntPoint; overload; static;
  end;

const
  MAXSUBSECTORPOINTS = 16384;

implementation

uses
  r_main;

//==============================================================================
//
// R_MakeClipperPoint
//
//==============================================================================
class function TClipperUtils.R_MakeClipperPoint(AVertex: Pvertex_t): TIntPoint;
begin
  result.X := (AVertex.x - TRendererMain.viewx) div POINTUNIT;
  result.Y := (AVertex.y - TRendererMain.viewy) div POINTUNIT;
end;

//==============================================================================
//
// R_MakeClipperPoint
//
//==============================================================================
class function TClipperUtils.R_MakeClipperPoint(const AX, AY: fixed_t): TIntPoint;
begin
  result.X := (AX  - TRendererMain.viewx) div POINTUNIT;
  result.Y := (AY  - TRendererMain.viewy) div POINTUNIT;
end;

end.
