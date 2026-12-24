{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the doors as the old code       }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldDoors;

// The statements of the procedures are the ones of IdTech1\Doom\p_doors.pas, IdTech1\Heretic\p_doors.pas,
// IdTech1\Strife\p_doors.pas and udmf_doors.pas before the library, with the thinker replaced by a
// TDoorState (the same fields: _type is Kind), the calls to the game (T_MovePlane, S_StartSound,
// the surrounding sectors) replaced by calls to a fake host that writes them down, and the
// removal of the thinker and the switching of the lights of the line written in the outcome.
// The tests run the old and the new code side by side on the same script of results.
// The fields that the old code did not set stay at 0, and a kind that the old code did not set
// (a line that no case of the game names) is the normal door.
{$Q-}
{$R-}

interface

uses
  DelphiDoom.Thinkers.Door.Types, DelphiDoom.Tests.Thinkers.DoorFakes;

type
  /// <summary>What the old code did besides changing the door and calling the host</summary>
  TOldDoorOutcome = record
    Removed: Boolean;
    LightsOff: Boolean;
    LightsOn: Boolean;
  end;

procedure OldDoomTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
procedure OldHereticTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
procedure OldStrifeTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
procedure OldUdmfTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);

procedure OldDoomDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ACeilingHeight: Integer;
  const AHost: TFakeDoorHost);
procedure OldHereticDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ASpeed, ACeilingHeight: Integer;
  const AHost: TFakeDoorHost);
procedure OldStrifeDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ACeilingHeight: Integer;
  const AHost: TFakeDoorHost);
procedure OldUdmfDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ASpeed, ATopWait,
  ACeilingHeight: Integer; const AHost: TFakeDoorHost);

function OldDoomManual(var ADoor: TDoorState; ASpecial: Integer; const AHost: TFakeDoorHost): Boolean;
function OldHereticManual(var ADoor: TDoorState; ASpecial: Integer; const AHost: TFakeDoorHost): Boolean;
function OldStrifeManual(var ADoor: TDoorState; ASpecial: Integer; const AHost: TFakeDoorHost): Boolean;
function OldUdmfManual(var ADoor: TDoorState; ASpecial, ASpeed, ATopWait: Integer;
  const AHost: TFakeDoorHost): Boolean;

/// <summary>A line is used on a sector with a working door: false when the old code made a new door</summary>
function OldDoomRetrigger(ASpecial, ADirection: Integer; AThingIsPlayer: Boolean;
  out AAction: TDoorRetrigger): Boolean;
function OldHereticRetrigger(ASpecial, ADirection: Integer; AThingIsPlayer: Boolean;
  out AAction: TDoorRetrigger): Boolean;
function OldStrifeRetrigger(ASpecial, ADirection: Integer; AThingIsPlayer: Boolean;
  out AAction: TDoorRetrigger): Boolean;

procedure OldCloseIn30(var ADoor: TDoorState);
procedure OldRaiseIn5Mins(var ADoor: TDoorState; const AHost: TFakeDoorHost);

implementation

const
  FRACUNIT = 65536;
  TICRATE = 35;
  VDOORSPEED = FRACUNIT * 2;
  VDOORWAIT = 150;

//==============================================================================
// IdTech1\Doom\p_doors.pas: T_VerticalDoor
//==============================================================================
procedure OldDoomTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
var
  LRes: TDoorPlaneResult;
