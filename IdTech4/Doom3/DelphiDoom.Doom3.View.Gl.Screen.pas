{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the window                                  }
{                                                                              }
{  The window is the one of Framework\Sistema\GameHost (derived from OpenXcom, GPL v3 }
{  or later). Licensed under the GNU General Public License, version 2 or      }
{  later                                                                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Gl.Screen;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Imaging.Rgba.Image, DelphiDoom.GameHost.Events.Intf, DelphiDoom.GameHost.Win.Window,
  DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Scene, DelphiDoom.Doom3.View.Screen.Intf,
  DelphiDoom.Doom3.View.Gl.Context, DelphiDoom.Doom3.View.Gl.Renderer, DelphiDoom.Doom3.View.KeyMap,
  DelphiDoom.Doom3.View.MouseLook;

type
  /// <summary>
  ///   A window with an OpenGL context: the only class of the viewer that opens something. Only the program makes it
  /// </summary>
  TD3ViewGlScreen = class(TInterfacedObject, ID3ViewScreen)
  strict private
    FWindow: TGameHostWinWindow;
    FContext: TD3ViewGlContext;
    FRenderer: TD3ViewGlRenderer;
    FKeys: TD3ViewKeyMap;
    FMouse: TD3ViewMouseLook;
  public
    /// <summary>Shows the window; raises when it cannot, and nothing stays open</summary>
    constructor Create(const ATitle: string; const AWidth, AHeight: Integer);
    destructor Destroy; override;
    /// <inheritdoc/>
    function UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
    /// <inheritdoc/>
    procedure SetScene(const AScene: TD3ViewScene);
    /// <inheritdoc/>
    function Pump: Boolean;
    /// <inheritdoc/>
    function ReadInput: TD3ViewInput;
    /// <inheritdoc/>
    procedure Draw(const APose: TD3ViewPose);
  end;

implementation

uses
  DelphiDoom.GameHost.Factory, DelphiDoom.GameHost.KeyState, DelphiDoom.Doom3.View.WindowsCursor;

constructor TD3ViewGlScreen.Create(const ATitle: string; const AWidth, AHeight: Integer);
var
  LState: TGameHostKeyState;
  LSink: IGameHostEventSink;
  LKeys: IGameHostKeyState;
begin
  inherited Create;
  LState := TGameHostKeyState.Create;
  LSink := LState;
  LKeys := LState;
  FWindow := TGameHostFactory.CreateWindow(ATitle, LSink, True);
  FWindow.SetPlacement(False, 0, 0, True);
  FWindow.SetMode(AWidth, AHeight, False);
  FContext := TD3ViewGlContext.Create(FWindow.Handle);
  FRenderer := TD3ViewGlRenderer.Create;
  FKeys := TD3ViewKeyMap.Create(LKeys);
  FMouse := TD3ViewMouseLook.Create(TGameHostFactory.CreateCursorArea(FWindow), TD3ViewWindowsCursor.Create);
end;

destructor TD3ViewGlScreen.Destroy;
begin
  FMouse.Free;
  FKeys.Free;
  // textures and lists are deleted in their context, and the context while its window is there
  FRenderer.Free;
  FContext.Free;
  FWindow.Free;
  inherited Destroy;
end;

function TD3ViewGlScreen.UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
begin
  Result := FRenderer.UploadTexture(AImage, AClamp);
end;

procedure TD3ViewGlScreen.SetScene(const AScene: TD3ViewScene);
begin
  FRenderer.SetScene(AScene);
end;

function TD3ViewGlScreen.Pump: Boolean;
begin
  Result := FWindow.Pump;
end;

function TD3ViewGlScreen.ReadInput: TD3ViewInput;
begin
  Result := FKeys.Read;
  FMouse.Read(Result.LookX, Result.LookY);
end;

procedure TD3ViewGlScreen.Draw(const APose: TD3ViewPose);
var
  LWidth: Integer;
  LHeight: Integer;
begin
  LWidth := FWindow.State.ClientWidth;
  LHeight := FWindow.State.ClientHeight;
  FRenderer.Draw(APose, LWidth, LHeight);
  FContext.Present;
end;

end.
