{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - what the entities of the map say            }
{                                                                              }
{  Follows idGameEdit::ParseSpawnArgsToRenderEntity of game\Game_local.cpp     }
{  (id Software). Based on the Doom 3 GPL Source Code (id Software).           }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt).                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.MapEntities;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Math, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.MapFile.Map,
  DelphiDoom.MapFile.Entity, DelphiDoom.Doom3.View.Placement, DelphiDoom.Doom3.View.Types;

const
  /// <summary><c>pm_normalviewheight</c>: the eyes over the origin of the player</summary>
  D3_VIEW_EYE_HEIGHT = 68;

type
  /// <summary>Where the entities put the models of the .proc file, and where the player starts</summary>
  TD3ViewMapEntities = class
  strict private
    FByModel: TObjectDictionary<string, TList<TD3ViewPlacement>>;
    FByName: TDictionary<string, TD3ViewPlacement>;
    FStart: TD3ViewPose;
    FHasStart: Boolean;
    procedure Add(const AEntity: TMapEntity);
    procedure FindStart(const AMap: TMapFile; const AClassName: string);
  public
    /// <summary>Reads the map, which may be nil (no entities); it is not kept</summary>
    constructor Create(const AMap: TMapFile);
    destructor Destroy; override;
    /// <summary>
    ///   One placement for each entity whose <c>model</c> is the name, else the one of the entity of that name,
    ///   else the identity: the areas of the world stay where they are
    /// </summary>
    function PlacementsFor(const AModelName: string): TArray<TD3ViewPlacement>;
    /// <summary>Where the keys origin, rotation and angle put an entity</summary>
    function PlacementOf(const AEntity: TMapEntity): TD3ViewPlacement;
    /// <summary>The pose of the eyes at <c>info_player_start</c>; False when the map has none</summary>
    function TryGetStart(out APose: TD3ViewPose): Boolean;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3;

constructor TD3ViewMapEntities.Create(const AMap: TMapFile);
var
  LIndex: Integer;
begin
  inherited Create;
  FByModel := TObjectDictionary<string, TList<TD3ViewPlacement>>.Create([doOwnsValues]);
  FByName := TDictionary<string, TD3ViewPlacement>.Create;
  if not Assigned(AMap) then
    Exit;
  // the first entity is the world
  for LIndex := 1 to AMap.GetNumEntities - 1 do
    Add(AMap.GetEntity(LIndex));
  FindStart(AMap, 'info_player_start');
  FindStart(AMap, 'info_player_deathmatch');
end;

destructor TD3ViewMapEntities.Destroy;
begin
  FByName.Free;
  FByModel.Free;
  inherited Destroy;
end;

function TD3ViewMapEntities.PlacementOf(const AEntity: TMapEntity): TD3ViewPlacement;
var
  LOrigin: TIdVec3;
  LParts: TArray<string>;
  LValues: array[0..8] of Single;
  LIndex: Integer;
  LYaw: Single;
begin
  Result := TD3ViewPlacement.Identity;
  LOrigin := AEntity.Epairs.GetVector('origin');
  Result.Origin := TGeoVec3.Make(LOrigin.X, LOrigin.Y, LOrigin.Z);
  LParts := string(AEntity.Epairs.GetString('rotation')).Split([' '], TStringSplitOptions.ExcludeEmpty);
  if Length(LParts) = 9 then
  begin
    for LIndex := 0 to 8 do
      LValues[LIndex] := StrToFloatDef(LParts[LIndex], 0, TFormatSettings.Invariant);
    Result.AxisX := TGeoVec3.Make(LValues[0], LValues[1], LValues[2]);
    Result.AxisY := TGeoVec3.Make(LValues[3], LValues[4], LValues[5]);
    Result.AxisZ := TGeoVec3.Make(LValues[6], LValues[7], LValues[8]);
  end
  else
  begin
    LYaw := DegToRad(AEntity.Epairs.GetFloat('angle'));
    if LYaw <> 0 then
    begin
      Result.AxisX := TGeoVec3.Make(Cos(LYaw), Sin(LYaw), 0);
      Result.AxisY := TGeoVec3.Make(-Sin(LYaw), Cos(LYaw), 0);
    end;
  end;
end;

procedure TD3ViewMapEntities.Add(const AEntity: TMapEntity);
var
  LModel: string;
  LName: string;
  LPlacement: TD3ViewPlacement;
  LList: TList<TD3ViewPlacement>;
begin
  LPlacement := PlacementOf(AEntity);
  LModel := string(AEntity.Epairs.GetString('model')).ToLower;
  LName := string(AEntity.Epairs.GetString('name')).ToLower;
  if LName <> '' then
    FByName.AddOrSetValue(LName, LPlacement);
  if LModel = '' then
    Exit;
  if not FByModel.TryGetValue(LModel, LList) then
  begin
    LList := TList<TD3ViewPlacement>.Create;
    FByModel.Add(LModel, LList);
  end;
  LList.Add(LPlacement);
end;

procedure TD3ViewMapEntities.FindStart(const AMap: TMapFile; const AClassName: string);
var
  LIndex: Integer;
  LEntity: TMapEntity;
  LOrigin: TIdVec3;
begin
  LIndex := 1;
  while not FHasStart and (LIndex < AMap.GetNumEntities) do
  begin
    LEntity := AMap.GetEntity(LIndex);
    if SameText(string(LEntity.Epairs.GetString('classname')), AClassName) then
    begin
      LOrigin := LEntity.Epairs.GetVector('origin');
      FStart.Position := TGeoVec3.Make(LOrigin.X, LOrigin.Y, LOrigin.Z + D3_VIEW_EYE_HEIGHT);
      FStart.Yaw := LEntity.Epairs.GetFloat('angle');
      FStart.Pitch := 0;
      FHasStart := True;
    end;
    Inc(LIndex);
  end;
end;

function TD3ViewMapEntities.PlacementsFor(const AModelName: string): TArray<TD3ViewPlacement>;
var
  LList: TList<TD3ViewPlacement>;
  LPlacement: TD3ViewPlacement;
begin
  if FByModel.TryGetValue(AModelName.ToLower, LList) then
    Result := LList.ToArray
  else if FByName.TryGetValue(AModelName.ToLower, LPlacement) then
    Result := [LPlacement]
  else
    Result := [TD3ViewPlacement.Identity];
end;

function TD3ViewMapEntities.TryGetStart(out APose: TD3ViewPose): Boolean;
begin
  APose := FStart;
  Result := FHasStart;
end;

end.
