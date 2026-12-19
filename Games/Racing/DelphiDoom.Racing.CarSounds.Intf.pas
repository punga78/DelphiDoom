{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.CarSounds.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The sounds of the engine and of the brakes of a car</summary>
  IRacingCarSounds = interface
    ['{62A4C9F7-1D83-4B50-8E26-F9B0D7A31C48}']
    /// <summary>The sound of the engine; the countdown belongs to the object that plays it (the car, or the sound object of the player)</summary>
    procedure EngineSound(const ACar: TRacingCarState; var ASoundCountdown: Integer);
    /// <summary>Plays the brake sound of a car when it brakes.</summary>
    procedure BrakeSound(var ACar: TRacingCarState);
  end;

implementation

end.
