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
  DelphiDoom.Imaging.Intf;

//==============================================================================
//
// wipe_Configure
// The melt of LibsImaging, given by the composition root
//
//==============================================================================
procedure wipe_Configure(const AMelt: IImagingMeltWipe);

//==============================================================================
//
// wipe_StartScreen
//
//==============================================================================
procedure wipe_StartScreen;

//==============================================================================
//
// wipe_EndScreen
//
//==============================================================================
procedure wipe_EndScreen;

//==============================================================================
//
// wipe_Ticker
//
//==============================================================================
function wipe_Ticker(ATicks: integer): boolean;

type
  // The wipe of a game that does not melt the screen (Radix fades): it draws on dest (count pixels)
  // what the wipe shows after ticks more tics, between the screen before (scr_start) and the screen
  // after (scr_end); first is true at the first call of a wipe; true when the wipe is over
  wipe_custom_t = function(const scr_start, scr_end, dest: PLongWordArray; const count, ticks: integer;
    const first: boolean): boolean;

//==============================================================================
//
// wipe_ConfigureCustom
//
// Given by the part of the composition of a game with its own wipe (software
// renderer only). Without it, and for every other game, the screen melts.
//
//==============================================================================
procedure wipe_ConfigureCustom(const ACustom: wipe_custom_t);

type
  wipe_t = (
    // simple gradual pixel change for 8-bit only
    wipe_ColorXForm,
    // weird screen melt
    wipe_Melt,
    wipe_NUMWIPES
  );

{$IFDEF OPENGL}
var
  WIPESCREENWIDTH: integer;
  WIPESCREENHEIGHT: integer;

var
  w_screen32: PLongWordArray = nil;

