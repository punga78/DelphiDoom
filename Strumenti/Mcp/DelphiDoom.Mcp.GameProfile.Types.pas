{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - what a game means by its numbers                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.GameProfile.Types;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.LevelCheck.Types;

const
  /// <summary>No key is needed</summary>
  MCP_KEY_NONE = 0;

type
  /// <summary>A line special that needs a key, or a thing that is a key</summary>
  TMcpKeyedNumber = record
    /// <summary>The special or the thing type</summary>
    Number: Integer;
    /// <summary>The key (1, 2, 3 ...): the same number for the key and the door it opens</summary>
    Key: Integer;
  end;

  /// <summary>
  ///   The numbers of one game that the level tools need: default thing flags, player starts,
  ///   exits, doors, teleports and keys. The tools take a profile instead of asking which game
  ///   they are in
  /// </summary>
  TMcpGameProfile = record
    /// <summary>doom, heretic, hexen or strife</summary>
    Name: string;
    /// <summary>The format of the maps of the game</summary>
    Format: TMcpLevelFormat;
    /// <summary>The flags of a thing when the description does not give them (every skill, single player)</summary>
    DefaultThingFlags: Integer;
    /// <summary>The flags that make a thing appear in some skill: a thing without them never appears</summary>
    SkillFlags: Integer;
    /// <summary>Thing types of the player and deathmatch starts (they do not need the skill flags)</summary>
    StartTypes: TArray<Integer>;
    /// <summary>Line specials that end the level</summary>
    ExitSpecials: TArray<Integer>;
    /// <summary>Line specials that act on the sector behind the line (manual doors), without a tag</summary>
    ManualSpecials: TArray<Integer>;
    /// <summary>Line specials that take the player to the sector of a tag (Doom) or of a thing id (Hexen)</summary>
    TeleportSpecials: TArray<Integer>;
    /// <summary>Line specials that need a key</summary>
    LockedSpecials: TArray<TMcpKeyedNumber>;
    /// <summary>Thing types that are keys</summary>
    Keys: TArray<TMcpKeyedNumber>;
    /// <summary>Hexen: the tag of a special is its first argument and a teleport goes to a thing id</summary>
    ArgumentTags: Boolean;
    /// <summary>Wall texture of level_create when the description gives none (empty: it must give one)</summary>
    DefaultWall: string;
    /// <summary>Floor flat of level_create when the description gives none (empty: it must give one)</summary>
    DefaultFloor: string;
    /// <summary>Ceiling flat of level_create when the description gives none (empty: it must give one)</summary>
    DefaultCeiling: string;
  end;

implementation

end.
