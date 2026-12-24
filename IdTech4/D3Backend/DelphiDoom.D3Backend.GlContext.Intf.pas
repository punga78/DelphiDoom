{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the window and the context of a renderer       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlContext.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Window.Intf;

type
  /// <summary>
  ///   A window with its GL context, current on the thread that made it (GLimp_Init, GLimp_SwapBuffers and the
  ///   messages of the window, slice 9 of docs\DOOM3_BACKEND_ARB2.md): the backend draws in it with TD3GlDevice
  /// </summary>
  ID3GlContext = interface(ID3BackendWindow)
    ['{D6A2F8C3-1E49-4B70-8D25-3F9A0C67E1B4}']
    /// <summary>Handles the messages of the window; False when it was closed (the program ends)</summary>
    function Pump: Boolean;
    /// <summary>The width of the client area now (it changes when the window is resized)</summary>
    function ClientWidth: Integer;
    /// <summary>The height of the client area now</summary>
    function ClientHeight: Integer;
  end;

implementation

end.
