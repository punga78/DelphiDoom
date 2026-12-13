{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - converting a render model (contract)      }
{                                                                              }
{  Port of Doom 3 (id Software): idCollisionModelManagerLocal::LoadRenderModel }
{  (cm\CollisionModel_load.cpp).                                               }
{                                                                              }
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
unit DelphiDoom.D3Game.RenderModelCollision.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Collision.Model;

type
  /// <summary>Makes the collision model of a model file that has no <c>.cm</c></summary>
  ID3RenderModelCollision = interface
    ['{7A0D3C58-91B4-4F62-AD17-6E2C8B54F903}']
    /// <summary>
    ///   idCollisionModelManagerLocal::LoadRenderModel: the collision model of the ASE, LWO or MA file of that name,
    ///   nil for another extension or a file that cannot be loaded. The caller owns it
    /// </summary>
    function Build(const AName: AnsiString): TCollisionModel;
  end;

implementation

end.
