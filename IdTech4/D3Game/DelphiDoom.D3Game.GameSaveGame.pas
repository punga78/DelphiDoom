{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the save and the restore of a game        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (idGameLocal::SaveGame,   }
{  idGameLocal::InitFromSaveGame) on a map populated again.                    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.GameSaveGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.DoomScript.Machine,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.SaveGame.Types;

type
  /// <summary>
  ///   idGameLocal::SaveGame and InitFromSaveGame for the game of this port. The save holds the build number, the table
  ///   of the entities (number, spawn id, class, name: they are the objects of the save, in this order), the members of
  ///   the game in the order of the original (counters, active list, random seed, session command, cinematic, frame
  ///   and times, spawn count), the state of the scripts (program, threads, events: <c>TDoomScriptMachine.Save</c>),
  ///   the script object of every entity of the table (idEntity::Save writes it with the entity: here it follows the
  ///   scripts, whose restore recompiles the types) and, as idSaveGame::Close does, the state of every entity by its
  ///   classes.
  /// </summary>
  /// <remarks>
  ///   Not the restore of the original, which makes every object from the list of the save: the restore goes to a
  ///   game that has loaded and populated the same map (as a new map) and spawned its player, checks that the table is
  ///   the same, takes the entities that the save does not have out and then reads the state over the entities. An
  ///   entity spawned after the map was populated and the player spawned (a projectile, an item dropped, a gib) would
  ///   therefore not be found again: the save refuses it (<c>TD3GameLocal.RestorableSpawnCount</c>), as it refuses an
  ///   entity whose class has no Save and Restore or that has a state its classes do not hold, before anything is
  ///   written. The enemy lists are saved by the game, after its members. The file is not the one of the original
  ///   game.
  /// </remarks>
  TD3GameSaveGame = class
  strict private
    FGame: TD3GameLocal;
    FClasses: ID3SaveClasses;
    FMachine: TDoomScriptMachine;
    FMaterials: TD3SaveMaterialFinder;
    function MapEntityCount: Integer;
    function UnsavedName(const AEntity: TD3Entity): AnsiString;
    procedure SaveEnemyLists(const ASave: ID3SaveGame);
    procedure RestoreEnemyLists(const ARestore: ID3RestoreGame; const AInSave: TArray<Boolean>);
    procedure SaveScriptObjects(const AStream: TStream);
    procedure RestoreScriptObjects(const ARestore: ID3RestoreGame; const AStream: TStream;
      const ANumbers: TArray<Integer>);
    class procedure CheckSaveState(const ARestore: ID3RestoreGame; const AState: TD3GameSaveState;
      const AMaxSpawnId: Integer); static;
  public
    /// <summary>
    ///   The save of a game (not owned) with the classes of its entities and its script machine (not owned; nil for a
    ///   game with no scripts). <c>AMaterials</c> finds a material of the save by name (the ground and the contacts of
    ///   the physics); nil: a material of the save is none.
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const AClasses: ID3SaveClasses; const AMachine: TDoomScriptMachine;
      const AMaterials: TD3SaveMaterialFinder = nil);
    /// <summary>
    ///   The classes of the entities of the game that cannot be saved, once each, in the order of the table; empty when
    ///   the game can be saved. An entity whose class can be saved but that has a state its classes do not hold yet
    ///   (<c>TD3Entity.UnsavedState</c>) is named as its class, a colon and that state.
    /// </summary>
    function UnsavedClasses: TArray<AnsiString>;
    /// <summary>
    ///   <c>UnsavedClasses</c> with the number of entities of each, the most frequent first (the same number: in the
    ///   order of the table)
    /// </summary>
    function UnsavedClassCounts: TArray<TPair<AnsiString, Integer>>;
    /// <summary>
    ///   idGameLocal::SaveGame: the game at the end of the last frame on the stream. Raises ED3GameException, with the
    ///   classes that cannot be saved, before anything is written.
    /// </summary>
    procedure Save(const AStream: TStream);
    /// <summary>
    ///   InitFromSaveGame over the game that has just populated the map of the save: raises ED3GameException when the
    ///   save does not match it or is damaged (the game is then not usable: unload the map)
    /// </summary>
    procedure Restore(const AStream: TStream);
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.ScriptObject, DelphiDoom.DoomScript.SaveStream,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SaveGame,
  DelphiDoom.D3Game.RestoreGame, DelphiDoom.D3Game.EnemyList.Intf;

