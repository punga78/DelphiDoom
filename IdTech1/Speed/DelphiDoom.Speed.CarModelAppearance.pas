{******************************************************************************}
{                                                                              }
{  DelphiDoom: Speed library - how the 3D model of a car looks                 }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of the part of TI3DModelLoader.RenderGLEx (OPENGL/i3d_model.pas of the }
{  fork) that read carinfo and the mobj_t of the car                           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.CarModelAppearance;

{$I DelphiDoom.Speed.inc}

interface

uses
  DelphiDoom.Racing.Types, DelphiDoom.Speed.Types;

type
  /// <summary>From the state of a car of the race to what its 3D model shows in a frame</summary>
  TSpeedCarModelAppearance = class
  public
    /// <summary>
    ///   The tires (distances run and steering angle in degrees: TireAngle / ANG1, as the fork) and the
    ///   two textures of the livery of the car of the table (OriginalTexture1 and 2 replaced by Texture1 and
    ///   2), the number of the car and the drift in degrees. A car number outside the table gives the tires,
    ///   the drift, Car -1 and no texture.
    /// </summary>
    class function FromCar(const ACar: TRacingCarState): TSpeedModelAppearance; static;
  end;

implementation

uses
  DelphiDoom.MathCore.Types, DelphiDoom.Racing.CarData;

const
  // ANGLE_MAX / 360.0 of the fork: the binary angle units of one degree
  ANGLE_UNITS_PER_DEGREE = 4294967295.0 / 360.0;

{ TSpeedCarModelAppearance }

class function TSpeedCarModelAppearance.FromCar(const ACar: TRacingCarState): TSpeedModelAppearance;
var
  LTire: Integer;
begin
  Result := Default(TSpeedModelAppearance);
  for LTire := 0 to 3 do
    Result.TireDistances[LTire] := ACar.TireDistance[LTire];
  Result.TireAngle := ACar.TireAngle / ANG1;
  // the fork turned the model by (angle + driftangle) / (ANGLE_MAX / 360.0) degrees
  Result.DriftDegrees := ACar.DriftAngle / ANGLE_UNITS_PER_DEGREE;
  Result.Car := -1;
  if (ACar.CarInfo < 0) or (ACar.CarInfo >= RACING_CAR_COUNT) then
    Exit;
  Result.Car := ACar.CarInfo;
  Result.OriginalTextures[0] := RACING_CAR_DATA[ACar.CarInfo].OriginalTexture1;
  Result.Textures[0] := RACING_CAR_DATA[ACar.CarInfo].Texture1;
  Result.OriginalTextures[1] := RACING_CAR_DATA[ACar.CarInfo].OriginalTexture2;
  Result.Textures[1] := RACING_CAR_DATA[ACar.CarInfo].Texture2;
end;

end.
