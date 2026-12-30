{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of d_net for the per-game OpenGL tests                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\d_net.pas in DelphiDoom.Tests.OpenGl.<Game> only
unit d_net;

{$I Doom32.inc}

interface

type
  /// <summary>The class of the real unit: only what TEngineGlRendererDisplay reads</summary>
  TNetLoopState = class sealed
  public
    class var
      firstinterpolation: Boolean;
  end;

implementation

end.
