{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of mt_utils for the per-game OpenGL tests             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\mt_utils.pas in DelphiDoom.Tests.OpenGl.<Game> only
unit mt_utils;

{$I Doom32.inc}

interface

type
  /// <summary>The class of the real unit: only what TEngineGlRendererDisplay calls</summary>
  TWorkerRoutines = class sealed
  public
    /// <summary>Clears the block on the calling thread and writes its size in EventLog</summary>
    class procedure MT_ZeroMemory(const ADest: Pointer; const ACount: Integer); static;
  end;

implementation

uses
  d_delphi;

class procedure TWorkerRoutines.MT_ZeroMemory(const ADest: Pointer; const ACount: Integer);
begin
  FillChar(ADest^, ACount, 0);
  ShimEvent('MT_ZeroMemory');
end;

end.
