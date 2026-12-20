{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the alert of the AIs (what they hear)     }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AIAlert.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   gameLocal.AlertAI and GetAlertEntity: the actor that made a noise (a shot, an explosion, a hit) is heard by the
  ///   AIs for the next frame. A game that does not support it (Supports on the game) makes no noise.
  /// </summary>
  ID3AIAlerts = interface
    ['{C4A71E92-3B58-4D06-8F2E-61D9B7A0E35C}']
    /// <summary>idGameLocal::AlertAI: nothing for an entity that is not an actor (or nil)</summary>
    procedure AlertAI(const AEntity: TD3Entity);
    /// <summary>idGameLocal::GetAlertEntity: the actor heard in this frame, nil if none (or gone)</summary>
    function GetAlertEntity: TD3Entity;
  end;

implementation

end.
