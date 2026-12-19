{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - what the saved battle asks of the    }
{  pathfinding and of the tile engine Derived from OpenXcom (the OpenXcom      }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.BattleTileEngine.Intf;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Action;

type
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

implementation

end.