//==============================================================================
//
// wipe_ClearMemory
//
//==============================================================================
procedure wipe_ClearMemory;
{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TWipeRoutines = class sealed
  strict private
{$IFDEF OPENGL}
    class function wipe_glsize(const AValue: integer): integer; static;
{$ENDIF}
    class procedure wipe_initMelt; static;
    class procedure wipe_exitMelt; static;
  public
    /// <summary>Receives the melt from the composition root</summary>
    class procedure wipe_Configure(const AMelt: IImagingMeltWipe); static;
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
// The melt is TImagingMeltWipe of Framework\Imaging (given by the composition
// root with wipe_Configure): here stay the reading of the screen, the
// buffers and the state of the wipe in progress.
//

var
  wipe_scr_start: PLongWordArray;
  wipe_scr_end: PLongWordArray;

var
  melt_wipe: IImagingMeltWipe = nil;

procedure wipe_Configure(const AMelt: IImagingMeltWipe);
begin
  TWipeRoutines.wipe_Configure(AMelt);
end;

procedure wipe_StartScreen;
begin
  TWipeRoutines.wipe_StartScreen;
end;

procedure wipe_EndScreen;
begin
  TWipeRoutines.wipe_EndScreen;
end;

function wipe_Ticker(ATicks: integer): boolean;
begin
  Result := TWipeRoutines.wipe_Ticker(ATicks);
end;

procedure wipe_ConfigureCustom(const ACustom: wipe_custom_t);
begin
  TWipeRoutines.wipe_ConfigureCustom(ACustom);
end;

{$IFDEF OPENGL}
procedure wipe_ClearMemory;
begin
  TWipeRoutines.wipe_ClearMemory;
end;

{$ENDIF}

//==============================================================================
//
// wipe_Configure
//
//==============================================================================
class procedure TWipeRoutines.wipe_Configure(const AMelt: IImagingMeltWipe);
begin
  melt_wipe := AMelt;
end;

{$IFDEF OPENGL}

//==============================================================================
//
// wipe_glsize
//
//==============================================================================
class function TWipeRoutines.wipe_glsize(const AValue: integer): integer;
begin
  result := 1;
  while result < AValue do
    result := result * 2;
end;
{$ENDIF}

//==============================================================================
//
// wipe_initMelt
//
//==============================================================================
class procedure TWipeRoutines.wipe_initMelt;
var
  LSettings: TImagingWipeSettings;
begin
  if not Assigned(melt_wipe) then
    I_Error('wipe_initMelt(): wipe_Configure() has not been called');

  LSettings.Width := SCREENWIDTH;
  LSettings.Height := SCREENHEIGHT;
{$IFDEF OPENGL}
  WIPESCREENWIDTH := wipe_glsize(SCREENWIDTH);
  WIPESCREENHEIGHT := wipe_glsize(SCREENHEIGHT);
  if not Assigned(w_screen32) then
    w_screen32 := malloc(WIPESCREENWIDTH * WIPESCREENHEIGHT * SizeOf(LongWord));
  LSettings.DestinationPitch := WIPESCREENWIDTH;
  LSettings.AlphaMask := $FF000000;
  melt_wipe.StartOnBuffers(LSettings, @wipe_scr_start[0], @wipe_scr_end[0], @w_screen32[0]);
{$ELSE}
  LSettings.DestinationPitch := SCREENWIDTH;
  LSettings.AlphaMask := 0;
  melt_wipe.StartOnBuffers(LSettings, @wipe_scr_start[0], @wipe_scr_end[0], @screen32[0]);
{$ENDIF}
end;

//==============================================================================
//
// wipe_exitMelt
//
//==============================================================================
class procedure TWipeRoutines.wipe_exitMelt;
begin
  memfree(pointer(wipe_scr_start), SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
  memfree(pointer(wipe_scr_end), SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
end;

{$IFDEF OPENGL}

//==============================================================================
//
// wipe_ClearMemory
//
//==============================================================================
class procedure TWipeRoutines.wipe_ClearMemory;
begin
  if Assigned(w_screen32) then
    memfree(pointer(w_screen32), WIPESCREENWIDTH * WIPESCREENHEIGHT * SizeOf(LongWord));
end;
{$ENDIF}

//==============================================================================
//
// wipe_StartScreen
//
//==============================================================================
class procedure TWipeRoutines.wipe_StartScreen;
begin
  wipe_scr_start := malloc(SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
  I_ReadScreen32(wipe_scr_start);
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReverseScreen(wipe_scr_start);
{$ENDIF}
end;

//==============================================================================
//
// wipe_EndScreen
//
//==============================================================================
class procedure TWipeRoutines.wipe_EndScreen;
begin
  wipe_scr_end := malloc(SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
  I_ReadScreen32(wipe_scr_end);
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReverseScreen(wipe_scr_end);
{$ENDIF}
end;

var
  wiping: boolean = false;
  wipe_custom: wipe_custom_t = nil;

//==============================================================================
//
// wipe_ConfigureCustom
//
//==============================================================================
class procedure TWipeRoutines.wipe_ConfigureCustom(const ACustom: wipe_custom_t);
begin
  wipe_custom := ACustom;
end;

//==============================================================================
// wipe_Ticker
//
// when zero, stop the wipe
//
//==============================================================================
class function TWipeRoutines.wipe_Ticker(ATicks: integer): boolean;
{$IFNDEF OPENGL}
var
  LFirst: boolean;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  if Assigned(wipe_custom) then
  begin
    LFirst := not wiping;
    wiping := true;
    if wipe_custom(wipe_scr_start, wipe_scr_end, screen32, SCREENWIDTH * SCREENHEIGHT, ATicks, LFirst) then
    begin
      wiping := false;
      memfree(pointer(wipe_scr_start), SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
      memfree(pointer(wipe_scr_end), SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
    end;
    result := not wiping;
    exit;
  end;
{$ENDIF}

  // initial stuff
  if not wiping then
  begin
    wiping := true;
    TWipeRoutines.wipe_initMelt;
  end;

  // do a piece of wipe-in
  if melt_wipe.Advance(ATicks) then
  begin
    // final stuff
    wiping := false;
    TWipeRoutines.wipe_exitMelt;
  end;

  result := not wiping;
end;

end.
