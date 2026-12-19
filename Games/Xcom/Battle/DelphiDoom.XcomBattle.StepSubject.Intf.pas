{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - what the undo of the last move asks  }
{  of the unit that moved and of the battle around it (issue 210)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.StepSubject.Intf;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  DelphiDoom.XcomBattle.UnitPose;

type
  /// <summary>One unit that may walk and have the walk taken back</summary>
  IXcomStepSubject = interface
    ['{8B1E4C57-2D9A-4F36-9E05-210000000001}']
    /// <summary>Where the unit is and what it has left</summary>
    function Pose: TXcomUnitPose;
    /// <summary>The unit is a unit of the player, standing, and it is the turn of the player</summary>
    function CanRestore: Boolean;
    /// <summary>
    ///   Everything a walk could reveal or set off, as numbers: the generator of random numbers, what is discovered,
    ///   the doors, smoke, fire and objects of the map, what every unit sees and knows, the health of everybody. Two
    ///   equal answers mean that nothing but the pose of the unit has changed
    /// </summary>
    function Observation: TArray<Int64>;
    /// <summary>The unit goes back where it was, with the light and the view recalculated</summary>
    procedure Restore(const APose: TXcomUnitPose);
  end;

implementation

end.