begin
  case ADoor.direction of
    0:
      begin
        // WAITING
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeRaise,
            TDoorKind.GenBlazeRaise:
              begin
                ADoor.direction := -1; // time to go back down
                AHost.OldSound('BlazeClose');
              end;
            TDoorKind.Normal,
            TDoorKind.GenRaise:
              begin
                ADoor.direction := -1; // time to go back down
                AHost.OldSound('Close');
              end;
            TDoorKind.Close30ThenOpen,
            TDoorKind.GenCdO:
              begin
                ADoor.direction := 1;
                AHost.OldSound('Open');
              end;
            TDoorKind.GenBlazeCdO:
              begin
                ADoor.direction := 1;
                AHost.OldSound('BlazeOpen');
              end;
          end;
        end;
      end;
    2:
      begin
        //  INITIAL WAIT
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.RaiseIn5Mins:
              begin
                ADoor.direction := 1;
                ADoor.Kind := TDoorKind.Normal;
                AHost.OldSound('Open');
              end;
          end;
        end;
      end;

   -1:
      begin
        // DOWN
        LRes := AHost.OldMove(ADoor.speed, AFloorHeight, false, 1, ADoor.direction);
        if LRes = TDoorPlaneResult.PastDest then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeRaise,
            TDoorKind.BlazeClose,
            TDoorKind.GenBlazeRaise,
            TDoorKind.GenBlazeClose:
              begin
                AOutcome.Removed := true;
                if AHost.Compatibility then
                  AHost.OldSound('BlazeClose');
              end;
            TDoorKind.Normal,
            TDoorKind.Close,
            TDoorKind.GenRaise,
            TDoorKind.GenClose:
              begin
                AOutcome.Removed := true;
              end;
            TDoorKind.Close30ThenOpen:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := TICRATE * 30;
              end;
            TDoorKind.GenCdO,
            TDoorKind.GenBlazeCdO:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := ADoor.topwait; // jff 5/8/98 insert delay
              end;
          end;

          // the line of the door is taken as one that switches the lights of its tag
          if not AHost.Compatibility then
            AOutcome.LightsOff := true;
        end
        else if LRes = TDoorPlaneResult.Crushed then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeClose,
            TDoorKind.Close,    // DO NOT GO BACK UP!
            TDoorKind.GenBlazeClose,
            TDoorKind.GenClose:
              begin
              end;
          else
            begin
              ADoor.direction := 1;
              AHost.OldSound('Open');
            end;
          end;
        end;
      end;
    1:
      begin
        // UP
        LRes := AHost.OldMove(ADoor.speed, ADoor.topheight, false, 1, ADoor.direction);
        if LRes = TDoorPlaneResult.PastDest then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeRaise,
            TDoorKind.Normal,
            TDoorKind.GenRaise,
            TDoorKind.GenBlazeRaise:
              begin
                ADoor.direction := 0; // wait at top
                ADoor.topcountdown := ADoor.topwait;
              end;
            TDoorKind.Close30ThenOpen,
            TDoorKind.BlazeOpen,
            TDoorKind.Open,
            TDoorKind.GenBlazeOpen,
            TDoorKind.GenOpen,
            TDoorKind.GenCdO,
            TDoorKind.GenBlazeCdO:
              begin
                AOutcome.Removed := true;
              end;
          end;

          if not AHost.Compatibility then
            AOutcome.LightsOn := true;
        end;
      end;
  end;
end;

//==============================================================================
// IdTech1\Heretic\p_doors.pas: T_VerticalDoor
//==============================================================================
procedure OldHereticTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
var
  LRes: TDoorPlaneResult;
begin
  case ADoor.direction of
    0:
      begin
        // WAITING
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.Normal:
              begin
                ADoor.direction := -1; // time to go back down
                AHost.OldSound('Open');
              end;
            TDoorKind.Close30ThenOpen:
              begin
                ADoor.direction := 1;
                AHost.OldSound('Open');
              end;
          end;
        end;
      end;
    2:
      begin
        //  INITIAL WAIT
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.RaiseIn5Mins:
              begin
                ADoor.direction := 1;
                ADoor.Kind := TDoorKind.Normal;
                AHost.OldSound('Open');
              end;
          end;
        end;
      end;

   -1:
      begin
        // DOWN
        LRes := AHost.OldMove(ADoor.speed, AFloorHeight, false, 1, ADoor.direction);
        if LRes = TDoorPlaneResult.PastDest then
        begin
          case ADoor.Kind of
            TDoorKind.Normal,
            TDoorKind.Close:
              begin
                AOutcome.Removed := true;
                AHost.OldSound('Close');
              end;
            TDoorKind.Close30ThenOpen:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := TICRATE * 30;
              end;
          end;
        end
        else if LRes = TDoorPlaneResult.Crushed then
        begin
          case ADoor.Kind of
            TDoorKind.Close:    // DO NOT GO BACK UP!
              begin
              end;
          else
            begin
              ADoor.direction := 1;
              AHost.OldSound('Open');
            end;
          end;
        end;
      end;
    1:
      begin
        // UP
        LRes := AHost.OldMove(ADoor.speed, ADoor.topheight, false, 1, ADoor.direction);
        if LRes = TDoorPlaneResult.PastDest then
        begin
          case ADoor.Kind of
            TDoorKind.Normal:
              begin
                ADoor.direction := 0; // wait at top
                ADoor.topcountdown := ADoor.topwait;
              end;
            TDoorKind.Close30ThenOpen,
            TDoorKind.Open:
              begin
                AOutcome.Removed := true;
                AHost.OldStop;
              end;
          end;
        end;
      end;
  end;
