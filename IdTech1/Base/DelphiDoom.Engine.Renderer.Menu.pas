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
  end;

implementation

uses
  doomdef,
  i_video,
  r_hires,
  DelphiDoom.Video.Types;

const
  SFullScreenModes: array[0..NUMFULLSCREEN_MODES - 1] of string = (
    'SHARED', 'EXCLUSIVE', 'OFF'
  );

{ TEngineRendererMenu }

procedure TEngineRendererMenu.ToggleFullScreen;
begin
  TVideoOutputRoutines.I_ChangeFullScreen((soft_fullscreen + 1) mod NUMFULLSCREEN_MODES);
end;

function TEngineRendererMenu.FullScreenText: string;
begin
  soft_fullscreen := soft_fullscreen mod NUMFULLSCREEN_MODES;
  Result := SFullScreenModes[soft_fullscreen];
end;

function TEngineRendererMenu.ColorDepthText(const AEightBit, AThirtyTwoBit: string): string;
begin
  if TRendererHires.videomode = vm32bit then
    Result := AThirtyTwoBit
  else
    Result := AEightBit;
end;

end.