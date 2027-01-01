{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget (the base of the targets)        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget).         }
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
unit DelphiDoom.D3Game.Target;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   idTarget: an entity that is only there to be activated by another one. It has nothing of its own; the
  ///   subclasses say what <c>activate</c> does to their targets.
  /// </summary>
  TD3Target = class(TD3Entity)
  public
    /// <summary>
    ///   True for idTarget itself (a <c>target_null</c> of <c>sys.spawn</c>, the point an actor looks at): what the
    ///   script does after the spawn (bind, origin) is in the save of the entity. The subclasses are not proven
    /// </summary>
    function RespawnsForRestore: Boolean; override;
  end;

implementation

function TD3Target.RespawnsForRestore: Boolean;
begin
  Result := ClassType = TD3Target;
end;

end.