end;

//==============================================================================
// IdTech1\Strife\p_doors.pas: T_VerticalDoor
//==============================================================================
procedure OldStrifeTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
var
  LRes1, LRes2: TDoorPlaneResult;
begin
  case ADoor.direction of
    0:
      begin
        // WAITING
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeRaise,
            TDoorKind.GenBlazeRaise:
              begin
                ADoor.direction := -1; // time to go back down
                AHost.OldSound('BlazeClose');
              end;
            TDoorKind.Normal,
            TDoorKind.GenRaise:
              begin
                ADoor.direction := -1; // time to go back down
                // villsa [STRIFE] closesound added
                AHost.OldSound('Close');
              end;

            // villsa [STRIFE]
            TDoorKind.ShopClose:
              begin
                ADoor.direction := 1;
                ADoor.speed := 2 * FRACUNIT;
                AHost.OldSound('Open');
              end;

            TDoorKind.Close30ThenOpen,
            TDoorKind.GenCdO:
              begin
                ADoor.direction := 1;
                // villsa [STRIFE] opensound added
                AHost.OldSound('Open');
              end;
            TDoorKind.GenBlazeCdO:
              begin
                ADoor.direction := 1;
                AHost.OldSound('BlazeOpen');
              end;
          end;
        end;
      end;
    2:
      begin
        //  INITIAL WAIT
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.RaiseIn5Mins:
              begin
                ADoor.direction := 1;
                ADoor.Kind := TDoorKind.Normal;
                AHost.OldSound('Open');
              end;
          end;
        end;
      end;

    // villsa [STRIFE]
   -2:
      begin
        // SPLIT
        LRes1 := AHost.OldMove(ADoor.speed, ADoor.topheight, false, 1, 1);
        LRes2 := AHost.OldMove(ADoor.speed, ADoor.topwait, false, 0, -1);

        if (LRes1 = TDoorPlaneResult.PastDest) and (LRes2 = TDoorPlaneResult.PastDest) then
        begin
          AOutcome.Removed := true;
        end;
      end;

   -1:
      begin
        // DOWN
        LRes1 := AHost.OldMove(ADoor.speed, AFloorHeight, false, 1, ADoor.direction);
        if LRes1 = TDoorPlaneResult.PastDest then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeRaise,
            TDoorKind.BlazeClose,
            TDoorKind.GenBlazeRaise,
            TDoorKind.GenBlazeClose,
            TDoorKind.Normal,
            TDoorKind.Close,
            TDoorKind.GenRaise,
            TDoorKind.GenClose:
              begin
                AOutcome.Removed := true;
              end;

            TDoorKind.Close30ThenOpen:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := TICRATE * 30;
              end;

            TDoorKind.GenCdO,
            TDoorKind.GenBlazeCdO:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := ADoor.topwait; // jff 5/8/98 insert delay
              end;

            // villsa [STRIFE]
            TDoorKind.ShopClose:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := TICRATE * 120;
              end;
          end;

          if not AHost.Compatibility then
            AOutcome.LightsOff := true;
        end
        else if LRes1 = TDoorPlaneResult.Crushed then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeClose,
            TDoorKind.Close,      // DO NOT GO BACK UP!
            TDoorKind.ShopClose,  // villsa [STRIFE]
            TDoorKind.GenBlazeClose,
            TDoorKind.GenClose:
              begin
              end;
          else
            begin
              ADoor.direction := 1;
              // villsa [STRIFE] opensound added
              AHost.OldSound('Open');
            end;
          end;
        end;
      end;
    1:
      begin
        // UP
        LRes1 := AHost.OldMove(ADoor.speed, ADoor.topheight, false, 1, ADoor.direction);
        if LRes1 = TDoorPlaneResult.PastDest then
        begin
          case ADoor.Kind of
            TDoorKind.BlazeRaise,
            TDoorKind.Normal,
            TDoorKind.GenRaise,
            TDoorKind.GenBlazeRaise:
              begin
                ADoor.direction := 0; // wait at top
                ADoor.topcountdown := ADoor.topwait;
              end;
            TDoorKind.Close30ThenOpen,
            TDoorKind.BlazeOpen,
            TDoorKind.Open,
            TDoorKind.ShopClose,  // villsa [STRIFE]
            TDoorKind.GenBlazeOpen,
            TDoorKind.GenOpen,
            TDoorKind.GenCdO,
            TDoorKind.GenBlazeCdO:
              begin
                AOutcome.Removed := true;
              end;
          end;

          if not AHost.Compatibility then
            AOutcome.LightsOn := true;
        end;
      end;
  end;
