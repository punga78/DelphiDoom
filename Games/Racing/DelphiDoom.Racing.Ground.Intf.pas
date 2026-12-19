{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Ground.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  IRacingGround = interface
    ['{A3C84E19-7B52-4D06-9E3F-58D1A2C6B704}']
    /// <summary>The map of the ground: 4096 x 4096 bytes. The memory belongs to the caller (the lump cache). A map of another size is the same as no map: always asphalt</summary>
    procedure SetMap(AMap: PByte; ASize: Integer);
    /// <summary>Returns the type of ground at the given position.</summary>
    function GroundTypeAt(AX, AY: TFixed): TRacingGroundType;
    /// <summary>How well the tires hold the ground at a point, 0..255 (a random number of the range of the ground)</summary>
    function SlipperFactorAt(AX, AY: TFixed): Byte;
  end;

implementation

end.
