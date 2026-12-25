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
//  Fade screen special effect.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit f_fade;

{$I Doom32.inc}

interface

uses
  d_delphi;

{$IFDEF OPENGL}
type
  /// <summary>
  ///   The buffer the fade draws on in OpenGL, loaded as a texture by TEngineGlFrameEnder. f_wipe declares
  ///   a class with the same name and members for the other games (issue #277)
  /// </summary>
  TWipeScreenData = class sealed
  public
    class var
      WIPESCREENWIDTH: integer;
      WIPESCREENHEIGHT: integer;
      w_screen32: PLongWordArray;
  end;

{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11b): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  // stile-ok: S05 il buffer deve avere lo stesso nome in f_wipe e f_fade, lo sceglie la uses
  TFadeRoutines = class sealed
  public
    /// <summary>
    ///   Captures the current screen as the start image of a fade, reading the 32-bit frame (software or OpenGL) into a
    ///   new buffer.
    /// </summary>
    class procedure fade_StartScreen; static;
    /// <summary>
    ///   Captures the current screen as the end image of a fade, reading the 32-bit frame (software or OpenGL) into a
    ///   new buffer.
    /// </summary>
    class procedure fade_EndScreen; static;
    /// <summary>
    ///   Advances the fade between the start and end screens by the given tics; returns True when the fade has
    ///   finished.
    /// </summary>
    class function fade_Ticker(ATicks: integer): boolean; static;
{$IFDEF OPENGL}
    /// <summary>Releases the 32-bit wipe screen buffer used by the fade.</summary>
    class procedure fade_ClearMemory; static;
{$ENDIF}
  end;

implementation

