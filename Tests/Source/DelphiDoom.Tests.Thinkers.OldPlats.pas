{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the platforms as the old code   }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldPlats;

// The statements of the procedures are the ones of p_plats.pas (Doom, Heretic, Strife) and
// udmf_plats.pas before the library, with the engine replaced by the fake world (the sector
// moves, the sounds and the removal are written down) and P_Random by an IGameRandom: the tests
// run the old and the new code side by side on the same series of random numbers. The kinds and
// the status use the names of the library, which is all that is not the old code
{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Intf, DelphiDoom.Thinkers.Platform.Types, DelphiDoom.Tests.Thinkers.PlatFakes;

type
  TOldPlat = record
    Sector: TFakePlatSector;
    Speed: Integer;
    Low: Integer;
    High: Integer;
    Wait: Integer;
    Count: Integer;
    Status: TPlatStatus;
    OldStatus: TPlatStatus;
    Crush: Boolean;
    Tag: Integer;
    Kind: TPlatKind;
    UdmfKind: TUdmfPlatKind;
  end;

/// <summary>T_PlatRaise of Doom</summary>
procedure OldDoomPlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
/// <summary>T_PlatRaise of Heretic</summary>
procedure OldHereticPlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
/// <summary>T_PlatRaise of Strife</summary>
procedure OldStrifePlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
/// <summary>The type switch of EV_DoPlat of Doom (after the thinker was made)</summary>
procedure OldDoomSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; APicture, AAmount: Integer);
/// <summary>The type switch of EV_DoPlat of Heretic</summary>
procedure OldHereticSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; APicture, AAmount: Integer);
/// <summary>The type switch of EV_DoPlat of Strife</summary>
procedure OldStrifeSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; APicture, AAmount: Integer);
/// <summary>P_ActivateInStasis of Doom for one platform</summary>
procedure OldDoomWakeUp(var APlt: TOldPlat);
/// <summary>P_ActivateInStasis of Heretic and Strife for one platform</summary>
procedure OldPlainWakeUp(var APlt: TOldPlat);
/// <summary>TH_PlatRaise</summary>
procedure OldUdmfPlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
/// <summary>The type switch of EVH_DoPlat (after the thinker was made); args are the four arguments of the special</summary>
procedure OldUdmfSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; const AArgs: array of Integer);

implementation

uses
  System.SysUtils;

const
  FRACUNIT = 65536;
  PLATSPEED = FRACUNIT;
  PLATWAIT = 3;
  TICRATE = 35;

procedure Sound(AWorld: TFakePlatWorld; AKind: TPlatSound; ASec: TFakePlatSector);
begin
  AWorld.PlaySound(ASec, AKind);
end;

//==============================================================================
// Doom
//==============================================================================
procedure OldDoomPlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
var
  LRes: TPlatMoveResult;
begin
  case APlat.Status of
    TPlatStatus.Up:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.High, APlat.Crush, 1);

        if (APlat.Kind = TPlatKind.RaiseAndChange) or (APlat.Kind = TPlatKind.RaiseToNearestAndChange) then
        begin
          if AWorld.LevelTime and 7 = 0 then
            Sound(AWorld, TPlatSound.Move, APlat.Sector);
        end;

        if (LRes = TPlatMoveResult.Crushed) and not APlat.Crush then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end
        else
        begin
          if LRes = TPlatMoveResult.PastDestination then
          begin
            if APlat.Kind = TPlatKind.ToggleUpDown then
            begin
              APlat.OldStatus := APlat.Status;
              APlat.Status := TPlatStatus.InStasis;
            end
            else
            begin
              APlat.Count := APlat.Wait;
              APlat.Status := TPlatStatus.Waiting;
              Sound(AWorld, TPlatSound.Stop, APlat.Sector);
            end;

            case APlat.Kind of
              TPlatKind.BlazeDownWaitUpStay,
              TPlatKind.DownWaitUpStay,
              TPlatKind.RaiseAndChange,
              TPlatKind.RaiseToNearestAndChange,
              TPlatKind.GenericLift:
                AWorld.RemovePlat(nil);
            end;
          end;
        end;
      end;

    TPlatStatus.Down:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.Low, False, -1);

        if LRes = TPlatMoveResult.PastDestination then
        begin
          if APlat.Kind = TPlatKind.ToggleUpDown then
          begin
            APlat.OldStatus := APlat.Status;
            APlat.Status := TPlatStatus.InStasis;
          end
          else
          begin
            APlat.Count := APlat.Wait;
            APlat.Status := TPlatStatus.Waiting;
            Sound(AWorld, TPlatSound.Stop, APlat.Sector);
          end;

          if AWorld.ModernEngine then
            if APlat.Kind in [TPlatKind.RaiseAndChange, TPlatKind.RaiseToNearestAndChange] then
              AWorld.RemovePlat(nil);
        end;
      end;

    TPlatStatus.Waiting:
      begin
        APlat.Count := APlat.Count - 1;
        if APlat.Count = 0 then
        begin
          if APlat.Sector.FloorHeight = APlat.Low then
            APlat.Status := TPlatStatus.Up
          else
            APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end;
      end;
  end;
