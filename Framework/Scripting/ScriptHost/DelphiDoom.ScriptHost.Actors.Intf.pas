{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - what the actor functions of the scripts ask of    }
{  the engine                                                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  IScriptActorSource is the only door to the mobjs (mobj_t): a script knows   }
{  an actor by its key (a LongWord) and the key 0 means "the current actor",   }
{  the one that the engine runs the script for (IScriptActorContext). The      }
{  library builds what scripts see (invalid keys, values for an actor that is  }
{  not there, the lists of keys), the engine answers with the raw data.        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Actors.Intf;

interface

uses
  DelphiDoom.ScriptHost.Actors.KeyList,
  DelphiDoom.ScriptHost.Intf;

type
  /// <summary>
  ///   The numbers of an actor that scripts can read (and, but the last ones, write): one for each
  ///   GetActor* function that gives a number. acfX and acfY move the actor when they are written,
  ///   acfSpeed is the length of the momentum (writing it scales the momentum),
  ///   acfHealth kills it when it is written as zero or less, acfCustomDropItem turns on the flag of
  ///   the custom drop item
  /// </summary>
  TScriptActorField = (
    acfX, acfY, acfZ, acfMomX, acfMomY, acfMomZ, acfFloorZ, acfCeilingZ, acfSpeed, acfAngle, acfHealth,
    acfMass, acfHeight, acfScale, acfPushFactor, acfGravity, acfSpecial,
    acfArg1, acfArg2, acfArg3, acfArg4, acfArg5, acfWeaveIndexXY, acfWeaveIndexZ, acfFriction,
    acfPainChance, acfSpriteDX, acfSpriteDY, acfInfightingGroup, acfProjectileGroup, acfSplashGroup,
    acfCustomDropItem,
    // read only
    acfSpawnHealth, acfSector, acfMobjType, acfEditorNumber, acfState
  );

  /// <summary>The texts of an actor (the sounds are names, empty for no sound)</summary>
  TScriptActorText = (
    actTranslation, actBloodColor, actName, actName2, actSeeSound, actAttackSound, actPainSound,
    actDeathSound, actActiveSound, actCustomSound1, actCustomSound2, actCustomSound3,
    actMeleeSound
  );

  /// <summary>The actors that an actor points to</summary>
  TScriptActorRelation = (acrTarget, acrTracer, acrMaster);

  /// <summary>The lists of actors that scripts can ask for (Actors.All*)</summary>
  TScriptActorSelection = (
    acsAll, acsMonstersAlive, acsMonstersDead, acsMonsters, acsMissiles, acsEditorNumber,
    acsSector, acsSectorTag, acsType
  );

  /// <summary>The implicit actor of a script: the one that the engine is running it for</summary>
  IScriptActorContext = interface
    ['{4C8E2A71-F3D5-4B96-A018-7E5B9D2C61F3}']
    /// <summary>The key of the current actor, SCRIPT_INVALID_ID when no actor runs a script</summary>
    function CurrentKey: Cardinal;
  end;

  /// <summary>
  ///   The mobjs for the scripts. Every key can be 0 (the current actor) or SCRIPT_INVALID_ID or a
  ///   key that is no actor any more: then the methods that read answer ANotFound and the ones
  ///   that write do nothing
  /// </summary>
  IScriptActorSource = interface
    ['{9B3D5F18-6A24-4E70-8C1D-D2F47A09B35E}']
    /// <summary>The key of the actor behind the key (0 gives the current actor), SCRIPT_INVALID_ID if there is none</summary>
    function KeyOf(const AKey: Cardinal): Cardinal;
    /// <summary>
    /// Reads a numeric field of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AField">Field to read.</param>
    /// <param name="ANotFound">Value to return when no actor matches AKey.</param>
    /// <returns>The field value, or ANotFound if there is no such actor.</returns>
    function GetNumber(const AKey: Cardinal; const AField: TScriptActorField;
      const ANotFound: Integer): Integer;
    /// <summary>
    /// Reads a text field of an actor (a name, a translation, a sound name).
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AField">Text field to read.</param>
    /// <returns>The text, or an empty string if there is no such actor or the field has no value.</returns>
    function GetText(const AKey: Cardinal; const AField: TScriptActorText): string;
    /// <summary>The key of the target, tracer or master of the actor, SCRIPT_INVALID_ID if it has none</summary>
    function RelatedKey(const AKey: Cardinal; const ARelation: TScriptActorRelation): Cardinal;
    /// <summary>
    /// Reads a custom parameter of the actor by name.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AName">Name of the custom parameter.</param>
    /// <returns>The parameter value, 0 if the actor or the parameter does not exist.</returns>
    function CustomParam(const AKey: Cardinal; const AName: string): Integer;
    /// <summary>One of the flags of the actor (the number is the one of the flags of the scripts)</summary>
    function CheckFlag(const AKey: Cardinal; const AFlag: Cardinal): Boolean;
    /// <summary>The distance between two actors, 0 if one is not there (the squares are 32 bit integers: they wrap)</summary>
    function Distance(const AKey1, AKey2: Cardinal; const AWithZ: Boolean): Integer;
    /// <summary>The number of the player that the actor is, -1 if it is no player or the player is not in the game</summary>
    function PlayerNumber(const AKey: Cardinal): Integer;
    /// <summary>The number of mobj types</summary>
    function MobjTypeCount: Integer;
    /// <summary>
    /// Finds a mobj type by its name.
    /// </summary>
    /// <param name="AName">Name of the mobj type as the engine defines it.</param>
    /// <returns>The mobj type index, or a negative value when the name is unknown.</returns>
    function MobjTypeFromName(const AName: string): Integer;
    /// <summary>
    /// Finds a mobj type by its editor (doomednum) number.
    /// </summary>
    /// <param name="ANumber">Editor number of the thing.</param>
    /// <returns>The mobj type index, or a negative value when no type has that number.</returns>
    function MobjTypeFromEditorNumber(const ANumber: Integer): Integer;
    /// <summary>Whether the first actor sees the second one; both are actors that exist</summary>
    function CheckSight(const AKey1, AKey2: Cardinal): Boolean;
    /// <summary>True if the key is an actor (0 is the current one, if there is one)</summary>
    function Exists(const AKey: Cardinal): Boolean;
    /// <summary>Writes a number of an actor (the library does not give the read only ones)</summary>
    procedure SetNumber(const AKey: Cardinal; const AField: TScriptActorField; const AValue: Integer);
    /// <summary>
    /// Writes a text field of an actor; only the translation and the blood color are writable, other
    /// fields are ignored.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AField">Text field to write.</param>
    /// <param name="AValue">New text.</param>
    procedure SetText(const AKey: Cardinal; const AField: TScriptActorText; const AValue: string);
    /// <summary>Makes the actor of ATargetKey (0 is the current one, SCRIPT_INVALID_ID none) the target, tracer or master</summary>
    procedure SetRelated(const AKey: Cardinal; const ARelation: TScriptActorRelation;
      const ATargetKey: Cardinal);
    /// <summary>
    /// Moves an actor to a new position, relinking it in the blockmap and sector lists.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AX">New X coordinate (fixed point 16.16).</param>
    /// <param name="AY">New Y coordinate (fixed point 16.16).</param>
    /// <param name="AZ">New Z coordinate (fixed point 16.16).</param>
    procedure SetPosition(const AKey: Cardinal; const AX, AY, AZ: Integer);
    /// <summary>
    /// Writes a custom parameter of the actor by name.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AName">Name of the custom parameter.</param>
    /// <param name="AValue">New value.</param>
    procedure SetCustomParam(const AKey: Cardinal; const AName: string; const AValue: Integer);
    /// <summary>Gives back the default drop item</summary>
    procedure SetDefaultDropItem(const AKey: Cardinal);
    /// <summary>Turns a flag on or off (a number of flag that the actor has no word for does nothing)</summary>
    procedure SetFlag(const AKey: Cardinal; const AFlag: Cardinal; const AOn: Boolean);
    /// <summary>The number of states</summary>
    function StateCount: Integer;
    /// <summary>Puts the actor in a state that exists (P_SetMobjState)</summary>
    procedure SetState(const AKey: Cardinal; const AState: Integer);
    /// <summary>Plays a sound (or a random list of sounds) by name from the actor</summary>
    procedure PlayActorSound(const AKey: Cardinal; const AName: string);
    /// <summary>Plays a sound (or a random list of sounds) by name with no origin</summary>
    procedure PlayGlobalSound(const AName: string);
    /// <summary>Spawns an actor of a type that exists, the key of the new one or SCRIPT_INVALID_ID</summary>
    function Spawn(const AX, AY, AZ: Integer; const AType: Integer): Cardinal;
    /// <summary>
    /// Removes an actor from the level; nothing happens if the key matches no actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    procedure Remove(const AKey: Cardinal);
    /// <summary>Adds to the list the keys of the actors of the selection (AArgument is the sector, tag, editor number or type)</summary>
    procedure Collect(const ASelection: TScriptActorSelection; const AArgument: Integer;
      const AKeys: TScriptActorKeyList);
  end;

  /// <summary>
  ///   The actor functions of the scripts (the properties of the classes of the scripts in psi_game
  ///   call them). The functions that give a number or a text of an actor are GetNumber and GetText
  /// </summary>
  IScriptActors = interface(IScriptFunctionSection)
    /// <summary>
    /// Gives the key of the actor that is running the current script.
    /// </summary>
    /// <returns>The key of the current actor, or SCRIPT_INVALID_ID when no actor runs a script.</returns>
    ['{E2A64C90-5D17-4F83-9B26-0C8F13D7A4E5}']
    function Actor: Cardinal;
    /// <summary>
    /// Resolves a key to the key of the actor it designates, so that 0 becomes the current actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <returns>The actor key, or SCRIPT_INVALID_ID if there is none.</returns>
    function TActor(const AKey: Cardinal): Cardinal;
    /// <summary>A number of an actor; for an actor that is not there the value that scripts have always got</summary>
    function GetNumber(const AKey: Cardinal; const AField: TScriptActorField): Integer;
    /// <summary>
    /// Reads a text field of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AField">Text field to read.</param>
    /// <returns>The text, or an empty string for a missing actor.</returns>
    function GetText(const AKey: Cardinal; const AField: TScriptActorText): string;
    /// <summary>
    /// Reads the target, the tracer or the master of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="ARelation">Which link to follow.</param>
    /// <returns>The key of the related actor, or SCRIPT_INVALID_ID if it has none.</returns>
    function GetRelation(const AKey: Cardinal; const ARelation: TScriptActorRelation): Cardinal;
    /// <summary>
    /// Reads a custom parameter of an actor by name.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AName">Name of the custom parameter.</param>
    /// <returns>The parameter value, 0 if the actor or the parameter does not exist.</returns>
    function GetActorCustomParam(const AKey: Cardinal; const AName: string): Integer;
    /// <summary>
    /// Tests one flag of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AFlag">Flag number in the numbering used by scripts (32 flags for each word).</param>
    /// <returns>True if the flag is set.</returns>
    function CheckActorFlag(const AKey: Cardinal; const AFlag: Cardinal): Boolean;
    /// <summary>
    /// Measures the distance between two actors on the XY plane.
    /// </summary>
    /// <param name="AKey1">Key of the first actor.</param>
    /// <param name="AKey2">Key of the second actor.</param>
    /// <returns>Distance in fixed point 16.16 units, 0 if one of the actors does not exist.</returns>
    function GetActorDistanceXY(const AKey1, AKey2: Cardinal): Integer;
    /// <summary>
    /// Measures the distance between two actors in 3D.
    /// </summary>
    /// <param name="AKey1">Key of the first actor.</param>
    /// <param name="AKey2">Key of the second actor.</param>
    /// <returns>Distance in fixed point 16.16 units, 0 if one of the actors does not exist.</returns>
    function GetActorDistanceXYZ(const AKey1, AKey2: Cardinal): Integer;
    /// <summary>
    /// Gives the player number of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <returns>
    ///   The player number, or SCRIPT_INVALID_ID if the actor is no player or the player is not in
    ///   the game.
    /// </returns>
    function GetActorPlayer(const AKey: Cardinal): Integer;
    /// <summary>
    /// Tells whether a key designates an existing actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor if there is one.</param>
    /// <returns>True if the actor exists.</returns>
    function IsValidActor(const AKey: Cardinal): Boolean;
    /// <summary>
    /// Finds a mobj type by editor number.
    /// </summary>
    /// <param name="ANumber">Editor (doomednum) number.</param>
    /// <returns>The mobj type index, or a negative value if unknown.</returns>
    function ActorTypeFromEditorNumber(const ANumber: Integer): Integer;
    /// <summary>
    /// Finds a mobj type by name.
    /// </summary>
    /// <param name="AName">Name of the mobj type.</param>
    /// <returns>The mobj type index, or a negative value if unknown.</returns>
    function ActorTypeFromName(const AName: string): Integer;
    /// <summary>
    /// Writes a numeric field of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AField">Field to write; the read-only fields are not exposed by the library.</param>
    /// <param name="AValue">New value (fixed point 16.16 for positions, momenta and heights).</param>
    procedure SetNumber(const AKey: Cardinal; const AField: TScriptActorField; const AValue: Integer);
    /// <summary>
    /// Writes a text field of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AField">Text field to write.</param>
    /// <param name="AValue">New text.</param>
    procedure SetText(const AKey: Cardinal; const AField: TScriptActorText; const AValue: string);
    /// <summary>
    /// Makes another actor the target, the tracer or the master of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="ARelation">Which link to set.</param>
    /// <param name="ATargetKey">Key of the new related actor; SCRIPT_INVALID_ID clears the link.</param>
    procedure SetRelation(const AKey: Cardinal; const ARelation: TScriptActorRelation;
      const ATargetKey: Cardinal);
    /// <summary>
    /// Moves an actor to a new position.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AX">New X coordinate (fixed point 16.16).</param>
    /// <param name="AY">New Y coordinate (fixed point 16.16).</param>
    /// <param name="AZ">New Z coordinate (fixed point 16.16).</param>
    procedure SetActorPosition(const AKey: Cardinal; const AX, AY, AZ: Integer);
    /// <summary>
    /// Writes a custom parameter of an actor by name.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AName">Name of the custom parameter.</param>
    /// <param name="AValue">New value.</param>
    procedure SetActorCustomParam(const AKey: Cardinal; const AName: string; const AValue: Integer);
    /// <summary>
    /// Restores the default drop item of the actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    procedure SetActorDefaultDropItem(const AKey: Cardinal);
    /// <summary>
    /// Sets one flag of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AFlag">Flag number in the numbering used by scripts.</param>
    procedure SetActorFlag(const AKey: Cardinal; const AFlag: Cardinal);
    /// <summary>
    /// Clears one flag of an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AFlag">Flag number in the numbering used by scripts.</param>
    procedure UnSetActorFlag(const AKey: Cardinal; const AFlag: Cardinal);
    /// <summary>
    /// Puts an actor in a state; a state number outside the table is ignored.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AState">State index.</param>
    procedure SetActorState(const AKey: Cardinal; const AState: Integer);
    /// <summary>
    /// Plays a sound by name from an actor.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    /// <param name="AName">Sound name, or the name of a random sound list.</param>
    procedure ActorPlaySound(const AKey: Cardinal; const AName: string);
    /// <summary>
    /// Plays a sound by name with no origin, so it is heard at full volume everywhere.
    /// </summary>
    /// <param name="AName">Sound name, or the name of a random sound list.</param>
    procedure PlaySound(const AName: string);
    /// <summary>
    /// Spawns an actor of a given mobj type.
    /// </summary>
    /// <param name="AX">X coordinate (fixed point 16.16).</param>
    /// <param name="AY">Y coordinate (fixed point 16.16).</param>
    /// <param name="AZ">Z coordinate (fixed point 16.16).</param>
    /// <param name="AType">Mobj type index.</param>
    /// <returns>
    ///   The key of the new actor, or SCRIPT_INVALID_ID if the type is out of range or the spawn
    ///   fails.
    /// </returns>
    function SpawnActorType(const AX, AY, AZ: Integer; const AType: Integer): Cardinal;
    /// <summary>
    /// Spawns an actor given the editor number of its type.
    /// </summary>
    /// <param name="AX">X coordinate (fixed point 16.16).</param>
    /// <param name="AY">Y coordinate (fixed point 16.16).</param>
    /// <param name="AZ">Z coordinate (fixed point 16.16).</param>
    /// <param name="ANumber">Editor (doomednum) number.</param>
    /// <returns>The key of the new actor, or SCRIPT_INVALID_ID if no type has that number.</returns>
    function SpawnActorEditorNumber(const AX, AY, AZ: Integer; const ANumber: Integer): Cardinal;
    /// <summary>
    /// Spawns an actor given the name of its type.
    /// </summary>
    /// <param name="AX">X coordinate (fixed point 16.16).</param>
    /// <param name="AY">Y coordinate (fixed point 16.16).</param>
    /// <param name="AZ">Z coordinate (fixed point 16.16).</param>
    /// <param name="AName">Name of the mobj type.</param>
    /// <returns>The key of the new actor, or SCRIPT_INVALID_ID if the name is unknown.</returns>
    function SpawnActorName(const AX, AY, AZ: Integer; const AName: string): Cardinal;
    /// <summary>
    /// Removes an actor from the level.
    /// </summary>
    /// <param name="AKey">Actor key; 0 means the current actor.</param>
    procedure RemoveActor(const AKey: Cardinal);
    /// <summary>
    /// Tests whether the first actor can see the second one.
    /// </summary>
    /// <param name="AKey1">Key of the viewer.</param>
    /// <param name="AKey2">Key of the target.</param>
    /// <returns>True only if both actors exist and the line of sight is clear.</returns>
    function CheckActorSight(const AKey1, AKey2: Cardinal): Boolean;
    /// <summary>
    /// Lists every actor of the level.
    /// </summary>
    /// <returns>The keys of the actors.</returns>
    function AllActors: TArray<Cardinal>;
    /// <summary>
    /// Lists the monsters that are still alive.
    /// </summary>
    /// <returns>The keys of the actors.</returns>
    function AllMonstersAlive: TArray<Cardinal>;
    /// <summary>
    /// Lists the monsters that are dead.
    /// </summary>
    /// <returns>The keys of the actors.</returns>
    function AllMonstersDead: TArray<Cardinal>;
    /// <summary>
    /// Lists all monsters, alive or dead.
    /// </summary>
    /// <returns>The keys of the actors.</returns>
    function AllMonsters: TArray<Cardinal>;
    /// <summary>
    /// Lists the missiles in flight.
    /// </summary>
    /// <returns>The keys of the actors.</returns>
    function AllMissiles: TArray<Cardinal>;
    /// <summary>
    /// Lists the actors that are in a sector.
    /// </summary>
    /// <param name="ASector">Sector index.</param>
    /// <returns>The keys of the actors, empty if none.</returns>
    function AllAtSector(const ASector: Integer): TArray<Cardinal>;
    /// <summary>
    /// Lists the actors that are in the sectors with a tag.
    /// </summary>
    /// <param name="ATag">Sector tag.</param>
    /// <returns>The keys of the actors, empty if none.</returns>
    function AllAtSectorTag(const ATag: Integer): TArray<Cardinal>;
    /// <summary>
    /// Lists the actors that have a given editor number.
    /// </summary>
    /// <param name="ANumber">Editor (doomednum) number.</param>
    /// <returns>The keys of the actors, empty if none.</returns>
    function AllEditorNumber(const ANumber: Integer): TArray<Cardinal>;
    /// <summary>
    /// Lists the actors of a given mobj type.
    /// </summary>
    /// <param name="AType">Mobj type index.</param>
    /// <returns>The keys of the actors, empty if none.</returns>
    function AllType(const AType: Integer): TArray<Cardinal>;
  end;

implementation

end.
