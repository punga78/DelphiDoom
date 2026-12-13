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
//  Pascal Script RTL - Overlay Drawing
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit psi_overlay;
{$I Doom32.inc}

interface

uses
  p_mobj_h,
  DelphiDoom.ScriptHost.Classes.Intf,
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.Overlay.Drawer,
  DelphiDoom.ScriptHost.Overlay.Intf;

var
  /// the overlay of the game (the class Overlay of the scripts is this same object)
  overlay: TOverlayDrawer;

//==============================================================================
//
// PS_ConfigureOverlay
// Gives the overlay the screen, the lumps and the font of the engine (ComposeScriptHost)
//
//==============================================================================
procedure PS_ConfigureOverlay(const ACanvas: IOverlayCanvas);

//==============================================================================
//
// PS_OverlayFunctions
// The functions of the unit PS_OVERLAY (OverlayClear, OverlayDrawPatch...)
//
//==============================================================================
function PS_OverlayFunctions: IScriptFunctionSection;

//==============================================================================
//
// PS_InitOverlay
// The overlay of the game; it needs PS_ConfigureOverlay
//
//==============================================================================
procedure PS_InitOverlay;

//==============================================================================
// PS_ShutDownOverlay
//
// --------------------- FINALIZATION -----------------------------------------
//
//==============================================================================
procedure PS_ShutDownOverlay;

//==============================================================================
//
// PS_CreateOverlayDrawer
// An overlay of the game that is not the one of the scripts (the background of the menus)
//
//==============================================================================
function PS_CreateOverlayDrawer: TOverlayDrawer;

//==============================================================================
//
// OVR_Drawer
//
//==============================================================================
procedure OVR_Drawer;

{$IFDEF OPENGL}

//==============================================================================
//
// OVR_OverlayHeight
//
//==============================================================================
function OVR_OverlayHeight: Integer;
{$ENDIF}

//==============================================================================
//
// PS_DescribeOverlayClasses
// The class Overlay of the scripts, for the compiler and the interpreter
//
//==============================================================================
procedure PS_DescribeOverlayClasses(const ACatalog: IScriptClassCatalog);

//==============================================================================
procedure A_OverlayClear;

