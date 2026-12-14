{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_models for the per-game OpenGL scene tests      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_models.pas in DelphiDoom.Tests.OpenGl.<Game> only: the initialization call is a line of EventLog.
unit gl_models;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

procedure gld_InitModels;

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlModelRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_InitModels; static;
  end;

implementation

uses
  d_delphi;

procedure gld_InitModels;
begin
  ShimEvent('gld_InitModels');
end;

class procedure TGlModelRoutines.gld_InitModels;
begin
  gl_models.gld_InitModels;
end;

end.
