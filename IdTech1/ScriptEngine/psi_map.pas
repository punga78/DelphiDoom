//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Pascal Script RTL - Map interaction
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit psi_map;
{$I Doom32.inc}

interface

uses
  DelphiDoom.ScriptHost.SectorSpecials.Functions.Intf;

//==============================================================================
//
// PS_ConfigureSectorSpecials
//
//==============================================================================
procedure PS_ConfigureSectorSpecials(const AFunctions: IScriptSectorSpecialFunctions);

//==============================================================================
// PS_Ceiling_CrushAndRaise
//
// Action 42
//
//==============================================================================
function PS_Ceiling_CrushAndRaise(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;

//==============================================================================
// PS_Ceiling_CrushRaiseAndStay
//
// Action 45
//
//==============================================================================
function PS_Ceiling_CrushRaiseAndStay(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;

//==============================================================================
// PS_Ceiling_CrushStop
//
// Action 44
//
//==============================================================================
function PS_Ceiling_CrushStop(const ATag: integer): boolean;

//==============================================================================
// PS_Ceiling_LowerAndCrush
//
// Action 43
//
//==============================================================================
function PS_Ceiling_LowerAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;

//==============================================================================
// PS_Ceiling_LowerByValue
//
// Action 40
//
//==============================================================================
function PS_Ceiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Ceiling_LowerByValueTimes8
//
// Action 199 (ZDoom)
//
//==============================================================================
function PS_Ceiling_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Ceiling_LowerToFloor
//
// Action 254 (ZDoom)
//
//==============================================================================
function PS_Ceiling_LowerToFloor(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Ceiling_LowerToHighestFloor
//
// Action 192 (ZDoom)
//
//==============================================================================
function PS_Ceiling_LowerToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Ceiling_LowerToLowest
//
// Action 253 (ZDoom)
//
//==============================================================================
function PS_Ceiling_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Ceiling_MoveToValueAndCrush
//
// Action 280 (ZDoom)
//
//==============================================================================
function PS_Ceiling_MoveToValueAndCrush(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ACrush: integer): boolean;

//==============================================================================
// PS_Ceiling_MoveToValue
//
// Action 47 (ZDoom)
//
//==============================================================================
function PS_Ceiling_MoveToValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;

//==============================================================================
// PS_Ceiling_MoveToValueTimes8
//
// Action 69
//
//==============================================================================
function PS_Ceiling_MoveToValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;

//==============================================================================
// PS_Ceiling_RaiseByValue
//
// Action 41
//
//==============================================================================
function PS_Ceiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Ceiling_RaiseByValueTimes8
//
// Action 198 (ZDoom)
//
//==============================================================================
function PS_Ceiling_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Ceiling_RaiseToHighestFloor
//
// Action 266 (ZDoom)
//
//==============================================================================
function PS_Ceiling_RaiseToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Door_Close
//
// Action 10
//
//==============================================================================
function PS_Door_Close(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Door_CloseWaitOpen
//
// Action 249 (ZDoom)
//
//==============================================================================
function PS_Door_CloseWaitOpen(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;

//==============================================================================
// PS_Door_Open
//
// Action 11
//
//==============================================================================
function PS_Door_Open(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Door_Raise
//
// Action 12
//
//==============================================================================
function PS_Door_Raise(const ATag: integer; const ASpeed: integer; ADelay: integer): boolean;

//==============================================================================
// PS_FloorAndCeiling_LowerByValue
//
// Action 95
//
//==============================================================================
function PS_FloorAndCeiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_FloorAndCeiling_LowerRaise
//
// Action 251 (ZDoom)
//
//==============================================================================
function PS_FloorAndCeiling_LowerRaise(const ATag: integer; const AFloorSpeed, ACeilingSpeed: integer): boolean;

//==============================================================================
// PS_FloorAndCeiling_RaiseByValue
//
// Action 96
//
//==============================================================================
function PS_FloorAndCeiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_CrushStop
//
// Action 46
//
//==============================================================================
function PS_Floor_CrushStop(const ATag: integer): boolean;

//==============================================================================
// PS_Floor_LowerByValue
//
// Action 20
//
//==============================================================================
function PS_Floor_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_LowerByValueTimes8
//
// Action 36
//
//==============================================================================
function PS_Floor_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_LowerToHighest
//
// Action 242 (ZDoom)
//
//==============================================================================
function PS_Floor_LowerToHighest(const ATag: integer; const ASpeed: integer; const AAdjust: integer): boolean;

//==============================================================================
// PS_Floor_LowerToLowestCeiling
//
// Action 258 (ZDoom)
//
//==============================================================================
function PS_Floor_LowerToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_LowerToLowest
//
// Action 21
//
//==============================================================================
function PS_Floor_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_LowerToNearest
//
// Action 22
//
//==============================================================================
function PS_Floor_LowerToNearest(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_MoveToValue
//
// Action 37 (ZDoom)
//
//==============================================================================
function PS_Floor_MoveToValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;

//==============================================================================
// PS_Floor_MoveToValueTimes8
//
// Action 68
//
//==============================================================================
function PS_Floor_MoveToValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;

//==============================================================================
// PS_Floor_RaiseAndCrushDoom
//
// Action 99 (ZDoom)
//
//==============================================================================
function PS_Floor_RaiseAndCrushDoom(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;

//==============================================================================
// PS_Floor_RaiseAndCrush
//
// Action 28
//
//==============================================================================
function PS_Floor_RaiseAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;

//==============================================================================
// PS_Floor_RaiseByTexture
//
// Action 240 (ZDoom)
//
//==============================================================================
function PS_Floor_RaiseByTexture(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_RaiseByValue
//
// Action 23
//
//==============================================================================
function PS_Floor_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_RaiseByValueTimes8
//
// Action 35
//
//==============================================================================
function PS_Floor_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_RaiseInstant
//
// Action 67
//
//==============================================================================
function PS_Floor_RaiseInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_LowerInstant
//
// Action 66
//
//==============================================================================
function PS_Floor_LowerInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Floor_RaiseToCeilingNoChange
//
// Action 259 (ZDoom) without the change
//
//==============================================================================
function PS_Floor_RaiseToCeilingNoChange(
  const ATag: integer; const ASpeed: integer; const ACrush: integer; const AGap: integer): boolean;

//==============================================================================
// PS_Floor_RaiseToHighest
//
// Action 24
//
//==============================================================================
function PS_Floor_RaiseToHighest(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_RaiseToLowestCeiling
//
// Action 238 (ZDoom)
//
//==============================================================================
function PS_Floor_RaiseToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_RaiseToNearest
//
// Action 25
//
//==============================================================================
function PS_Floor_RaiseToNearest(const ATag: integer; const ASpeed: integer): boolean;

//==============================================================================
// PS_Floor_ToCeilingInstantNoChange
//
// Action 260 (ZDoom) without the change
//
//==============================================================================
function PS_Floor_ToCeilingInstantNoChange(const ATag: integer; const ACrush: integer; const AGap: integer): boolean;

//==============================================================================
// PS_Floor_Waggle
//
// Action 138
//
//==============================================================================
function PS_Floor_Waggle(
  const ATag: integer; const AAmplitude: integer; const AFrequency: integer; const AOffset: integer;
  const ATime: integer): boolean;

//==============================================================================
// PS_Light_ChangeToValue
//
// Action 112
//
//==============================================================================
function PS_Light_ChangeToValue(const ATag: integer; const AValue: integer): boolean;

//==============================================================================
// PS_Light_Fade
//
// Action 113
//
//==============================================================================
function PS_Light_Fade(const ATag: integer; const AValue: integer; const ATics: integer): boolean;

//==============================================================================
// PS_Light_Flicker
//
// Action 115
//
//==============================================================================
function PS_Light_Flicker(const ATag: integer; const AUpper: integer; const ALower: integer): boolean;

//==============================================================================
// PS_Light_ForceLightning
//
// Action 109
//
//==============================================================================
function PS_Light_ForceLightning: boolean;

//==============================================================================
// PS_Light_ForceLightningTics
//
// Action 109
//
//==============================================================================
function PS_Light_ForceLightningTics(const ATics: integer): boolean;

//==============================================================================
// PS_Light_Glow
//
// Action 114
//
//==============================================================================
function PS_Light_Glow(
  const ATag: integer; const AUpper: integer; const ALower: integer; const ATics: integer): boolean;

//==============================================================================
// PS_Light_LowerByValue
//
// Action 111
//
//==============================================================================
function PS_Light_LowerByValue(const ATag: integer; const AValue: integer): boolean;

//==============================================================================
// PS_Light_MaxNeighbor
//
// Action 234 (ZDoom)
//
//==============================================================================
function PS_Light_MaxNeighbor(const ATag: integer): boolean;

//==============================================================================
// PS_Light_MinNeighbor
//
// Action 233 (ZDoom)
//
//==============================================================================
function PS_Light_MinNeighbor(const ATag: integer): boolean;

//==============================================================================
// PS_Light_RaiseByValue
//
// Action 110
//
//==============================================================================
function PS_Light_RaiseByValue(const ATag: integer; const AValue: integer): boolean;

//==============================================================================
// PS_Light_Strobe
//
// Action 116
//
//==============================================================================
function PS_Light_Strobe(
  const ATag: integer; const AUpper: integer; const ALower: integer; const AUpperTics: integer;
  const ALowerTics: integer): boolean;

//==============================================================================
// PS_Light_StrobeDoom
//
// Action 232 (ZDoom)
//
//==============================================================================
function PS_Light_StrobeDoom(const ATag: integer; const AUpperTics: integer; const ALowerTics: integer): boolean;

//==============================================================================
// PS_Pillar_BuildAndCrush
//
// Action 94
//
//==============================================================================
function PS_Pillar_BuildAndCrush(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Pillar_Build
//
// Action 29
//
//==============================================================================
function PS_Pillar_Build(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Pillar_Open
//
// Action 30
//
//==============================================================================
function PS_Pillar_Open(
  const ATag: integer; const ASpeed: integer; const AFloorDistance: integer; const ACeilingDistance: integer): boolean;

//==============================================================================
// PS_Plat_DownByValue
//
// Action 63
//
//==============================================================================
function PS_Plat_DownByValue(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Plat_DownWaitUpStay
//
// Action 62
//
//==============================================================================
function PS_Plat_DownWaitUpStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;

//==============================================================================
// PS_Plat_DownWaitUpStayLip
//
// Action 206 (ZDoom)
//
//==============================================================================
function PS_Plat_DownWaitUpStayLip(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;

//==============================================================================
// PS_Plat_PerpetualRaise
//
// Action 60
//
//==============================================================================
function PS_Plat_PerpetualRaise(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;

//==============================================================================
// PS_Plat_PerpetualRaiseLip
//
// Action 207 (ZDoom)
//
//==============================================================================
function PS_Plat_PerpetualRaiseLip(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;

//==============================================================================
// PS_Plat_UpByValue
//
// Action 65
//
//==============================================================================
function PS_Plat_UpByValue(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;

//==============================================================================
// PS_Plat_UpNearestWaitDownStay 
//
// Action 172 (ZDoom)
//
//==============================================================================
function PS_Plat_UpNearestWaitDownStay (const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;

//==============================================================================
// PS_Plat_UpWaitDownStay
//
// Action 64
//
//==============================================================================
function PS_Plat_UpWaitDownStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;

//==============================================================================
// PS_Polyobj_DoorSlide
//
// Action 8
//
//==============================================================================
function PS_Polyobj_DoorSlide(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer;
  const ADelay: integer): boolean;

//==============================================================================
// PS_Polyobj_DoorSwing
//
// Action 7
//
//==============================================================================
function PS_Polyobj_DoorSwing(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADelay: integer): boolean;

//==============================================================================
// PS_Polyobj_Move
//
// Action 4
//
//==============================================================================
function PS_Polyobj_Move(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;

//==============================================================================
// PS_Polyobj_MoveTimes8
//
// Action 6
//
//==============================================================================
function PS_Polyobj_MoveTimes8(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;

//==============================================================================
// PS_Polyobj_OR_Move
//
// Action 92
//
//==============================================================================
function PS_Polyobj_OR_Move(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;

//==============================================================================
// PS_Polyobj_OR_MoveTimes8
//
// Action 93
//
//==============================================================================
function PS_Polyobj_OR_MoveTimes8(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;

//==============================================================================
// PS_Polyobj_OR_RotateLeft
//
// Action 90
//
//==============================================================================
function PS_Polyobj_OR_RotateLeft(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;

//==============================================================================
// PS_Polyobj_OR_RotateRight
//
// Action 91
//
//==============================================================================
function PS_Polyobj_OR_RotateRight(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;

//==============================================================================
// PS_Polyobj_RotateLeft
//
// Action 2
//
//==============================================================================
function PS_Polyobj_RotateLeft(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;

//==============================================================================
// PS_Polyobj_RotateRight
//
// Action 3
//
//==============================================================================
function PS_Polyobj_RotateRight(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;

type
  /// <summary>
  ///   The sector special functions of the unit PS_GAME, as static methods with the names of the old free routines
  ///   (issue #266): each one forwards to IScriptSectorSpecialFunctions. The old names stay in the interface as one line
  ///   delegates, because the table of PS_GAME takes their address
  /// </summary>
  TScriptMapImports = class sealed
  strict private
    class function PS_SectorSpecials: IScriptSectorSpecialFunctions; static;
  public
    /// <summary>Gives the sector special functions (composition root)</summary>
    class procedure PS_ConfigureSectorSpecials(const AFunctions: IScriptSectorSpecialFunctions); static;
    /// <summary>Script function Ceiling_CrushAndRaise, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_CrushAndRaise(
      const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean; static;
    /// <summary>Script function Ceiling_CrushRaiseAndStay, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_CrushRaiseAndStay(
      const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean; static;
    /// <summary>Script function Ceiling_CrushStop, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_CrushStop(const ATag: integer): boolean; static;
    /// <summary>Script function Ceiling_LowerAndCrush, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_LowerAndCrush(
      const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean; static;
    /// <summary>Script function Ceiling_LowerByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_LowerByValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Ceiling_LowerByValueTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_LowerByValueTimes8(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Ceiling_LowerToFloor, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_LowerToFloor(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Ceiling_LowerToHighestFloor, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_LowerToHighestFloor(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Ceiling_LowerToLowest, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Ceiling_MoveToValueAndCrush, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_MoveToValueAndCrush(
      const ATag: integer; const ASpeed: integer; const AHeight: integer; const ACrush: integer): boolean; static;
    /// <summary>Script function Ceiling_MoveToValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_MoveToValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean; static;
    /// <summary>Script function Ceiling_MoveToValueTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_MoveToValueTimes8(
      const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean; static;
    /// <summary>Script function Ceiling_RaiseByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_RaiseByValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Ceiling_RaiseByValueTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_RaiseByValueTimes8(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Ceiling_RaiseToHighestFloor, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Ceiling_RaiseToHighestFloor(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Door_Close, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Door_Close(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Door_CloseWaitOpen, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Door_CloseWaitOpen(
      const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean; static;
    /// <summary>Script function Door_Open, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Door_Open(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Door_Raise, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Door_Raise(const ATag: integer; const ASpeed: integer; ADelay: integer): boolean; static;
    /// <summary>Script function FloorAndCeiling_LowerByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_FloorAndCeiling_LowerByValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function FloorAndCeiling_LowerRaise, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_FloorAndCeiling_LowerRaise(
      const ATag: integer; const AFloorSpeed, ACeilingSpeed: integer): boolean; static;
    /// <summary>Script function FloorAndCeiling_RaiseByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_FloorAndCeiling_RaiseByValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_CrushStop, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_CrushStop(const ATag: integer): boolean; static;
    /// <summary>Script function Floor_LowerByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerByValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_LowerByValueTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerByValueTimes8(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_LowerToHighest, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerToHighest(
      const ATag: integer; const ASpeed: integer; const AAdjust: integer): boolean; static;
    /// <summary>Script function Floor_LowerToLowestCeiling, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_LowerToLowest, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_LowerToNearest, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerToNearest(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_MoveToValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_MoveToValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean; static;
    /// <summary>Script function Floor_MoveToValueTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_MoveToValueTimes8(
      const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean; static;
    /// <summary>Script function Floor_RaiseAndCrushDoom, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseAndCrushDoom(
      const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean; static;
    /// <summary>Script function Floor_RaiseAndCrush, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseAndCrush(
      const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean; static;
    /// <summary>Script function Floor_RaiseByTexture, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseByTexture(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_RaiseByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseByValue(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_RaiseByValueTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseByValueTimes8(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_RaiseInstant, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseInstant(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_LowerInstant, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_LowerInstant(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Floor_RaiseToCeilingNoChange, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseToCeilingNoChange(
      const ATag: integer; const ASpeed: integer; const ACrush: integer; const AGap: integer): boolean; static;
    /// <summary>Script function Floor_RaiseToHighest, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseToHighest(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_RaiseToLowestCeiling, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_RaiseToNearest, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_RaiseToNearest(const ATag: integer; const ASpeed: integer): boolean; static;
    /// <summary>Script function Floor_ToCeilingInstantNoChange, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_ToCeilingInstantNoChange(
      const ATag: integer; const ACrush: integer; const AGap: integer): boolean; static;
    /// <summary>Script function Floor_Waggle, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Floor_Waggle(
      const ATag: integer; const AAmplitude: integer; const AFrequency: integer; const AOffset: integer;
      const ATime: integer): boolean; static;
    /// <summary>Script function Light_ChangeToValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_ChangeToValue(const ATag: integer; const AValue: integer): boolean; static;
    /// <summary>Script function Light_Fade, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_Fade(const ATag: integer; const AValue: integer; const ATics: integer): boolean; static;
    /// <summary>Script function Light_Flicker, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_Flicker(const ATag: integer; const AUpper: integer; const ALower: integer): boolean; static;
    /// <summary>Script function Light_ForceLightning, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_ForceLightning: boolean; static;
    /// <summary>Script function Light_ForceLightningTics, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_ForceLightningTics(const ATics: integer): boolean; static;
    /// <summary>Script function Light_Glow, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_Glow(
      const ATag: integer; const AUpper: integer; const ALower: integer; const ATics: integer): boolean; static;
    /// <summary>Script function Light_LowerByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_LowerByValue(const ATag: integer; const AValue: integer): boolean; static;
    /// <summary>Script function Light_MaxNeighbor, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_MaxNeighbor(const ATag: integer): boolean; static;
    /// <summary>Script function Light_MinNeighbor, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_MinNeighbor(const ATag: integer): boolean; static;
    /// <summary>Script function Light_RaiseByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_RaiseByValue(const ATag: integer; const AValue: integer): boolean; static;
    /// <summary>Script function Light_Strobe, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_Strobe(
      const ATag: integer; const AUpper: integer; const ALower: integer; const AUpperTics: integer;
      const ALowerTics: integer): boolean; static;
    /// <summary>Script function Light_StrobeDoom, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Light_StrobeDoom(
      const ATag: integer; const AUpperTics: integer; const ALowerTics: integer): boolean; static;
    /// <summary>Script function Pillar_BuildAndCrush, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Pillar_BuildAndCrush(
      const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Pillar_Build, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Pillar_Build(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Pillar_Open, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Pillar_Open(
      const ATag: integer; const ASpeed: integer; const AFloorDistance: integer; const ACeilingDistance: integer):
      boolean; static;
    /// <summary>Script function Plat_DownByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_DownByValue(
      const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Plat_DownWaitUpStay, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_DownWaitUpStay(
      const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean; static;
    /// <summary>Script function Plat_DownWaitUpStayLip, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_DownWaitUpStayLip(
      const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean; static;
    /// <summary>Script function Plat_PerpetualRaise, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_PerpetualRaise(
      const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean; static;
    /// <summary>Script function Plat_PerpetualRaiseLip, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_PerpetualRaiseLip(
      const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean; static;
    /// <summary>Script function Plat_UpByValue, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_UpByValue(
      const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean; static;
    /// <summary>Script function Plat_UpNearestWaitDownStay, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_UpNearestWaitDownStay (
      const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean; static;
    /// <summary>Script function Plat_UpWaitDownStay, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Plat_UpWaitDownStay(
      const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean; static;
    /// <summary>Script function Polyobj_DoorSlide, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_DoorSlide(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer;
      const ADelay: integer): boolean; static;
    /// <summary>Script function Polyobj_DoorSwing, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_DoorSwing(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADelay: integer): boolean; static;
    /// <summary>Script function Polyobj_Move, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_Move(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer):
      boolean; static;
    /// <summary>Script function Polyobj_MoveTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_MoveTimes8(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer):
      boolean; static;
    /// <summary>Script function Polyobj_OR_Move, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_OR_Move(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer):
      boolean; static;
    /// <summary>Script function Polyobj_OR_MoveTimes8, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_OR_MoveTimes8(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer):
      boolean; static;
    /// <summary>Script function Polyobj_OR_RotateLeft, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_OR_RotateLeft(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean; static;
    /// <summary>Script function Polyobj_OR_RotateRight, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_OR_RotateRight(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean; static;
    /// <summary>Script function Polyobj_RotateLeft, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_RotateLeft(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean; static;
    /// <summary>Script function Polyobj_RotateRight, forwarded to IScriptSectorSpecialFunctions</summary>
    class function PS_Polyobj_RotateRight(
      const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean; static;
  end;

implementation

uses
  i_system;

var
  // given by the composition root
  ps_sectorspecials_ref: IScriptSectorSpecialFunctions = nil;

//==============================================================================
//
// PS_ConfigureSectorSpecials
//
//==============================================================================
class procedure TScriptMapImports.PS_ConfigureSectorSpecials(const AFunctions: IScriptSectorSpecialFunctions);
begin
  ps_sectorspecials_ref := AFunctions;
end;

procedure PS_ConfigureSectorSpecials(const AFunctions: IScriptSectorSpecialFunctions);
begin
  TScriptMapImports.PS_ConfigureSectorSpecials(AFunctions);
end;

//==============================================================================
//
// TScriptMapImports.PS_SectorSpecials
//
//==============================================================================
class function TScriptMapImports.PS_SectorSpecials: IScriptSectorSpecialFunctions;
begin
  if not Assigned(ps_sectorspecials_ref) then
    I_Error('PS_ConfigureSectorSpecials() was not called: the specials of the sectors are missing');
  result := ps_sectorspecials_ref;
end;

//==============================================================================
//
// PS_Ceiling_CrushAndRaise
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_CrushAndRaise(
  const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.CrushAndRaise(ATag, ASpeed, ACrush);
end;

function PS_Ceiling_CrushAndRaise(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_CrushAndRaise(ATag, ASpeed, ACrush);
end;

//==============================================================================
//
// PS_Ceiling_CrushRaiseAndStay
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_CrushRaiseAndStay(
  const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.CrushRaiseAndStay(ATag, ASpeed, ACrush);
end;

function PS_Ceiling_CrushRaiseAndStay(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_CrushRaiseAndStay(ATag, ASpeed, ACrush);
end;

//==============================================================================
//
// PS_Ceiling_CrushStop
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_CrushStop(const ATag: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.CrushStop(ATag);
end;

function PS_Ceiling_CrushStop(const ATag: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_CrushStop(ATag);
end;

//==============================================================================
//
// PS_Ceiling_LowerAndCrush
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_LowerAndCrush(
  const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.LowerAndCrush(ATag, ASpeed, ACrush);
end;

function PS_Ceiling_LowerAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_LowerAndCrush(ATag, ASpeed, ACrush);
end;

//==============================================================================
//
// PS_Ceiling_LowerByValue
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_LowerByValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.LowerByValue(ATag, ASpeed, AHeight);
end;

function PS_Ceiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_LowerByValue(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Ceiling_LowerByValueTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_LowerByValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.LowerByValueTimes8(ATag, ASpeed, AHeight);
end;

function PS_Ceiling_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_LowerByValueTimes8(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Ceiling_LowerToFloor
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_LowerToFloor(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.LowerToFloor(ATag, ASpeed);
end;

function PS_Ceiling_LowerToFloor(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_LowerToFloor(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Ceiling_LowerToHighestFloor
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_LowerToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.LowerToHighestFloor(ATag, ASpeed);
end;

function PS_Ceiling_LowerToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_LowerToHighestFloor(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Ceiling_LowerToLowest
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.LowerToLowest(ATag, ASpeed);
end;

function PS_Ceiling_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_LowerToLowest(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Ceiling_MoveToValueAndCrush
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_MoveToValueAndCrush(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ACrush: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.MoveToValueAndCrush(ATag, ASpeed, AHeight, ACrush);
end;

function PS_Ceiling_MoveToValueAndCrush(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ACrush: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_MoveToValueAndCrush(ATag, ASpeed, AHeight, ACrush);
end;

//==============================================================================
//
// PS_Ceiling_MoveToValue
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_MoveToValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.MoveToValue(ATag, ASpeed, AHeight, ANegative);
end;

function PS_Ceiling_MoveToValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_MoveToValue(ATag, ASpeed, AHeight, ANegative);
end;

//==============================================================================
//
// PS_Ceiling_MoveToValueTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_MoveToValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.MoveToValueTimes8(ATag, ASpeed, AHeight, ANegative);
end;

function PS_Ceiling_MoveToValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_MoveToValueTimes8(ATag, ASpeed, AHeight, ANegative);
end;

//==============================================================================
//
// PS_Ceiling_RaiseByValue
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_RaiseByValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.RaiseByValue(ATag, ASpeed, AHeight);
end;

function PS_Ceiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_RaiseByValue(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Ceiling_RaiseByValueTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_RaiseByValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.RaiseByValueTimes8(ATag, ASpeed, AHeight);
end;

function PS_Ceiling_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_RaiseByValueTimes8(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Ceiling_RaiseToHighestFloor
//
//==============================================================================
class function TScriptMapImports.PS_Ceiling_RaiseToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Ceilings.RaiseToHighestFloor(ATag, ASpeed);
end;

function PS_Ceiling_RaiseToHighestFloor(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Ceiling_RaiseToHighestFloor(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Door_Close
//
//==============================================================================
class function TScriptMapImports.PS_Door_Close(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Doors.Close(ATag, ASpeed);
end;

function PS_Door_Close(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Door_Close(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Door_CloseWaitOpen
//
//==============================================================================
class function TScriptMapImports.PS_Door_CloseWaitOpen(
  const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Doors.CloseWaitOpen(ATag, ASpeed, ADelay);
end;

function PS_Door_CloseWaitOpen(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Door_CloseWaitOpen(ATag, ASpeed, ADelay);
end;

//==============================================================================
//
// PS_Door_Open
//
//==============================================================================
class function TScriptMapImports.PS_Door_Open(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Doors.Open(ATag, ASpeed);
end;

function PS_Door_Open(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Door_Open(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Door_Raise
//
//==============================================================================
class function TScriptMapImports.PS_Door_Raise(const ATag: integer; const ASpeed: integer; ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Doors.RaiseDoor(ATag, ASpeed, ADelay);
end;

function PS_Door_Raise(const ATag: integer; const ASpeed: integer; ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Door_Raise(ATag, ASpeed, ADelay);
end;

//==============================================================================
//
// PS_FloorAndCeiling_LowerByValue
//
//==============================================================================
class function TScriptMapImports.PS_FloorAndCeiling_LowerByValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.FloorAndCeilingLowerByValue(ATag, ASpeed, AHeight);
end;

function PS_FloorAndCeiling_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_FloorAndCeiling_LowerByValue(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_FloorAndCeiling_LowerRaise
//
//==============================================================================
class function TScriptMapImports.PS_FloorAndCeiling_LowerRaise(
  const ATag: integer; const AFloorSpeed, ACeilingSpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.FloorAndCeilingLowerRaise(ATag, AFloorSpeed, ACeilingSpeed);
end;

function PS_FloorAndCeiling_LowerRaise(const ATag: integer; const AFloorSpeed, ACeilingSpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_FloorAndCeiling_LowerRaise(ATag, AFloorSpeed, ACeilingSpeed);
end;

//==============================================================================
//
// PS_FloorAndCeiling_RaiseByValue
//
//==============================================================================
class function TScriptMapImports.PS_FloorAndCeiling_RaiseByValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.FloorAndCeilingRaiseByValue(ATag, ASpeed, AHeight);
end;

function PS_FloorAndCeiling_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_FloorAndCeiling_RaiseByValue(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_CrushStop
//
//==============================================================================
class function TScriptMapImports.PS_Floor_CrushStop(const ATag: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.CrushStop(ATag);
end;

function PS_Floor_CrushStop(const ATag: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_CrushStop(ATag);
end;

//==============================================================================
//
// PS_Floor_LowerByValue
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerByValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerByValue(ATag, ASpeed, AHeight);
end;

function PS_Floor_LowerByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerByValue(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_LowerByValueTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerByValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerByValueTimes8(ATag, ASpeed, AHeight);
end;

function PS_Floor_LowerByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerByValueTimes8(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_LowerToHighest
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerToHighest(
  const ATag: integer; const ASpeed: integer; const AAdjust: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerToHighest(ATag, ASpeed, AAdjust);
end;

function PS_Floor_LowerToHighest(const ATag: integer; const ASpeed: integer; const AAdjust: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerToHighest(ATag, ASpeed, AAdjust);
end;

//==============================================================================
//
// PS_Floor_LowerToLowestCeiling
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerToLowestCeiling(ATag, ASpeed);
end;

function PS_Floor_LowerToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerToLowestCeiling(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_LowerToLowest
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerToLowest(ATag, ASpeed);
end;

function PS_Floor_LowerToLowest(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerToLowest(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_LowerToNearest
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerToNearest(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerToNearest(ATag, ASpeed);
end;

function PS_Floor_LowerToNearest(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerToNearest(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_MoveToValue
//
//==============================================================================
class function TScriptMapImports.PS_Floor_MoveToValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.MoveToValue(ATag, ASpeed, AHeight, ANegative);
end;

function PS_Floor_MoveToValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_MoveToValue(ATag, ASpeed, AHeight, ANegative);
end;

//==============================================================================
//
// PS_Floor_MoveToValueTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Floor_MoveToValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.MoveToValueTimes8(ATag, ASpeed, AHeight, ANegative);
end;

function PS_Floor_MoveToValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer; const ANegative: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_MoveToValueTimes8(ATag, ASpeed, AHeight, ANegative);
end;

//==============================================================================
//
// PS_Floor_RaiseAndCrushDoom
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseAndCrushDoom(
  const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseAndCrushDoom(ATag, ASpeed, ACrush);
end;

function PS_Floor_RaiseAndCrushDoom(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseAndCrushDoom(ATag, ASpeed, ACrush);
end;

//==============================================================================
//
// PS_Floor_RaiseAndCrush
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseAndCrush(
  const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseAndCrush(ATag, ASpeed, ACrush);
end;

function PS_Floor_RaiseAndCrush(const ATag: integer; const ASpeed: integer; const ACrush: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseAndCrush(ATag, ASpeed, ACrush);
end;

//==============================================================================
//
// PS_Floor_RaiseByTexture
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseByTexture(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseByTexture(ATag, ASpeed);
end;

function PS_Floor_RaiseByTexture(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseByTexture(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_RaiseByValue
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseByValue(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseByValue(ATag, ASpeed, AHeight);
end;

function PS_Floor_RaiseByValue(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseByValue(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_RaiseByValueTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseByValueTimes8(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseByValueTimes8(ATag, ASpeed, AHeight);
end;

function PS_Floor_RaiseByValueTimes8(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseByValueTimes8(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_RaiseInstant
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseInstant(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseInstant(ATag, ASpeed, AHeight);
end;

function PS_Floor_RaiseInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseInstant(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_LowerInstant
//
//==============================================================================
class function TScriptMapImports.PS_Floor_LowerInstant(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.LowerInstant(ATag, ASpeed, AHeight);
end;

function PS_Floor_LowerInstant(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_LowerInstant(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Floor_RaiseToCeilingNoChange
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseToCeilingNoChange(
  const ATag: integer; const ASpeed: integer; const ACrush: integer; const AGap: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseToCeilingNoChange(ATag, ASpeed, ACrush, AGap);
end;

function PS_Floor_RaiseToCeilingNoChange(
  const ATag: integer; const ASpeed: integer; const ACrush: integer; const AGap: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseToCeilingNoChange(ATag, ASpeed, ACrush, AGap);
end;

//==============================================================================
//
// PS_Floor_RaiseToHighest
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseToHighest(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseToHighest(ATag, ASpeed);
end;

function PS_Floor_RaiseToHighest(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseToHighest(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_RaiseToLowestCeiling
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseToLowestCeiling(ATag, ASpeed);
end;

function PS_Floor_RaiseToLowestCeiling(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseToLowestCeiling(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_RaiseToNearest
//
//==============================================================================
class function TScriptMapImports.PS_Floor_RaiseToNearest(const ATag: integer; const ASpeed: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.RaiseToNearest(ATag, ASpeed);
end;

function PS_Floor_RaiseToNearest(const ATag: integer; const ASpeed: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_RaiseToNearest(ATag, ASpeed);
end;

//==============================================================================
//
// PS_Floor_ToCeilingInstantNoChange
//
//==============================================================================
class function TScriptMapImports.PS_Floor_ToCeilingInstantNoChange(
  const ATag: integer; const ACrush: integer; const AGap: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.ToCeilingInstantNoChange(ATag, ACrush, AGap);
end;

function PS_Floor_ToCeilingInstantNoChange(const ATag: integer; const ACrush: integer; const AGap: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_ToCeilingInstantNoChange(ATag, ACrush, AGap);
end;

//==============================================================================
//
// PS_Floor_Waggle
//
//==============================================================================
class function TScriptMapImports.PS_Floor_Waggle(
  const ATag: integer; const AAmplitude: integer; const AFrequency: integer; const AOffset: integer;
  const ATime: integer): boolean;
begin
  result := PS_SectorSpecials.Floors.Waggle(ATag, AAmplitude, AFrequency, AOffset, ATime);
end;

function PS_Floor_Waggle(
  const ATag: integer; const AAmplitude: integer; const AFrequency: integer; const AOffset: integer;
  const ATime: integer): boolean;
begin
  Result := TScriptMapImports.PS_Floor_Waggle(ATag, AAmplitude, AFrequency, AOffset, ATime);
end;

//==============================================================================
//
// PS_Light_ChangeToValue
//
//==============================================================================
class function TScriptMapImports.PS_Light_ChangeToValue(const ATag: integer; const AValue: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.ChangeToValue(ATag, AValue);
end;

function PS_Light_ChangeToValue(const ATag: integer; const AValue: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_ChangeToValue(ATag, AValue);
end;

//==============================================================================
//
// PS_Light_Fade
//
//==============================================================================
class function TScriptMapImports.PS_Light_Fade(
  const ATag: integer; const AValue: integer; const ATics: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.Fade(ATag, AValue, ATics);
end;

function PS_Light_Fade(const ATag: integer; const AValue: integer; const ATics: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_Fade(ATag, AValue, ATics);
end;

//==============================================================================
//
// PS_Light_Flicker
//
//==============================================================================
class function TScriptMapImports.PS_Light_Flicker(
  const ATag: integer; const AUpper: integer; const ALower: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.Flicker(ATag, AUpper, ALower);
end;

function PS_Light_Flicker(const ATag: integer; const AUpper: integer; const ALower: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_Flicker(ATag, AUpper, ALower);
end;

//==============================================================================
//
// PS_Light_ForceLightning
//
//==============================================================================
class function TScriptMapImports.PS_Light_ForceLightning: boolean;
begin
  result := PS_SectorSpecials.Lights.ForceLightning;
end;

function PS_Light_ForceLightning: boolean;
begin
  Result := TScriptMapImports.PS_Light_ForceLightning;
end;

//==============================================================================
//
// PS_Light_ForceLightningTics
//
//==============================================================================
class function TScriptMapImports.PS_Light_ForceLightningTics(const ATics: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.ForceLightningTics(ATics);
end;

function PS_Light_ForceLightningTics(const ATics: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_ForceLightningTics(ATics);
end;

//==============================================================================
//
// PS_Light_Glow
//
//==============================================================================
class function TScriptMapImports.PS_Light_Glow(
  const ATag: integer; const AUpper: integer; const ALower: integer; const ATics: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.Glow(ATag, AUpper, ALower, ATics);
end;

function PS_Light_Glow(
  const ATag: integer; const AUpper: integer; const ALower: integer; const ATics: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_Glow(ATag, AUpper, ALower, ATics);
end;

//==============================================================================
//
// PS_Light_LowerByValue
//
//==============================================================================
class function TScriptMapImports.PS_Light_LowerByValue(const ATag: integer; const AValue: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.LowerByValue(ATag, AValue);
end;

function PS_Light_LowerByValue(const ATag: integer; const AValue: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_LowerByValue(ATag, AValue);
end;

//==============================================================================
//
// PS_Light_MaxNeighbor
//
//==============================================================================
class function TScriptMapImports.PS_Light_MaxNeighbor(const ATag: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.MaxNeighbor(ATag);
end;

function PS_Light_MaxNeighbor(const ATag: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_MaxNeighbor(ATag);
end;

//==============================================================================
//
// PS_Light_MinNeighbor
//
//==============================================================================
class function TScriptMapImports.PS_Light_MinNeighbor(const ATag: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.MinNeighbor(ATag);
end;

function PS_Light_MinNeighbor(const ATag: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_MinNeighbor(ATag);
end;

//==============================================================================
//
// PS_Light_RaiseByValue
//
//==============================================================================
class function TScriptMapImports.PS_Light_RaiseByValue(const ATag: integer; const AValue: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.RaiseByValue(ATag, AValue);
end;

function PS_Light_RaiseByValue(const ATag: integer; const AValue: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_RaiseByValue(ATag, AValue);
end;

//==============================================================================
//
// PS_Light_Strobe
//
//==============================================================================
class function TScriptMapImports.PS_Light_Strobe(
  const ATag: integer; const AUpper: integer; const ALower: integer; const AUpperTics: integer;
  const ALowerTics: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.Strobe(ATag, AUpper, ALower, AUpperTics, ALowerTics);
end;

function PS_Light_Strobe(
  const ATag: integer; const AUpper: integer; const ALower: integer; const AUpperTics: integer;
  const ALowerTics: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_Strobe(ATag, AUpper, ALower, AUpperTics, ALowerTics);
end;

//==============================================================================
//
// PS_Light_StrobeDoom
//
//==============================================================================
class function TScriptMapImports.PS_Light_StrobeDoom(
  const ATag: integer; const AUpperTics: integer; const ALowerTics: integer): boolean;
begin
  result := PS_SectorSpecials.Lights.StrobeDoom(ATag, AUpperTics, ALowerTics);
end;

function PS_Light_StrobeDoom(const ATag: integer; const AUpperTics: integer; const ALowerTics: integer): boolean;
begin
  Result := TScriptMapImports.PS_Light_StrobeDoom(ATag, AUpperTics, ALowerTics);
end;

//==============================================================================
//
// PS_Pillar_BuildAndCrush
//
//==============================================================================
class function TScriptMapImports.PS_Pillar_BuildAndCrush(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Pillars.BuildAndCrush(ATag, ASpeed, AHeight);
end;

function PS_Pillar_BuildAndCrush(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Pillar_BuildAndCrush(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Pillar_Build
//
//==============================================================================
class function TScriptMapImports.PS_Pillar_Build(
  const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Pillars.Build(ATag, ASpeed, AHeight);
end;

function PS_Pillar_Build(const ATag: integer; const ASpeed: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Pillar_Build(ATag, ASpeed, AHeight);
end;

//==============================================================================
//
// PS_Pillar_Open
//
//==============================================================================
class function TScriptMapImports.PS_Pillar_Open(
  const ATag: integer; const ASpeed: integer; const AFloorDistance: integer; const ACeilingDistance: integer): boolean;
begin
  result := PS_SectorSpecials.Pillars.Open(ATag, ASpeed, AFloorDistance, ACeilingDistance);
end;

function PS_Pillar_Open(
  const ATag: integer; const ASpeed: integer; const AFloorDistance: integer; const ACeilingDistance: integer): boolean;
begin
  Result := TScriptMapImports.PS_Pillar_Open(ATag, ASpeed, AFloorDistance, ACeilingDistance);
end;

//==============================================================================
//
// PS_Plat_DownByValue
//
//==============================================================================
class function TScriptMapImports.PS_Plat_DownByValue(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.DownByValue(ATag, ASpeed, ADelay, AHeight);
end;

function PS_Plat_DownByValue(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_DownByValue(ATag, ASpeed, ADelay, AHeight);
end;

//==============================================================================
//
// PS_Plat_DownWaitUpStay
//
//==============================================================================
class function TScriptMapImports.PS_Plat_DownWaitUpStay(
  const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.DownWaitUpStay(ATag, ASpeed, ADelay);
end;

function PS_Plat_DownWaitUpStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_DownWaitUpStay(ATag, ASpeed, ADelay);
end;

//==============================================================================
//
// PS_Plat_DownWaitUpStayLip
//
//==============================================================================
class function TScriptMapImports.PS_Plat_DownWaitUpStayLip(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.DownWaitUpStayLip(ATag, ASpeed, ADelay, ALip);
end;

function PS_Plat_DownWaitUpStayLip(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_DownWaitUpStayLip(ATag, ASpeed, ADelay, ALip);
end;

//==============================================================================
//
// PS_Plat_PerpetualRaise
//
//==============================================================================
class function TScriptMapImports.PS_Plat_PerpetualRaise(
  const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.PerpetualRaise(ATag, ASpeed, ADelay);
end;

function PS_Plat_PerpetualRaise(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_PerpetualRaise(ATag, ASpeed, ADelay);
end;

//==============================================================================
//
// PS_Plat_PerpetualRaiseLip
//
//==============================================================================
class function TScriptMapImports.PS_Plat_PerpetualRaiseLip(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.PerpetualRaiseLip(ATag, ASpeed, ADelay, ALip);
end;

function PS_Plat_PerpetualRaiseLip(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const ALip: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_PerpetualRaiseLip(ATag, ASpeed, ADelay, ALip);
end;

//==============================================================================
//
// PS_Plat_UpByValue
//
//==============================================================================
class function TScriptMapImports.PS_Plat_UpByValue(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.UpByValue(ATag, ASpeed, ADelay, AHeight);
end;

function PS_Plat_UpByValue(
  const ATag: integer; const ASpeed: integer; const ADelay: integer; const AHeight: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_UpByValue(ATag, ASpeed, ADelay, AHeight);
end;

//==============================================================================
//
// PS_Plat_UpNearestWaitDownStay
//
//==============================================================================
class function TScriptMapImports.PS_Plat_UpNearestWaitDownStay (
  const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.UpNearestWaitDownStay(ATag, ASpeed, ADelay);
end;

function PS_Plat_UpNearestWaitDownStay (const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_UpNearestWaitDownStay(ATag, ASpeed, ADelay);
end;

//==============================================================================
//
// PS_Plat_UpWaitDownStay
//
//==============================================================================
class function TScriptMapImports.PS_Plat_UpWaitDownStay(
  const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Plats.UpWaitDownStay(ATag, ASpeed, ADelay);
end;

function PS_Plat_UpWaitDownStay(const ATag: integer; const ASpeed: integer; const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Plat_UpWaitDownStay(ATag, ASpeed, ADelay);
end;

//==============================================================================
//
// PS_Polyobj_DoorSlide
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_DoorSlide(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer;
  const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.DoorSlide(APolyobject, ASpeed, AAngle, ADistance, ADelay);
end;

function PS_Polyobj_DoorSlide(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer;
  const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_DoorSlide(APolyobject, ASpeed, AAngle, ADistance, ADelay);
end;

//==============================================================================
//
// PS_Polyobj_DoorSwing
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_DoorSwing(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADelay: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.DoorSwing(APolyobject, ASpeed, AAngle, ADelay);
end;

function PS_Polyobj_DoorSwing(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADelay: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_DoorSwing(APolyobject, ASpeed, AAngle, ADelay);
end;

//==============================================================================
//
// PS_Polyobj_Move
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_Move(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.MoveBy(APolyobject, ASpeed, AAngle, ADistance);
end;

function PS_Polyobj_Move(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_Move(APolyobject, ASpeed, AAngle, ADistance);
end;

//==============================================================================
//
// PS_Polyobj_MoveTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_MoveTimes8(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.MoveTimes8(APolyobject, ASpeed, AAngle, ADistance);
end;

function PS_Polyobj_MoveTimes8(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_MoveTimes8(APolyobject, ASpeed, AAngle, ADistance);
end;

//==============================================================================
//
// PS_Polyobj_OR_Move
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_OR_Move(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.MoveOverride(APolyobject, ASpeed, AAngle, ADistance);
end;

function PS_Polyobj_OR_Move(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_OR_Move(APolyobject, ASpeed, AAngle, ADistance);
end;

//==============================================================================
//
// PS_Polyobj_OR_MoveTimes8
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_OR_MoveTimes8(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.MoveTimes8Override(APolyobject, ASpeed, AAngle, ADistance);
end;

function PS_Polyobj_OR_MoveTimes8(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer; const ADistance: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_OR_MoveTimes8(APolyobject, ASpeed, AAngle, ADistance);
end;

//==============================================================================
//
// PS_Polyobj_OR_RotateLeft
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_OR_RotateLeft(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.RotateLeftOverride(APolyobject, ASpeed, AAngle);
end;

function PS_Polyobj_OR_RotateLeft(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_OR_RotateLeft(APolyobject, ASpeed, AAngle);
end;

//==============================================================================
//
// PS_Polyobj_OR_RotateRight
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_OR_RotateRight(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.RotateRightOverride(APolyobject, ASpeed, AAngle);
end;

function PS_Polyobj_OR_RotateRight(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_OR_RotateRight(APolyobject, ASpeed, AAngle);
end;

//==============================================================================
//
// PS_Polyobj_RotateLeft
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_RotateLeft(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.RotateLeft(APolyobject, ASpeed, AAngle);
end;

function PS_Polyobj_RotateLeft(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_RotateLeft(APolyobject, ASpeed, AAngle);
end;

//==============================================================================
//
// PS_Polyobj_RotateRight
//
//==============================================================================
class function TScriptMapImports.PS_Polyobj_RotateRight(
  const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  result := PS_SectorSpecials.Polyobjects.RotateRight(APolyobject, ASpeed, AAngle);
end;

function PS_Polyobj_RotateRight(const APolyobject: integer; const ASpeed: integer; const AAngle: integer): boolean;
begin
  Result := TScriptMapImports.PS_Polyobj_RotateRight(APolyobject, ASpeed, AAngle);
end;

end.
