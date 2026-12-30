{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of hu_stuff for the per-game OpenGL tests             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the hu_stuff.pas of the game in DelphiDoom.Tests.OpenGl.<Game> only
unit hu_stuff;

{$I Doom32.inc}

interface

type
  /// <summary>The class of the real unit: only what TEngineGlRendererDisplay calls</summary>
  THudRoutines = class sealed
  public
    /// <summary>Writes its name in EventLog</summary>
    class procedure HU_DoFPSStuff; static;
  end;

implementation

uses
  d_delphi;

class procedure THudRoutines.HU_DoFPSStuff;
begin
  ShimEvent('HU_DoFPSStuff');
end;

end.
