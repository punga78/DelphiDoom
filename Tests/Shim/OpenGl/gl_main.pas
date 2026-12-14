{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_main for the OpenGL 2D mode unit                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_main.pas in DelphiDoom.Tests.OpenGl only: the swap of the
// buffers does not touch any window, it calls the hook the test sets (nil = nothing).
unit gl_main;

{$I Doom32.inc}

interface

var
  SwapBuffersHook: procedure;

procedure GL_SwapBuffers;

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlMainRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure GL_SwapBuffers; static;
  end;

implementation

procedure GL_SwapBuffers;
begin
  if Assigned(SwapBuffersHook) then
    SwapBuffersHook;
end;

class procedure TGlMainRoutines.GL_SwapBuffers;
begin
  gl_main.GL_SwapBuffers;
end;

end.
