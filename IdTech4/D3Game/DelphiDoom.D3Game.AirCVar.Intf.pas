{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - pm_air as the player reads it             }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AirCVar.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary><c>pm_air</c> (<c>pm_airTics</c> of the original) as the player reads it</summary>
  ID3AirCVar = interface
    ['{A4C6E2D0-3B75-4F18-9D2A-61E8B7F05C93}']
    /// <summary>pm_airTics.GetInteger(): the frames the player can be without air</summary>
    function GetAirTics: Integer;
  end;

implementation

end.
