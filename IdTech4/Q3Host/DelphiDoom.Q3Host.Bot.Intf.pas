{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the contracts of the bot library       }
{  bridge (the BOTLIB system calls of qagame)                                  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_bot.c,       }
{  botlib.h, be_interface.c. Copyright (C) 1999-2005 Id Software, Inc. This    }
{  unit is derived from the Quake III Arena source code and is therefore       }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Bot.Intf;

interface

uses
  System.SysUtils, DelphiDoom.Qvm.Intf, DelphiDoom.MathCore.Types, DelphiDoom.BotAi.Import.Intf, DelphiDoom.BotAi.Facade.Intf,
  DelphiDoom.Aas.Types, DelphiDoom.Aas.Route.Types, DelphiDoom.Aas.Move.Types, DelphiDoom.Aas.Entity.Types;

type
  /// <summary>
  ///   What the bot library asks of the server and is not the world (sv_bot.c and sv_client.c): the commands of a
  ///   bot, the reliable commands the bot "receives", the entities of its last snapshot and its user command
  /// </summary>
  IQ3HostBotServer = interface
    ['{B2D84F31-6A07-4E95-8C13-5F0A7D9E2B46}']
    /// <summary>
    ///   BotClientCommand: SV_ExecuteClientCommand( client, command, qtrue ). The machine is the game that is
    ///   calling: the command ends in it (GAME_CLIENT_COMMAND, a nested call)
    /// </summary>
    procedure ClientCommand(const AMachine: IQvmMachine; AClient: Integer; const ACommand: AnsiString);
    /// <summary>
    ///   SV_BotGetConsoleMessage: the next reliable server command of the client that it has not seen (False when
    ///   there is none)
    /// </summary>
    function ConsoleMessage(AClient: Integer; out AText: AnsiString): Boolean;
    /// <summary>SV_BotGetSnapshotEntity: the number of the sequence-th entity of the last snapshot, -1 past the end</summary>
    function SnapshotEntity(AClient, ASequence: Integer): Integer;
    /// <summary>
    ///   SV_ClientThink, the first part: the 24 bytes become the last user command of the client; True if the client
    ///   is active (the caller then makes the game think: GAME_CLIENT_THINK)
    /// </summary>
    function UserCommand(AClient: Integer; const ACommand: TBytes): Boolean;
  end;

  /// <summary>
  ///   What the engine gives to the bridge of the bot library. Without Files the group of system calls is not
  ///   registered. A nil Server answers as a server with no clients that ever received a command or a snapshot
  /// </summary>
  TQ3HostBotServices = record
    /// <summary>The botfiles of the game ("botfiles/syn.c", the characters, the weights, the .aas of the maps)</summary>
    Files: IBotFileSource;
    Server: IQ3HostBotServer;
    /// <summary>random() of the library; nil is the generator of the Microsoft C runtime, seed 1</summary>
    Random: IBotRandom;
  end;

  /// <summary>
  ///   The AAS half of the botlib export table (aas_export_t of botlib.h) with the guards of the C when no map is
  ///   loaded or the AAS is not initialized
  /// </summary>
  IQ3BotAas = interface
    ['{B2D84F31-6A07-4E95-8C13-5F0A7D9E2B47}']
    /// <summary>AAS_EntityInfo: zeroed (with a message) when the AAS is not initialized or the entity is out of range</summary>
    function EntityInfo(AEntity: Integer): TAasEntityInfo;
    /// <summary>
    ///   aasworld.initialized: True when the AAS of the map has finished its initialization (the routing
    ///   exists).
    /// </summary>
    function Initialized: Boolean;
    /// <summary>
    ///   AAS_PresenceTypeBoundingBox: the mins and maxs of the player box of a presence type (normal or
    ///   crouch).
    /// </summary>
    procedure PresenceTypeBoundingBox(APresenceType: Integer; out AMins, AMaxs: TVec3);
    /// <summary>aasworld.time: the time of the last frame given to the library, in seconds.</summary>
    function Time: Single;
    /// <summary>AAS_PointAreaNum: the area that contains the point; 0 when no map is loaded.</summary>
    function PointAreaNum(const APoint: TVec3): Integer;
    /// <summary>AAS_PointReachabilityAreaIndex; a nil point is the total of the reachability areas of all the clusters</summary>
    function PointReachabilityAreaIndex(const APoint: PVec3): Integer;
    /// <summary>
    ///   AAS_TraceAreas: the areas crossed by the line from AStart to AEnd (at most AMaxAreas) and the
    ///   points where each is entered; returns how many, 0 when no map is loaded.
    /// </summary>
    function TraceAreas(const AStart, AEnd: TVec3; AMaxAreas: Integer; out AAreas: TArray<Integer>;
      out APoints: TArray<TVec3>): Integer;
    /// <summary>
    ///   AAS_BBoxAreas: the areas touched by the box (at most AMaxAreas); nil when no map is loaded.
    /// </summary>
    function BBoxAreas(const AAbsMins, AAbsMaxs: TVec3; AMaxAreas: Integer): TArray<Integer>;
    /// <summary>AAS_AreaInfo: sizeof( aas_areainfo_t ) or 0 (and AInfo untouched)</summary>
    function AreaInfo(AAreaNum: Integer; out AInfo: TAasAreaInfo): Integer;
    /// <summary>
    ///   AAS_PointContents: the contents flags of the point, from SV_PointContents against the world and
    ///   the entities of the game.
    /// </summary>
    function PointContents(const APoint: TVec3): Integer;
    /// <summary>
    ///   AAS_NextBSPEntity: the BSP entity after AEntity (0 starts the walk); 0 at the end or when there
    ///   are no BSP entities.
    /// </summary>
    function NextBspEntity(AEntity: Integer): Integer;
    /// <summary>
    ///   AAS_ValueForBSPEpairKey: the text of key AKey of a BSP entity, cut to ASize - 1 characters;
    ///   False when the key is missing or there are no BSP entities.
    /// </summary>
    function ValueForBspEpairKey(AEntity: Integer; const AKey: AnsiString; out AValue: AnsiString;
      ASize: Integer): Boolean;
    /// <summary>
    ///   AAS_VectorForBSPEpairKey: the key of a BSP entity read as three numbers; False when the key is
    ///   missing.
    /// </summary>
    function VectorForBspEpairKey(AEntity: Integer; const AKey: AnsiString; out AValue: TVec3): Boolean;
    /// <summary>
    ///   AAS_FloatForBSPEpairKey: the key of a BSP entity read as a number; False when the key is
    ///   missing.
    /// </summary>
    function FloatForBspEpairKey(AEntity: Integer; const AKey: AnsiString; out AValue: Single): Boolean;
    /// <summary>
    ///   AAS_IntForBSPEpairKey: the key of a BSP entity read as an integer; False when the key is
    ///   missing.
    /// </summary>
    function IntForBspEpairKey(AEntity: Integer; const AKey: AnsiString; out AValue: Integer): Boolean;
    /// <summary>
    ///   AAS_AreaReachability: the number of reachabilities that leave the area; 0 when no map is loaded.
    /// </summary>
    function AreaReachability(AAreaNum: Integer): Integer;
    /// <summary>
    ///   AAS_AreaTravelTimeToGoalArea: the travel time from the area (or from AOrigin, which may be nil)
    ///   to the goal area; 0 when there is no route or no routing yet.
    /// </summary>
    function AreaTravelTimeToGoalArea(AAreaNum: Integer; const AOrigin: PVec3; AGoalAreaNum,
      ATravelFlags: Integer): Integer;
    /// <summary>
    ///   AAS_EnableRoutingArea: enables or disables an area for the routing; 0 while the routing does not
    ///   exist yet.
    /// </summary>
    function EnableRoutingArea(AAreaNum, AEnable: Integer): Integer;
    /// <summary>
    ///   AAS_PredictRoute: follows the route from the area to the goal until a stop event and fills
    ///   ARoute; see the implementation for the answer without routing.
    /// </summary>
    function PredictRoute(var ARoute: TAasPredictRoute; AAreaNum: Integer; const AOrigin: TVec3; AGoalAreaNum,
      ATravelFlags, AMaxAreas, AMaxTime, AStopEvent, AStopContents, AStopTravelFlags, AStopAreaNum: Integer): Boolean;
    /// <summary>
    ///   AAS_AlternativeRouteGoals: fills AGoals with up to AMaxGoals goals of alternative routes and
    ///   returns how many.
    /// </summary>
    function AlternativeRouteGoals(const AStart: TVec3; AStartAreaNum: Integer; const AGoal: TVec3; AGoalAreaNum,
      ATravelFlags: Integer; var AGoals: TArray<TAasAltRouteGoal>; AMaxGoals, AType: Integer): Integer;
    /// <summary>AAS_Swimming: True when the point 2 units under AOrigin is in water, slime or lava.</summary>
    function Swimming(const AOrigin: TVec3): Boolean;
    /// <summary>
    ///   AAS_PredictClientMovement: simulates the movement of a client for up to AMaxFrames frames and
    ///   fills AMove; False when there is no map.
    /// </summary>
    function PredictClientMovement(out AMove: TAasClientMove; AEntityNum: Integer; const AOrigin: TVec3;
      APresenceType: Integer; AOnGround: Boolean; const AVelocity, ACmdMove: TVec3; ACmdFrames, AMaxFrames: Integer;
      AFrameTime: Single; AStopEvent, AStopAreaNum: Integer; AVisualize: Boolean): Boolean;
  end;

  /// <summary>
  ///   The bot library of the game (botlib_export_t: be_interface.c): Setup, Shutdown, library variables, the frame,
  ///   the map and the entities, and the systems that live between a Setup and a Shutdown. Ai and Aas are nil
  ///   until the library is set up; a call before Setup prints the message of the C and answers BLERR_LIBRARYNOTSETUP
  /// </summary>
  IQ3BotLibrary = interface
    ['{B2D84F31-6A07-4E95-8C13-5F0A7D9E2B48}']
    /// <summary>
    ///   The module that makes the call that is being answered: its memory holds the entities of the world the
    ///   library traces through, and it is the game that receives the commands of the bots
    /// </summary>
    procedure Attach(const AMachine: IQvmMachine);
    /// <summary>True between a successful Setup and the next Shutdown.</summary>
    function IsSetup: Boolean;
    /// <summary>Export_BotLibSetup: the BLERR_ code of the first system that fails to set up</summary>
    function Setup: Integer;
    /// <summary>
    ///   Export_BotLibShutdown: shuts the systems down and clears the library variables;
    ///   Q3BOT_BLERR_LIBRARYNOTSETUP when not set up.
    /// </summary>
    function Shutdown: Integer;
    /// <summary>Export_BotLibVarSet: sets a library variable, creating it when missing.</summary>
    function LibVarSet(const AName, AValue: AnsiString): Integer;
    /// <summary>
    ///   Export_BotLibVarGet: the text of a library variable without creating it, cut to ASize - 1
    ///   characters.
    /// </summary>
    function LibVarGet(const AName: AnsiString; ASize: Integer): AnsiString;
    /// <summary>
    ///   Export_BotLibStartFrame: advances the library to ATime (seconds); Q3BOT_BLERR_LIBRARYNOTSETUP
    ///   before Setup.
    /// </summary>
    function StartFrame(ATime: Single): Integer;
    /// <summary>Export_BotLibLoadMap: loads the AAS of the map; Q3BOT_BLERR_LIBRARYNOTSETUP before Setup.</summary>
    function LoadMap(const AMapName: AnsiString): Integer;
    /// <summary>Export_BotLibUpdateEntity; a nil state unlinks the entity</summary>
    function UpdateEntity(AEntity: Integer; const AState: PBotEntityState): Integer;
    /// <summary>The systems of the bot AI; nil until Setup.</summary>
    function Ai: IBotAi;
    /// <summary>The AAS exports (aas_export_t); nil until Setup.</summary>
    function Aas: IQ3BotAas;
  end;

const
  /// <summary>BLERR_LIBRARYNOTSETUP, BLERR_INVALIDENTITYNUMBER of botlib.h</summary>
  Q3BOT_BLERR_LIBRARYNOTSETUP = 1;
  Q3BOT_BLERR_INVALIDENTITYNUMBER = 2;

implementation

end.
