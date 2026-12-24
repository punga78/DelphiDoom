{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the floor specials of the scripts                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The Floor_* and FloorAndCeiling_* functions of the scripts (PS_Floor_* and  }
{  PS_FloorAndCeiling_* of psi_map.pas).                                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.SectorSpecials.Floors;

interface

uses
  DelphiDoom.ScriptHost.SectorSpecials.Base,
  DelphiDoom.ScriptHost.SectorSpecials.Types;

type
  /// <summary>The floors (and the floor with the ceiling) that a script can start</summary>
  TScriptFloorSpecials = class(TScriptSectorSpecialsBase)
  strict private
    function Start(const AKind: TScriptFloorKind; const ATag, ASpeed, AThird: Integer): Boolean;
    function StartFour(const AKind: TScriptFloorKind; const ATag, ASpeed, AThird, AFourth: Integer): Boolean;
    function StartWithValue(const AKind: TScriptFloorKind; const ATag, ASpeed, AHeight,
      ANegative: Integer): Boolean;
  public
    /// <summary>
    ///   Lowers the floor and the ceiling of the sectors tagged ATag together by AHeight (one byte) at ASpeed. True if
    ///   something started.
    /// </summary>
    function FloorAndCeilingLowerByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>The floor goes to the lowest, the ceiling to the highest: true if one of the two started</summary>
    function FloorAndCeilingLowerRaise(const ATag, AFloorSpeed, ACeilingSpeed: Integer): Boolean;
    /// <summary>
    ///   Raises the floor and the ceiling of the sectors tagged ATag together by AHeight (one byte) at ASpeed. True if
    ///   something started.
    /// </summary>
    function FloorAndCeilingRaiseByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Stops the crushing floors with tag ATag. True if one was stopped.
    /// </summary>
    function CrushStop(const ATag: Integer): Boolean;
    /// <summary>
    ///   Lowers the floors with tag ATag by AHeight (one byte) at ASpeed. True if one started.
    /// </summary>
    function LowerByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Lowers the floors with tag ATag by 8 x AHeight (AHeight one byte) at ASpeed. True if one started.
    /// </summary>
    function LowerByValueTimes8(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Lowers the floors with tag ATag towards the highest neighbouring floor; AAdjust is the byte the special uses to
    ///   correct the target. True if one started.
    /// </summary>
    function LowerToHighest(const ATag, ASpeed, AAdjust: Integer): Boolean;
    /// <summary>
    ///   Lowers the floors with tag ATag to the lowest neighbouring ceiling. True if one started.
    /// </summary>
    function LowerToLowestCeiling(const ATag, ASpeed: Integer): Boolean;
    /// <summary>
    ///   Lowers the floors with tag ATag to the lowest neighbouring floor. True if one started.
    /// </summary>
    function LowerToLowest(const ATag, ASpeed: Integer): Boolean;
    /// <summary>
    ///   Lowers the floors with tag ATag with the plain LowerFloor kind of the engine. True if one started.
    /// </summary>
    function LowerToNearest(const ATag, ASpeed: Integer): Boolean;
    /// <summary>The height is a 16 bit value</summary>
    function MoveToValue(const ATag, ASpeed, AHeight, ANegative: Integer): Boolean;
    /// <summary>
    ///   As MoveToValue but the height is 8 x AHeight and, unlike it, AHeight and ANegative are each one byte.
    /// </summary>
    function MoveToValueTimes8(const ATag, ASpeed, AHeight, ANegative: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag with crushing damage ACrush, in the Doom variant of the special. True if one
    ///   started.
    /// </summary>
    function RaiseAndCrushDoom(const ATag, ASpeed, ACrush: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag with crushing damage ACrush. True if one started.
    /// </summary>
    function RaiseAndCrush(const ATag, ASpeed, ACrush: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag by the height of the shortest lower texture around them. True if one started.
    /// </summary>
    function RaiseByTexture(const ATag, ASpeed: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag by AHeight (one byte) at ASpeed. True if one started.
    /// </summary>
    function RaiseByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag by 8 x AHeight (AHeight one byte) at ASpeed. True if one started.
    /// </summary>
    function RaiseByValueTimes8(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Moves the floors with tag ATag up at once by 8 x AHeight; ASpeed is written to the arguments as for the other
    ///   kinds. True if one started.
    /// </summary>
    function RaiseInstant(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Moves the floors with tag ATag down at once by 8 x AHeight; ASpeed is written to the arguments as for the other
    ///   kinds. True if one started.
    /// </summary>
    function LowerInstant(const ATag, ASpeed, AHeight: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag to the ceiling, leaving a gap of AGap, with crushing damage ACrush. True if one
    ///   started.
    /// </summary>
    function RaiseToCeilingNoChange(const ATag, ASpeed, ACrush, AGap: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag with the plain RaiseFloor kind of the engine. True if one started.
    /// </summary>
    function RaiseToHighest(const ATag, ASpeed: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag to the lowest neighbouring ceiling. True if one started.
    /// </summary>
    function RaiseToLowestCeiling(const ATag, ASpeed: Integer): Boolean;
    /// <summary>
    ///   Raises the floors with tag ATag to the next higher neighbouring floor. True if one started.
    /// </summary>
    function RaiseToNearest(const ATag, ASpeed: Integer): Boolean;
    /// <summary>
    ///   Moves the floors with tag ATag to the ceiling at once, leaving a gap of AGap, with crushing damage ACrush. True
    ///   if one started.
    /// </summary>
    function ToCeilingInstantNoChange(const ATag, ACrush, AGap: Integer): Boolean;
    /// <summary>
    ///   Starts a wave motion on the floors with tag ATag; the values are passed to the engine whole, not cut to bytes.
    ///   True if one started.
    /// </summary>
    function Waggle(const ATag, AAmplitude, AFrequency, AOffset, ATime: Integer): Boolean;
  end;

implementation

{ TScriptFloorSpecials }

function TScriptFloorSpecials.Start(const AKind: TScriptFloorKind; const ATag, ASpeed,
  AThird: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, ASpeed);
  SetByte(LArguments, 2, AThird);
  Result := Specials.DoFloor(LArguments, AKind);
end;

function TScriptFloorSpecials.StartFour(const AKind: TScriptFloorKind; const ATag, ASpeed, AThird,
  AFourth: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, ASpeed);
  SetByte(LArguments, 2, AThird);
  SetByte(LArguments, 3, AFourth);
  Result := Specials.DoFloor(LArguments, AKind);
end;

function TScriptFloorSpecials.StartWithValue(const AKind: TScriptFloorKind; const ATag, ASpeed,
  AHeight, ANegative: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, ASpeed);
  SetSmallInt(LArguments, 2, AHeight);
  SetByte(LArguments, 4, ANegative);
  Result := Specials.DoFloor(LArguments, AKind);
end;

function TScriptFloorSpecials.FloorAndCeilingLowerByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, ASpeed);
  SetByte(LArguments, 2, AHeight);
  Result := Specials.DoFloorAndCeiling(LArguments, False);
end;

function TScriptFloorSpecials.FloorAndCeilingLowerRaise(const ATag, AFloorSpeed,
  ACeilingSpeed: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
  LFloor: Boolean;
  LCeiling: Boolean;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, AFloorSpeed);
  LFloor := Specials.DoFloor(LArguments, sfkLowerFloorToLowest);
  SetByte(LArguments, 1, ACeilingSpeed);
  LCeiling := Specials.DoCeiling(LArguments, sckRaiseToHighest);
  Result := LFloor or LCeiling;
end;

function TScriptFloorSpecials.FloorAndCeilingRaiseByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, ASpeed);
  SetByte(LArguments, 2, AHeight);
  Result := Specials.DoFloorAndCeiling(LArguments, True);
end;

function TScriptFloorSpecials.CrushStop(const ATag: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  Result := Specials.FloorCrushStop(LArguments);
end;

function TScriptFloorSpecials.LowerByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
begin
  Result := Start(sfkLowerFloorByValue, ATag, ASpeed, AHeight);
end;

function TScriptFloorSpecials.LowerByValueTimes8(const ATag, ASpeed, AHeight: Integer): Boolean;
begin
  Result := Start(sfkLowerByValueTimes8, ATag, ASpeed, AHeight);
end;

function TScriptFloorSpecials.LowerToHighest(const ATag, ASpeed, AAdjust: Integer): Boolean;
begin
  Result := Start(sfkLowerFloorToHighest, ATag, ASpeed, AAdjust);
end;

function TScriptFloorSpecials.LowerToLowestCeiling(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkLowerFloorToLowestCeiling, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.LowerToLowest(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkLowerFloorToLowest, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.LowerToNearest(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkLowerFloor, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.MoveToValue(const ATag, ASpeed, AHeight, ANegative: Integer): Boolean;
begin
  Result := StartWithValue(sfkMoveToValue, ATag, ASpeed, AHeight, ANegative);
end;

function TScriptFloorSpecials.MoveToValueTimes8(const ATag, ASpeed, AHeight, ANegative: Integer): Boolean;
begin
  Result := StartFour(sfkMoveToValueTimes8, ATag, ASpeed, AHeight, ANegative);
end;

function TScriptFloorSpecials.RaiseAndCrushDoom(const ATag, ASpeed, ACrush: Integer): Boolean;
begin
  Result := Start(sfkRaiseFloorCrushDoom, ATag, ASpeed, ACrush);
end;

function TScriptFloorSpecials.RaiseAndCrush(const ATag, ASpeed, ACrush: Integer): Boolean;
begin
  Result := Start(sfkRaiseFloorCrush, ATag, ASpeed, ACrush);
end;

function TScriptFloorSpecials.RaiseByTexture(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkRaiseToTexture, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.RaiseByValue(const ATag, ASpeed, AHeight: Integer): Boolean;
begin
  Result := Start(sfkRaiseFloorByValue, ATag, ASpeed, AHeight);
end;

function TScriptFloorSpecials.RaiseByValueTimes8(const ATag, ASpeed, AHeight: Integer): Boolean;
begin
  Result := Start(sfkRaiseFloorByValueTimes8, ATag, ASpeed, AHeight);
end;

function TScriptFloorSpecials.RaiseInstant(const ATag, ASpeed, AHeight: Integer): Boolean;
begin
  Result := Start(sfkRaiseTimes8Instant, ATag, ASpeed, AHeight);
end;

function TScriptFloorSpecials.LowerInstant(const ATag, ASpeed, AHeight: Integer): Boolean;
begin
  Result := Start(sfkLowerTimes8Instant, ATag, ASpeed, AHeight);
end;

function TScriptFloorSpecials.RaiseToCeilingNoChange(const ATag, ASpeed, ACrush, AGap: Integer): Boolean;
begin
  Result := StartFour(sfkRaiseToCeiling, ATag, ASpeed, ACrush, AGap);
end;

function TScriptFloorSpecials.RaiseToHighest(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkRaiseFloor, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.RaiseToLowestCeiling(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkRaiseToLowestCeiling, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.RaiseToNearest(const ATag, ASpeed: Integer): Boolean;
begin
  Result := Start(sfkRaiseFloorToNearest, ATag, ASpeed, 0);
end;

function TScriptFloorSpecials.ToCeilingInstantNoChange(const ATag, ACrush, AGap: Integer): Boolean;
begin
  // the speed is not a parameter of the script function: the byte 1 stays 0
  Result := StartFour(sfkFloorToCeilingInstant, ATag, 0, ACrush, AGap);
end;

function TScriptFloorSpecials.Waggle(const ATag, AAmplitude, AFrequency, AOffset, ATime: Integer): Boolean;
begin
  Result := Specials.StartFloorWaggle(ATag, AAmplitude, AFrequency, AOffset, ATime);
end;

end.
