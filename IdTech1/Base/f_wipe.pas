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
//  Mission start screen wipe/melt, special effects.
//  Mission begin melt/wipe screen special effect.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit f_wipe;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingMeltWipe.Intf,
  DelphiDoom.Engine.Renderer.Wipe.Intf;

type
  // The wipe of a game that does not melt the screen (Radix fades): it draws on dest (count pixels)
  // what the wipe shows after ticks more tics, between the screen before (scr_start) and the screen
  // after (scr_end); first is true at the first call of a wipe; true when the wipe is over
  wipe_custom_t = function(const scr_start, scr_end, dest: PLongWordArray; const count, ticks: integer;
    const first: boolean): boolean;

type
  wipe_t = (
    // simple gradual pixel change for 8-bit only
    wipe_ColorXForm,
    // weird screen melt
    wipe_Melt,
    wipe_NUMWIPES
  );

{$IFDEF OPENGL}
type
  /// <summary>
  ///   The buffer the melt draws on in OpenGL (TEngineGlRendererWipe), loaded as a texture by
  ///   TEngineGlFrameEnder. Strife's f_fade declares a class with the same name and members: the uses
  ///   clause of the reader picks the one of the game (issue #277)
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
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 il buffer deve avere lo stesso nome in f_wipe e f_fade, lo sceglie la uses
  TWipeRoutines = class sealed
  strict private
    class procedure wipe_CheckRenderer; static;
    class procedure wipe_initMelt; static;
    class procedure wipe_exitMelt; static;
  public
    /// <summary>Receives the melt from the composition root</summary>
    class procedure wipe_Configure(const AMelt: IImagingMeltWipe); static;
    /// <summary>Receives what the wipe asks of the renderer (issue #252, slice 4)</summary>
    class procedure wipe_ConfigureRenderer(const ARenderer: IEngineRendererWipe); static;
    /// <summary>Reads the screen the wipe starts from</summary>
    class procedure wipe_StartScreen; static;
    /// <summary>Reads the screen the wipe ends on</summary>
    class procedure wipe_EndScreen; static;
    /// <summary>Advances the wipe by ticks tics; true when it is over</summary>
    class function wipe_Ticker(ATicks: integer): boolean; static;
    /// <summary>Receives the wipe of a game that does not melt the screen</summary>
    class procedure wipe_ConfigureCustom(const ACustom: wipe_custom_t); static;
{$IFDEF OPENGL}
    /// <summary>Frees the OpenGL buffer of the wipe</summary>
    class procedure wipe_ClearMemory; static;
{$ENDIF}
  end;

implementation

uses
  doomdef,
  // no name of gl_main, i_video and Imaging.Types is used any more: they stay so that the order
  // of initialization of the units does not change (issue #252, slice 4)
{$IFDEF OPENGL}
  gl_main,
{$ELSE}
  i_video,
{$ENDIF}
  i_system,
  DelphiDoom.Imaging.Types,
  v_data,
  v_video;

//
//                       SCREEN WIPE PACKAGE
//
// The melt is TImagingMeltWipe of Framework\Formati\Imaging (given by the composition
// root with wipe_Configure): here stay the reading of the screen, the
// buffers and the state of the wipe in progress.
//

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TWipeData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      melt_wipe: IImagingMeltWipe = nil;
      // given by the composition root (wipe_ConfigureRenderer)
      renderer_wipe: IEngineRendererWipe = nil;
    class var
      wipe_scr_start: PLongWordArray;
      wipe_scr_end: PLongWordArray;
      wiping: boolean;
      wipe_custom: wipe_custom_t;
  end;

//==============================================================================
//
// wipe_Configure
//
//==============================================================================
class procedure TWipeRoutines.wipe_Configure(const AMelt: IImagingMeltWipe);
begin
  TWipeData.melt_wipe := AMelt;
end;

//==============================================================================
//
// wipe_ConfigureRenderer
//
//==============================================================================
class procedure TWipeRoutines.wipe_ConfigureRenderer(const ARenderer: IEngineRendererWipe);
begin
  TWipeData.renderer_wipe := ARenderer;
