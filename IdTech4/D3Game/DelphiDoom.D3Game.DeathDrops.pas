{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the items an actor drops                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.cpp (idMoveableItem::DropItems and  }
{  DropItem). The skin that hides the dropped items (skin_drop<type>) and      }
{  g_dropItemRotation (empty by default) are not ported.                       }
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
unit DelphiDoom.D3Game.DeathDrops;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AnimatedEntity;

type
  /// <summary>
  ///   idMoveableItem::DropItems: the items of the keys <c>def_drop&lt;type&gt;Item...</c> of an animated entity
  ///   are spawned at their joint (<c>drop&lt;type&gt;Item...Joint</c>), turned by <c>...Rotation</c> and moved by
  ///   <c>...Offset</c> (in world space), and removed after five minutes.
  /// </summary>
  TD3DeathDrops = class sealed
  strict private
    class function EndsWithText(const AText, ASuffix: AnsiString): Boolean; static;
  public
    /// <summary>
    ///   idMoveableItem::DropItems( ent, type, list ): the number of items spawned, each added to <c>AList</c> if
    ///   given. A joint that the entity does not have is a warning and the item is placed at the origin of the entity.
    /// </summary>
    class function DropItems(const AGame: ID3EntityGame; const AEntity: TD3AnimatedEntity;
      const AType: AnsiString; const AList: TList<TD3Entity> = nil): Integer; static;
    /// <summary>
    ///   idMoveableItem::DropItem without a velocity, an activation and a removal delay: the item of that class is
    ///   spawned <c>dropped</c> and <c>nodrop</c> at that place and removed after five minutes; nil if it does not
    ///   spawn
    /// </summary>
    class function DropItem(const AGame: ID3EntityGame; const AClassName: AnsiString; const AOrigin: TIdVec3;
      const AAxis: TIdMat3): TD3Entity; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdDict;

const
  SDropPrefix = 'def_drop%sItem';
  SDefPrefixLength = 4;
  SJointSuffix = 'Joint';
  SRotationSuffix = 'Rotation';
  SOffsetSuffix = 'Offset';
  SInvalidJoint = '%s refers to invalid joint ''%s'' on entity ''%s''';
  // always remove a dropped item after 5 minutes in case it dropped to an unreachable location
  REMOVE_DELAY = 5 * 60 * 1000;

class function TD3DeathDrops.EndsWithText(const AText, ASuffix: AnsiString): Boolean;
begin
  Result := (Length(AText) >= Length(ASuffix)) and
    (TIdStrings.Icmp(Copy(AText, Length(AText) - Length(ASuffix) + 1, Length(ASuffix)), ASuffix) = 0);
end;

class function TD3DeathDrops.DropItems(const AGame: ID3EntityGame; const AEntity: TD3AnimatedEntity;
  const AType: AnsiString; const AList: TList<TD3Entity>): Integer;
var
  LPrefix, LKey, LJointName, LBaseKey: AnsiString;
  LIndex, LJoint: Integer;
  LPair: TIdKeyValue;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LAngles: TIdAngles;
  LItem: TD3Entity;
begin
  Result := 0;
  if not Assigned(AGame) or not Assigned(AEntity) then
    Exit;
  LPrefix := AnsiString(Format(SDropPrefix, [string(AType)]));
  // drop all items
  LIndex := AEntity.SpawnArgs.MatchPrefix(LPrefix);
  while LIndex >= 0 do
  begin
    if AEntity.SpawnArgs.TryGetKeyVal(LIndex, LPair) and not EndsWithText(LPair.Key, SJointSuffix) and
      not EndsWithText(LPair.Key, SRotationSuffix) then
    begin
      LBaseKey := Copy(LPair.Key, SDefPrefixLength + 1, MaxInt);
      LKey := LBaseKey + SJointSuffix;
      LJointName := AEntity.SpawnArgs.GetString(LKey);
      LJoint := AEntity.GetJointHandle(LJointName);
      LOrigin.Zero;
      LAxis := TIdMat3.Identity;
      if not AEntity.GetJointWorldTransform(LJoint, LOrigin, LAxis) then
      begin
        AGame.Warning(AnsiString(Format(SInvalidJoint, [string(LKey), string(LJointName), string(AEntity.GetName)])));
        LOrigin := AEntity.GetPhysics.GetOrigin;
        LAxis := AEntity.GetPhysics.GetAxis;
      end;
      // g_dropItemRotation is empty by default: the rotation of the key
      AEntity.SpawnArgs.GetAngles(LBaseKey + SRotationSuffix, '0 0 0', LAngles);
      LAxis := TIdRotationConversions.AnglesToMat(LAngles) * LAxis;
      // the offset is in world space, not turned by the joint
      LOrigin := LOrigin + AEntity.SpawnArgs.GetVector(LBaseKey + SOffsetSuffix, '0 0 0');
      LItem := DropItem(AGame, LPair.Value, LOrigin, LAxis);
      if Assigned(LItem) then
      begin
        Inc(Result);
        if Assigned(AList) then
          AList.Add(LItem);
      end;
    end;
    LIndex := AEntity.SpawnArgs.MatchPrefix(LPrefix, LIndex);
  end;
end;

class function TD3DeathDrops.DropItem(const AGame: ID3EntityGame; const AClassName: AnsiString;
  const AOrigin: TIdVec3; const AAxis: TIdMat3): TD3Entity;
var
  LArgs: TIdDict;
begin
  Result := nil;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    LArgs.SetValue('dropped', '1');
    // we sometimes drop idMoveables here, so set 'nodrop' to 1 so that it doesn't get put on the floor
    LArgs.SetValue('nodrop', '1');
    if not AGame.SpawnEntityDef(LArgs, Result) then
      Result := nil;
  finally
    LArgs.Free;
  end;
  if not Assigned(Result) then
    Exit;
  // set item position; a new item is at rest, its velocity is already zero
  Result.GetPhysics.SetOrigin(AOrigin);
  Result.GetPhysics.SetAxis(AAxis);
  Result.UpdateModelTransform;
  Result.PostEventMS(AGame.GetEvents.Remove, REMOVE_DELAY);
end;

end.
