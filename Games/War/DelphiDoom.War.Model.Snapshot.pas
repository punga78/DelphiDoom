{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the state of the model taken and put back         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Snapshot;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Sound.Intf, DelphiDoom.War.Map.PathGrid,
  DelphiDoom.War.Model.World, DelphiDoom.War.Model.Context;

type
  /// <summary>
  ///   Takes the state of a world of the model as bytes and puts it back into a world made the same way (steps of the
  ///   snapshot of a saved game, issue #253). In it: the entities and their animations, the states, the players, the
  ///   clock and the settings of the context, the selection and its groups, the occupation of the tiles, the grid of
  ///   the near units as the last tic left it, the flow fields, the fog (the one of the context, which its updater
  ///   writes as TWarModelFactory.AttachFog makes them), the roads, the walls and the ruins, the trees of the forests
  ///   of the gatherers, the computer players and the generator of random numbers
  /// </summary>
  /// <remarks>
  ///   A world that has what it cannot keep is refused (EWarException) instead of losing it: a steering without
  ///   IWarSteeringState, a fog updater without the fog in the context, computer players without IWarComputerState.
  ///   The world of a game map (TWarModelFactory.CreateMapBinding) is held whole; the tiles of the map that the felled
  ///   trees change and everything of the scene are the scene's (TWarMapScene.SaveState). The bytes are the same at 32
  ///   and 64 bit and can be kept in a file (the snapshot section of a saved game, WAR_SAVE_FORMAT_VERSION 2): the
  ///   entities have their own flat records (TWarEntityRecordCodec), the parts added later are written one field at a
  ///   time (TWarStreamFields), the other parts are arrays of numbers or records of the model without pointers, whose
  ///   sizes the tests hold
  /// </remarks>
  TWarModelSnapshot = class
  strict private
    FWorld: TWarModelWorld;
    FGrid: TWarPathGrid;
    FRandom: IWarRandomState;
    procedure CheckBoundary;
    procedure SaveParts(const AStream: TStream);
    procedure CheckParts(const AStream: TStream);
    procedure SaveSteering(const AStream: TStream);
    procedure LoadSteering(const AStream: TStream);
    procedure SaveUnitGrid(const AStream: TStream);
    procedure LoadUnitGrid(const AStream: TStream);
    procedure SaveFog(const AStream: TStream);
    procedure LoadFog(const AStream: TStream);
    procedure SaveContext(const AStream: TStream);
    procedure LoadContext(const AStream: TStream);
    procedure SaveSelection(const AStream: TStream);
    procedure LoadSelection(const AStream: TStream);
    procedure SaveGrid(const AStream: TStream);
    procedure LoadGrid(const AStream: TStream);
    procedure SaveTerrain(const AStream: TStream);
    procedure LoadTerrain(const AStream: TStream);
  public
    /// <summary>
    ///   AGrid is the one the occupancy of the world writes and ARandom the generator the world draws from; neither is
    ///   owned
    /// </summary>
    constructor Create(const AWorld: TWarModelWorld; const AGrid: TWarPathGrid; const ARandom: IWarRandomState);
    /// <summary>The state of the world, to be asked between two tics</summary>
    function Capture: TBytes;
    /// <summary>
    ///   Replaces the state of the world with the one in AData. EWarException if AData is not a state taken by Capture;
    ///   the world is then to be thrown away
    /// </summary>
    procedure Restore(const AData: TBytes);
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Map.Grid,
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Intf, DelphiDoom.War.Ai.Intf;

const
  // 'WMS5'
  SNAPSHOT_SIGNATURE: Cardinal = $35534D57;
  // the optional parts: steering, grid of the near units, fog and its updater, forests of the gatherers, computer players
  PARTS_COUNT = 6;

resourcestring
  SWarSnapshotBadData = 'The data are not a saved state of the model';
  SWarSnapshotOutside = 'The snapshot of the model does not hold %s';
  SWarSnapshotOtherWorld =
    'The saved state is of a world with other parts (flow fields, grid of the units, fog, forests, computer players)';

{ TWarModelSnapshot }

constructor TWarModelSnapshot.Create(const AWorld: TWarModelWorld; const AGrid: TWarPathGrid;
  const ARandom: IWarRandomState);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AGrid) then
    raise EArgumentNilException.Create('AGrid');
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  FWorld := AWorld;
  FGrid := AGrid;
  FRandom := ARandom;
