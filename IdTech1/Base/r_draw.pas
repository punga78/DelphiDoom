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

unit r_draw;

{$I Doom32.inc}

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
    class procedure R_VideoErase(const AOfs: integer; const ACount: integer); static;
    //==============================================================================
    //
    // R_VideoBlanc
    //
    //==============================================================================
    /// <summary>
    ///   Fills count pixels from offset ofs of screen scn with the color index black (default 0). On the foreground
    ///   in 32 bit mode it writes the palette color of that index to the 32 bit screen, otherwise it sets bytes.
    /// </summary>
    class procedure R_VideoBlanc(const AScn: integer; const AOfs: integer; const ACount: integer; const ABlack: byte = 0); static;
    //==============================================================================
    //
    // R_PlayerViewBlanc
    //
    //==============================================================================
    /// <summary>
    ///   Clears the whole 3D view window of the foreground screen to the color index black, row by row, for the
    ///   scaled view width and the view height.
    /// </summary>
    class procedure R_PlayerViewBlanc(const ABlack: byte); static;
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
    class procedure R_InitBuffer(AWidth, AHeight: integer); static;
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
    //==============================================================================
    //
    // R_FillBackStatusbar
    //
    //==============================================================================
    /// <summary>
    ///   Doom only, called by the software renderer (issue #252: declared in the two programs). Fills the SCN_ST2
    ///   screen with the border flat under the status bar, and the top border patch when the view is full size, only
    ///   when needsstatusbarback is set or screenblocks changes between 10 and other sizes. Speed Haste has no status
    ///   bar and just clears the flag.
    /// </summary>
    class procedure R_FillBackStatusbar; static;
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
    class procedure R_ScreenBlanc(const AScn: integer; const ABlack: byte = 0); static;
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
  LI, LJ: integer;
{$IFDEF HEXEN}
  LTransLump: PByteArray;
  LTrlmp: integer;
  LIdx: integer;
{$ENDIF}
  LLump: integer;
  LLump2: integer;
  LNumcrlumps: integer;
  LCrnames: TArray<string>;
  LCrlengths: TArray<Integer>;
  LCrsources: TArray<Integer>;
{$IFDEF STRIFE}
  LCol1, LCol2: byte;
{$ENDIF}
{$IFNDEF HEXEN}
  LTables: TArray<Byte>;
{$ENDIF}
begin
{$IF DEFINED(HEXEN)}
  tinttable := TWadRoutines.W_CacheLumpName('TINTTAB', PU_STATIC);
  translationtables := TZoneRoutines.Z_Malloc(256 * 3 * (MAXPLAYERS - 1), PU_STATIC, nil);

  LTrlmp := TWadRoutines.W_GetNumForName('TRANTBL0');
  LIdx := LTrlmp;
  for LI := 0 to 3 * (MAXPLAYERS - 1) - 1 do
  begin
    LTransLump := TWadRoutines.W_CacheLumpNum(LIdx, PU_STATIC);
    TDelphiRoutines.memcpy(@translationtables[LI * 256], LTransLump, 256);
    TZoneRoutines.Z_Free(LTransLump);
    // JVAL: Circle thru translation tables
    inc(LIdx);
    if Pos('TRANTBL', TDelphiRoutines.strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIdx)))) = 0 then
      LIdx := LTrlmp;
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
  LTables := TRendererDrawLocal.player_translations.Build;
  TDelphiRoutines.memcpy(translationtables, @LTables[0], Length(LTables));
{$ENDIF}
  // JVAL: Initialize ColorRegions
  LLump := TWadRoutines.W_CheckNumForName('CR_START');
  for LI := 0 to Ord(CR_LIMIT) - 1 do
    colorregions[LI] := TZoneRoutines.Z_Malloc(256, PU_STATIC, nil);
  if LLump = -1 then
  begin
    TConsolePrinter.Printf(#13#10); // JVAL: keep stdout happy...
    I_Warning('Colormap extensions not found, using default translations'#13#10);
    for LI := 0 to Ord(CR_LIMIT) - 1 do
      for LJ := 0 to 255 do
        colorregions[LI][LJ] := LJ;
  end
  else
  begin
    // The WAD can have fewer color regions than the engine wants (the system WAD of Rad-X
    // stops at CRBLUE2): the lumps after CR_END are not tables and are not read into the
    // 256 bytes of a region (the heap of the zone was overwritten), the region stays identity
    LNumcrlumps := 0;
    SetLength(LCrnames, Ord(CR_LIMIT));
    SetLength(LCrlengths, Ord(CR_LIMIT));
    SetLength(LCrsources, Ord(CR_LIMIT));
    for LI := 0 to Ord(CR_LIMIT) - 1 do
    begin
      if LLump + 1 + LI >= TWadRoutines.W_NumLumps then
        Break;
      LLump2 := TWadRoutines.W_CheckNumForName(TWadRoutines.W_GetNameForNum(LLump + 1 + LI));
      LCrnames[LI] := TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LLump + 1 + LI));
      if TWadRoutines.W_LumpLength(LLump2) = 256 then
        LCrsources[LI] := LLump2
      else
        LCrsources[LI] := LLump + 1 + LI;
      LCrlengths[LI] := TWadRoutines.W_LumpLength(LCrsources[LI]);
      inc(LNumcrlumps);
    end;
    SetLength(LCrnames, LNumcrlumps);
    SetLength(LCrlengths, LNumcrlumps);
    LNumcrlumps := TColorRegionLumps.ValidCount(LCrnames, LCrlengths);

    for LI := 0 to Ord(CR_LIMIT) - 1 do
      if LI < LNumcrlumps then
        TWadRoutines.W_ReadLump(LCrsources[LI], colorregions[LI])
      else
        for LJ := 0 to 255 do
          colorregions[LI][LJ] := LJ;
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
class procedure TRendererDraw.R_InitBuffer(AWidth, AHeight: integer);
var
  LI: integer;
