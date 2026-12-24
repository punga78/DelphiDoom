{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the damage groups of idActor              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor::SetupDamageGroups,   }
{  GetDamageForLocation, GetDamageGroup, damageGroups, damageScale and the     }
{  damage joint of the head in SetupHead).                                     }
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
unit DelphiDoom.D3Game.Actor.DamageGroups;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idActor::damageGroups and damageScale: the zone of every joint of the model (<c>damage_zone &lt;zone&gt;</c>,
  ///   a list of joints) and the scale of the damage that a hit on that joint takes (<c>damage_scale
  ///   &lt;zone&gt;</c>, 1 by default). A location outside the joints of the model has no zone and scale one.
  /// </summary>
  TD3ActorDamageGroups = class
  strict private
    FGroups: TArray<AnsiString>;
    FScales: TArray<Single>;
    class function StripPrefix(const AText, APrefix: AnsiString): AnsiString; static;
  public
    /// <summary>
    ///   idActor::SetupDamageGroups: <c>ANumJoints</c> joints, <c>AJointList</c> is animator.GetJointList (the
    ///   handles of a list of joint names). The zones are matched without case, their names are kept as written.
    /// </summary>
    procedure Setup(const ASpawnArgs: TIdDict; const ANumJoints: Integer;
      const AJointList: TFunc<AnsiString, TArray<Integer>>);
    /// <summary>
    ///   idActor::GetDamageForLocation: <c>ceil( damage * scale )</c> of the joint (the product is a float), the
    ///   damage itself for a location outside the joints
    /// </summary>
    function GetDamageForLocation(const ADamage, ALocation: Integer): Integer;
    /// <summary>idActor::GetDamageGroup: the zone of the joint; '' outside the joints or for a joint in none</summary>
    function GetDamageGroup(const ALocation: Integer): AnsiString;
    /// <summary>
    ///   The damage joint of the head (idActor::SetupHead): the first joint of the zone <c>head</c>, or
    ///   <c>AHeadJoint</c> if no joint is in it
    /// </summary>
    function HeadDamageJoint(const AHeadJoint: Integer): Integer;
    /// <summary>damageScale[ joint ]: 1 outside the joints</summary>
    function Scale(const AJoint: Integer): Single;
    /// <summary>damageScale.Num(): the joints of the model at the spawn</summary>
    function NumJoints: Integer;
    /// <summary>The part of idActor::Save: the zone and the scale of every joint</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The part of idActor::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.Math, DelphiDoom.Scanner.IdCNumbers;

const
  SSaveCount = 'idActor::Restore: %d damage zones or scales, the model has %d joints';
  SZonePrefix = 'damage_zone ';
  SScalePrefix = 'damage_scale ';
  SHeadGroup = 'head';

class function TD3ActorDamageGroups.StripPrefix(const AText, APrefix: AnsiString): AnsiString;
var
  LLength: Integer;
begin
  // idStr::Strip( string ): the string as often as it leads, then as often as it trails, with the case
  Result := AText;
  LLength := Length(APrefix);
  if LLength = 0 then
    Exit;
  while Copy(Result, 1, LLength) = APrefix do
    Delete(Result, 1, LLength);
  while (Length(Result) >= LLength) and (Copy(Result, Length(Result) - LLength + 1, LLength) = APrefix) do
    SetLength(Result, Length(Result) - LLength);
end;

procedure TD3ActorDamageGroups.Setup(const ASpawnArgs: TIdDict; const ANumJoints: Integer;
  const AJointList: TFunc<AnsiString, TArray<Integer>>);
var
  LIndex, LJoint: Integer;
  LPair: TIdKeyValue;
  LGroupName: AnsiString;
  LJointList: TArray<Integer>;
  LScale: Single;
begin
  // create damage zones
  SetLength(FGroups, ANumJoints);
  for LIndex := 0 to High(FGroups) do
    FGroups[LIndex] := '';
  LIndex := ASpawnArgs.MatchPrefix(SZonePrefix);
  while LIndex >= 0 do
  begin
    if ASpawnArgs.TryGetKeyVal(LIndex, LPair) then
    begin
      LGroupName := StripPrefix(LPair.Key, SZonePrefix);
      if Assigned(AJointList) then
        LJointList := AJointList(LPair.Value)
      else
        LJointList := nil;
      for LJoint in LJointList do
        if (LJoint >= 0) and (LJoint < ANumJoints) then
          FGroups[LJoint] := LGroupName;
    end;
    LIndex := ASpawnArgs.MatchPrefix(SZonePrefix, LIndex);
  end;

  // initilize the damage zones to normal damage
  SetLength(FScales, ANumJoints);
  for LIndex := 0 to High(FScales) do
    FScales[LIndex] := 1.0;

  // set the percentage on damage zones
  LIndex := ASpawnArgs.MatchPrefix(SScalePrefix);
  while LIndex >= 0 do
  begin
    if ASpawnArgs.TryGetKeyVal(LIndex, LPair) then
    begin
      // atof gives a double, the scale is a float
      LScale := TIdCNumbers.Atof(LPair.Value);
      LGroupName := StripPrefix(LPair.Key, SScalePrefix);
      for LJoint := 0 to High(FScales) do
        if FGroups[LJoint] = LGroupName then
          FScales[LJoint] := LScale;
    end;
    LIndex := ASpawnArgs.MatchPrefix(SScalePrefix, LIndex);
  end;
end;

function TD3ActorDamageGroups.GetDamageForLocation(const ADamage, ALocation: Integer): Integer;
var
  LProduct: Single;
begin
  if (ALocation < 0) or (ALocation >= Length(FScales)) then
    Exit(ADamage);
  // int * float is a float and ceil( float ) its overload: the product is rounded to a float before the ceil
  LProduct := ADamage * FScales[ALocation];
  Result := Ceil(LProduct);
end;

function TD3ActorDamageGroups.GetDamageGroup(const ALocation: Integer): AnsiString;
begin
  if (ALocation < 0) or (ALocation >= Length(FGroups)) then
    Exit('');
  Result := FGroups[ALocation];
end;

function TD3ActorDamageGroups.HeadDamageJoint(const AHeadJoint: Integer): Integer;
var
  LIndex: Integer;
begin
  // set the damage joint to be part of the head damage group
  Result := AHeadJoint;
  for LIndex := 0 to High(FGroups) do
    if FGroups[LIndex] = SHeadGroup then
      Exit(LIndex);
end;

function TD3ActorDamageGroups.Scale(const AJoint: Integer): Single;
begin
  if (AJoint < 0) or (AJoint >= Length(FScales)) then
    Exit(1.0);
  Result := FScales[AJoint];
end;

function TD3ActorDamageGroups.NumJoints: Integer;
begin
  Result := Length(FScales);
end;

procedure TD3ActorDamageGroups.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteInt(Length(FGroups));
  for LIndex := 0 to Length(FGroups) - 1 do
    ASave.WriteString(FGroups[LIndex]);
  ASave.WriteInt(Length(FScales));
  for LIndex := 0 to Length(FScales) - 1 do
    ASave.WriteFloat(FScales[LIndex]);
end;

procedure TD3ActorDamageGroups.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
  LCount: Integer;
begin
  // one zone and one scale for every joint of the model of the spawn: the same map gives the same numbers
  LCount := ARestore.ReadInt;
  if LCount <> Length(FGroups) then
    ARestore.Error(AnsiString(Format(SSaveCount, [LCount, Length(FGroups)])));
  for LIndex := 0 to Length(FGroups) - 1 do
    FGroups[LIndex] := ARestore.ReadString;
  LCount := ARestore.ReadInt;
  if LCount <> Length(FScales) then
    ARestore.Error(AnsiString(Format(SSaveCount, [LCount, Length(FScales)])));
  for LIndex := 0 to Length(FScales) - 1 do
    FScales[LIndex] := ARestore.ReadFloat;
end;

end.
