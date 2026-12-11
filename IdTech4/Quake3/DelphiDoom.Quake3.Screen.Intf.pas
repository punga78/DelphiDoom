{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contract of the screen of the client    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Screen.Intf;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Q3Render.Context.Intf;

type
  /// <summary>A window with an OpenGL context where cgame is drawn; it closes with the last reference</summary>
  IQ3Screen = interface
    ['{3F8B2C17-6A4D-4E90-8C53-B1D7F0A9E264}']
    /// <summary>The context of the window</summary>
    function GetContext: IQ3GlContext;
    /// <summary>Reads the messages of the window; False once the player has closed it</summary>
    function Pump: Boolean;
  end;

  /// <summary>
  ///   Opens the screen when "-glwindow" asks for it. Only the executable gives one: without it no window can be
  ///   opened
  /// </summary>
  TQ3ScreenOpener = reference to function: IQ3Screen;

implementation

end.
