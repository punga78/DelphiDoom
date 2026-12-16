{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the web pages of the console commands                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Console.Browser;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Console.Intf;

type
  /// <summary>
  ///   Leaves the exclusive full screen (the page would open behind the game) and opens the
  ///   address with I_GoToWebPage: the old C_CmdGoToWebPage of the software versions
  ///   (the OpenGL versions use TEngineGlConsoleBrowser)
  /// </summary>
  TEngineConsoleBrowser = class(TInterfacedObject, IConsoleBrowser)
  public
    /// <summary>Opens the address in the browser, out of the exclusive full screen</summary>
    procedure OpenWebPage(const AAddress: string);
  end;

implementation

uses
  d_delphi,
  doomdef,
  i_video,
  DelphiDoom.Video.Types,
  i_system;

{ TEngineConsoleBrowser }

procedure TEngineConsoleBrowser.OpenWebPage(const AAddress: string);
begin
  if TGameDefState.soft_fullscreen = FULLSCREEN_EXCLUSIVE then
    TVideoOutputRoutines.I_ChangeFullScreen(FULLSCREEN_SHARED);
  TSystemRoutines.I_GoToWebPage(AAddress);
end;

end.
