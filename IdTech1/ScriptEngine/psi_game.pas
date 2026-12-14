//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Pascal Script RTL - Game Definitions
//  Actors - Vertexes - Lines - Sides - Sectors - Players - Mobjinfo
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit psi_game;
{$I Doom32.inc}

interface

uses
  d_delphi,
  p_mobj_h,
  p_mobjlist,
  info_h,
  m_fixed,
  tables,
  psi_system,
  DelphiDoom.Engine.Script.ActorContext.Intf,
  DelphiDoom.ScriptHost.Actors.Intf,
  DelphiDoom.ScriptHost.Classes.Intf,
  DelphiDoom.ScriptHost.MobjInfo.Intf,
  DelphiDoom.ScriptHost.Players.Intf,
  DelphiDoom.ScriptHost.World.Intf,
  ps_compiler,
  ps_runtime;

//==============================================================================
//
// PS_ConfigureMobjFunctions
// The classes of the mobjinfo and player functions (the properties of the
// classes of the scripts call the first)
//
//==============================================================================
procedure PS_ConfigureMobjFunctions(const AMobjInfo: IScriptMobjInfo;
  const APlayers: IScriptPlayers);

//==============================================================================
//
// PS_MobjInfo
//
//==============================================================================
function PS_MobjInfo: IScriptMobjInfo;

//==============================================================================
//
// PS_Players
//
//==============================================================================
function PS_Players: IScriptPlayers;

//==============================================================================
//
// PS_ConfigureWorldFunctions
// The classes of the vertex, side, line and sector functions (the properties
// of the classes of the scripts call them)
//
//==============================================================================
procedure PS_ConfigureWorldFunctions(const AVertices: IScriptVertices;
  const ASides: IScriptSides; const ALines: IScriptLines;
  const ASectors: IScriptSectors);

//==============================================================================
//
// PS_Vertices
//
//==============================================================================
function PS_Vertices: IScriptVertices;

//==============================================================================
//
// PS_Sides
//
//==============================================================================
function PS_Sides: IScriptSides;

//==============================================================================
//
// PS_Lines
//
//==============================================================================
function PS_Lines: IScriptLines;

//==============================================================================
//
// PS_Sectors
//
//==============================================================================
function PS_Sectors: IScriptSectors;

//==============================================================================
//
// PS_ConfigureActorFunctions
// The class of the actor functions and the implicit actor of the scripts (the
// properties of the classes of the scripts call the first; PS_Event* and
// A_RunScript enter and leave the second)
//
//==============================================================================
procedure PS_ConfigureActorFunctions(const AActors: IScriptActors;
  const AContext: IEngineScriptActorContext);

//==============================================================================
//
// PS_Actors
//
//==============================================================================
function PS_Actors: IScriptActors;

//==============================================================================
//
// PS_ActorContext
//
//==============================================================================
function PS_ActorContext: IEngineScriptActorContext;

// ---------------------------- ACTORS -----------------------------------------

//==============================================================================
//
// PS_KeyFromMobj
//
//==============================================================================
function PS_KeyFromMobj(const AActor: Pmobj_t): LongWord;

type
  TActorArray = array of LongWord;

// ------------------------------- MAP -----------------------------------------

//==============================================================================
//
// PS_P_PointOnLineSide
//
//==============================================================================
function PS_P_PointOnLineSide(AX: Integer; AY: Integer; ALine: integer): Integer;

//==============================================================================
//
// PS_R_PointInSector
//
//==============================================================================
function PS_R_PointInSector(const AX: Integer; const AY: Integer): Integer;

//==============================================================================
//
// PS_R_PointInSubSector
//
//==============================================================================
function PS_R_PointInSubSector(const AX: Integer; const AY: Integer): Integer;

// -------------------------- VERTEXES -----------------------------------------

// ----------------------------- SIDES -----------------------------------------

// ----------------------------- LINES -----------------------------------------

// --------------------------- SECTORS -----------------------------------------

// --------------------------- PLAYERS -----------------------------------------


// -------------------------- TEXTURES -----------------------------------------

//==============================================================================
//
// _textureidfromname
// The number of a texture by name (the texture functions of the scripts are
// TScriptTextures, the keyboard ones TScriptKeys, the game ones TScriptGameInfo)
//
//==============================================================================
function _textureidfromname(const AName: string): Integer;

// ----------------------------- MOBJS -----------------------------------------

//==============================================================================
//
// PS_GetMobjInfoFlag
//
//==============================================================================
function PS_GetMobjInfoFlag(const AMobjType: Integer; const AFlag: integer): Boolean;

// ---------------------- REGISTRATION -----------------------------------------

//==============================================================================
//
// PS_DescribeGameClasses
// The classes of the scripts of the game (Actors, Lines, Sectors...) for the
// compiler and the interpreter
//
//==============================================================================
procedure PS_DescribeGameClasses(const ACatalog: IScriptClassCatalog);

//==============================================================================
//
// PS_InitGameImport
//
//==============================================================================
procedure PS_InitGameImport;

//==============================================================================
//
// PS_ShutDownGameImport
//
//==============================================================================
procedure PS_ShutDownGameImport;

const
  ACTOR_INVALID = MAXKEY;
  PLAYER_INVALID = MAXKEY;
  MOBJTYPE_INVALID = MAXKEY;
  STATE_INVALID = MAXKEY;
  EDITORNUMBER_INVALID = MAXKEY;
  EDITORNUMBER_UNKNOWN = -1;
  TEXTURE_INVALID = MAXKEY;
  FLAT_INVALID = MAXKEY;
  SECTOR_INVALID = MAXKEY;
  LINE_INVALID = MAXKEY;
  SIDE_INVALID = MAXKEY;
  VERTEX_INVALID = MAXKEY;
  LIGHTLEVEL_INVALID = MAXKEY;

type
  TRTLActor = class(TObject)
  public
    procedure PlaySound(const snd: string);
    procedure Remove;
    procedure SetPosition(const x, y, z: Integer);
  end;

  TRTLActors = class(TObject)
  protected
    function GetActorKey(key: LongWord): LongWord;
  public
    function AllActors: TActorArray;
    function AllMonstersAlive: TActorArray;
    function AllMonstersDead: TActorArray;
    function AllMonsters: TActorArray;
    function AllMissiles: TActorArray;
    function AllAtSector(const sec: Integer): TActorArray;
    function AllAtSectorTag(const tag: Integer): TActorArray;
    function AllEditorNumber(const dn: Integer): TActorArray;
    function AllType(const typ: Integer): TActorArray;
    property Actor[key: LongWord]: LongWord read GetActorKey; default;
  end;

type
  TRTLVertex = class(TObject);

  TRTLVertexes = class(TObject)
  protected
    function GetVertex(id: Integer): TRTLVertex;
  public
    property Vertex[id: Integer]: TRTLVertex read GetVertex; default;
  end;

type
  TRTLSide = class(TObject);

  TRTLSides = class(TObject)
  protected
    function GetSide(id: Integer): TRTLSide;
  public
    property Side[id: Integer]: TRTLSide read GetSide; default;
  end;

type
  TRTLLine = class(TObject);

  TRTLLines = class(TObject)
  protected
    function GetLine(id: Integer): TRTLLine;
  public
    property Line[id: Integer]: TRTLLine read GetLine; default;
  end;

type
  TRTLSector = class(TObject)
  public
    procedure PlaySound(const snd: string);
    procedure MoveZ(const dz: Integer);
    procedure SetFloorSlope(const x1, y1, z1: Integer; const x2, y2, z2: Integer; const x3, y3, z3: Integer);
    procedure SetCeilingSlope(const x1, y1, z1: Integer; const x2, y2, z2: Integer; const x3, y3, z3: Integer);
  end;

  TRTLSectors = class(TObject)
  protected
    function GetSector(id: Integer): TRTLSector;
  public
    property Sector[id: Integer]: TRTLSector read GetSector; default;
  end;

type
  TRTLMobjInfoItem = class(TObject);

  TRTLMobjInfo = class(TObject)
  protected
    function GetItem(id: Integer): TRTLMobjInfoItem;
  public
    property Item[id: Integer]: TRTLMobjInfoItem read GetItem; default;
  end;

