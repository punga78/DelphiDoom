{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idLocationEntity                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idLocationEntity).     }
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
unit DelphiDoom.D3Game.LocationEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idLocationEntity: the name of a part of a map (<c>info_location</c>): the key <c>location</c>, or the name of
  ///   the entity if the map gives none. The spread over the areas of the renderer (<c>SpreadLocations</c>) is not
  ///   ported.
  /// </summary>
  TD3LocationEntity = class(TD3Entity)
  strict private
    procedure SpawnLocation;
  public
    /// <summary>idLocationEntity::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idLocationEntity</c> (superclass <c>idEntity</c>); call it before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal); static;
    /// <summary>idLocationEntity::GetLocation</summary>
    function GetLocation: AnsiString;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Types;

const
  SLocationEntityClass = 'idLocationEntity';
  SLocationKey = 'location';

class procedure TD3LocationEntity.Declare(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SLocationEntityClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3LocationEntity.Create(LGame, LGame);
    end, TD3LocationEntity.SpawnClass);
end;

class procedure TD3LocationEntity.SpawnClass(const AInstance: TD3Class);
begin
  TD3LocationEntity(AInstance).SpawnLocation;
end;

function TD3LocationEntity.GetLocation: AnsiString;
begin
  Result := SpawnArgs.GetString(SLocationKey);
end;

procedure TD3LocationEntity.SpawnLocation;
var
  LLocation: AnsiString;
begin
  if not SpawnArgs.GetString(SLocationKey, '', LLocation) then
    SpawnArgs.SetValue(SLocationKey, GetName);
end;

end.