begin
  // Handle resize,
  //  e.g. smaller view windows
  //  with border and/or status bar.
  viewwindowx := (TGameDefState.SCREENWIDTH - AWidth) div 2;

  // Column offset. For windows.
  for LI := 0 to AWidth - 1 do
    columnofs[LI] := viewwindowx + LI;

  // Same with base row offset.
  if AWidth = TGameDefState.SCREENWIDTH then
  begin
    viewwindowy := 0;
  end
  else
  begin
{$IFDEF OPENGL}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    viewwindowy := (trunc(SB_Y * TGameDefState.SCREENHEIGHT / 200) - AHeight) div 2;
{$ELSE}
    viewwindowy := (trunc(ST_Y * TGameDefState.SCREENHEIGHT / 200) - AHeight) div 2;
{$ENDIF}
{$ELSE}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    viewwindowy := (TVideoRoutines.V_PreserveY(SB_Y) - AHeight) div 2;
{$ELSE}
    viewwindowy := (TVideoRoutines.V_PreserveY(ST_Y) - AHeight) div 2;
{$ENDIF}
{$ENDIF}
  end;

{$IFNDEF OPENGL}
  // Preclaculate all row offsets.
  for LI := 0 to AHeight - 1 do
  begin
    ylookup[LI] := PByteArray(NativeInt(TVideoDataRoutines.screens[SCN_FG]) + (LI + viewwindowy) * TGameDefState.SCREENWIDTH);
    ylookupl[LI] := PLongWordArray(@TVideoDataRoutines.screen32[(LI + viewwindowy) * TGameDefState.SCREENWIDTH]);
  end;
{$ENDIF}
end;

//==============================================================================
//
// R_ScreenBlanc
//
//==============================================================================
class procedure TRendererDrawLocal.R_ScreenBlanc(const AScn: integer; const ABlack: byte = 0);
var
  LX, LI: integer;
