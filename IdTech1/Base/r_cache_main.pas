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
//  32 bit software rendering texture cache
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_cache_main;

{$I Doom32.inc}

interface

//==============================================================================
//
// R_Reset32Cache
//
//==============================================================================
procedure R_Reset32Cache;

//==============================================================================
//
// R_Clear32Cache
//
//==============================================================================
procedure R_Clear32Cache;

//==============================================================================
//
// R_Init32Cache
//
//==============================================================================
procedure R_Init32Cache;

//==============================================================================
//
// R_ShutDown32Cache
//
//==============================================================================
procedure R_ShutDown32Cache;

var
  c_ctot, c_cmiss: int64;
  c_stot, c_smiss: int64;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererCacheMain = class sealed
  public
    /// <summary>Empties the 32 bit texture cache</summary>
    class procedure R_Reset32Cache; static;
    /// <summary>Releases the entries of the 32 bit texture cache</summary>
    class procedure R_Clear32Cache; static;
    /// <summary>Creates the 32 bit texture cache</summary>
    class procedure R_Init32Cache; static;
    /// <summary>Frees the 32 bit texture cache</summary>
    class procedure R_ShutDown32Cache; static;
  private // not strict: the unit reaches them outside the class too
    class procedure R_CmdCacheHit; static;
    class procedure R_CmdResetCacheHit; static;
  end;

implementation

uses
  d_delphi,
  c_cmds,
  r_cache_walls,
  r_cache_flats;

procedure R_Reset32Cache;
begin
  TRendererCacheMain.R_Reset32Cache;
end;

procedure R_Clear32Cache;
begin
  TRendererCacheMain.R_Clear32Cache;
end;

procedure R_Init32Cache;
begin
  TRendererCacheMain.R_Init32Cache;
end;

procedure R_ShutDown32Cache;
begin
  TRendererCacheMain.R_ShutDown32Cache;
end;

//==============================================================================
//
// R_Reset32Cache
//
//==============================================================================
class procedure TRendererCacheMain.R_Reset32Cache;
begin
  TRendererCacheWalls.R_ResetDC32Cache;
  TRendererCacheFlats.R_ResetDS32Cache;
end;

//==============================================================================
//
// R_Clear32Cache
//
//==============================================================================
class procedure TRendererCacheMain.R_Clear32Cache;
begin
  TRendererCacheWalls.R_ClearDC32Cache;
  TRendererCacheFlats.R_ClearDS32Cache;
end;

//==============================================================================
//
// R_ShutDown32Cache
//
//==============================================================================
class procedure TRendererCacheMain.R_ShutDown32Cache;
begin
  TRendererCacheWalls.R_ShutDownDC32Cache;
  TRendererCacheFlats.R_ShutDownDS32Cache;
end;

//==============================================================================
//
// R_CmdCacheHit
//
//==============================================================================
class procedure TRendererCacheMain.R_CmdCacheHit;
var
  LC_tot, LC_miss: int64;
begin
  LC_tot := c_ctot + c_stot;
  if LC_tot <> 0 then
  begin
    if c_ctot <> 0 then
    begin
      printf('Columns:'#13#10);
      printf(' %10d hits'#13#10, [c_ctot - c_cmiss]);
      printf(' %10d misses'#13#10, [c_cmiss]);
      printf(' %10d total'#13#10, [c_ctot]);
      printf(' 32 bit cache hit factor for columns = %2.2f'#13#10, [100 * (c_ctot - c_cmiss) / c_ctot]);
    end;
    if c_stot <> 0 then
    begin
      printf('Flats:'#13#10);
      printf('%10d hits'#13#10, [c_stot - c_smiss]);
      printf('%10d misses'#13#10, [c_smiss]);
      printf('%10d total'#13#10, [c_stot]);
      printf(' 32 bit cache hit factor for flats = %2.2f'#13#10, [100 * (c_stot - c_smiss) / c_stot]);
    end;
    LC_miss := c_cmiss + c_smiss;
    printf('Total:'#13#10);
    printf('%10d hits'#13#10, [LC_tot - LC_miss]);
    printf('%10d misses'#13#10, [LC_miss]);
    printf('%10d total'#13#10, [LC_tot]);
    printf(' 32 bit cache hit factor = %2.2f'#13#10, [100 * (LC_tot - LC_miss) / LC_tot]);
  end
  else
    printf('32 bit cache not yet initialized'#13#10);
end;

//==============================================================================
//
// R_CmdResetCacheHit
//
//==============================================================================
class procedure TRendererCacheMain.R_CmdResetCacheHit;
begin
  printf('32 bit cache hit factor reset. Re-initializing stats.'#13#10);
  c_ctot := 0;
  c_cmiss := 0;
  c_stot := 0;
  c_smiss := 0;
end;

//==============================================================================
//
// R_Init32Cache
//
//==============================================================================
class procedure TRendererCacheMain.R_Init32Cache;
begin
  TRendererCacheWalls.R_InitDC32Cache;
  TRendererCacheFlats.R_InitDS32Cache;
  C_AddCmd('cachehit', @R_CmdCacheHit);
  C_AddCmd('resetcachehit', @R_CmdResetCacheHit);
end;

end.
