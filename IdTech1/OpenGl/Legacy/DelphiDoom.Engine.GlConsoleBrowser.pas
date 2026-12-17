{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the web pages of the console commands (OpenGL)         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlConsoleBrowser;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Console.Intf;

type
  /// <summary>
  ///   Leaves the full screen of the OpenGL window (the page would open behind the game) and opens
  ///   the address with I_GoToWebPage
  /// </summary>
  TEngineGlConsoleBrowser = class(TInterfacedObject, IConsoleBrowser)
  public
    /// <summary>Opens the address in the browser, out of full screen</summary>
    procedure OpenWebPage(const AAddress: string);
  end;

implementation

uses
  d_delphi,
  doomdef,
  gl_main,
  i_system;

{ TEngineGlConsoleBrowser }

procedure TEngineGlConsoleBrowser.OpenWebPage(const AAddress: string);
begin
  if TGameDefState.gl_fullscreen then
    TGlMainRoutines.GL_ChangeFullScreen(False);
  TSystemRoutines.I_GoToWebPage(AAddress);
end;

end.
