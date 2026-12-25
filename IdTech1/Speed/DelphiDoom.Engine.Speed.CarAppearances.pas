{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the tires and the livery of the cars of the race       }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.CarAppearances;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Speed.Types, DelphiDoom.Speed.ModelAppearances.Intf;

type
  /// <summary>
  ///   The appearance of the 3D model of a thing from the race of speed_race: an object of a car of the
  ///   race (the player or the computer) gives the state of its car in the controller (the fork read the
  ///   fields of the car from the mobj_t, here they are not in it); any other thing, or no race, is not a car
  /// </summary>
  TEngineSpeedCarAppearances = class(TInterfacedObject, ISpeedModelAppearances)
  public
    /// <summary>The tires and the livery of the car whose object is AThing (a mobj_t); False when it is not one</summary>
    function TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
  end;

implementation

uses
  p_mobj_h,
  DelphiDoom.Racing.Types,
  DelphiDoom.Speed.CarModelAppearance,
  speed_race;

{ TEngineSpeedCarAppearances }

function TEngineSpeedCarAppearances.TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
var
  LCar: PRacingCarState;
begin
  AAppearance := Default(TSpeedModelAppearance);
  LCar := TSpeedRaceRoutines.SH_FindCarState(Pmobj_t(AThing));
  Result := Assigned(LCar);
  if Result then
    AAppearance := TSpeedCarModelAppearance.FromCar(LCar^);
end;

end.
