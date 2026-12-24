{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the source of the raw input events        }
{                                                                              }
{  Written for this repository: the window of a program (or a file of          }
{  recorded events) behind one small interface, injected into the system      }
{  input (TD3SystemInput).                                                     }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.InputFeed.Intf;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DelphiDoom.D3Host.InputFeed.Types;

type
  /// <summary>Where the keyboard and the mouse events come from: a window, a file of recorded events, a fake</summary>
  ID3InputFeed = interface
    ['{5C0E9A27-61D4-4F8B-9B3E-0D72A4C8E519}']
    /// <summary>
    ///   The events that happened up to the frame <c>AFrame</c> of the program (1 is the first) and were not given
    ///   yet, in the order they happened. A window ignores the number: it gives what it saw since the last call.
    /// </summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
  end;

implementation

end.
