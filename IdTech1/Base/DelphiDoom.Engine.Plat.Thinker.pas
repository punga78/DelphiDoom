{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the platform thinker as the library sees it            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Plat.Thinker;

interface

uses
  p_spec_h,
  DelphiDoom.Thinkers.Platform.Types;

{$IFNDEF HEXEN}

{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TPlatThinkerRoutines = class sealed
  strict private
    class function UdmfStatusOf(AStatus: plat_e): TPlatStatus; static;
    class function UdmfEngineStatusOf(AStatus: TPlatStatus): plat_e; static;
  public
    //==============================================================================
    //
    // UdmfPlatKindOf
    //
    // The kind of a scripted platform (the PLAT_* of plattype_e, in every game)
    //
    //==============================================================================
    class function UdmfPlatKindOf(AType: plattype_e): TUdmfPlatKind; static;
    //==============================================================================
    //
    // UdmfPlatLoadState
    //
    // Copies the fields of the thinker of a scripted platform, which stays a record in the
    // zone memory, into the state that the library works on
    //
    //==============================================================================
    class procedure UdmfPlatLoadState(APlat: Pplat_t; out AState: TPlatState); static;
    //==============================================================================
    //
    // UdmfPlatStoreState
    //
    // Writes the state back into the thinker (a status that the scripted platforms
    // do not have is left as it was)
    //
    //==============================================================================
    class procedure UdmfPlatStoreState(APlat: Pplat_t; const AState: TPlatState); static;
{$IFNDEF HEXEN}
    //==============================================================================
    //
    // PlatKindOf
    //
    // The kind of a classic platform (the plattype_e of the game)
    //
    //==============================================================================
    class function PlatKindOf(AType: plattype_e): TPlatKind; static;
    //==============================================================================
    //
    // PlatStatusOf
    //
    //==============================================================================
    class function PlatStatusOf(AStatus: plat_e): TPlatStatus; static;
    //==============================================================================
    //
    // PlatEngineStatusOf
    //
    //==============================================================================
    class function PlatEngineStatusOf(AStatus: TPlatStatus): plat_e; static;
    //==============================================================================
    //
    // PlatLoadState
    //
    // As UdmfPlatLoadState, for a classic platform
    //
    //==============================================================================
    class procedure PlatLoadState(APlat: Pplat_t; out AState: TPlatState); static;
    //==============================================================================
    //
    // PlatStoreState
    //
    //==============================================================================
    class procedure PlatStoreState(APlat: Pplat_t; const AState: TPlatState); static;
{$ENDIF}
  end;


implementation

//==============================================================================
//
// UdmfPlatKindOf
//
//==============================================================================
class function TPlatThinkerRoutines.UdmfPlatKindOf(AType: plattype_e): TUdmfPlatKind;
begin
  case AType of
    PLAT_PERPETUALRAISE:
      result := TUdmfPlatKind.PerpetualRaise;
    PLAT_DOWNWAITUPSTAY:
      result := TUdmfPlatKind.DownWaitUpStay;
    PLAT_DOWNBYVALUEWAITUPSTAY:
      result := TUdmfPlatKind.DownByValueWaitUpStay;
    PLAT_UPWAITDOWNSTAY:
      result := TUdmfPlatKind.UpWaitDownStay;
    PLAT_UPBYVALUEWAITDOWNSTAY:
      result := TUdmfPlatKind.UpByValueWaitDownStay;
    PLAT_PERPETUALRAISELIP:
      result := TUdmfPlatKind.PerpetualRaiseLip;
    PLAT_DOWNWAITUPSTAYLIP:
      result := TUdmfPlatKind.DownWaitUpStayLip;
    PLAT_UPNEARESTWAITDOWNSTAY:
      result := TUdmfPlatKind.UpNearestWaitDownStay;
  else
    // not a scripted platform: it never reaches the scripted thinker, and this kind does nothing special
    result := TUdmfPlatKind.PerpetualRaise;
  end;
end;

//==============================================================================
//
// UdmfStatusOf
//
//==============================================================================
class function TPlatThinkerRoutines.UdmfStatusOf(AStatus: plat_e): TPlatStatus;
begin
  case AStatus of
    PLAT_UP:
      result := TPlatStatus.Up;
    PLAT_DOWN:
      result := TPlatStatus.Down;
    PLAT_WAITING:
      result := TPlatStatus.Waiting;
  else
    // no branch of the tic: the platform does nothing, as before
    result := TPlatStatus.InStasis;
  end;
end;

//==============================================================================
//
// UdmfEngineStatusOf
//
//==============================================================================
class function TPlatThinkerRoutines.UdmfEngineStatusOf(AStatus: TPlatStatus): plat_e;
begin
  case AStatus of
    TPlatStatus.Up:
      result := PLAT_UP;
    TPlatStatus.Down:
      result := PLAT_DOWN;
  else
    result := PLAT_WAITING;
  end;
end;

//==============================================================================
//
// UdmfPlatLoadState
//
//==============================================================================
class procedure TPlatThinkerRoutines.UdmfPlatLoadState(APlat: Pplat_t; out AState: TPlatState);
begin
  AState.Speed := APlat.speed;
  AState.Low := APlat.low;
  AState.High := APlat.high;
  AState.Wait := APlat.wait;
  AState.Count := APlat.count;
  AState.Status := TPlatThinkerRoutines.UdmfStatusOf(APlat.status);
  AState.OldStatus := TPlatThinkerRoutines.UdmfStatusOf(APlat.oldstatus);
  AState.Crush := APlat.crush;
  AState.Tag := APlat.tag;
end;

//==============================================================================
//
// UdmfPlatStoreState
//
//==============================================================================
class procedure TPlatThinkerRoutines.UdmfPlatStoreState(APlat: Pplat_t; const AState: TPlatState);
begin
  APlat.speed := AState.Speed;
  APlat.low := AState.Low;
  APlat.high := AState.High;
  APlat.wait := AState.Wait;
  APlat.count := AState.Count;
  if AState.Status <> TPlatStatus.InStasis then
    APlat.status := TPlatThinkerRoutines.UdmfEngineStatusOf(AState.Status);
  APlat.crush := AState.Crush;
  APlat.tag := AState.Tag;
end;

{$IFNDEF HEXEN}

//==============================================================================
//
// PlatKindOf
//
//==============================================================================
class function TPlatThinkerRoutines.PlatKindOf(AType: plattype_e): TPlatKind;
begin
  case AType of
    perpetualRaise:
      result := TPlatKind.PerpetualRaise;
    downWaitUpStay:
      result := TPlatKind.DownWaitUpStay;
    raiseAndChange:
      result := TPlatKind.RaiseAndChange;
    raiseToNearestAndChange:
      result := TPlatKind.RaiseToNearestAndChange;
    blazeDWUS:
      result := TPlatKind.BlazeDownWaitUpStay;
{$IFNDEF HERETIC}
    genLift:
      result := TPlatKind.GenericLift;
    genPerpetual:
      result := TPlatKind.GenericPerpetual;
    toggleUpDn:
      result := TPlatKind.ToggleUpDown;
{$ENDIF}
{$IFDEF STRIFE}
    slowDWUS:
      result := TPlatKind.SlowDownWaitUpStay;
    upWaitDownStay:
      result := TPlatKind.UpWaitDownStay;
{$ENDIF}
  else
    // a scripted platform never reaches the classic thinker, and this kind does nothing special
    result := TPlatKind.GenericPerpetual;
  end;
end;

//==============================================================================
//
// PlatStatusOf
//
//==============================================================================
class function TPlatThinkerRoutines.PlatStatusOf(AStatus: plat_e): TPlatStatus;
begin
  case AStatus of
    up:
      result := TPlatStatus.Up;
    down:
      result := TPlatStatus.Down;
    waiting:
      result := TPlatStatus.Waiting;
  else
    result := TPlatStatus.InStasis;
  end;
end;

//==============================================================================
//
// PlatEngineStatusOf
//
//==============================================================================
class function TPlatThinkerRoutines.PlatEngineStatusOf(AStatus: TPlatStatus): plat_e;
begin
  case AStatus of
    TPlatStatus.Up:
      result := up;
    TPlatStatus.Down:
      result := down;
    TPlatStatus.Waiting:
      result := waiting;
  else
    result := in_stasis;
  end;
end;

//==============================================================================
//
// PlatLoadState
//
//==============================================================================
class procedure TPlatThinkerRoutines.PlatLoadState(APlat: Pplat_t; out AState: TPlatState);
begin
  AState.Speed := APlat.speed;
  AState.Low := APlat.low;
  AState.High := APlat.high;
  AState.Wait := APlat.wait;
  AState.Count := APlat.count;
  AState.Status := PlatStatusOf(APlat.status);
  AState.OldStatus := PlatStatusOf(APlat.oldstatus);
  AState.Crush := APlat.crush;
  AState.Tag := APlat.tag;
end;

//==============================================================================
//
// PlatStoreState
//
//==============================================================================
class procedure TPlatThinkerRoutines.PlatStoreState(APlat: Pplat_t; const AState: TPlatState);
begin
  APlat.speed := AState.Speed;
  APlat.low := AState.Low;
  APlat.high := AState.High;
  APlat.wait := AState.Wait;
  APlat.count := AState.Count;
  APlat.status := PlatEngineStatusOf(AState.Status);
  APlat.oldstatus := PlatEngineStatusOf(AState.OldStatus);
  APlat.crush := AState.Crush;
  APlat.tag := AState.Tag;
end;

{$ENDIF}

end.
