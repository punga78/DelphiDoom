{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - IQ3WglPlatform on Windows and dglOpenGL    }
{                                                                              }
{  The pixel format is the one GLW_ChoosePFD of win32\win_glimp.c asks for     }
{  with the default cvars. Based on the Quake III Arena GPL Source Code (id    }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Context.WglPlatform;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Math, dglOpenGL, DelphiDoom.Q3Render.Context.Platform.Intf,
  DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>The real calls; nothing is opened until they are made</summary>
  TQ3WglPlatform = class(TInterfacedObject, IQ3WglPlatform)
  strict private
    class constructor Create;
    class function PixelFormat: TPixelFormatDescriptor; static;
  public
    /// <inheritdoc/>
    function LoadGlLibrary: Boolean;
    /// <inheritdoc/>
    function GetDeviceContext(AWindow: HWND): HDC;
    /// <inheritdoc/>
    function ChoosePixelFormat(ADeviceContext: HDC): Integer;
    /// <inheritdoc/>
    function SetPixelFormat(ADeviceContext: HDC; AFormat: Integer): Boolean;
    /// <inheritdoc/>
    function CreateContext(ADeviceContext: HDC): HGLRC;
    /// <inheritdoc/>
    function MakeCurrent(ADeviceContext: HDC; AContext: HGLRC): Boolean;
    /// <inheritdoc/>
    procedure DeleteContext(AContext: HGLRC);
    /// <inheritdoc/>
    procedure ReleaseDeviceContext(AWindow: HWND; ADeviceContext: HDC);
    /// <inheritdoc/>
    function SwapBuffers(ADeviceContext: HDC): Boolean;
    /// <inheritdoc/>
    function CreateApi: IQ3GlApi;
    /// <inheritdoc/>
    function Describe: string;
    /// <inheritdoc/>
    function LastErrorText: string;
  end;

implementation

uses
  DelphiDoom.Q3Render.Backend.Gl.OpenGlApi;

resourcestring
  SDescription = 'OpenGL %s, renderer "%s", vendor "%s"';

const
  // the masks the run time library starts with; see the class constructor
  DEFAULT_EXCEPTION_MASK = [exDenormalized, exUnderflow, exPrecision];

class constructor TQ3WglPlatform.Create;
begin
  // The initialization of dglOpenGL masks every floating point exception for the whole program, only because the
  // unit is linked. The program must compute as without it: the masks of the run time library come back here
  // (as in GameHost.Win.OpenGlVideoDevice)
  SetExceptionMask(DEFAULT_EXCEPTION_MASK);
{$IFDEF CPUX86}
  // setting the control word again also makes it the one the threads started later take
  Set8087CW(Get8087CW);
{$ENDIF}
end;

class function TQ3WglPlatform.PixelFormat: TPixelFormatDescriptor;
begin
  Result := Default(TPixelFormatDescriptor);
  Result.nSize := SizeOf(Result);
  Result.nVersion := 1;
  Result.dwFlags := PFD_DRAW_TO_WINDOW or PFD_SUPPORT_OPENGL or PFD_DOUBLEBUFFER;
  Result.iPixelType := PFD_TYPE_RGBA;
  Result.cColorBits := 32;
  // r_depthbits 24 and r_stencilbits 8: the world needs the depth buffer
  Result.cDepthBits := 24;
  Result.cStencilBits := 8;
  Result.iLayerType := PFD_MAIN_PLANE;
end;

function TQ3WglPlatform.LoadGlLibrary: Boolean;
begin
  Result := Assigned(GL_LibHandle) or InitOpenGL;
end;

function TQ3WglPlatform.GetDeviceContext(AWindow: HWND): HDC;
begin
  Result := Winapi.Windows.GetDC(AWindow);
end;

function TQ3WglPlatform.ChoosePixelFormat(ADeviceContext: HDC): Integer;
var
  LFormat: TPixelFormatDescriptor;
begin
  LFormat := PixelFormat;
  Result := Winapi.Windows.ChoosePixelFormat(ADeviceContext, @LFormat);
end;

function TQ3WglPlatform.SetPixelFormat(ADeviceContext: HDC; AFormat: Integer): Boolean;
var
  LFormat: TPixelFormatDescriptor;
begin
  LFormat := PixelFormat;
  Result := Winapi.Windows.SetPixelFormat(ADeviceContext, AFormat, @LFormat);
end;

function TQ3WglPlatform.CreateContext(ADeviceContext: HDC): HGLRC;
begin
  Result := dglOpenGL.wglCreateContext(ADeviceContext);
end;

function TQ3WglPlatform.MakeCurrent(ADeviceContext: HDC; AContext: HGLRC): Boolean;
begin
  Result := dglOpenGL.wglMakeCurrent(ADeviceContext, AContext);
end;

procedure TQ3WglPlatform.DeleteContext(AContext: HGLRC);
begin
  dglOpenGL.wglDeleteContext(AContext);
end;

procedure TQ3WglPlatform.ReleaseDeviceContext(AWindow: HWND; ADeviceContext: HDC);
begin
  Winapi.Windows.ReleaseDC(AWindow, ADeviceContext);
end;

function TQ3WglPlatform.SwapBuffers(ADeviceContext: HDC): Boolean;
begin
  Result := Winapi.Windows.SwapBuffers(ADeviceContext);
end;

function TQ3WglPlatform.CreateApi: IQ3GlApi;
begin
  // reads the entry points of the current context and checks the multitexture
  Result := TQ3OpenGlApi.Create;
end;

function TQ3WglPlatform.Describe: string;
begin
  Result := Format(SDescription, [string(AnsiString(glGetString(GL_VERSION))),
    string(AnsiString(glGetString(GL_RENDERER))), string(AnsiString(glGetString(GL_VENDOR)))]);
end;

function TQ3WglPlatform.LastErrorText: string;
var
  LCode: Cardinal;
begin
  LCode := GetLastError;
  Result := Format('%s (%d)', [SysErrorMessage(LCode), LCode]);
end;

end.
