{******************************************************************************}
{                                                                              }
{  DelphiDoom: thinkers library - the fire flicker of Strife                   }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2010 James Haley, Samuel Villarreal (Strife changes)          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Thinkers.Light.FlickerRules.Strife;

interface

uses
  DelphiDoom.MathCore.Intf, DelphiDoom.Thinkers.Light.Intf;

type
  /// <summary>
  ///   The fire flicker of Strife: smaller steps (0, 8, 16 or 24 levels), a random wait of 1 to 4
  ///   tics, and a darkest level that is 32 below the light of the sector (not below 0) instead
  ///   of the one of the neighbors. The amount is drawn first, then the wait
  /// </summary>
  TLightStrifeFlickerRules = class(TInterfacedObject, ILightFlickerRules)
  public
    /// <summary>
    /// Returns the next darkening: 0, 8, 16 or 24 levels, from one random draw (taken before the wait).
    /// </summary>
    function NextAmount(const ARandom: IGameRandom): Integer;
    /// <summary>Returns a random wait of 1 to 4 tics, using one random draw.</summary>
    function NextCount(const ARandom: IGameRandom): Integer;
    /// <summary>Returns the 2 tics before the first change.</summary>
    function InitialCount: Integer;
    /// <summary>Returns the darkest level of a new flicker: the sector light minus 32, never below 0.</summary>
    function InitialMinLight(ASectorLightLevel, ALowestSurrounding: Integer): Integer;
  end;

implementation

const
  FLICKER_STEP = 8;
  FLICKER_INITIAL_COUNT = 2;
  FLICKER_DEPTH = 32;

{ TLightStrifeFlickerRules }

function TLightStrifeFlickerRules.NextAmount(const ARandom: IGameRandom): Integer;
begin
  Result := (ARandom.NextPlay and 3) * FLICKER_STEP;
end;

function TLightStrifeFlickerRules.NextCount(const ARandom: IGameRandom): Integer;
begin
  Result := (ARandom.NextPlay and 3) + 1;
end;

function TLightStrifeFlickerRules.InitialCount: Integer;
begin
  Result := FLICKER_INITIAL_COUNT;
end;

function TLightStrifeFlickerRules.InitialMinLight(ASectorLightLevel,
  ALowestSurrounding: Integer): Integer;
begin
  Result := ASectorLightLevel - FLICKER_DEPTH;
  if Result < 0 then
    Result := 0;
end;

end.