type
  /// <summary>
  ///   The routines of PS_GAME in the engine, as static methods with the names of the old free routines (issue #266): the
  ///   entries given by the composition root, the accessors of the properties of the classes of the scripts and the
  ///   registration of those classes. The old names stay in the interface as one line delegates
  /// </summary>
  TScriptGameImports = class sealed
  strict private type
    // the word of the flags of a mobj type and the bit of the flag in it
    TFlagResult = record
      flags: PInteger;
      flag: Integer;
    end;
  strict private
    class procedure TRTLActorkey_R(Self: TRTLActor; var AValue: LongWord); static;
    class procedure TRTLActorTarget_W(Self: TRTLActor; const AValue: TRTLActor); static;
    class procedure TRTLActorTarget_R(Self: TRTLActor; var AValue: TRTLActor); static;
    class procedure TRTLActorTracer_W(Self: TRTLActor; const AValue: TRTLActor); static;
    class procedure TRTLActorTracer_R(Self: TRTLActor; var AValue: TRTLActor); static;
    class procedure TRTLActorMaster_W(Self: TRTLActor; const AValue: TRTLActor); static;
    class procedure TRTLActorMaster_R(Self: TRTLActor; var AValue: TRTLActor); static;
    class procedure TRTLActorX_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorX_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorY_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorY_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorZ_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorZ_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorMOMX_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorMOMX_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorMOMY_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorMOMY_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorMOMZ_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorMOMZ_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorFloorZ_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorFloorZ_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorCeilingZ_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorCeilingZ_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSpeed_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorSpeed_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorAngle_W(Self: TRTLActor; const AValue: LongWord); static;
    class procedure TRTLActorAngle_R(Self: TRTLActor; var AValue: LongWord); static;
    class procedure TRTLActorSector_R(Self: TRTLActor; var AValue: TRTLSector); static;
    class procedure TRTLActorHealth_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorHealth_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorHeight_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorHeight_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSpawnHealth_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorMass_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorMass_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorCustomParams_W(Self: TRTLActor; const AValue: Integer; const AIndex: string); static;
    class procedure TRTLActorCustomParams_R(Self: TRTLActor; var AValue: Integer; const AIndex: string); static;
    class procedure TRTLActorCustomDropItem_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorCustomDropItem_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorPushFactor_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorPushFactor_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorScale_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorScale_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorGravity_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorGravity_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSpecial_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorSpecial_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorArg1_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorArg1_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorArg2_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorArg2_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorArg3_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorArg3_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorArg4_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorArg4_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorArg5_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorArg5_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorWeaveIndexXY_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorWeaveIndexXY_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorWeaveIndexZ_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorWeaveIndexZ_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorFriction_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorFriction_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorPainChance_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorPainChance_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSpriteDX_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorSpriteDX_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSpriteDY_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorSpriteDY_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorInfightingGroup_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorInfightingGroup_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorProjectileGroup_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorProjectileGroup_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSplashGroup_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorSplashGroup_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorTranslation_W(Self: TRTLActor; const AValue: string); static;
    class procedure TRTLActorTranslation_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorBloodColor_W(Self: TRTLActor; const AValue: string); static;
    class procedure TRTLActorBloodColor_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorFlags_W(Self: TRTLActor; const AValue: Boolean; const AIndex: LongWord); static;
    class procedure TRTLActorFlags_R(Self: TRTLActor; var AValue: Boolean; const AIndex: LongWord); static;
    class procedure TRTLActorName_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorName2_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorPlayer_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorMobjType_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorEditorNumber_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorSeeSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorAttackSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorPainSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorDeathSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorActiveSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorCustomSound1_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorCustomSound2_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorCustomSound3_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorMeleeSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorRipSound_R(Self: TRTLActor; var AValue: string); static;
    class procedure TRTLActorState_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLActorState_W(Self: TRTLActor; const AValue: Integer); static;
    class procedure TRTLActorsActor_R(Self: TRTLActors; var AValue: TRTLActor; const AIndex: LongWord); static;
    class procedure TRTLVertexX_R(Self: TRTLVertex; var AValue: Integer); static;
    class procedure TRTLVertexY_R(Self: TRTLVertex; var AValue: Integer); static;
    class procedure TRTLVertexID_R(Self: TRTLVertex; var AValue: Integer); static;
    class procedure TRTLVertexesVertex_R(Self: TRTLVertexes; var AValue: TRTLVertex; const AIndex: Integer); static;
    class procedure TRTLVertexesCount_R(Self: TRTLActor; var AValue: Integer); static;
    class procedure TRTLSideTextureOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideTextureOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideTopTextureOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideTopTextureOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideBottomTextureOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideBottomTextureOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideMidTextureOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideMidTextureOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideRowOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideRowOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideTopRowOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideTopRowOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideBottomRowOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideBottomRowOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideMidRowOffset_W(Self: TRTLSide; const AValue: fixed_t); static;
    class procedure TRTLSideMidRowOffset_R(Self: TRTLSide; var AValue: fixed_t); static;
    class procedure TRTLSideTopTexture_W(Self: TRTLSide; const AValue: string); static;
    class procedure TRTLSideTopTexture_R(Self: TRTLSide; var AValue: string); static;
    class procedure TRTLSideBottomTexture_W(Self: TRTLSide; const AValue: string); static;
    class procedure TRTLSideBottomTexture_R(Self: TRTLSide; var AValue: string); static;
    class procedure TRTLSideMiddleTexture_W(Self: TRTLSide; const AValue: string); static;
    class procedure TRTLSideMiddleTexture_R(Self: TRTLSide; var AValue: string); static;
    class procedure TRTLSideSector_R(Self: TRTLSide; var AValue: TRTLSector); static;
    class procedure TRTLSideID_R(Self: TRTLSide; var AValue: Integer); static;
    class procedure TRTLSidesCount_R(Self: TRTLSides; var AValue: Integer); static;
    class procedure TRTLSidesSides_R(Self: TRTLSides; var AValue: TRTLSide; const AIndex: Integer); static;
    class procedure TRTLLineBackSector_R(Self: TRTLLine; var AValue: TRTLSector); static;
    class procedure TRTLLineFrontSector_R(Self: TRTLLine; var AValue: TRTLSector); static;
    class procedure TRTLLineBackSide_R(Self: TRTLLine; var AValue: TRTLSide); static;
    class procedure TRTLLineFrontSide_R(Self: TRTLLine; var AValue: TRTLSide); static;
    class procedure TRTLLineTag_W(Self: TRTLLine; const AValue: Integer); static;
    class procedure TRTLLineTag_R(Self: TRTLLine; var AValue: Integer); static;
    class procedure TRTLLineArg5_W(Self: TRTLLine; const AValue: byte); static;
    class procedure TRTLLineArg5_R(Self: TRTLLine; var AValue: byte); static;
    class procedure TRTLLineArg4_W(Self: TRTLLine; const AValue: byte); static;
    class procedure TRTLLineArg4_R(Self: TRTLLine; var AValue: byte); static;
    class procedure TRTLLineArg3_W(Self: TRTLLine; const AValue: byte); static;
    class procedure TRTLLineArg3_R(Self: TRTLLine; var AValue: byte); static;
    class procedure TRTLLineArg2_W(Self: TRTLLine; const AValue: byte); static;
    class procedure TRTLLineArg2_R(Self: TRTLLine; var AValue: byte); static;
    class procedure TRTLLineArg1_W(Self: TRTLLine; const AValue: byte); static;
    class procedure TRTLLineArg1_R(Self: TRTLLine; var AValue: byte); static;
    class procedure TRTLLineTransparent_W(Self: TRTLLine; const AValue: Boolean); static;
    class procedure TRTLLineTransparent_R(Self: TRTLLine; var AValue: Boolean); static;
    class procedure TRTLLineIsBlocking_W(Self: TRTLLine; const AValue: Boolean); static;
    class procedure TRTLLineIsBlocking_R(Self: TRTLLine; var AValue: Boolean); static;
    class procedure TRTLLineIsBlockingMonsters_W(Self: TRTLLine; const AValue: Boolean); static;
    class procedure TRTLLineIsBlockingMonsters_R(Self: TRTLLine; var AValue: Boolean); static;
    class procedure TRTLLineTriggerScripts_W(Self: TRTLLine; const AValue: Boolean); static;
    class procedure TRTLLineTriggerScripts_R(Self: TRTLLine; var AValue: Boolean); static;
    class procedure TRTLLineSpecial_W(Self: TRTLLine; const AValue: Integer); static;
    class procedure TRTLLineSpecial_R(Self: TRTLLine; var AValue: Integer); static;
    class procedure TRTLLineDY_R(Self: TRTLLine; var AValue: fixed_t); static;
    class procedure TRTLLineDX_R(Self: TRTLLine; var AValue: fixed_t); static;
    class procedure TRTLLineVertex2_R(Self: TRTLLine; var AValue: TRTLVertex); static;
    class procedure TRTLLineVertex1_R(Self: TRTLLine; var AValue: TRTLVertex); static;
    class procedure TRTLLineID_R(Self: TRTLLine; var AValue: Integer); static;
    class procedure TRTLLinesCount_R(Self: TRTLLines; var AValue: Integer); static;
    class procedure TRTLLinesLine_R(Self: TRTLLines; var AValue: TRTLLine; const AIndex: Integer); static;
    class procedure TRTLSectorSlopeSector_R(Self: TRTLSector; var AValue: TRTLSector); static;
    class procedure TRTLSectorMidSector_R(Self: TRTLSector; var AValue: TRTLSector); static;
    class procedure TRTLSectorCeilingYOffset_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorCeilingYOffset_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorCeilingXOffset_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorCeilingXOffset_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorFloorYOffset_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorFloorYOffset_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorFloorXOffset_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorFloorXOffset_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorNumLines_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorLines_R(Self: TRTLSector; var AValue: TDynamicIntegerArray); static;
    class procedure TRTLSectorNumActors_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorActors_R(Self: TRTLSector; var AValue: TActorArray); static;
    class procedure TRTLSectorTag_W(Self: TRTLSector; const AValue: Integer); static;
    class procedure TRTLSectorTag_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorSpecial_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorLightLevel_W(Self: TRTLSector; const AValue: Integer); static;
    class procedure TRTLSectorLightLevel_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorCeilingPicture_W(Self: TRTLSector; const AValue: string); static;
    class procedure TRTLSectorCeilingPicture_R(Self: TRTLSector; var AValue: string); static;
    class procedure TRTLSectorFloorPicture_W(Self: TRTLSector; const AValue: string); static;
    class procedure TRTLSectorFloorPicture_R(Self: TRTLSector; var AValue: string); static;
    class procedure TRTLSectorCeilingHeight_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorCeilingHeight_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorFloorHeight_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorFloorHeight_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorFloorAngle_W(Self: TRTLSector; const AValue: LongWord); static;
    class procedure TRTLSectorFloorAngle_R(Self: TRTLSector; var AValue: LongWord); static;
    class procedure TRTLSectorFloorAngleX_W(Self: TRTLSector; const AValue: Integer); static;
    class procedure TRTLSectorFloorAngleX_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorFloorAngleY_W(Self: TRTLSector; const AValue: Integer); static;
    class procedure TRTLSectorFloorAngleY_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorCeilingAngle_W(Self: TRTLSector; const AValue: LongWord); static;
    class procedure TRTLSectorCeilingAngle_R(Self: TRTLSector; var AValue: LongWord); static;
    class procedure TRTLSectorCeilingAngleX_W(Self: TRTLSector; const AValue: Integer); static;
    class procedure TRTLSectorCeilingAngleX_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorCeilingAngleY_W(Self: TRTLSector; const AValue: Integer); static;
    class procedure TRTLSectorCeilingAngleY_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorRippleFloor_W(Self: TRTLSector; const AValue: Boolean); static;
    class procedure TRTLSectorRippleFloor_R(Self: TRTLSector; var AValue: Boolean); static;
    class procedure TRTLSectorRippleCeiling_W(Self: TRTLSector; const AValue: Boolean); static;
    class procedure TRTLSectorRippleCeiling_R(Self: TRTLSector; var AValue: Boolean); static;
    class procedure TRTLSectorInterpolate_W(Self: TRTLSector; const AValue: Boolean); static;
    class procedure TRTLSectorInterpolate_R(Self: TRTLSector; var AValue: Boolean); static;
    class procedure TRTLSectorFog_W(Self: TRTLSector; const AValue: Boolean); static;
    class procedure TRTLSectorFog_R(Self: TRTLSector; var AValue: Boolean); static;
    class procedure TRTLSectorGravity_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorGravity_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorWindThrust_W(Self: TRTLSector; const AValue: fixed_t); static;
    class procedure TRTLSectorWindThrust_R(Self: TRTLSector; var AValue: fixed_t); static;
    class procedure TRTLSectorWindAngle_W(Self: TRTLSector; const AValue: angle_t); static;
    class procedure TRTLSectorWindAngle_R(Self: TRTLSector; var AValue: angle_t); static;
    class procedure TRTLSectorID_R(Self: TRTLSector; var AValue: Integer); static;
    class procedure TRTLSectorsCount_R(Self: TRTLSectors; var AValue: Integer); static;
    class procedure TRTLSectorsSector_R(Self: TRTLSectors; var AValue: TRTLSector; const AIndex: Integer); static;
    class function _info_flag_result(const AInfo: Pmobjinfo_t; const AFlag: LongWord): TFlagResult; static;
    class procedure TRTLMobjInfoItem_R(Self: TRTLMobjInfo; var AValue: TRTLMobjInfoItem; const AIndex: integer); static;
    class procedure TRTLMobjInfoCount_R(Self: TRTLMobjInfo; var AValue: Integer); static;
    class procedure TRTLMobjInfoItemName_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemName2_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemInheritsFrom_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemDoomEdNum_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSpawnState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSpawnHealth_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSeeState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSeeSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemReactionTime_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemAttackSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemPainState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemPainChance_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemPainSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemMeleeState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMissileState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemDeathState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemXdeathState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemDeathSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemVSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMinMissileChance_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemPushFactor_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemScale_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemGravity_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemRadius_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemHeight_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMass_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemDamage_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemActiveSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemFlag_R(Self: TRTLMobjInfoItem; var AValue: Boolean; const AIndex: integer); static;
    class procedure TRTLMobjInfoItemRaiseState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemCustomSound1_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemCustomSound2_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemCustomSound3_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemMeleeSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemDropItem_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMissileType_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemExplosionDamage_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemExplosionRadius_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMeleeDamage_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemRenderStyle_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemAlpha_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemHealState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemCrashState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemCrushState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemFloatSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemNormalSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemFastSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemObituary_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemHitObituary_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemGender_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMeleeRange_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMaxStepHeight_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMaxDropOffHeight_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemGibHealth_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMaxTargetRange_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemWeaveIndexXY_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemWeaveIndexZ_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemFriction_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSpriteDX_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSpriteDY_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemInfightingGroup_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemProjectileGroup_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemSplashGroup_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemRipSound_R(Self: TRTLMobjInfoItem; var AValue: string); static;
    class procedure TRTLMobjInfoItemInteractState_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMissileHeight_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
    class procedure TRTLMobjInfoItemMeleeThreshold_R(Self: TRTLMobjInfoItem; var AValue: integer); static;
  public
    /// <summary>Gives the mobjinfo and player functions (composition root)</summary>
    class procedure PS_ConfigureMobjFunctions(const AMobjInfo: IScriptMobjInfo;
      const APlayers: IScriptPlayers); static;
    /// <summary>The mobjinfo functions; an error if they were not given</summary>
    class function PS_MobjInfo: IScriptMobjInfo; static;
    /// <summary>The player functions; an error if they were not given</summary>
    class function PS_Players: IScriptPlayers; static;
    /// <summary>Gives the vertex, side, line and sector functions (composition root)</summary>
    class procedure PS_ConfigureWorldFunctions(const AVertices: IScriptVertices;
      const ASides: IScriptSides; const ALines: IScriptLines;
      const ASectors: IScriptSectors); static;
    /// <summary>The sector functions; an error if they were not given</summary>
    class function PS_Sectors: IScriptSectors; static;
    /// <summary>The vertex functions; an error if they were not given</summary>
    class function PS_Vertices: IScriptVertices; static;
    /// <summary>The side functions; an error if they were not given</summary>
    class function PS_Sides: IScriptSides; static;
    /// <summary>The line functions; an error if they were not given</summary>
    class function PS_Lines: IScriptLines; static;
    /// <summary>Gives the actor functions and the implicit actor (composition root)</summary>
    class procedure PS_ConfigureActorFunctions(const AActors: IScriptActors;
      const AContext: IEngineScriptActorContext); static;
    /// <summary>The actor functions; an error if they were not given</summary>
    class function PS_Actors: IScriptActors; static;
    /// <summary>The implicit actor of the scripts; an error if it was not given</summary>
    class function PS_ActorContext: IEngineScriptActorContext; static;
    /// <summary>The key of an actor, ACTOR_INVALID for no actor</summary>
    class function PS_KeyFromMobj(const AActor: Pmobj_t): LongWord; static;
    /// <summary>Script function P_PointOnLineSide</summary>
    class function PS_P_PointOnLineSide(AX: Integer; AY: Integer; ALine: integer): Integer; static;
    /// <summary>Script function R_PointInSector</summary>
    class function PS_R_PointInSector(const AX: Integer; const AY: Integer): Integer; static;
    /// <summary>Script function R_PointInSubSector</summary>
    class function PS_R_PointInSubSector(const AX: Integer; const AY: Integer): Integer; static;
    /// <summary>The number of a texture by name</summary>
    class function _textureidfromname(const AName: string): Integer; static;
    /// <summary>A flag of a mobj type</summary>
    class function PS_GetMobjInfoFlag(const AMobjType: Integer; const AFlag: integer): Boolean; static;
    /// <summary>The classes of the scripts of the game for the compiler and the interpreter</summary>
    class procedure PS_DescribeGameClasses(const ACatalog: IScriptClassCatalog); static;
    /// <summary>Creates the objects of the script variables of the game</summary>
    class procedure PS_InitGameImport; static;
    /// <summary>Frees the objects of PS_InitGameImport</summary>
    class procedure PS_ShutDownGameImport; static;
  end;

implementation

uses
  doomdef,
  doomdata,
  d_player,
  g_game,
  i_system,
  info,
  m_base,
  p_local,
  p_map,
  p_maputl,
  p_mobj,
  p_setup,
  p_slopes,
  r_data,
  r_defs,
  r_main,
  r_sky,
  w_wad,
  DelphiDoom.ScriptHost.Types;

var
  // given by the composition root
  ps_vertices_ref: IScriptVertices = nil;
  ps_sides_ref: IScriptSides = nil;
  ps_lines_ref: IScriptLines = nil;
  ps_sectors_ref: IScriptSectors = nil;
  ps_mobjinfo_ref: IScriptMobjInfo = nil;
  ps_players_ref: IScriptPlayers = nil;
  ps_actors_ref: IScriptActors = nil;
  ps_actorcontext_ref: IEngineScriptActorContext = nil;

//==============================================================================
//
// PS_ConfigureMobjFunctions
//
//==============================================================================
class procedure TScriptGameImports.PS_ConfigureMobjFunctions(const AMobjInfo: IScriptMobjInfo;
  const APlayers: IScriptPlayers);
begin
  ps_mobjinfo_ref := AMobjInfo;
  ps_players_ref := APlayers;
end;

