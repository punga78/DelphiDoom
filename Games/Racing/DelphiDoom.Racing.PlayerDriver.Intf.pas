{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.PlayerDriver.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The driver that a person controls</summary>
  IRacingPlayerDriver = interface
    /// <summary>Builds the driving command of the car of the player from its input.</summary>
    ['{3F6A8B24-D170-4C95-A7E3-1B58C9D02E46}']
    procedure BuildCommand(var ACar: TRacingCarState; var APlayer: TRacingPlayerState;
      const AInput: TRacingPlayerInput; out ACommand: TRacingDrivingCommand);
  end;

implementation

end.
