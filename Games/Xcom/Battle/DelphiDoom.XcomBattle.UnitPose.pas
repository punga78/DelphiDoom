{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - what a move of a unit changes of     }
{  the unit itself (issue 210: undo of the last move)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.UnitPose;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  DelphiDoom.XcomMod.MapBlock;

type
  /// <summary>
  ///   Where a unit is, how it stands and what it has left to move: everything a walk changes of the walker.
  ///   TXcomBattleUnit gives it and takes it back
  /// </summary>
  TXcomUnitPose = record
    Position: TXcomPosition;
    LastPosition: TXcomPosition;
    Direction: Integer;
    TurretDirection: Integer;
    FaceDirection: Integer;
    TimeUnits: Integer;
    Energy: Integer;
    MotionPoints: Integer;
    Kneeled: Boolean;
    Floating: Boolean;
    /// <summary>
    ///   True when nothing that an order can change differs: the place, the two directions, the kneeling, the time
    ///   units and the energy (the rest follows from these)
    /// </summary>
    function SameAs(const AOther: TXcomUnitPose): Boolean;
  end;

implementation

function TXcomUnitPose.SameAs(const AOther: TXcomUnitPose): Boolean;
begin
  Result := (Position = AOther.Position) and (Direction = AOther.Direction) and
    (TurretDirection = AOther.TurretDirection) and (TimeUnits = AOther.TimeUnits) and (Energy = AOther.Energy) and
    (Kneeled = AOther.Kneeled);
end;

end.
