{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the guis of the entities                  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EntityGuis.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.HudGuis.Intf;

type
  /// <summary>
  ///   What a game gives to its entities for renderEntity.gui (Supports on the game): the uiManager of the guis of the
  ///   entities (nil without one: the entities have no gui, <c>setGuiParm</c> does nothing)
  /// </summary>
  ID3EntityGuiSource = interface
    ['{6E1A3F92-B47C-4D05-8A2E-93C5D1F07B48}']
    /// <summary>uiManager for the keys gui, gui2 and gui3 of the entities; nil without it</summary>
    function GetEntityGuis: ID3HudGuis;
  end;

implementation

end.