const
  SUnsavedClasses = 'idGameLocal::SaveGame: these classes cannot be saved: %s';
  SNoMatch = 'idGameLocal::InitFromSaveGame: entity %d (%s, spawn id %d) is not in the map as it was saved';
  SBadCount = 'idGameLocal::InitFromSaveGame: invalid number of entities (%d)';
  SScriptChanged = 'idGameLocal::InitFromSaveGame: the scripts changed since the game was saved';
  SScriptError = 'idGameLocal::InitFromSaveGame: %s';
  SNoMachine = 'idGameLocal::InitFromSaveGame: the save has the scripts and the game has none';
  SNoScriptObject = 'idGameLocal::InitFromSaveGame: entity %d has no script object';
  SDuplicateEntity = 'idGameLocal::InitFromSaveGame: entity %d is twice in the table';
  SBadActiveEntity = 'idGameLocal::InitFromSaveGame: invalid active entity (%d)';
  SBadFirstFreeIndex = 'idGameLocal::InitFromSaveGame: invalid firstFreeIndex (%d)';
  SBadNumEntities = 'idGameLocal::InitFromSaveGame: invalid number of entities (%d)';
  SBadSpawnCount = 'idGameLocal::InitFromSaveGame: invalid spawnCount (%d)';
  SBornAfterTheMap: AnsiString = 'born after the map and the player';
  SBadEnemyLists = 'idGameLocal::InitFromSaveGame: invalid enemy list (%d)';
  SBadEnemy = 'idGameLocal::InitFromSaveGame: invalid enemy in a list (%d)';
  SRandomDrawn: AnsiString = 'idGameLocal::InitFromSaveGame: the restore of the entities drew a random number';
  // the spawn ids fit in the bits above the entity number (idGameLocal::RegisterEntity)
  D3_MAX_SPAWN_COUNT = 1 shl (32 - D3_GENTITYNUM_BITS);

type
  TD3SavedEntity = record
    Number: Integer;
    SpawnId: Integer;
    ClassName: AnsiString;
    Name: AnsiString;
  end;

constructor TD3GameSaveGame.Create(const AGame: TD3GameLocal; const AClasses: ID3SaveClasses;
  const AMachine: TDoomScriptMachine; const AMaterials: TD3SaveMaterialFinder);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AClasses) then
    raise EArgumentNilException.Create('AClasses');
  FGame := AGame;
  FClasses := AClasses;
  FMachine := AMachine;
  FMaterials := AMaterials;
end;

function TD3GameSaveGame.UnsavedName(const AEntity: TD3Entity): AnsiString;
var
  LState: AnsiString;
begin
  Result := '';
  if not FClasses.CanSave(AEntity) then
    Exit(AEntity.GetClassname);
  // the restore populates the map again and finds the entities there: one born later (a drop, a gib, a projectile)
  // would be refused by the restore, so it is refused here, before anything is written
  if FGame.SpawnIds[AEntity.EntityNumber] >= FGame.RestorableSpawnCount then
    Exit(AEntity.GetClassname + ': ' + SBornAfterTheMap);
  LState := AEntity.UnsavedState;
  if LState <> '' then
    Result := AEntity.GetClassname + ': ' + LState;
end;

function TD3GameSaveGame.UnsavedClassCounts: TArray<TPair<AnsiString, Integer>>;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LName: AnsiString;
  LIndex: Integer;
  LCounts: TList<TPair<AnsiString, Integer>>;
  LFound: Boolean;
  LPair: TPair<AnsiString, Integer>;
  LSwap: Integer;
begin
  LCounts := TList<TPair<AnsiString, Integer>>.Create;
  try
    for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    begin
      LEntity := FGame.Entities[LNumber];
      if not Assigned(LEntity) then
        Continue;
      LName := UnsavedName(LEntity);
      if LName = '' then
        Continue;
      LFound := False;
      for LIndex := 0 to LCounts.Count - 1 do
        if LCounts[LIndex].Key = LName then
        begin
          LCounts[LIndex] := TPair<AnsiString, Integer>.Create(LName, LCounts[LIndex].Value + 1);
          LFound := True;
          Break;
        end;
      if not LFound then
        LCounts.Add(TPair<AnsiString, Integer>.Create(LName, 1));
    end;
    // a stable insertion sort: the most frequent first, the order of the table for the same number
    for LIndex := 1 to LCounts.Count - 1 do
    begin
      LPair := LCounts[LIndex];
      LSwap := LIndex - 1;
      while (LSwap >= 0) and (LCounts[LSwap].Value < LPair.Value) do
      begin
        LCounts[LSwap + 1] := LCounts[LSwap];
        Dec(LSwap);
      end;
      LCounts[LSwap + 1] := LPair;
    end;
    Result := LCounts.ToArray;
  finally
    LCounts.Free;
  end;
