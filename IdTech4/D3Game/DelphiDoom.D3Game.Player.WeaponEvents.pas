{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the weapon events of idPlayer             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (Event_EnableWeapon,          }
{  Event_DisableWeapon, Event_GetCurrentWeapon, Event_GetPreviousWeapon,       }
{  Event_SelectWeapon, Event_GetWeaponEntity, Event_GetIdealWeapon).           }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Player.WeaponEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   The weapon events of <c>idPlayer</c>: <c>enableWeapon</c>, <c>disableWeapon</c>, <c>getCurrentWeapon</c>,
  ///   <c>getPreviousWeapon</c>, <c>selectWeapon</c>, <c>getWeaponEntity</c>, <c>getIdealWeapon</c>
  /// </summary>
  TD3PlayerWeaponEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idPlayer</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: ID3EntityGame); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerWeapon.Intf;

procedure ReturnString(const AGame: ID3EntityGame; const AText: AnsiString);
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := AGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnString(AText);
end;

class procedure TD3PlayerWeaponEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: ID3EntityGame);
var
  LGame: ID3EntityGame;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('enableWeapon', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).Weapons.EnableWeapon;
    end);
  AType.AddEvent(ARegistry.Define('disableWeapon', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).Weapons.DisableWeapon;
    end);
  AType.AddEvent(ARegistry.Define('getCurrentWeapon', '', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnString(LGame, TD3Player(ATarget).Weapons.CurrentWeaponName);
    end);
  AType.AddEvent(ARegistry.Define('getPreviousWeapon', '', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnString(LGame, TD3Player(ATarget).Weapons.PreviousWeaponName);
    end);
  AType.AddEvent(ARegistry.Define('selectWeapon', 's', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).Weapons.SelectWeaponByName(AArgs[0].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('getWeaponEntity', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LWeapon: ID3PlayerWeapon;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LWeapon := TD3Player(ATarget).Weapons.GetWeapon;
      if Assigned(LWeapon) then
        LThreads.ReturnEntity(LWeapon.GetEntity.EntityNumber)
      else
        LThreads.ReturnEntity(-1);
    end);
  AType.AddEvent(ARegistry.Define('getIdealWeapon', '', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnString(LGame, TD3Player(ATarget).Weapons.IdealWeaponName);
    end);
end;

end.
