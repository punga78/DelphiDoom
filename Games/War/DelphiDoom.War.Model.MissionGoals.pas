{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the goals of the campaign missions                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.MissionGoals;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Model.Context,
  DelphiDoom.War.Model.MissionGoals.Types;

type
  /// <summary>
  ///   Victory and defeat of the missions that the table of the C leaves without a rule, as the scripts of War1gus
  ///   (campaigns\*.sms, only read) state them. It works on the entities of the model and draws no random number (a saved
  ///   game is the replay of the frames)
  /// </summary>
  TWarMissionGoals = class
  strict private
    FContext: TWarModelContext;
    FRules: TWarGoalRules;
    function CountUnits(APlayer: Integer): Integer;
    function CountLiving(APlayer, AUnitType: Integer): Integer;
    function CountOpponents: Integer;
    function IsAtExit(APlayer, AUnitType: Integer): Boolean;
    function CheckOnlyBuildingLeft: TWarLevelResult;
    function CheckEscort: TWarLevelResult;
  public
    /// <summary>The goals on the model in play</summary>
    /// <param name="AContext">The model in play</param>
    /// <param name="ARules">The goals of the mission</param>
    constructor Create(const AContext: TWarModelContext; const ARules: TWarGoalRules);
    /// <summary>Once per tic: a captive that a unit of the player reaches becomes a unit of the player</summary>
    procedure Update;
    /// <summary>The victory is looked at first, as in the triggers of War1gus; wlrNone while neither holds</summary>
    function Check: TWarLevelResult;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.UnitClassifier,
  DelphiDoom.War.Model.UnitReach;

const
  /// <summary>The player who plays and the enemies of a campaign level</summary>
  HUMAN_PLAYER = 0;
  FIRST_ENEMY = 1;
  LAST_ENEMY = 3;

{ TWarMissionGoals }

constructor TWarMissionGoals.Create(const AContext: TWarModelContext; const ARules: TWarGoalRules);
begin
  inherited Create;
  if not Assigned(AContext) then
    raise EArgumentNilException.Create('AContext');
  FContext := AContext;
  FRules := ARules;
end;

procedure TWarMissionGoals.Update;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  if FRules.RescueDistance <= 0 then
    Exit;
  LUnits := FContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    LEntity := FContext.Pool.Slots[LUnits[LIndex]];
    // only those that walk: the gold mines of the neutral player stay where and whose they are
    if LEntity^.HasUnit and (LEntity^.UnitData.Player = FRules.CaptivePlayer) and
      TWarUnitClassifier.IsDude(LEntity^.UnitData.UnitType) and
      TWarUnitReach.IsNearUnitOf(FContext, LUnits[LIndex], HUMAN_PLAYER, FRules.RescueDistance) then
      LEntity^.UnitData.Player := HUMAN_PLAYER;
  end;
end;

function TWarMissionGoals.CountUnits(APlayer: Integer): Integer;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  Result := 0;
  LUnits := FContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    LEntity := FContext.Pool.Slots[LUnits[LIndex]];
    if LEntity^.HasUnit and (LEntity^.UnitData.Player = APlayer) then
      Inc(Result);
  end;
end;

function TWarMissionGoals.CountLiving(APlayer, AUnitType: Integer): Integer;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  Result := 0;
  LUnits := FContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    LEntity := FContext.Pool.Slots[LUnits[LIndex]];
    // a building that is collapsing is still there with no hit points
    if LEntity^.HasUnit and (LEntity^.UnitData.Player = APlayer) and (LEntity^.UnitData.UnitType = AUnitType) and
      (LEntity^.UnitData.Hp > 0) then
      Inc(Result);
  end;
end;

function TWarMissionGoals.CountOpponents: Integer;
var
  LPlayer: Integer;
begin
  Result := 0;
  for LPlayer := FIRST_ENEMY to LAST_ENEMY do
    Inc(Result, CountUnits(LPlayer));
end;

function TWarMissionGoals.IsAtExit(APlayer, AUnitType: Integer): Boolean;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  Result := False;
  LUnits := FContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    LEntity := FContext.Pool.Slots[LUnits[LIndex]];
    if LEntity^.HasUnit and (LEntity^.UnitData.Player = APlayer) and (LEntity^.UnitData.UnitType = AUnitType) and
      (LEntity^.UnitData.Hp > 0) and (TWarUnitReach.DistanceToTile(FContext, LUnits[LIndex], FRules.ExitTileX,
      FRules.ExitTileY) <= FRules.ExitDistance) then
      Exit(True);
  end;
end;

function TWarMissionGoals.CheckOnlyBuildingLeft: TWarLevelResult;
var
  LKept: Integer;
begin
  LKept := CountLiving(FIRST_ENEMY, FRules.KeptType);
  if (LKept = 1) and (CountOpponents = 1) then
    Result := wlrWin
  else if (LKept = 0) or (CountUnits(HUMAN_PLAYER) = 0) then
    Result := wlrLose
  else
    Result := wlrNone;
end;

function TWarMissionGoals.CheckEscort: TWarLevelResult;
begin
  if IsAtExit(HUMAN_PLAYER, FRules.CaptiveType) then
    Result := wlrWin
  else if (CountUnits(HUMAN_PLAYER) = 0) or
    ((CountLiving(HUMAN_PLAYER, FRules.CaptiveType) = 0) and (CountLiving(FRules.CaptivePlayer, FRules.CaptiveType) = 0)) then
    Result := wlrLose
  else
    Result := wlrNone;
end;

function TWarMissionGoals.Check: TWarLevelResult;
begin
  case FRules.Kind of
    wgkOnlyBuildingLeft: Result := CheckOnlyBuildingLeft;
    wgkEscort: Result := CheckEscort;
  else
    if (CountOpponents = 0) and ((FRules.Kind <> wgkNoOpponentsNorCaptives) or
      (CountLiving(FRules.CaptivePlayer, FRules.CaptiveType) = 0)) then
      Result := wlrWin
    else if CountUnits(HUMAN_PLAYER) = 0 then
      Result := wlrLose
    else
      Result := wlrNone;
  end;
end;

end.
