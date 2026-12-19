{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.GridAssigner.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The choice of the car of each starting position of the grid (the old SH_InitLevelCars)</summary>
  IRacingGridAssigner = interface
    ['{08C5A7D2-E391-4F64-A0B8-72D6F1E9C353}']
    /// <summary>
    ///   The car of each of the starting positions: a random car of the family of the race that
    ///   no player has. With too many starting positions it raises ERacingException
    /// </summary>
    function Assign(AStartCount: Integer; ARaceCarType: TRacingCarType;
      const APlayerCarIds: array of Integer): TArray<Integer>;
  end;

implementation

end.
