{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the presentation to the renderer did }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderPresentation.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.RenderPresentation.Types;

type
  /// <summary>What the program asks of the presentation of the entities to the render world</summary>
  ID3RenderPresentation = interface
    ['{4F86A1D3-2B5C-4E97-A0D8-73C1E95B2F04}']
    /// <summary>What the presentation put in the world (counted at the last frame) and the calls it made</summary>
    function Stats: TD3RenderPresentStats;
    /// <summary>The entity definition is the one of an MD5 model</summary>
    function IsMd5Handle(const AHandle: Integer): Boolean;
  end;

implementation

end.
