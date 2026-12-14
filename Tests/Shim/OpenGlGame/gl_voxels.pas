{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_voxels for the per-game OpenGL scene tests      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_voxels.pas in DelphiDoom.Tests.OpenGl.<Game> only: the initialization call is a line of EventLog.
unit gl_voxels;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

procedure gld_InitVoxels;

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlVoxelRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_InitVoxels; static;
  end;

implementation

uses
  d_delphi;

procedure gld_InitVoxels;
begin
  ShimEvent('gld_InitVoxels');
end;

class procedure TGlVoxelRoutines.gld_InitVoxels;
begin
  gl_voxels.gld_InitVoxels;
end;

end.
