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

{$I Doom32.inc}

unit r_draw;

interface

uses
  d_delphi,
  doomdef,
  r_defs,
// Needs access to LFB (guess what).
  v_video,
  DelphiDoom.Palette.Intf;

{$IFDEF DOOM}

{$ELSE}

{$ENDIF}

//
// All drawing to the view buffer is accomplished in this file.
// The other refresh files only know about ccordinates,
//  not the architecture of the frame buffer.
// Conveniently, the frame buffer is a linear one,
//  and we need only the base address,
//  and the total size == width*height*depth/8.,
//

type
  crange_idx_e = (
    CR_BRICK,   //0
    CR_TAN,     //1
    CR_GRAY,    //2
    CR_GREEN,   //3
    CR_BROWN,   //4
    CR_GOLD,    //5
    CR_RED,     //6
    CR_BLUE,    //7
    CR_ORANGE,  //8
    CR_YELLOW,  //9
    CR_BLUE2,   //10
    CR_BLACK,   //11
    CR_PURPL,   //12
    CR_WHITE,   //13
    CR_TRANS0,  //14
    CR_TRANS1,  //15
    CR_TRANS2,  //16
    CR_TRANS3,  //17
    CR_TRANS4,  //18
    CR_TRANS5,  //19
    CR_TRANS6,  //20
    CR_TRANS7,  //21
    CR_TRANS8,  //22
    CR_TRANS9,  //23
    CR_LIMIT    //24
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererDraw = class sealed
  public
    // issue #277: the former unit variable, a writable typed constant ({$J+} of Doom32.inc)
    const
      displaydiskbusyicon: boolean = true;
    class var
      translationtables: PByteArray;
{$IFDEF HEXEN}
      tinttable: PByteArray;
{$ENDIF}
      dc_translation: PByteArray;
      viewwidth: integer;
      viewheight: integer;
      scaledviewwidth: integer;
      viewwindowx: integer;
      viewwindowy: integer;
{$IFDEF HEXEN}
      borderneedsrefresh: boolean;
{$ENDIF}
      ylookup: array[0..MAXHEIGHT - 1] of PByteArray;
      ylookupl: array[0..MAXHEIGHT - 1] of PLongWordArray;
      columnofs: array[0..MAXWIDTH - 1] of integer;
      colorregions: array[0..Ord(CR_LIMIT) - 1] of PByteArray;
{$IFDEF STRIFE}
      xlatab: PByteArray;
{$ENDIF}
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      // the height of the disk icon that OpenGL keeps clear, declared in both programs (issue #252): last, so
      // that the layout of the variables before it is the one of the software program
      diskbusy_height: integer;
{$ENDIF}
  public
    //==============================================================================
    //
    // R_VideoErase
    //
    //==============================================================================
    /// <summary>
    ///   Restores count bytes at offset ofs of the foreground screen from the background screen SCN_BG (the border
    ///   fill). In 32 bit mode converts each index with videopal, otherwise a plain memory copy.
    /// </summary>
    class procedure R_VideoErase(const ofs: integer; const count: integer); static;
    //==============================================================================
    //
    // R_VideoBlanc
    //
    //==============================================================================
    /// <summary>
    ///   Fills count pixels from offset ofs of screen scn with the color index black (default 0). On the foreground
    ///   in 32 bit mode it writes the palette color of that index to the 32 bit screen, otherwise it sets bytes.
    /// </summary>
    class procedure R_VideoBlanc(const scn: integer; const ofs: integer; const count: integer; const black: byte = 0); static;
    //==============================================================================
    //
    // R_PlayerViewBlanc
    //
    //==============================================================================
    /// <summary>
    ///   Clears the whole 3D view window of the foreground screen to the color index black, row by row, for the
    ///   scaled view width and the view height.
    /// </summary>
    class procedure R_PlayerViewBlanc(const black: byte); static;
    //==============================================================================
    //
    // R_InitBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Sets up the view window for width by height: computes viewwindowx and viewwindowy (centered above the status
    ///   bar when the view is smaller than the screen), fills columnofs and, in software modes, the ylookup tables of
    ///   row start addresses of the 8 bit and 32 bit screens.
    /// </summary>
    class procedure R_InitBuffer(width, height: integer); static;
    //==============================================================================
    //
    // R_ConfigurePlayerTranslations
    // The color ramps of the players of Framework\Formati\Palette, given by the composition root
    // (not in Hexen: it reads its tables from the lumps TRANTBL)
    //
    //==============================================================================
    /// <summary>
    ///   Stores the player color ramp translations (ATranslations) given by the composition root;
    ///   R_InitTranslationTables uses it to build the tables. Not used in Hexen, which reads TRANTBL lumps.
    /// </summary>
    class procedure R_ConfigurePlayerTranslations(const ATranslations: IPlayerTranslations); static;
    //==============================================================================
    // R_InitTranslationTables
    //
    // Initialize color translation tables,
    //  for player rendering etc.
    //
    //==============================================================================
    /// <summary>
    ///   Builds the player translation tables (green ramp to gray, brown, red; Hexen reads the TRANTBL lumps, Strife
    ///   loads XLATAB) and loads the color region tables from the CR_START lumps, or identity tables with a warning
    ///   when the WAD has none. Stops the game if the translations were not configured.
    /// </summary>
    class procedure R_InitTranslationTables; static;
    //==============================================================================
    // R_FillBackScreen
    //
    // Rendering function.
    //
    //==============================================================================
    /// <summary>
    ///   Fills the background screen with the tiled border flat of the game (FLOOR7_2 or GRNROCK in Doom, FLOOR04 or
    ///   FLAT513 in Heretic, F_022 in Hexen, F_PAVE01 in Strife) and the bevelled border patches around the view. In
    ///   OpenGL it draws the background instead; nothing happens when the view is full screen.
    /// </summary>
    class procedure R_FillBackScreen; static;
{$IFDEF DOOM}
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_FillBackStatusbar
    //
    //==============================================================================
    /// <summary>
    ///   Doom software only. Fills the SCN_ST2 screen with the border flat under the status bar, and the top border
    ///   patch when the view is full size, only when needsstatusbarback is set or screenblocks changes between 10 and
    ///   other sizes. Speed Haste has no status bar and just clears the flag.
    /// </summary>
    class procedure R_FillBackStatusbar; static;
{$ENDIF}
{$ELSE}
{$ENDIF}
    //==============================================================================
    // R_DrawViewBorder
    //
    // If the view size is not full screen, draws a border around it.
    //
    //==============================================================================
    /// <summary>
    ///   If the view is smaller than the screen and the game is in a level without the full automap, copies the
    ///   prepared background SCN_BG to the foreground with transparency to show the border.
    /// </summary>
    class procedure R_DrawViewBorder; static;
    //==============================================================================
    // R_DrawDiskBusy
    //
    // Draw disk busy patch
    //
    //==============================================================================
    /// <summary>
    ///   When displaydiskbusyicon is on, draws the disk or CD busy patch (STDISK, or STCDROM with the CDROM
    ///   parameter) at the top right of the foreground screen, finding and caching the lump the first time. A missing
    ///   lump logs a warning. In OpenGL Doom and Strife it also sets diskbusy_height.
    /// </summary>
    class procedure R_DrawDiskBusy; static;
  end;

implementation

uses
  g_game,
  am_map,
  DelphiDoom.Palette.ColorRegionLumps,
  m_argv,
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  r_hires,
{$ENDIF}
  w_wad,
  z_zone,
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  sb_bar,
{$ELSE}
  st_stuff,
{$ENDIF}
  i_system,
{$IF DEFINED(DOOM)}
{$IFDEF OPENGL}
  gl_render,
{$ELSE}
  r_hires,
{$ENDIF}
  r_main,
{$ELSEIF DEFINED(STRIFE)}
{$IFDEF OPENGL}
  gl_render,
{$ELSE}
  r_hires,
{$ENDIF}
{$ELSE}
{$IFDEF OPENGL}
  gl_render,
{$ENDIF}
{$ENDIF}
// State.
  doomstat,
  v_data;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererDrawLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      player_translations: IPlayerTranslations = nil;
      oldstatusbarfillblocks: integer = -1;
      disklump: integer = -2;
    class var
      diskpatch: Ppatch_t;
  public
    class procedure R_ScreenBlanc(const scn: integer; const black: byte = 0); static;
  end;

//==============================================================================
//
// R_ConfigurePlayerTranslations
//
//==============================================================================
class procedure TRendererDraw.R_ConfigurePlayerTranslations(const ATranslations: IPlayerTranslations);
begin
  TRendererDrawLocal.player_translations := ATranslations;
end;

//==============================================================================
//
// R_InitTranslationTables
// Creates the translation tables to map
//  the green color ramp to gray, brown, red.
// Assumes a given structure of the PLAYPAL.
// Could be read from a lump instead.
//
//==============================================================================
class procedure TRendererDraw.R_InitTranslationTables;
var
  i, j: integer;
{$IFDEF HEXEN}
  transLump: PByteArray;
  trlmp: integer;
  idx: integer;
{$ENDIF}
  lump: integer;
  lump2: integer;
  numcrlumps: integer;
  crnames: TArray<string>;
  crlengths: TArray<Integer>;
  crsources: TArray<Integer>;
{$IFDEF STRIFE}
  col1, col2: byte;
{$ENDIF}
{$IFNDEF HEXEN}
  tables: TArray<Byte>;
{$ENDIF}
begin
{$IF DEFINED(HEXEN)}
  tinttable := TWadRoutines.W_CacheLumpName('TINTTAB', PU_STATIC);
  translationtables := TZoneRoutines.Z_Malloc(256 * 3 * (MAXPLAYERS - 1), PU_STATIC, nil);

  trlmp := TWadRoutines.W_GetNumForName('TRANTBL0');
  idx := trlmp;
  for i := 0 to 3 * (MAXPLAYERS - 1) - 1 do
  begin
    transLump := TWadRoutines.W_CacheLumpNum(idx, PU_STATIC);
    TDelphiRoutines.memcpy(@translationtables[i * 256], transLump, 256);
    TZoneRoutines.Z_Free(transLump);
    // JVAL: Circle thru translation tables
    inc(idx);
    if Pos('TRANTBL', TDelphiRoutines.strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(idx)))) = 0 then
      idx := trlmp;
  end;
{$ELSE}
  if not Assigned(TRendererDrawLocal.player_translations) then
    I_Error('R_InitTranslationTables(): the player translations are not configured (ComposeEngine was not called)');
{$IF DEFINED(STRIFE)}
  xlatab := TWadRoutines.W_CacheLumpName('XLATAB', PU_STATIC);
  translationtables := TZoneRoutines.Z_Malloc(256 * 8, PU_STATIC, nil);
{$ELSE}
  translationtables := TZoneRoutines.Z_Malloc(256 * 3 + 255, PU_STATIC, nil);
  translationtables := PByteArray((NativeInt(translationtables) + 255 ) and not 255);
{$ENDIF}
  // the color ramps of the players, mapped by Framework\Formati\Palette
  tables := TRendererDrawLocal.player_translations.Build;
  TDelphiRoutines.memcpy(translationtables, @tables[0], Length(tables));
{$ENDIF}
  // JVAL: Initialize ColorRegions
  lump := TWadRoutines.W_CheckNumForName('CR_START');
  for i := 0 to Ord(CR_LIMIT) - 1 do
    colorregions[i] := TZoneRoutines.Z_Malloc(256, PU_STATIC, nil);
  if lump = -1 then
  begin
    TConsolePrinter.Printf(#13#10); // JVAL: keep stdout happy...
    I_Warning('Colormap extensions not found, using default translations'#13#10);
    for i := 0 to Ord(CR_LIMIT) - 1 do
      for j := 0 to 255 do
        colorregions[i][j] := j;
  end
  else
  begin
    // The WAD can have fewer color regions than the engine wants (the system WAD of Rad-X
    // stops at CRBLUE2): the lumps after CR_END are not tables and are not read into the
    // 256 bytes of a region (the heap of the zone was overwritten), the region stays identity
    numcrlumps := 0;
    SetLength(crnames, Ord(CR_LIMIT));
    SetLength(crlengths, Ord(CR_LIMIT));
    SetLength(crsources, Ord(CR_LIMIT));
    for i := 0 to Ord(CR_LIMIT) - 1 do
    begin
      if lump + 1 + i >= TWadRoutines.W_NumLumps then
        Break;
      lump2 := TWadRoutines.W_CheckNumForName(TWadRoutines.W_GetNameForNum(lump + 1 + i));
      crnames[i] := TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(lump + 1 + i));
      if TWadRoutines.W_LumpLength(lump2) = 256 then
        crsources[i] := lump2
      else
        crsources[i] := lump + 1 + i;
      crlengths[i] := TWadRoutines.W_LumpLength(crsources[i]);
      inc(numcrlumps);
    end;
    SetLength(crnames, numcrlumps);
    SetLength(crlengths, numcrlumps);
    numcrlumps := TColorRegionLumps.ValidCount(crnames, crlengths);

    for i := 0 to Ord(CR_LIMIT) - 1 do
      if i < numcrlumps then
        TWadRoutines.W_ReadLump(crsources[i], colorregions[i])
      else
        for j := 0 to 255 do
          colorregions[i][j] := j;
  end;

end;

//==============================================================================
//
// R_InitBuffer
// Creats lookup tables that avoid
//  multiplies and other hazzles
//  for getting the framebuffer address
//  of a pixel to draw.
//
//==============================================================================
class procedure TRendererDraw.R_InitBuffer(width, height: integer);
var
  i: integer;
begin
  // Handle resize,
  //  e.g. smaller view windows
  //  with border and/or status bar.
  viewwindowx := (TGameDefState.SCREENWIDTH - width) div 2;

  // Column offset. For windows.
  for i := 0 to width - 1 do
    columnofs[i] := viewwindowx + i;

  // Same with base row offset.
  if width = TGameDefState.SCREENWIDTH then
  begin
    viewwindowy := 0;
  end
  else
  begin
{$IFDEF OPENGL}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    viewwindowy := (trunc(SB_Y * TGameDefState.SCREENHEIGHT / 200) - height) div 2;
{$ELSE}
    viewwindowy := (trunc(ST_Y * TGameDefState.SCREENHEIGHT / 200) - height) div 2;
{$ENDIF}
{$ELSE}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    viewwindowy := (TVideoRoutines.V_PreserveY(SB_Y) - height) div 2;
{$ELSE}
    viewwindowy := (TVideoRoutines.V_PreserveY(ST_Y) - height) div 2;
{$ENDIF}
{$ENDIF}
  end;

{$IFNDEF OPENGL}
  // Preclaculate all row offsets.
  for i := 0 to height - 1 do
  begin
    ylookup[i] := PByteArray(NativeInt(TVideoDataRoutines.screens[SCN_FG]) + (i + viewwindowy) * TGameDefState.SCREENWIDTH);
    ylookupl[i] := PLongWordArray(@TVideoDataRoutines.screen32[(i + viewwindowy) * TGameDefState.SCREENWIDTH]);
  end;
{$ENDIF}
end;

//==============================================================================
//
// R_ScreenBlanc
//
//==============================================================================
class procedure TRendererDrawLocal.R_ScreenBlanc(const scn: integer; const black: byte = 0);
var
  x, i: integer;
begin
  x := TRendererDraw.viewwindowy * TGameDefState.SCREENWIDTH + TRendererDraw.viewwindowx;
  for i := 0 to TRendererDraw.viewheight - 1 do
  begin
    TRendererDraw.R_VideoBlanc(scn, x, TRendererDraw.scaledviewwidth, black);
    inc(x, TGameDefState.SCREENWIDTH);
  end;
end;

//==============================================================================
//
// R_FillBackScreen
// Fills the back screen with a pattern
//  for variable screen sizes
// Also draws a beveled edge.
//
//==============================================================================
class procedure TRendererDraw.R_FillBackScreen;
{$IFDEF HEXEN}
{$IFNDEF OPENGL}
var
  src: PByteArray;
  dest: PByteArray;
  x: integer;
  y: integer;
  patch: Ppatch_t;
  tviewwindowx: integer;
  tviewwindowy: integer;
  tviewheight: integer;
  tscaledviewwidth: integer;
{$ENDIF}
{$ELSE}
var
{$IFNDEF OPENGL}
  src: PByteArray;
  dest: PByteArray;
  x: integer;
  y: integer;
  patch: Ppatch_t;
  tviewwindowx: integer;
  tviewwindowy: integer;
  tviewheight: integer;
  tscaledviewwidth: integer;
{$ENDIF}
  name: string;
{$ENDIF}
begin
{$IFDEF SPEED}
{$IFNDEF OPENGL}
  // Speed Haste has no pictures for the border of the view (brdr_t ...): nothing is drawn around it
  TRendererDefsState.needsbackscreen := false;
  exit;
{$ENDIF}
{$ENDIF}
{$IF DEFINED(DOOM)}
{$IFDEF OPENGL}
  if not TVideoRoutines.statusbarstretch then
{$ENDIF}
    if scaledviewwidth = TGameDefState.SCREENWIDTH then
      exit;
{$ELSEIF DEFINED(STRIFE)}
  if scaledviewwidth = TGameDefState.SCREENWIDTH then
    exit;
{$ELSE}
  TRendererDefsState.needsbackscreen := false;
{$ENDIF}

{$IF DEFINED(HERETIC)}
  if scaledviewwidth = TGameDefState.SCREENWIDTH then
    exit;

  if TGameStatState.gamemode = shareware then
    name := 'FLOOR04'   // Shareware border patch.
  else
    name := 'FLAT513';  // Register border patch.
{$ELSEIF DEFINED(HEXEN)}
  if scaledviewwidth = TGameDefState.SCREENWIDTH then
    exit;
{$ELSEIF DEFINED(STRIFE)}
  name := 'F_PAVE01'; // Border patch
{$ELSE}
{$IFDEF SPEED}
  name := 'FLAT0001'; // Speed Haste has no border flat of its own: its first flat.
{$ELSE}
  if TGameStatState.gamemode = commercial then
    name := 'GRNROCK'   // DOOM II border patch.
  else
    name := 'FLOOR7_2'; // DOOM border patch.
{$ENDIF}
{$ENDIF}

{$IFDEF OPENGL}
{$IFDEF HEXEN}
  TGlRenderRoutines.gld_DrawBackground('F_022');
{$ELSE}
  TGlRenderRoutines.gld_DrawBackground(name);
{$ENDIF}
{$ELSE}
{$IF DEFINED(HERETIC)}
  src := TWadRoutines.W_CacheLumpName(name, PU_CACHE);
{$ELSEIF DEFINED(HEXEN)}
  src := TWadRoutines.W_CacheLumpName('F_022', PU_CACHE);
{$ELSE}

  TRendererDefsState.needsbackscreen := false;

  src := TWadRoutines.W_CacheLumpName(name, PU_STATIC);
{$ENDIF}

  dest := TVideoDataRoutines.screens[SCN_TMP];

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  for y := 0 to 200 - SB_HEIGHT do
{$ELSE}
  for y := 0 to 200 - ST_HEIGHT do
{$ENDIF}
  begin
    for x := 0 to 320 div 64 - 1 do
    begin
      TDelphiRoutines.memcpy(dest, PByteArray(NativeInt(src) + TDelphiRoutines._SHL(y and 63, 6)), 64);
      dest := @dest[64];
    end;
    if 320 and 63 <> 0 then
    begin
      TDelphiRoutines.memcpy(dest, PByteArray(NativeInt(src) + TDelphiRoutines._SHL(y and 63, 6)), 320 and 63);
      dest := @dest[64];
    end;
  end;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  TZoneRoutines.Z_ChangeTag(src, PU_CACHE);

{$ENDIF}
  tviewwindowx := viewwindowx * 320 div TGameDefState.SCREENWIDTH + 1;
  tviewwindowy := viewwindowy * 200 div TGameDefState.SCREENHEIGHT + 1;
  tviewheight := viewheight * 200 div TGameDefState.SCREENHEIGHT - 2;
  tscaledviewwidth := scaledviewwidth * 320 div TGameDefState.SCREENWIDTH - 2;

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  patch := TWadRoutines.W_CacheLumpName('bordt', PU_STATIC);
{$ELSE}
  patch := TWadRoutines.W_CacheLumpName('brdr_t', PU_STATIC);
{$ENDIF}
  x := 0;
  while x < tscaledviewwidth do
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TVideoRoutines.V_DrawPatch(tviewwindowx + x, tviewwindowy - 4, SCN_TMP, patch, false);
    x := x + 16;
{$ELSE}
    TVideoRoutines.V_DrawPatch(tviewwindowx + x, tviewwindowy - 8, SCN_TMP, patch, false);
    x := x + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  patch := TWadRoutines.W_CacheLumpName('bordb', PU_STATIC);
{$ELSE}
  patch := TWadRoutines.W_CacheLumpName('brdr_b', PU_STATIC);
{$ENDIF}
  x := 0;
  while x < tscaledviewwidth do
  begin
    TVideoRoutines.V_DrawPatch(tviewwindowx + x, tviewwindowy + tviewheight, SCN_TMP, patch, false);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    x := x + 16;
{$ELSE}
    x := x + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  patch := TWadRoutines.W_CacheLumpName('bordl', PU_STATIC);
{$ELSE}
  patch := TWadRoutines.W_CacheLumpName('brdr_l', PU_STATIC);
{$ENDIF}
  y := 0;
  while y < tviewheight do
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TVideoRoutines.V_DrawPatch(tviewwindowx - 4, tviewwindowy + y, SCN_TMP, patch, false);
    y := y + 16;
{$ELSE}
    TVideoRoutines.V_DrawPatch(tviewwindowx - 8, tviewwindowy + y, SCN_TMP, patch, false);
    y := y + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  patch := TWadRoutines.W_CacheLumpName('bordr', PU_STATIC);
{$ELSE}
  patch := TWadRoutines.W_CacheLumpName('brdr_r', PU_STATIC);
{$ENDIF}
  y := 0;
  while y < tviewheight do
  begin
    TVideoRoutines.V_DrawPatch(tviewwindowx + tscaledviewwidth, tviewwindowy + y, SCN_TMP, patch, false);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    y := y + 16;
{$ELSE}
    y := y + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);

  // Draw beveled edge.
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TVideoRoutines.V_DrawPatch(tviewwindowx - 4, tviewwindowy - 4, SCN_TMP,
    'bordtl', false);
{$ELSE}
  TVideoRoutines.V_DrawPatch(tviewwindowx - 8, tviewwindowy - 8, SCN_TMP,
    'brdr_tl', false);
{$ENDIF}

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TVideoRoutines.V_DrawPatch(tviewwindowx + tscaledviewwidth, tviewwindowy - 4, SCN_TMP,
    'bordtr', false);
{$ELSE}
  TVideoRoutines.V_DrawPatch(tviewwindowx + tscaledviewwidth, tviewwindowy - 8, SCN_TMP,
    'brdr_tr', false);
{$ENDIF}

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TVideoRoutines.V_DrawPatch(tviewwindowx - 4, tviewwindowy + tviewheight, SCN_TMP,
    'bordbl', false);
{$ELSE}
  TVideoRoutines.V_DrawPatch(tviewwindowx - 8, tviewwindowy + tviewheight, SCN_TMP,
    'brdr_bl', false);
{$ENDIF}

  TVideoRoutines.V_DrawPatch(tviewwindowx + tscaledviewwidth, tviewwindowy + tviewheight, SCN_TMP,
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    'bordbr', false);
{$ELSE}
    'brdr_br', false);
{$ENDIF}

  TVideoRoutines.V_RemoveTransparency(SCN_TMP, 0, -1);
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, TVideoRoutines.V_GetScreenWidth(SCN_TMP), TVideoRoutines.V_GetScreenHeight(SCN_TMP), 0, 0, SCN_BG, true);

  TRendererDrawLocal.R_ScreenBlanc(SCN_BG);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  x := TVideoRoutines.V_PreserveY(SB_Y) * TGameDefState.SCREENWIDTH;
  R_VideoBlanc(SCN_BG, x, (TGameDefState.SCREENHEIGHT - TVideoRoutines.V_PreserveY(SB_Y)) * TGameDefState.SCREENWIDTH);
{$ELSE}
  x := TVideoRoutines.V_PreserveY(ST_Y) * TVideoRoutines.V_GetScreenWidth(SCN_BG); //SCREENWIDTH;
  R_VideoBlanc(SCN_BG, x, (TVideoRoutines.V_GetScreenHeight(SCN_BG) - TVideoRoutines.V_PreserveY(ST_Y)) * TVideoRoutines.V_GetScreenWidth(SCN_BG));
{$ENDIF}
{$ENDIF}
end;
{$IFDEF DOOM}