end;

procedure TWarModelSnapshot.CheckBoundary;

  procedure Refuse(AUsed: Boolean; const AWhat: string);
  begin
    if AUsed then
      raise EWarException.CreateFmt(SWarSnapshotOutside, [AWhat]);
  end;

var
  LContext: TWarModelContext;
begin
  LContext := FWorld.Context;
  Refuse(Assigned(LContext.Steering) and not Supports(LContext.Steering, IWarSteeringState),
    'this steering of the units');
  Refuse(Assigned(LContext.FogUpdater) and not Assigned(LContext.Fog), 'a fog that is not in the context');
  Refuse(Assigned(FWorld.ComputerPlayers) and not Supports(FWorld.ComputerPlayers, IWarComputerState),
    'these computer players');
end;

function TWarModelSnapshot.Capture: TBytes;
var
  LStream: TBytesStream;
  LSignature: Cardinal;
  LState: Cardinal;
begin
  CheckBoundary;
  LStream := TBytesStream.Create;
  try
    LSignature := SNAPSHOT_SIGNATURE;
    LStream.WriteBuffer(LSignature, SizeOf(LSignature));
    SaveParts(LStream);
    LState := FRandom.GetState;
    LStream.WriteBuffer(LState, SizeOf(LState));
    SaveContext(LStream);
    FWorld.Context.Pool.SaveTo(LStream);
    FWorld.Context.Storage.SaveTo(LStream);
    SaveSelection(LStream);
    SaveGrid(LStream);
    SaveUnitGrid(LStream);
    SaveSteering(LStream);
    SaveFog(LStream);
    SaveTerrain(LStream);
    Result := Copy(LStream.Bytes, 0, Integer(LStream.Size));
  finally
    LStream.Free;
  end;
end;

procedure TWarModelSnapshot.Restore(const AData: TBytes);
var
  LStream: TBytesStream;
  LSignature: Cardinal;
  LState: Cardinal;
begin
  CheckBoundary;
  LStream := TBytesStream.Create(AData);
  try
    try
      LStream.ReadBuffer(LSignature, SizeOf(LSignature));
      if LSignature <> SNAPSHOT_SIGNATURE then
        raise EWarException.Create(SWarSnapshotBadData);
      // before anything is written into the world
      CheckParts(LStream);
      LStream.ReadBuffer(LState, SizeOf(LState));
      LoadContext(LStream);
      FWorld.Context.Pool.LoadFrom(LStream);
      FWorld.Context.Storage.LoadFrom(LStream);
      LoadSelection(LStream);
      LoadGrid(LStream);
      LoadUnitGrid(LStream);
      LoadSteering(LStream);
      LoadFog(LStream);
      LoadTerrain(LStream);
    except
      on EStreamError do
        raise EWarException.Create(SWarSnapshotBadData);
    end;
    if LStream.Position <> LStream.Size then
      raise EWarException.Create(SWarSnapshotBadData);
  finally
    LStream.Free;
  end;
  FRandom.SetState(LState);
end;

// which of the optional parts follow
procedure TWarModelSnapshot.SaveParts(const AStream: TStream);
var
  LParts: array[0..PARTS_COUNT - 1] of Boolean;
begin
  LParts[0] := Assigned(FWorld.Context.Steering);
  LParts[1] := Assigned(FWorld.Context.UnitGrid);
  LParts[2] := Assigned(FWorld.Context.Fog);
  LParts[3] := Assigned(FWorld.Context.FogUpdater);
  LParts[4] := Assigned(FWorld.Context.Gather);
  LParts[5] := Assigned(FWorld.ComputerPlayers);
  AStream.WriteBuffer(LParts, SizeOf(LParts));
end;

procedure TWarModelSnapshot.CheckParts(const AStream: TStream);
var
  LParts: array[0..PARTS_COUNT - 1] of Boolean;
begin
  AStream.ReadBuffer(LParts, SizeOf(LParts));
  if (LParts[0] <> Assigned(FWorld.Context.Steering)) or (LParts[1] <> Assigned(FWorld.Context.UnitGrid)) or
    (LParts[2] <> Assigned(FWorld.Context.Fog)) or (LParts[3] <> Assigned(FWorld.Context.FogUpdater)) or
    (LParts[4] <> Assigned(FWorld.Context.Gather)) or (LParts[5] <> Assigned(FWorld.ComputerPlayers)) then
    raise EWarException.Create(SWarSnapshotOtherWorld);
