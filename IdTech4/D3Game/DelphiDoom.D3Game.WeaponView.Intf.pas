{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the view of the player reads of the  }
{  weapon                                                                      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WeaponView.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.PlayerView.Types;

type
  /// <summary>What the view of the player reads of the weapon (idWeapon::GetWeaponAngleOffsets and others)</summary>
  ID3WeaponView = interface
    ['{6E2B9D41-3C7A-4F15-B8E0-57A1C4D9F263}']
    /// <summary>The offsets of the view weapon and the zoom of the weapon def (those of Clear before a def)</summary>
    function GetViewOffsets: TD3WeaponViewOffsets;
  end;

implementation

end.