{$IFNDEF OPENGL}

//==============================================================================
//
// R_FillBackStatusbar
//
//==============================================================================
class procedure TRendererDraw.R_FillBackStatusbar;
var
  src: PByteArray;
  dest: PByteArray;
  x: integer;
  y: integer;
  patch: Ppatch_t;
  name: string;
begin
{$IFDEF SPEED}
  // Speed Haste has no status bar: there is nothing to fill behind it
  TRendererDefsState.needsstatusbarback := false;
  exit;
{$ENDIF}
  if (TRendererDrawLocal.oldstatusbarfillblocks <> 10) <> (TRendererMain.screenblocks <> 10) then
  begin
    TRendererDrawLocal.oldstatusbarfillblocks := TRendererMain.screenblocks;
    TRendererDefsState.needsstatusbarback := true;
  end;

  if not TRendererDefsState.needsstatusbarback then
    exit;

  TRendererDefsState.needsstatusbarback := false;

{$IFDEF SPEED}
  name := 'FLAT0001'; // Speed Haste has no border flat of its own: its first flat.
{$ELSE}
  if TGameStatState.gamemode = commercial then
    name := 'GRNROCK'   // DOOM II border patch.
  else
    name := 'FLOOR7_2'; // DOOM border patch.
{$ENDIF}

  src := TWadRoutines.W_CacheLumpName(name, PU_STATIC);

  dest := TVideoDataRoutines.screens[SCN_ST2];

  for y := 200 - ST_HEIGHT + 1 to 200 do
  begin
    for x := 0 to 320 div 64 - 1 do
    begin
      TDelphiRoutines.memcpy(dest, PByteArray(NativeInt(src) + TDelphiRoutines._SHL(y and 63, 6)), 64);
      dest := @dest[64];
    end;
  end;

  TZoneRoutines.Z_ChangeTag(src, PU_CACHE);

  if TRendererMain.screenblocks = 10 then
  begin
    patch := TWadRoutines.W_CacheLumpName('brdr_b', PU_STATIC);
    x := 0;
    while x < 320 do
    begin
      TVideoRoutines.V_DrawPatch(x, patch.topoffset, SCN_ST2, patch, false);
      x := x + 8;
    end;
    TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);
  end;

  TVideoRoutines.V_RemoveTransparency(SCN_ST2, 0, -1);
