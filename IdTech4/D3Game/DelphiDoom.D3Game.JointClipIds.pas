{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the clip model ids of the joints          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.h (the macros                 }
{  CLIPMODEL_ID_TO_JOINT_HANDLE and JOINT_HANDLE_TO_CLIPMODEL_ID).             }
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
unit DelphiDoom.D3Game.JointClipIds;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The id of a clip model that stands for a joint (a hit on the render model of an entity, a body of a figure):
  ///   joint n is the id -1 - n, and an id of zero or above is no joint
  /// </summary>
  TD3JointClipIds = class sealed
  public
    /// <summary>CLIPMODEL_ID_TO_JOINT_HANDLE: INVALID_JOINT for an id of zero or above</summary>
    class function ToJoint(const AClipModelId: Integer): Integer; static;
    /// <summary>JOINT_HANDLE_TO_CLIPMODEL_ID</summary>
    class function ToClipModelId(const AJoint: Integer): Integer; static;
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

class function TD3JointClipIds.ToJoint(const AClipModelId: Integer): Integer;
begin
  if AClipModelId >= 0 then
    Result := D3_INVALID_JOINT
  else
    Result := -1 - AClipModelId;
end;

class function TD3JointClipIds.ToClipModelId(const AJoint: Integer): Integer;
begin
  Result := -1 - AJoint;
end;

end.
