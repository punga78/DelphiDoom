{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the menus ask of the renderer                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Menu.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of the display options of the four m_menu.pas that depends on the renderer of
  ///   the program (issue #252, slice 3): the menus call it where they had a branch of the define
  ///   OPENGL. Cold: it runs when the player changes or looks at an option
  /// </summary>
  IEngineRendererMenu = interface
    ['{9C2E5A71-3B48-4D06-8F1A-6E0B7C94D253}']
    /// <summary>Goes to the next full screen mode (Alt+Enter and the menu item)</summary>
    procedure ToggleFullScreen;
    /// <summary>The text of the full screen mode in the menu of the video mode</summary>
    function FullScreenText: string;
    /// <summary>
    ///   The text of the color depth after the size of the screen: AEightBit or AThirtyTwoBit (the
    ///   texts of the game) in software, always 32 in OpenGL
    /// </summary>
    function ColorDepthText(const AEightBit, AThirtyTwoBit: string): string;
  end;

implementation

end.