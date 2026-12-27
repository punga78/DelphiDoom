{******************************************************************************}
{                                                                              }
{  DelphiDoom: speed library - the car of the menu, turning                    }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.CarPreview.Intf;

{$I DelphiDoom.Speed.inc}

interface

uses
  DelphiDoom.Speed.CarPictures.Types;

type
  /// <summary>
  ///   The 3D model of a car drawn as a picture of the colors of the game from one of StepCount sides, for the menu
  ///   where the car is chosen (M_DrawCarModel of mn_drawmodel in the fork)
  /// </summary>
  ISpeedCarPreview = interface
    ['{4C8A1E63-2B7F-4D95-9E04-A6D3F1B7C258}']
    /// <summary>How many sides a whole turn of the car has</summary>
    function StepCount: Integer;
    /// <summary>
    ///   The picture of car ACar (0 .. RACING_CAR_COUNT - 1) seen from the side AStep (taken modulo StepCount);
    ///   False when the car has no model that can be drawn, or the palettes of the game are not there yet
    /// </summary>
    function TryPicture(ACar, AStep: Integer; out AImage: TSpeedCarSpriteImage): Boolean;
    /// <summary>The index of the pictures that means "no pixel"</summary>
    function TransparentIndex: Byte;
  end;

implementation

end.
