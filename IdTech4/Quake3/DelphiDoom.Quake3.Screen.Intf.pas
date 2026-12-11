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
  DelphiDoom.Q3Render.Context.Intf, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>A window with an OpenGL context where cgame is drawn; it closes with the last reference</summary>
  IQ3Screen = interface
    ['{3F8B2C17-6A4D-4E90-8C53-B1D7F0A9E264}']
    /// <summary>The context of the window</summary>
    function GetContext: IQ3GlContext;
    /// <summary>Reads the messages of the window; False once the player has closed it</summary>
    function Pump: Boolean;
    /// <summary>The mouse over the window; nil for a screen that has none</summary>
    function GetMouseLook: IQ3MouseLook;
  end;

  /// <summary>
  ///   Opens the screen when "-glwindow" asks for it; the keys and buttons of its window go to AEvents while it is
  ///   pumped. Only the executable gives one: without it no window can be opened
  /// </summary>
  // stile-ok: S05 il tipo della funzione che apre lo schermo
  TQ3ScreenOpener = reference to function(const AEvents: IGameHostEventSink): IQ3Screen;

implementation

end.
