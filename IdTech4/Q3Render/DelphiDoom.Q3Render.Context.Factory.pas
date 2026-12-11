{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the factory of the context of a window     }
{                                                                              }
{  Apart from TQ3RenderFactory so that a program that opens no window does not }
{  link OpenGL.                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Context.Factory;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  Winapi.Windows, DelphiDoom.Q3Render.Context.Intf;

type
  /// <summary>The only place that knows the classes of the real context</summary>
  TQ3GlContextFactory = class sealed
  public
    /// <summary>The context of a window on WGL; raises EQ3RenderException when it cannot be made</summary>
    class function CreateWindowContext(AWindow: HWND): IQ3GlContext; static;
  end;

implementation

uses
  DelphiDoom.Q3Render.Context.Wgl, DelphiDoom.Q3Render.Context.WglPlatform;

class function TQ3GlContextFactory.CreateWindowContext(AWindow: HWND): IQ3GlContext;
begin
  Result := TQ3WglContext.Create(TQ3WglPlatform.Create, AWindow);
end;

end.