//==============================================================================
//
// A_OverlayDrawPatch
//
//==============================================================================
procedure A_OverlayDrawPatch(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawPatchStretched
//
//==============================================================================
procedure A_OverlayDrawPatchStretched(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawPixel
//
//==============================================================================
procedure A_OverlayDrawPixel(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawRect
//
//==============================================================================
procedure A_OverlayDrawRect(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawLine
//
//==============================================================================
procedure A_OverlayDrawLine(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawText
//
//==============================================================================
procedure A_OverlayDrawText(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawLeftText
//
//==============================================================================
procedure A_OverlayDrawLeftText(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawRightText
//
//==============================================================================
procedure A_OverlayDrawRightText(AActor: Pmobj_t);

//==============================================================================
//
// A_OverlayDrawCenterText
//
//==============================================================================
procedure A_OverlayDrawCenterText(AActor: Pmobj_t);

//==============================================================================
type
  /// <summary>
  ///   The overlay of the scripts in the engine, as static methods with the names of the old free routines (issue #266):
  ///   its creation, its drawing and the A_Overlay* codepointers. The old names stay in the interface as one line
  ///   delegates, because the composition root, the renderers and the tables of the codepointers use them
  /// </summary>
  TScriptOverlayImports = class sealed
  public
    /// <summary>Gives the overlay the screen, the lumps and the font of the engine (composition root)</summary>
    class procedure PS_ConfigureOverlay(const ACanvas: IOverlayCanvas); static;
    /// <summary>The functions of the unit PS_OVERLAY</summary>
    class function PS_OverlayFunctions: IScriptFunctionSection; static;
    /// <summary>An overlay of the game that is not the one of the scripts</summary>
    class function PS_CreateOverlayDrawer: TOverlayDrawer; static;
    /// <summary>Creates the overlay of the game</summary>
    class procedure PS_InitOverlay; static;
    /// <summary>Frees the overlay of the game</summary>
    class procedure PS_ShutDownOverlay; static;
    /// <summary>Draws the overlay on the screen while a level is played</summary>
    class procedure OVR_Drawer; static;
{$IFDEF OPENGL}
    /// <summary>Height of what the overlay draws while a level is played</summary>
    class function OVR_OverlayHeight: Integer; static;
{$ENDIF}
    /// <summary>The class Overlay of the scripts, for the compiler and the interpreter</summary>
    class procedure PS_DescribeOverlayClasses(const ACatalog: IScriptClassCatalog); static;
    /// <summary>Codepointer A_OverlayClear of the states</summary>
    class procedure A_OverlayClear; static;
    /// <summary>Codepointer A_OverlayDrawPatch of the states</summary>
    class procedure A_OverlayDrawPatch(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawPatchStretched of the states</summary>
    class procedure A_OverlayDrawPatchStretched(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawPixel of the states</summary>
    class procedure A_OverlayDrawPixel(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawRect of the states</summary>
    class procedure A_OverlayDrawRect(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawLine of the states</summary>
    class procedure A_OverlayDrawLine(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawText of the states</summary>
    class procedure A_OverlayDrawText(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawLeftText of the states</summary>
    class procedure A_OverlayDrawLeftText(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawRightText of the states</summary>
    class procedure A_OverlayDrawRightText(AActor: Pmobj_t); static;
    /// <summary>Codepointer A_OverlayDrawCenterText of the states</summary>
    class procedure A_OverlayDrawCenterText(AActor: Pmobj_t); static;
  end;

implementation

uses
  g_game,
  d_delphi,
  doomdef,
  i_system,
  p_common,
  sc_params,
  DelphiDoom.ScriptHost.Factory;

var
  ps_overlay_canvas: IOverlayCanvas = nil;
  ps_overlay_functions: IScriptFunctionSection = nil;

//==============================================================================
//
// PS_ConfigureOverlay
//
//==============================================================================
class procedure TScriptOverlayImports.PS_ConfigureOverlay(const ACanvas: IOverlayCanvas);
begin
  ps_overlay_canvas := ACanvas;
  ps_overlay_functions := TScriptHostFactory.CreateOverlayFunctions(
    function: TOverlayDrawer
    begin
      Result := overlay;
    end);
end;

procedure PS_ConfigureOverlay(const ACanvas: IOverlayCanvas);
begin
  TScriptOverlayImports.PS_ConfigureOverlay(ACanvas);
end;

//==============================================================================
//
// PS_OverlayFunctions
//
//==============================================================================
class function TScriptOverlayImports.PS_OverlayFunctions: IScriptFunctionSection;
begin
  if not Assigned(ps_overlay_functions) then
    I_Error('PS_OverlayFunctions(): the overlay is not configured (PS_ConfigureOverlay)');
  Result := ps_overlay_functions;
end;

function PS_OverlayFunctions: IScriptFunctionSection;
begin
  Result := TScriptOverlayImports.PS_OverlayFunctions;
end;

//==============================================================================
//
// PS_CreateOverlayDrawer
//
//==============================================================================
class function TScriptOverlayImports.PS_CreateOverlayDrawer: TOverlayDrawer;
begin
  if not Assigned(ps_overlay_canvas) then
    I_Error('PS_CreateOverlayDrawer(): the overlay is not configured (PS_ConfigureOverlay)');
  Result := TScriptHostFactory.CreateOverlayDrawer(ps_overlay_canvas);
end;

function PS_CreateOverlayDrawer: TOverlayDrawer;
begin
  Result := TScriptOverlayImports.PS_CreateOverlayDrawer;
end;

//==============================================================================
//
// PS_InitOverlay
//
//==============================================================================
class procedure TScriptOverlayImports.PS_InitOverlay;
begin
  overlay := PS_CreateOverlayDrawer;
end;

procedure PS_InitOverlay;
begin
  TScriptOverlayImports.PS_InitOverlay;
end;

//==============================================================================
//
// PS_ShutDownOverlay
//
//==============================================================================
class procedure TScriptOverlayImports.PS_ShutDownOverlay;
begin
  FreeAndNil(overlay);
end;

procedure PS_ShutDownOverlay;
begin
  TScriptOverlayImports.PS_ShutDownOverlay;
end;

//==============================================================================
//
// OVR_Drawer
//
//==============================================================================
class procedure TScriptOverlayImports.OVR_Drawer;
begin
  if TGameSession.GameState = GS_LEVEL then
    overlay.FlashToScreen;
end;

procedure OVR_Drawer;
begin
  TScriptOverlayImports.OVR_Drawer;
end;

{$IFDEF OPENGL}

//==============================================================================
//
// OVR_OverlayHeight
//
//==============================================================================
class function TScriptOverlayImports.OVR_OverlayHeight: Integer;
begin
  if TGameSession.GameState = GS_LEVEL then
    Result := overlay.GetOverlayHeight
  else
    Result := 0;
end;

function OVR_OverlayHeight: Integer;
begin
  Result := TScriptOverlayImports.OVR_OverlayHeight;
end;
{$ENDIF}

//==============================================================================
//
// PS_DescribeOverlayClasses
// ---------------------- REGISTRATION ----------------------------------------
//
//==============================================================================
class procedure TScriptOverlayImports.PS_DescribeOverlayClasses(const ACatalog: IScriptClassCatalog);
var
  LClass: IScriptClassDescriptor;
begin
  LClass := ACatalog.AddClass('!TOverlay', TOverlayDrawer);
  LClass.AddVirtualConstructor(@TOverlayDrawer.Create);
  LClass.AddVirtualMethod('Procedure Clear', 'Clear', @TOverlayDrawer.Clear);
  LClass.AddMethod('Procedure DrawPatch( const ticks: Integer; const patchname: string; const x, y: Integer)', 'DrawPatch', @TOverlayDrawer.AddPatch);
  LClass.AddMethod('Procedure DrawPatchStretched( const ticks: Integer; const patchname: string; const x1, y1, x2, y2: Integer)', 'DrawPatchStretched', @TOverlayDrawer.AddPatchStretched);
  LClass.AddMethod('Procedure DrawPixel( const ticks: Integer; const red, green, blue: byte; const x, y: Integer)', 'DrawPixel', @TOverlayDrawer.AddPixel);
  LClass.AddMethod('Procedure DrawRect( const ticks: Integer; const red, green, blue: byte; const x1, y1, x2, y2: Integer)', 'DrawRect', @TOverlayDrawer.AddRect);
  LClass.AddMethod('Procedure DrawLine( const ticks: Integer; const red, green, blue: byte; const x1, y1, x2, y2: Integer)', 'DrawLine', @TOverlayDrawer.AddLine);
  LClass.AddMethod('Procedure DrawText( const ticks: Integer; const txt: string; const align: Integer; const x, y: Integer)', 'DrawText', @TOverlayDrawer.AddText);
  LClass.AddMethod('Procedure DrawLeftText( const ticks: Integer; const txt: string; const x, y: Integer)', 'DrawLeftText', @TOverlayDrawer.AddLeftText);
  LClass.AddMethod('Procedure DrawRightText( const ticks: Integer; const txt: string; const x, y: Integer)', 'DrawRightText', @TOverlayDrawer.AddRightText);
  LClass.AddMethod('Procedure DrawCenterText( const ticks: Integer; const txt: string; const x, y: Integer)', 'DrawCenterText', @TOverlayDrawer.AddCenterText);
  LClass.AddVariable('Overlay',
    function: TObject
    begin
      Result := overlay;
    end);
end;

procedure PS_DescribeOverlayClasses(const ACatalog: IScriptClassCatalog);
begin
  TScriptOverlayImports.PS_DescribeOverlayClasses(ACatalog);
end;

//==============================================================================
// A_OverlayClear
//
//------------ Mobj Codepointers -----------------------------------------------
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayClear;
begin
  if Assigned(overlay) then
    overlay.Clear;
end;

procedure A_OverlayClear;
begin
  TScriptOverlayImports.A_OverlayClear;
end;

//==============================================================================
//
// A_OverlayDrawPatch
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawPatch(AActor: Pmobj_t);
var
  LTicks: Integer;
  LPatchName: string;
  LX, LY: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 4) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LPatchName := AActor.state.params.strval[1];
  LX := AActor.state.params.IntVal[2];
  LY := AActor.state.params.IntVal[3];

  if Assigned(overlay) then
    overlay.AddPatch(LTicks, LPatchName, LX, LY);
end;

procedure A_OverlayDrawPatch(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawPatch(AActor);
end;

//==============================================================================
//
// A_OverlayDrawPatchStretched
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawPatchStretched(AActor: Pmobj_t);
var
  LTicks: Integer;
  LPatchName: string;
  LX1, LY1, LX2, LY2: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 6) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LPatchName := AActor.state.params.strval[1];
  LX1 := AActor.state.params.IntVal[2];
  LY1 := AActor.state.params.IntVal[3];
  LX2 := AActor.state.params.IntVal[4];
  LY2 := AActor.state.params.IntVal[5];

  if Assigned(overlay) then
    overlay.AddPatchStretched(LTicks, LPatchName, LX1, LY1, LX2, LY2);
end;

procedure A_OverlayDrawPatchStretched(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawPatchStretched(AActor);
end;

//==============================================================================
//
// A_OverlayDrawPixel
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawPixel(AActor: Pmobj_t);
var
  LTicks: Integer;
  LRed, LGreen, LBlue: byte;
  LX, LY: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 6) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LRed := AActor.state.params.IntVal[1];
  LGreen := AActor.state.params.IntVal[2];
  LBlue := AActor.state.params.IntVal[3];
  LX := AActor.state.params.IntVal[4];
  LY := AActor.state.params.IntVal[5];

  if Assigned(overlay) then
    overlay.AddPixel(LTicks, LRed, LGreen, LBlue, LX, LY);
end;

procedure A_OverlayDrawPixel(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawPixel(AActor);
end;

//==============================================================================
//
// A_OverlayDrawRect
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawRect(AActor: Pmobj_t);
var
  LTicks: Integer;
  LRed, LGreen, LBlue: byte;
  LX1, LY1, LX2, LY2: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 8) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LRed := AActor.state.params.IntVal[1];
  LGreen := AActor.state.params.IntVal[2];
  LBlue := AActor.state.params.IntVal[3];
  LX1 := AActor.state.params.IntVal[4];
  LY1 := AActor.state.params.IntVal[5];
  LX2 := AActor.state.params.IntVal[6];
  LY2 := AActor.state.params.IntVal[7];

  if Assigned(overlay) then
    overlay.AddRect(LTicks, LRed, LGreen, LBlue, LX1, LY1, LX2, LY2);
end;

procedure A_OverlayDrawRect(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawRect(AActor);
end;

//==============================================================================
//
// A_OverlayDrawLine
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawLine(AActor: Pmobj_t);
var
  LTicks: Integer;
  LRed, LGreen, LBlue: byte;
  LX1, LY1, LX2, LY2: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 8) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LRed := AActor.state.params.IntVal[1];
  LGreen := AActor.state.params.IntVal[2];
  LBlue := AActor.state.params.IntVal[3];
  LX1 := AActor.state.params.IntVal[4];
  LY1 := AActor.state.params.IntVal[5];
  LX2 := AActor.state.params.IntVal[6];
  LY2 := AActor.state.params.IntVal[7];

  if Assigned(overlay) then
    overlay.AddLine(LTicks, LRed, LGreen, LBlue, LX1, LY1, LX2, LY2);
end;

procedure A_OverlayDrawLine(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawLine(AActor);
end;

//==============================================================================
//
// A_OverlayDrawText
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawText(AActor: Pmobj_t);
var
  LTicks: Integer;
  LText: string;
  LAlign: Integer;
  LX, LY: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 5) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LText := AActor.state.params.StrVal[1];
  LAlign := AActor.state.params.IntVal[2];
  LX := AActor.state.params.IntVal[3];
  LY := AActor.state.params.IntVal[4];

  if Assigned(overlay) then
    overlay.AddText(LTicks, LText, LAlign, LX, LY);
end;

procedure A_OverlayDrawText(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawText(AActor);
end;

//==============================================================================
//
// A_OverlayDrawLeftText
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawLeftText(AActor: Pmobj_t);
var
  LTicks: Integer;
  LText: string;
  LX, LY: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 4) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LText := AActor.state.params.StrVal[1];
  LX := AActor.state.params.IntVal[2];
  LY := AActor.state.params.IntVal[3];

  if Assigned(overlay) then
    overlay.AddLeftText(LTicks, LText, LX, LY);
end;

procedure A_OverlayDrawLeftText(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawLeftText(AActor);
end;

//==============================================================================
//
// A_OverlayDrawRightText
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawRightText(AActor: Pmobj_t);
var
  LTicks: Integer;
  LText: string;
  LX, LY: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 4) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LText := AActor.state.params.StrVal[1];
  LX := AActor.state.params.IntVal[2];
  LY := AActor.state.params.IntVal[3];

  if Assigned(overlay) then
    overlay.AddRightText(LTicks, LText, LX, LY);
end;

procedure A_OverlayDrawRightText(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawRightText(AActor);
end;

//==============================================================================
//
// A_OverlayDrawCenterText
//
//==============================================================================
class procedure TScriptOverlayImports.A_OverlayDrawCenterText(AActor: Pmobj_t);
var
  LTicks: Integer;
  LText: string;
  LX, LY: Integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 4) then
    Exit;

  LTicks := AActor.state.params.IntVal[0];
  LText := AActor.state.params.StrVal[1];
  LX := AActor.state.params.IntVal[2];
  LY := AActor.state.params.IntVal[3];

  if Assigned(overlay) then
    overlay.AddCenterText(LTicks, LText, LX, LY);
end;

procedure A_OverlayDrawCenterText(AActor: Pmobj_t);
begin
  TScriptOverlayImports.A_OverlayDrawCenterText(AActor);
end;

end.
