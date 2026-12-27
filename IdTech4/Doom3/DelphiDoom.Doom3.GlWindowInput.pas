{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the keyboard and the mouse of the window of    }
{  -glwindow                                                                   }
{                                                                              }
{  Written for this repository after Sys_InitInput, IN_Frame,                  }
{  IN_ActivateMouse and IN_DeactivateMouse (win_input.cpp): the mouse is held  }
{  (the cursor goes back to the middle of the window at every frame) while     }
{  the window is in the foreground, and released when it is not; the keys and  }
{  the buttons held are released when the focus goes. The devices are those    }
{  of Framework\Sistema\Input on the window of Framework\Sistema\GameHost, as  }
{  Keen32 reads them. Licensed under the GNU General Public License, version   }
{  2 or later.                                                                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GlWindowInput;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Input.Intf, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.Doom3.GlWindowInput.Intf;

type
  /// <summary>
  ///   The input events of a window: the keys and the buttons that changed and the movement of the mouse
  ///   (<c>TD3WindowsInputFeed</c>), then the characters and the wheel of the window. The keyboard and the mouse
  ///   start in the constructor and stop in the destructor, which must run before the window goes
  /// </summary>
  TD3GlWindowInput = class(TInterfacedObject, ID3InputFeed)
  strict private
    FKeyboard: IKeyboardDevice;
    FCursor: IMouseDevice;
    FFeed: ID3InputFeed;
  public
    /// <summary>
    ///   On the keyboard, the cursor of the system and the window; EArgumentNilException if one is nil. Starts the
    ///   keyboard and the cursor
    /// </summary>
    constructor Create(const AKeyboard: IKeyboardDevice; const ACursor: IMouseDevice; const AWindow: ID3GlWindowInput);
    /// <summary>Stops the cursor and the keyboard</summary>
    destructor Destroy; override;
    /// <summary>What changed since the last call</summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
  end;

implementation

uses
  DelphiDoom.GameHost.WindowMouse, DelphiDoom.Doom3.WindowsInputFeed, DelphiDoom.Doom3.InputFeedChain;

const
  SKeyboardNil = 'AKeyboard';
  SCursorNil = 'ACursor';
  SWindowNil = 'AWindow';

{ TD3GlWindowInput }

constructor TD3GlWindowInput.Create(const AKeyboard: IKeyboardDevice; const ACursor: IMouseDevice;
  const AWindow: ID3GlWindowInput);
var
  LMouse: IMouseDevice;
begin
  inherited Create;
  if not Assigned(AKeyboard) then
    raise EArgumentNilException.Create(SKeyboardNil);
  if not Assigned(ACursor) then
    raise EArgumentNilException.Create(SCursorNil);
  if not Assigned(AWindow) then
    raise EArgumentNilException.Create(SWindowNil);
  // the cursor in pixels of the client area, the size of the area and the gate of the foreground: one object
  LMouse := TGameHostWindowMouse.Create(ACursor, AWindow.CursorArea, AWindow.MouseButtons);
  // without Initialize the cursor of Windows reads 0, 0 and every frame would move the view
  AKeyboard.Initialize;
  ACursor.Initialize;
  FKeyboard := AKeyboard;
  FCursor := ACursor;
  FFeed := TD3InputFeedChain.Create([TD3WindowsInputFeed.Create(AKeyboard, LMouse, LMouse as IScreenSize,
    LMouse as IInputGate),
    AWindow.WindowEvents]);
end;

destructor TD3GlWindowInput.Destroy;
begin
  FFeed := nil;
  if Assigned(FCursor) then
    FCursor.Shutdown;
  if Assigned(FKeyboard) then
    FKeyboard.Shutdown;
  inherited Destroy;
end;

function TD3GlWindowInput.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
begin
  Result := FFeed.Poll(AFrame);
end;

end.