end;

//==============================================================================
// udmf_doors.pas: TH_VerticalDoor (the start of a sequence and of a sound are both 'Open'/'Close')
//==============================================================================
procedure OldUdmfTick(var ADoor: TDoorState; AFloorHeight: Integer; const AHost: TFakeDoorHost;
  var AOutcome: TOldDoorOutcome);
var
  LRes: TDoorPlaneResult;
begin
  case ADoor.direction of
    0:
      begin
        // WAITING
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.UdmfNormal:
              begin
                ADoor.direction := -1; // time to go back down
                AHost.OldSound('Close');
              end;
            TDoorKind.UdmfClose30ThenOpen,
            TDoorKind.UdmfCloseWaitThenOpen:
              begin
                ADoor.direction := 1;
              end;
          end;
        end;
      end;
    2:
      begin
        //  INITIAL WAIT
        dec(ADoor.topcountdown);
        if ADoor.topcountdown = 0 then
        begin
          case ADoor.Kind of
            TDoorKind.UdmfRaiseIn5Mins:
              begin
                ADoor.direction := 1;
                ADoor.Kind := TDoorKind.UdmfNormal;
              end;
          end;
        end;
      end;

   -1:
      begin
        // DOWN
        LRes := AHost.OldMove(ADoor.speed, AFloorHeight, false, 1, ADoor.direction);
        if LRes = TDoorPlaneResult.PastDest then
        begin
          AHost.OldStop;
          case ADoor.Kind of
            TDoorKind.UdmfNormal,
            TDoorKind.UdmfClose:
              begin
                AOutcome.Removed := true;
              end;
            TDoorKind.UdmfClose30ThenOpen:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := TICRATE * 30;
              end;
            TDoorKind.UdmfCloseWaitThenOpen:
              begin
                ADoor.direction := 0;
                ADoor.topcountdown := ADoor.topwait;
              end;
          end;
        end
        else if LRes = TDoorPlaneResult.Crushed then
        begin
          case ADoor.Kind of
            TDoorKind.UdmfClose:    // DO NOT GO BACK UP!
              begin
              end;
          else
            begin
              ADoor.direction := 1;
            end;
          end;
        end;
      end;
    1:
      begin
        // UP
        LRes := AHost.OldMove(ADoor.speed, ADoor.topheight, false, 1, ADoor.direction);
        if LRes = TDoorPlaneResult.PastDest then
        begin
          AHost.OldStop;
          case ADoor.Kind of
            TDoorKind.UdmfNormal:
              begin
                ADoor.direction := 0; // wait at top
                ADoor.topcountdown := ADoor.topwait;
              end;
            TDoorKind.UdmfClose30ThenOpen,
            TDoorKind.UdmfCloseWaitThenOpen,
            TDoorKind.UdmfOpen:
              begin
                AOutcome.Removed := true;
              end;
          end;
        end;
      end;
  end;
end;

//==============================================================================
// IdTech1\Doom\p_doors.pas: EV_DoDoor (the part for one sector)
//==============================================================================
procedure OldDoomDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ACeilingHeight: Integer;
  const AHost: TFakeDoorHost);
begin
  ADoor.Kind := AKind;
  ADoor.topwait := VDOORWAIT;
  ADoor.speed := VDOORSPEED;

  case AKind of
    TDoorKind.BlazeClose:
      begin
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.direction := -1;
        ADoor.speed := VDOORSPEED * 4;
        AHost.OldSound('BlazeClose');
      end;

    TDoorKind.Close:
      begin
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.direction := -1;
        AHost.OldSound('Close');
      end;

    TDoorKind.Close30ThenOpen:
      begin
        ADoor.topheight := ACeilingHeight;
        ADoor.direction := -1;
        AHost.OldSound('Close');
      end;

    TDoorKind.BlazeRaise,
    TDoorKind.BlazeOpen:
      begin
        ADoor.direction := 1;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.speed := VDOORSPEED * 4;
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('BlazeOpen');
      end;

    TDoorKind.Normal,
    TDoorKind.Open:
      begin
        ADoor.direction := 1;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('Open');
      end;
  end;
