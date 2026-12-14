{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_ambient for the per-game OpenGL scene tests     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_ambient.pas in DelphiDoom.Tests.OpenGl.<Game> only: the initialization call is a line of EventLog.
unit gl_ambient;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

procedure gld_InitAmbient;

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlAmbientRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_InitAmbient; static;
  end;

implementation

uses
  d_delphi;

procedure gld_InitAmbient;
begin
  ShimEvent('gld_InitAmbient');
end;

class procedure TGlAmbientRoutines.gld_InitAmbient;
begin
  gl_ambient.gld_InitAmbient;
end;

end.
