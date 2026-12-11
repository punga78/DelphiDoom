{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the calls of Windows and WGL that making   }
{  a context takes                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Context.Platform.Intf;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  Winapi.Windows, DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>What TQ3WglContext asks the system for: the real one is on WGL, a test gives a fake</summary>
  IQ3WglPlatform = interface
    ['{0E7D4A92-5C1B-4F83-B6E0-91A2C7D358F5}']
    /// <summary>Loads the OpenGL library (QGL_Init)</summary>
    function LoadGlLibrary: Boolean;
    /// <summary>GetDC; 0 when it fails</summary>
    function GetDeviceContext(AWindow: HWND): HDC;
    /// <summary>The pixel format of the renderer (colour, depth, stencil, double buffer); 0 when there is none</summary>
    function ChoosePixelFormat(ADeviceContext: HDC): Integer;
    /// <summary>SetPixelFormat</summary>
    function SetPixelFormat(ADeviceContext: HDC; AFormat: Integer): Boolean;
    /// <summary>wglCreateContext; 0 when it fails</summary>
    function CreateContext(ADeviceContext: HDC): HGLRC;
    /// <summary>wglMakeCurrent; (0, 0) lets go of the current context</summary>
    function MakeCurrent(ADeviceContext: HDC; AContext: HGLRC): Boolean;
    /// <summary>wglDeleteContext</summary>
    procedure DeleteContext(AContext: HGLRC);
    /// <summary>ReleaseDC</summary>
    procedure ReleaseDeviceContext(AWindow: HWND; ADeviceContext: HDC);
    /// <summary>SwapBuffers</summary>
    function SwapBuffers(ADeviceContext: HDC): Boolean;
    /// <summary>The calls on the current context; raises EQ3RenderException when it lacks what is needed</summary>
    function CreateApi: IQ3GlApi;
    /// <summary>Version, renderer and vendor of the current context</summary>
    function Describe: string;
    /// <summary>The reason of the last call that failed</summary>
    function LastErrorText: string;
  end;

implementation

end.
