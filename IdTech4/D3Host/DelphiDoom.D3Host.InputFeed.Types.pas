{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the raw input events of a window          }
{                                                                              }
{  Written for this repository: what a window (or a file of recorded events)   }
{  says happened, before the system splits it into the buffered device data   }
{  of the usercmd generator and the queue of the event loop.                   }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.InputFeed.Types;

{$I DelphiDoom.D3Host.inc}

interface

type
  /// <summary>What happened on the keyboard or the mouse</summary>
  TD3InputEventKind = (
    /// <summary>A key (<c>K_*</c> in Value) went down (Value2 1) or up (Value2 0)</summary>
    iekKey,
    /// <summary>A character was typed (its code in Value)</summary>
    iekChar,
    /// <summary>The mouse moved: Value horizontally, Value2 vertically, in raw device units</summary>
    iekMouseMove,
    /// <summary>A mouse button (1 to 8 in Value) went down (Value2 1) or up (Value2 0)</summary>
    iekMouseButton,
    /// <summary>The wheel turned by Value notches: positive up, negative down</summary>
    iekWheel);

  /// <summary>One input event and the frame of the program it belongs to (1 is the first frame)</summary>
  TD3InputEvent = record
    Frame: Integer;
    Kind: TD3InputEventKind;
    Value: Integer;
    Value2: Integer;
    /// <summary>An event with its frame and its two values</summary>
    class function Make(const AFrame: Integer; const AKind: TD3InputEventKind; const AValue: Integer;
      const AValue2: Integer = 0): TD3InputEvent; static;
  end;

const
  /// <summary>Mouse buttons of a recorded event: M_ACTION1 to M_ACTION8, K_MOUSE1 to K_MOUSE8</summary>
  D3_INPUT_MOUSE_BUTTONS = 8;

implementation

class function TD3InputEvent.Make(const AFrame: Integer; const AKind: TD3InputEventKind; const AValue: Integer;
  const AValue2: Integer): TD3InputEvent;
begin
  Result.Frame := AFrame;
  Result.Kind := AKind;
  Result.Value := AValue;
  Result.Value2 := AValue2;
end;

end.
