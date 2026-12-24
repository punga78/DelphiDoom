{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the OpenGL context of the window            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Gl.Context;

{$I DelphiDoom.Doom3.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Math, dglOpenGL, DelphiDoom.D3Backend.FloatMask;

type
  /// <summary>
  ///   A WGL context with a depth buffer, current on the thread that made it. The floating point exceptions of the
  ///   FPU and of SSE are masked while it lives, as the drivers want
  /// </summary>
  TD3ViewGlContext = class
  strict private
    FWindow: HWND;
    FDeviceContext: HDC;
    FContext: HGLRC;
    FMask: TD3FloatMask;
    class constructor Create;
    procedure Fail(const AMessage: string);
  public
    /// <summary>The context of the window; ED3ViewException when it cannot be made</summary>
    constructor Create(const AWindow: HWND);
    destructor Destroy; override;
    /// <summary>Shows what was drawn</summary>
    procedure Present;
  end;

implementation

uses
  DelphiDoom.Doom3.View.Types;

const
  SNoLibrary = 'opengl32.dll could not be loaded';
  SNoDeviceContext = 'GetDC failed (%d)';
  SNoPixelFormat = 'No OpenGL pixel format (%d)';
  SNoContext = 'The OpenGL context could not be made (%d)';
  // the masks the run time library starts with
  DEFAULT_EXCEPTION_MASK = [exDenormalized, exUnderflow, exPrecision];

class constructor TD3ViewGlContext.Create;
begin
  // linking dglOpenGL masks every exception for the whole program: the headless mode must compute as before
  SetExceptionMask(DEFAULT_EXCEPTION_MASK);
{$IFDEF CPUX86}
  Set8087CW(Get8087CW);
{$ENDIF}
end;

procedure TD3ViewGlContext.Fail(const AMessage: string);
begin
  raise ED3ViewException.CreateFmt(AMessage, [GetLastError]);
end;

constructor TD3ViewGlContext.Create(const AWindow: HWND);
var
  LFormat: TPixelFormatDescriptor;
  LIndex: Integer;
begin
  inherited Create;
  FMask := TD3FloatMask.Create;
  if not Assigned(GL_LibHandle) and not InitOpenGL then
    raise ED3ViewException.Create(SNoLibrary);
  FWindow := AWindow;
  FDeviceContext := GetDC(AWindow);
  if FDeviceContext = 0 then
    Fail(SNoDeviceContext);
  FillChar(LFormat, SizeOf(LFormat), 0);
  LFormat.nSize := SizeOf(LFormat);
  LFormat.nVersion := 1;
  LFormat.dwFlags := PFD_DRAW_TO_WINDOW or PFD_SUPPORT_OPENGL or PFD_DOUBLEBUFFER;
  LFormat.iPixelType := PFD_TYPE_RGBA;
  LFormat.cColorBits := 32;
  LFormat.cDepthBits := 24;
  LFormat.iLayerType := PFD_MAIN_PLANE;
  LIndex := ChoosePixelFormat(FDeviceContext, @LFormat);
  if (LIndex = 0) or not SetPixelFormat(FDeviceContext, LIndex, @LFormat) then
    Fail(SNoPixelFormat);
  FContext := dglOpenGL.wglCreateContext(FDeviceContext);
  if (FContext = 0) or not dglOpenGL.wglMakeCurrent(FDeviceContext, FContext) then
    Fail(SNoContext);
  ReadExtensions;
end;

destructor TD3ViewGlContext.Destroy;
begin
  if FContext <> 0 then
  begin
    dglOpenGL.wglMakeCurrent(0, 0);
    dglOpenGL.wglDeleteContext(FContext);
  end;
  if FDeviceContext <> 0 then
    ReleaseDC(FWindow, FDeviceContext);
  // the two masks of before, after the last call to the driver
  FMask.Free;
  inherited Destroy;
end;

procedure TD3ViewGlContext.Present;
begin
  SwapBuffers(FDeviceContext);
end;

end.
