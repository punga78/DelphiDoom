{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - what the saved battle asks of the    }
{  pathfinding and of the tile engine Derived from OpenXcom (the OpenXcom      }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.Services.Intf;

interface

uses
  System.Generics.Collections, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Action;

type
  /// <summary>
  ///   The part of Pathfinding that SavedBattleGame uses (the pathfinding holds the saved battle, so the saved
  ///   battle talks to it through this interface)
  /// </summary>
  IXcomBattlePathfinder = interface
    /// <summary>Sets the unit whose movement is evaluated.</summary>
    ['{91C3E7A0-58D2-4A1B-B6F4-0D2E8A735C19}']
    procedure SetUnit(const AUnit: TXcomBattleUnit);
    /// <summary>Returns whether the movement between the tiles in the direction is blocked.</summary>
    function IsBlocked(const AStart, AEnd: TXcomTile; ADirection: Integer; const ATarget: TXcomBattleUnit)
      : Boolean;
  end;

  /// <summary>The part of TileEngine that SavedBattleGame uses</summary>
  IXcomBattleTileEngine = interface
    /// <summary>Calculates the sun shading.</summary>
    ['{C45E0B8D-1A72-4E39-8F60-B3D17A9E4C25}']
    procedure CalculateSunShading;
    /// <summary>Calculates the lighting of the terrain.</summary>
    procedure CalculateTerrainLighting;
    /// <summary>Calculates the lighting of the units.</summary>
    procedure CalculateUnitLighting;
    /// <summary>Recalculates the field of view.</summary>
    procedure RecalculateFov;
    /// <summary>Calculates the field of view of the unit.</summary>
    procedure CalculateFov(const AUnit: TXcomBattleUnit);
    /// <summary>horizontalBlockage(startTile, endTile, type)</summary>
    function HorizontalBlockage(const AStart, AEnd: TXcomTile; ADamageType: Integer): Integer;
    /// <summary>Applies gravity to the tile.</summary>
    procedure ApplyGravity(const ATile: TXcomTile);
  end;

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

  IXcomGeneratorTileEngine = interface(IXcomBattleTileEngine)
    /// <summary>Returns the direction in which the window faces.</summary>
    ['{5E2A7C90-3B14-4D68-A0F7-18C9D6E4B253}']
    function FaceWindow(const APosition: TXcomPosition): Integer;
    /// <summary>Returns the distance between the positions.</summary>
    function Distance(const AFirst, ASecond: TXcomPosition): Integer;
    /// <summary>Explodes at the center with the power and damage type.</summary>
    procedure Explode(const ACenter: TXcomPosition; APower, ADamageType, AMaxRadius: Integer;
      const AUnit: TXcomBattleUnit = nil);
    /// <summary>Checks for terrain explosions and returns the tile that exploded.</summary>
    function CheckForTerrainExplosions: TXcomTile;
  end;

implementation

end.