begin
  LX := TRendererDraw.viewwindowy * TGameDefState.SCREENWIDTH + TRendererDraw.viewwindowx;
  for LI := 0 to TRendererDraw.viewheight - 1 do
  begin
    TRendererDraw.R_VideoBlanc(AScn, LX, TRendererDraw.scaledviewwidth, ABlack);
    inc(LX, TGameDefState.SCREENWIDTH);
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
  LSrc: PByteArray;
  LDest: PByteArray;
  LX: integer;
  LY: integer;
  LPatch: Ppatch_t;
  LTviewwindowx: integer;
  LTviewwindowy: integer;
  LTviewheight: integer;
  LTscaledviewwidth: integer;
{$ENDIF}
{$ELSE}
var
{$IFNDEF OPENGL}
  LSrc: PByteArray;
  LDest: PByteArray;
  LX: integer;
  LY: integer;
  LPatch: Ppatch_t;
  LTviewwindowx: integer;
  LTviewwindowy: integer;
  LTviewheight: integer;
  LTscaledviewwidth: integer;
{$ENDIF}
  LName: string;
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
    LName := 'FLOOR04'   // Shareware border patch.
  else
    LName := 'FLAT513';  // Register border patch.
{$ELSEIF DEFINED(HEXEN)}
  if scaledviewwidth = TGameDefState.SCREENWIDTH then
    exit;
{$ELSEIF DEFINED(STRIFE)}
  LName := 'F_PAVE01'; // Border patch
{$ELSE}
{$IFDEF SPEED}
  LName := 'FLAT0001'; // Speed Haste has no border flat of its own: its first flat.
{$ELSE}
  if TGameStatState.gamemode = commercial then
    LName := 'GRNROCK'   // DOOM II border patch.
  else
    LName := 'FLOOR7_2'; // DOOM border patch.
{$ENDIF}
{$ENDIF}

{$IFDEF OPENGL}
{$IFDEF HEXEN}
  TGlRenderRoutines.gld_DrawBackground('F_022');
{$ELSE}
  TGlRenderRoutines.gld_DrawBackground(LName);
{$ENDIF}
{$ELSE}
{$IF DEFINED(HERETIC)}
  LSrc := TWadRoutines.W_CacheLumpName(LName, PU_CACHE);
{$ELSEIF DEFINED(HEXEN)}
  LSrc := TWadRoutines.W_CacheLumpName('F_022', PU_CACHE);
{$ELSE}

  TRendererDefsState.needsbackscreen := false;

  LSrc := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);
{$ENDIF}

  LDest := TVideoDataRoutines.screens[SCN_TMP];

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  for LY := 0 to 200 - SB_HEIGHT do
{$ELSE}
  for LY := 0 to 200 - ST_HEIGHT do
{$ENDIF}
  begin
    for LX := 0 to 320 div 64 - 1 do
    begin
      TDelphiRoutines.memcpy(LDest, PByteArray(NativeInt(LSrc) + TDelphiRoutines._SHL(LY and 63, 6)), 64);
      LDest := @LDest[64];
    end;
    if 320 and 63 <> 0 then
    begin
      TDelphiRoutines.memcpy(LDest, PByteArray(NativeInt(LSrc) + TDelphiRoutines._SHL(LY and 63, 6)), 320 and 63);
      LDest := @LDest[64];
    end;
  end;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  TZoneRoutines.Z_ChangeTag(LSrc, PU_CACHE);

