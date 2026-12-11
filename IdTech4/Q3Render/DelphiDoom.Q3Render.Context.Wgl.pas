{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the WGL context of a window                }
{                                                                              }
{  GLimp_Init and GLimp_Shutdown of win32\win_glimp.c, windowed only. Based on }
{  the Quake III Arena GPL Source Code (id Software). Copyright (C) 1999-2005  }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Context.Wgl;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  Winapi.Windows, System.SysUtils, DelphiDoom.Q3Render.Context.Intf, DelphiDoom.Q3Render.Context.Platform.Intf,
  DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>
  ///   Makes a context on a window that exists, makes it current, reads its calls and gives it the state of
  ///   GL_SetDefaultState. When a step fails it raises EQ3RenderException with the reason and releases what was made.
  ///   The window is not owned: it must outlive the context, and it keeps the pixel format that was set on it. The
  ///   floating point exceptions are masked while the system and the driver are called
  /// </summary>
  TQ3WglContext = class(TInterfacedObject, IQ3GlContext)
  strict private
    FPlatform: IQ3WglPlatform;
    FApi: IQ3GlApi;
    FWindow: HWND;
    FDeviceContext: HDC;
    FHandle: HGLRC;
    FCurrent: Boolean;
    FDescription: string;
    procedure Open;
    procedure Close;
    procedure Fail(const AMessage: string);
  public
    /// <summary>The context of the window, current on this thread</summary>
    constructor Create(const APlatform: IQ3WglPlatform; AWindow: HWND);
    destructor Destroy; override;
    /// <inheritdoc/>
    function GetApi: IQ3GlApi;
    /// <inheritdoc/>
    function Describe: string;
    /// <inheritdoc/>
    procedure Present;
  end;

implementation

uses
  DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Backend.Gl.DefaultState, DelphiDoom.Decl.Q3Shader.Calc.FloatMask;

resourcestring
  SNoWindow = 'There is no window for the OpenGL context';
  SNoLibrary = 'The OpenGL library could not be loaded';
  SNoDeviceContext = 'GetDC failed: %s';
  SNoPixelFormat = 'No OpenGL pixel format was found: %s';
  SSetPixelFormat = 'SetPixelFormat failed: %s';
  SNoContext = 'wglCreateContext failed: %s';
  SMakeCurrent = 'wglMakeCurrent failed: %s';
  SSwapBuffers = 'SwapBuffers failed: %s';

constructor TQ3WglContext.Create(const APlatform: IQ3WglPlatform; AWindow: HWND);
begin
  inherited Create;
  if not Assigned(APlatform) then
    raise EArgumentNilException.Create('APlatform');
  FPlatform := APlatform;
  FWindow := AWindow;
  // a raise here runs the destructor, which releases what Open made
  Open;
end;

destructor TQ3WglContext.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TQ3WglContext.Fail(const AMessage: string);
begin
  raise EQ3RenderException.Create(Format(AMessage, [FPlatform.LastErrorText]));
end;

procedure TQ3WglContext.Open;
var
  LMask: IInterface;
  LFormat: Integer;
begin
  if FWindow = 0 then
    raise EQ3RenderException.Create(SNoWindow);
  LMask := TQ3FloatMask.Enter;
  if not FPlatform.LoadGlLibrary then
    raise EQ3RenderException.Create(SNoLibrary);
  FDeviceContext := FPlatform.GetDeviceContext(FWindow);
  if FDeviceContext = 0 then
    Fail(SNoDeviceContext);
  LFormat := FPlatform.ChoosePixelFormat(FDeviceContext);
  if LFormat = 0 then
    Fail(SNoPixelFormat);
  if not FPlatform.SetPixelFormat(FDeviceContext, LFormat) then
    Fail(SSetPixelFormat);
  FHandle := FPlatform.CreateContext(FDeviceContext);
  if FHandle = 0 then
    Fail(SNoContext);
  if not FPlatform.MakeCurrent(FDeviceContext, FHandle) then
    Fail(SMakeCurrent);
  FCurrent := True;
  FApi := FPlatform.CreateApi;
  FDescription := FPlatform.Describe;
  TQ3GlDefaultState.Apply(FApi);
end;

procedure TQ3WglContext.Close;
var
  LMask: IInterface;
begin
  if not Assigned(FPlatform) then
    Exit;
  LMask := TQ3FloatMask.Enter;
  FApi := nil;
  if FCurrent then
    FPlatform.MakeCurrent(0, 0);
  FCurrent := False;
  if FHandle <> 0 then
    FPlatform.DeleteContext(FHandle);
  FHandle := 0;
  if FDeviceContext <> 0 then
    FPlatform.ReleaseDeviceContext(FWindow, FDeviceContext);
  FDeviceContext := 0;
end;

function TQ3WglContext.GetApi: IQ3GlApi;
begin
  Result := FApi;
end;

function TQ3WglContext.Describe: string;
begin
  Result := FDescription;
end;

procedure TQ3WglContext.Present;
var
  LMask: IInterface;
begin
  LMask := TQ3FloatMask.Enter;
  if not FPlatform.SwapBuffers(FDeviceContext) then
    Fail(SSwapBuffers);
end;

end.
