{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the areas far from who an AI flees        }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAASFindAreaOutOfRange).     }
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
unit DelphiDoom.D3Game.AI.OutOfRangeArea;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Game.AI.Sight.Intf;

type
  /// <summary>
  ///   idAASFindAreaOutOfRange: an area is out of range when its centre is far enough in the plane from the position
  ///   to go away from, and that position still sees it (one unit up)
  /// </summary>
  TD3AIOutOfRangeArea = class(TInterfacedObject, IAasAreaCallback)
  strict private
    FWorld: ID3SightWorld;
    FTargetPosition: TIdVec3;
    FRangeSquared: Single;
  public
    /// <summary>The areas out of the range of that position</summary>
    /// <param name="AWorld">the traces of the game; must be given</param>
    /// <param name="ATargetPosition">who is fled is there</param>
    /// <param name="ARange">how far to go; 0: only the sight counts</param>
    constructor Create(const AWorld: ID3SightWorld; const ATargetPosition: TIdVec3; const ARange: Single);
    /// <summary>idAASFindAreaOutOfRange::TestArea</summary>
    function TestArea(const ANavigator: IAasNavigator; const AAreaNum: Integer): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Types;

const
  AREA_LIFT: Single = 1.0;

constructor TD3AIOutOfRangeArea.Create(const AWorld: ID3SightWorld; const ATargetPosition: TIdVec3;
  const ARange: Single);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FWorld := AWorld;
  FTargetPosition := ATargetPosition;
  FRangeSquared := ARange * ARange;
end;

function TD3AIOutOfRangeArea.TestArea(const ANavigator: IAasNavigator; const AAreaNum: Integer): Boolean;
var
  LAreaCenter: TIdVec3;
  LDistanceSquared: Single;
begin
  LAreaCenter := ANavigator.AreaCenter(AAreaNum);
  LDistanceSquared := (FTargetPosition.ToVec2 - LAreaCenter.ToVec2).LengthSqr;
  if (FRangeSquared > 0) and (LDistanceSquared < FRangeSquared) then
    Exit(False);
  LAreaCenter.Z := LAreaCenter.Z + AREA_LIFT;
  Result := FWorld.TracePoint(FTargetPosition, LAreaCenter, CONTENTS_OPAQUE, nil).Fraction >= 1.0;
end;

end.
