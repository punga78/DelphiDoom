{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptActorSource                                }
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
unit DelphiDoom.ScriptHost.ScriptActorSource.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.Actors.KeyList, DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.Actors.Intf;

type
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

implementation

end.
