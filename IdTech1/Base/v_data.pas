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

unit v_data;

{$I Doom32.inc}

interface

uses
  d_delphi;

const
//
// VIDEO
//

// drawing stuff
//
// Background and foreground screen numbers
//
  SCN_320x200 = -1;
  SCN_FG = 0;
  SCN_BG = 1;
  SCN_CON = 2;    // Console Screen Buffer
{$IF DEFINED(DOOM)}
  SCN_TMP = 3;    // Temporary Screen Buffer 320x200
  SCN_TMP426 = 4; // Temporary Screen Buffer 426x200
  SCN_ST426 = 5;  // Status Bar Screen Buffer (426x32)
  SCN_ST2 = 6;    // Status Bar Back Buffer (320x32)
  SCN_ST = 7;     // Status Bar Screen Buffer (320x32)
{$ELSEIF DEFINED(STRIFE)}
  SCN_TMP426 = 3; // Temporary Screen Buffer 426x200
  SCN_TMP = 4;    // Temporary Screen Buffer 320x200
  SCN_ST = 5;     // Status Bar Screen Buffer (320x200)
{$ELSE}
  SCN_SB = 3;     // Status Bar Screen Buffer (320x32)
  SCN_TMP426 = 4; // Temporary Screen Buffer 426x200
  SCN_TMP = 5;    // Temporary Screen Buffer 320x200
{$ENDIF}

type
  screendimention_t = record // stile-ok: S05, S06 historic record shared with the original project
    width: integer;
    height: integer;
    depth: byte;
  end;

const
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  FIXED_DIMENTIONS: array[SCN_320x200..SCN_TMP] of screendimention_t = (
{$ELSE}
  FIXED_DIMENTIONS: array[SCN_320x200..SCN_ST] of screendimention_t = (
{$ENDIF}
    (width: 320; height: 200; depth: 1),
    (width:  -1; height:  -1; depth: 1),
    (width:  -1; height:  -1; depth: 1),
    (width:  -1; height:  -1; depth: 1),
{$IFDEF STRIFE}
    (width: 426; height: 200; depth: 1),
{$ENDIF}
    (width: 320; height: 200; depth: 1),
{$IF DEFINED(DOOM)}
    (width: 426; height: 200; depth: 1),
    (width: 426; height:  32; depth: 1),
    (width: 320; height:  32; depth: 1),
    (width: 320; height:  32; depth: 1)
{$ELSEIF DEFINED(STRIFE)}
    (width: 320; height: 200; depth: 1)
{$ELSE}
    (width: 426; height: 200; depth: 1),
    (width: 320; height: 200; depth: 1)
{$ENDIF}
  );

const
  PLAYPAL = 'PLAYPAL';

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TVideoDataRoutines = class sealed // stile-ok: S05 the routines of the historic unit, next to its historic record
  public
    // issue #277: the names of the pictures (DEH changes them), the former unit variables as writable typed
    // constants ({$J+} of Doom32.inc), first and in their order (same addresses)
    const
      pg_CREDIT: string = 'CREDIT';
{$IF DEFINED(HERETIC)}
      pg_TITLE: string = 'TITLE';
      pg_ORDER: string = 'ORDER';
{$ELSEIF DEFINED(HEXEN)}
      pg_TITLE: string = 'TITLE';
{$ELSE}
      pg_HELP: string = 'HELP';
{$ENDIF}
      pg_HELP1: string = 'HELP1';
      pg_HELP2: string = 'HELP2';
{$IF DEFINED(DOOM)}
      pg_VICTORY2: string = 'VICTORY2';
      pg_ENDPIC: string = 'ENDPIC';
      pg_TITLE: string = 'TITLEPIC';
      pg_DMENUPIC: string = 'DMENUPIC';
{$ELSEIF DEFINED(STRIFE)}
      pg_HELP3: string = 'HELP3';
      pg_VICTORY2: string = 'VICTORY2';
      pg_ENDPIC: string = 'ENDPIC';
      pg_TITLE: string = 'TITLEPIC';
{$ENDIF}
{$IFNDEF STRIFE}
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables. The size of the
    // OpenGL surface, declared in the two programs (issue #252): only the OpenGL renderer writes and reads them
    const
      GLDRAWWIDTH: integer = 1024;
      GLDRAWHEIGHT: integer = 768;
      GLDRAWTEXWIDTH: integer = 1024;
      GLDRAWTEXHEIGHT: integer = 1024;
{$ENDIF}
    class var
      // issue #277: the former unit variable first (same address)
      // Screen 0 is the screen updated by I_Update screen.
      // Screen 1 is an extra buffer.
      // Screen 4 is an extra buffer for finale.
      // Screen 5 is used by status line
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      screens: array[SCN_FG..SCN_TMP] of PByteArray;
{$ELSE}
      screens: array[SCN_FG..SCN_ST] of PByteArray;
{$ENDIF}
      screen32: PLongWordArray;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      screendimentions: array[SCN_FG..SCN_TMP] of screendimention_t;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
{$ELSE}
      screendimentions: array[SCN_FG..SCN_ST] of screendimention_t;
{$ENDIF}
{$IFDEF STRIFE}
      // The size of the OpenGL surface, declared in the two programs (issue #252) after the variables of the
      // software renderer, so that their addresses do not change: only the OpenGL renderer writes and reads them
      GLDRAWWIDTH: integer;
      GLDRAWHEIGHT: integer;
      GLDRAWTEXWIDTH: integer;
      GLDRAWTEXHEIGHT: integer;
{$ENDIF}
  strict private
    // number of the PLAYPAL lump, looked up once (issue #277): writable typed constant ({$J+} of Doom32.inc)
    const
      playpalnum: integer = -2;
  public
    /// <summary>Returns the PLAYPAL lump, cached with the given zone tag</summary>
    class function V_ReadPalette(ATag: integer): PByteArray; static;
  end;

implementation

uses
  w_wad;

//==============================================================================
// V_ReadPalette
//
// JVAL
// Reads the 'PLAYPAL' lump, optimized, keep lump number
//
//==============================================================================
class function TVideoDataRoutines.V_ReadPalette(ATag: integer): PByteArray;
begin
  if playpalnum < 0 then
    playpalnum := TWadRoutines.W_GetNumForName(PLAYPAL);
  result := TWadRoutines.W_CacheLumpNum(playpalnum, ATag);
end;

end.

