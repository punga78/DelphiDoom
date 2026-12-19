{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - what the player functions of the scripts ask of   }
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
unit DelphiDoom.ScriptHost.Players.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionSection.Intf;

type
  /// <summary>The player functions of the scripts</summary>
  IScriptPlayers = interface(IScriptFunctionSection)
    /// <summary>
    /// Tells whether a player number is valid and the player is in the game.
    /// </summary>
    /// <returns>False for a number outside 0..MaxPlayers-1.</returns>
    ['{E15B8D37-4A92-4C06-8F73-B20A9C61D4E8}']
    function PlayerInGame(const APlayer: Integer): Boolean;
    /// <summary>
    /// Turns a player to look at an actor for some tics (Doom and Strife); ignored if the player is
    /// absent or ATicks is not positive.
    /// </summary>
    procedure PlayerFaceMobj(const APlayer: Integer; const AActor: Cardinal; const ATicks: Integer);
    /// <summary>
    /// Gives or takes a key of the player; ignored for an index outside the key range.
    /// </summary>
    procedure SetPlayerHasKey(const APlayer: Integer; const AKey: Integer; const AValue: Boolean);
    /// <summary>
    /// Tells whether the player holds a key; False for an invalid player or index.
    /// </summary>
    function GetPlayerHasKey(const APlayer: Integer; const AKey: Integer): Boolean;
    /// <summary>
    /// Uses an artifact of the player; ignored if the player or the artifact index is invalid.
    /// </summary>
    procedure PlayerUseArtifact(const APlayer: Integer; const AArtifact: Integer);
    /// <summary>
    /// Gives an artifact to the player.
    /// </summary>
    /// <returns>True if given; False for an invalid player or index.</returns>
    function GiveArtifactToPlayer(const APlayer: Integer; const AArtifact: Integer): Boolean;
    /// <summary>
    /// Counts how many copies of an artifact the player holds.
    /// </summary>
    /// <returns>The amount, 0 for an invalid player or index.</returns>
    function CheckPlayerArtifact(const APlayer: Integer; const AArtifact: Integer): Integer;
    /// <summary>
    /// Gives the player a weapon. The value is ignored, a weapon can be given but never taken away.
    /// </summary>
    procedure SetPlayerHasWeapon(const APlayer: Integer; const AWeapon: Integer; const AValue: Boolean);
    /// <summary>
    /// Tells whether the player owns a weapon; False for an invalid player or index.
    /// </summary>
    function GetPlayerHasWeapon(const APlayer: Integer; const AWeapon: Integer): Boolean;
    /// <summary>
    /// Sets the ammunition (or mana) of a kind; ignored for an invalid player or kind.
    /// </summary>
    procedure SetPlayerReserve(const APlayer: Integer; const AKind: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the ammunition (or mana) of a kind; 0 for an invalid player or kind.
    /// </summary>
    function GetPlayerReserve(const APlayer: Integer; const AKind: Integer): Integer;
    /// <summary>
    /// Reads the class of the player (Hexen); 0 if the player is absent.
    /// </summary>
    function GetPlayerClass(const APlayer: Integer): Integer;
    /// <summary>
    /// Sets the message of the player; ignored if the player is absent.
    /// </summary>
    procedure SetPlayerMessage(const APlayer: Integer; const AText: string);
    /// <summary>
    /// Reads the message of the player; an empty string if the player is absent.
    /// </summary>
    function GetPlayerMessage(const APlayer: Integer): string;
    /// <summary>
    /// Sets the extra light of the player; ignored if the player is absent.
    /// </summary>
    procedure SetPlayerExtraLight(const APlayer: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the extra light of the player; 0 if the player is absent.
    /// </summary>
    function GetPlayerExtraLight(const APlayer: Integer): Integer;
    /// <summary>
    /// Sets the remaining tics of a power; ignored for an invalid player or power.
    /// </summary>
    procedure SetPlayerPowerTicks(const APlayer: Integer; const APower: Integer; const ATicks: Integer);
    /// <summary>
    /// Reads the remaining tics of a power; 0 for an invalid player or power.
    /// </summary>
    function GetPlayerPowerTicks(const APlayer: Integer; const APower: Integer): Integer;
    /// <summary>
    /// Reads the view Z of the player (fixed point); 0 if the player is absent.
    /// </summary>
    function GetPlayerViewZ(const APlayer: Integer): Integer;
    /// <summary>
    /// Reads the view height of the player (fixed point); 0 if the player is absent.
    /// </summary>
    function GetPlayerViewHeight(const APlayer: Integer): Integer;
    /// <summary>
    /// Gives the key of the actor that is the player.
    /// </summary>
    /// <returns>The actor key, SCRIPT_INVALID_ID if the player is absent.</returns>
    function GetPlayerActor(const APlayer: Integer): Cardinal;
    /// <summary>
    /// Number of the console player, the one whose view the screen shows.
    /// </summary>
    function ConsolePlayer: Integer;
    /// <summary>
    /// Tells whether a quest flag is set for the player (Strife).
    /// </summary>
    /// <param name="AQuest">Bit mask of the quest flags to test.</param>
    /// <returns>True if any flag of the mask is set.</returns>
    function CheckPlayerQuest(const APlayer: Integer; const AQuest: Cardinal): Boolean;
    /// <summary>
    /// Sets quest flags of the player (Strife).
    /// </summary>
    /// <param name="AQuest">Bit mask of the flags to turn on.</param>
    procedure SetPlayerQuest(const APlayer: Integer; const AQuest: Cardinal);
    /// <summary>
    /// Clears quest flags of the player (Strife).
    /// </summary>
    /// <param name="AQuest">Bit mask of the flags to turn off.</param>
    procedure UnSetPlayerQuest(const APlayer: Integer; const AQuest: Cardinal);
  end;

implementation

end.
