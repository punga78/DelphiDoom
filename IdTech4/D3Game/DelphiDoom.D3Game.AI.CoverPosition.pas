{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the areas an AI can hide in               }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAASFindCover: the           }
{  constructor, the destructor and TestArea).                                  }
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
unit DelphiDoom.D3Game.AI.CoverPosition;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Game.AI.AttackPosition.Intf;

type
  /// <summary>
  ///   idAASFindCover: an area is a cover when the box around its centre (one unit up) is not in the PVS of the
  ///   position to hide from
  /// </summary>
  TD3AICoverPosition = class(TInterfacedObject, IAasAreaCallback)
  strict private
    FPvs: ID3AttackPositionPvs;
  public
    /// <summary>The PVS of the position to hide from is set up here</summary>
    /// <param name="AHideFromPosition">who hides must not be seen from there</param>
    /// <param name="APvs">the PVS of that position; must be given</param>
    constructor Create(const AHideFromPosition: TIdVec3; const APvs: ID3AttackPositionPvs);
    /// <summary>The PVS is given back</summary>
    destructor Destroy; override;
    /// <summary>idAASFindCover::TestArea</summary>
    function TestArea(const ANavigator: IAasNavigator; const AAreaNum: Integer): Boolean;
  end;

implementation

uses
  System.SysUtils;

const
  PVS_SIDE: Single = 16.0;
  PVS_HEIGHT: Single = 64.0;
  AREA_LIFT: Single = 1.0;

constructor TD3AICoverPosition.Create(const AHideFromPosition: TIdVec3; const APvs: ID3AttackPositionPvs);
begin
  inherited Create;
  if not Assigned(APvs) then
    raise EArgumentNilException.Create('APvs');
  FPvs := APvs;
  FPvs.Setup(AHideFromPosition - TIdVec3.Create(PVS_SIDE, PVS_SIDE, 0),
    AHideFromPosition + TIdVec3.Create(PVS_SIDE, PVS_SIDE, PVS_HEIGHT));
end;

destructor TD3AICoverPosition.Destroy;
begin
  if Assigned(FPvs) then
    FPvs.FreeTarget;
  FPvs := nil;
  inherited Destroy;
end;

function TD3AICoverPosition.TestArea(const ANavigator: IAasNavigator; const AAreaNum: Integer): Boolean;
var
  LAreaCenter: TIdVec3;
  LSide: TIdVec3;
begin
  LAreaCenter := ANavigator.AreaCenter(AAreaNum);
  LAreaCenter.Z := LAreaCenter.Z + AREA_LIFT;
  LSide := TIdVec3.Create(PVS_SIDE, PVS_SIDE, PVS_SIDE);
  Result := not FPvs.Contains(LAreaCenter - LSide, LAreaCenter + LSide);
end;

end.
