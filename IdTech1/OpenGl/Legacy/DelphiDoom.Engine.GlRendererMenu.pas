{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the menus with the OpenGL renderer                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererMenu;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Menu.Intf;

type
  /// <summary>
  ///   IEngineRendererMenu of the OpenGL renderer: the text of the branches with OPENGL of the
  ///   four m_menu.pas
  /// </summary>
  TEngineGlRendererMenu = class(TInterfacedObject, IEngineRendererMenu)
  public
    /// <summary>GL_ChangeFullScreen with the opposite of gl_fullscreen</summary>
    procedure ToggleFullScreen;
    /// <summary>YES or NO (gl_fullscreen)</summary>
    function FullScreenText: string;
    /// <summary>32: the OpenGL renderer always draws at 32 bit</summary>
    function ColorDepthText(const AEightBit, AThirtyTwoBit: string): string;
  end;

implementation

uses
  doomdef,
  m_misc,
  gl_main;

{ TEngineGlRendererMenu }

procedure TEngineGlRendererMenu.ToggleFullScreen;
begin
  TGlMainRoutines.GL_ChangeFullScreen(not TGameDefState.gl_fullscreen);
end;

function TEngineGlRendererMenu.FullScreenText: string;
begin
  Result := TMiscState.yesnoStrings[TGameDefState.gl_fullscreen];
end;

function TEngineGlRendererMenu.ColorDepthText(const AEightBit, AThirtyTwoBit: string): string;
begin
  Result := '32';
end;

end.