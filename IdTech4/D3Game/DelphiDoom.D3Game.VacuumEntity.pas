{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idVacuumEntity                            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idVacuumEntity).       }
{  Based on the Doom 3 GPL Source Code.                                        }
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
unit DelphiDoom.D3Game.VacuumEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idVacuumEntity (<c>info_vacuum</c>): the area it is in is the one outside the airtight ones
  ///   (<c>gameLocal.vacuumAreaNum</c>). A level should have only one: a second one only warns. With no render world
  ///   the area is -1 (no area), as the original would find in solid.
  /// </summary>
  TD3VacuumEntity = class(TD3Entity)
  public
    /// <summary>idVacuumEntity::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>Declares <c>idVacuumEntity</c> (superclass <c>idEntity</c>); call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Portals.Intf;

const
  SVacuumClass = 'idVacuumEntity';
  SMultiple = 'idVacuumEntity::Spawn: multiple idVacuumEntity in level';

class procedure TD3VacuumEntity.Declare(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SVacuumClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3VacuumEntity.Create(LGame, LGame);
    end, TD3VacuumEntity.SpawnClass);
end;

class procedure TD3VacuumEntity.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3VacuumEntity;
  LPortals: ID3GamePortals;
begin
  LSelf := TD3VacuumEntity(AInstance);
  if not Assigned(LSelf.Game) or not Supports(LSelf.Game, ID3GamePortals, LPortals) then
    Exit;
  if LPortals.GetVacuumAreaNum <> -1 then
  begin
    LSelf.Game.Warning(AnsiString(SMultiple));
    Exit;
  end;
  LPortals.SetVacuumAreaNum(LPortals.PointInArea(LSelf.SpawnArgs.GetVector('origin')));
end;

end.