procedure PS_ConfigureMobjFunctions(const AMobjInfo: IScriptMobjInfo;
  const APlayers: IScriptPlayers);
begin
  TScriptGameImports.PS_ConfigureMobjFunctions(AMobjInfo, APlayers);
end;

//==============================================================================
//
// PS_MobjInfo
//
//==============================================================================
class function TScriptGameImports.PS_MobjInfo: IScriptMobjInfo;
begin
  if not Assigned(ps_mobjinfo_ref) then
    I_Error('PS_ConfigureMobjFunctions() was not called: the mobjinfo functions are missing');
  Result := ps_mobjinfo_ref;
end;

function PS_MobjInfo: IScriptMobjInfo;
begin
  Result := TScriptGameImports.PS_MobjInfo;
end;

//==============================================================================
//
// PS_Players
//
//==============================================================================
class function TScriptGameImports.PS_Players: IScriptPlayers;
begin
  if not Assigned(ps_players_ref) then
    I_Error('PS_ConfigureMobjFunctions() was not called: the player functions are missing');
  Result := ps_players_ref;
end;

function PS_Players: IScriptPlayers;
begin
  Result := TScriptGameImports.PS_Players;
end;

//==============================================================================
//
// PS_ConfigureWorldFunctions
//
//==============================================================================
class procedure TScriptGameImports.PS_ConfigureWorldFunctions(const AVertices: IScriptVertices;
  const ASides: IScriptSides; const ALines: IScriptLines;
  const ASectors: IScriptSectors);
begin
  ps_vertices_ref := AVertices;
  ps_sides_ref := ASides;
  ps_lines_ref := ALines;
  ps_sectors_ref := ASectors;
end;

procedure PS_ConfigureWorldFunctions(const AVertices: IScriptVertices;
  const ASides: IScriptSides; const ALines: IScriptLines;
  const ASectors: IScriptSectors);
begin
  TScriptGameImports.PS_ConfigureWorldFunctions(AVertices, ASides, ALines, ASectors);
end;

//==============================================================================
//
// PS_Sectors
//
//==============================================================================
class function TScriptGameImports.PS_Sectors: IScriptSectors;
begin
  if not Assigned(ps_sectors_ref) then
    I_Error('PS_ConfigureWorldFunctions() was not called: the sector functions are missing');
  Result := ps_sectors_ref;
end;

function PS_Sectors: IScriptSectors;
begin
  Result := TScriptGameImports.PS_Sectors;
end;

//==============================================================================
//
// PS_Vertices
//
//==============================================================================
class function TScriptGameImports.PS_Vertices: IScriptVertices;
begin
  if not Assigned(ps_vertices_ref) then
    I_Error('PS_ConfigureWorldFunctions() was not called: the vertex functions are missing');
  Result := ps_vertices_ref;
end;

function PS_Vertices: IScriptVertices;
begin
  Result := TScriptGameImports.PS_Vertices;
end;

//==============================================================================
//
// PS_Sides
//
//==============================================================================
class function TScriptGameImports.PS_Sides: IScriptSides;
begin
  if not Assigned(ps_sides_ref) then
    I_Error('PS_ConfigureWorldFunctions() was not called: the side functions are missing');
  Result := ps_sides_ref;
end;

function PS_Sides: IScriptSides;
begin
  Result := TScriptGameImports.PS_Sides;
end;

//==============================================================================
//
// PS_Lines
//
//==============================================================================
class function TScriptGameImports.PS_Lines: IScriptLines;
begin
  if not Assigned(ps_lines_ref) then
    I_Error('PS_ConfigureWorldFunctions() was not called: the line functions are missing');
  Result := ps_lines_ref;
end;

function PS_Lines: IScriptLines;
begin
  Result := TScriptGameImports.PS_Lines;
end;

//==============================================================================
//
// PS_ConfigureActorFunctions
//
//==============================================================================
class procedure TScriptGameImports.PS_ConfigureActorFunctions(const AActors: IScriptActors;
  const AContext: IEngineScriptActorContext);
begin
  ps_actors_ref := AActors;
  ps_actorcontext_ref := AContext;
end;

procedure PS_ConfigureActorFunctions(const AActors: IScriptActors;
  const AContext: IEngineScriptActorContext);
begin
  TScriptGameImports.PS_ConfigureActorFunctions(AActors, AContext);
end;

//==============================================================================
//
// PS_Actors
//
//==============================================================================
class function TScriptGameImports.PS_Actors: IScriptActors;
begin
  if not Assigned(ps_actors_ref) then
    I_Error('PS_ConfigureActorFunctions() was not called: the actor functions are missing');
  Result := ps_actors_ref;
end;

function PS_Actors: IScriptActors;
begin
  Result := TScriptGameImports.PS_Actors;
end;

//==============================================================================
//
// PS_ActorContext
//
//==============================================================================
class function TScriptGameImports.PS_ActorContext: IEngineScriptActorContext;
begin
  if not Assigned(ps_actorcontext_ref) then
    I_Error('PS_ConfigureActorFunctions() was not called: the actor context is missing');
  Result := ps_actorcontext_ref;
end;

function PS_ActorContext: IEngineScriptActorContext;
begin
  Result := TScriptGameImports.PS_ActorContext;
end;

var
  rtlactors: TRTLActors;
  rtlvertexes: TRTLVertexes;
  rtlsides: TRTLSides;
  rtllines: TRTLLines;
  rtlsectors: TRTLSectors;
  rtlmobjinfo: TRTLMobjInfo;

// ---------------------------- ACTORS -----------------------------------------

//==============================================================================
//
// PS_KeyFromMobj
//
//==============================================================================
class function TScriptGameImports.PS_KeyFromMobj(const AActor: Pmobj_t): LongWord;
begin
  if not Assigned(AActor) then
    Result := ACTOR_INVALID
  else
    Result := AActor.key;
end;

function PS_KeyFromMobj(const AActor: Pmobj_t): LongWord;
begin
  Result := TScriptGameImports.PS_KeyFromMobj(AActor);
end;

// ------------------------ TRTLActor ------------------------------------------

//==============================================================================
//
// TRTLActor.PlaySound
//
//==============================================================================
procedure TRTLActor.PlaySound(const snd: string);
begin
  PS_Actors.ActorPlaySound(LongWord(self), snd);
end;

//==============================================================================
//
// TRTLActor.Remove
//
//==============================================================================
procedure TRTLActor.Remove;
begin
  PS_Actors.RemoveActor(LongWord(self));
end;

//==============================================================================
//
// TRTLActor.SetPosition
//
//==============================================================================
procedure TRTLActor.SetPosition(const x, y, z: Integer);
begin
  PS_Actors.SetActorPosition(LongWord(self), x, y, z);
end;

// ------------------------ TRTLActors -----------------------------------------

//==============================================================================
//
// TRTLActors.GetActorKey
//
//==============================================================================
function TRTLActors.GetActorKey(key: LongWord): LongWord;
begin
  Result := PS_Actors.TActor(key);
end;

//==============================================================================
//
// TRTLActors.AllActors
//
//==============================================================================
function TRTLActors.AllActors: TActorArray;
begin
  Result := TActorArray(PS_Actors.AllActors);
end;

//==============================================================================
//
// TRTLActors.AllMonstersAlive
//
//==============================================================================
function TRTLActors.AllMonstersAlive: TActorArray;
begin
  Result := TActorArray(PS_Actors.AllMonstersAlive);
end;

//==============================================================================
//
// TRTLActors.AllMonstersDead
//
//==============================================================================
function TRTLActors.AllMonstersDead: TActorArray;
begin
  Result := TActorArray(PS_Actors.AllMonstersDead);
end;

//==============================================================================
//
// TRTLActors.AllMonsters
//
//==============================================================================
function TRTLActors.AllMonsters: TActorArray;
begin
  Result := TActorArray(PS_Actors.AllMonsters);
end;

//==============================================================================
//
// TRTLActors.AllMissiles
//
//==============================================================================
function TRTLActors.AllMissiles: TActorArray;
begin
  Result := TActorArray(PS_Actors.AllMissiles);
end;

//==============================================================================
//
// TRTLActors.AllAtSector
//
//==============================================================================
function TRTLActors.AllAtSector(const sec: Integer): TActorArray;
begin
  Result := TActorArray(PS_Actors.AllAtSector(sec));
end;

//==============================================================================
//
// TRTLActors.AllAtSectorTag
//
//==============================================================================
function TRTLActors.AllAtSectorTag(const tag: Integer): TActorArray;
begin
  Result := TActorArray(PS_Actors.AllAtSectorTag(tag));
end;

//==============================================================================
//
// TRTLActors.AllEditorNumber
//
//==============================================================================
function TRTLActors.AllEditorNumber(const dn: Integer): TActorArray;
begin
  Result := TActorArray(PS_Actors.AllEditorNumber(dn));
end;

//==============================================================================
//
// TRTLActors.AllType
//
//==============================================================================
function TRTLActors.AllType(const typ: Integer): TActorArray;
begin
  Result := TActorArray(PS_Actors.AllType(typ));
end;

//
// RTLActors Runtime Registration
//

//==============================================================================
//
// TScriptGameImports.TRTLActorkey_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorkey_R(Self: TRTLActor; var AValue: LongWord);
begin
  AValue := LongWord(Self);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorTarget_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorTarget_W(Self: TRTLActor; const AValue: TRTLActor);
begin
  PS_Actors.SetRelation(LongWord(Self), acrTarget, LongWord(AValue));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorTarget_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorTarget_R(Self: TRTLActor; var AValue: TRTLActor);
begin
  AValue := TRTLActor(PS_Actors.GetRelation(LongWord(Self), acrTarget));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorTracer_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorTracer_W(Self: TRTLActor; const AValue: TRTLActor);
begin
  PS_Actors.SetRelation(LongWord(Self), acrTracer, LongWord(AValue));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorTracer_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorTracer_R(Self: TRTLActor; var AValue: TRTLActor);
begin
  AValue := TRTLActor(PS_Actors.GetRelation(LongWord(Self), acrTracer));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMaster_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMaster_W(Self: TRTLActor; const AValue: TRTLActor);
begin
  PS_Actors.SetRelation(LongWord(Self), acrMaster, LongWord(AValue));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMaster_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMaster_R(Self: TRTLActor; var AValue: TRTLActor);
begin
  AValue := TRTLActor(PS_Actors.GetRelation(LongWord(Self), acrMaster));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorX_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorX_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfX, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorX_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfX);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorY_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorY_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfY, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorY_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfY);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorZ_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorZ_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfZ, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorZ_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorZ_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfZ);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMOMX_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMOMX_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfMomX, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMOMX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMOMX_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfMomX);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMOMY_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMOMY_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfMomY, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMOMY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMOMY_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfMomY);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMOMZ_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMOMZ_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfMomZ, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMOMZ_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMOMZ_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfMomZ);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorFloorZ_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorFloorZ_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfFloorZ, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorFloorZ_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorFloorZ_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfFloorZ);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCeilingZ_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCeilingZ_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfCeilingZ, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCeilingZ_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCeilingZ_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfCeilingZ);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpeed_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpeed_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfSpeed, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpeed_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpeed_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfSpeed);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorAngle_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorAngle_W(Self: TRTLActor; const AValue: LongWord);
begin
  PS_Actors.SetNumber(LongWord(Self), acfAngle, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorAngle_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorAngle_R(Self: TRTLActor; var AValue: LongWord);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfAngle);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSector_R(Self: TRTLActor; var AValue: TRTLSector);
begin
  AValue := rtlsectors[PS_Actors.GetNumber(LongWord(Self), acfSector)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorHealth_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorHealth_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfHealth, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorHealth_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorHealth_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfHealth);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorHeight_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorHeight_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfHeight, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorHeight_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfHeight);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpawnHealth_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpawnHealth_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfSpawnHealth);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMass_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMass_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfMass, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMass_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMass_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfMass);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomParams_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomParams_W(
  Self: TRTLActor; const AValue: Integer; const AIndex: string);
begin
  PS_Actors.SetActorCustomParam(LongWord(Self), AIndex, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomParams_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomParams_R(Self: TRTLActor; var AValue: Integer; const AIndex: string);
begin
  AValue := PS_Actors.GetActorCustomParam(LongWord(Self), AIndex);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomDropItem_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomDropItem_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfCustomDropItem, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomDropItem_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomDropItem_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfCustomDropItem);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorPushFactor_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorPushFactor_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfPushFactor, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorPushFactor_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorPushFactor_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfPushFactor);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorScale_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorScale_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfScale, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorScale_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorScale_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfScale);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorGravity_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorGravity_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfGravity, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorGravity_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorGravity_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfGravity);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpecial_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpecial_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfSpecial, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpecial_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpecial_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfSpecial);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg1_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg1_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfArg1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg1_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg1_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfArg1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg2_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg2_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfArg2, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg2_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfArg2);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg3_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg3_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfArg3, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg3_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg3_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfArg3);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg4_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg4_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfArg4, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg4_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg4_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfArg4);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg5_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg5_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfArg5, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorArg5_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorArg5_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfArg5);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorWeaveIndexXY_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorWeaveIndexXY_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfWeaveIndexXY, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorWeaveIndexXY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorWeaveIndexXY_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfWeaveIndexXY);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorWeaveIndexZ_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorWeaveIndexZ_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfWeaveIndexXY, AValue); // the old code wrote the XY index
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorWeaveIndexZ_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorWeaveIndexZ_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfWeaveIndexZ);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorFriction_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorFriction_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfFriction, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorFriction_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorFriction_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfFriction);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorPainChance_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorPainChance_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfPainChance, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorPainChance_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorPainChance_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfPainChance);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpriteDX_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpriteDX_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfSpriteDX, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpriteDX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpriteDX_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfSpriteDX);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpriteDY_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpriteDY_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfSpriteDY, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSpriteDY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSpriteDY_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfSpriteDY);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorInfightingGroup_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorInfightingGroup_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfInfightingGroup, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorInfightingGroup_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorInfightingGroup_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfInfightingGroup);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorProjectileGroup_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorProjectileGroup_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfProjectileGroup, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorProjectileGroup_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorProjectileGroup_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfProjectileGroup);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSplashGroup_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSplashGroup_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfSplashGroup, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSplashGroup_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSplashGroup_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfSplashGroup);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorTranslation_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorTranslation_W(Self: TRTLActor; const AValue: string);
begin
  PS_Actors.SetText(LongWord(Self), actTranslation, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorTranslation_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorTranslation_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actTranslation);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorBloodColor_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorBloodColor_W(Self: TRTLActor; const AValue: string);
