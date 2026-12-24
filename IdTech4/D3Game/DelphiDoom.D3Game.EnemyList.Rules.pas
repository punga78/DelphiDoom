{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the questions on the enemy list of an     }
{  actor                                                                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor::HasEnemies,          }
{  ClosestEnemyToPoint, Event_NextEnemy).                                      }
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
unit DelphiDoom.D3Game.EnemyList.Rules;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.EnemyList.Intf;

type
  /// <summary>The answer of idActor::Event_NextEnemy</summary>
  TD3NextEnemyStatus = (
    /// <summary>The answer is in the out parameter (nil for none)</summary>
    Found,
    /// <summary><c>'%s' cannot be an enemy</c>: the entity given is not an actor</summary>
    NotAnActor,
    /// <summary><c>'%s' is not in '%s' enemy list</c></summary>
    NotInList);

  /// <summary>
  ///   What an actor (an AI or the player) answers about the AIs that have chosen it as their enemy. The lists come
  ///   from the game (<c>ID3EnemyLists</c>, nil for none: no enemies) and the entities are seen through the world of
  ///   the senses (<c>fl.hidden</c>, the origin, the references).
  /// </summary>
  TD3EnemyListRules = class sealed
  public
    /// <summary>The enemies of the target in the order of the list; the ones that are gone are left out</summary>
    class function Enemies(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists;
      const ATarget: TObject): TArray<TObject>; static;
    /// <summary>idActor::HasEnemies: one enemy at least that is shown</summary>
    class function HasEnemies(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists;
      const ATarget: TObject): Boolean; static;
    /// <summary>idActor::ClosestEnemyToPoint: the shown enemy closest to the point, nil if none</summary>
    class function ClosestEnemyToPoint(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists;
      const ATarget: TObject; const APosition: TIdVec3): TObject; static;
    /// <summary>
    ///   idActor::Event_NextEnemy: from the start of the list (no entity, or the target itself) or from the entity
    ///   given (that entity included, as the original loops from it), the first enemy that is shown
    /// </summary>
    class function NextEnemy(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists; const ATarget,
      AEntity: TObject; out AEnemy: TObject): TD3NextEnemyStatus; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

class function TD3EnemyListRules.Enemies(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists;
  const ATarget: TObject): TArray<TObject>;
var
  LReference: Integer;
  LEnemy: TObject;
  LCount: Integer;
  LReferences: TArray<Integer>;
begin
  Result := nil;
  if not Assigned(ALists) or not Assigned(ATarget) then
    Exit;
  LReferences := ALists.GetEnemies(AWorld.TrackEntity(ATarget));
  SetLength(Result, Length(LReferences));
  LCount := 0;
  for LReference in LReferences do
  begin
    LEnemy := AWorld.ResolveEntity(LReference);
    if Assigned(LEnemy) then
    begin
      Result[LCount] := LEnemy;
      Inc(LCount);
    end;
  end;
  SetLength(Result, LCount);
end;

class function TD3EnemyListRules.HasEnemies(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists;
  const ATarget: TObject): Boolean;
var
  LEnemy: TObject;
begin
  for LEnemy in Enemies(AWorld, ALists, ATarget) do
    if not AWorld.Describe(LEnemy).Hidden then
      Exit(True);
  Result := False;
end;

class function TD3EnemyListRules.ClosestEnemyToPoint(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists;
  const ATarget: TObject; const APosition: TIdVec3): TObject;
var
  LEnemy: TObject;
  LBestDistanceSquared: Single;
  LDistanceSquared: Single;
  LDelta: TIdVec3;
  LDescribed: TD3SightActor;
begin
  LBestDistanceSquared := ID_INFINITY;
  Result := nil;
  for LEnemy in Enemies(AWorld, ALists, ATarget) do
  begin
    LDescribed := AWorld.Describe(LEnemy);
    if LDescribed.Hidden then
      Continue;
    LDelta := LDescribed.Origin - APosition;
    LDistanceSquared := LDelta.LengthSqr;
    if LDistanceSquared < LBestDistanceSquared then
    begin
      Result := LEnemy;
      LBestDistanceSquared := LDistanceSquared;
    end;
  end;
end;

class function TD3EnemyListRules.NextEnemy(const AWorld: ID3SightWorld; const ALists: ID3EnemyLists; const ATarget,
  AEntity: TObject; out AEnemy: TObject): TD3NextEnemyStatus;
var
  LEnemies: TArray<TObject>;
  LStart: Integer;
  LIndex: Integer;
begin
  AEnemy := nil;
  LEnemies := Enemies(AWorld, ALists, ATarget);
  LStart := 0;
  if Assigned(AEntity) and (AEntity <> ATarget) then
  begin
    if not AWorld.Describe(AEntity).IsActor then
      Exit(TD3NextEnemyStatus.NotAnActor);
    if not Assigned(ALists) or
      (ALists.ListHead(AWorld.TrackEntity(AEntity)) <> AWorld.TrackEntity(ATarget)) then
      Exit(TD3NextEnemyStatus.NotInList);
    LStart := Length(LEnemies);
    for LIndex := 0 to High(LEnemies) do
      if LEnemies[LIndex] = AEntity then
      begin
        LStart := LIndex;
        Break;
      end;
  end;
  for LIndex := LStart to High(LEnemies) do
    if not AWorld.Describe(LEnemies[LIndex]).Hidden then
    begin
      AEnemy := LEnemies[LIndex];
      Break;
    end;
  Result := TD3NextEnemyStatus.Found;
end;

end.
