{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the back screen with the OpenGL renderer               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererBackScreen;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.BackScreen.Intf;

type
  /// <summary>
  ///   IEngineRendererBackScreen of the OpenGL renderer: G_DoLoadGame and G_DoSaveGame (g_game.pas
  ///   of Doom, Heretic and Strife) had no branch with OPENGL, so nothing is drawn
  /// </summary>
  TEngineGlRendererBackScreen = class(TInterfacedObject, IEngineRendererBackScreen)
  public
    /// <summary>Nothing: R_FillBackScreen of r_draw was not called in OpenGL</summary>
    procedure FillAfterSaveGame;
  end;

implementation

{ TEngineGlRendererBackScreen }

procedure TEngineGlRendererBackScreen.FillAfterSaveGame;
begin
  // the OpenGL renderer does not keep a back screen: G_DoLoadGame and G_DoSaveGame drew nothing
end;

end.