end;

procedure OldDoomSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; APicture, AAmount: Integer);
begin
  APlat.Crush := False;
  APlat.Low := ASec.FloorHeight;

  case APlat.Kind of
    TPlatKind.RaiseToNearestAndChange:
      begin
        APlat.Speed := PLATSPEED div 2;
        ASec.FloorPicture := APicture;
        AWorld.Events.Add('picture ' + IntToStr(APicture));
        APlat.High := AWorld.NextHighestFloor(ASec, ASec.FloorHeight);
        APlat.Wait := 0;
        APlat.Status := TPlatStatus.Up;
        ASec.Special := 0;
        AWorld.Events.Add('clear special');
        Sound(AWorld, TPlatSound.Move, ASec);
      end;

    TPlatKind.RaiseAndChange:
      begin
        APlat.Speed := PLATSPEED div 2;
        ASec.FloorPicture := APicture;
        AWorld.Events.Add('picture ' + IntToStr(APicture));
        APlat.High := ASec.FloorHeight + AAmount * FRACUNIT;
        APlat.Wait := 0;
        APlat.Status := TPlatStatus.Up;
        Sound(AWorld, TPlatSound.Move, ASec);
      end;

    TPlatKind.DownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED * 4;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.BlazeDownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED * 8;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.PerpetualRaise:
      begin
        APlat.Speed := PLATSPEED;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := AWorld.HighestFloorSurrounding(ASec);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus(ARandom.NextPlay and 1);
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.ToggleUpDown:
      begin
        APlat.Speed := PLATSPEED;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Crush := True;
        APlat.Low := ASec.CeilingHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Status := TPlatStatus.Down;
      end;
  end;
end;

procedure OldDoomWakeUp(var APlt: TOldPlat);
begin
  if APlt.Status = TPlatStatus.InStasis then
  begin
    if APlt.Kind = TPlatKind.ToggleUpDown then
    begin
      if APlt.OldStatus = TPlatStatus.Up then
        APlt.Status := TPlatStatus.Down
      else
        APlt.Status := TPlatStatus.Up;
    end
    else
      APlt.Status := APlt.OldStatus;
  end;
end;

procedure OldPlainWakeUp(var APlt: TOldPlat);
begin
  if APlt.Status = TPlatStatus.InStasis then
    APlt.Status := APlt.OldStatus;
end;

//==============================================================================
// Heretic
//==============================================================================
procedure OldHereticPlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
var
  LRes: TPlatMoveResult;