end;

// what the game builds and destroys on the map: roads, walls and ruins always (empty in a world without a map), the
// trees of the gatherers and the computer players when the world has them
procedure TWarModelSnapshot.SaveTerrain(const AStream: TStream);
var
  LComputers: IWarComputerState;
begin
  FWorld.Context.Roads.SaveTo(AStream);
  FWorld.Context.Walls.SaveTo(AStream);
  FWorld.Context.Ruins.SaveTo(AStream);
  if Assigned(FWorld.Context.Gather) then
    FWorld.Context.Gather.Forests.SaveTo(AStream);
  if Supports(FWorld.ComputerPlayers, IWarComputerState, LComputers) then
    LComputers.SaveTo(AStream);
end;

procedure TWarModelSnapshot.LoadTerrain(const AStream: TStream);
var
  LComputers: IWarComputerState;
begin
  FWorld.Context.Roads.LoadFrom(AStream);
  FWorld.Context.Walls.LoadFrom(AStream);
  FWorld.Context.Ruins.LoadFrom(AStream);
  if Assigned(FWorld.Context.Gather) then
    FWorld.Context.Gather.Forests.LoadFrom(AStream);
  if Supports(FWorld.ComputerPlayers, IWarComputerState, LComputers) then
    LComputers.LoadFrom(AStream);
end;

procedure TWarModelSnapshot.SaveSteering(const AStream: TStream);
var
  LSteering: IWarSteeringState;
begin
  if Supports(FWorld.Context.Steering, IWarSteeringState, LSteering) then
    LSteering.SaveTo(AStream);
end;

procedure TWarModelSnapshot.LoadSteering(const AStream: TStream);
var
  LSteering: IWarSteeringState;
begin
  if Supports(FWorld.Context.Steering, IWarSteeringState, LSteering) then
    LSteering.LoadFrom(AStream);
end;

// the avoidance reads, during the states, the grid of the tic before: building it again from the positions of now
// would not give the same one (who started to die or was summoned after it was built)
procedure TWarModelSnapshot.SaveUnitGrid(const AStream: TStream);
begin
  if Assigned(FWorld.Context.UnitGrid) then
    FWorld.Context.UnitGrid.SaveTo(AStream);
end;

procedure TWarModelSnapshot.LoadUnitGrid(const AStream: TStream);
begin
  if Assigned(FWorld.Context.UnitGrid) then
    FWorld.Context.UnitGrid.LoadFrom(AStream);
end;

// the fog keeps what has been seen: the units of now cannot make it again
procedure TWarModelSnapshot.SaveFog(const AStream: TStream);
begin
  if Assigned(FWorld.Context.Fog) then
    FWorld.Context.Fog.SaveTo(AStream);
end;

procedure TWarModelSnapshot.LoadFog(const AStream: TStream);
begin
  if Assigned(FWorld.Context.Fog) then
    FWorld.Context.Fog.LoadFrom(AStream);
end;

procedure TWarModelSnapshot.SaveContext(const AStream: TStream);
var
  LContext: TWarModelContext;
  LIndex: Integer;
  LCount: Integer;
  LViewportTop: Single;
  LRealTime: Double;
  LFlags: array[0..2] of Boolean;
begin
  LContext := FWorld.Context;
  for LIndex := 0 to WAR_MAX_PLAYERS_COUNT - 1 do
    AStream.WriteBuffer(LContext.Players[LIndex]^, SizeOf(TWarPlayerInfo));
  AStream.WriteBuffer(LContext.Clock^, SizeOf(TWarGameClock));
  LCount := LContext.PlayersCount;
  AStream.WriteBuffer(LCount, SizeOf(LCount));
  LViewportTop := LContext.ViewportTop;
  AStream.WriteBuffer(LViewportTop, SizeOf(LViewportTop));
  LRealTime := LContext.RealTime;
  AStream.WriteBuffer(LRealTime, SizeOf(LRealTime));
  LFlags[0] := LContext.UnsignedDirections;
  LFlags[1] := LContext.InterruptibleCasts;
  LFlags[2] := LContext.HurryUp;
  AStream.WriteBuffer(LFlags, SizeOf(LFlags));