end;

function TD3GameSaveGame.MapEntityCount: Integer;
var
  LNumber: Integer;
begin
  Result := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if Assigned(FGame.Entities[LNumber]) then
      Inc(Result);
end;

function TD3GameSaveGame.UnsavedClasses: TArray<AnsiString>;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LName: AnsiString;
  LKnown: TList<AnsiString>;
begin
  LKnown := TList<AnsiString>.Create;
  try
    for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    begin
      LEntity := FGame.Entities[LNumber];
      if not Assigned(LEntity) then
        Continue;
      LName := UnsavedName(LEntity);
      if (LName <> '') and (LKnown.IndexOf(LName) < 0) then
        LKnown.Add(LName);
    end;
    Result := LKnown.ToArray;
  finally
    LKnown.Free;
  end;
end;

class procedure TD3GameSaveGame.CheckSaveState(const ARestore: ID3RestoreGame; const AState: TD3GameSaveState;
  const AMaxSpawnId: Integer);
begin
  // the game takes these as indexes of its table and as the next spawn ids: a damaged save would write outside the
  // table at the next spawn or give an entity the spawn id of another (the original copies them as they are)
  if (AState.FirstFreeIndex < D3_MAX_CLIENTS) or (AState.FirstFreeIndex > D3_ENTITYNUM_MAX_NORMAL) then
    ARestore.Error(AnsiString(Format(SBadFirstFreeIndex, [AState.FirstFreeIndex])));
  if (AState.NumEntities < 0) or (AState.NumEntities > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format(SBadNumEntities, [AState.NumEntities])));
  if (AState.NumEntitiesToDeactivate < 0) or (AState.NumEntitiesToDeactivate > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format(SBadNumEntities, [AState.NumEntitiesToDeactivate])));
  if (AState.SpawnCount < D3_INITIAL_SPAWN_COUNT) or (AState.SpawnCount > D3_MAX_SPAWN_COUNT) or
    (AState.SpawnCount <= AMaxSpawnId) then
    ARestore.Error(AnsiString(Format(SBadSpawnCount, [AState.SpawnCount])));
end;

procedure TD3GameSaveGame.SaveEnemyLists(const ASave: ID3SaveGame);
var
  LHeads: TList<Integer>;
  LNumber: Integer;
  LEntity: TD3Entity;
  LHead: Integer;
  LEnemy: Integer;
  LLive: TList<Integer>;
begin
  // idActor::Save writes its enemyList in its order: here the lists that hold an entity of the table, by the value of
  // their target (also one that is gone: its enemies still name it), in the order the table first meets them
  LHeads := TList<Integer>.Create;
  LLive := TList<Integer>.Create;
  try
    for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    begin
      LEntity := FGame.Entities[LNumber];
      if not Assigned(LEntity) then
        Continue;
      LHead := FGame.EnemyLists.ListHead(TD3EntityPtr.Make(FGame, LEntity).Value);
      if (LHead <> 0) and (LHeads.IndexOf(LHead) < 0) then
        LHeads.Add(LHead);
    end;
    ASave.WriteInt(LHeads.Count);
    for LHead in LHeads do
    begin
      ASave.WriteInt(LHead);
      // an enemy that is gone stays in the list here, never resolved again (the node of the original leaves the list
      // with its entity): only the entities of the table are written, at least the one that led to this head
      LLive.Clear;
      for LEnemy in FGame.EnemyLists.GetEnemies(LHead) do
      begin
        LNumber := LEnemy and (D3_MAX_GENTITIES - 1);
        if Assigned(FGame.Entities[LNumber]) and (FGame.SpawnIds[LNumber] = (LEnemy shr D3_GENTITYNUM_BITS)) then
          LLive.Add(LEnemy);
      end;
      ASave.WriteInt(LLive.Count);
      for LEnemy in LLive do
        ASave.WriteInt(LEnemy);
    end;
  finally
    LLive.Free;
    LHeads.Free;
  end;
end;

procedure TD3GameSaveGame.RestoreEnemyLists(const ARestore: ID3RestoreGame; const AInSave: TArray<Boolean>);
var
  LListCount: Integer;
  LList: Integer;
  LHead: Integer;
  LCount: Integer;
  LIndex: Integer;
  LEnemy: Integer;
  LNumber: Integer;
  LPlaced: TArray<Boolean>;
