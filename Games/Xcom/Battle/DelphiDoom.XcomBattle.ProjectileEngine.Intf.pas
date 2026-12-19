{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - what the saved battle asks of the    }
{  pathfinding and of the tile engine Derived from OpenXcom (the OpenXcom      }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.ProjectileEngine.Intf;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Action;

type
  /// <summary>
  ///   What BattlescapeGenerator asks of the tile engine besides the light and the field of view: the window a unit
  ///   faces, distances and explosions (crashed UFO power sources)
  /// </summary>
  /// <summary>What Projectile asks of the tile engine: the lines and the arcs through the voxels, the origin of an action</summary>
  IXcomProjectileEngine = interface
    /// <summary>Returns the origin voxel of the action.</summary>
    ['{D2A64F18-7E3B-4C95-8A01-5B9E3C70F6D4}']
    function GetOriginVoxel(const AAction: TXcomBattleAction; const ATile: TXcomTile): TXcomPosition;
    /// <summary>Calculates a line between the voxels.</summary>
    function CalculateLine(const AOrigin, ATarget: TXcomPosition; AStoreTrajectory: Boolean;
      const ATrajectory: TList<TXcomPosition>; const AExcludeUnit: TXcomBattleUnit; ADoVoxelCheck: Boolean = True;
      AOnlyVisible: Boolean = False; const AExcludeAllBut: TXcomBattleUnit = nil): Integer;
    /// <summary>Calculates a parabola between the voxels.</summary>
    function CalculateParabola(const AOrigin, ATarget: TXcomPosition; AStoreTrajectory: Boolean;
      const ATrajectory: TList<TXcomPosition>; const AExcludeUnit: TXcomBattleUnit; ACurvature: Double;
      const ADelta: TXcomPosition): Integer;
    /// <summary>Validates the throw of the action.</summary>
    function ValidateThrow(const AAction: TXcomBattleAction; const AOrigin, ATarget: TXcomPosition;
      var ACurve: Double; var AVoxelType: Integer; AForced: Boolean): Boolean;
  end;

implementation

end.
