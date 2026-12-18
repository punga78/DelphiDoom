{******************************************************************************}
{                                                                              }
{  DelphiDoom: bot AI - IBotAi, the systems of the bot AI of Quake III Arena   }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  code\botlib\be_interface.c (the AI half of the library export table).       }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.BotAi.Facade.Intf;

interface

uses
  DelphiDoom.BotAi.Character.Intf, DelphiDoom.BotAi.Chat.Intf, DelphiDoom.BotAi.Weapon.Intf,
  DelphiDoom.BotAi.Weight.Intf, DelphiDoom.BotAi.Goal.Intf, DelphiDoom.BotAi.Move.Intf, DelphiDoom.BotAi.Gen.Intf,
  DelphiDoom.BotAi.Ea.Intf;

type
  /// <summary>
  ///   What the game gets from the library for the AI of the bots (the <c>botlib_export_t</c> of the original, ai_export
  ///   and ea_export): every system is a state table with the handles of the C (characters, chats, weapon, goal and
  ///   move states 1..64) and none shares data with another one except through this object.
  /// </summary>
  IBotAi = interface
    ['{3A8D5C61-7B24-4E0F-9C13-5D6E21F0A7B4}']
    /// <summary>The characters of the bots (be_ai_char.c).</summary>
    function Characters: IBotCharacterSystem;
    /// <summary>The chat AI (be_ai_chat.c).</summary>
    function Chat: IBotChatSystem;
    /// <summary>
    ///   The cache of the weight configurations (be_ai_weight.c) shared by the weapon and goal systems.
    /// </summary>
    function Weights: IBotWeightCache;
    /// <summary>The weapon AI (be_ai_weap.c).</summary>
    function Weapons: IBotWeaponSystem;
    /// <summary>The goal AI (be_ai_goal.c).</summary>
    function Goals: IBotGoalSystem;
    /// <summary>The movement AI (be_ai_move.c).</summary>
    function Moves: IBotMoveSystem;
    /// <summary>The genetic selection (be_ai_gen.c).</summary>
    function Genetics: IBotGenetics;
    /// <summary>The elementary actions that make the input of the bots (be_ea.c).</summary>
    function Actions: IBotElementaryActions;
  end;

implementation

end.