end;
{$ENDIF}
{$ENDIF}

//==============================================================================
// R_VideoErase
//
// Copy a screen buffer.
//
//==============================================================================
class procedure TRendererDraw.R_VideoErase(const ofs: integer; const count: integer);
var
  i: integer;
  src: PByte;
  dest: PLongWord;
begin
  // LFB copy.
  // This might not be a good idea if memcpy
  //  is not optiomal, e.g. byte by byte on
  //  a 32bit CPU, as GNU GCC/Linux libc did
  //  at one point.
{$IFNDEF OPENGL}
  if TRendererHires.videomode = vm32bit then
  begin
{$ENDIF}
    src := PByte(NativeInt(TVideoDataRoutines.screens[SCN_BG]) + ofs);
    dest := @TVideoDataRoutines.screen32[ofs];
    for i := 1 to count do
    begin
      dest^ := videopal[src^];
      inc(dest);
      inc(src);
    end;
{$IFNDEF OPENGL}
  end
  else
    TDelphiRoutines.memcpy(Pointer(NativeInt(TVideoDataRoutines.screens[SCN_FG]) + ofs), Pointer(NativeInt(TVideoDataRoutines.screens[SCN_BG]) + ofs), count);
{$ENDIF}
end;

//==============================================================================
//
// R_VideoBlanc
//
//==============================================================================
class procedure TRendererDraw.R_VideoBlanc(const scn: integer; const ofs: integer; const count: integer; const black: byte = 0);
var
  start: PByte;
  lstrart: PLongWord;
  i: integer;
  lblack: Cardinal;