begin
  PS_Actors.SetText(LongWord(Self), actBloodColor, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorBloodColor_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorBloodColor_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actBloodColor);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorFlags_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorFlags_W(Self: TRTLActor; const AValue: Boolean; const AIndex: LongWord);
begin
  if AValue then
    PS_Actors.SetActorFlag(LongWord(Self), AIndex)
  else
    PS_Actors.UnSetActorFlag(LongWord(Self), AIndex)
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorFlags_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorFlags_R(Self: TRTLActor; var AValue: Boolean; const AIndex: LongWord);
begin
  AValue := PS_Actors.CheckActorFlag(LongWord(Self), AIndex);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorName_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorName_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actName);
end;


//==============================================================================
//
// TScriptGameImports.TRTLActorName2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorName2_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actName2);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorPlayer_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorPlayer_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetActorPlayer(LongWord(Self));
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMobjType_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMobjType_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfMobjType);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorEditorNumber_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorEditorNumber_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfEditorNumber);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorSeeSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorSeeSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actSeeSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorAttackSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorAttackSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actAttackSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorPainSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorPainSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actPainSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorDeathSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorDeathSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actDeathSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorActiveSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorActiveSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actActiveSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomSound1_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomSound1_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actCustomSound1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomSound2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomSound2_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actCustomSound2);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorCustomSound3_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorCustomSound3_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actCustomSound3);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorMeleeSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorMeleeSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actMeleeSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorRipSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorRipSound_R(Self: TRTLActor; var AValue: string);
begin
  AValue := PS_Actors.GetText(LongWord(Self), actMeleeSound);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorState_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Actors.GetNumber(LongWord(Self), acfState);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorState_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorState_W(Self: TRTLActor; const AValue: Integer);
begin
  PS_Actors.SetNumber(LongWord(Self), acfState, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLActorsActor_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLActorsActor_R(Self: TRTLActors; var AValue: TRTLActor; const AIndex: LongWord);
begin
  AValue := TRTLActor(Self.Actor[AIndex]);
end;

// ------------------------------- MAP -----------------------------------------

//==============================================================================
//
// PS_P_PointOnLineSide
//
//==============================================================================
class function TScriptGameImports.PS_P_PointOnLineSide(AX: Integer; AY: Integer; ALine: integer): Integer;
begin
  if (ALine >= 0) and (ALine < numlines) then
    Result := TMapUtilRoutines.P_PointOnLineSide(AX, AY, @lines[ALine])
  else
    Result := 0;
end;

function PS_P_PointOnLineSide(AX: Integer; AY: Integer; ALine: integer): Integer;
begin
  Result := TScriptGameImports.PS_P_PointOnLineSide(AX, AY, ALine);
end;

//==============================================================================
//
// PS_R_PointInSector
//
//==============================================================================
class function TScriptGameImports.PS_R_PointInSector(const AX: Integer; const AY: Integer): Integer;
begin
  Result := TRendererMain.R_PointInSubsector(AX, AY).sector.iSectorID;
end;

function PS_R_PointInSector(const AX: Integer; const AY: Integer): Integer;
begin
  Result := TScriptGameImports.PS_R_PointInSector(AX, AY);
end;

//==============================================================================
//
// PS_R_PointInSubSector
//
//==============================================================================
class function TScriptGameImports.PS_R_PointInSubSector(const AX: Integer; const AY: Integer): Integer;
begin
  Result := TDelphiRoutines.pdiff(pointer(TRendererMain.R_PointInSubsector(AX, AY)), subsectors, SizeOf(subsector_t));
end;

function PS_R_PointInSubSector(const AX: Integer; const AY: Integer): Integer;
begin
  Result := TScriptGameImports.PS_R_PointInSubSector(AX, AY);
end;

// -------------------------- VERTEXES -----------------------------------------

//==============================================================================
//
// TRTLVertexes.GetVertex
//
//==============================================================================
function TRTLVertexes.GetVertex(id: Integer): TRTLVertex;
begin
  if PS_Vertices.IsValidVertex(id) then
    Result := TRTLVertex(id + 1)
  else
    Result := TRTLVertex(VERTEX_INVALID);
end;

//==============================================================================
//
// TScriptGameImports.TRTLVertexX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLVertexX_R(Self: TRTLVertex; var AValue: Integer);
begin
  AValue := PS_Vertices.GetVertexX(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLVertexY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLVertexY_R(Self: TRTLVertex; var AValue: Integer);
begin
  AValue := PS_Vertices.GetVertexY(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLVertexID_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLVertexID_R(Self: TRTLVertex; var AValue: Integer);
begin
  AValue := Integer(Self) - 1;
  if not PS_Vertices.IsValidVertex(AValue) then
    AValue := VERTEX_INVALID;
end;

//==============================================================================
//
// TScriptGameImports.TRTLVertexesVertex_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLVertexesVertex_R(
  Self: TRTLVertexes; var AValue: TRTLVertex; const AIndex: Integer);
begin
  AValue := Self[AIndex];
end;

//==============================================================================
//
// TScriptGameImports.TRTLVertexesCount_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLVertexesCount_R(Self: TRTLActor; var AValue: Integer);
begin
  AValue := PS_Vertices.GetVertexCount;
end;

// ----------------------------- SIDES -----------------------------------------

//==============================================================================
//
// _textureidfromname
//
//==============================================================================
class function TScriptGameImports._textureidfromname(const AName: string): Integer;
begin
  if (AName = '') or (AName = '-') then
  begin
    Result := 0;
    Exit;
  end;

  Result := R_CheckTextureNumForName(AName);
  if Result < 0 then
    Result := TEXTURE_INVALID;
end;

function _textureidfromname(const AName: string): Integer;
begin
  Result := TScriptGameImports._textureidfromname(AName);
end;

//==============================================================================
//
// TRTLSides.GetSide
//
//==============================================================================
function TRTLSides.GetSide(id: Integer): TRTLSide;
begin
  if PS_Sides.IsValidSide(id) then
    Result := TRTLSide(id + 1)
  else
    Result := TRTLSide(SIDE_INVALID);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTextureOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTextureOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofTexture, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTextureOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTextureOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofTexture);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTopTextureOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTopTextureOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofTopTexture, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTopTextureOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTopTextureOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofTopTexture);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideBottomTextureOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideBottomTextureOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofBottomTexture, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideBottomTextureOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideBottomTextureOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofBottomTexture);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideMidTextureOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideMidTextureOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofMiddleTexture, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideMidTextureOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideMidTextureOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofMiddleTexture);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideRowOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideRowOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofRow, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideRowOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideRowOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofRow);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTopRowOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTopRowOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofTopRow, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTopRowOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTopRowOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofTopRow);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideBottomRowOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideBottomRowOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofBottomRow, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideBottomRowOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideBottomRowOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofBottomRow);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideMidRowOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideMidRowOffset_W(Self: TRTLSide; const AValue: fixed_t);