end;

//==============================================================================
// IdTech1\Heretic\p_doors.pas: EV_DoDoor
//==============================================================================
procedure OldHereticDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ASpeed, ACeilingHeight: Integer;
  const AHost: TFakeDoorHost);
begin
  ADoor.Kind := AKind;
  ADoor.topwait := VDOORWAIT;
  ADoor.speed := ASpeed;

  case AKind of
    TDoorKind.Close:
      begin
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.direction := -1;
        AHost.OldSound('Open');
      end;

    TDoorKind.Close30ThenOpen:
      begin
        ADoor.topheight := ACeilingHeight;
        ADoor.direction := -1;
        AHost.OldSound('Open');
      end;

    TDoorKind.Normal,
    TDoorKind.Open:
      begin
        ADoor.direction := 1;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('Open');
      end;
  end;
end;

//==============================================================================
// IdTech1\Strife\p_doors.pas: EV_DoDoor (the part for one sector)
//==============================================================================
procedure OldStrifeDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ACeilingHeight: Integer;
  const AHost: TFakeDoorHost);
begin
  ADoor.Kind := AKind;
  ADoor.topwait := VDOORWAIT;
  ADoor.speed := VDOORSPEED;

  case AKind of
    // villsa [STRIFE] new door type
    TDoorKind.SplitOpen:
      begin
        ADoor.direction := -2;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.speed := FRACUNIT;
        // yes, it using topwait to get the floor height
        ADoor.topwait := AHost.LowestFloorSurrounding(nil);
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('Open');
      end;

    // villsa [STRIFE] new door type
    TDoorKind.SplitRaiseNearest:
      begin
        ADoor.direction := -2;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.speed := FRACUNIT;
        // yes, it using topwait to get the floor height
        ADoor.topwait := AHost.HighestFloorSurrounding(nil);
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('Open');
      end;

    TDoorKind.BlazeClose,
    TDoorKind.ShopClose:     // villsa [STRIFE]
      begin
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.direction := -1;
        ADoor.speed := VDOORSPEED * 4;
        AHost.OldSound('BlazeClose');
      end;

    TDoorKind.Close:
      begin
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.direction := -1;
        // villsa [STRIFE] set door sounds
        AHost.OldSound('Open');
      end;

    TDoorKind.Close30ThenOpen:
      begin
        ADoor.topheight := ACeilingHeight;
        ADoor.direction := -1;
        // villsa [STRIFE] set door sounds
        AHost.OldSound('Close');
      end;

    TDoorKind.BlazeRaise,
    TDoorKind.BlazeOpen:
      begin
        ADoor.direction := 1;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.speed := VDOORSPEED * 4;
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('BlazeOpen');
      end;

    TDoorKind.Normal,
    TDoorKind.Open:
      begin
        ADoor.direction := 1;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        if ADoor.topheight <> ACeilingHeight then
          AHost.OldSound('Open');
      end;
  end;
end;

//==============================================================================
// udmf_doors.pas: EVH_DoDoor (the part for one sector)
//==============================================================================
procedure OldUdmfDoDoor(var ADoor: TDoorState; AKind: TDoorKind; ASpeed, ATopWait,
  ACeilingHeight: Integer; const AHost: TFakeDoorHost);
begin
  case AKind of
    TDoorKind.UdmfClose:
      begin
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
        ADoor.direction := -1;
      end;

    TDoorKind.UdmfClose30ThenOpen,
    TDoorKind.UdmfCloseWaitThenOpen:
      begin
        ADoor.topheight := ACeilingHeight;
        ADoor.direction := -1;
      end;

    TDoorKind.UdmfNormal,
    TDoorKind.UdmfOpen:
      begin
        ADoor.direction := 1;
        ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
        ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
      end;
  end;

  ADoor.Kind := AKind;
  ADoor.speed := ASpeed;
  ADoor.topwait := ATopWait;
  if AKind = TDoorKind.UdmfCloseWaitThenOpen then
    ADoor.topwait := (ADoor.topwait * TICRATE) div 8; // OctTics
  AHost.OldSound('Open');
end;

