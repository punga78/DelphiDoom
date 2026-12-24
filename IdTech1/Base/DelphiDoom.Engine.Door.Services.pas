{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the services that the vertical doors use               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Door.Services;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Thinkers.Door.Intf;

//==============================================================================
//
// P_ConfigureDoors
//
// Gives the doors the classes that run and make them (the composition root
// calls it); until it is called the doors give an I_Error. The classic ones are
// nil in Hexen, which has only the scripted doors
//
//==============================================================================
procedure P_ConfigureDoors(const AClassicRunner: IDoorRunner;
  const AClassicSpawner: IDoorSpawner; const AUdmfRunner: IDoorRunner;
  const AUdmfSpawner: IDoorSpawner);

//==============================================================================
//
// DoorRunner
//
// The runner of the classic doors (AUdmf false) or of the scripted ones
//
//==============================================================================
function DoorRunner(AUdmf: boolean): IDoorRunner;

//==============================================================================
//
// DoorSpawner
//
// The maker of the classic doors (AUdmf false) or of the scripted ones
//
//==============================================================================
function DoorSpawner(AUdmf: boolean): IDoorSpawner;

implementation

uses
  i_system;

type
  /// <summary>The helpers of this unit, as static methods (issue #266)</summary>
  TDoorServicesLocalRoutines = class sealed
  public
    class var
      door_classic_runner: IDoorRunner;
      door_classic_spawner: IDoorSpawner;
      door_udmf_runner: IDoorRunner;
      door_udmf_spawner: IDoorSpawner;
    class procedure DoorsNotConfigured; static;
  end;

//==============================================================================
//
// DoorsNotConfigured
//
//==============================================================================
class procedure TDoorServicesLocalRoutines.DoorsNotConfigured;
begin
  I_Error('P_ConfigureDoors(): the services of the doors were not given');
end;

//==============================================================================
//
// P_ConfigureDoors
//
//==============================================================================
procedure P_ConfigureDoors(const AClassicRunner: IDoorRunner;
  const AClassicSpawner: IDoorSpawner; const AUdmfRunner: IDoorRunner;
  const AUdmfSpawner: IDoorSpawner);
begin
  TDoorServicesLocalRoutines.door_classic_runner := AClassicRunner;
  TDoorServicesLocalRoutines.door_classic_spawner := AClassicSpawner;
  TDoorServicesLocalRoutines.door_udmf_runner := AUdmfRunner;
  TDoorServicesLocalRoutines.door_udmf_spawner := AUdmfSpawner;
end;

//==============================================================================
//
// DoorRunner
//
//==============================================================================
function DoorRunner(AUdmf: boolean): IDoorRunner;
begin
  if AUdmf then
    result := TDoorServicesLocalRoutines.door_udmf_runner
  else
    result := TDoorServicesLocalRoutines.door_classic_runner;
  if not Assigned(result) then
    TDoorServicesLocalRoutines.DoorsNotConfigured;
end;

//==============================================================================
//
// DoorSpawner
//
//==============================================================================
function DoorSpawner(AUdmf: boolean): IDoorSpawner;
begin
  if AUdmf then
    result := TDoorServicesLocalRoutines.door_udmf_spawner
  else
    result := TDoorServicesLocalRoutines.door_classic_spawner;
  if not Assigned(result) then
    TDoorServicesLocalRoutines.DoorsNotConfigured;
end;

end.
