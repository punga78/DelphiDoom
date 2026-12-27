{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the window of the renderer                     }
{                                                                              }
{  ID3GlContext on Windows: a window of Framework\Sistema\GameHost (as         }
{  Quake3Server -glwindow and Doom3 -viewmap open it) and a WGL context with   }
{  the depth and the 8 bit stencil buffer that the shadows of Doom 3 need,     }
{  the extensions of dglOpenGL read; the parts of the window that its          }
{  keyboard and mouse read (ID3GlWindowInput). Only Doom3.dpr names this       }
{  unit: the tests never open a window. Written for this repository; licensed  }
{  under the GNU General Public License, version 2 or later.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Render.GlWindow;

{$I DelphiDoom.Doom3.inc}

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Math,
  dglOpenGL,
  DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.GameHost.Win.Window,
  DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.D3Backend.GlContext.Intf,
  DelphiDoom.Doom3.GlWindowInput.Intf;

type
  /// <summary>
  ///   A window with an OpenGL context of the compatibility profile (fixed function and ARB programs), double
  ///   buffered, 32 bit colour, 24 bit depth, 8 bit stencil; the floating point exceptions are masked inside its
  ///   methods only (the drivers want it; the game logic between them runs as before). The system cursor is not
  ///   shown over the client area (the mouse of the game puts it back in the middle) and Alt and F10 do not open
  ///   the menu of the window (they are keys of the game)
  /// </summary>
  TD3RenderGlWindow = class(TInterfacedObject, ID3GlContext, ID3GlWindowInput)
  strict private
    FWindow: TGameHostWinWindow;
    FCursorArea: IGameHostCursorArea;
    FMouseButtons: IGameHostMouseState;
    FWindowEvents: ID3InputFeed;
    FDeviceContext: HDC;
    FContext: HGLRC;
    class constructor Create;
    procedure Fail(const AMessage: string);
    procedure MakeContext;
  public
    /// <summary>
    ///   Shows the window of AWidth x AHeight and makes its context current; nothing stays open when it fails
    /// </summary>
    constructor Create(const ATitle: string; const AWidth, AHeight: Integer);
    destructor Destroy; override;
    /// <summary>GLimp_SwapBuffers</summary>
    procedure SwapBuffers;
    /// <summary>The messages of the window; False once it is closed</summary>
    function Pump: Boolean;
    /// <summary>The width of the client area</summary>
    function ClientWidth: Integer;
    /// <summary>The height of the client area</summary>
    function ClientHeight: Integer;
    /// <summary>Where the client area is on the screen</summary>
    function CursorArea: IGameHostCursorArea;
    /// <summary>The buttons of the mouse that the window saw go down</summary>
    function MouseButtons: IGameHostMouseState;
    /// <summary>The characters typed and the turns of the wheel</summary>
    function WindowEvents: ID3InputFeed;
  end;

  /// <summary>The window and its context could not be made</summary>
  ED3RenderGlWindowException = class(Exception);

implementation

uses
  DelphiDoom.GameHost.Factory,
  DelphiDoom.GameHost.MouseState,
  DelphiDoom.GameHost.EventFanOut,
  DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.Doom3.WindowEvents;

resourcestring
  SNoLibrary = 'opengl32.dll could not be loaded';
  SNoDeviceContext = 'GetDC failed (%d)';
  SNoPixelFormat = 'No OpenGL pixel format (%d)';
  SPixelFormatTooSmall = 'The OpenGL pixel format has %d depth bits and %d stencil bits: Doom 3 needs 24 and 8';
  SNoContext = 'The OpenGL context could not be made (%d)';

const
  // the masks the run time library starts with
  DEFAULT_EXCEPTION_MASK = [exDenormalized, exUnderflow, exPrecision];
  COLOR_BITS = 32;
  ALPHA_BITS = 8;
  DEPTH_BITS = 24;
  STENCIL_BITS = 8;

{ TD3RenderGlWindow }

class constructor TD3RenderGlWindow.Create;
begin
  // linking dglOpenGL masks every exception for the whole program: the other modes must compute as before
  SetExceptionMask(DEFAULT_EXCEPTION_MASK);
{$IFDEF CPUX86}
  Set8087CW(Get8087CW);
{$ENDIF}
end;

constructor TD3RenderGlWindow.Create(const ATitle: string; const AWidth, AHeight: Integer);
var
  LMask: TD3FloatMask;
begin
  inherited Create;
  LMask := TD3FloatMask.Create;
  try
    FMouseButtons := TGameHostMouseState.Create;
    FWindowEvents := TD3WindowEvents.Create;
    FWindow := TGameHostFactory.CreateWindow(ATitle,
      TGameHostEventFanOut.Create([FMouseButtons as IGameHostEventSink, FWindowEvents as IGameHostEventSink]), True);
    FWindow.Translator.SuppressKeyMenu := True;
    FCursorArea := TGameHostFactory.CreateCursorArea(FWindow);
    FWindow.SetPlacement(False, 0, 0, True);
    FWindow.SetMode(AWidth, AHeight, False);
    // when this fails Destroy (called by the failed constructor) releases what was made
    MakeContext;
  finally
    LMask.Free;
  end;
end;

destructor TD3RenderGlWindow.Destroy;
var
  LMask: TD3FloatMask;
begin
  LMask := TD3FloatMask.Create;
  try
    if FContext <> 0 then
    begin
      dglOpenGL.wglMakeCurrent(0, 0);
      dglOpenGL.wglDeleteContext(FContext);
    end;
    if (FDeviceContext <> 0) and Assigned(FWindow) then
      ReleaseDC(FWindow.Handle, FDeviceContext);
    // the area asks the window: it goes first
    FCursorArea := nil;
    FWindow.Free;
  finally
    LMask.Free;
  end;
  inherited Destroy;
end;

procedure TD3RenderGlWindow.Fail(const AMessage: string);
begin
  raise ED3RenderGlWindowException.CreateFmt(AMessage, [GetLastError]);
end;

procedure TD3RenderGlWindow.MakeContext;
var
  LFormat: TPixelFormatDescriptor;
  LChosen: TPixelFormatDescriptor;
  LIndex: Integer;
begin
  if not Assigned(GL_LibHandle) and not InitOpenGL then
    raise ED3RenderGlWindowException.Create(SNoLibrary);
  FDeviceContext := GetDC(FWindow.Handle);
  if FDeviceContext = 0 then
    Fail(SNoDeviceContext);
  FillChar(LFormat, SizeOf(LFormat), 0);
  LFormat.nSize := SizeOf(LFormat);
  LFormat.nVersion := 1;
  LFormat.dwFlags := PFD_DRAW_TO_WINDOW or PFD_SUPPORT_OPENGL or PFD_DOUBLEBUFFER;
  LFormat.iPixelType := PFD_TYPE_RGBA;
  LFormat.cColorBits := COLOR_BITS;
  LFormat.cAlphaBits := ALPHA_BITS;
  LFormat.cDepthBits := DEPTH_BITS;
  LFormat.cStencilBits := STENCIL_BITS;
  LFormat.iLayerType := PFD_MAIN_PLANE;
  LIndex := ChoosePixelFormat(FDeviceContext, @LFormat);
  if (LIndex = 0) or not SetPixelFormat(FDeviceContext, LIndex, @LFormat) then
    Fail(SNoPixelFormat);
  // ChoosePixelFormat gives the nearest format: one without the stencil of the shadows is refused here
  FillChar(LChosen, SizeOf(LChosen), 0);
  if not DescribePixelFormat(FDeviceContext, LIndex, SizeOf(LChosen), LChosen) or
    (LChosen.cStencilBits < STENCIL_BITS) or (LChosen.cDepthBits < DEPTH_BITS) then
    raise ED3RenderGlWindowException.CreateFmt(SPixelFormatTooSmall, [LChosen.cDepthBits, LChosen.cStencilBits]);
  FContext := dglOpenGL.wglCreateContext(FDeviceContext);
  if (FContext = 0) or not dglOpenGL.wglMakeCurrent(FDeviceContext, FContext) then
    Fail(SNoContext);
  // the functions of the extensions (ARB programs, multitexture, depth bounds...) of this context
  ReadExtensions;
end;

procedure TD3RenderGlWindow.SwapBuffers;
var
  LMask: TD3FloatMask;
begin
  LMask := TD3FloatMask.Create;
  try
    Winapi.Windows.SwapBuffers(FDeviceContext);
  finally
    LMask.Free;
  end;
end;

function TD3RenderGlWindow.Pump: Boolean;
var
  LMask: TD3FloatMask;
begin
  // the window procedure of the driver runs inside the messages
  LMask := TD3FloatMask.Create;
  try
    Result := FWindow.Pump;
  finally
    LMask.Free;
  end;
end;

function TD3RenderGlWindow.ClientWidth: Integer;
begin
  Result := Max(1, FWindow.State.ClientWidth);
end;

function TD3RenderGlWindow.ClientHeight: Integer;
begin
  Result := Max(1, FWindow.State.ClientHeight);
end;

function TD3RenderGlWindow.CursorArea: IGameHostCursorArea;
begin
  Result := FCursorArea;
end;

function TD3RenderGlWindow.MouseButtons: IGameHostMouseState;
begin
  Result := FMouseButtons;
end;

function TD3RenderGlWindow.WindowEvents: ID3InputFeed;
begin
  Result := FWindowEvents;
end;

end.
