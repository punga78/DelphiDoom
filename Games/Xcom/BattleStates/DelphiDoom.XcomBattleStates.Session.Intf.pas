{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - a battle in progress and its  }
{  engines (what the states of the battle share) Derived from OpenXcom (the    }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.Session.Intf;

{$I DelphiDoom.XcomBattleStates.inc}

interface

uses
  DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomMod.Random, DelphiDoom.XcomSave.SavedGame,
  DelphiDoom.XcomBattle.SavedBattleGame, DelphiDoom.XcomBattle.TileEngine, DelphiDoom.XcomBattle.Pathfinding,
  DelphiDoom.XcomBattle.View.Intf, DelphiDoom.XcomBattle.Options, DelphiDoom.XcomBattle.BattlescapeGame,
  DelphiDoom.XcomBattleStates.Graphics.Intf;

type
  /// <summary>
  ///   The battle that is being played: the saved battle (owned by the session), the engine of the tiles and the
  ///   pathfinding around it, the rules and the pictures. The screens of the battle hold it; when the last one lets
  ///   go the battle is freed
  /// </summary>
  IXcomBattleSession = interface
    /// <summary>Returns the saved battle game.</summary>
    ['{3C71D9A4-5E20-4B86-9F13-176000000402}']
    function Battle: TXcomSavedBattleGame;
    /// <summary>Returns the tile engine of the battle.</summary>
    function TileEngine: TXcomTileEngine;
    /// <summary>Returns the pathfinding of the battle.</summary>
    function Pathfinding: TXcomPathfinding;
    /// <summary>Returns the ruleset.</summary>
    function Ruleset: TXcomRuleset;
    /// <summary>Returns the random generator.</summary>
    function Random: IXcomRandom;
    /// <summary>Returns the battle graphics.</summary>
    function Graphics: IXcomBattleGraphics;
    /// <summary>The saved game of the campaign the battle belongs to (not owned)</summary>
    function SavedGame: TXcomSavedGame;
    /// <summary>
    ///   new BattlescapeGame(save, parentState): the rules of the turn around the battle, with the AI and the reaction
    ///   fire attached; the caller owns it and frees it before letting the session go
    /// </summary>
    function CreateGame(const AView: IXcomBattleView; const AOptions: TXcomBattleOptions): TXcomBattlescapeGame;
    /// <summary>SavedGame::setBattleGame(battle) as the saved game stores it: the document of the battle is written again</summary>
    procedure StoreInSavedGame;
  end;

implementation

end.
