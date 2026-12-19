{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Driver.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>What a driver does in a tic (the old SH_BuildDrivingCmd*)</summary>
  IRacingDriver = interface
    ['{C8D2F061-3A97-4E5B-B142-7F09E6A3D815}']
    /// <summary>The command of the computer for a car</summary>
    procedure BuildCommand(var ACar: TRacingCarState; out ACommand: TRacingDrivingCommand);
  end;

implementation

end.