//==============================================================================
// IdTech1\Doom\p_doors.pas: EV_VerticalDoor, from "for proper sound" to the end
//==============================================================================
function OldDoomManual(var ADoor: TDoorState; ASpecial: Integer; const AHost: TFakeDoorHost): Boolean;
begin
  Result := False;

  // for proper sound
  case ASpecial of
   117, // BLAZING DOOR RAISE
   118: // BLAZING DOOR OPEN
      AHost.OldSound('BlazeOpen');
     1, // NORMAL DOOR SOUND
    31:
      AHost.OldSound('Open');
  else // LOCKED DOOR SOUND
    AHost.OldSound('Open');
  end;

  ADoor.direction := 1;
  ADoor.speed := VDOORSPEED;
  ADoor.topwait := VDOORWAIT;

  // a special that no case names gave the old code a door of no kind: here it is the normal one
  ADoor.Kind := TDoorKind.Normal;
  case ASpecial of
     1,
    26,
    27,
    28:
      ADoor.Kind := TDoorKind.Normal;
    31,
    32,
    33,
    34:
      begin
        ADoor.Kind := TDoorKind.Open;
        Result := True; // line.special := 0
      end;
   117: // blazing door raise
      begin
        ADoor.Kind := TDoorKind.BlazeRaise;
        ADoor.speed := VDOORSPEED * 4;
      end;
   118: // blazing door open
      begin
        ADoor.Kind := TDoorKind.BlazeOpen;
        Result := True; // line.special := 0
        ADoor.speed := VDOORSPEED * 4;
      end;
  end;

  // find the top and bottom of the movement range
  ADoor.topheight := AHost.LowestCeilingSurrounding(nil) - 4 * FRACUNIT;
end;

//==============================================================================
// IdTech1\Heretic\p_doors.pas: EV_VerticalDoor, from the sound to the end
//==============================================================================
function OldHereticManual(var ADoor: TDoorState; ASpecial: Integer; const AHost: TFakeDoorHost): Boolean;
begin
  Result := False;
  AHost.OldSound('Open');

  ADoor.direction := 1;
  ADoor.speed := VDOORSPEED;
  ADoor.topwait := VDOORWAIT;

  ADoor.Kind := TDoorKind.Normal;
  case ASpecial of
     1,
    26,
    27,
    28:
      ADoor.Kind := TDoorKind.Normal;
    31,
    32,
    33,
    34:
      begin
        ADoor.Kind := TDoorKind.Open;
        Result := True; // line.special := 0
      end;
  end;

  // find the top and bottom of the movement range
  ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
  ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
end;

//==============================================================================
// IdTech1\Strife\p_doors.pas: EV_VerticalDoor, from the new door thinker to the end
//==============================================================================
function OldStrifeManual(var ADoor: TDoorState; ASpecial: Integer; const AHost: TFakeDoorHost): Boolean;
begin
  Result := False;
  ADoor.direction := 1;
  ADoor.speed := VDOORSPEED;
  ADoor.topwait := VDOORWAIT;

  // for proper sound - [STRIFE] - verified complete
  case ASpecial of
    117,  // BLAZING DOOR RAISE
    118:  // BLAZING DOOR OPEN
        AHost.OldSound('BlazeOpen');
  else    // NORMAL DOOR SOUND
    AHost.OldSound('Open');
  end;

  // haleyjd: [STRIFE] - verified all.
  case ASpecial of
     1,
    26,
    27,
    28:
      ADoor.Kind := TDoorKind.Normal;

    31,
    32,
    33,
    34,
   156,   // villsa [STRIFE]
   157,   // villsa [STRIFE]
   158:   // villsa [STRIFE]
      begin
        ADoor.Kind := TDoorKind.Open;
        Result := True; // line.special := 0
      end;

   117: // blazing door raise
      begin
        ADoor.Kind := TDoorKind.BlazeRaise;
        ADoor.speed := VDOORSPEED * 4;
      end;

   118: // blazing door open
      begin
        ADoor.Kind := TDoorKind.BlazeOpen;
        Result := True; // line.special := 0
        ADoor.speed := VDOORSPEED * 4;
      end;
  else
    // haleyjd: [STRIFE] pretty important to have this here!
    ADoor.Kind := TDoorKind.Normal;

  end;

  // find the top and bottom of the movement range
  ADoor.topheight := AHost.LowestCeilingSurrounding(nil) - 4 * FRACUNIT;
end;