begin
  case APlat.Status of
    TPlatStatus.Up:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.High, APlat.Crush, 1);

        if (APlat.Kind = TPlatKind.RaiseAndChange) or (APlat.Kind = TPlatKind.RaiseToNearestAndChange) then
        begin
          if AWorld.LevelTime and 7 = 0 then
            Sound(AWorld, TPlatSound.Move, APlat.Sector);
        end;

        if (LRes = TPlatMoveResult.Crushed) and not APlat.Crush then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end
        else
        begin
          if LRes = TPlatMoveResult.PastDestination then
          begin
            APlat.Count := APlat.Wait;
            APlat.Status := TPlatStatus.Waiting;
            Sound(AWorld, TPlatSound.Stop, APlat.Sector);

            case APlat.Kind of
              TPlatKind.BlazeDownWaitUpStay,
              TPlatKind.DownWaitUpStay:
                AWorld.RemovePlat(nil);
              TPlatKind.RaiseAndChange,
              TPlatKind.RaiseToNearestAndChange:
                AWorld.RemovePlat(nil);
            end;
          end;
        end;
      end;

    TPlatStatus.Down:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.Low, False, -1);

        if LRes = TPlatMoveResult.PastDestination then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Waiting;
          Sound(AWorld, TPlatSound.Stop, APlat.Sector);
        end;
      end;

    TPlatStatus.Waiting:
      begin
        APlat.Count := APlat.Count - 1;
        if APlat.Count = 0 then
        begin
          if APlat.Sector.FloorHeight = APlat.Low then
            APlat.Status := TPlatStatus.Up
          else
            APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end;
      end;
  end;
end;

procedure OldHereticSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; APicture, AAmount: Integer);
begin
  APlat.Crush := False;

  case APlat.Kind of
    TPlatKind.RaiseToNearestAndChange:
      begin
        APlat.Speed := PLATSPEED div 2;
        ASec.FloorPicture := APicture;
        AWorld.Events.Add('picture ' + IntToStr(APicture));
        APlat.High := AWorld.NextHighestFloor(ASec, ASec.FloorHeight);
        APlat.Wait := 0;
        APlat.Status := TPlatStatus.Up;
        ASec.Special := 0;
        AWorld.Events.Add('clear special');
        Sound(AWorld, TPlatSound.Move, ASec);
      end;

    TPlatKind.RaiseAndChange:
      begin
        APlat.Speed := PLATSPEED div 2;
        ASec.FloorPicture := APicture;
        AWorld.Events.Add('picture ' + IntToStr(APicture));
        APlat.High := ASec.FloorHeight + AAmount * FRACUNIT;
        APlat.Wait := 0;
        APlat.Status := TPlatStatus.Up;
        Sound(AWorld, TPlatSound.Move, ASec);
      end;

    TPlatKind.DownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED * 4;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.BlazeDownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED * 8;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.PerpetualRaise:
      begin
        APlat.Speed := PLATSPEED;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := AWorld.HighestFloorSurrounding(ASec);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus(ARandom.NextPlay and 1);
        Sound(AWorld, TPlatSound.Start, ASec);
      end;
  end;
end;

//==============================================================================
// Strife
//==============================================================================
procedure OldStrifePlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
var
  LRes: TPlatMoveResult;
begin
  case APlat.Status of
    TPlatStatus.Up:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.High, APlat.Crush, 1);

        if (APlat.Kind = TPlatKind.RaiseAndChange) or
           (APlat.Kind = TPlatKind.RaiseToNearestAndChange) or
           (APlat.Kind = TPlatKind.SlowDownWaitUpStay) then
        begin
          if AWorld.LevelTime and 7 = 0 then
            Sound(AWorld, TPlatSound.Move, APlat.Sector);
        end;

        if (LRes = TPlatMoveResult.Crushed) and not APlat.Crush then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end
        else
        begin
          if LRes = TPlatMoveResult.PastDestination then
          begin
            if APlat.Kind = TPlatKind.ToggleUpDown then
            begin
              APlat.OldStatus := APlat.Status;
              APlat.Status := TPlatStatus.InStasis;
            end
            else
            begin
              APlat.Count := APlat.Wait;
              APlat.Status := TPlatStatus.Waiting;
              Sound(AWorld, TPlatSound.Stop, APlat.Sector);
            end;

            case APlat.Kind of
              TPlatKind.BlazeDownWaitUpStay,
              TPlatKind.DownWaitUpStay,
              TPlatKind.RaiseAndChange,
              TPlatKind.RaiseToNearestAndChange,
              TPlatKind.GenericLift,
              TPlatKind.SlowDownWaitUpStay:
                AWorld.RemovePlat(nil);
            end;
          end;
        end;
      end;

    TPlatStatus.Down:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.Low, False, -1);

        if APlat.Kind = TPlatKind.SlowDownWaitUpStay then
          if AWorld.LevelTime and 7 = 0 then
            Sound(AWorld, TPlatSound.Move, APlat.Sector);

        if LRes = TPlatMoveResult.PastDestination then
        begin
          if APlat.Kind = TPlatKind.ToggleUpDown then
          begin
            APlat.OldStatus := APlat.Status;
            APlat.Status := TPlatStatus.InStasis;
          end
          else
          begin
            APlat.Count := APlat.Wait;
            APlat.Status := TPlatStatus.Waiting;
            Sound(AWorld, TPlatSound.Stop, APlat.Sector);
          end;

          if APlat.Kind in [TPlatKind.RaiseAndChange, TPlatKind.RaiseToNearestAndChange,
            TPlatKind.UpWaitDownStay] then
            AWorld.RemovePlat(nil);
        end;
      end;

    TPlatStatus.Waiting:
      begin
        APlat.Count := APlat.Count - 1;
        if APlat.Count = 0 then
        begin
          if APlat.Sector.FloorHeight = APlat.Low then
            APlat.Status := TPlatStatus.Up
          else
            APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end;
      end;
  end;
