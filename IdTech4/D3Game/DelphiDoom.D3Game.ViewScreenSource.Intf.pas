{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the game that has a screen for the view   }
{  of the player                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ViewScreenSource.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ViewScreen.Intf;

type
  /// <summary>The game that has a screen for the view of the player (nil: nothing is drawn over the view)</summary>
  ID3ViewScreenSource = interface
    ['{4E8A1D63-B95C-4C27-8F3A-61D0E2B7C945}']
    /// <summary>The screen, nil without one</summary>
    function GetViewScreen: ID3ViewScreen;
  end;

implementation

end.
