{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the presentation of a frame               }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.FramePresenter.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>What the frame of the game asks of the presentation of its entities to the render world</summary>
  ID3FramePresenter = interface
    ['{E1B74C25-0A93-4F6D-B82E-5C19D7A0F364}']
    /// <summary>Presents every entity after a frame</summary>
    procedure PresentFrame;
    /// <summary>Gives back every definition the presentation made (before the map goes away)</summary>
    procedure FreeAll;
  end;

implementation

end.