{$ENDIF}
  LTviewwindowx := viewwindowx * 320 div TGameDefState.SCREENWIDTH + 1;
  LTviewwindowy := viewwindowy * 200 div TGameDefState.SCREENHEIGHT + 1;
  LTviewheight := viewheight * 200 div TGameDefState.SCREENHEIGHT - 2;
  LTscaledviewwidth := scaledviewwidth * 320 div TGameDefState.SCREENWIDTH - 2;

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPatch := TWadRoutines.W_CacheLumpName('bordt', PU_STATIC);
{$ELSE}
  LPatch := TWadRoutines.W_CacheLumpName('brdr_t', PU_STATIC);
{$ENDIF}
  LX := 0;
  while LX < LTscaledviewwidth do
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TVideoRoutines.V_DrawPatch(LTviewwindowx + LX, LTviewwindowy - 4, SCN_TMP, LPatch, false);
    LX := LX + 16;
{$ELSE}
    TVideoRoutines.V_DrawPatch(LTviewwindowx + LX, LTviewwindowy - 8, SCN_TMP, LPatch, false);
    LX := LX + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPatch := TWadRoutines.W_CacheLumpName('bordb', PU_STATIC);
{$ELSE}
  LPatch := TWadRoutines.W_CacheLumpName('brdr_b', PU_STATIC);
{$ENDIF}
  LX := 0;
  while LX < LTscaledviewwidth do
  begin
    TVideoRoutines.V_DrawPatch(LTviewwindowx + LX, LTviewwindowy + LTviewheight, SCN_TMP, LPatch, false);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    LX := LX + 16;
{$ELSE}
    LX := LX + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPatch := TWadRoutines.W_CacheLumpName('bordl', PU_STATIC);
{$ELSE}
  LPatch := TWadRoutines.W_CacheLumpName('brdr_l', PU_STATIC);
{$ENDIF}
  LY := 0;
  while LY < LTviewheight do
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TVideoRoutines.V_DrawPatch(LTviewwindowx - 4, LTviewwindowy + LY, SCN_TMP, LPatch, false);
    LY := LY + 16;
{$ELSE}
    TVideoRoutines.V_DrawPatch(LTviewwindowx - 8, LTviewwindowy + LY, SCN_TMP, LPatch, false);
    LY := LY + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPatch := TWadRoutines.W_CacheLumpName('bordr', PU_STATIC);
{$ELSE}
  LPatch := TWadRoutines.W_CacheLumpName('brdr_r', PU_STATIC);
{$ENDIF}
  LY := 0;
  while LY < LTviewheight do
  begin
    TVideoRoutines.V_DrawPatch(LTviewwindowx + LTscaledviewwidth, LTviewwindowy + LY, SCN_TMP, LPatch, false);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    LY := LY + 16;
{$ELSE}
    LY := LY + 8;
{$ENDIF}
  end;
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);

  // Draw beveled edge.
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TVideoRoutines.V_DrawPatch(LTviewwindowx - 4, LTviewwindowy - 4, SCN_TMP,
    'bordtl', false);
{$ELSE}
  TVideoRoutines.V_DrawPatch(LTviewwindowx - 8, LTviewwindowy - 8, SCN_TMP,
    'brdr_tl', false);
{$ENDIF}

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TVideoRoutines.V_DrawPatch(LTviewwindowx + LTscaledviewwidth, LTviewwindowy - 4, SCN_TMP,
    'bordtr', false);
{$ELSE}
  TVideoRoutines.V_DrawPatch(LTviewwindowx + LTscaledviewwidth, LTviewwindowy - 8, SCN_TMP,
    'brdr_tr', false);
{$ENDIF}

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TVideoRoutines.V_DrawPatch(LTviewwindowx - 4, LTviewwindowy + LTviewheight, SCN_TMP,
    'bordbl', false);
{$ELSE}
  TVideoRoutines.V_DrawPatch(LTviewwindowx - 8, LTviewwindowy + LTviewheight, SCN_TMP,
    'brdr_bl', false);
{$ENDIF}

  TVideoRoutines.V_DrawPatch(LTviewwindowx + LTscaledviewwidth, LTviewwindowy + LTviewheight, SCN_TMP,
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    'bordbr', false);
{$ELSE}
    'brdr_br', false);
{$ENDIF}

  TVideoRoutines.V_RemoveTransparency(SCN_TMP, 0, -1);
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, TVideoRoutines.V_GetScreenWidth(SCN_TMP), TVideoRoutines.V_GetScreenHeight(SCN_TMP), 0, 0, SCN_BG, true);

  TRendererDrawLocal.R_ScreenBlanc(SCN_BG);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LX := TVideoRoutines.V_PreserveY(SB_Y) * TGameDefState.SCREENWIDTH;
  R_VideoBlanc(SCN_BG, LX, (TGameDefState.SCREENHEIGHT - TVideoRoutines.V_PreserveY(SB_Y)) * TGameDefState.SCREENWIDTH);
{$ELSE}
  LX := TVideoRoutines.V_PreserveY(ST_Y) * TVideoRoutines.V_GetScreenWidth(SCN_BG); //SCREENWIDTH;
  R_VideoBlanc(SCN_BG, LX, (TVideoRoutines.V_GetScreenHeight(SCN_BG) - TVideoRoutines.V_PreserveY(ST_Y)) * TVideoRoutines.V_GetScreenWidth(SCN_BG));
{$ENDIF}
{$ENDIF}
end;
{$IFDEF DOOM}