begin
  LListCount := ARestore.ReadInt;
  if (LListCount < 0) or (LListCount > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format(SBadEnemyLists, [LListCount])));
  SetLength(LPlaced, D3_MAX_GENTITIES);
  // the lists of the map populated again go: the ones of the save come back in their order (idActor::Restore adds
  // every enemy to the end of the list of the actor)
  FGame.EnemyLists.Clear;
  for LList := 1 to LListCount do
  begin
    LHead := ARestore.ReadInt;
    LCount := ARestore.ReadInt;
    if (LHead = 0) or (LCount <= 0) or (LCount > D3_MAX_GENTITIES) then
      ARestore.Error(AnsiString(Format(SBadEnemyLists, [LCount])));
    for LIndex := 1 to LCount do
    begin
      LEnemy := ARestore.ReadInt;
      // an entity of the table, in one list only (an enemyNode is in one list at most)
      LNumber := LEnemy and (D3_MAX_GENTITIES - 1);
      if (LEnemy = 0) or (not AInSave[LNumber]) or LPlaced[LNumber] or
        (FGame.SpawnIds[LNumber] <> (LEnemy shr D3_GENTITYNUM_BITS)) then
        ARestore.Error(AnsiString(Format(SBadEnemy, [LEnemy])));
      LPlaced[LNumber] := True;
      FGame.EnemyLists.AddToEnd(LEnemy, LHead);
    end;
  end;
end;

procedure TD3GameSaveGame.SaveScriptObjects(const AStream: TStream);
var
  LNumber: Integer;
  LObject: TDoomScriptObject;
begin
  // the entities of the table, in its order: a flag, then idScriptObject::Save (the type by name and the data)
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    if not Assigned(FGame.Entities[LNumber]) then
      Continue;
    LObject := FMachine.Entities.ObjectOf(LNumber);
    TDoomScriptSaveStream.WriteBool(AStream, Assigned(LObject) and LObject.HasObject);
    if Assigned(LObject) and LObject.HasObject then
      LObject.Save(AStream);
  end;
end;

procedure TD3GameSaveGame.RestoreScriptObjects(const ARestore: ID3RestoreGame; const AStream: TStream;
  const ANumbers: TArray<Integer>);
var
  LNumber: Integer;
  LObject: TDoomScriptObject;
begin
  // the restore of the scripts restarted the program: the objects of the types of the map were released, the types
  // were compiled again; the objects of the entities get their type and their data back
  for LNumber in ANumbers do
  begin
    LObject := FMachine.Entities.ObjectOf(LNumber);
    if TDoomScriptSaveStream.ReadBool(AStream) then
    begin
      if not Assigned(LObject) then
        ARestore.Error(AnsiString(Format(SNoScriptObject, [LNumber])));
      try
        LObject.Restore(AStream);
      except
        on E: EDoomScriptError do
          ARestore.Error(AnsiString(Format(SScriptError, [E.Message])));
      end;
    end
    else if Assigned(LObject) and LObject.HasObject then
      LObject.FreeObject;
  end;
end;

procedure TD3GameSaveGame.Save(const AStream: TStream);
var
  LUnsaved: TArray<AnsiString>;
  LNames: string;
  LName: AnsiString;
  LSave: ID3SaveGame;
  LNumber: Integer;
  LEntity: TD3Entity;
  LState: TD3GameSaveState;
  LActive: TList<Integer>;
