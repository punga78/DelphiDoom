{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the gui a surface draws                   }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.RenderGui.Intf;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   The gui R_RenderGuiSurf asks to draw (idUserInterface::Redraw): it makes its 2D draw calls to the renderer,
  ///   which the renderer collects in its gui model
  /// </summary>
  ID3RenderGui = interface
    ['{9C2E5A71-4B08-4D3F-8E16-A7D05B3C9E42}']
    /// <summary>Draws the gui at the time of the view (milliseconds)</summary>
    procedure Redraw(const ATime: Integer);
  end;

implementation

end.
