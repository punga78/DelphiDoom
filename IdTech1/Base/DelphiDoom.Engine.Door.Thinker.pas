{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the vertical door thinker (vldoor_t) and the library   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Door.Thinker;

{$I Doom32.inc}

interface

uses
  p_spec_h,
  DelphiDoom.Thinkers.Door.Types;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TDoorThinkerRoutines = class sealed
  strict private
    /// <summary>Reads the state of the door machine from the thinker</summary>
    class procedure DoorLoadState(ADoor: Pvldoor_t; out AState: TDoorState); static;
    /// <summary>Writes the state of the door machine in the thinker</summary>
    class procedure DoorStoreState(const AState: TDoorState; ADoor: Pvldoor_t); static;
    /// <summary>The input of the door machine at the spawn</summary>
    class function DoorSpawnInput(ADoor: Pvldoor_t; ASpeed, ATopWait: integer): TDoorSpawnInput; static;
{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}
    /// <summary>Turns off the lights linked to the door</summary>
    class procedure DoorLinkedLightsOff(ADoor: Pvldoor_t); static;
    /// <summary>Turns on the lights linked to the door</summary>
    class procedure DoorLinkedLightsOn(ADoor: Pvldoor_t); static;
{$IFEND}
    /// <summary>One tic of a door with the given engine</summary>
    class function DoorTick(ADoor: Pvldoor_t; AUdmf: boolean): boolean; static;
  public
    // One tic of a classic door (T_VerticalDoor). The thinker stays the vldoor_t
    // of the zone memory that the savegames know: the state is read from it, the
    // library runs it and the state is written back. Gives true when the door is
    // finished: the caller clears the sector and removes the thinker
    /// <summary>One tic of a classic door; true when the thinker has to be removed</summary>
    class function DoorTickClassic(ADoor: Pvldoor_t): boolean; static;
    // One tic of a scripted door (TH_VerticalDoor); the same result as above
    /// <summary>One tic of a UDMF door; true when the thinker has to be removed</summary>
    class function DoorTickUdmf(ADoor: Pvldoor_t): boolean; static;
    // The values of a new door made for a sector found by tag: the thinker already
    // exists and has its sector. Plays the sound of the kind
    /// <summary>Sets a door opened by a tagged line</summary>
    class procedure DoorInitTagged(ADoor: Pvldoor_t; AKind: vldoor_e; ASpeed, ATopWait: integer;
      AUdmf: boolean); static;
    // The values of a new door opened by hand from a line; plays the sound. Gives
    // true if the caller has to clear the special of the line
    /// <summary>Sets a door opened by hand</summary>
    class function DoorInitManual(ADoor: Pvldoor_t; ASpecial, ASpeed, ATopWait: integer;
      AUdmf: boolean): boolean; static;
    // A line is used on a sector whose door is working: false if the special does
    // not touch it, otherwise AAction says what to do (the caller changes the door)
    /// <summary>What a second use does to a moving door</summary>
    class function DoorRetrigger(ASpecial, ADirection: integer; AThingIsPlayer, AUdmf: boolean;
      out AAction: TDoorRetrigger): boolean; static;
    // The values of the door of a sector that closes after 30 seconds
    /// <summary>Sets a door that closes after thirty seconds</summary>
    class procedure DoorInitCloseIn30(ADoor: Pvldoor_t); static;
    // The values of the door of a sector that opens after 5 minutes
    /// <summary>Sets a door that opens after five minutes</summary>
    class procedure DoorInitRaiseIn5Mins(ADoor: Pvldoor_t); static;
  end;

implementation

uses
  r_defs,
{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}
  p_lights,
  p_genlin,
{$IFEND}
  DelphiDoom.Thinkers.Door.Intf,
  DelphiDoom.Engine.Door.Kinds,
  DelphiDoom.Engine.Door.Services;

//==============================================================================
//
// DoorLoadState
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorLoadState(ADoor: Pvldoor_t; out AState: TDoorState);
begin
  AState := Default(TDoorState);
  AState.Kind := TEngineDoorKinds.DoorKindToNeutral(ADoor._type);
  AState.Direction := ADoor.direction;
  AState.TopHeight := ADoor.topheight;
  AState.Speed := ADoor.speed;
  AState.TopWait := ADoor.topwait;
  AState.TopCountdown := ADoor.topcountdown;
{$IFDEF STRIFE}
  AState.OpenSound := ADoor.opensound;
  AState.CloseSound := ADoor.closesound;
{$ENDIF}
end;

//==============================================================================
//
// DoorStoreState
//
// Writes the values of the state in the record (not the kind: the callers know
// when it changed)
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorStoreState(const AState: TDoorState; ADoor: Pvldoor_t);
begin
  ADoor.direction := AState.Direction;
  ADoor.topheight := AState.TopHeight;
  ADoor.speed := AState.Speed;
  ADoor.topwait := AState.TopWait;
  ADoor.topcountdown := AState.TopCountdown;
{$IFDEF STRIFE}
  ADoor.opensound := AState.OpenSound;
  ADoor.closesound := AState.CloseSound;
{$ENDIF}
end;

//==============================================================================
//
// DoorSpawnInput
//
// What a new door is given: speed and wait, and in Strife the sounds that the
// caller already found from the textures of the sector
//
//==============================================================================
class function TDoorThinkerRoutines.DoorSpawnInput(ADoor: Pvldoor_t; ASpeed, ATopWait: integer): TDoorSpawnInput;
begin
  result := Default(TDoorSpawnInput);
  result.Speed := ASpeed;
  result.TopWait := ATopWait;
{$IFDEF STRIFE}
  result.OpenSound := ADoor.opensound;
  result.CloseSound := ADoor.closesound;
{$ENDIF}
end;

{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}

//==============================================================================
//
// DoorLinkedLightsOff
//
// The lights of the tag of the line that made the door (not for the doors that
// the sector made by itself: their line is nil)
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorLinkedLightsOff(ADoor: Pvldoor_t);
begin
  if Assigned(ADoor.line) then
    if ADoor.line.tag <> 0 then
    begin
      if (ADoor.line.special > CGENLOCKEDBASE) and
         (ADoor.line.special and 6 = 6) then //jff 3/9/98 all manual doors
        TLightRoutines.EV_TurnTagLightsOff(ADoor.line)
      else
        case ADoor.line.special of
          1,
          26,
          27,
          28,
          31,
          32,
          33,
          34,
          117,
          118:
            TLightRoutines.EV_TurnTagLightsOff(ADoor.line);
        end;
    end;
end;

//==============================================================================
//
// DoorLinkedLightsOn
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorLinkedLightsOn(ADoor: Pvldoor_t);
begin
  if Assigned(ADoor.line) then
    if ADoor.line.tag <> 0 then
    begin
      if (ADoor.line.special > CGENLOCKEDBASE) and
         (ADoor.line.special and 6 = 6) then //jff 3/9/98 all manual doors
        TLightRoutines.EV_LightTurnOn(ADoor.line, 0)
      else
        case ADoor.line.special of
          1,
          26,
          27,
          28,
          31,
          32,
          33,
          34,
          117,
          118:
            TLightRoutines.EV_LightTurnOn(ADoor.line, 0);
        end;
    end;
end;

{$IFEND}

//==============================================================================
//
// DoorTick
//
//==============================================================================
class function TDoorThinkerRoutines.DoorTick(ADoor: Pvldoor_t; AUdmf: boolean): boolean;
var
  LState: TDoorState;
  LOutcome: TDoorTickOutcome;
begin
  DoorLoadState(ADoor, LState);
  LOutcome := DoorRunner(AUdmf).Tick(LState, ADoor.sector, ADoor.sector.floorheight);
  DoorStoreState(LState, ADoor);
  if LOutcome.KindChanged then
    ADoor._type := TEngineDoorKinds.DoorKindFromNeutral(LState.Kind);
{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}
  if LOutcome.TurnLightsOff then
    DoorLinkedLightsOff(ADoor);
  if LOutcome.TurnLightsOn then
    DoorLinkedLightsOn(ADoor);
{$IFEND}
  result := LOutcome.Removed;
end;

//==============================================================================
//
// DoorTickClassic
//
//==============================================================================
class function TDoorThinkerRoutines.DoorTickClassic(ADoor: Pvldoor_t): boolean;
begin
  result := TDoorThinkerRoutines.DoorTick(ADoor, false);
end;

//==============================================================================
//
// DoorTickUdmf
//
//==============================================================================
class function TDoorThinkerRoutines.DoorTickUdmf(ADoor: Pvldoor_t): boolean;
begin
  result := TDoorThinkerRoutines.DoorTick(ADoor, true);
end;

//==============================================================================
//
// DoorInitTagged
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorInitTagged(ADoor: Pvldoor_t; AKind: vldoor_e; ASpeed, ATopWait: integer;
  AUdmf: boolean);
var
  LState: TDoorState;
begin
  LState := DoorSpawner(AUdmf).SpawnTagged(ADoor.sector, ADoor.sector.ceilingheight,
    TEngineDoorKinds.DoorKindToNeutral(AKind), TDoorThinkerRoutines.DoorSpawnInput(ADoor, ASpeed, ATopWait));
  TDoorThinkerRoutines.DoorStoreState(LState, ADoor);
  ADoor._type := AKind;
end;

//==============================================================================
//
// DoorInitManual
//
//==============================================================================
class function TDoorThinkerRoutines.DoorInitManual(ADoor: Pvldoor_t; ASpecial, ASpeed, ATopWait: integer;
  AUdmf: boolean): boolean;
var
  LState: TDoorState;
  LConsume: boolean;
begin
  LState := DoorSpawner(AUdmf).SpawnManual(ADoor.sector, ASpecial,
    TDoorThinkerRoutines.DoorSpawnInput(ADoor, ASpeed, ATopWait), LConsume);
  TDoorThinkerRoutines.DoorStoreState(LState, ADoor);
  ADoor._type := TEngineDoorKinds.DoorKindFromNeutral(LState.Kind);
  result := LConsume;
end;

//==============================================================================
//
// DoorRetrigger
//
//==============================================================================
class function TDoorThinkerRoutines.DoorRetrigger(ASpecial, ADirection: integer; AThingIsPlayer, AUdmf: boolean;
  out AAction: TDoorRetrigger): boolean;
begin
  result := DoorSpawner(AUdmf).Retrigger(ASpecial, ADirection, AThingIsPlayer, AAction);
end;

//==============================================================================
//
// DoorInitCloseIn30
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorInitCloseIn30(ADoor: Pvldoor_t);
var
  LState: TDoorState;
begin
  LState := DoorSpawner(false).CloseInThirtySeconds;
  TDoorThinkerRoutines.DoorStoreState(LState, ADoor);
  ADoor._type := TEngineDoorKinds.DoorKindFromNeutral(LState.Kind);
end;

//==============================================================================
//
// DoorInitRaiseIn5Mins
//
//==============================================================================
class procedure TDoorThinkerRoutines.DoorInitRaiseIn5Mins(ADoor: Pvldoor_t);
var
  LState: TDoorState;
begin
  LState := DoorSpawner(false).RaiseInFiveMinutes(ADoor.sector);
  TDoorThinkerRoutines.DoorStoreState(LState, ADoor);
  ADoor._type := TEngineDoorKinds.DoorKindFromNeutral(LState.Kind);
end;

end.