uses
  doomdef,
  r_hires,
  m_fixed,
{$IFNDEF OPENGL}
  mt_utils,
{$ENDIF}
  i_system,
{$IFDEF OPENGL}
  gl_main,
{$ELSE}
  i_video,
{$ENDIF}
  v_data;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TFadeData = class sealed
  public
    class var
      fade_scr_start: PLongWordArray;
      fade_scr_end: PLongWordArray;
      fade: fixed_t;
      fading: boolean;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods (issue #185, wave 11b)
  /// </summary>
  TFadeLocalRoutines = class sealed
  public
{$IFDEF OPENGL}
    class function fade_glsize(const AValue: integer): integer; static;
{$ELSE}
    class function fade_doFade_thr(AP: mt_range_p): integer; static; stdcall;
{$ENDIF}
    class procedure fade_initFade; static;
    class function fade_doFade(ATicks: integer): integer; static;
    class procedure fade_exitFade; static;
  end;

{$IFDEF OPENGL}

//==============================================================================
//
// fade_glsize
//
//==============================================================================
class function TFadeLocalRoutines.fade_glsize(const AValue: integer): integer;
begin
  result := 1;
  while result < AValue do
    result := result * 2;
end;
{$ENDIF}

//==============================================================================
//
// fade_initFade
//
//==============================================================================
class procedure TFadeLocalRoutines.fade_initFade;
{$IFDEF OPENGL}
var
  LI, LR: integer;
{$ENDIF}
begin
{$IFDEF OPENGL}
  TWipeScreenData.WIPESCREENWIDTH := fade_glsize(TGameDefState.SCREENWIDTH);
  TWipeScreenData.WIPESCREENHEIGHT := fade_glsize(TGameDefState.SCREENHEIGHT);
  if not Assigned(TWipeScreenData.w_screen32) then
    TWipeScreenData.w_screen32 := TDelphiRoutines.malloc(TWipeScreenData.WIPESCREENWIDTH * TWipeScreenData.WIPESCREENHEIGHT * SizeOf(Cardinal));
  // copy start screen to main screen
  for LI := 0 to TGameDefState.SCREENWIDTH - 1 do
    for LR := 0 to TGameDefState.SCREENHEIGHT - 1 do
      TWipeScreenData.w_screen32[LR * TWipeScreenData.WIPESCREENWIDTH + LI] := TFadeData.fade_scr_start[LR * TGameDefState.SCREENWIDTH + LI];
{$ELSE}
  TWorkerRoutines.MT_memcpy(TVideoDataRoutines.screen32, TFadeData.fade_scr_start, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
{$ENDIF}
  TFadeData.fade := FRACUNIT;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// fade_doFade_thr
//
//==============================================================================
class function TFadeLocalRoutines.fade_doFade_thr(AP: mt_range_p): integer;
var
  LI: integer;
begin
  for LI := AP.start to AP.finish do
    TVideoDataRoutines.screen32[LI] := TRendererHires.R_ColorAverage(TFadeData.fade_scr_end[LI], TFadeData.fade_scr_start[LI], TFadeData.fade);
  result := 0;
end;
{$ENDIF}

//==============================================================================
//
// fade_doFade
//
//==============================================================================
class function TFadeLocalRoutines.fade_doFade(ATicks: integer): integer;
var
  LI: integer;
{$IFDEF OPENGL}
  LJ: integer;
{$ELSE}
  LR1, LR2, LR3, LR4: mt_range_t;
{$ENDIF}
begin
  result := 1;

  if TFadeData.fade = 0 then
    exit;

  TFadeData.fade := TFadeData.fade - ATicks * 4096;
  if TFadeData.fade < 0 then
    TFadeData.fade := 0;

{$IFDEF OPENGL}
  for LI := 0 to TGameDefState.SCREENWIDTH - 1 do
    for LJ := 0 to TGameDefState.SCREENHEIGHT - 1 do
      TWipeScreenData.w_screen32[LJ * TWipeScreenData.WIPESCREENWIDTH  + LI] := TRendererHires.R_ColorAverage(TFadeData.fade_scr_end[LJ * TGameDefState.SCREENWIDTH + LI], TFadeData.fade_scr_start[LJ * TGameDefState.SCREENWIDTH + LI], TFadeData.fade) or $FF000000;
{$ELSE}
  if TSystemRoutines.usemultithread then
  begin
    LR1.start := 0;
    LR1.finish := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT div 4 - 1;
    LR2.start := LR1.finish + 1;
    LR2.finish := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT div 2 - 1;
    LR3.start := LR2.finish + 1;
    LR3.finish := 3 * (TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT div 4) - 1;
    LR4.start := LR3.finish + 1;
    LR4.finish := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT - 1;
    TWorkerRoutines.MT_Execute(
      @fade_doFade_thr, @LR1,
      @fade_doFade_thr, @LR2,
      @fade_doFade_thr, @LR3,
      @fade_doFade_thr, @LR4
    );
  end
  else
    for LI := 0 to TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT - 1 do
      TVideoDataRoutines.screen32[LI] := TRendererHires.R_ColorAverage(TFadeData.fade_scr_end[LI], TFadeData.fade_scr_start[LI], TFadeData.fade);
{$ENDIF}
  if TFadeData.fade > 0 then
    result := 0;
end;

//==============================================================================
//
// fade_exitFade
//
//==============================================================================
class procedure TFadeLocalRoutines.fade_exitFade;
begin
  TDelphiRoutines.memfree(pointer(TFadeData.fade_scr_start), TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
  TDelphiRoutines.memfree(pointer(TFadeData.fade_scr_end), TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
end;

{$IFDEF OPENGL}

//==============================================================================
//
// fade_ClearMemory
//
//==============================================================================
class procedure TFadeRoutines.fade_ClearMemory;
begin
  if Assigned(TWipeScreenData.w_screen32) then
    TDelphiRoutines.memfree(pointer(TWipeScreenData.w_screen32), TWipeScreenData.WIPESCREENWIDTH * TWipeScreenData.WIPESCREENHEIGHT * SizeOf(Cardinal));
end;
{$ENDIF}

//==============================================================================
//
// fade_StartScreen
//
//==============================================================================
class procedure TFadeRoutines.fade_StartScreen;
begin
  TFadeData.fade_scr_start := TDelphiRoutines.malloc(TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReadScreen32(TFadeData.fade_scr_start);
{$ELSE}
  TVideoOutputRoutines.I_ReadScreen32(TFadeData.fade_scr_start);
{$ENDIF}
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReverseScreen(TFadeData.fade_scr_start);
{$ENDIF}
end;

//==============================================================================
//
// fade_EndScreen
//
//==============================================================================
class procedure TFadeRoutines.fade_EndScreen;
begin
  TFadeData.fade_scr_end := TDelphiRoutines.malloc(TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReadScreen32(TFadeData.fade_scr_end);
{$ELSE}
  TVideoOutputRoutines.I_ReadScreen32(TFadeData.fade_scr_end);
{$ENDIF}
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReverseScreen(TFadeData.fade_scr_end);
{$ENDIF}
end;

// when zero, stop the fade

//==============================================================================
//
// fade_Ticker
//
//==============================================================================
class function TFadeRoutines.fade_Ticker(ATicks: integer): boolean;
begin
  // initial stuff
  if not TFadeData.fading then
  begin
    TFadeData.fading := true;
    TFadeLocalRoutines.fade_initFade;
  end;

  // do a piece of fade
  if TFadeLocalRoutines.fade_doFade(ATicks) <> 0 then
  begin
    // final stuff
    TFadeData.fading := false;
    TFadeLocalRoutines.fade_exitFade;
  end;

  result := not TFadeData.fading;
end;

end.
