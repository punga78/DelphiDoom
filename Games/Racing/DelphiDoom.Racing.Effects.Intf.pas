{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Effects.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>What a car makes appear and hear in the world: the game creates the objects and plays the sounds</summary>
  IRacingEffects = interface
    ['{E5B28C71-0A4D-47F3-9B16-2C8D7E3F1A95}']
    /// <summary>A particle that leaves a wheel; the game decides which of the two objects of the kind it creates</summary>
    /// <summary>The car that the next sound is for (its Key): the game finds its object to play the sound from it</summary>
    procedure SelectCar(AKey: Cardinal);
    /// <summary>Spawns a particle of the given kind at a position with the given momentum.</summary>
    procedure SpawnParticle(AKind: TRacingParticleKind; AX, AY, AZ, AMomentumX, AMomentumY: TFixed);
    /// <summary>The sound of the engine for a fraction (0..9) of the rpm; gives how many tics the sound lasts</summary>
    function PlayEngineSound(AFormula: Boolean; AFraction: Integer): Integer;
    /// <summary>The sound of the brakes from a point; gives how many tics it lasts</summary>
    function PlayBrakeSound(AX, AY, AZ: TFixed): Integer;
  end;

implementation

end.