end;

//==============================================================================
//
// wipe_CheckRenderer
//
//==============================================================================
class procedure TWipeRoutines.wipe_CheckRenderer;
begin
  if not Assigned(TWipeData.renderer_wipe) then
    I_Error('wipe_CheckRenderer(): wipe_ConfigureRenderer() has not been called');
end;

//==============================================================================
//
// wipe_initMelt
//
//==============================================================================
class procedure TWipeRoutines.wipe_initMelt;
begin
  if not Assigned(TWipeData.melt_wipe) then
    I_Error('wipe_initMelt(): wipe_Configure() has not been called');
  wipe_CheckRenderer;

  TWipeData.renderer_wipe.StartMelt(TWipeData.melt_wipe, TWipeData.wipe_scr_start, TWipeData.wipe_scr_end);
end;

//==============================================================================
//
// wipe_exitMelt
//
//==============================================================================
class procedure TWipeRoutines.wipe_exitMelt;
begin
  TDelphiRoutines.memfree(pointer(TWipeData.wipe_scr_start), TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
  TDelphiRoutines.memfree(pointer(TWipeData.wipe_scr_end), TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
end;

{$IFDEF OPENGL}

//==============================================================================
//
// wipe_ClearMemory
//
//==============================================================================
class procedure TWipeRoutines.wipe_ClearMemory;
begin
  if Assigned(TWipeScreenData.w_screen32) then
    TDelphiRoutines.memfree(pointer(TWipeScreenData.w_screen32),
      TWipeScreenData.WIPESCREENWIDTH * TWipeScreenData.WIPESCREENHEIGHT * SizeOf(Cardinal));
end;
{$ENDIF}

//==============================================================================
//
// wipe_StartScreen
//
//==============================================================================
class procedure TWipeRoutines.wipe_StartScreen;
begin
  wipe_CheckRenderer;
  TWipeData.wipe_scr_start := TDelphiRoutines.malloc(TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
  TWipeData.renderer_wipe.ReadScreen(TWipeData.wipe_scr_start);
end;

//==============================================================================
//
// wipe_EndScreen
//
//==============================================================================
class procedure TWipeRoutines.wipe_EndScreen;
begin
  wipe_CheckRenderer;
  TWipeData.wipe_scr_end := TDelphiRoutines.malloc(TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
  TWipeData.renderer_wipe.ReadScreen(TWipeData.wipe_scr_end);
end;

//==============================================================================
//
// wipe_ConfigureCustom
//
//==============================================================================
class procedure TWipeRoutines.wipe_ConfigureCustom(const ACustom: wipe_custom_t);
begin
  TWipeData.wipe_custom := ACustom;
end;

//==============================================================================
// wipe_Ticker
//
// when zero, stop the wipe
//
//==============================================================================
class function TWipeRoutines.wipe_Ticker(ATicks: integer): boolean;
var
  LFirst: boolean;
begin
  wipe_CheckRenderer;
  if Assigned(TWipeData.wipe_custom) and TWipeData.renderer_wipe.RunsCustomWipe then
  begin
    LFirst := not TWipeData.wiping;
    TWipeData.wiping := true;
    if TWipeData.wipe_custom(TWipeData.wipe_scr_start, TWipeData.wipe_scr_end, TVideoDataRoutines.screen32, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT, ATicks, LFirst) then
    begin
      TWipeData.wiping := false;
      TDelphiRoutines.memfree(pointer(TWipeData.wipe_scr_start), TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
      TDelphiRoutines.memfree(pointer(TWipeData.wipe_scr_end), TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
    end;
    result := not TWipeData.wiping;
    exit;
  end;

  // initial stuff
  if not TWipeData.wiping then
  begin
    TWipeData.wiping := true;
    TWipeRoutines.wipe_initMelt;
  end;

  // do a piece of wipe-in
  if TWipeData.melt_wipe.Advance(ATicks) then
  begin
    // final stuff
    TWipeData.wiping := false;
    TWipeRoutines.wipe_exitMelt;
  end;

  result := not TWipeData.wiping;
end;

end.
