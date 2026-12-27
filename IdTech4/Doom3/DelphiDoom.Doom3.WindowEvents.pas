{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the characters and the wheel of the window     }
{                                                                              }
{  Written for this repository after the WM_CHAR and WM_MOUSEWHEEL cases of    }
{  MainWndProc (win_wndproc.cpp): what the polled state of the keyboard and    }
{  of the mouse does not have, taken from the events of the window of          }
{  Framework\Sistema\GameHost and given as input events of TD3SystemInput.     }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.WindowEvents;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.D3Host.InputFeed.Types,
  DelphiDoom.D3Host.InputFeed.Intf;

type
  /// <summary>
  ///   A sink of the window that keeps the characters typed (a key that goes down, its repeats too, as WM_CHAR) and
  ///   the turns of the wheel (in notches, WHEEL_DELTA each, as WM_MOUSEWHEEL) until the next <c>Poll</c>.
  ///   Backspace, tab, enter and escape are given as the control characters 8, 9, 13, 27 that WM_CHAR gives (the
  ///   edit windows of the gui erase with the character 8); a character above 255 is not given (the gui of Doom 3
  ///   is 8 bit). The other events of the window are ignored
  /// </summary>
  TD3WindowEvents = class(TInterfacedObject, IGameHostEventSink, ID3InputFeed)
  strict private
    FEvents: TArray<TD3InputEvent>;
    procedure PostKey(const AEvent: TGameHostEvent);
    procedure PostWheel(const AEvent: TGameHostEvent);
  public
    /// <summary>Keeps the character of a key that goes down and the notches of the wheel</summary>
    procedure Post(const AEvent: TGameHostEvent);
    /// <summary>The characters and the wheel since the last call, in the order they came, on the frame AFrame</summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
  end;

implementation

uses
  Winapi.Windows;

const
  // the characters of the keys that GameHost does not translate (it gives only 32 and above)
  CHARACTER_BACKSPACE = 8;
  CHARACTER_TAB = 9;
  CHARACTER_ENTER = 13;
  CHARACTER_ESCAPE = 27;
  LAST_CHARACTER = 255;
  // the frame of an event kept before the poll: Poll writes the real one
  NO_FRAME = 0;

{ TD3WindowEvents }

procedure TD3WindowEvents.PostKey(const AEvent: TGameHostEvent);
var
  LCharacter: Integer;
begin
  LCharacter := Integer(AEvent.Character);
  if LCharacter = 0 then
    case AEvent.VirtualKey of
      VK_BACK:
        LCharacter := CHARACTER_BACKSPACE;
      VK_TAB:
        LCharacter := CHARACTER_TAB;
      VK_RETURN:
        LCharacter := CHARACTER_ENTER;
      VK_ESCAPE:
        LCharacter := CHARACTER_ESCAPE;
    end;
  if (LCharacter > 0) and (LCharacter <= LAST_CHARACTER) then
    FEvents := FEvents + [TD3InputEvent.Make(NO_FRAME, iekChar, LCharacter)];
end;

procedure TD3WindowEvents.PostWheel(const AEvent: TGameHostEvent);
var
  LNotches: Integer;
begin
  // as GET_WHEEL_DELTA_WPARAM( wParam ) / WHEEL_DELTA: a turn smaller than a notch is lost
  LNotches := AEvent.WheelDelta div WHEEL_DELTA;
  if LNotches <> 0 then
    FEvents := FEvents + [TD3InputEvent.Make(NO_FRAME, iekWheel, LNotches)];
end;

procedure TD3WindowEvents.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      PostKey(AEvent);
    hekMouseWheel:
      PostWheel(AEvent);
  end;
end;

function TD3WindowEvents.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
var
  LIndex: Integer;
begin
  Result := FEvents;
  FEvents := nil;
  for LIndex := 0 to High(Result) do
    Result[LIndex].Frame := AFrame;
end;

end.