begin
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (scn = SCN_FG) then
  begin
    lblack := TVideoRoutines.curpal[black];
    lstrart := @TVideoDataRoutines.screen32[ofs];
    for i := 0 to count - 1 do
    begin
      lstrart^ := lblack;
      inc(lstrart);
    end;
  end
  else
  begin
    start := @TVideoDataRoutines.screens[scn][ofs];
    TDelphiRoutines.memset(start, black, count);
  end;
end;

//==============================================================================
//
// R_PlayerViewBlanc
//
//==============================================================================
class procedure TRendererDraw.R_PlayerViewBlanc(const black: byte);
begin
  TRendererDrawLocal.R_ScreenBlanc(SCN_FG, black);
end;

//==============================================================================
//
// R_DrawViewBorder
// Draws the border around the view
//  for different size windows?
//
//==============================================================================
class procedure TRendererDraw.R_DrawViewBorder;
begin
  if scaledviewwidth < TGameDefState.SCREENWIDTH then
    if (TGameSession.GameState = GS_LEVEL) and (TAutomapRoutines.amstate <> am_only) then
      TVideoRoutines.V_CopyScreenTransparent(SCN_BG, SCN_FG);
end;

//==============================================================================
//
// R_DrawDiskBusy
//
//==============================================================================
class procedure TRendererDraw.R_DrawDiskBusy;
begin
{$IFDEF DOOM}
{$IFDEF OPENGL}
  diskbusy_height := 0;
{$ENDIF}
{$ENDIF}
  if not TRendererDraw.displaydiskbusyicon then
    exit;