end;

procedure OldStrifeSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; APicture, AAmount: Integer);
begin
  APlat.Crush := False;
  APlat.Low := ASec.FloorHeight;

  case APlat.Kind of
    TPlatKind.RaiseToNearestAndChange:
      begin
        APlat.Speed := PLATSPEED div 2;
        ASec.FloorPicture := APicture;
        AWorld.Events.Add('picture ' + IntToStr(APicture));
        APlat.High := AWorld.NextHighestFloor(ASec, ASec.FloorHeight);
        APlat.Wait := 0;
        APlat.Status := TPlatStatus.Up;
        ASec.Special := 0;
        AWorld.Events.Add('clear special');
        Sound(AWorld, TPlatSound.Move, ASec);
      end;

    TPlatKind.RaiseAndChange:
      begin
        APlat.Speed := PLATSPEED div 2;
        ASec.FloorPicture := APicture;
        AWorld.Events.Add('picture ' + IntToStr(APicture));
        APlat.High := ASec.FloorHeight + AAmount * FRACUNIT;
        APlat.Wait := 0;
        APlat.Status := TPlatStatus.Up;
        Sound(AWorld, TPlatSound.Move, ASec);
      end;

    TPlatKind.UpWaitDownStay:
      begin
        APlat.Speed := PLATSPEED * 4;
        APlat.High := AWorld.NextHighestFloor(ASec, ASec.FloorHeight);
        APlat.Low := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Up;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.DownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED * 4;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.SlowDownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);

        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;

        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * (PLATWAIT * 10);
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.BlazeDownWaitUpStay:
      begin
        APlat.Speed := PLATSPEED * 8;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus.Down;
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.PerpetualRaise:
      begin
        APlat.Speed := PLATSPEED;
        APlat.Low := AWorld.LowestFloorSurrounding(ASec);
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := AWorld.HighestFloorSurrounding(ASec);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Wait := TICRATE * PLATWAIT;
        APlat.Status := TPlatStatus(ARandom.NextPlay and 1);
        Sound(AWorld, TPlatSound.Start, ASec);
      end;

    TPlatKind.ToggleUpDown:
      begin
        APlat.Speed := PLATSPEED;
        APlat.Wait := 35 * PLATWAIT;
        APlat.Crush := True;
        APlat.Low := ASec.CeilingHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Status := TPlatStatus.Down;
      end;
  end;
end;

//==============================================================================
// the scripted platforms
//==============================================================================
procedure OldUdmfPlatRaise(AWorld: TFakePlatWorld; var APlat: TOldPlat);
var
  LRes: TPlatMoveResult;
