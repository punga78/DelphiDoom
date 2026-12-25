{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the back screen as the game asks the renderer for it   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.BackScreen.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of the save and the load of a game (g_game of Doom, Heretic and Strife) that depends
  ///   on the renderer of the program (issue #252, slice 5): the pattern around the view drawn again
  ///   into the back screen. Cold: once per saved or loaded game
  /// </summary>
  IEngineRendererBackScreen = interface
    ['{6E2A9C41-7D3B-4F58-A0C6-1B8E5D2F9A73}']
    /// <summary>
    ///   Draws again the pattern around the view into the back screen, after a game was saved or
    ///   loaded: R_FillBackScreen of r_draw in software, nothing in OpenGL
    /// </summary>
    procedure FillAfterSaveGame;
  end;

implementation

end.
