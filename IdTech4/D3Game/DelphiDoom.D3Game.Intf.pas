{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the game asks of the rest of the     }
{  engine                                                                      }
{                                                                              }
{  The services that the C++ game reaches through globals (gameLocal's         }
{  Printf, declManager, program, idEvent, g_skill...) are small interfaces     }
{  here. Nothing in this unit is a port of one file of the original.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>
  ///   The output of the game: <c>idGameLocal::Printf</c>, <c>Warning</c> and the message of <c>Error</c>. The text is
  ///   already formatted (it ends in a line feed where the original's does). <c>Error</c> only reports: the game
  ///   raises <c>ED3GameException</c> itself, as <c>common->Error</c> does not return.
  /// </summary>
  ID3GamePrinter = interface
    ['{5B7C2E10-93A4-4D18-A6F5-0C81D3E7B942}']
    /// <summary>idGameLocal::Printf</summary>
    procedure Printf(const AText: AnsiString);
    /// <summary>idGameLocal::Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>The message of idGameLocal::Error</summary>
    procedure Error(const AText: AnsiString);
  end;

  /// <summary>An <c>idDeclEntityDef</c>: the name, the index in the declaration table and the dictionary of defaults</summary>
  // stile-ok: S05 le interfacce piccole del gioco stanno insieme nella unit Intf
  ID3EntityDef = interface
    ['{E3A19D54-27C0-4B6A-8F31-D5B0A7C2E968}']
    /// <summary>The name of the declaration</summary>
    function GetName: AnsiString;
    /// <summary>The index in the declaration table</summary>
    function GetIndex: Integer;
    /// <summary>The dictionary of the defaults</summary>
    function GetDict: TIdDict;
  end;

  /// <summary><c>declManager->FindType( DECL_ENTITYDEF, ... )</c> and <c>DeclByIndex</c></summary>
  ID3EntityDefs = interface
    ['{0C58B7E2-4D19-48F3-A2D6-91E4B30C7A85}']
    /// <summary>The entityDef of that name (case-insensitive) or nil; never makes a default</summary>
    function FindEntityDef(const AName: AnsiString): ID3EntityDef;
    /// <summary>The entityDef of that index, nil if none</summary>
    function FindEntityDefByIndex(const AIndex: Integer): ID3EntityDef;
  end;

  /// <summary>
  ///   The script functions that an entityDef can name in <c>spawnfunc</c>: <c>program.FindFunction</c> and a new thread
  ///   with <c>DelayedStart( 0 )</c>
  /// </summary>
  ID3SpawnFunctions = interface
    ['{9D2F6A83-1E57-4C04-B8A9-3F7C50D1E264}']
    /// <summary>False if the program has no such function</summary>
    function StartSpawnFunction(const AName: AnsiString): Boolean;
  end;

  /// <summary><c>gameLocal.program.SetEntity( name, ent )</c>: the entity a <c>$name</c> of a script stands for</summary>
  ID3ScriptNames = interface
    ['{47E81C09-B2D6-4F35-9A70-6C13E8D5A2F1}']
    /// <summary>The number of the entity, or -1 (<c>NULL</c>) to take the name away</summary>
    procedure SetEntity(const AName: AnsiString; const AEntityNumber: Integer);
  end;

  /// <summary>The entities of the map file, as <c>idMapFile::GetEntity( i )->epairs</c></summary>
  ID3MapSource = interface
    ['{B1F40D76-5A82-4E93-8C2B-07D9E6A31F58}']
    /// <summary>idMapFile::GetNumEntities</summary>
    function GetNumEntities: Integer;
    /// <summary>The pairs of the entity of that index</summary>
    function GetEntityEpairs(const AIndex: Integer): TIdDict;
  end;

  /// <summary>The cvars the game reads</summary>
  ID3GameSettings = interface
    ['{6A93E5C1-0D47-4B28-B15F-C8E2A7D9304B}']
    /// <summary>g_skill</summary>
    function GetSkill: Integer;
    /// <summary>gameLocal.isMultiplayer</summary>
    function GetIsMultiplayer: Boolean;
    /// <summary>g_cinematic</summary>
    function GetCinematicEnabled: Boolean;
  end;

  /// <summary>
  ///   What the map set-up calls that this phase does not port: <c>SetSkill</c>, <c>CacheDictionaryMedia</c>,
  ///   <c>SpreadLocations</c>, <c>RandomizeInitialSpawns</c>, the <c>r_skipSpecular</c> cvar and
  ///   <c>idEvent::ServiceEvents</c> (which runs the main script of the map)
  /// </summary>
  ID3MapSteps = interface
    ['{D40B7F92-83E1-4C65-A09D-1B52C6E8F37A}']
    /// <summary>idGameLocal::SetSkill</summary>
    procedure SetSkill(const ASkill: Integer);
    /// <summary>idGameLocal::CacheDictionaryMedia</summary>
    procedure CacheDictionaryMedia(const ADict: TIdDict);
    /// <summary>idGameLocal::SpreadLocations</summary>
    procedure SpreadLocations;
    /// <summary>idGameLocal::RandomizeInitialSpawns</summary>
    procedure RandomizeInitialSpawns;
    /// <summary>The r_skipSpecular cvar</summary>
    procedure SetSkipSpecular(const AValue: Boolean);
    /// <summary>idEvent::ServiceEvents</summary>
    procedure ServiceEvents;
  end;

  /// <summary>
  ///   Who wants to know when an entity enters or leaves the table of the game (the script system keeps its own table of
  ///   the entities that a script can name; the original had one table, <c>gameLocal.entities</c>)
  /// </summary>
  ID3EntityObserver = interface
    ['{3C91E7A8-5D06-4B2F-A4E3-8B07F15C92D6}']
    /// <summary>The entity has its number and spawn id; it has no name yet</summary>
    procedure EntityRegistered(const AEntity: TObject; const AEntityNumber: Integer);
    /// <summary>The entity is leaving the table (the number is still its own)</summary>
    procedure EntityUnregistered(const AEntityNumber: Integer);
  end;

  /// <summary><c>idEvent::CancelEvents( this )</c> of the destructor of <c>idClass</c></summary>
  ID3EventCanceller = interface
    ['{28C6A1E5-7F03-4D9B-B4E8-A5D1930C72F6}']
    /// <summary>Cancels every pending event of the object</summary>
    procedure CancelEvents(const AObject: TObject);
  end;

  /// <summary><c>idClass::PostEventMS</c> (used by the <c>remove</c> event of <c>idClass</c>)</summary>
  ID3EventPoster = interface
    ['{F7054B38-C19E-4A62-83D7-52E0A6B91C4D}']
    /// <summary>Posts an event with no arguments</summary>
    procedure PostEventMS(const AObject: TObject; const AEvent: TDoomScriptEventDef; const ATime: Integer);
  end;

  /// <summary>
  ///   <c>idEvent::Post</c> with arguments and <c>idClass::CancelEvents( ev )</c>: what the entity classes (triggers,
  ///   movers) post to themselves. Entity arguments are entity numbers (-1: none); the queue resolves them by spawn id.
  /// </summary>
  ID3EventQueue = interface
    ['{8E3B52A1-6C07-4D94-B1F8-2A5D90C3E746}']
    /// <summary>Posts an event after a time in milliseconds</summary>
    procedure PostEventMS(const AObject: TObject; const AEvent: TDoomScriptEventDef; const ATime: Integer;
      const AArgs: array of TDoomScriptEventArg);
    /// <summary>Posts an event after a time in seconds</summary>
    procedure PostEventSec(const AObject: TObject; const AEvent: TDoomScriptEventDef; const ASeconds: Single;
      const AArgs: array of TDoomScriptEventArg);
    /// <summary>Cancels the pending events of an object that are this event</summary>
    procedure CancelEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef);
  end;

  /// <summary><c>gameLocal.program.FindFunction( name )</c> (the call itself is <c>ID3SpawnFunctions</c>)</summary>
  ID3ScriptFunctions = interface
    ['{5A71D0C4-93E2-4B68-A7F5-C1E83B04D926}']
    /// <summary>Whether the program has a function of that name</summary>
    function HasFunction(const AName: AnsiString): Boolean;
  end;

  /// <summary>
  ///   What an event handler reaches of the thread that called it: <c>idThread::ReturnFloat/Int/String/Vector/Entity</c>,
  ///   <c>CurrentThreadNum</c> (0 if no thread) and <c>ObjectMoveDone</c>
  /// </summary>
  ID3ScriptThreads = interface
    ['{C20F8B63-4E15-47A9-9D3C-70B6A1E5F284}']
    /// <summary>idThread::ReturnFloat</summary>
    procedure ReturnFloat(const AValue: Single);
    /// <summary>idThread::ReturnInt</summary>
    procedure ReturnInteger(const AValue: Integer);
    /// <summary>idThread::ReturnString</summary>
    procedure ReturnString(const AText: AnsiString);
    /// <summary>idThread::ReturnVector</summary>
    procedure ReturnVector(const AValue: TIdVec3);
    /// <summary>idThread::ReturnEntity</summary>
    procedure ReturnEntity(const AEntityNumber: Integer);
    /// <summary>The number of the running thread, 0 if none</summary>
    function CurrentThreadNum: Integer;
    /// <summary>idThread::ObjectMoveDone</summary>
    procedure ObjectMoveDone(const AThreadNum, AEntityNumber: Integer);
    /// <summary>
    ///   idThread::BeginMultiFrameEvent for the running thread: the same event is called again the next frame
    ///   until it ends. False if it had already begun
    /// </summary>
    function BeginMultiFrameEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef): Boolean;
    /// <summary>idThread::EndMultiFrameEvent for the running thread</summary>
    procedure EndMultiFrameEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef);
  end;

  /// <summary>The script objects of the entities (<c>idEntity::scriptObject</c>)</summary>
  ID3ScriptObjects = interface
    ['{5E0B7C42-9A1D-4F68-B3E5-2C74D1A806F9}']
    /// <summary>
    ///   idScriptObject::SetType: the entity of that number gets the data, all zero, of an object of the type; false if
    ///   the program has no such object type. No constructor runs.
    /// </summary>
    function SetType(const AEntityNumber: Integer; const ATypeName: AnsiString): Boolean;
  end;

  /// <summary>
  ///   <c>fileSystem->ReadFile( name )</c> and <c>gameLocal.program.CompileFile( name )</c>: the script of a level,
  ///   that <c>idWorldspawn</c> compiles when the map has one
  /// </summary>
  ID3LevelScripts = interface
    ['{B7D14A63-0E82-4F59-9C37-5A1E8D20C4B6}']
    /// <summary>False, and nothing compiled, if the file does not exist or is empty</summary>
    function CompileLevelScript(const AFileName: AnsiString): Boolean;
  end;

  /// <summary>The cvars that <c>idWorldspawn</c> writes from the keys of the map</summary>
  ID3WorldCVars = interface
    ['{19F6C0E8-7A35-4D1B-86C2-E4B09F53A7D1}']
    /// <summary>g_gravity</summary>
    procedure SetGravity(const AValue: Single);
    /// <summary>pm_stamina</summary>
    procedure SetStamina(const AValue: Single);
  end;

implementation

end.
