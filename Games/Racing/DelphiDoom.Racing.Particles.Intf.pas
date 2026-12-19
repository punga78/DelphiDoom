{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Particles.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The particles that a car leaves (the old SH_SpawnParticleCheck)</summary>
  IRacingParticles = interface
    /// <summary>Raises the particles of a car according to the ground and to its speeds.</summary>
    ['{D91B35E8-4F60-4A72-B3C9-0A8E6D21F574}']
    procedure Check(var ACar: TRacingCarState; AActualSpeed, AEngineSpeed: TFixed);
  end;

implementation

end.
