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

{$I DelphiDoom.XcomBattle.inc}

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

implementation

end.
