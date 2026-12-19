{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Physics.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The motion of a car (the old SH_ExecuteDrivingCmd)</summary>
  IRacingPhysics = interface
    ['{B07E1D95-6C43-4A82-9F18-E4D3A5C72B60}']
    /// <summary>Moves the car for a tic: gears, engine, steering, drift and the momentum that the game uses to move it</summary>
    procedure Execute(var ACar: TRacingCarState; const ACommand: TRacingDrivingCommand);
  end;

implementation

end.