begin
  LUnsaved := UnsavedClasses;
  if Length(LUnsaved) > 0 then
  begin
    LNames := '';
    for LName in LUnsaved do
    begin
      if LNames <> '' then
        LNames := LNames + ', ';
      LNames := LNames + string(LName);
    end;
    raise ED3GameException.CreateFmt(SUnsavedClasses, [LNames]);
  end;
  // a reference to an object that is not in the list would be written as none: in this save it is an error
  LSave := TD3SaveGame.Create(AStream, FClasses, nil,
    procedure(const AText: AnsiString)
    begin
      raise ED3GameException.Create(string(AText));
    end);
  LSave.WriteBuildNumber(D3_BUILD_NUMBER);
  // the table: what the map populated again must have
  LSave.WriteInt(MapEntityCount);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FGame.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LSave.WriteInt(LNumber);
    LSave.WriteInt(FGame.SpawnIds[LNumber]);
    LSave.WriteString(LEntity.GetClassname);
    LSave.WriteString(LEntity.GetName);
    // the objects of the save, in the order of the table: WriteObject gives their index from 1
    LSave.AddObject(LEntity);
  end;
  // the members of idGameLocal, in the order of SaveGame
  LState := FGame.GetSaveState;
  LSave.WriteInt(LState.FirstFreeIndex);
  LSave.WriteInt(LState.NumEntities);
  LActive := TList<Integer>.Create;
  try
    LEntity := FGame.ActiveEntities.Next;
    while Assigned(LEntity) do
    begin
      LActive.Add(LEntity.EntityNumber);
      LEntity := LEntity.ActiveNode.Next;
    end;
    LSave.WriteInt(LActive.Count);
    for LNumber in LActive do
      LSave.WriteInt(LNumber);
  finally
    LActive.Free;
  end;
  LSave.WriteInt(LState.NumEntitiesToDeactivate);
  LSave.WriteBool(LState.SortPushers);
  LSave.WriteBool(LState.SortTeamMasters);
  LSave.WriteInt(LState.RandomSeed);
  LSave.WriteString(LState.SessionCommand);
  LSave.WriteInt(LState.CinematicSkipTime);
  LSave.WriteInt(LState.CinematicStopTime);
  LSave.WriteInt(LState.CinematicMaxSkipTime);
  LSave.WriteBool(LState.InCinematic);
  LSave.WriteBool(LState.SkipCinematic);
  LSave.WriteInt(LState.FrameNum);
  LSave.WriteInt(LState.PreviousTime);
  LSave.WriteInt(LState.Time);
  LSave.WriteInt(LState.VacuumAreaNum);
  LSave.WriteInt(LState.SpawnCount);
  // T33: gameLocal.camera (savegame.WriteObject( camera ))
  LSave.WriteObject(LState.Camera);
  // savegame.WriteInt( nextGibTime )
  LSave.WriteInt(LState.NextGibTime);
  SaveEnemyLists(LSave);
  // the scripts: program, threads and the events (idEvent::Save), then the spawn count of their table
  LSave.WriteBool(Assigned(FMachine));
  if Assigned(FMachine) then
  begin
    FMachine.Save(AStream);
    LSave.WriteInt(FMachine.Entities.SpawnCount);
    SaveScriptObjects(AStream);
  end;
  // idSaveGame::Close: every object of the list (the entities, in the order of the table) saved by its classes
  LSave.Close;
end;

procedure TD3GameSaveGame.Restore(const AStream: TStream);
var
  LRestore: ID3RestoreGame;
  LCount: Integer;
  LIndex: Integer;
  LSaved: TArray<TD3SavedEntity>;
  LInSave: TArray<Boolean>;
  LNumber: Integer;
  LEntity: TD3Entity;
  LState: TD3GameSaveState;
  LActive: TArray<Integer>;
  LObjects: TArray<TObject>;
  LNumbers: TArray<Integer>;
  LIsActive: array of Boolean;
  LMaxSpawnId: Integer;
