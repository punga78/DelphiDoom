{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_main for the per-game OpenGL scene tests        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_main.pas in DelphiDoom.Tests.OpenGl.<Game> only: the swap of the buffers does not touch any window, it is a line of EventLog.
unit gl_main;

{$I Doom32.inc}

interface

procedure GL_SwapBuffers;

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlMainRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure GL_SwapBuffers; static;
    /// <summary>Writes its name in EventLog</summary>
    class procedure I_StartUpdate; static;
    /// <summary>Writes its name in EventLog</summary>
    class procedure I_FinishUpdate; static;
  end;

implementation

uses
  d_delphi;

procedure GL_SwapBuffers;
begin
  ShimEvent('GL_SwapBuffers');
end;

class procedure TGlMainRoutines.GL_SwapBuffers;
begin
  gl_main.GL_SwapBuffers;
end;

class procedure TGlMainRoutines.I_StartUpdate;
begin
  ShimEvent('I_StartUpdate');
end;

class procedure TGlMainRoutines.I_FinishUpdate;
begin
  ShimEvent('I_FinishUpdate');
end;

end.
