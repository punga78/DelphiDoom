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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_adjust;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TTextureAdjustRoutines = class sealed
  public
    class var
      // issue #277: the former unit variable (same address)
      autoadjustmissingtextures: boolean;
  public
    /// <summary>Gives a texture to the sides that are visible and have none</summary>
    class procedure P_AdjustMissingTextures; static;
  end;

implementation

uses
  r_defs,
  p_setup;

//==============================================================================
//
// P_AdjustMissingTextures()
//
// JVAL: Try to adjust missing textures
//
//==============================================================================
class procedure TTextureAdjustRoutines.P_AdjustMissingTextures;
var
  LI, LJ: integer;
  LLd, LSld: Pline_t;
  LSec: Psector_t;
begin
  LLd := @TSetupBaseRoutines.lines[0];
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    if (Assigned(LLd.frontsector)) and (Assigned(LLd.backsector)) then
      if (LLd.sidenum[0] >= 0) and (LLd.sidenum[1] >= 0) then
      begin
        // First pass: if missing toptexture/bottomtexture then
        // if the opposite sidedef has texture then use it!
        if (LLd.frontsector.ceilingheight < LLd.backsector.ceilingheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture = 0 then
             TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture;
        if (LLd.frontsector.floorheight > LLd.backsector.floorheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture = 0 then
             TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture;
        if (LLd.frontsector.ceilingheight > LLd.backsector.ceilingheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture = 0 then
             TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture;
        if (LLd.frontsector.floorheight < LLd.backsector.floorheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture = 0 then
             TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture;

        // Second pass, try to find a toptexture from other lines in sector
        if (LLd.frontsector.ceilingheight < LLd.backsector.ceilingheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture = 0 then
          begin
            LSec := LLd.backsector;
            for LJ := 0 to LSec.linecount - 1 do
            begin
              LSld := LSec.lines[LJ];
              if LSld.frontsector = LLd.frontsector then
                if LSld.sidenum[1] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[1]].toptexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LSld.sidenum[1]].toptexture;
                    break;
                  end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture = 0 then
            begin
              for LJ := 0 to LSec.linecount - 1 do
              begin
                LSld := LSec.lines[LJ];
                if LSld.sidenum[1] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[1]].toptexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LSld.sidenum[1]].toptexture;
                    break;
                  end;
                if LSld.sidenum[0] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[0]].toptexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LSld.sidenum[0]].toptexture;
                    break;
                  end;
              end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture = 0 then
              TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture = 0 then
              if LLd.sidenum[0] >= 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture = 0 then
              if LLd.sidenum[0] >= 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture;
          end;

        if (LLd.frontsector.floorheight > LLd.backsector.floorheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture = 0 then
          begin
            LSec := LLd.backsector;
            for LJ := 0 to LSec.linecount - 1 do
            begin
              LSld := LSec.lines[LJ];
              if LSld.frontsector = LLd.frontsector then
                if LSld.sidenum[1] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[1]].bottomtexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LSld.sidenum[1]].bottomtexture;
                    break;
                  end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture = 0 then
            begin
              for LJ := 0 to LSec.linecount - 1 do
              begin
                LSld := LSec.lines[LJ];
                if LSld.sidenum[1] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[1]].bottomtexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LSld.sidenum[1]].bottomtexture;
                    break;
                  end;
                if LSld.sidenum[0] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[0]].bottomtexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LSld.sidenum[0]].bottomtexture;
                    break;
                  end;
              end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture = 0 then
              TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture = 0 then
              if LLd.sidenum[0] >= 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture = 0 then
              if LLd.sidenum[0] >= 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture;
          end;

        if (LLd.frontsector.ceilingheight > LLd.backsector.ceilingheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture = 0 then
          begin
            LSec := LLd.frontsector;
            for LJ := 0 to LSec.linecount - 1 do
            begin
              LSld := LSec.lines[LJ];
              if LSld.backsector = LLd.backsector then
                if LSld.sidenum[0] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[0]].toptexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LSld.sidenum[0]].toptexture;
                    break;
                  end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture = 0 then
            begin
              for LJ := 0 to LSec.linecount - 1 do
              begin
                LSld := LSec.lines[LJ];
                if LSld.sidenum[0] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[0]].toptexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LSld.sidenum[0]].toptexture;
                    break;
                  end;
                if LSld.sidenum[1] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[1]].toptexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LSld.sidenum[1]].toptexture;
                    break;
                  end;
              end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture = 0 then
              TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture = 0 then
              if LLd.sidenum[1] > 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture = 0 then
              if LLd.sidenum[1] > 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture;
          end;

        if (LLd.frontsector.floorheight < LLd.backsector.floorheight) then
          if TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture = 0 then
          begin
            LSec := LLd.frontsector;
            for LJ := 0 to LSec.linecount - 1 do
            begin
              LSld := LSec.lines[LJ];
              if LSld.backsector = LLd.backsector then
                if LSld.sidenum[0] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[0]].bottomtexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LSld.sidenum[0]].bottomtexture;
                    break;
                  end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture = 0 then
            begin
              for LJ := 0 to LSec.linecount - 1 do
              begin
                LSld := LSec.lines[LJ];
                if LSld.sidenum[0] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[0]].bottomtexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LSld.sidenum[0]].bottomtexture;
                    break;
                  end;
                if LSld.sidenum[1] >= 0 then
                  if TSetupBaseRoutines.sides[LSld.sidenum[1]].bottomtexture > 0 then
                  begin
                    TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LSld.sidenum[1]].bottomtexture;
                    break;
                  end;
              end;
            end;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture = 0 then
              TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[0]].toptexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture = 0 then
              if LLd.sidenum[1] >= 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].toptexture;
            if TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture = 0 then
              if LLd.sidenum[1] >= 0 then
                TSetupBaseRoutines.sides[LLd.sidenum[0]].bottomtexture := TSetupBaseRoutines.sides[LLd.sidenum[1]].bottomtexture;
          end;

      end;
    inc(LLd);
  end;

end;

end.
