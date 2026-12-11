{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the game model                       }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.Classes, DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Stats.Types;

type
  /// <summary>The statistics of the game (the tables of war_units.c)</summary>
  IWarDatabase = interface
    ['{7C3E9A21-5B84-4F6D-A1D7-2E90B8C4F356}']
    /// <summary>wu_getUnitStats: EWarModelException if the type has none (the original stops on an assert)</summary>
    function GetUnitStats(AUnitType: Integer): TWarUnitStatsFull;
    /// <summary>wu_getUnitStats without the exception: False if the type has none</summary>
    function TryGetUnitStats(AUnitType: Integer; out AStats: TWarUnitStatsFull): Boolean;
    /// <summary>wu_getBuildingStats: EWarModelException if the type has none</summary>
    function GetBuildingStats(AUnitType: Integer): TWarBuildingStatsFull;
    /// <summary>wu_getUpgradeStats and the maximum level of wu_getUpgradeData</summary>
    function GetUpgradeStats(AUpgradeType: Integer): TWarUpgradeStats;
    /// <summary>wu_getSpellStats and wu_getSpellMapping</summary>
    function GetSpellStats(ASpellType: Integer): TWarSpellStats;
    /// <summary>wu_getUnitData: the size in tiles of a unit type; False if the type is not in the table</summary>
    function TryGetUnitSize(AUnitType: Integer; out ASizeX, ASizeY: Integer): Boolean;
  end;

  /// <summary>
  ///   updateFoW and determineFoWTypes: what the player sees, once at the end of every tic (TWarFogRevealer). Without one
  ///   the fog of the map is not touched by the model
  /// </summary>
  // stile-ok: S05 unit *.Intf: i contratti piccoli del modello stanno insieme
  IWarFogUpdater = interface
    ['{B2E6D704-8A3F-4C19-9D5E-61F8C0A7E3B2}']
    /// <summary>What the player sees at the end of the tic</summary>
    procedure Update;
  end;

  /// <summary>Questions about the units that the states ask (slots of the pool; 0 means nobody)</summary>
  IWarUnitQueries = interface
    ['{2F6A8D14-93B7-4C05-A8E1-5D70C93B1F68}']
    /// <summary>we_getNearEnemy</summary>
    function NearEnemy(ASlot: Integer): Integer;
    /// <summary>we_getAttacker</summary>
    function Attacker(ASlot: Integer): Integer;
    /// <summary>wu_areEnemies</summary>
    function AreEnemies(ASlot, AOtherSlot: Integer): Boolean;
    /// <summary>wu_canAttack</summary>
    function CanAttack(ASlot, ATargetSlot: Integer): Boolean;
    /// <summary>wu_getTotalNumberOfDudes</summary>
    function CountDudes(APlayer: Integer): Integer;
    /// <summary>wu_getNumberOfBuildingsOfType</summary>
    function CountBuildingsOfType(APlayer, AUnitType: Integer; AAlreadyBuilt: Boolean): Integer;
    /// <summary>wu_getNumberOfUnitsOfType</summary>
    function CountUnitsOfType(APlayer, AUnitType: Integer): Integer;
  end;

  /// <summary>Creating and removing the units, as the states need (a corpse when a unit dies, the removal of the dead)</summary>
  IWarEntityManager = interface
    ['{8B1D5E72-4A09-47C3-B6F8-0C93A5E2D471}']
    /// <summary>we_createUnit; 0 if the pool is full</summary>
    function CreateUnit(AUnitType, ATileX, ATileY: Integer; APlayer: Byte; AResourceKind: TWarResourceKind;
      AAmount: Cardinal; AAddToMap: Boolean): Integer;
    /// <summary>we_createDude</summary>
    function CreateDude(AUnitType, ATileX, ATileY: Integer; APlayer: Byte; AIsGoingToTrain: Boolean): Integer;
    /// <summary>we_createBuilding</summary>
    function CreateBuilding(AUnitType, ATileX, ATileY: Integer; APlayer: Byte; AIsGoingToBuild: Boolean): Integer;
    /// <summary>we_setInitialIdleState</summary>
    procedure SetInitialIdle(ASlot: Integer);
    /// <summary>we_removeEntity</summary>
    procedure RemoveEntity(ASlot: Integer);
    /// <summary>we_removeEntityById</summary>
    procedure RemoveEntityById(AId: Word);
  end;
  /// <summary>What the model tells the game around it. The calls are rare (a death, a purchase), never per tic and unit</summary>
  IWarModelEvents = interface
    ['{B1D44F70-9A3C-4E58-8C26-47F1E05A9D83}']
    /// <summary>wmui_setFlashStatus</summary>
    procedure FlashStatus(AMessage: TWarStatusMessage);
    /// <summary>wmap_removeEntityFromSelection: the entity can not be selected any more</summary>
    procedure EntityLeftSelection(AEntityId: Word);
    /// <summary>A unit has died (the sound of the death is the business of who listens)</summary>
    procedure UnitDied(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    /// <summary>A building has no hit points: it starts to collapse</summary>
    procedure BuildingCollapsing(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    /// <summary>A building has been hurt and is still standing: the percent of hit points left (0..100)</summary>
    procedure BuildingDamaged(AEntityId: Word; AHpPercent: Integer);
  end;

  /// <summary>The tiles that the units stand on (the wpath_setStaticEntity and wpath_setFreeTiles of the original)</summary>
  IWarOccupancy = interface
    ['{4A9F1C86-D2E7-43B5-9061-8E7A3B5C2D14}']
    /// <summary>The entity AId stands on the tiles of the rectangle</summary>
    procedure SetStaticEntity(AStartX, AStartY, AWidth, AHeight: Integer; AId: Word);
    /// <summary>Nothing stands on the tiles of the rectangle any more</summary>
    procedure SetFreeTiles(AStartX, AStartY, AWidth, AHeight: Integer);
  end;

  /// <summary>
  ///   How the units that move choose their velocity when there are obstacles or other units: the flow fields and the
  ///   avoidance of the original (issue #195). It is a strategy for a whole pass, called once per tic and not once per
  ///   unit: the loop over the moving units is the strategy's own (the model does not call an interface for every unit).
  ///   Without one (the default) the units go straight to their next waypoint, which is what the original does on a free
  ///   field with no other unit near
  /// </summary>
  IWarMovementSteering = interface
    ['{E5B07D39-1C84-4A62-B3F9-6D2A8E4C0715}']
    /// <summary>The third pass of wst_updateMoveStates: the velocity that every moving unit wants</summary>
    procedure UpdatePreferredVelocities;
    /// <summary>The fourth pass: the velocity that every moving unit gets once the other units are taken into account</summary>
    procedure UpdateAdjustedVelocities;
    /// <summary>
    ///   The first recovery of a unit that does not get closer to its goal (half a second): the flow field of the tile of
    ///   the next waypoint is made again from what is on the grid now
    /// </summary>
    procedure RefreshFlowField(const AGoalPosition: TWarVec2);
    /// <summary>
    ///   wcmd_executeMoveCommand: the flow field of the target of a move command is made (again) before the units get their
    ///   orders, so that they walk around what is there now
    /// </summary>
    procedure PlanMove(const ATargetPosition: TWarVec2);
  end;

  /// <summary>
  ///   What a steering keeps from one tic to the other (the flow fields), for the snapshot of the model. A steering
  ///   without it can not be snapshot
  /// </summary>
  IWarSteeringState = interface
    ['{4D9A2C71-6E53-4B8A-9F14-A7C0E3B5D826}']
    /// <summary>Writes the state, to be asked between two tics</summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>Takes back what SaveTo wrote. EWarException for damaged data, EReadError if they end too soon</summary>
    procedure LoadFrom(const AStream: TStream);
  end;

implementation

end.
