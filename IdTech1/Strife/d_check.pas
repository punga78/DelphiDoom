//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
//   Various STRIFE wad versions check
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit d_check;

{$I Doom32.inc}

interface

//==============================================================================
//
// D_Panel0Lump
//
//==============================================================================
function D_Panel0Lump: integer;

//==============================================================================
//
// D_Help0Lump
//
//==============================================================================
function D_Help0Lump: integer;

//==============================================================================
//
// D_UseOldTexture1
//
//==============================================================================
function D_UseOldTexture1: boolean;

var
  teaser: integer = 0;

//==============================================================================
//
// D_IdentifyTeaser
//
//==============================================================================
procedure D_IdentifyTeaser;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TWadCheckRoutines = class sealed
  public
    /// <summary>The lump of the first panel of the story</summary>
    class function D_Panel0Lump: integer; static;

    /// <summary>The lump of the first help screen</summary>
    class function D_Help0Lump: integer; static;

    /// <summary>True when TEXTURE1 is the one of the teaser</summary>
    class function D_UseOldTexture1: boolean; static;

    /// <summary>Sets teaser from the lumps of the loaded WAD</summary>
    class procedure D_IdentifyTeaser; static;
  end;

implementation

uses
  deh_main,
  w_wad;

var
  panel0lump: integer = -2;

var
  help0lump: integer = -2;

function D_Panel0Lump: integer;
begin
  Result := TWadCheckRoutines.D_Panel0Lump;
end;

function D_Help0Lump: integer;
begin
  Result := TWadCheckRoutines.D_Help0Lump;
end;

function D_UseOldTexture1: boolean;
begin
  Result := TWadCheckRoutines.D_UseOldTexture1;
end;

procedure D_IdentifyTeaser;
begin
  TWadCheckRoutines.D_IdentifyTeaser;
end;

//==============================================================================
//
// D_Panel0Lump
//
//==============================================================================
class function TWadCheckRoutines.D_Panel0Lump: integer;
begin
  if panel0lump <> -2 then
  begin
    Result := panel0lump;
    Exit;
  end;

  panel0lump := TWadRoutines.W_CheckNumForName(TDehMainRoutines.DEH_GetString('PANEL0'));

  if panel0lump < 0 then
    panel0lump := TWadRoutines.W_CheckNumForName(TDehMainRoutines.DEH_GetString('HLPBCK'));

  Result := panel0lump;
end;

//==============================================================================
//
// D_Help0Lump
//
//==============================================================================
class function TWadCheckRoutines.D_Help0Lump: integer;
begin
  if help0lump <> -2 then
  begin
    Result := help0lump;
    Exit;
  end;

  help0lump := TWadRoutines.W_CheckNumForName(TDehMainRoutines.DEH_GetString('HELP0'));

  if help0lump < 0 then
    help0lump := TWadRoutines.W_CheckNumForName(TDehMainRoutines.DEH_GetString('HLPBCK'));

  Result := help0lump;
end;

//==============================================================================
//
// D_UseOldTexture1
//
//==============================================================================
class function TWadCheckRoutines.D_UseOldTexture1: boolean;
var
  LLump: integer;
begin
  LLump := TWadRoutines.W_CheckNumForName('TEXTURE1');
  if LLump < 0 then
  begin
    Result := false;
    Exit;
  end;

  Result := (TWadRoutines.W_LumpLength(LLump) = 11564) and (TWadRoutines.W_LumpCRC32(LLump) = 'a5c7ddf4');
end;

//==============================================================================
//
// D_IdentifyTeaser
//
//==============================================================================
class procedure TWadCheckRoutines.D_IdentifyTeaser;
begin
  if TWadRoutines.W_CheckNumForName('MAP35') >= 0 then
    if TWadRoutines.W_CheckNumForName('MAP36') >= 0 then
      if TWadRoutines.W_CheckNumForName('HELP0') < 0 then
        if TWadRoutines.W_CheckNumForName('PANEL0') < 0 then
          if TWadRoutines.W_CheckNumForName('MAP02') < 0 then
            if TWadRoutines.W_CheckNumForName('SCRIPT00') >= 0 then
              if TWadRoutines.W_LumpCRC32(TWadRoutines.W_CheckNumForName('SCRIPT00')) = '66042225' then
              begin
                teaser := 1;
                Exit;
              end;

  if TWadRoutines.W_CheckNumForName('MAP33') >= 0 then
    if TWadRoutines.W_CheckNumForName('MAP34') >= 0 then
      if TWadRoutines.W_CheckNumForName('MAP35') < 0 then
        if TWadRoutines.W_CheckNumForName('HELP0') >= 0 then
          if TWadRoutines.W_CheckNumForName('PANEL0') >= 0 then
            if TWadRoutines.W_CheckNumForName('SCRIPT00') >= 0 then
              if TWadRoutines.W_LumpCRC32(TWadRoutines.W_CheckNumForName('SCRIPT00')) = '4f407f19' then
              begin
                teaser := 2;
                Exit;
              end;

  teaser := 0;
end;

end.
