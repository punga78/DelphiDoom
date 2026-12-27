{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the types of a saved game                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Save.Types;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Types;

type
  /// <summary>The saved game is not usable (not a saved game, damaged, of another version or of other data)</summary>
  EWarSaveException = class(Exception);

  /// <summary>
  ///   The first bytes of a saved game. The game is saved as what makes it: how the program started (the seed of the
  ///   generator of random numbers and the mission asked for with -play) and, frame after frame, the time that passed
  ///   and what the player did with the mouse and the keyboard. The model of the game is deterministic, so loading
  ///   is playing the same frames again. No pointers, no strings: the same bytes at 32 and 64 bit
  /// </summary>
  TWarSaveHeader = packed record
    Magic: array[0..7] of AnsiChar;
    /// <summary>The layout of this file (WAR_SAVE_FORMAT_VERSION)</summary>
    FormatVersion: Word;
    /// <summary>The version of the rules the frames were played with (WAR_SAVE_MODEL_VERSION)</summary>
    ModelVersion: Word;
    Seed: Cardinal;
    /// <summary>The size of the DATA.WAR the game was played with: another file cannot play the same game</summary>
    DataSize: Cardinal;
    /// <summary>The mission asked for with -play: the race (1 humans, 2 orcs) or 0 for the title</summary>
    StartRace: Byte;
    StartMission: Byte;
    /// <summary>
    ///   Bit 0 (WAR_SAVE_FLAG_INTRODUCTION): the game went from the logo to the introduction. A file made before this
    ///   field had a meaning has 0 here, and that is the game it played (the logo, then the menu). Bit 2
    ///   (WAR_SAVE_FLAG_ENDINGS): after the last mission of a campaign the game plays its ending; a file made before
    ///   has 0, and its game went straight to the menu
    /// </summary>
    Flags: Word;
    FrameCount: Cardinal;
    EventCount: Cardinal;
  end;

  /// <summary>What comes before the events of a frame</summary>
  TWarSaveFrameHeader = packed record
    /// <summary>The time of the frame in seconds, as the game was given it</summary>
    Delta: Single;
    EventCount: Word;
  end;

  /// <summary>An input event of the window as it is written in the file</summary>
  TWarSaveEventRecord = packed record
    Kind: Byte;
    /// <summary>Bits 0..2 the modifiers (shift, control, alt), 3..4 the mouse button, 5 focused, 6 minimized</summary>
    Flags: Byte;
    VirtualKey: Word;
    Character: Cardinal;
    X: SmallInt;
    Y: SmallInt;
  end;

  /// <summary>A frame in memory: the time and the events that came before it</summary>
  TWarSaveFrame = record
    Delta: Single;
    Events: TArray<TGameHostEvent>;
  end;

  /// <summary>A saved game in memory</summary>
  TWarSaveContent = record
    Seed: Cardinal;
    DataSize: Cardinal;
    StartRace: Byte;
    StartMission: Byte;
    /// <summary>The game started with the introduction after the logo (the flag of the header)</summary>
    Introduction: Boolean;
    /// <summary>The game plays the ending after the last mission of a campaign (the flag of the header)</summary>
    Endings: Boolean;
    Frames: TArray<TWarSaveFrame>;
    /// <summary>
    ///   The state of the model at the last frame (TWarModelSnapshot.Capture), or empty. With it the file can be
    ///   loaded without playing the frames again; the frames stay as the way to play the game on and to check it
    /// </summary>
    Snapshot: TBytes;
  end;

const
  /// <summary>The first eight bytes of a saved game</summary>
  WAR_SAVE_MAGIC: array[0..7] of AnsiChar = ('W', 'A', 'R', '1', 'S', 'A', 'V', #26);
  /// <summary>The layout of the file; it changes when this unit changes</summary>
  WAR_SAVE_FORMAT_VERSION = 2;
  /// <summary>
  ///   It changes when the rules of the game change in a way that makes an old game play differently. 2: a sound that has a
  ///   place on the map makes no entity when the fog of war hides the place (wa_createAudioWithPosition), so the ids of
  ///   the entities that come after are not the ones of version 1. 3: the campaign maps 121 to 140 can be won and lost,
  ///   captives change owner on 129 and 132, the player of 127 and 130 has the race of its units and the demo no longer
  ///   ends after the second mission (issue 253). 4: a worker sent to build or repair whose move is blocked when it is in
  ///   range by tiles starts the work (the original followed again for ever: issue 253). 5: a sound played on a device
  ///   gives back the slot of its entity (the pool no longer fills after about a thousand sounds, and the slots of the
  ///   entities that come after change), and a training or an upgrade refused for gold or lumber says so (issue 253). 6:
  ///   the rock of a dungeon map is no forest (fewer entities, so the ids of the units change on those maps: issue 253).
  ///   7: the file can hold the snapshot of the state of the model (format 2); the rules are the ones of 6, but the
  ///   files of before are refused (they have no snapshot and are another format). 8: a unit with its center on a
  ///   static tile walks to the neighbor tile with the cheapest way, and the follow of a delivery or of the gold ends
  ///   after a blocked move in range by tiles (TWarModelContext.PortMovement: workers no longer stand for minutes on
  ///   a building or beside the hall); a worker offers only the buildings that the level allows, the orcs their
  ///   blacksmith (issue 253). 9: in a custom game the player starts with the units of its position (the original read
  ///   them as zero units: issue 289), so a custom game of before plays differently. 10: a moving unit that the
  ///   avoidance keeps still for 2 seconds goes to the nearest free tile (TWarStuckEscape), and the introduction and the
  ///   endings start from their first frame after the black of the transition (the introduction no longer skips its
  ///   first 0.3 s, so a game that played it goes on 0.3 s later; the endings come after 1 s of black: issue 253).
  ///   11: the step to the free tile is only for peasants and peons, the soldiers stand as before 10 (issue 253)
  /// </summary>
  WAR_SAVE_MODEL_VERSION = 11;
  /// <summary>The bit of TWarSaveHeader.Flags that says the game played the introduction after the logo</summary>
  WAR_SAVE_FLAG_INTRODUCTION = 1;
  /// <summary>The bit of TWarSaveHeader.Flags that says a snapshot of the model follows the frames (size, then bytes)</summary>
  WAR_SAVE_FLAG_SNAPSHOT = 2;
  /// <summary>The bit of TWarSaveHeader.Flags that says the game plays the endings of the campaigns</summary>
  WAR_SAVE_FLAG_ENDINGS = 4;
  /// <summary>The most bytes a snapshot can have: far more than the entities, states and fog of a full game</summary>
  WAR_SAVE_MAX_SNAPSHOT_SIZE = 64 * 1024 * 1024;
  /// <summary>The most events one frame can hold</summary>
  WAR_SAVE_MAX_EVENTS_PER_FRAME = 4096;

implementation

end.
