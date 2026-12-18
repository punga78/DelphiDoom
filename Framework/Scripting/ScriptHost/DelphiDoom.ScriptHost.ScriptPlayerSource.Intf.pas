{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptPlayerSource                               }
{  the engine                                                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  IScriptPlayerSource is the only door to players[]: the library checks the   }
{  player and the index of what is asked (the engine says how many there are   }
{  of each) and builds what scripts see; the engine answers with the raw       }
{  data and knows how its game keeps keys, weapons and ammunition.             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptPlayerSource.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.Intf, DelphiDoom.ScriptHost.ScriptFunctionSection.Intf;

type
  /// <summary>
  ///   The players of the game for the scripts. The numbers of players and indexes arrive
  ///   already checked (the player is in the game, the index is lower than the count of what
  ///   is asked); a game that does not have a thing answers 0 for its count
  /// </summary>
  IScriptPlayerSource = interface
    ['{7A3C5E92-D014-4F68-B2A9-3E81C6D07F45}']
    /// <summary>MAXPLAYERS</summary>
    function MaxPlayers: Integer;
    /// <summary>
    /// Tells whether a player exists in the current game.
    /// </summary>
    /// <param name="APlayer">Player number, from 0.</param>
    /// <returns>True if the player is in the game.</returns>
    function InGame(const APlayer: Integer): Boolean;
    /// <summary>The number of cards (Doom, Strife) or of keys (Heretic, Hexen)</summary>
    function KeyCount: Integer;
    /// <summary>
    /// Tells whether the player holds a key (a card in Doom and Strife, a key in Heretic and Hexen).
    /// </summary>
    /// <param name="AKey">Key index, lower than KeyCount.</param>
    function HasKey(const APlayer: Integer; const AKey: Integer): Boolean;
    /// <summary>
    /// Gives or takes a key of the player.
    /// </summary>
    /// <param name="AValue">True to give the key, False to take it away.</param>
    procedure SetKey(const APlayer: Integer; const AKey: Integer; const AValue: Boolean);
    /// <summary>The artifacts (Heretic and Hexen; 0 for the other games)</summary>
    function ArtifactCount: Integer;
    /// <summary>
    /// Uses an artifact of the player's inventory (Heretic and Hexen).
    /// </summary>
    procedure UseArtifact(const APlayer: Integer; const AArtifact: Integer);
    /// <summary>
    /// Gives an artifact to the player.
    /// </summary>
    /// <returns>True if the artifact was picked up.</returns>
    function GiveArtifact(const APlayer: Integer; const AArtifact: Integer): Boolean;
    /// <summary>How many of an artifact the player has in the slots of the inventory</summary>
    function ArtifactAmount(const APlayer: Integer; const AArtifact: Integer): Integer;
    /// <summary>
    /// Number of weapons of the current game.
    /// </summary>
    function WeaponCount: Integer;
    /// <summary>
    /// Tells whether the player owns a weapon.
    /// </summary>
    function HasWeapon(const APlayer: Integer; const AWeapon: Integer): Boolean;
    /// <summary>Gives the weapon to the player (nothing takes it away: see SetPlayerHasWeapon)</summary>
    procedure GiveWeapon(const APlayer: Integer; const AWeapon: Integer);
    /// <summary>The kinds of ammunition (Doom, Heretic, Strife) or of mana (Hexen)</summary>
    function ReserveCount: Integer;
    /// <summary>
    /// Reads the ammunition of a kind (mana in Hexen) of the player.
    /// </summary>
    function Reserve(const APlayer: Integer; const AKind: Integer): Integer;
    /// <summary>
    /// Sets the ammunition of a kind (mana in Hexen) of the player.
    /// </summary>
    procedure SetReserve(const APlayer: Integer; const AKind: Integer; const AValue: Integer);
    /// <summary>The class of the player (Hexen)</summary>
    function PlayerClass(const APlayer: Integer): Integer;
    /// <summary>
    /// Reads the message text currently set for the player.
    /// </summary>
    /// <param name="APlayer">Player number, already checked to be in the game.</param>
    function Message(const APlayer: Integer): string;
    /// <summary>
    /// Sets the message shown to the player.
    /// </summary>
    procedure SetMessage(const APlayer: Integer; const AText: string);
    /// <summary>
    /// Reads the extra light level of the player (the light amplification).
    /// </summary>
    function ExtraLight(const APlayer: Integer): Integer;
    /// <summary>
    /// Sets the extra light level of the player.
    /// </summary>
    procedure SetExtraLight(const APlayer: Integer; const AValue: Integer);
    /// <summary>
    /// Number of timed powers the game has (invulnerability, invisibility, ...).
    /// </summary>
    function PowerCount: Integer;
    /// <summary>
    /// Reads the remaining tics of a power of the player.
    /// </summary>
    function PowerTicks(const APlayer: Integer; const APower: Integer): Integer;
    /// <summary>
    /// Sets the remaining tics of a power of the player.
    /// </summary>
    procedure SetPowerTicks(const APlayer: Integer; const APower: Integer; const ATicks: Integer);
    /// <summary>
    /// Reads the view Z (eye position) of the player in fixed point 16.16.
    /// </summary>
    function ViewZ(const APlayer: Integer): Integer;
    /// <summary>
    /// Reads the view height of the player in fixed point 16.16.
    /// </summary>
    function ViewHeight(const APlayer: Integer): Integer;
    /// <summary>The key of the actor of the player, SCRIPT_INVALID_ID if it has none</summary>
    function ActorKey(const APlayer: Integer): Cardinal;
    /// <summary>
    /// Number of the player who looks at this screen.
    /// </summary>
    function ConsolePlayer: Integer;
    /// <summary>The quests of the player (Strife)</summary>
    function QuestFlags(const APlayer: Integer): Cardinal;
    /// <summary>
    /// Replaces the quest flags of the player (Strife).
    /// </summary>
    procedure SetQuestFlags(const APlayer: Integer; const AFlags: Cardinal);
    /// <summary>Turns the player towards an actor for some tics (Doom and Strife); the actor can be nil</summary>
    procedure FaceActor(const APlayer: Integer; const AActorKey: Cardinal; const ATicks: Integer);
  end;

implementation

end.
