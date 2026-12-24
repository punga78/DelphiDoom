{******************************************************************************}
{                                                                              }
{  DelphiDoom: net library - the field tables of the deltas of Quake III       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): msg.c           }
{  (entityStateFields, playerStateFields). Copyright (C) 1999-2005 id          }
{  Software, Inc.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Q3.NetFieldTable;

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.Intf;

type
  /// <summary>
  ///   entityStateFields or playerStateFields: the order of the fields is the order of the wire (a field
  ///   that changes often comes first, so that the count of changed fields stays small) and must not be
  ///   changed. The offsets are those of the Delphi records, taken from a record, not typed
  /// </summary>
  TQ3NetFieldTable = class(TInterfacedObject, IQ3NetFieldTable)
  strict private
    FFields: TArray<TQ3NetField>;
    procedure Add(const AName: string; const ARecord; const AField; ABits: Integer);
    procedure FillEntityState;
    procedure FillPlayerState;
  public
    /// <summary>The table of entityState_t (51 fields)</summary>
    class function ForEntityState: IQ3NetFieldTable; static;
    /// <summary>The table of playerState_t (48 fields)</summary>
    class function ForPlayerState: IQ3NetFieldTable; static;
    /// <summary>The number of fields of the table (51 for an entity state, 48 for a player state).</summary>
    function Count: Integer;
    /// <summary>The field at AIndex, in wire order; read accessor of the Fields property.</summary>
    function GetField(AIndex: Integer): TQ3NetField;
  end;

implementation

{ TQ3NetFieldTable }

class function TQ3NetFieldTable.ForEntityState: IQ3NetFieldTable;
var
  LTable: TQ3NetFieldTable;
begin
  LTable := TQ3NetFieldTable.Create;
  LTable.FillEntityState;
  Result := LTable;
end;

class function TQ3NetFieldTable.ForPlayerState: IQ3NetFieldTable;
var
  LTable: TQ3NetFieldTable;
begin
  LTable := TQ3NetFieldTable.Create;
  LTable.FillPlayerState;
  Result := LTable;
end;

procedure TQ3NetFieldTable.Add(const AName: string; const ARecord; const AField; ABits: Integer);
var
  LField: TQ3NetField;
begin
  LField.Name := AName;
  LField.Offset := Integer(NativeInt(@AField) - NativeInt(@ARecord));
  LField.Bits := ABits;
  SetLength(FFields, Length(FFields) + 1);
  FFields[High(FFields)] := LField;
end;

procedure TQ3NetFieldTable.FillEntityState;
var
  LE: TQ3EntityState;
begin
  FillChar(LE, SizeOf(LE), 0);
  Add('pos.trTime', LE, LE.Pos.TrTime, 32);
  Add('pos.trBase[0]', LE, LE.Pos.TrBase[0], 0);
  Add('pos.trBase[1]', LE, LE.Pos.TrBase[1], 0);
  Add('pos.trDelta[0]', LE, LE.Pos.TrDelta[0], 0);
  Add('pos.trDelta[1]', LE, LE.Pos.TrDelta[1], 0);
  Add('pos.trBase[2]', LE, LE.Pos.TrBase[2], 0);
  Add('apos.trBase[1]', LE, LE.Apos.TrBase[1], 0);
  Add('pos.trDelta[2]', LE, LE.Pos.TrDelta[2], 0);
  Add('apos.trBase[0]', LE, LE.Apos.TrBase[0], 0);
  Add('event', LE, LE.Event, 10);
  Add('angles2[1]', LE, LE.Angles2[1], 0);
  Add('eType', LE, LE.EType, 8);
  Add('torsoAnim', LE, LE.TorsoAnim, 8);
  Add('eventParm', LE, LE.EventParm, 8);
  Add('legsAnim', LE, LE.LegsAnim, 8);
  Add('groundEntityNum', LE, LE.GroundEntityNum, Q3_GENTITYNUM_BITS);
  Add('pos.trType', LE, LE.Pos.TrType, 8);
  Add('eFlags', LE, LE.EFlags, 19);
  Add('otherEntityNum', LE, LE.OtherEntityNum, Q3_GENTITYNUM_BITS);
  Add('weapon', LE, LE.Weapon, 8);
  Add('clientNum', LE, LE.ClientNum, 8);
  Add('angles[1]', LE, LE.Angles[1], 0);
  Add('pos.trDuration', LE, LE.Pos.TrDuration, 32);
  Add('apos.trType', LE, LE.Apos.TrType, 8);
  Add('origin[0]', LE, LE.Origin[0], 0);
  Add('origin[1]', LE, LE.Origin[1], 0);
  Add('origin[2]', LE, LE.Origin[2], 0);
  Add('solid', LE, LE.Solid, 24);
  Add('powerups', LE, LE.Powerups, 16);
  Add('modelindex', LE, LE.ModelIndex, 8);
  Add('otherEntityNum2', LE, LE.OtherEntityNum2, Q3_GENTITYNUM_BITS);
  Add('loopSound', LE, LE.LoopSound, 8);
  Add('generic1', LE, LE.Generic1, 8);
  Add('origin2[2]', LE, LE.Origin2[2], 0);
  Add('origin2[0]', LE, LE.Origin2[0], 0);
  Add('origin2[1]', LE, LE.Origin2[1], 0);
  Add('modelindex2', LE, LE.ModelIndex2, 8);
  Add('angles[0]', LE, LE.Angles[0], 0);
  Add('time', LE, LE.Time, 32);
  Add('apos.trTime', LE, LE.Apos.TrTime, 32);
  Add('apos.trDuration', LE, LE.Apos.TrDuration, 32);
  Add('apos.trBase[2]', LE, LE.Apos.TrBase[2], 0);
  Add('apos.trDelta[0]', LE, LE.Apos.TrDelta[0], 0);
  Add('apos.trDelta[1]', LE, LE.Apos.TrDelta[1], 0);
  Add('apos.trDelta[2]', LE, LE.Apos.TrDelta[2], 0);
  Add('time2', LE, LE.Time2, 32);
  Add('angles[2]', LE, LE.Angles[2], 0);
  Add('angles2[0]', LE, LE.Angles2[0], 0);
  Add('angles2[2]', LE, LE.Angles2[2], 0);
  Add('constantLight', LE, LE.ConstantLight, 32);
  Add('frame', LE, LE.Frame, 16);
end;

procedure TQ3NetFieldTable.FillPlayerState;
var
  LP: TQ3PlayerState;
begin
  FillChar(LP, SizeOf(LP), 0);
  Add('commandTime', LP, LP.CommandTime, 32);
  Add('origin[0]', LP, LP.Origin[0], 0);
  Add('origin[1]', LP, LP.Origin[1], 0);
  Add('bobCycle', LP, LP.BobCycle, 8);
  Add('velocity[0]', LP, LP.Velocity[0], 0);
  Add('velocity[1]', LP, LP.Velocity[1], 0);
  Add('viewangles[1]', LP, LP.ViewAngles[1], 0);
  Add('viewangles[0]', LP, LP.ViewAngles[0], 0);
  Add('weaponTime', LP, LP.WeaponTime, -16);
  Add('origin[2]', LP, LP.Origin[2], 0);
  Add('velocity[2]', LP, LP.Velocity[2], 0);
  Add('legsTimer', LP, LP.LegsTimer, 8);
  Add('pm_time', LP, LP.PmTime, -16);
  Add('eventSequence', LP, LP.EventSequence, 16);
  Add('torsoAnim', LP, LP.TorsoAnim, 8);
  Add('movementDir', LP, LP.MovementDir, 4);
  Add('events[0]', LP, LP.Events[0], 8);
  Add('legsAnim', LP, LP.LegsAnim, 8);
  Add('events[1]', LP, LP.Events[1], 8);
  Add('pm_flags', LP, LP.PmFlags, 16);
  Add('groundEntityNum', LP, LP.GroundEntityNum, Q3_GENTITYNUM_BITS);
  Add('weaponstate', LP, LP.WeaponState, 4);
  Add('eFlags', LP, LP.EFlags, 16);
  Add('externalEvent', LP, LP.ExternalEvent, 10);
  Add('gravity', LP, LP.Gravity, 16);
  Add('speed', LP, LP.Speed, 16);
  Add('delta_angles[1]', LP, LP.DeltaAngles[1], 16);
  Add('externalEventParm', LP, LP.ExternalEventParm, 8);
  Add('viewheight', LP, LP.ViewHeight, -8);
  Add('damageEvent', LP, LP.DamageEvent, 8);
  Add('damageYaw', LP, LP.DamageYaw, 8);
  Add('damagePitch', LP, LP.DamagePitch, 8);
  Add('damageCount', LP, LP.DamageCount, 8);
  Add('generic1', LP, LP.Generic1, 8);
  Add('pm_type', LP, LP.PmType, 8);
  Add('delta_angles[0]', LP, LP.DeltaAngles[0], 16);
  Add('delta_angles[2]', LP, LP.DeltaAngles[2], 16);
  Add('torsoTimer', LP, LP.TorsoTimer, 12);
  Add('eventParms[0]', LP, LP.EventParms[0], 8);
  Add('eventParms[1]', LP, LP.EventParms[1], 8);
  Add('clientNum', LP, LP.ClientNum, 8);
  Add('weapon', LP, LP.Weapon, 5);
  Add('viewangles[2]', LP, LP.ViewAngles[2], 0);
  Add('grapplePoint[0]', LP, LP.GrapplePoint[0], 0);
  Add('grapplePoint[1]', LP, LP.GrapplePoint[1], 0);
  Add('grapplePoint[2]', LP, LP.GrapplePoint[2], 0);
  Add('jumppad_ent', LP, LP.JumppadEnt, 10);
  Add('loopSound', LP, LP.LoopSound, 16);
end;

function TQ3NetFieldTable.Count: Integer;
begin
  Result := Length(FFields);
end;

function TQ3NetFieldTable.GetField(AIndex: Integer): TQ3NetField;
begin
  Result := FFields[AIndex];
end;

end.
