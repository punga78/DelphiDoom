{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_automap for the per-game OpenGL scene tests     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_automap.pas in DelphiDoom.Tests.OpenGl.<Game> only: the initialization call is a line of EventLog.
unit gl_automap;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

procedure gld_InitAutomap;

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlAutomapRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_InitAutomap; static;
  end;

implementation

uses
  d_delphi;

procedure gld_InitAutomap;
begin
  ShimEvent('gld_InitAutomap');
end;

class procedure TGlAutomapRoutines.gld_InitAutomap;
begin
  gl_automap.gld_InitAutomap;
end;

end.