begin
  PS_Sides.SetOffset(Integer(Self) - 1, sofMidRow, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideMidRowOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideMidRowOffset_R(Self: TRTLSide; var AValue: fixed_t);
begin
  AValue := PS_Sides.GetOffset(Integer(Self) - 1, sofMidRow);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTopTexture_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTopTexture_W(Self: TRTLSide; const AValue: string);
begin
  PS_Sides.SetTexture(Integer(Self) - 1, sspTop, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideTopTexture_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideTopTexture_R(Self: TRTLSide; var AValue: string);
begin
  AValue := PS_Sides.GetTexture(Integer(Self) - 1, sspTop);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideBottomTexture_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideBottomTexture_W(Self: TRTLSide; const AValue: string);
begin
  PS_Sides.SetTexture(Integer(Self) - 1, sspBottom, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideBottomTexture_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideBottomTexture_R(Self: TRTLSide; var AValue: string);
begin
  AValue := PS_Sides.GetTexture(Integer(Self) - 1, sspBottom);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideMiddleTexture_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideMiddleTexture_W(Self: TRTLSide; const AValue: string);
begin
  PS_Sides.SetTexture(Integer(Self) - 1, sspMiddle, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideMiddleTexture_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideMiddleTexture_R(Self: TRTLSide; var AValue: string);
begin
  AValue := PS_Sides.GetTexture(Integer(Self) - 1, sspMiddle);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideSector_R(Self: TRTLSide; var AValue: TRTLSector);
begin
  AValue := rtlsectors[PS_Sides.GetSideSector(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLSideID_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSideID_R(Self: TRTLSide; var AValue: Integer);
begin
  AValue := Integer(Self) - 1;
  if not PS_Sides.IsValidSide(AValue) then
    AValue := SIDE_INVALID;
end;

//==============================================================================
//
// TScriptGameImports.TRTLSidesCount_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSidesCount_R(Self: TRTLSides; var AValue: Integer);
begin
  AValue := PS_Sides.GetSideCount;
end;

//==============================================================================
//
// TScriptGameImports.TRTLSidesSides_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSidesSides_R(Self: TRTLSides; var AValue: TRTLSide; const AIndex: Integer);
begin
  // When side = 0 returns null and the script makes runtime error !
  AValue := Self[AIndex];
end;

// ----------------------------- LINES -----------------------------------------

//==============================================================================
//
// TRTLLines.GetLine
//
//==============================================================================
function TRTLLines.GetLine(id: Integer): TRTLLine;
begin
  if PS_Lines.IsValidLine(id) then
    Result := TRTLLine(id + 1)
  else
    Result := TRTLLine(LINE_INVALID);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineBackSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineBackSector_R(Self: TRTLLine; var AValue: TRTLSector);
begin
  AValue := rtlsectors[PS_Lines.GetLineBackSector(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineFrontSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineFrontSector_R(Self: TRTLLine; var AValue: TRTLSector);
begin
  AValue := rtlsectors[PS_Lines.GetLineFrontSector(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineBackSide_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineBackSide_R(Self: TRTLLine; var AValue: TRTLSide);
begin
  AValue := rtlsides[PS_Lines.GetLineBackSide(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineFrontSide_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineFrontSide_R(Self: TRTLLine; var AValue: TRTLSide);
begin
  AValue := rtlsides[PS_Lines.GetLineFrontSide(Integer(Self) - 1)];
end;


//==============================================================================
//
// TScriptGameImports.TRTLLineTag_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineTag_W(Self: TRTLLine; const AValue: Integer);
begin
  PS_Lines.SetLineTag(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineTag_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineTag_R(Self: TRTLLine; var AValue: Integer);
begin
  AValue := PS_Lines.GetLineTag(Integer(Self) - 1);
end;


//==============================================================================
//
// TScriptGameImports.TRTLLineArg5_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg5_W(Self: TRTLLine; const AValue: byte);
begin
  PS_Lines.SetLineArgument(Integer(Self) - 1, 4, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg5_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg5_R(Self: TRTLLine; var AValue: byte);
begin
  AValue := PS_Lines.GetLineArgument(Integer(Self) - 1, 4);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg4_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg4_W(Self: TRTLLine; const AValue: byte);
begin
  PS_Lines.SetLineArgument(Integer(Self) - 1, 3, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg4_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg4_R(Self: TRTLLine; var AValue: byte);
begin
  AValue := PS_Lines.GetLineArgument(Integer(Self) - 1, 3);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg3_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg3_W(Self: TRTLLine; const AValue: byte);
begin
  PS_Lines.SetLineArgument(Integer(Self) - 1, 2, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg3_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg3_R(Self: TRTLLine; var AValue: byte);
begin
  AValue := PS_Lines.GetLineArgument(Integer(Self) - 1, 2);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg2_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg2_W(Self: TRTLLine; const AValue: byte);
begin
  PS_Lines.SetLineArgument(Integer(Self) - 1, 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg2_R(Self: TRTLLine; var AValue: byte);
begin
  AValue := PS_Lines.GetLineArgument(Integer(Self) - 1, 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg1_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg1_W(Self: TRTLLine; const AValue: byte);
begin
  PS_Lines.SetLineArgument(Integer(Self) - 1, 0, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineArg1_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineArg1_R(Self: TRTLLine; var AValue: byte);
begin
  AValue := PS_Lines.GetLineArgument(Integer(Self) - 1, 0);
end;


//==============================================================================
//
// TScriptGameImports.TRTLLineTransparent_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineTransparent_W(Self: TRTLLine; const AValue: Boolean);
begin
  PS_Lines.SetLineFlag(Integer(Self) - 1, slfTransparent, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineTransparent_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineTransparent_R(Self: TRTLLine; var AValue: Boolean);
begin
  AValue := PS_Lines.GetLineFlag(Integer(Self) - 1, slfTransparent);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineIsBlocking_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineIsBlocking_W(Self: TRTLLine; const AValue: Boolean);
begin
  PS_Lines.SetLineFlag(Integer(Self) - 1, slfBlocking, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineIsBlocking_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineIsBlocking_R(Self: TRTLLine; var AValue: Boolean);
begin
  AValue := PS_Lines.GetLineFlag(Integer(Self) - 1, slfBlocking);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineIsBlockingMonsters_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineIsBlockingMonsters_W(Self: TRTLLine; const AValue: Boolean);
begin
  PS_Lines.SetLineFlag(Integer(Self) - 1, slfBlockMonsters, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineIsBlockingMonsters_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineIsBlockingMonsters_R(Self: TRTLLine; var AValue: Boolean);
begin
  AValue := PS_Lines.GetLineFlag(Integer(Self) - 1, slfBlockMonsters);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineTriggerScripts_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineTriggerScripts_W(Self: TRTLLine; const AValue: Boolean);
begin
  PS_Lines.SetLineFlag(Integer(Self) - 1, slfTriggerScripts, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineTriggerScripts_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineTriggerScripts_R(Self: TRTLLine; var AValue: Boolean);
begin
  AValue := PS_Lines.GetLineFlag(Integer(Self) - 1, slfTriggerScripts);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineSpecial_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineSpecial_W(Self: TRTLLine; const AValue: Integer);
begin
  PS_Lines.SetLineSpecial(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineSpecial_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineSpecial_R(Self: TRTLLine; var AValue: Integer);
begin
  AValue := PS_Lines.GetLineSpecial(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineDY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineDY_R(Self: TRTLLine; var AValue: fixed_t);
begin
  AValue := PS_Lines.GetLineDY(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineDX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineDX_R(Self: TRTLLine; var AValue: fixed_t);
begin
  AValue := PS_Lines.GetLineDX(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineVertex2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineVertex2_R(Self: TRTLLine; var AValue: TRTLVertex);
begin
  AValue := rtlvertexes[PS_Lines.GetLineVertex2(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineVertex1_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineVertex1_R(Self: TRTLLine; var AValue: TRTLVertex);
begin
  AValue := rtlvertexes[PS_Lines.GetLineVertex1(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLLineID_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLineID_R(Self: TRTLLine; var AValue: Integer);
begin
  AValue := Integer(Self) - 1;
  if not PS_Lines.IsValidLine(AValue) then
    AValue := LINE_INVALID;
end;

//==============================================================================
//
// TScriptGameImports.TRTLLinesCount_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLinesCount_R(Self: TRTLLines; var AValue: Integer);
begin
  AValue := PS_Lines.GetLineCount;
end;

//==============================================================================
//
// TScriptGameImports.TRTLLinesLine_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLLinesLine_R(Self: TRTLLines; var AValue: TRTLLine; const AIndex: Integer);
begin
  AValue := Self[AIndex];
end;

// --------------------------- SECTORS -----------------------------------------

// ----------------------- TRTLSector ------------------------------------------

//==============================================================================
//
// TRTLSector.PlaySound
//
//==============================================================================
procedure TRTLSector.PlaySound(const snd: string);
begin
  PS_Sectors.SectorPlaySound(Integer(self) - 1, snd);
end;

//==============================================================================
//
// TRTLSector.MoveZ
//
//==============================================================================
procedure TRTLSector.MoveZ(const dz: Integer);
begin
  PS_Sectors.SectorMoveZ(Integer(self) - 1, dz);
end;

//==============================================================================
//
// TRTLSector.SetFloorSlope
//
//==============================================================================
procedure TRTLSector.SetFloorSlope(const x1, y1, z1: Integer; const x2, y2, z2: Integer; const x3, y3, z3: Integer);
begin
  PS_Sectors.SetSectorFloorSlope(Integer(self) - 1, x1, y1, z1, x2, y2, z2, x3, y3, z3);
end;

//==============================================================================
//
// TRTLSector.SetCeilingSlope
//
//==============================================================================
procedure TRTLSector.SetCeilingSlope(const x1, y1, z1: Integer; const x2, y2, z2: Integer; const x3, y3, z3: Integer);
begin
  PS_Sectors.SetSectorCeilingSlope(Integer(self) - 1, x1, y1, z1, x2, y2, z2, x3, y3, z3);
end;

// ---------------------- TRTLSectors ------------------------------------------

//==============================================================================
//
// TRTLSectors.GetSector
//
//==============================================================================
function TRTLSectors.GetSector(id: Integer): TRTLSector;
begin
  if (id >= 0) and (id < numsectors) then
    Result := TRTLSector(id + 1)
  else
    Result := TRTLSector(SECTOR_INVALID);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorSlopeSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorSlopeSector_R(Self: TRTLSector; var AValue: TRTLSector);
begin
  AValue := rtlsectors[PS_Sectors.GetSectorSlopeSector(Integer(Self) - 1)];
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorMidSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorMidSector_R(Self: TRTLSector; var AValue: TRTLSector);
begin
  AValue := rtlsectors[PS_Sectors.GetSectorMidSector(Integer(Self) - 1)];
end;


//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingYOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingYOffset_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorCeilingYOffset(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingYOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingYOffset_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorCeilingYOffset(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingXOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingXOffset_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorCeilingXOffset(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingXOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingXOffset_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorCeilingXOffset(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorYOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorYOffset_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorFloorYOffset(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorYOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorYOffset_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorFloorYOffset(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorXOffset_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorXOffset_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorFloorXOffset(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorXOffset_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorXOffset_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorFloorXOffset(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorNumLines_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorNumLines_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorNumLines(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorLines_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorLines_R(Self: TRTLSector; var AValue: TDynamicIntegerArray);
begin
  AValue := TDynamicIntegerArray(PS_Sectors.GetSectorLines(Integer(Self) - 1));
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorNumActors_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorNumActors_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorNumActors(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorActors_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorActors_R(Self: TRTLSector; var AValue: TActorArray);
begin
  AValue := TActorArray(PS_Sectors.GetSectorActors(Integer(Self) - 1));
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorTag_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorTag_W(Self: TRTLSector; const AValue: Integer);
begin
  PS_Sectors.SetSectorTag(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorTag_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorTag_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorTag(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorSpecial_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorSpecial_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorSpecial(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorLightLevel_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorLightLevel_W(Self: TRTLSector; const AValue: Integer);
begin
  PS_Sectors.SetSectorLightLevel(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorLightLevel_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorLightLevel_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorLightLevel(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingPicture_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingPicture_W(Self: TRTLSector; const AValue: string);
begin
  PS_Sectors.SetSectorCeilingPicture(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingPicture_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingPicture_R(Self: TRTLSector; var AValue: string);
begin
  AValue := PS_Sectors.GetSectorCeilingPicture(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorPicture_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorPicture_W(Self: TRTLSector; const AValue: string);
begin
  PS_Sectors.SetSectorFloorPicture(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorPicture_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorPicture_R(Self: TRTLSector; var AValue: string);
begin
  AValue := PS_Sectors.GetSectorFloorPicture(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingHeight_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingHeight_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorCeilingHeight(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingHeight_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorCeilingHeight(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorHeight_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorHeight_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorFloorHeight(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorHeight_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorFloorHeight(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorAngle_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorAngle_W(Self: TRTLSector; const AValue: LongWord);
begin
  PS_Sectors.SetSectorFloorAngle(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorAngle_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorAngle_R(Self: TRTLSector; var AValue: LongWord);
begin
  AValue := PS_Sectors.GetSectorFloorAngle(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorAngleX_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorAngleX_W(Self: TRTLSector; const AValue: Integer);
begin
  PS_Sectors.SetSectorFloorAngleX(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorAngleX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorAngleX_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorFloorAngleX(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorAngleY_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorAngleY_W(Self: TRTLSector; const AValue: Integer);
begin
  PS_Sectors.SetSectorFloorAngleY(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFloorAngleY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFloorAngleY_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorFloorAngleY(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingAngle_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingAngle_W(Self: TRTLSector; const AValue: LongWord);
begin
  PS_Sectors.SetSectorCeilingAngle(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingAngle_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingAngle_R(Self: TRTLSector; var AValue: LongWord);
begin
  AValue := PS_Sectors.GetSectorCeilingAngle(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingAngleX_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingAngleX_W(Self: TRTLSector; const AValue: Integer);
begin
  PS_Sectors.SetSectorCeilingAngleX(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingAngleX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingAngleX_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorCeilingAngleX(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingAngleY_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingAngleY_W(Self: TRTLSector; const AValue: Integer);
begin
  PS_Sectors.SetSectorCeilingAngleY(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorCeilingAngleY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorCeilingAngleY_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := PS_Sectors.GetSectorCeilingAngleY(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorRippleFloor_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorRippleFloor_W(Self: TRTLSector; const AValue: Boolean);
begin
  PS_Sectors.SetSectorRippleFloor(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorRippleFloor_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorRippleFloor_R(Self: TRTLSector; var AValue: Boolean);
begin
  AValue := PS_Sectors.GetSectorRippleFloor(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorRippleCeiling_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorRippleCeiling_W(Self: TRTLSector; const AValue: Boolean);
begin
  PS_Sectors.SetSectorRippleCeiling(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorRippleCeiling_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorRippleCeiling_R(Self: TRTLSector; var AValue: Boolean);
begin
  AValue := PS_Sectors.GetSectorRippleCeiling(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorInterpolate_W
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorInterpolate_W(Self: TRTLSector; const AValue: Boolean);
begin
  PS_Sectors.SetSectorInterpolate(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorInterpolate_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorInterpolate_R(Self: TRTLSector; var AValue: Boolean);
begin
  AValue := PS_Sectors.GetSectorInterpolate(Integer(Self) - 1);
end;

//==============================================================================
// TScriptGameImports.TRTLSectorFog_W
//
// JVAL: Sector fog (VERSION 207)
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFog_W(Self: TRTLSector; const AValue: Boolean);
begin
  PS_Sectors.SetSectorFog(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorFog_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorFog_R(Self: TRTLSector; var AValue: Boolean);
begin
  AValue := PS_Sectors.GetSectorFog(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorGravity_W
//
// JVAL: sector gravity (VERSION 204)
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorGravity_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorGravity(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorGravity_R
//
// JVAL: sector gravity (VERSION 204)
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorGravity_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorGravity(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorWindThrust_W
//
// JVAL: 20220223 - Sector WindThrust
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorWindThrust_W(Self: TRTLSector; const AValue: fixed_t);
begin
  PS_Sectors.SetSectorWindThrust(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorWindThrust_R
//
// JVAL: 20220223 - Sector WindThrust
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorWindThrust_R(Self: TRTLSector; var AValue: fixed_t);
begin
  AValue := PS_Sectors.GetSectorWindThrust(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorWindAngle_W
//
// JVAL: 20220223 - Sector WindAngle
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorWindAngle_W(Self: TRTLSector; const AValue: angle_t);
begin
  PS_Sectors.SetSectorWindAngle(Integer(Self) - 1, AValue);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorWindAngle_R
//
// JVAL: 20220223 - Sector WindAngle
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorWindAngle_R(Self: TRTLSector; var AValue: angle_t);
begin
  AValue := PS_Sectors.GetSectorWindAngle(Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorID_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorID_R(Self: TRTLSector; var AValue: Integer);
begin
  AValue := Integer(Self) - 1;
  if (AValue < 0) or (AValue >= numsectors) then
    AValue := SECTOR_INVALID;
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorsCount_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorsCount_R(Self: TRTLSectors; var AValue: Integer);
begin
  AValue := numsectors;
end;

//==============================================================================
//
// TScriptGameImports.TRTLSectorsSector_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLSectorsSector_R(
  Self: TRTLSectors; var AValue: TRTLSector; const AIndex: Integer);
begin
  AValue := Self[AIndex];
end;

// --------------------------- PLAYERS -----------------------------------------


// ----------------------------- MOBJS -----------------------------------------

//==============================================================================
//==============================================================================
//
// TScriptGameImports._info_flag_result
//
//==============================================================================
class function TScriptGameImports._info_flag_result(const AInfo: Pmobjinfo_t; const AFlag: LongWord): TFlagResult;
begin
  if AFlag < 32 then
  begin
    Result.flags := @AInfo.flags;
    Result.flag := (1 shl AFlag);
    Exit;
  end;

  if AFlag < 64 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    Result.flags := @AInfo.flags2;
    Result.flag := (1 shl (AFlag - 32));
{$ELSE}
    Result.flags := nil;
    Result.flag := 0;
{$ENDIF}
    Exit;
  end;

  if AFlag < 96 then
  begin
    Result.flags := @AInfo.flags_ex;
    Result.flag := (1 shl (AFlag - 64));
    Exit;
  end;

  if AFlag < 128 then
  begin
    Result.flags := @AInfo.flags2_ex;
    Result.flag := (1 shl (AFlag - 96));
    Exit;
  end;

  if AFlag < 160 then
  begin
    Result.flags := @AInfo.flags3_ex;
    Result.flag := (1 shl (AFlag - 128));
    Exit;
  end;

  if AFlag < 192 then
  begin
    Result.flags := @AInfo.flags4_ex;
    Result.flag := (1 shl (AFlag - 160));
    Exit;
  end;

  if AFlag < 224 then
  begin
    Result.flags := @AInfo.flags5_ex;
    Result.flag := (1 shl (AFlag - 192));
    Exit;
  end;

  if AFlag < 256 then
  begin
    Result.flags := @AInfo.flags6_ex;
    Result.flag := (1 shl (AFlag - 224));
    Exit;
  end;

  Result.flags := nil;
  Result.flag := 0;
end;

//==============================================================================
//
// PS_GetMobjInfoFlag
//
//==============================================================================
class function TScriptGameImports.PS_GetMobjInfoFlag(const AMobjType: Integer; const AFlag: integer): Boolean;
var
  LFlagResult: TFlagResult;
begin
  if (AMobjType < 0) or (AMobjType >= nummobjtypes) then
  begin
    Result := False;
    Exit;
  end;

  LFlagResult := _info_flag_result(@mobjinfo[AMobjType], AFlag);
  if not Assigned(LFlagResult.flags) then
  begin
    Result := False;
    Exit;
  end;

  Result := LFlagResult.flags^ and LFlagResult.flag <> 0;
end;

function PS_GetMobjInfoFlag(const AMobjType: Integer; const AFlag: integer): Boolean;
begin
  Result := TScriptGameImports.PS_GetMobjInfoFlag(AMobjType, AFlag);
end;

// --------------------- TRTLMobjInfo ------------------------------------------

//==============================================================================
//
// TRTLMobjInfo.GetItem
//
//==============================================================================
function TRTLMobjInfo.GetItem(id: Integer): TRTLMobjInfoItem;
begin
  if (id >= 0) and (id < nummobjtypes) then
    Result := TRTLMobjInfoItem(id + 1)
  else
    Result := TRTLMobjInfoItem(MOBJTYPE_INVALID);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItem_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItem_R(
  Self: TRTLMobjInfo; var AValue: TRTLMobjInfoItem; const AIndex: integer);
begin
  AValue := Self[AIndex];
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoCount_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoCount_R(Self: TRTLMobjInfo; var AValue: Integer);
begin
  AValue := nummobjtypes;
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemName_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemName_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifName, Integer(Self) - 1);
end;


//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemName2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemName2_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifName, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemInheritsFrom_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemInheritsFrom_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifInheritsFrom, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemDoomEdNum_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemDoomEdNum_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifDoomEdNum, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSpawnState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSpawnState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSpawnState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSpawnHealth_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSpawnHealth_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSpawnHealth, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSeeState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSeeState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSeeState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSeeSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSeeSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifSeeSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemReactionTime_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemReactionTime_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifReactionTime, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemAttackSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemAttackSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifAttackSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemPainState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemPainState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifPainState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemPainChance_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemPainChance_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifPainChance, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemPainSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemPainSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifPainSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMeleeState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMeleeState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMeleeState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMissileState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMissileState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMissileState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemDeathState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemDeathState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifDeathState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemXdeathState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemXdeathState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifXdeathState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemDeathSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemDeathSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifDeathSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSpeed_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSpeed, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemVSpeed_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemVSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifVSpeed, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMinMissileChance_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMinMissileChance_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMinMissileChance, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemPushFactor_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemPushFactor_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifPushFactor, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemScale_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemScale_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifScale, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemGravity_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemGravity_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifGravity, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemRadius_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemRadius_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifRadius, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemHeight_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifHeight, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMass_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMass_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMass, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemDamage_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemDamage_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifDamage, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemActiveSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemActiveSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifActiveSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemFlag_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemFlag_R(
  Self: TRTLMobjInfoItem; var AValue: Boolean; const AIndex: integer);
begin
  AValue := PS_MobjInfo.GetMobjInfoFlag(Integer(Self) - 1, AIndex);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemRaiseState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemRaiseState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifRaiseState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemCustomSound1_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemCustomSound1_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifCustomSound1, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemCustomSound2_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemCustomSound2_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifCustomSound2, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemCustomSound3_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemCustomSound3_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifCustomSound3, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMeleeSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMeleeSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifMeleeSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemDropItem_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemDropItem_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifDropItem, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMissileType_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMissileType_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMissiletype, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemExplosionDamage_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemExplosionDamage_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifExplosionDamage, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemExplosionRadius_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemExplosionRadius_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifExplosionRadius, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMeleeDamage_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMeleeDamage_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMeleeDamage, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemRenderStyle_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemRenderStyle_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifRenderStyle, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemAlpha_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemAlpha_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifAlpha, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemHealState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemHealState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifHealState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemCrashState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemCrashState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifCrashState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemCrushState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemCrushState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifCrushState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemFloatSpeed_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemFloatSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifFloatSpeed, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemNormalSpeed_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemNormalSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifNormalSpeed, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemFastSpeed_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemFastSpeed_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifFastSpeed, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemObituary_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemObituary_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifObituary, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemHitObituary_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemHitObituary_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifHitObituary, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemGender_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemGender_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifGender, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMeleeRange_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMeleeRange_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMeleeRange, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMaxStepHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMaxStepHeight_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMaxStepHeight, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMaxDropOffHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMaxDropOffHeight_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMaxDropOffHeight, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemGibHealth_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemGibHealth_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifGibHealth, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMaxTargetRange_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMaxTargetRange_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMaxTargetRange, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemWeaveIndexXY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemWeaveIndexXY_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifWeaveIndexXY, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemWeaveIndexZ_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemWeaveIndexZ_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifWeaveIndexZ, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemFriction_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemFriction_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifFriction, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSpriteDX_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSpriteDX_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSpriteDX, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSpriteDY_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSpriteDY_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSpriteDY, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemInfightingGroup_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemInfightingGroup_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifInfightingGroup, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemProjectileGroup_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemProjectileGroup_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifProjectileGroup, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemSplashGroup_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemSplashGroup_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifSplashGroup, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemRipSound_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemRipSound_R(Self: TRTLMobjInfoItem; var AValue: string);
begin
  AValue := PS_MobjInfo.GetText(mifRipSound, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemInteractState_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemInteractState_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifInteractState, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMissileHeight_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMissileHeight_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMissileHeight, Integer(Self) - 1);
end;

//==============================================================================
//
// TScriptGameImports.TRTLMobjInfoItemMeleeThreshold_R
//
//==============================================================================
class procedure TScriptGameImports.TRTLMobjInfoItemMeleeThreshold_R(Self: TRTLMobjInfoItem; var AValue: integer);
begin
  AValue := PS_MobjInfo.GetNumber(mifMeleeThreshold, Integer(Self) - 1);
end;


// ---------------------- REGISTRATION -----------------------------------------

//==============================================================================
//
// PS_DescribeGameClasses
//
// The classes of the scripts of the game (Actors, Lines...): one table for the
// compiler and the interpreter
//
//==============================================================================
class procedure TScriptGameImports.PS_DescribeGameClasses(const ACatalog: IScriptClassCatalog);
var
  LActorClass: IScriptClassDescriptor;
  LActorsClass: IScriptClassDescriptor;
  LVertexClass: IScriptClassDescriptor;
  LVertexesClass: IScriptClassDescriptor;
  LSideClass: IScriptClassDescriptor;
  LSidesClass: IScriptClassDescriptor;
  LLineClass: IScriptClassDescriptor;
  LLinesClass: IScriptClassDescriptor;
  LSectorClass: IScriptClassDescriptor;
  LSectorsClass: IScriptClassDescriptor;
  LMobjInfoItemClass: IScriptClassDescriptor;
  LMobjInfoClass: IScriptClassDescriptor;
begin
  LActorClass := ACatalog.AddClass('!TActor', TRTLActor);
  LActorsClass := ACatalog.AddClass('!TActors', TRTLActors);
  LVertexClass := ACatalog.AddClass('!TVertex', TRTLVertex);
  LVertexesClass := ACatalog.AddClass('!TVertexes', TRTLVertexes);
  LSideClass := ACatalog.AddClass('!TSide', TRTLSide);
  LSidesClass := ACatalog.AddClass('!TSides', TRTLSides);
  LLineClass := ACatalog.AddClass('!TLine', TRTLLine);
  LLinesClass := ACatalog.AddClass('!TLines', TRTLLines);
  LSectorClass := ACatalog.AddClass('!TSector', TRTLLine);
  LSectorsClass := ACatalog.AddClass('!TSectors', TRTLLines);
  LMobjInfoItemClass := ACatalog.AddClass('!TMobjInfoItem', TRTLMobjInfoItem);
  LMobjInfoClass := ACatalog.AddClass('!TMobjInfo', TRTLMobjInfo);

  LActorClass.AddProperty('key', 'LongWord', iptR, @TScriptGameImports.TRTLActorkey_R, nil);
  LActorClass.AddProperty('Target', '!TActor', iptRW, @TScriptGameImports.TRTLActorTarget_R, @TScriptGameImports.TRTLActorTarget_W);
  LActorClass.AddProperty('Tracer', '!TActor', iptRW, @TScriptGameImports.TRTLActorTracer_R, @TScriptGameImports.TRTLActorTracer_W);
  LActorClass.AddProperty('Master', '!TActor', iptRW, @TScriptGameImports.TRTLActorMaster_R, @TScriptGameImports.TRTLActorMaster_W);
  LActorClass.AddProperty('X', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorX_R, @TScriptGameImports.TRTLActorX_W);
  LActorClass.AddProperty('Y', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorY_R, @TScriptGameImports.TRTLActorY_W);
  LActorClass.AddProperty('Z', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorZ_R, @TScriptGameImports.TRTLActorZ_W);
  LActorClass.AddProperty('MOMX', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorMOMX_R, @TScriptGameImports.TRTLActorMOMX_W);
  LActorClass.AddProperty('MOMY', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorMOMY_R, @TScriptGameImports.TRTLActorMOMY_W);
  LActorClass.AddProperty('MOMZ', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorMOMZ_R, @TScriptGameImports.TRTLActorMOMZ_W);
  LActorClass.AddProperty('FloorZ', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorFloorZ_R, @TScriptGameImports.TRTLActorFloorZ_W);
  LActorClass.AddProperty('CeilingZ', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorCeilingZ_R, @TScriptGameImports.TRTLActorCeilingZ_W);
  LActorClass.AddProperty('Speed', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorSpeed_R, @TScriptGameImports.TRTLActorSpeed_W);
  LActorClass.AddProperty('Angle', 'angle_t', iptRW, @TScriptGameImports.TRTLActorAngle_R, @TScriptGameImports.TRTLActorAngle_W);
  LActorClass.AddProperty('Sector', '!TSector', iptR, @TScriptGameImports.TRTLActorSector_R, nil);
  LActorClass.AddProperty('Health', 'Integer', iptRW, @TScriptGameImports.TRTLActorHealth_R, @TScriptGameImports.TRTLActorHealth_W);
  LActorClass.AddProperty('SpawnHealth', 'Integer', iptR, @TScriptGameImports.TRTLActorSpawnHealth_R, nil);
  LActorClass.AddProperty('Mass', 'Integer', iptRW, @TScriptGameImports.TRTLActorMass_R, @TScriptGameImports.TRTLActorMass_W);
  LActorClass.AddProperty('Gravity', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorGravity_R, @TScriptGameImports.TRTLActorGravity_W);
  LActorClass.AddProperty('Special', 'Integer', iptRW, @TScriptGameImports.TRTLActorSpecial_R, @TScriptGameImports.TRTLActorSpecial_W);
  LActorClass.AddProperty('Arg1', 'Integer', iptRW, @TScriptGameImports.TRTLActorArg1_R, @TScriptGameImports.TRTLActorArg1_W);
  LActorClass.AddProperty('Arg2', 'Integer', iptRW, @TScriptGameImports.TRTLActorArg2_R, @TScriptGameImports.TRTLActorArg2_W);
  LActorClass.AddProperty('Arg3', 'Integer', iptRW, @TScriptGameImports.TRTLActorArg3_R, @TScriptGameImports.TRTLActorArg3_W);
  LActorClass.AddProperty('Arg4', 'Integer', iptRW, @TScriptGameImports.TRTLActorArg4_R, @TScriptGameImports.TRTLActorArg4_W);
  LActorClass.AddProperty('Arg5', 'Integer', iptRW, @TScriptGameImports.TRTLActorArg5_R, @TScriptGameImports.TRTLActorArg5_W);
  LActorClass.AddProperty('Height', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorHeight_R, @TScriptGameImports.TRTLActorHeight_W);
  LActorClass.AddProperty('WeaveIndexXY', 'Integer', iptRW, @TScriptGameImports.TRTLActorWeaveIndexXY_R, @TScriptGameImports.TRTLActorWeaveIndexXY_W);
  LActorClass.AddProperty('WeaveIndexZ', 'Integer', iptRW, @TScriptGameImports.TRTLActorWeaveIndexZ_R, @TScriptGameImports.TRTLActorWeaveIndexZ_W);
  LActorClass.AddProperty('Friction', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorFriction_R, @TScriptGameImports.TRTLActorFriction_W);
  LActorClass.AddProperty('PainChance', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorPainChance_R, @TScriptGameImports.TRTLActorPainChance_W);
  LActorClass.AddProperty('SpriteDX', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorSpriteDX_R, @TScriptGameImports.TRTLActorSpriteDX_W);
  LActorClass.AddProperty('SpriteDY', 'fixed_t', iptRW, @TScriptGameImports.TRTLActorSpriteDY_R, @TScriptGameImports.TRTLActorSpriteDY_W);
  LActorClass.AddProperty('InfightingGroup', 'Integer', iptRW, @TScriptGameImports.TRTLActorInfightingGroup_R, @TScriptGameImports.TRTLActorInfightingGroup_W);
  LActorClass.AddProperty('ProjectileGroup', 'Integer', iptRW, @TScriptGameImports.TRTLActorProjectileGroup_R, @TScriptGameImports.TRTLActorProjectileGroup_W);
  LActorClass.AddProperty('SplashGroup', 'Integer', iptRW, @TScriptGameImports.TRTLActorSplashGroup_R, @TScriptGameImports.TRTLActorSplashGroup_W);
  LActorClass.AddProperty('Translation', 'string', iptRW, @TScriptGameImports.TRTLActorTranslation_R, @TScriptGameImports.TRTLActorTranslation_W);
  LActorClass.AddProperty('BloodColor', 'string', iptRW, @TScriptGameImports.TRTLActorBloodColor_R, @TScriptGameImports.TRTLActorBloodColor_W);
  LActorClass.AddProperty('CustomDropItem', 'Integer', iptRW, @TScriptGameImports.TRTLActorCustomDropItem_R, @TScriptGameImports.TRTLActorCustomDropItem_W);
  LActorClass.AddProperty('CustomParams', 'Integer String', iptRW, @TScriptGameImports.TRTLActorCustomParams_R, @TScriptGameImports.TRTLActorCustomParams_W);
  LActorClass.AddProperty('Flag', 'Boolean LongWord', iptRW, @TScriptGameImports.TRTLActorFlags_R, @TScriptGameImports.TRTLActorFlags_W);
  LActorClass.AddProperty('Name', 'String', iptR, @TScriptGameImports.TRTLActorName_R, nil);
  LActorClass.AddProperty('Name2', 'String', iptR, @TScriptGameImports.TRTLActorName2_R, nil, [sgStrife]);
  LActorClass.AddProperty('Player', 'Integer', iptR, @TScriptGameImports.TRTLActorPlayer_R, nil);
  LActorClass.AddProperty('MobjType', 'Integer', iptR, @TScriptGameImports.TRTLActorMobjType_R, nil);
  LActorClass.AddProperty('EditorNumber', 'Integer', iptR, @TScriptGameImports.TRTLActorEditorNumber_R, nil);
  LActorClass.AddProperty('SeeSound', 'string', iptR, @TScriptGameImports.TRTLActorSeeSound_R, nil);
  LActorClass.AddProperty('AttackSound', 'string', iptR, @TScriptGameImports.TRTLActorAttackSound_R, nil);
  LActorClass.AddProperty('PainSound', 'string', iptR, @TScriptGameImports.TRTLActorPainSound_R, nil);
  LActorClass.AddProperty('DeathSound', 'string', iptR, @TScriptGameImports.TRTLActorDeathSound_R, nil);
  LActorClass.AddProperty('ActiveSound', 'string', iptR, @TScriptGameImports.TRTLActorActiveSound_R, nil);
  LActorClass.AddProperty('CustomSound1', 'string', iptR, @TScriptGameImports.TRTLActorCustomSound1_R, nil);
  LActorClass.AddProperty('CustomSound2', 'string', iptR, @TScriptGameImports.TRTLActorCustomSound2_R, nil);
  LActorClass.AddProperty('CustomSound3', 'string', iptR, @TScriptGameImports.TRTLActorCustomSound3_R, nil);
  LActorClass.AddProperty('MeleeSound', 'string', iptR, @TScriptGameImports.TRTLActorMeleeSound_R, nil);
  LActorClass.AddProperty('RipSound', 'string', iptR, @TScriptGameImports.TRTLActorRipSound_R, nil);
  LActorClass.AddProperty('State', 'Integer', iptRW, @TScriptGameImports.TRTLActorState_R, @TScriptGameImports.TRTLActorState_W);
  LActorClass.AddMethod('procedure PlaySound(const snd: string);', 'PlaySound', @TRTLActor.PlaySound);
  LActorClass.AddMethod('procedure Remove;', 'Remove', @TRTLActor.Remove);
  LActorClass.AddMethod('procedure SetPosition(const x, y, z: fixed_t)', 'SetPosition', @TRTLActor.SetPosition);
  LActorClass.AddRuntimeProperty('PushFactor', @TScriptGameImports.TRTLActorPushFactor_R, @TScriptGameImports.TRTLActorPushFactor_W);
  LActorClass.AddRuntimeProperty('Scale', @TScriptGameImports.TRTLActorScale_R, @TScriptGameImports.TRTLActorScale_W);

  LActorsClass.AddMethod('function AllActors: TActorArray;', 'AllActors', @TRTLActors.AllActors);
  LActorsClass.AddMethod('function AllMonstersAlive: TActorArray;', 'AllMonstersAlive', @TRTLActors.AllMonstersAlive);
  LActorsClass.AddMethod('function AllMonstersDead: TActorArray;', 'AllMonstersDead', @TRTLActors.AllMonstersDead);
  LActorsClass.AddMethod('function AllMonsters: TActorArray;', 'AllMonsters', @TRTLActors.AllMonsters);
  LActorsClass.AddMethod('function AllMissiles: TActorArray;', 'AllMissiles', @TRTLActors.AllMissiles);
  LActorsClass.AddMethod('function AllAtSector(const sec: Integer): TActorArray;', 'AllAtSector', @TRTLActors.AllAtSector);
  LActorsClass.AddMethod('function AllAtSectorTag(const tag: Integer): TActorArray;', 'AllAtSectorTag', @TRTLActors.AllAtSectorTag);
  LActorsClass.AddMethod('function AllEditorNumber(const dn: Integer): TActorArray;', 'AllEditorNumber', @TRTLActors.AllEditorNumber);
  LActorsClass.AddMethod('function AllType(const typ: Integer): TActorArray;', 'AllType', @TRTLActors.AllType);
  LActorsClass.AddProperty('Actor', '!TActor LongWord', iptR, @TScriptGameImports.TRTLActorsActor_R, nil);
  LActorsClass.AddDefaultProperty('Actor');

  LVertexClass.AddProperty('X', 'Integer', iptR, @TScriptGameImports.TRTLVertexX_R, nil);
  LVertexClass.AddProperty('Y', 'Integer', iptR, @TScriptGameImports.TRTLVertexY_R, nil);
  LVertexClass.AddProperty('ID', 'Integer', iptR, @TScriptGameImports.TRTLVertexID_R, nil);

  LVertexesClass.AddProperty('Vertex', '!TVertex Integer', iptR, @TScriptGameImports.TRTLVertexesVertex_R, nil);
  LVertexesClass.AddDefaultProperty('Vertex');
  LVertexesClass.AddProperty('Count', 'Integer', iptR, @TScriptGameImports.TRTLVertexesCount_R, nil);

  LSideClass.AddProperty('TextureOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideTextureOffset_R, @TScriptGameImports.TRTLSideTextureOffset_W);
  LSideClass.AddProperty('TopTextureOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideTopTextureOffset_R, @TScriptGameImports.TRTLSideTopTextureOffset_W);
  LSideClass.AddProperty('BottomTextureOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideBottomTextureOffset_R, @TScriptGameImports.TRTLSideBottomTextureOffset_W);
  LSideClass.AddProperty('MidTextureOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideMidTextureOffset_R, @TScriptGameImports.TRTLSideMidTextureOffset_W);
  LSideClass.AddProperty('RowOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideRowOffset_R, @TScriptGameImports.TRTLSideRowOffset_W);
  LSideClass.AddProperty('TopRowOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideTopRowOffset_R, @TScriptGameImports.TRTLSideTopRowOffset_W);
  LSideClass.AddProperty('BottomRowOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideBottomRowOffset_R, @TScriptGameImports.TRTLSideBottomRowOffset_W);
  LSideClass.AddProperty('MidRowOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSideMidRowOffset_R, @TScriptGameImports.TRTLSideMidRowOffset_W);
  LSideClass.AddProperty('TopTexture', 'string', iptRW, @TScriptGameImports.TRTLSideTopTexture_R, @TScriptGameImports.TRTLSideTopTexture_W);
  LSideClass.AddProperty('BottomTexture', 'string', iptRW, @TScriptGameImports.TRTLSideBottomTexture_R, @TScriptGameImports.TRTLSideBottomTexture_W);
  LSideClass.AddProperty('MiddleTexture', 'string', iptRW, @TScriptGameImports.TRTLSideMiddleTexture_R, @TScriptGameImports.TRTLSideMiddleTexture_W);
  LSideClass.AddProperty('Sector', '!TSector', iptR, @TScriptGameImports.TRTLSideSector_R, nil);
  LSideClass.AddProperty('ID', 'Integer', iptR, @TScriptGameImports.TRTLSideID_R, nil);

  LSidesClass.AddProperty('Side', '!TSide Integer', iptR, @TScriptGameImports.TRTLSidesSides_R, nil);
  LSidesClass.AddDefaultProperty('Side');
  LSidesClass.AddProperty('Count', 'Integer', iptR, @TScriptGameImports.TRTLSidesCount_R, nil);

  LLineClass.AddProperty('Vertex1', '!TVertex', iptR, @TScriptGameImports.TRTLLineVertex1_R, nil);
  LLineClass.AddProperty('Vertex2', '!TVertex', iptR, @TScriptGameImports.TRTLLineVertex2_R, nil);
  LLineClass.AddProperty('DX', 'fixed_t', iptR, @TScriptGameImports.TRTLLineDX_R, nil);
  LLineClass.AddProperty('DY', 'fixed_t', iptR, @TScriptGameImports.TRTLLineDY_R, nil);
  LLineClass.AddProperty('Special', 'Integer', iptRW, @TScriptGameImports.TRTLLineSpecial_R, @TScriptGameImports.TRTLLineSpecial_W);
  LLineClass.AddProperty('Arg1', 'byte', iptRW, @TScriptGameImports.TRTLLineArg1_R, @TScriptGameImports.TRTLLineArg1_W);
  LLineClass.AddProperty('Arg2', 'byte', iptRW, @TScriptGameImports.TRTLLineArg2_R, @TScriptGameImports.TRTLLineArg2_W);
  LLineClass.AddProperty('Arg3', 'byte', iptRW, @TScriptGameImports.TRTLLineArg3_R, @TScriptGameImports.TRTLLineArg3_W);
  LLineClass.AddProperty('Arg4', 'byte', iptRW, @TScriptGameImports.TRTLLineArg4_R, @TScriptGameImports.TRTLLineArg4_W);
  LLineClass.AddProperty('Arg5', 'byte', iptRW, @TScriptGameImports.TRTLLineArg5_R, @TScriptGameImports.TRTLLineArg5_W);
  LLineClass.AddProperty('Tag', 'Integer', iptRW, @TScriptGameImports.TRTLLineTag_R, @TScriptGameImports.TRTLLineTag_W, [sgDoom, sgHeretic, sgStrife]);
  LLineClass.AddProperty('Transparent', 'Boolean', iptRW, @TScriptGameImports.TRTLLineTransparent_R, @TScriptGameImports.TRTLLineTransparent_W, [sgDoom, sgHeretic, sgStrife]);
  LLineClass.AddProperty('IsBlocking', 'Boolean', iptRW, @TScriptGameImports.TRTLLineIsBlocking_R, @TScriptGameImports.TRTLLineIsBlocking_W);
  LLineClass.AddProperty('IsBlockingMonsters', 'Boolean', iptRW, @TScriptGameImports.TRTLLineIsBlockingMonsters_R, @TScriptGameImports.TRTLLineIsBlockingMonsters_W);
  LLineClass.AddProperty('TriggerScripts', 'Boolean', iptRW, @TScriptGameImports.TRTLLineTriggerScripts_R, @TScriptGameImports.TRTLLineTriggerScripts_W);
  LLineClass.AddProperty('FrontSide', '!TSide', iptR, @TScriptGameImports.TRTLLineFrontSide_R, nil);
  LLineClass.AddProperty('BackSide', '!TSide', iptR, @TScriptGameImports.TRTLLineBackSide_R, nil);
  LLineClass.AddProperty('FrontSector', '!TSector', iptR, @TScriptGameImports.TRTLLineFrontSector_R, nil);
  LLineClass.AddProperty('BackSector', '!TSector', iptR, @TScriptGameImports.TRTLLineBackSector_R, nil);
  LLineClass.AddProperty('ID', 'Integer', iptR, @TScriptGameImports.TRTLLineID_R, nil);

  LLinesClass.AddProperty('Line', '!TLine Integer', iptR, @TScriptGameImports.TRTLLinesLine_R, nil);
  LLinesClass.AddDefaultProperty('Line');
  LLinesClass.AddProperty('Count', 'Integer', iptR, @TScriptGameImports.TRTLLinesCount_R, nil);

  LSectorClass.AddProperty('FloorHeight', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorFloorHeight_R, @TScriptGameImports.TRTLSectorFloorHeight_W);
  LSectorClass.AddProperty('CeilingHeight', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorCeilingHeight_R, @TScriptGameImports.TRTLSectorCeilingHeight_W);
  LSectorClass.AddProperty('FloorPicture', 'string', iptRW, @TScriptGameImports.TRTLSectorFloorPicture_R, @TScriptGameImports.TRTLSectorFloorPicture_W);
  LSectorClass.AddProperty('CeilingPicture', 'string', iptRW, @TScriptGameImports.TRTLSectorCeilingPicture_R, @TScriptGameImports.TRTLSectorCeilingPicture_W);
  LSectorClass.AddProperty('LightLevel', 'Integer', iptRW, @TScriptGameImports.TRTLSectorLightLevel_R, @TScriptGameImports.TRTLSectorLightLevel_W);
  LSectorClass.AddProperty('Special', 'Integer', iptR, @TScriptGameImports.TRTLSectorSpecial_R, nil);
  LSectorClass.AddProperty('Tag', 'Integer', iptRW, @TScriptGameImports.TRTLSectorTag_R, @TScriptGameImports.TRTLSectorTag_W);
  LSectorClass.AddProperty('Actors', 'TActorArray', iptR, @TScriptGameImports.TRTLSectorActors_R, nil);
  LSectorClass.AddProperty('NumActors', 'Integer', iptR, @TScriptGameImports.TRTLSectorNumActors_R, nil);
  LSectorClass.AddProperty('Lines', 'TIntegerArray', iptR, @TScriptGameImports.TRTLSectorLines_R, nil);
  LSectorClass.AddProperty('NumLines', 'Integer', iptR, @TScriptGameImports.TRTLSectorNumLines_R, nil);
  LSectorClass.AddProperty('FloorXOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorFloorXOffset_R, @TScriptGameImports.TRTLSectorFloorXOffset_W, [sgDoom, sgStrife]);
  LSectorClass.AddProperty('FloorYOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorFloorYOffset_R, @TScriptGameImports.TRTLSectorFloorYOffset_W, [sgDoom, sgStrife]);
  LSectorClass.AddProperty('CeilingXOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorCeilingXOffset_R, @TScriptGameImports.TRTLSectorCeilingXOffset_W, [sgDoom, sgStrife]);
  LSectorClass.AddProperty('CeilingYOffset', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorCeilingYOffset_R, @TScriptGameImports.TRTLSectorCeilingYOffset_W, [sgDoom, sgStrife]);
  LSectorClass.AddProperty('MidSector', '!TSector', iptR, @TScriptGameImports.TRTLSectorMidSector_R, nil);
  LSectorClass.AddProperty('SlopeSector', '!TSector', iptR, @TScriptGameImports.TRTLSectorSlopeSector_R, nil);
  LSectorClass.AddProperty('ID', 'Integer', iptR, @TScriptGameImports.TRTLSectorID_R, nil);
  LSectorClass.AddProperty('FloorAngle', 'angle_t', iptRW, @TScriptGameImports.TRTLSectorFloorAngle_R, @TScriptGameImports.TRTLSectorFloorAngle_W);
  LSectorClass.AddProperty('FloorAngleX', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorFloorAngleX_R, @TScriptGameImports.TRTLSectorFloorAngleX_W);
  LSectorClass.AddProperty('FloorAngleY', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorFloorAngleY_R, @TScriptGameImports.TRTLSectorFloorAngleY_W);
  LSectorClass.AddProperty('CeilingAngle', 'angle_t', iptRW, @TScriptGameImports.TRTLSectorCeilingAngle_R, @TScriptGameImports.TRTLSectorCeilingAngle_W);
  LSectorClass.AddProperty('CeilingAngleX', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorCeilingAngleX_R, @TScriptGameImports.TRTLSectorCeilingAngleX_W);
  LSectorClass.AddProperty('CeilingAngleY', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorCeilingAngleY_R, @TScriptGameImports.TRTLSectorCeilingAngleY_W);
  LSectorClass.AddProperty('RippleFloor', 'boolean', iptRW, @TScriptGameImports.TRTLSectorRippleFloor_R, @TScriptGameImports.TRTLSectorRippleFloor_W);
  LSectorClass.AddProperty('RippleCeiling', 'boolean', iptRW, @TScriptGameImports.TRTLSectorRippleCeiling_R, @TScriptGameImports.TRTLSectorRippleCeiling_W);
  LSectorClass.AddProperty('Interpolate', 'boolean', iptRW, @TScriptGameImports.TRTLSectorInterpolate_R, @TScriptGameImports.TRTLSectorInterpolate_W);
  LSectorClass.AddProperty('Fog', 'boolean', iptRW, @TScriptGameImports.TRTLSectorFog_R, @TScriptGameImports.TRTLSectorFog_W);
  LSectorClass.AddProperty('Gravity', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorGravity_R, @TScriptGameImports.TRTLSectorGravity_W);
  LSectorClass.AddProperty('WindThrust', 'fixed_t', iptRW, @TScriptGameImports.TRTLSectorWindThrust_R, @TScriptGameImports.TRTLSectorWindThrust_W);
  LSectorClass.AddProperty('WindAngle', 'angle_t', iptRW, @TScriptGameImports.TRTLSectorWindAngle_R, @TScriptGameImports.TRTLSectorWindAngle_W);
  LSectorClass.AddMethod('procedure PlaySound(const snd: string);', 'PlaySound', @TRTLSector.PlaySound);
  LSectorClass.AddMethod('procedure MoveZ(const dz: fixed_t);', 'MoveZ', @TRTLSector.MoveZ);
  LSectorClass.AddMethod('procedure SetFloorSlope(const x1, y1, z1: fixed_t; const x2, y2, z2: fixed_t; const x3, y3, z3: fixed_t);', 'SetFloorSlope', @TRTLSector.SetFloorSlope);
  LSectorClass.AddMethod('procedure SetCeilingSlope(const x1, y1, z1: fixed_t; const x2, y2, z2: fixed_t; const x3, y3, z3: fixed_t);', 'SetCeilingSlope', @TRTLSector.SetCeilingSlope);

  LSectorsClass.AddProperty('Sector', '!TSector Integer', iptR, @TScriptGameImports.TRTLSectorsSector_R, nil);
  LSectorsClass.AddDefaultProperty('Sector');
  LSectorsClass.AddProperty('Count', 'Integer', iptR, @TScriptGameImports.TRTLSectorsCount_R, nil);

  LMobjInfoItemClass.AddProperty('Name', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemName_R, nil);
  LMobjInfoItemClass.AddProperty('Name2', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemName2_R, nil,
    SCRIPT_ALL_GAMES, [sgStrife]);
  LMobjInfoItemClass.AddProperty('InheritsFrom', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemInheritsFrom_R, nil);
  LMobjInfoItemClass.AddProperty('DoomEdNum', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemDoomEdNum_R, nil);
  LMobjInfoItemClass.AddProperty('SpawnState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemSpawnState_R, nil);
  LMobjInfoItemClass.AddProperty('SpawnHealth', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemSpawnHealth_R, nil);
  LMobjInfoItemClass.AddProperty('SeeState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemSeeState_R, nil);
  LMobjInfoItemClass.AddProperty('SeeSound', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemSeeSound_R, nil);
  LMobjInfoItemClass.AddProperty('ReactionTime', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemReactionTime_R, nil);
  LMobjInfoItemClass.AddProperty('AttackSound', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemAttackSound_R, nil);
  LMobjInfoItemClass.AddProperty('PainState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemPainState_R, nil);
  LMobjInfoItemClass.AddProperty('PainChance', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemPainChance_R, nil);
  LMobjInfoItemClass.AddProperty('PainSound', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemPainSound_R, nil);
  LMobjInfoItemClass.AddProperty('MeleeState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMeleeState_R, nil);
  LMobjInfoItemClass.AddProperty('MissileState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMissileState_R, nil);
  LMobjInfoItemClass.AddProperty('DeathState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemDeathState_R, nil);
  LMobjInfoItemClass.AddProperty('XdeathState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemXdeathState_R, nil);
  LMobjInfoItemClass.AddProperty('DeathSound', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemDeathSound_R, nil);
  LMobjInfoItemClass.AddProperty('Speed', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemSpeed_R, nil);
  LMobjInfoItemClass.AddProperty('Radius', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemRadius_R, nil);
  LMobjInfoItemClass.AddProperty('Height', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemHeight_R, nil);
  LMobjInfoItemClass.AddProperty('Mass', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMass_R, nil);
  LMobjInfoItemClass.AddProperty('Damage', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemDamage_R, nil);
  LMobjInfoItemClass.AddProperty('ActiveSound', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemActiveSound_R, nil);
  LMobjInfoItemClass.AddProperty('Flag', 'Boolean Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemFlag_R, nil);
  LMobjInfoItemClass.AddProperty('RaiseState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemRaiseState_R, nil);
  LMobjInfoItemClass.AddProperty('CustomSound1', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemCustomSound1_R, nil);
  LMobjInfoItemClass.AddProperty('CustomSound2', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemCustomSound2_R, nil);
  LMobjInfoItemClass.AddProperty('CustomSound3', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemCustomSound3_R, nil);
  LMobjInfoItemClass.AddProperty('MeleeSound', 'string', iptR, @TScriptGameImports.TRTLMobjInfoItemMeleeSound_R, nil);
  LMobjInfoItemClass.AddProperty('DropItem', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemDropItem_R, nil);
  LMobjInfoItemClass.AddProperty('MissileType', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMissileType_R, nil);
  LMobjInfoItemClass.AddProperty('ExplosionDamage', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemExplosionDamage_R, nil);
  LMobjInfoItemClass.AddProperty('ExplosionRadius', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemExplosionRadius_R, nil);
  LMobjInfoItemClass.AddProperty('MeleeDamage', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMeleeDamage_R, nil);
  LMobjInfoItemClass.AddProperty('RenderStyle', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemRenderStyle_R, nil);
  LMobjInfoItemClass.AddProperty('Alpha', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemAlpha_R, nil);
  LMobjInfoItemClass.AddProperty('HealState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemHealState_R, nil);
  LMobjInfoItemClass.AddProperty('CrashState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemCrashState_R, nil);
  LMobjInfoItemClass.AddProperty('CrushState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemCrushState_R, nil);
  LMobjInfoItemClass.AddProperty('InteractState', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemInteractState_R, nil);
  LMobjInfoItemClass.AddProperty('MissileHeight', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMissileHeight_R, nil);
  LMobjInfoItemClass.AddProperty('VSpeed', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemVSpeed_R, nil);
  LMobjInfoItemClass.AddProperty('MinMissileChance', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMinMissileChance_R, nil);
  LMobjInfoItemClass.AddProperty('PushFactor', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemPushFactor_R, nil);
  LMobjInfoItemClass.AddProperty('Scale', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemScale_R, nil);
  LMobjInfoItemClass.AddProperty('Gravity', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemGravity_R, nil);
  LMobjInfoItemClass.AddProperty('FloatSpeed', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemFloatSpeed_R, nil);
  LMobjInfoItemClass.AddProperty('NormalSpeed', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemNormalSpeed_R, nil);
  LMobjInfoItemClass.AddProperty('FastSpeed', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemFastSpeed_R, nil);
  LMobjInfoItemClass.AddProperty('Obituary', 'String', iptR, @TScriptGameImports.TRTLMobjInfoItemObituary_R, nil);
  LMobjInfoItemClass.AddProperty('HitObituary', 'String', iptR, @TScriptGameImports.TRTLMobjInfoItemHitObituary_R, nil);
  LMobjInfoItemClass.AddProperty('Gender', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemGender_R, nil);
  LMobjInfoItemClass.AddProperty('MeleeRange', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMeleeRange_R, nil);
  LMobjInfoItemClass.AddProperty('MaxStepHeight', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMaxStepHeight_R, nil);
  LMobjInfoItemClass.AddProperty('MaxDropOffHeight', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMaxDropOffHeight_R, nil);
  LMobjInfoItemClass.AddProperty('GibHealth', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemGibHealth_R, nil);
  LMobjInfoItemClass.AddProperty('MaxTargetRange', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemMaxTargetRange_R, nil);
  LMobjInfoItemClass.AddProperty('WeaveIndexXY', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemWeaveIndexXY_R, nil);
  LMobjInfoItemClass.AddProperty('WeaveIndexZ', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemWeaveIndexZ_R, nil);
  LMobjInfoItemClass.AddProperty('Friction', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemFriction_R, nil);
  LMobjInfoItemClass.AddProperty('SpriteDX', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemSpriteDX_R, nil);
  LMobjInfoItemClass.AddProperty('SpriteDY', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoItemSpriteDY_R, nil);
  LMobjInfoItemClass.AddProperty('InfightingGroup', 'Integer', iptRW, @TScriptGameImports.TRTLMobjInfoItemInfightingGroup_R, nil);
  LMobjInfoItemClass.AddProperty('ProjectileGroup', 'Integer', iptRW, @TScriptGameImports.TRTLMobjInfoItemProjectileGroup_R, nil);
  LMobjInfoItemClass.AddProperty('SplashGroup', 'Integer', iptRW, @TScriptGameImports.TRTLMobjInfoItemSplashGroup_R, nil);
  LMobjInfoItemClass.AddProperty('RipSound', 'string', iptRW, @TScriptGameImports.TRTLMobjInfoItemRipSound_R, nil);
  LMobjInfoItemClass.AddProperty('MeleeThreshold', 'Integer', iptRW, @TScriptGameImports.TRTLMobjInfoItemMeleeThreshold_R, nil);

  LMobjInfoClass.AddProperty('Item', '!TMobjInfoItem integer', iptR, @TScriptGameImports.TRTLMobjInfoItem_R, nil);
  LMobjInfoClass.AddDefaultProperty('Item');
  LMobjInfoClass.AddProperty('Count', 'Integer', iptR, @TScriptGameImports.TRTLMobjInfoCount_R, nil);

  LActorsClass.AddVariable('Actors',
    function: TObject
    begin
      Result := rtlactors;
    end);
  LVertexesClass.AddVariable('Vertexes',
    function: TObject
    begin
      Result := rtlvertexes;
    end);
  LSidesClass.AddVariable('Sides',
    function: TObject
    begin
      Result := rtlsides;
    end);
  LLinesClass.AddVariable('Lines',
    function: TObject
    begin
      Result := rtllines;
    end);
  LSectorsClass.AddVariable('Sectors',
    function: TObject
    begin
      Result := rtlsectors;
    end);
  LMobjInfoClass.AddVariable('MobjInfo',
    function: TObject
    begin
      Result := rtlmobjinfo;
    end);
end;

procedure PS_DescribeGameClasses(const ACatalog: IScriptClassCatalog);
begin
  TScriptGameImports.PS_DescribeGameClasses(ACatalog);
end;

//==============================================================================
//
// PS_InitGameImport
//
//==============================================================================
class procedure TScriptGameImports.PS_InitGameImport;
begin
  rtlactors := TRTLActors.Create;
  rtlvertexes := TRTLVertexes.Create;
  rtlsides := TRTLSides.Create;
  rtllines := TRTLLines.Create;
  rtlsectors := TRTLSectors.Create;
  rtlmobjinfo := TRTLMobjInfo.Create;
end;

procedure PS_InitGameImport;
begin
  TScriptGameImports.PS_InitGameImport;
end;

//==============================================================================
//
// PS_ShutDownGameImport
//
//==============================================================================
class procedure TScriptGameImports.PS_ShutDownGameImport;
begin
  rtlactors.Free;
  rtlvertexes.Free;
  rtlsides.Free;
  rtllines.Free;
  rtlsectors.Free;
  rtlmobjinfo.Free;
end;

procedure PS_ShutDownGameImport;
begin
  TScriptGameImports.PS_ShutDownGameImport;
end;

end.

