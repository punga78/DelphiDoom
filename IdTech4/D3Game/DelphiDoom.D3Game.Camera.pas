{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idCamera, the base of the cameras         }
{                                                                              }
{  Port of Doom 3 (id Software): idCamera (game\Camera.h, Camera.cpp)          }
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
unit DelphiDoom.D3Game.Camera;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Camera.Types;

type
  /// <summary>idCamera: an entity that gives an alternative view of the level</summary>
  TD3Camera = class(TD3Entity)
  public
    /// <summary>
    ///   The view of the camera at the time of the game. It may have effects (an animation that is over stops
    ///   itself): the player calls it once a frame while the camera is the one of the game.
    /// </summary>
    procedure GetViewParms(var AView: TD3ViewParms); virtual; abstract;
    /// <summary>idCamera::Stop: nothing in the base</summary>
    procedure Stop; virtual;
  end;

implementation

procedure TD3Camera.Stop;
begin
end;

end.