// Draw disk busy patch
  if TRendererDrawLocal.disklump = -2 then
  begin
{$IFDEF STRIFE}
    TRendererDrawLocal.disklump := TWadRoutines.W_CheckNumForName('STDISK');
{$ELSE}
    if TArgvRoutines.M_CheckParmCDROM then
      TRendererDrawLocal.disklump := TWadRoutines.W_CheckNumForName('STCDROM');
    if TRendererDrawLocal.disklump < 0 then
      TRendererDrawLocal.disklump := TWadRoutines.W_CheckNumForName('STDISK');
{$ENDIF}
    if TRendererDrawLocal.disklump >= 0 then
      TRendererDrawLocal.diskpatch := TWadRoutines.W_CacheLumpNum(TRendererDrawLocal.disklump, PU_STATIC)
    else
    begin
      I_Warning('Disk busy lump not found!'#13#10);
      exit;
    end;
  end;

  if TRendererDrawLocal.diskpatch <> nil then
    TVideoRoutines.V_DrawPatch(318 - TRendererDrawLocal.diskpatch.width, 2, SCN_FG,
      TRendererDrawLocal.diskpatch, true);
{$IF DEFINED(DOOM)}
{$IFDEF OPENGL}
  if TRendererDrawLocal.diskpatch <> nil then
    diskbusy_height := TRendererDrawLocal.diskpatch.height + 3;
{$ENDIF}
{$ELSEIF DEFINED(STRIFE)}
{$IFDEF OPENGL}
  diskbusy_height := TRendererDrawLocal.diskpatch.height + 3;
{$ENDIF}
{$ENDIF}
end;

end.
