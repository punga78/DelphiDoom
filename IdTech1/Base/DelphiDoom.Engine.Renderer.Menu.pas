{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the menus with the software renderer                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Menu;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Menu.Intf;

type
  /// <summary>
  ///   IEngineRendererMenu of the software renderer: the text of the branches without OPENGL of
  ///   the four m_menu.pas
  /// </summary>
  TEngineRendererMenu = class(TInterfacedObject, IEngineRendererMenu)
  public
    /// <summary>I_ChangeFullScreen with the next of the NUMFULLSCREEN_MODES modes of soft_fullscreen</summary>
    procedure ToggleFullScreen;
    /// <summary>SHARED, EXCLUSIVE or OFF; first brings soft_fullscreen back into its modes</summary>
    function FullScreenText: string;
    /// <summary>AThirtyTwoBit if the video mode is 32 bit, else AEightBit</summary>
    function ColorDepthText(const AEightBit, AThirtyTwoBit: string): string;
    /// <summary>V_ShadeScreen of the whole foreground screen</summary>
    procedure ShadeScreen;
    /// <summary>V_ShadeScreen of a half of the foreground screen (SCREENWIDTH x SCREENHEIGHT)</summary>
    procedure ShadeScreenHalf(const ASecondHalf: Boolean);
  end;

implementation

uses
  doomdef,
  i_video,
  r_hires,
  v_data,
  v_video,
  DelphiDoom.Video.Types;

{ TEngineRendererMenu }

procedure TEngineRendererMenu.ToggleFullScreen;
begin
  TVideoOutputRoutines.I_ChangeFullScreen((TGameDefState.soft_fullscreen + 1) mod NUMFULLSCREEN_MODES);
end;

function TEngineRendererMenu.FullScreenText: string;
begin
  TGameDefState.soft_fullscreen := TGameDefState.soft_fullscreen mod NUMFULLSCREEN_MODES;
  // literals, not a constant array of strings (the list of m_menu): this unit needs no finalization
  case TGameDefState.soft_fullscreen of
    FULLSCREEN_SHARED:
      Result := 'SHARED';
    FULLSCREEN_EXCLUSIVE:
      Result := 'EXCLUSIVE';
  else
    Result := 'OFF';
  end;
end;

function TEngineRendererMenu.ColorDepthText(const AEightBit, AThirtyTwoBit: string): string;
begin
  if TRendererHires.videomode = vm32bit then
    Result := AThirtyTwoBit
  else
    Result := AEightBit;
end;

procedure TEngineRendererMenu.ShadeScreen;
begin
  TVideoRoutines.V_ShadeScreen(SCN_FG);
end;

procedure TEngineRendererMenu.ShadeScreenHalf(const ASecondHalf: Boolean);
var
  LHalf: Integer;
begin
  LHalf := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT div 2;
  if ASecondHalf then
    TVideoRoutines.V_ShadeScreen(SCN_FG, LHalf, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT - LHalf)
  else
    TVideoRoutines.V_ShadeScreen(SCN_FG, 0, LHalf);
end;

end.