end;

procedure TWarModelSnapshot.LoadContext(const AStream: TStream);
var
  LContext: TWarModelContext;
  LIndex: Integer;
  LCount: Integer;
  LViewportTop: Single;
  LRealTime: Double;
  LFlags: array[0..2] of Boolean;
begin
  LContext := FWorld.Context;
  for LIndex := 0 to WAR_MAX_PLAYERS_COUNT - 1 do
    AStream.ReadBuffer(LContext.Players[LIndex]^, SizeOf(TWarPlayerInfo));
  AStream.ReadBuffer(LContext.Clock^, SizeOf(TWarGameClock));
  AStream.ReadBuffer(LCount, SizeOf(LCount));
  LContext.PlayersCount := LCount;
  AStream.ReadBuffer(LViewportTop, SizeOf(LViewportTop));
  LContext.ViewportTop := LViewportTop;
  AStream.ReadBuffer(LRealTime, SizeOf(LRealTime));
  LContext.RealTime := LRealTime;
  AStream.ReadBuffer(LFlags, SizeOf(LFlags));
  LContext.UnsignedDirections := LFlags[0];
  LContext.InterruptibleCasts := LFlags[1];
  LContext.HurryUp := LFlags[2];
end;

// the current selection first, then the nine groups: for each the count and the ids
procedure TWarModelSnapshot.SaveSelection(const AStream: TStream);
var
  LGroup: Integer;
  LIndex: Integer;
  LCount: Integer;
  LId: Word;
begin
  LCount := FWorld.Context.Selection.Count;
  AStream.WriteBuffer(LCount, SizeOf(LCount));
  for LIndex := 0 to LCount - 1 do
  begin
    LId := FWorld.Context.Selection[LIndex];
    AStream.WriteBuffer(LId, SizeOf(LId));
  end;
  for LGroup := 0 to WAR_MODEL_SELECTION_GROUPS - 1 do
  begin
    LCount := FWorld.Context.Selection.GroupCount(LGroup);
    AStream.WriteBuffer(LCount, SizeOf(LCount));
    for LIndex := 0 to LCount - 1 do
    begin
      LId := FWorld.Context.Selection.GroupItem(LGroup, LIndex);
      AStream.WriteBuffer(LId, SizeOf(LId));
    end;
  end;
end;

procedure TWarModelSnapshot.LoadSelection(const AStream: TStream);

  function ReadIds: TArray<Word>;
  var
    LCount: Integer;
  begin
    AStream.ReadBuffer(LCount, SizeOf(LCount));
    if (LCount < 0) or (LCount > WAR_MODEL_MAX_SELECTED) then
      raise EWarException.Create(SWarSnapshotBadData);
    SetLength(Result, LCount);
    if LCount > 0 then
      AStream.ReadBuffer(Result[0], LCount * SizeOf(Word));
  end;

var
  LCurrent: TArray<Word>;
  LGroup: Integer;
begin
  LCurrent := ReadIds;
  // a group can only be written by storing the selection of the moment
  for LGroup := 0 to WAR_MODEL_SELECTION_GROUPS - 1 do
  begin
    FWorld.Context.Selection.Assign(ReadIds);
    FWorld.Context.Selection.StoreGroup(LGroup);
  end;
  FWorld.Context.Selection.Assign(LCurrent);
end;

procedure TWarModelSnapshot.SaveGrid(const AStream: TStream);
var
  LTiles: TArray<Word>;
begin
  LTiles := FGrid.ToArray;
  AStream.WriteBuffer(LTiles[0], Length(LTiles) * SizeOf(Word));
end;

procedure TWarModelSnapshot.LoadGrid(const AStream: TStream);
var
  LX: Integer;
  LY: Integer;
  LValue: Word;
begin
  for LY := 0 to WAR_MAP_TILES_HEIGHT - 1 do
    for LX := 0 to WAR_MAP_TILES_WIDTH - 1 do
    begin
      AStream.ReadBuffer(LValue, SizeOf(LValue));
      FGrid.SetTilesValue(LX, LY, 1, 1, LValue);
    end;
end;

end.
