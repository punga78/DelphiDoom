{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>The geometry of the world, which the game answers (angles from the view, and the distance from the view)</summary>
  IRacingGeometry = interface
    ['{7D3A9F14-2E85-4B60-A1C7-93F0B52E6D48}']
    /// <summary>The angle of the direction from (AX1, AY1) to (AX2, AY2) (the old R_PointToAngle2)</summary>
    function PointToAngle(AX1, AY1, AX2, AY2: TFixed): TAngle;
    /// <summary>The approximate distance of a point from the view (the old P_AproxDistance of the difference)</summary>
    function ApproximateDistanceFromView(AX, AY: TFixed): TFixed;
  end;

implementation

end.
