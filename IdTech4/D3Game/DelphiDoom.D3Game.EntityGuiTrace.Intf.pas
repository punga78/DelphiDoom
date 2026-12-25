{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the trace of the player against the gui   }
{  surfaces of an entity                                                       }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EntityGuiTrace.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.GuiTrace.Intf;

type
  /// <summary>
  ///   What a game gives to its player for the focus on the guis (Supports on the game):
  ///   <c>gameRenderWorld-&gt;GuiTrace( ent-&gt;GetModelDefHandle(), start, end )</c>
  /// </summary>
  ID3EntityGuiTrace = interface
    ['{2E7F4B90-6A1D-4C38-9F52-B08D3E61A7C4}']
    /// <summary>
    ///   The trace from <c>AStart</c> to <c>AEnd</c> against the gui surfaces of the entity definition of the entity of
    ///   that number (handle -1 when it has none); no hit when the game has no render world
    /// </summary>
    function GuiTrace(const AEntityNumber: Integer; const AStart, AEnd: TIdVec3): TD3GuiPoint;
  end;

implementation

end.
