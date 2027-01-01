{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idVacuumSeparatorEntity                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp                         }
{  (idVacuumSeparatorEntity). Based on the Doom 3 GPL Source Code.             }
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
unit DelphiDoom.D3Game.VacuumSeparator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idVacuumSeparatorEntity (<c>func_vacuumSeparator</c>): closes for the air and the location strings
  ///   (<c>PS_BLOCK_AIR or PS_BLOCK_LOCATION</c>) the portal within 16 units of its origin, with a warning if there
  ///   is none; <c>activate</c> lets the vacuum through (a blown out window). A game with no render world has no
  ///   portals: the separator is then only an entity, with no warning.
  /// </summary>
  TD3VacuumSeparator = class(TD3Entity)
  strict private
    FPortal: Integer;
    procedure EventActivate;
  public
    /// <summary>idVacuumSeparatorEntity::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idVacuumSeparatorEntity::Save: the portal and its state (0 in a game with no render world)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idVacuumSeparatorEntity::Restore: the state goes back to the render world</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idVacuumSeparatorEntity</c> (superclass <c>idEntity</c>) with its <c>activate</c> event; call it
    ///   before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>The handle of the portal the separator closes, 0 if it found none</summary>
    property Portal: Integer read FPortal;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Portals.Intf, DelphiDoom.D3Render.Types;

const
  SVacuumSeparatorClass = 'idVacuumSeparatorEntity';
  SNoPortal = 'VacuumSeparator ''%s'' didn''t contact a portal';
  // idBounds( origin ).Expand( 16 )
  SEPARATOR_EXPAND = 16;

class procedure TD3VacuumSeparator.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SVacuumSeparatorClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3VacuumSeparator.Create(LGame, LGame);
    end, TD3VacuumSeparator.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3VacuumSeparator(ATarget).EventActivate;
    end);
end;

class procedure TD3VacuumSeparator.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3VacuumSeparator;
  LPortals: ID3GamePortals;
  LOrigin, LMins, LMaxs: TIdVec3;
begin
  LSelf := TD3VacuumSeparator(AInstance);
  if not Assigned(LSelf.Game) or not Supports(LSelf.Game, ID3GamePortals, LPortals) or not LPortals.HasPortals then
    Exit;
  LOrigin := LSelf.SpawnArgs.GetVector('origin');
  LMins.SetValues(LOrigin.X - SEPARATOR_EXPAND, LOrigin.Y - SEPARATOR_EXPAND, LOrigin.Z - SEPARATOR_EXPAND);
  LMaxs.SetValues(LOrigin.X + SEPARATOR_EXPAND, LOrigin.Y + SEPARATOR_EXPAND, LOrigin.Z + SEPARATOR_EXPAND);
  LSelf.FPortal := LPortals.FindPortal(LMins, LMaxs);
  if LSelf.FPortal = 0 then
  begin
    LSelf.Game.Warning(AnsiString(Format(SNoPortal, [string(LSelf.SpawnArgs.GetString('name'))])));
    Exit;
  end;
  LPortals.SetPortalState(LSelf.FPortal, D3_PS_BLOCK_AIR or D3_PS_BLOCK_LOCATION);
end;

class procedure TD3VacuumSeparator.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LSelf: TD3VacuumSeparator;
  LPortals: ID3GamePortals;
  LState: Integer;
begin
  LSelf := TD3VacuumSeparator(AInstance);
  LState := 0;
  if (LSelf.FPortal <> 0) and Supports(LSelf.Game, ID3GamePortals, LPortals) then
    LState := LPortals.GetPortalState(LSelf.FPortal);
  ASave.WriteInt(LSelf.FPortal);
  ASave.WriteInt(LState);
end;

class procedure TD3VacuumSeparator.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LSelf: TD3VacuumSeparator;
  LPortals: ID3GamePortals;
  LState: Integer;
begin
  LSelf := TD3VacuumSeparator(AInstance);
  LSelf.FPortal := ARestore.ReadInt;
  LState := ARestore.ReadInt;
  // the portal 0 is none
  if (LSelf.FPortal <> 0) and Supports(LSelf.Game, ID3GamePortals, LPortals) then
    LPortals.SetPortalState(LSelf.FPortal, LState);
end;

procedure TD3VacuumSeparator.EventActivate;
var
  LPortals: ID3GamePortals;
begin
  if (FPortal = 0) or not Assigned(Game) or not Supports(Game, ID3GamePortals, LPortals) then
    Exit;
  LPortals.SetPortalState(FPortal, D3_PS_BLOCK_NONE);
end;

end.
