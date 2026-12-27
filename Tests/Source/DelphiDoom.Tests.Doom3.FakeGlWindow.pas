{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the input side of a window that   }
{  is not one                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FakeGlWindow;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.Doom3.GlWindowInput.Intf;

type
  /// <summary>
  ///   A window of 640 x 480 whose client area starts at (100, 50) of the screen, in the foreground until the test
  ///   says otherwise; its events go to the real buttons (TGameHostMouseState) and characters (TD3WindowEvents)
  /// </summary>
  TFakeGlWindow = class(TInterfacedObject, ID3GlWindowInput, IGameHostCursorArea)
  strict private
    FButtons: IGameHostMouseState;
    FEvents: ID3InputFeed;
    FSink: IGameHostEventSink;
    FForeground: Boolean;
  public
    const
      /// <summary>The top left corner of the client area on the screen</summary>
      ORIGIN_X = 100;
      /// <summary>The top left corner of the client area on the screen</summary>
      ORIGIN_Y = 50;
      /// <summary>The size of the client area</summary>
      WIDTH = 640;
      /// <summary>The size of the client area</summary>
      HEIGHT = 480;
    /// <summary>In the foreground, no button down</summary>
    constructor Create;
    /// <summary>Itself</summary>
    function CursorArea: IGameHostCursorArea;
    /// <summary>The buttons that the events posted put down</summary>
    function MouseButtons: IGameHostMouseState;
    /// <summary>The characters and the wheel of the events posted</summary>
    function WindowEvents: ID3InputFeed;
    /// <summary>(ORIGIN_X, ORIGIN_Y)</summary>
    function ClientOrigin(out AX, AY: Integer): Boolean;
    /// <summary>WIDTH</summary>
    function ClientWidth: Integer;
    /// <summary>HEIGHT</summary>
    function ClientHeight: Integer;
    /// <summary>What the test set</summary>
    function IsForeground: Boolean;
    /// <summary>An event of the window, to the buttons and to the characters</summary>
    procedure Post(const AEvent: TGameHostEvent);
    /// <summary>Whether the window is in the foreground</summary>
    property Foreground: Boolean read FForeground write FForeground;
  end;

implementation

uses
  DelphiDoom.GameHost.MouseState, DelphiDoom.GameHost.EventFanOut, DelphiDoom.Doom3.WindowEvents;

{ TFakeGlWindow }

constructor TFakeGlWindow.Create;
begin
  inherited Create;
  FButtons := TGameHostMouseState.Create;
  FEvents := TD3WindowEvents.Create;
  FSink := TGameHostEventFanOut.Create([FButtons as IGameHostEventSink, FEvents as IGameHostEventSink]);
  FForeground := True;
end;

function TFakeGlWindow.CursorArea: IGameHostCursorArea;
begin
  Result := Self;
end;

function TFakeGlWindow.MouseButtons: IGameHostMouseState;
begin
  Result := FButtons;
end;

function TFakeGlWindow.WindowEvents: ID3InputFeed;
begin
  Result := FEvents;
end;

function TFakeGlWindow.ClientOrigin(out AX, AY: Integer): Boolean;
begin
  AX := ORIGIN_X;
  AY := ORIGIN_Y;
  Result := True;
end;

function TFakeGlWindow.ClientWidth: Integer;
begin
  Result := WIDTH;
end;

function TFakeGlWindow.ClientHeight: Integer;
begin
  Result := HEIGHT;
end;

function TFakeGlWindow.IsForeground: Boolean;
begin
  Result := FForeground;
end;

procedure TFakeGlWindow.Post(const AEvent: TGameHostEvent);
begin
  FSink.Post(AEvent);
end;

end.
