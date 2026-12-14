{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_sky for the per-game OpenGL scene tests         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_sky.pas in DelphiDoom.Tests.OpenGl.<Game> only: the initialization call is a line of EventLog.
unit gl_sky;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

procedure gld_CalculateSky(const ASize : Double);

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlSkyRoutines = class sealed
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_CalculateSky(const AASize: Double); static;
  end;

implementation

uses
  d_delphi;

procedure gld_CalculateSky(const ASize : Double);
begin
  ShimEvent('gld_CalculateSky ' + FloatToStr(ASize));
end;

class procedure TGlSkyRoutines.gld_CalculateSky(const AASize: Double);
begin
  gl_sky.gld_CalculateSky(AASize);
end;

end.
