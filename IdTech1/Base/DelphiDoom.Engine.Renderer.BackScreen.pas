{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the back screen with the software renderer             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.BackScreen;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.BackScreen.Intf;

type
  /// <summary>
  ///   IEngineRendererBackScreen of the software renderer: the text of the branches without OPENGL
  ///   of G_DoLoadGame and G_DoSaveGame (g_game.pas of Doom, Heretic and Strife)
  /// </summary>
  TEngineRendererBackScreen = class(TInterfacedObject, IEngineRendererBackScreen)
  public
    /// <summary>R_FillBackScreen of r_draw</summary>
    procedure FillAfterSaveGame;
  end;

implementation

uses
  r_draw;

{ TEngineRendererBackScreen }

procedure TEngineRendererBackScreen.FillAfterSaveGame;
begin
  TRendererDraw.R_FillBackScreen;
end;

end.
