{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the routing of an AAS that is not      }
{  initialized yet                                                             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): be_aas_route.c. }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Bot.NullRouter;

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Aas.Types, DelphiDoom.Aas.Route.Types,
  DelphiDoom.Aas.Route.Intf;

type
  /// <summary>
  ///   What the routing functions of the C answer while aasworld.initialized is false: no route, no travel time, no
  ///   reachability (the router of the map exists only when the initialization has finished). The bots ask the
  ///   world for a router at any time, so they get this one until then
  /// </summary>
  TQ3BotNullRouter = class(TInterfacedObject, IAasRouter)
  public
    /// <summary>Always False: there is no route.</summary>
    function AreaRouteToGoalArea(const AAreaNum: Integer; const AOrigin: PVec3; const AGoalAreaNum,
      ATravelFlags: Integer; var ATravelTime, AReachNum: Integer): Boolean;
    /// <summary>Always 0: no travel time.</summary>
    function AreaTravelTimeToGoalArea(const AAreaNum: Integer; const AOrigin: PVec3; const AGoalAreaNum,
      ATravelFlags: Integer): Integer;
    /// <summary>Always 0: no reachability.</summary>
    function AreaReachabilityToGoalArea(const AAreaNum: Integer; const AOrigin: PVec3; const AGoalAreaNum,
      ATravelFlags: Integer): Integer;
    /// <summary>
    ///   Initializes ARoute with no stop event and the goal as end area; True only when the start is the
    ///   goal area.
    /// </summary>
    function PredictRoute(var ARoute: TAasPredictRoute; const AAreaNum: Integer; const AOrigin: TVec3;
      const AGoalAreaNum, ATravelFlags, AMaxAreas, AMaxTime, AStopEvent, AStopContents, AStopTravelFlags,
      AStopAreaNum: Integer): Boolean;
    /// <summary>Always 0: nothing is enabled or disabled.</summary>
    function EnableRoutingArea(const AAreaNum, AEnable: Integer): Integer;
    /// <summary>Always 0: no travel flags.</summary>
    function AreaContentsTravelFlags(const AAreaNum: Integer): Integer;
    /// <summary>Always 0: no travel time.</summary>
    function AreaTravelTime(const AAreaNum: Integer; const AStart, AEnd: TVec3): Integer;
    /// <summary>Always 0: no travel flag.</summary>
    function TravelFlagForType(const ATravelType: Integer): Integer;
    /// <summary>Gives a zeroed reachability.</summary>
    procedure ReachabilityFromNum(const ANum: Integer; var AReach: TAasReachability);
    /// <summary>Always 0: no next reachability.</summary>
    function NextAreaReachability(const AAreaNum, AReachNum: Integer): Integer;
    /// <summary>Always 0: no next reachability.</summary>
    function NextModelReachability(const ANum, AModelNum: Integer): Integer;
    /// <summary>Always 0: no hiding area.</summary>
    function NearestHideArea(const ASrcNum: Integer; const AOrigin: TVec3; const AAreaNum, AEnemyNum: Integer;
      const AEnemyOrigin: TVec3; const AEnemyAreaNum, ATravelFlags: Integer): Integer;
    /// <summary>Always 0: no alternative route goals (AGoals untouched).</summary>
    function AlternativeRouteGoals(const AStart: TVec3; const AStartAreaNum: Integer; const AGoal: TVec3;
      const AGoalAreaNum, ATravelFlags: Integer; var AGoals: TArray<TAasAltRouteGoal>; const AMaxGoals,
      AType: Integer): Integer;
    /// <summary>Gives zero caches and zero memory: this router keeps none.</summary>
    procedure CacheStatistics(out AAreaCaches, APortalCaches, AMemory: Integer);
    /// <summary>Gives zero updates: this router has nothing to update.</summary>
    procedure UpdateCounts(out AAreaUpdates, APortalUpdates: Integer);
  end;

implementation

function TQ3BotNullRouter.AreaRouteToGoalArea(const AAreaNum: Integer; const AOrigin: PVec3; const AGoalAreaNum,
  ATravelFlags: Integer; var ATravelTime, AReachNum: Integer): Boolean;
begin
  Result := False;
end;

function TQ3BotNullRouter.AreaTravelTimeToGoalArea(const AAreaNum: Integer; const AOrigin: PVec3;
  const AGoalAreaNum, ATravelFlags: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.AreaReachabilityToGoalArea(const AAreaNum: Integer; const AOrigin: PVec3;
  const AGoalAreaNum, ATravelFlags: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.PredictRoute(var ARoute: TAasPredictRoute; const AAreaNum: Integer; const AOrigin: TVec3;
  const AGoalAreaNum, ATravelFlags, AMaxAreas, AMaxTime, AStopEvent, AStopContents, AStopTravelFlags,
  AStopAreaNum: Integer): Boolean;
begin
  ARoute.StopEvent := 0;
  ARoute.EndArea := AGoalAreaNum;
  ARoute.EndContents := 0;
  ARoute.EndTravelFlags := 0;
  ARoute.EndPos := AOrigin;
  ARoute.Time := 0;
  Result := AAreaNum = AGoalAreaNum;
end;

function TQ3BotNullRouter.EnableRoutingArea(const AAreaNum, AEnable: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.AreaContentsTravelFlags(const AAreaNum: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.AreaTravelTime(const AAreaNum: Integer; const AStart, AEnd: TVec3): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.TravelFlagForType(const ATravelType: Integer): Integer;
begin
  Result := 0;
end;

procedure TQ3BotNullRouter.ReachabilityFromNum(const ANum: Integer; var AReach: TAasReachability);
begin
  AReach := Default(TAasReachability);
end;

function TQ3BotNullRouter.NextAreaReachability(const AAreaNum, AReachNum: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.NextModelReachability(const ANum, AModelNum: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.NearestHideArea(const ASrcNum: Integer; const AOrigin: TVec3; const AAreaNum,
  AEnemyNum: Integer; const AEnemyOrigin: TVec3; const AEnemyAreaNum, ATravelFlags: Integer): Integer;
begin
  Result := 0;
end;

function TQ3BotNullRouter.AlternativeRouteGoals(const AStart: TVec3; const AStartAreaNum: Integer;
  const AGoal: TVec3; const AGoalAreaNum, ATravelFlags: Integer; var AGoals: TArray<TAasAltRouteGoal>; const AMaxGoals,
  AType: Integer): Integer;
begin
  Result := 0;
end;

procedure TQ3BotNullRouter.CacheStatistics(out AAreaCaches, APortalCaches, AMemory: Integer);
begin
  AAreaCaches := 0;
  APortalCaches := 0;
  AMemory := 0;
end;

procedure TQ3BotNullRouter.UpdateCounts(out AAreaUpdates, APortalUpdates: Integer);
begin
  AAreaUpdates := 0;
  APortalUpdates := 0;
end;

end.