//==============================================================================
// udmf_doors.pas: EVH_VerticalDoor, from the new door thinker to the end
//==============================================================================
function OldUdmfManual(var ADoor: TDoorState; ASpecial, ASpeed, ATopWait: Integer;
  const AHost: TFakeDoorHost): Boolean;
begin
  Result := False;
  ADoor.direction := 1;
  case ASpecial of
    11:
      begin
        ADoor.Kind := TDoorKind.UdmfOpen;
        Result := True; // line.special := 0
      end;
    12,
    13:
      begin
        ADoor.Kind := TDoorKind.UdmfNormal;
      end;
  else
    ADoor.Kind := TDoorKind.UdmfNormal;
  end;

  ADoor.speed := ASpeed;
  ADoor.topwait := ATopWait;

  //
  // find the top and bottom of the movement range
  //
  ADoor.topheight := AHost.LowestCeilingSurrounding(nil);
  ADoor.topheight := ADoor.topheight - 4 * FRACUNIT;
  AHost.OldSound('Open');
end;

//==============================================================================
// the lines used again on a sector with a working door
//==============================================================================
function OldDoomRetrigger(ASpecial, ADirection: Integer; AThingIsPlayer: Boolean;
  out AAction: TDoorRetrigger): Boolean;
begin
  Result := False;
  AAction := TDoorRetrigger.Ignore;
  case ASpecial of
     1, // ONLY FOR "RAISE" DOORS, NOT "OPEN"s
    26,
    27,
    28,
   117:
      begin
        Result := True;
        if ADirection = -1 then
          AAction := TDoorRetrigger.GoUp // go back up
        else
        begin
          if not AThingIsPlayer then
            Exit; // JDC: bad guys never close doors

          AAction := TDoorRetrigger.GoDown;
        end;
      end;
  end;
end;

function OldHereticRetrigger(ASpecial, ADirection: Integer; AThingIsPlayer: Boolean;
  out AAction: TDoorRetrigger): Boolean;
begin
  Result := False;
  AAction := TDoorRetrigger.Ignore;
  case ASpecial of
     1, // ONLY FOR "RAISE" DOORS, NOT "OPEN"s
    26,
    27,
    28:
      begin
        Result := True;
        if ADirection = -1 then
          AAction := TDoorRetrigger.GoUp // go back up
        else
        begin
          if not AThingIsPlayer then
            Exit; // JDC: bad guys never close doors

          AAction := TDoorRetrigger.GoDown; // start going down immediately
        end;
      end;
  end;
end;

function OldStrifeRetrigger(ASpecial, ADirection: Integer; AThingIsPlayer: Boolean;
  out AAction: TDoorRetrigger): Boolean;
begin
  Result := False;
  AAction := TDoorRetrigger.Ignore;
  case ASpecial of
     1, // ONLY FOR "RAISE" DOORS, NOT "OPEN"s
    26,
    27,
    28,
   117,
   159,       // villsa
   160,       // haleyjd
   161,       // villsa
   166,       // villsa
   169,       // villsa
   170,       // villsa
   190,       // villsa
   213,       // villsa
   221,       // kaiser // JVAL: added from svstrife 1.4
   232:       // villsa
      begin
        Result := True;
        if ADirection = -1 then
          AAction := TDoorRetrigger.GoUp // go back up
        else
        begin
          if not AThingIsPlayer then
            Exit; // JDC: bad guys never close doors

          AAction := TDoorRetrigger.GoDown; // start going down immediately
        end;
      end;
  end;
end;

//==============================================================================
// the doors that a sector makes by itself
//==============================================================================
procedure OldCloseIn30(var ADoor: TDoorState);
begin
  ADoor.direction := 0;
  ADoor.Kind := TDoorKind.Normal;
  ADoor.speed := VDOORSPEED;
  ADoor.topcountdown := 30 * TICRATE;
end;

procedure OldRaiseIn5Mins(var ADoor: TDoorState; const AHost: TFakeDoorHost);
begin
  ADoor.direction := 2;
  ADoor.Kind := TDoorKind.RaiseIn5Mins;
  ADoor.speed := VDOORSPEED;
  ADoor.topheight := AHost.LowestCeilingSurrounding(nil) - 4 * FRACUNIT;
  ADoor.topwait := VDOORWAIT;
  ADoor.topcountdown := 5 * 60 * TICRATE;
end;

end.
