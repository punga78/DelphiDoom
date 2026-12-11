{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the screen on a window of Windows           }
{                                                                              }
{  The window is the one of Framework\GameHost (derived from OpenXcom, GPL v3  }
{  or later). Licensed under the GNU General Public License, version 2 or      }
{  later                                                                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Screen.Gl;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Q3Render.Context.Intf, DelphiDoom.GameHost.Win.Window;

type
  /// <summary>A window of the given client size, in the middle of the work area, with a WGL context</summary>
  TQ3GlScreen = class(TInterfacedObject, IQ3Screen)
  strict private
    FWindow: TGameHostWinWindow;
    FContext: IQ3GlContext;
  public
    /// <summary>Shows the window and makes the context; raises when it cannot, and nothing stays open</summary>
    constructor Create(const ATitle: string; AWidth, AHeight: Integer);
    destructor Destroy; override;
    /// <inheritdoc/>
    function GetContext: IQ3GlContext;
    /// <inheritdoc/>
    function Pump: Boolean;
  end;

implementation

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.GameHost.Factory,
  DelphiDoom.Q3Render.Context.Factory;

type
  // the program takes no input from the window yet: only Pump says that it was closed
  TQ3IgnoredEvents = class(TInterfacedObject, IGameHostEventSink)
  public
    procedure Post(const AEvent: TGameHostEvent);
  end;

procedure TQ3IgnoredEvents.Post(const AEvent: TGameHostEvent);
begin
end;

constructor TQ3GlScreen.Create(const ATitle: string; AWidth, AHeight: Integer);
begin
  inherited Create;
  FWindow := TGameHostFactory.CreateWindow(ATitle, TQ3IgnoredEvents.Create, False);
  FWindow.SetPlacement(False, 0, 0, True);
  FWindow.SetMode(AWidth, AHeight, False);
  FContext := TQ3GlContextFactory.CreateWindowContext(FWindow.Handle);
end;

destructor TQ3GlScreen.Destroy;
begin
  // the context is deleted while its window is still there
  FContext := nil;
  FWindow.Free;
  inherited Destroy;
end;

function TQ3GlScreen.GetContext: IQ3GlContext;
begin
  Result := FContext;
end;

function TQ3GlScreen.Pump: Boolean;
begin
  Result := FWindow.Pump;
end;

end.
