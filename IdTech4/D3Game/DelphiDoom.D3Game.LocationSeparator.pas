{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idLocationSeparatorEntity                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idLocationSeparatorEntity).}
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
unit DelphiDoom.D3Game.LocationSeparator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idLocationSeparatorEntity (<c>info_locationseparator</c>): blocks the location through a portal of the
  ///   renderer. There are no portals here, so it is only an entity (and the original's warning about a separator that
  ///   touches no portal is not given).
  /// </summary>
  TD3LocationSeparator = class(TD3Entity)
  public
    /// <summary>
    ///   Declares <c>idLocationSeparatorEntity</c> (superclass <c>idEntity</c>); call it before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Types;

const
  SLocationSeparatorClass = 'idLocationSeparatorEntity';

class procedure TD3LocationSeparator.Declare(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SLocationSeparatorClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3LocationSeparator.Create(LGame, LGame);
    end, TD3Entity.SpawnClass);
end;

end.