//==============================================================================
//
// R_FillBackStatusbar
//
//==============================================================================
class procedure TRendererDraw.R_FillBackStatusbar;
var
  LSrc: PByteArray;
  LDest: PByteArray;
  LX: integer;
  LY: integer;
  LPatch: Ppatch_t;
  LName: string;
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
  LName := 'FLAT0001'; // Speed Haste has no border flat of its own: its first flat.
{$ELSE}
  if TGameStatState.gamemode = commercial then
    LName := 'GRNROCK'   // DOOM II border patch.
  else
    LName := 'FLOOR7_2'; // DOOM border patch.
{$ENDIF}

  LSrc := TWadRoutines.W_CacheLumpName(LName, PU_STATIC);

  LDest := TVideoDataRoutines.screens[SCN_ST2];

  for LY := 200 - ST_HEIGHT + 1 to 200 do
  begin
    for LX := 0 to 320 div 64 - 1 do
    begin
      TDelphiRoutines.memcpy(LDest, PByteArray(NativeInt(LSrc) + TDelphiRoutines._SHL(LY and 63, 6)), 64);
      LDest := @LDest[64];
    end;
  end;

  TZoneRoutines.Z_ChangeTag(LSrc, PU_CACHE);

  if TRendererMain.screenblocks = 10 then
  begin
    LPatch := TWadRoutines.W_CacheLumpName('brdr_b', PU_STATIC);
    LX := 0;
    while LX < 320 do
    begin
      TVideoRoutines.V_DrawPatch(LX, LPatch.topoffset, SCN_ST2, LPatch, false);
      LX := LX + 8;
    end;
    TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
  end;

  TVideoRoutines.V_RemoveTransparency(SCN_ST2, 0, -1);
end;
{$ENDIF}

//==============================================================================
// R_VideoErase
//
// Copy a screen buffer.
//
//==============================================================================
class procedure TRendererDraw.R_VideoErase(const AOfs: integer; const ACount: integer);
var
  LI: integer;
  LSrc: PByte;
  LDest: PLongWord;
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
    LSrc := PByte(NativeInt(TVideoDataRoutines.screens[SCN_BG]) + AOfs);
    LDest := @TVideoDataRoutines.screen32[AOfs];
    for LI := 1 to ACount do
    begin
      LDest^ := videopal[LSrc^];
      inc(LDest);
      inc(LSrc);
    end;
{$IFNDEF OPENGL}
  end
  else
    TDelphiRoutines.memcpy(Pointer(NativeInt(TVideoDataRoutines.screens[SCN_FG]) + AOfs), Pointer(NativeInt(TVideoDataRoutines.screens[SCN_BG]) + AOfs), ACount);
{$ENDIF}
end;

//==============================================================================
//
// R_VideoBlanc
//
//==============================================================================
class procedure TRendererDraw.R_VideoBlanc(const AScn: integer; const AOfs: integer; const ACount: integer; const ABlack: byte = 0);
var
  LStart: PByte;
  LLstrart: PLongWord;
  LI: integer;
  LLblack: Cardinal;
begin
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (AScn = SCN_FG) then
  begin
    LLblack := TVideoRoutines.curpal[ABlack];
    LLstrart := @TVideoDataRoutines.screen32[AOfs];
    for LI := 0 to ACount - 1 do
    begin
      LLstrart^ := LLblack;
      inc(LLstrart);
    end;
  end
  else
  begin
    LStart := @TVideoDataRoutines.screens[AScn][AOfs];
    TDelphiRoutines.memset(LStart, ABlack, ACount);
  end;
end;

//==============================================================================
//
// R_PlayerViewBlanc
//
//==============================================================================
class procedure TRendererDraw.R_PlayerViewBlanc(const ABlack: byte);
begin
  TRendererDrawLocal.R_ScreenBlanc(SCN_FG, ABlack);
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

  if Assigned(TRendererDrawLocal.diskpatch) then
    TVideoRoutines.V_DrawPatch(318 - TRendererDrawLocal.diskpatch.width, 2, SCN_FG,
      TRendererDrawLocal.diskpatch, true);
{$IF DEFINED(DOOM)}
{$IFDEF OPENGL}
  if Assigned(TRendererDrawLocal.diskpatch) then
    diskbusy_height := TRendererDrawLocal.diskpatch.height + 3;
{$ENDIF}
{$ELSEIF DEFINED(STRIFE)}
{$IFDEF OPENGL}
  diskbusy_height := TRendererDrawLocal.diskpatch.height + 3;
{$ENDIF}
{$ENDIF}
end;

end.
