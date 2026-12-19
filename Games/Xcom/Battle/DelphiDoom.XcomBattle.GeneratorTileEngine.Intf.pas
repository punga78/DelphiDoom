{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - what the saved battle asks of the    }
{  pathfinding and of the tile engine Derived from OpenXcom (the OpenXcom      }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.GeneratorTileEngine.Intf;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Action,
  DelphiDoom.XcomBattle.BattleTileEngine.Intf;

type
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
