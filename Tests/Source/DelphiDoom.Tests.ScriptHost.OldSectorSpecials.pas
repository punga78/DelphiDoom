{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the script host - the old psi_map.pas (oracle)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The bodies of the 77 PS_* functions of psi_map.pas as they were before the  }
{  specials of the sectors became classes (commit 919a19ef), with the PS_ of   }
{  the names changed to Old_ and the EVH_* of the engine replaced by recorders:}
{  every call writes "name|kind|the 8 bytes". Generated from the old file by   }
{  replacing the engine constants (CLEV_*, FLEV_*, ...) with their names.      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.ScriptHost.OldSectorSpecials;

interface

uses
  System.SysUtils;

var
  /// <summary>Where the recorders write</summary>
  OldSpecialsLog: TProc<string>;
  /// <summary>What the recorders give back</summary>
  OldSpecialsResult: Boolean;
function Old_Ceiling_CrushAndRaise(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
function Old_Ceiling_CrushRaiseAndStay(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
function Old_Ceiling_CrushStop(const ATag: integer): boolean;
function Old_Ceiling_LowerAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
function Old_Ceiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Ceiling_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Ceiling_LowerToFloor(const ATag: integer; const ASpeed: integer): boolean;
function Old_Ceiling_LowerToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
function Old_Ceiling_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
function Old_Ceiling_MoveToValueAndCrush(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ACrush: integer): boolean;
function Old_Ceiling_MoveToValue(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
function Old_Ceiling_MoveToValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
function Old_Ceiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Ceiling_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Ceiling_RaiseToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
function Old_Door_Close(const ATag: integer; const ASpeed: integer): boolean;
function Old_Door_CloseWaitOpen(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
function Old_Door_Open(const ATag: integer; const ASpeed: integer): boolean;
function Old_Door_Raise(const ATag: integer; const ASpeed: integer; ADelay: integer): boolean;
function Old_FloorAndCeiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_FloorAndCeiling_LowerRaise(const ATag: integer; const AFspeed, ACspeed: integer): boolean;
function Old_FloorAndCeiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_CrushStop(const ATag: integer): boolean;
function Old_Floor_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_LowerToHighest(const ATag: integer; const ASpeed: integer; const AAdjust: integer): boolean;
function Old_Floor_LowerToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_LowerToNearest(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_MoveToValue(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
function Old_Floor_MoveToValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
function Old_Floor_RaiseAndCrushDoom(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
function Old_Floor_RaiseAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
function Old_Floor_RaiseByTexture(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_RaiseInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_LowerInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Floor_RaiseToCeilingNoChange(const ATag: integer; const ASpeed: integer; const ACrush: integer; const AGap: integer): boolean;
function Old_Floor_RaiseToHighest(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_RaiseToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_RaiseToNearest(const ATag: integer; const ASpeed: integer): boolean;
function Old_Floor_ToCeilingInstantNoChange(const ATag: integer; const ACrush: integer; const AGap: integer): boolean;
function Old_Floor_Waggle(const ATag: integer; const AAmp: integer; const AFreq: integer; const AOffset: integer; const ATime: integer): boolean;
function Old_Light_ChangeToValue(const ATag: integer; const AValue: integer): boolean;
function Old_Light_Fade(const ATag: integer; const AValue: integer; const ATics: integer): boolean;
function Old_Light_Flicker(const ATag: integer; const AUpper: integer; const ALower: integer): boolean;
function Old_Light_ForceLightning: boolean;
function Old_Light_ForceLightningTics(const ATics: integer): boolean;
function Old_Light_Glow(const ATag: integer; const AUpper: integer; const ALower: integer; const ATics: integer): boolean;
function Old_Light_LowerByValue(const ATag: integer; const AValue: integer): boolean;
function Old_Light_MaxNeighbor(const ATag: integer): boolean;
function Old_Light_MinNeighbor(const ATag: integer): boolean;
function Old_Light_RaiseByValue(const ATag: integer; const AValue: integer): boolean;
function Old_Light_Strobe(const ATag: integer; const AUpper: integer; const ALower: integer; const AUtics: integer; const ALtics: integer): boolean;
function Old_Light_StrobeDoom(const ATag: integer; const AUtics: integer; const ALtics: integer): boolean;
function Old_Pillar_BuildAndCrush(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Pillar_Build(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
function Old_Pillar_Open(const ATag: integer; const ASpeed: integer; const AFdist: integer; const ACdist: integer): boolean;
function Old_Plat_DownByValue(const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
function Old_Plat_DownWaitUpStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
function Old_Plat_DownWaitUpStayLip(const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
function Old_Plat_PerpetualRaise(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
function Old_Plat_PerpetualRaiseLip(const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
function Old_Plat_UpByValue(const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
function Old_Plat_UpNearestWaitDownStay (const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
function Old_Plat_UpWaitDownStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
function Old_Polyobj_DoorSlide(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer; const ADelay: integer): boolean;
function Old_Polyobj_DoorSwing(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADelay: integer): boolean;
function Old_Polyobj_Move(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
function Old_Polyobj_MoveTimes8(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
function Old_Polyobj_OR_Move(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
function Old_Polyobj_OR_MoveTimes8(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
function Old_Polyobj_OR_RotateLeft(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
function Old_Polyobj_OR_RotateRight(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
function Old_Polyobj_RotateLeft(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
function Old_Polyobj_RotateRight(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;

implementation

type
  argsbuffer_t = array[0..7] of byte;
  Pargsbuffer_t = ^argsbuffer_t;

function Bytes(const AArguments: Pointer): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to 7 do
  begin
    if LIndex > 0 then
      Result := Result + ',';
    Result := Result + IntToStr(PByteArray(AArguments)^[LIndex]);
  end;
end;

procedure Rec(const AText: string);
begin
  OldSpecialsLog(AText);
end;

procedure ClearArgs(const AArgs: Pargsbuffer_t);
begin
  FillChar(AArgs^, SizeOf(argsbuffer_t), 0);
end;

function EVH_DoCeiling(ALine: Pointer; AArgs: Pointer; const AKind: string): Boolean;
begin
  Rec('DoCeiling|' + AKind + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_CeilingCrushStop(ALine: Pointer; AArgs: Pointer): Boolean;
begin
  Rec('CeilingCrushStop||' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_DoDoor(ALine: Pointer; AArgs: Pointer; const AKind: string): Boolean;
begin
  Rec('DoDoor|' + AKind + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_DoFloor(ALine: Pointer; AArgs: Pointer; const AKind: string): Boolean;
begin
  Rec('DoFloor|' + AKind + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_DoFloorAndCeiling(ALine: Pointer; AArgs: Pointer; ADoraise: Boolean): Boolean;
begin
  Rec('DoFloorAndCeiling|' + BoolToStr(ADoraise, True) + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_FloorCrushStop(ALine: Pointer; AArgs: Pointer): Boolean;
begin
  Rec('FloorCrushStop||' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_StartFloorWaggle(ATag, AHeight, ASpeed, AOffset, ATimer: Integer): Boolean;
begin
  Rec(Format('StartFloorWaggle||%d,%d,%d,%d,%d', [ATag, AHeight, ASpeed, AOffset, ATimer]));
  Result := OldSpecialsResult;
end;

function EVH_SpawnLight(ALine: Pointer; AArgs: Pointer; const AKind: string): Boolean;
begin
  Rec('SpawnLight|' + AKind + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

procedure P_ForceLightning(const ATics: Integer);
begin
  Rec('ForceLightning||' + IntToStr(ATics));
end;

function EVH_BuildPillar(ALine: Pointer; AArgs: Pointer; ACrush: Boolean): Boolean;
begin
  Rec('BuildPillar|' + BoolToStr(ACrush, True) + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_OpenPillar(ALine: Pointer; AArgs: Pointer): Boolean;
begin
  Rec('OpenPillar||' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_DoPlat(ALine: Pointer; AArgs: Pointer; const AKind: string; AAmount: Integer): Boolean;
begin
  Rec('DoPlat|' + AKind + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_OpenPolyDoor(ALine: Pointer; AArgs: Pointer; const AKind: string): Boolean;
begin
  Rec('OpenPolyDoor|' + AKind + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_MovePoly(ALine: Pointer; AArgs: Pointer; ATimesEight, AOverr: Boolean): Boolean;
begin
  Rec('MovePoly|' + BoolToStr(ATimesEight, True) + ',' + BoolToStr(AOverr, True) + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;

function EVH_RotatePoly(ALine: Pointer; AArgs: Pointer; ADirection: Integer; AOverr: Boolean): Boolean;
begin
  Rec('RotatePoly|' + IntToStr(ADirection) + ',' + BoolToStr(AOverr, True) + '|' + Bytes(AArgs));
  Result := OldSpecialsResult;
end;
//==============================================================================
function Old_Ceiling_CrushAndRaise(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ACrush;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_CRUSHANDRAISE');
end;

//==============================================================================
// Old_Ceiling_CrushRaiseAndStay
//
// Action 45
//
//==============================================================================
function Old_Ceiling_CrushRaiseAndStay(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ACrush;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_CRUSHRAISEANDSTAY');
end;

//==============================================================================
// Old_Ceiling_CrushStop
//
// Action 44
//
//==============================================================================
function Old_Ceiling_CrushStop(const ATag: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  result := EVH_CeilingCrushStop(nil, @LArgs);
end;

//==============================================================================
// Old_Ceiling_LowerAndCrush
//
// Action 43
//
//==============================================================================
function Old_Ceiling_LowerAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ACrush;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_LOWERANDCRUSH');
end;

//==============================================================================
// Old_Ceiling_LowerByValue
//
// Action 40
//
//==============================================================================
function Old_Ceiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_LOWERBYVALUE');
end;

//==============================================================================
// Old_Ceiling_LowerByValueTimes8
//
// Action 199 (ZDoom)
//
//==============================================================================
function Old_Ceiling_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_LOWERBYVALUETIMES8');
end;

//==============================================================================
// Old_Ceiling_LowerToFloor
//
// Action 254 (ZDoom)
//
//==============================================================================
function Old_Ceiling_LowerToFloor(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_LOWERTOFLOOR');
end;

//==============================================================================
// Old_Ceiling_LowerToHighestFloor
//
// Action 192 (ZDoom)
//
//==============================================================================
function Old_Ceiling_LowerToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_LOWERTOMAXFLOOR');
end;

//==============================================================================
// Old_Ceiling_LowerToLowest
//
// Action 253 (ZDoom)
//
//==============================================================================
function Old_Ceiling_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_LOWERTOLOWEST');
end;

//==============================================================================
// Old_Ceiling_MoveToValueAndCrush
//
// Action 280 (ZDoom)
//
//==============================================================================
function Old_Ceiling_MoveToValueAndCrush(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ACrush: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  PSmallInt(@LArgs[2])^ := AHeight;
  LArgs[4] := ACrush;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_MOVETOVALUEANDCRUSH');
end;

//==============================================================================
// Old_Ceiling_MoveToValue
//
// Action 47 (ZDoom)
//
//==============================================================================
function Old_Ceiling_MoveToValue(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  PSmallInt(@LArgs[2])^ := AHeight;
  LArgs[4] := ANeg;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_MOVETOVALUE');
end;

//==============================================================================
// Old_Ceiling_MoveToValueTimes8
//
// Action 69
//
//==============================================================================
function Old_Ceiling_MoveToValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  LArgs[3] := ANeg;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_MOVETOVALUETIMES8');
end;

//==============================================================================
// Old_Ceiling_RaiseByValue
//
// Action 41
//
//==============================================================================
function Old_Ceiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_RAISEBYVALUE');
end;

//==============================================================================
// Old_Ceiling_RaiseByValueTimes8
//
// Action 198 (ZDoom)
//
//==============================================================================
function Old_Ceiling_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_RAISEBYVALUETIMES8');
end;

//==============================================================================
// Old_Ceiling_RaiseToHighestFloor
//
// Action 266 (ZDoom)
//
//==============================================================================
function Old_Ceiling_RaiseToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoCeiling(nil, @LArgs, 'CLEV_RAISETOHIGHESTFLOOR');
end;

//==============================================================================
// Old_Door_Close
//
// Action 10
//
//==============================================================================
function Old_Door_Close(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoDoor(nil, @LArgs, 'DREV_CLOSE');
end;

//==============================================================================
// Old_Door_CloseWaitOpen
//
// Action 249 (ZDoom)
//
//==============================================================================
function Old_Door_CloseWaitOpen(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  result := EVH_DoDoor(nil, @LArgs, 'DREV_CLOSEWAITTHENOPEN');
end;

//==============================================================================
// Old_Door_Open
//
// Action 11
//
//==============================================================================
function Old_Door_Open(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoDoor(nil, @LArgs, 'DREV_OPEN');
end;

//==============================================================================
// Old_Door_Raise
//
// Action 12
//
//==============================================================================
function Old_Door_Raise(const ATag: integer; const ASpeed: integer; ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  result := EVH_DoDoor(nil, @LArgs, 'DREV_NORMAL');
end;

//==============================================================================
// Old_FloorAndCeiling_LowerByValue
//
// Action 95
//
//==============================================================================
function Old_FloorAndCeiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloorAndCeiling(nil, @LArgs, false);
end;

//==============================================================================
// Old_FloorAndCeiling_LowerRaise
//
// Action 251 (ZDoom)
//
//==============================================================================
function Old_FloorAndCeiling_LowerRaise(const ATag: integer; const AFspeed, ACspeed: integer): boolean;
var
  LArgs: argsbuffer_t;
  LRet1, LRet2: boolean;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AFspeed;
  LRet1 := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERFLOORTOLOWEST');
  LArgs[1] := ACspeed;
  LRet2 := EVH_DoCeiling(nil, @LArgs, 'CLEV_RAISETOHIGHEST');
  result := LRet1 or LRet2;
end;

//==============================================================================
// Old_FloorAndCeiling_RaiseByValue
//
// Action 96
//
//==============================================================================
function Old_FloorAndCeiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloorAndCeiling(nil, @LArgs, true);
end;

//==============================================================================
// Old_Floor_CrushStop
//
// Action 46
//
//==============================================================================
function Old_Floor_CrushStop(const ATag: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  result := EVH_FloorCrushStop(nil, @LArgs);
end;

//==============================================================================
// Old_Floor_LowerByValue
//
// Action 20
//
//==============================================================================
function Old_Floor_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERFLOORBYVALUE');
end;

//==============================================================================
// Old_Floor_LowerByValueTimes8
//
// Action 36
//
//==============================================================================
function Old_Floor_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERBYVALUETIMES8');
end;

//==============================================================================
// Old_Floor_LowerToHighest
//
// Action 242 (ZDoom)
//
//==============================================================================
function Old_Floor_LowerToHighest(const ATag: integer; const ASpeed: integer; const AAdjust: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AAdjust;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERFLOORTOHIGHEST');
end;

//==============================================================================
// Old_Floor_LowerToLowestCeiling
//
// Action 258 (ZDoom)
//
//==============================================================================
function Old_Floor_LowerToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERFLOORTOLOWESTCEILING');
end;

//==============================================================================
// Old_Floor_LowerToLowest
//
// Action 21
//
//==============================================================================
function Old_Floor_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERFLOORTOLOWEST');
end;

//==============================================================================
// Old_Floor_LowerToNearest
//
// Action 22
//
//==============================================================================
function Old_Floor_LowerToNearest(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERFLOOR');
end;

//==============================================================================
// Old_Floor_MoveToValue
//
// Action 37 (ZDoom)
//
//==============================================================================
function Old_Floor_MoveToValue(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  PSmallInt(@LArgs[2])^ := AHeight;
  LArgs[4] := ANeg;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_MOVETOVALUE');
end;

//==============================================================================
// Old_Floor_MoveToValueTimes8
//
// Action 68
//
//==============================================================================
function Old_Floor_MoveToValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANeg: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  LArgs[3] := ANeg;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_MOVETOVALUETIMES8');
end;

//==============================================================================
// Old_Floor_RaiseAndCrushDoom
//
// Action 99 (ZDoom)
//
//==============================================================================
function Old_Floor_RaiseAndCrushDoom(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ACrush;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISEFLOORCRUSHDOOM');
end;

//==============================================================================
// Old_Floor_RaiseAndCrush
//
// Action 28
//
//==============================================================================
function Old_Floor_RaiseAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ACrush;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISEFLOORCRUSH');
end;

//==============================================================================
// Old_Floor_RaiseByTexture
//
// Action 240 (ZDoom)
//
//==============================================================================
function Old_Floor_RaiseByTexture(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISETOTEXTURE');
end;

//==============================================================================
// Old_Floor_RaiseByValue
//
// Action 23
//
//==============================================================================
function Old_Floor_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISEFLOORBYVALUE');
end;

//==============================================================================
// Old_Floor_RaiseByValueTimes8
//
// Action 35
//
//==============================================================================
function Old_Floor_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISEFLOORBYVALUETIMES8');
end;

//==============================================================================
// Old_Floor_RaiseInstant
//
// Action 67
//
//==============================================================================
function Old_Floor_RaiseInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISETIMES8INSTANT');
end;

//==============================================================================
// Old_Floor_LowerInstant
//
// Action 66
//
//==============================================================================
function Old_Floor_LowerInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_LOWERTIMES8INSTANT');
end;

//==============================================================================
// Old_Floor_RaiseToCeilingNoChange
//
// Action 259 (ZDoom) without the change
//
//==============================================================================
function Old_Floor_RaiseToCeilingNoChange(const ATag: integer; const ASpeed: integer; const ACrush: integer; const AGap: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ACrush;
  LArgs[3] := AGap;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISETOCEILING');
end;

//==============================================================================
// Old_Floor_RaiseToHighest
//
// Action 24
//
//==============================================================================
function Old_Floor_RaiseToHighest(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISEFLOOR');
end;

//==============================================================================
// Old_Floor_RaiseToLowestCeiling
//
// Action 238 (ZDoom)
//
//==============================================================================
function Old_Floor_RaiseToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISETOLOWESTCEILING');
end;

//==============================================================================
// Old_Floor_RaiseToNearest
//
// Action 25
//
//==============================================================================
function Old_Floor_RaiseToNearest(const ATag: integer; const ASpeed: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_RAISEFLOORTONEAREST');
end;

//==============================================================================
// Old_Floor_ToCeilingInstantNoChange
//
// Action 260 (ZDoom) without the change
//
//==============================================================================
function Old_Floor_ToCeilingInstantNoChange(const ATag: integer; const ACrush: integer; const AGap: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := 0;
  LArgs[2] := ACrush;
  LArgs[3] := AGap;
  result := EVH_DoFloor(nil, @LArgs, 'FLEV_FLOORTOCEILINGINSTANT');
end;

//==============================================================================
// Old_Floor_Waggle
//
// Action 138
//
//==============================================================================
function Old_Floor_Waggle(const ATag: integer; const AAmp: integer; const AFreq: integer; const AOffset: integer; const ATime: integer): boolean;
begin
  result := EVH_StartFloorWaggle(ATag, AAmp, AFreq, AOffset, ATime);
end;

//==============================================================================
// Old_Light_ChangeToValue
//
// Action 112
//
//==============================================================================
function Old_Light_ChangeToValue(const ATag: integer; const AValue: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AValue;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_CHANGETOVALUE');
end;

//==============================================================================
// Old_Light_Fade
//
// Action 113
//
//==============================================================================
function Old_Light_Fade(const ATag: integer; const AValue: integer; const ATics: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AValue;
  LArgs[2] := ATics;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_FADE');
end;

//==============================================================================
// Old_Light_Flicker
//
// Action 115
//
//==============================================================================
function Old_Light_Flicker(const ATag: integer; const AUpper: integer; const ALower: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AUpper;
  LArgs[2] := ALower;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_FLICKER');
end;

//==============================================================================
// Old_Light_ForceLightning
//
// Action 109
//
//==============================================================================
function Old_Light_ForceLightning: boolean;
begin
  P_ForceLightning(0);
  result := true;
end;

//==============================================================================
// Old_Light_ForceLightningTics
//
// Action 109
//
//==============================================================================
function Old_Light_ForceLightningTics(const ATics: integer): boolean;
begin
  P_ForceLightning(ATics);
  result := true;
end;

//==============================================================================
// Old_Light_Glow
//
// Action 114
//
//==============================================================================
function Old_Light_Glow(const ATag: integer; const AUpper: integer; const ALower: integer; const ATics: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AUpper;
  LArgs[2] := ALower;
  LArgs[3] := ATics;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_GLOW');
end;

//==============================================================================
// Old_Light_LowerByValue
//
// Action 111
//
//==============================================================================
function Old_Light_LowerByValue(const ATag: integer; const AValue: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AValue;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_LOWERBYVALUE');
end;

//==============================================================================
// Old_Light_MaxNeighbor
//
// Action 234 (ZDoom)
//
//==============================================================================
function Old_Light_MaxNeighbor(const ATag: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_MAXNEIGHTBOR');
end;

//==============================================================================
// Old_Light_MinNeighbor
//
// Action 233 (ZDoom)
//
//==============================================================================
function Old_Light_MinNeighbor(const ATag: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_MINNEIGHTBOR');
end;

//==============================================================================
// Old_Light_RaiseByValue
//
// Action 110
//
//==============================================================================
function Old_Light_RaiseByValue(const ATag: integer; const AValue: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_RAISEBYVALUE');
end;

//==============================================================================
// Old_Light_Strobe
//
// Action 116
//
//==============================================================================
function Old_Light_Strobe(const ATag: integer; const AUpper: integer; const ALower: integer; const AUtics: integer; const ALtics: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AUpper;
  LArgs[2] := ALower;
  LArgs[3] := AUtics;
  LArgs[4] := ALtics;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_STROBE');
end;

//==============================================================================
// Old_Light_StrobeDoom
//
// Action 232 (ZDoom)
//
//==============================================================================
function Old_Light_StrobeDoom(const ATag: integer; const AUtics: integer; const ALtics: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := AUtics;
  LArgs[2] := ALtics;
  result := EVH_SpawnLight(nil, @LArgs, 'LITE_STROBEDOOM');
end;

//==============================================================================
// Old_Pillar_BuildAndCrush
//
// Action 94
//
//==============================================================================
function Old_Pillar_BuildAndCrush(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_BuildPillar(nil, @LArgs, true);
end;

//==============================================================================
// Old_Pillar_Build
//
// Action 29
//
//==============================================================================
function Old_Pillar_Build(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AHeight;
  result := EVH_BuildPillar(nil, @LArgs, false);
end;

//==============================================================================
// Old_Pillar_Open
//
// Action 30
//
//==============================================================================
function Old_Pillar_Open(const ATag: integer; const ASpeed: integer; const AFdist: integer; const ACdist: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := AFdist;
  LArgs[3] := ACdist;
  result := EVH_OpenPillar(nil, @LArgs);
end;

//==============================================================================
// Old_Plat_DownByValue
//
// Action 63
//
//==============================================================================
function Old_Plat_DownByValue(const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  LArgs[3] := AHeight;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_DOWNBYVALUEWAITUPSTAY', 0);
end;

//==============================================================================
// Old_Plat_DownWaitUpStay
//
// Action 62
//
//==============================================================================
function Old_Plat_DownWaitUpStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_DOWNWAITUPSTAY', 0);
end;

//==============================================================================
// Old_Plat_DownWaitUpStayLip
//
// Action 206 (ZDoom)
//
//==============================================================================
function Old_Plat_DownWaitUpStayLip(const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  LArgs[3] := ALip;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_DOWNWAITUPSTAYLIP', 0);
end;

//==============================================================================
// Old_Plat_PerpetualRaise
//
// Action 60
//
//==============================================================================
function Old_Plat_PerpetualRaise(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_PERPETUALRAISE', 0);
end;

//==============================================================================
// Old_Plat_PerpetualRaiseLip
//
// Action 207 (ZDoom)
//
//==============================================================================
function Old_Plat_PerpetualRaiseLip(const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  LArgs[3] := ALip;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_PERPETUALRAISELIP', 0);
end;

//==============================================================================
// Old_Plat_UpByValue
//
// Action 65
//
//==============================================================================
function Old_Plat_UpByValue(const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  LArgs[3] := AHeight;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_UPBYVALUEWAITDOWNSTAY', 0);
end;

//==============================================================================
// Old_Plat_UpNearestWaitDownStay 
//
// Action 172 (ZDoom)
//
//==============================================================================
function Old_Plat_UpNearestWaitDownStay (const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_UPNEARESTWAITDOWNSTAY', 0);
end;

//==============================================================================
// Old_Plat_UpWaitDownStay
//
// Action 64
//
//==============================================================================
function Old_Plat_UpWaitDownStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := ATag;
  LArgs[1] := ASpeed;
  LArgs[2] := ADelay;
  result := EVH_DoPlat(nil, @LArgs, 'PLAT_UPWAITDOWNSTAY', 0);
end;

//==============================================================================
// Old_Polyobj_DoorSlide
//
// Action 8
//
//==============================================================================
function Old_Polyobj_DoorSlide(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  LArgs[3] := ADist;
  LArgs[4] := ADelay;
  result := EVH_OpenPolyDoor(nil, @LArgs, 'PODOOR_SLIDE');
end;

//==============================================================================
// Old_Polyobj_DoorSwing
//
// Action 7
//
//==============================================================================
function Old_Polyobj_DoorSwing(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADelay: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := Abs(ASpeed);
  LArgs[2] := AAngle;
  LArgs[3] := ADelay;
  if ASpeed < 0 then
    LArgs[4] := 1;
  result := EVH_OpenPolyDoor(nil, @LArgs, 'PODOOR_SWING');
end;

//==============================================================================
// Old_Polyobj_Move
//
// Action 4
//
//==============================================================================
function Old_Polyobj_Move(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  LArgs[3] := ADist;
  result := EVH_MovePoly(nil, @LArgs, false, false);
end;

//==============================================================================
// Old_Polyobj_MoveTimes8
//
// Action 6
//
//==============================================================================
function Old_Polyobj_MoveTimes8(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  LArgs[3] := ADist;
  result := EVH_MovePoly(nil, @LArgs, true, false);
end;

//==============================================================================
// Old_Polyobj_OR_Move
//
// Action 92
//
//==============================================================================
function Old_Polyobj_OR_Move(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  LArgs[3] := ADist;
  result := EVH_MovePoly(nil, @LArgs, false, true);
end;

//==============================================================================
// Old_Polyobj_OR_MoveTimes8
//
// Action 93
//
//==============================================================================
function Old_Polyobj_OR_MoveTimes8(const APo: integer; const ASpeed: integer; const AAngle: integer; const ADist: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  LArgs[3] := ADist;
  result := EVH_MovePoly(nil, @LArgs, true, true);
end;

//==============================================================================
// Old_Polyobj_OR_RotateLeft
//
// Action 90
//
//==============================================================================
function Old_Polyobj_OR_RotateLeft(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  result := EVH_RotatePoly(nil, @LArgs, 1, true);
end;

//==============================================================================
// Old_Polyobj_OR_RotateRight
//
// Action 91
//
//==============================================================================
function Old_Polyobj_OR_RotateRight(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  result := EVH_RotatePoly(nil, @LArgs, -1, true);
end;

//==============================================================================
// Old_Polyobj_RotateLeft
//
// Action 2
//
//==============================================================================
function Old_Polyobj_RotateLeft(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  result := EVH_RotatePoly(nil, @LArgs, 1, false);
end;

//==============================================================================
// Old_Polyobj_RotateRight
//
// Action 3
//
//==============================================================================
function Old_Polyobj_RotateRight(const APo: integer; const ASpeed: integer; const AAngle: integer): boolean;
var
  LArgs: argsbuffer_t;
begin
  ClearArgs(@LArgs);
  LArgs[0] := APo;
  LArgs[1] := ASpeed;
  LArgs[2] := AAngle;
  result := EVH_RotatePoly(nil, @LArgs, -1, false);
end;

end.