begin
  case APlat.Status of
    TPlatStatus.Up:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.High, APlat.Crush, 1);
        if (LRes = TPlatMoveResult.Crushed) and not APlat.Crush then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end
        else if LRes = TPlatMoveResult.PastDestination then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Waiting;
          Sound(AWorld, TPlatSound.Stop, APlat.Sector);
          if (APlat.UdmfKind = TUdmfPlatKind.DownWaitUpStay) or
            (APlat.UdmfKind = TUdmfPlatKind.DownByValueWaitUpStay) or
            (APlat.UdmfKind = TUdmfPlatKind.DownWaitUpStayLip) then
            AWorld.RemovePlat(nil);
        end;
      end;
    TPlatStatus.Down:
      begin
        LRes := AWorld.MovePlane(APlat.Sector, APlat.Speed, APlat.Low, False, -1);
        if LRes = TPlatMoveResult.PastDestination then
        begin
          APlat.Count := APlat.Wait;
          APlat.Status := TPlatStatus.Waiting;
          if (APlat.UdmfKind = TUdmfPlatKind.UpWaitDownStay) or
            (APlat.UdmfKind = TUdmfPlatKind.UpByValueWaitDownStay) or
            (APlat.UdmfKind = TUdmfPlatKind.UpNearestWaitDownStay) then
            AWorld.RemovePlat(nil);
          Sound(AWorld, TPlatSound.Stop, APlat.Sector);
        end;
      end;
    TPlatStatus.Waiting:
      begin
        Dec(APlat.Count);
        if APlat.Count <= 0 then
        begin
          if APlat.Sector.FloorHeight = APlat.Low then
            APlat.Status := TPlatStatus.Up
          else
            APlat.Status := TPlatStatus.Down;
          Sound(AWorld, TPlatSound.Start, APlat.Sector);
        end;
      end;
  end;
end;

procedure OldUdmfSetup(AWorld: TFakePlatWorld; const ARandom: IGameRandom; var APlat: TOldPlat;
  ASec: TFakePlatSector; const AArgs: array of Integer);
begin
  APlat.Crush := False;
  APlat.Tag := AArgs[0];
  APlat.Speed := AArgs[1] * (FRACUNIT div 8);
  case APlat.UdmfKind of
    TUdmfPlatKind.DownWaitUpStay:
      begin
        APlat.Low := AWorld.LowestFloorSurrounding(ASec) + 8 * FRACUNIT;
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus.Down;
      end;
    TUdmfPlatKind.DownWaitUpStayLip:
      begin
        APlat.Low := AWorld.LowestFloorSurrounding(ASec) + AArgs[3] * FRACUNIT;
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus.Down;
      end;
    TUdmfPlatKind.DownByValueWaitUpStay:
      begin
        APlat.Low := ASec.FloorHeight - AArgs[3] * 8 * FRACUNIT;
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus.Down;
      end;
    TUdmfPlatKind.UpWaitDownStay:
      begin
        APlat.High := AWorld.HighestFloorSurrounding(ASec);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Low := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus.Up;
      end;
    TUdmfPlatKind.UpNearestWaitDownStay:
      begin
        APlat.High := AWorld.NextHighestFloor(ASec, ASec.FloorHeight);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Low := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus.Up;
      end;
    TUdmfPlatKind.UpByValueWaitDownStay:
      begin
        APlat.High := ASec.FloorHeight + AArgs[3] * 8 * FRACUNIT;
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Low := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus.Up;
      end;
    TUdmfPlatKind.PerpetualRaise:
      begin
        APlat.Low := AWorld.LowestFloorSurrounding(ASec) + 8 * FRACUNIT;
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := AWorld.HighestFloorSurrounding(ASec);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus(ARandom.NextPlay and 1);
      end;
    TUdmfPlatKind.PerpetualRaiseLip:
      begin
        APlat.Low := AWorld.LowestFloorSurrounding(ASec) + AArgs[3] * FRACUNIT;
        if APlat.Low > ASec.FloorHeight then
          APlat.Low := ASec.FloorHeight;
        APlat.High := AWorld.HighestFloorSurrounding(ASec);
        if APlat.High < ASec.FloorHeight then
          APlat.High := ASec.FloorHeight;
        APlat.Wait := AArgs[2];
        APlat.Status := TPlatStatus(ARandom.NextPlay and 1);
      end;
  end;
end;

end.
