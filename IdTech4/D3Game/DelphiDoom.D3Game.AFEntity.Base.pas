{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_Base without the articulated   }
{  figure                                                                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h, AFEntity.cpp                 }
{  (idAFEntity_Base: Think). The articulated figure (idAF, idPhysics_AF, the   }
{  combat model, the bouncing sounds, setConstraintPosition) is not ported.    }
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
unit DelphiDoom.D3Game.AFEntity.Base;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.AnimatedEntity;

type
  /// <summary>idAFEntity_Base: an animated entity that could become a ragdoll; here it never does</summary>
  TD3AFEntityBase = class(TD3AnimatedEntity)
  public
    /// <summary>idAFEntity_Base::Think: physics, animation, presentation if there is something to present</summary>
    procedure Think; override;
  end;

implementation

procedure TD3AFEntityBase.Think;
begin
  RunPhysics;
  UpdateAnimation;
  // Present checks TH_UPDATEVISUALS itself; the combat model that would be linked here is not ported
  Present;
end;

end.
