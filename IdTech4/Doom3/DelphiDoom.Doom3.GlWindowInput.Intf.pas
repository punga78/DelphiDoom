{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - what the window of -glwindow gives to the      }
{  keyboard and the mouse                                                      }
{                                                                              }
{  Written for this repository. Licensed under the GNU General Public          }
{  License, version 2 or later.                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GlWindowInput.Intf;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.D3Host.InputFeed.Intf;

type
  /// <summary>
  ///   The parts of a window that its input needs, asked of the context with <c>Supports</c> (the contract of the
  ///   context of the backend does not change): where its client area is, the buttons it saw go down, the
  ///   characters and the wheel it saw. They live as long as the window
  /// </summary>
  ID3GlWindowInput = interface
    ['{8E2B57C1-4A0D-4F93-B6E8-1D7C30A5F942}']
    /// <summary>Where the client area of the window is on the screen, whether the window is in the foreground</summary>
    function CursorArea: IGameHostCursorArea;
    /// <summary>The buttons of the mouse that the window saw go down (all up when the focus changes)</summary>
    function MouseButtons: IGameHostMouseState;
    /// <summary>The characters typed and the turns of the wheel, from the messages of the window</summary>
    function WindowEvents: ID3InputFeed;
  end;

implementation

end.