begin
  LMaxSpawnId := -1;
  LRestore := TD3RestoreGame.Create(AStream, FClasses, nil, nil, FMaterials);
  LRestore.ReadBuildNumber;
  LCount := LRestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    LRestore.Error(AnsiString(Format(SBadCount, [LCount])));
  SetLength(LSaved, LCount);
  SetLength(LInSave, D3_MAX_GENTITIES);
  for LIndex := 0 to LCount - 1 do
  begin
    LSaved[LIndex].Number := LRestore.ReadInt;
    LSaved[LIndex].SpawnId := LRestore.ReadInt;
    LSaved[LIndex].ClassName := LRestore.ReadString;
    LSaved[LIndex].Name := LRestore.ReadString;
    LNumber := LSaved[LIndex].Number;
    if (LNumber < 0) or (LNumber >= D3_MAX_GENTITIES) then
      LRestore.Error(AnsiString(Format(SBadCount, [LNumber])));
    // the same entity twice would be restored twice (and its object twice in the list)
    if LInSave[LNumber] then
      LRestore.Error(AnsiString(Format(SDuplicateEntity, [LNumber])));
    if LSaved[LIndex].SpawnId > LMaxSpawnId then
      LMaxSpawnId := LSaved[LIndex].SpawnId;
    LEntity := FGame.Entities[LNumber];
    if (not Assigned(LEntity)) or (FGame.SpawnIds[LNumber] <> LSaved[LIndex].SpawnId) or
      (LEntity.GetClassname <> LSaved[LIndex].ClassName) or (LEntity.GetName <> LSaved[LIndex].Name) then
      LRestore.Error(AnsiString(Format(SNoMatch, [LNumber, string(LSaved[LIndex].ClassName),
        LSaved[LIndex].SpawnId])));
    LInSave[LNumber] := True;
  end;
  // the entities that were gone when the game was saved (a trigger that removed itself)
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if Assigned(FGame.Entities[LNumber]) and not LInSave[LNumber] then
      FGame.RemoveEntity(LNumber);
  // the objects of the save are the entities of the table, in its order (ReadObject gives them by index)
  SetLength(LObjects, LCount);
  for LIndex := 0 to LCount - 1 do
    LObjects[LIndex] := FGame.Entities[LSaved[LIndex].Number];
  LRestore.UseObjects(LObjects);
  LState := Default(TD3GameSaveState);
  LState.FirstFreeIndex := LRestore.ReadInt;
  LState.NumEntities := LRestore.ReadInt;
  LCount := LRestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    LRestore.Error(AnsiString(Format(SBadCount, [LCount])));
  SetLength(LActive, LCount);
  SetLength(LIsActive, D3_MAX_GENTITIES);
  for LIndex := 0 to LCount - 1 do
  begin
    LNumber := LRestore.ReadInt;
    // an entity of the table, once: the active list is a linked list of the entities
    if (LNumber < 0) or (LNumber >= D3_MAX_GENTITIES) or (not LInSave[LNumber]) or LIsActive[LNumber] then
      LRestore.Error(AnsiString(Format(SBadActiveEntity, [LNumber])));
    LIsActive[LNumber] := True;
    LActive[LIndex] := LNumber;
  end;
  LState.NumEntitiesToDeactivate := LRestore.ReadInt;
  LState.SortPushers := LRestore.ReadBool;
  LState.SortTeamMasters := LRestore.ReadBool;
  LState.RandomSeed := LRestore.ReadInt;
  LState.SessionCommand := LRestore.ReadString;
  LState.CinematicSkipTime := LRestore.ReadInt;
  LState.CinematicStopTime := LRestore.ReadInt;
  LState.CinematicMaxSkipTime := LRestore.ReadInt;
  LState.InCinematic := LRestore.ReadBool;
  LState.SkipCinematic := LRestore.ReadBool;
  LState.FrameNum := LRestore.ReadInt;
  LState.PreviousTime := LRestore.ReadInt;
  LState.Time := LRestore.ReadInt;
  LState.VacuumAreaNum := LRestore.ReadInt;
  LState.SpawnCount := LRestore.ReadInt;
  LState.Camera := LRestore.ReadObject;
  LState.NextGibTime := LRestore.ReadInt;
  CheckSaveState(LRestore, LState, LMaxSpawnId);
  FGame.RestoreSaveState(LState);
  RestoreEnemyLists(LRestore, LInSave);
  if LRestore.ReadBool then
  begin
    if not Assigned(FMachine) then
      LRestore.Error(SNoMachine);
    try
      if not FMachine.Restore(AStream) then
        LRestore.Error(SScriptChanged);
    except
      on E: EDoomScriptError do
        LRestore.Error(AnsiString(Format(SScriptError, [E.Message])));
    end;
    LCount := LRestore.ReadInt;
    if LCount < 0 then
      LRestore.Error(AnsiString(Format(SBadSpawnCount, [LCount])));
    FMachine.Entities.SpawnCount := LCount;
    // idEntity::Restore sets the name again: the entity variables of the scripts compiled again point to the entities
    for LIndex := 0 to Length(LSaved) - 1 do
      FGame.SetScriptEntity(LSaved[LIndex].Name, LSaved[LIndex].Number);
    SetLength(LNumbers, Length(LSaved));
    for LIndex := 0 to Length(LSaved) - 1 do
      LNumbers[LIndex] := LSaved[LIndex].Number;
    RestoreScriptObjects(LRestore, AStream, LNumbers);
  end;
  // idRestoreGame::RestoreObjects: the entities, by their classes, in the order of the table
  LRestore.RestoreObjects;
  // a number of the game drawn while the entities were read would make the restored game another one
  if FGame.GetSaveState.RandomSeed <> LState.RandomSeed then
    LRestore.Error(SRandomDrawn);
  // last: the restore of an entity may show or hide it, which changes the list
  FGame.RestoreActiveEntities(LActive);
end;

end.
