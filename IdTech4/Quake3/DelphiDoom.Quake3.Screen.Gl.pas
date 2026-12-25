{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the screen on a window of Windows           }
{                                                                              }
{  The window is the one of Framework\Sistema\GameHost (derived from OpenXcom, GPL v3 }
{  or later). Licensed under the GNU General Public License, version 2 or      }
{  later                                                                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Screen.Gl;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Q3Render.Context.Intf,
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.GameHost.Win.Window, DelphiDoom.Quake3.Video.Intf;

type
  /// <summary>
  ///   A window of the given client size, in the middle of the work area, with a WGL context. While it is the one in
  ///   the foreground it keeps the cursor: hidden, clipped to the picture and read as relative motion. Full screen is
  ///   a window without border over the monitor: the mode of the display does not change
  /// </summary>
  TQ3GlScreen = class(TInterfacedObject, IQ3Screen, IQ3ScreenModes, IQ3GammaHardware)
  strict private
    FWindow: TGameHostWinWindow;
    FContext: IQ3GlContext;
    FArea: IGameHostCursorArea;
    FMouseLook: IQ3MouseLook;
    FClipped: Boolean;
    procedure ClipTo(AInside: Boolean);
  public
    /// <summary>Shows the window and makes the context; raises when it cannot, and nothing stays open</summary>
    constructor Create(const ATitle: string; AWidth, AHeight: Integer; const AEvents: IGameHostEventSink);
    destructor Destroy; override;
    /// <inheritdoc/>
    function GetContext: IQ3GlContext;
    /// <inheritdoc/>
    function Pump: Boolean;
    /// <inheritdoc/>
    function GetMouseLook: IQ3MouseLook;
    /// <inheritdoc/>
    procedure SetMode(AWidth, AHeight: Integer; AFullscreen: Boolean; out ADrawWidth, ADrawHeight: Integer);
    /// <inheritdoc/>
    function GetRamp(out ARamp: TQ3GammaRampTable): Boolean;
    /// <inheritdoc/>
    function SetRamp(const ARamp: TQ3GammaRampTable): Boolean;
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.GameHost.Factory, DelphiDoom.Q3Render.Context.Factory,
  DelphiDoom.Quake3.Input.MouseLook;

type
  // GetCursorPos and SetCursorPos are in the coordinates of ClientToScreen and ClipCursor
  TQ3WindowsCursor = class(TInterfacedObject, IQ3Cursor)
  public
    procedure GetPosition(out AX, AY: Integer);
    procedure SetPosition(AX, AY: Integer);
  end;

procedure TQ3WindowsCursor.GetPosition(out AX, AY: Integer);
var
  LPoint: TPoint;
begin
  LPoint.X := 0;
  LPoint.Y := 0;
  GetCursorPos(LPoint);
  AX := LPoint.X;
  AY := LPoint.Y;
end;

procedure TQ3WindowsCursor.SetPosition(AX, AY: Integer);
begin
  SetCursorPos(AX, AY);
end;

constructor TQ3GlScreen.Create(const ATitle: string; AWidth, AHeight: Integer; const AEvents: IGameHostEventSink);
begin
  inherited Create;
  FWindow := TGameHostFactory.CreateWindow(ATitle, AEvents, True);
  // Alt is the strafe key: it must not open the menu of the window (Alt+F4 still closes)
  FWindow.Translator.SuppressKeyMenu := True;
  FWindow.SetPlacement(False, 0, 0, True);
  FWindow.SetMode(AWidth, AHeight, False);
  FContext := TQ3GlContextFactory.CreateWindowContext(FWindow.Handle);
  FArea := TGameHostFactory.CreateCursorArea(FWindow);
  FMouseLook := TQ3CursorMouseLook.Create(FArea, TQ3WindowsCursor.Create);
end;

destructor TQ3GlScreen.Destroy;
begin
  ClipTo(False);
  // the context is deleted while its window is still there
  FContext := nil;
  FWindow.Free;
  inherited Destroy;
end;

procedure TQ3GlScreen.ClipTo(AInside: Boolean);
var
  LX: Integer;
  LY: Integer;
  LRect: TRect;
begin
  if AInside and FArea.ClientOrigin(LX, LY) then
  begin
    LRect.Left := LX;
    LRect.Top := LY;
    LRect.Right := LX + FArea.ClientWidth;
    LRect.Bottom := LY + FArea.ClientHeight;
    FClipped := ClipCursor(@LRect);
  end
  else if FClipped then
  begin
    ClipCursor(nil);
    FClipped := False;
  end;
end;

function TQ3GlScreen.GetContext: IQ3GlContext;
begin
  Result := FContext;
end;

function TQ3GlScreen.Pump: Boolean;
begin
  Result := FWindow.Pump;
  // the cursor must not leave the picture between two frames, or a click goes to another window
  ClipTo(Result and FArea.IsForeground);
end;

function TQ3GlScreen.GetMouseLook: IQ3MouseLook;
begin
  Result := FMouseLook;
end;

procedure TQ3GlScreen.SetMode(AWidth, AHeight: Integer; AFullscreen: Boolean; out ADrawWidth, ADrawHeight: Integer);
begin
  // the window keeps its handle, so the context stays
  FWindow.SetMode(AWidth, AHeight, AFullscreen);
  ADrawWidth := AWidth;
  ADrawHeight := AHeight;
  if AFullscreen then
  begin
    ADrawWidth := FArea.ClientWidth;
    ADrawHeight := FArea.ClientHeight;
  end;
end;

function TQ3GlScreen.GetRamp(out ARamp: TQ3GammaRampTable): Boolean;
var
  LContext: HDC;
begin
  LContext := GetDC(FWindow.Handle);
  try
    Result := GetDeviceGammaRamp(LContext, ARamp);
  finally
    ReleaseDC(FWindow.Handle, LContext);
  end;
end;

function TQ3GlScreen.SetRamp(const ARamp: TQ3GammaRampTable): Boolean;
var
  LContext: HDC;
  LRamp: TQ3GammaRampTable;
begin
  LRamp := ARamp;
  LContext := GetDC(FWindow.Handle);
  try
    Result := SetDeviceGammaRamp(LContext, LRamp);
  finally
    ReleaseDC(FWindow.Handle, LContext);
  end;
end;

end.
