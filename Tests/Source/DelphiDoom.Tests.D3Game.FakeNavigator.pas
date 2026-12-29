{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a navigation with no file    }
{  where every point is in one area and every goal is reached in a straight   }
{  line                                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeNavigator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Plane,
  DelphiDoom.MapFile.Aas.Reachability, DelphiDoom.MapFile.Aas.Settings, DelphiDoom.MapFile.Aas.Trace,
  DelphiDoom.Aas.D3.Types, DelphiDoom.Aas.D3.Intf;

type
  /// <summary>
  ///   An <c>IAasNavigator</c> for the tests: area 1 everywhere, no wall, a path that goes straight to the goal. It
  ///   keeps what the last search of a path asked
  /// </summary>
  TD3FakeNavigator = class(TInterfacedObject, IAasNavigator)
  strict private
    FSettings: TAasSettings;
    FFlew: Boolean;
    FTravelFlags: Integer;
    FCenters: TArray<TIdVec3>;
  public
    /// <summary>Settings of the default box</summary>
    constructor Create;
    /// <summary>Frees the settings</summary>
    destructor Destroy; override;
    /// <summary>idAAS::GetSettings of the fake</summary>
    function GetSettings: TAasSettings;
    /// <summary>idAAS::PointAreaNum of the fake</summary>
    function PointAreaNum(const AOrigin: TIdVec3): Integer;
    /// <summary>idAAS::PointReachableAreaNum of the fake</summary>
    function PointReachableAreaNum(const AOrigin: TIdVec3; const ASearchBounds: TGeoBounds;
      const AAreaFlags: Integer): Integer;
    /// <summary>idAAS::BoundsReachableAreaNum of the fake</summary>
    function BoundsReachableAreaNum(const ABounds: TGeoBounds; const AAreaFlags: Integer): Integer;
    /// <summary>idAAS::PushPointIntoAreaNum of the fake</summary>
    procedure PushPointIntoAreaNum(const AAreaNum: Integer; var AOrigin: TIdVec3);
    /// <summary>idAAS::AreaCenter of the fake</summary>
    function AreaCenter(const AAreaNum: Integer): TIdVec3;
    /// <summary>idAAS::AreaFlags of the fake</summary>
    function AreaFlags(const AAreaNum: Integer): Integer;
    /// <summary>idAAS::AreaTravelFlags of the fake</summary>
    function AreaTravelFlags(const AAreaNum: Integer): Integer;
    /// <summary>idAAS::Trace of the fake</summary>
    function Trace(var ATrace: TAasTrace; const AStart, AEnd: TIdVec3): Boolean;
    /// <summary>idAAS::GetPlane of the fake</summary>
    function GetPlane(const APlaneNum: Integer): TGeoPlane;
    /// <summary>idAAS::GetWallEdges of the fake</summary>
    function GetWallEdges(const AAreaNum: Integer; const ABounds: TGeoBounds; const ATravelFlags: Integer;
      var AEdges: TArray<Integer>; const AMaxEdges: Integer): Integer;
    /// <summary>idAAS::SortWallEdges of the fake</summary>
    procedure SortWallEdges(var AEdges: TArray<Integer>; const ANumEdges: Integer);
    /// <summary>idAAS::GetEdgeVertexNumbers of the fake</summary>
    procedure GetEdgeVertexNumbers(const AEdgeNum: Integer; out AVertex0, AVertex1: Integer);
    /// <summary>idAAS::GetEdge of the fake</summary>
    procedure GetEdge(const AEdgeNum: Integer; out AStart, AEnd: TIdVec3);
    /// <summary>idAAS::SetAreaState of the fake</summary>
    function SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const ADisabled: Boolean): Boolean;
    /// <summary>idAAS::AddObstacle of the fake</summary>
    function AddObstacle(const ABounds: TGeoBounds): Integer;
    /// <summary>idAAS::RemoveObstacle of the fake</summary>
    procedure RemoveObstacle(const AHandle: Integer);
    /// <summary>idAAS::RemoveAllObstacles of the fake</summary>
    procedure RemoveAllObstacles;
    /// <summary>idAAS::TravelTimeToGoalArea of the fake</summary>
    function TravelTimeToGoalArea(const AAreaNum: Integer; const AOrigin: TIdVec3; const AGoalAreaNum,
      ATravelFlags: Integer): Integer;
    /// <summary>idAAS::RouteToGoalArea of the fake</summary>
    function RouteToGoalArea(const AAreaNum: Integer; const AOrigin: TIdVec3; const AGoalAreaNum,
      ATravelFlags: Integer; out ATravelTime: Integer; out AReach: TAasReachability): Boolean;
    /// <summary>idAAS::WalkPathToGoal of the fake</summary>
    function WalkPathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TIdVec3;
      const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3; const ATravelFlags: Integer): Boolean;
    /// <summary>idAAS::WalkPathValid of the fake</summary>
    function WalkPathValid(const AAreaNum: Integer; const AOrigin: TIdVec3; const AGoalAreaNum: Integer;
      const AGoalOrigin: TIdVec3; const ATravelFlags: Integer; out AEndPos: TIdVec3;
      out AEndAreaNum: Integer): Boolean;
    /// <summary>idAAS::FlyPathToGoal of the fake</summary>
    function FlyPathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TIdVec3;
      const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3; const ATravelFlags: Integer): Boolean;
    /// <summary>idAAS::FlyPathValid of the fake</summary>
    function FlyPathValid(const AAreaNum: Integer; const AOrigin: TIdVec3; const AGoalAreaNum: Integer;
      const AGoalOrigin: TIdVec3; const ATravelFlags: Integer; out AEndPos: TIdVec3;
      out AEndAreaNum: Integer): Boolean;
    /// <summary>idAAS::FindNearestGoal of the fake</summary>
    function FindNearestGoal(out AGoal: TAasGoal; const AAreaNum: Integer; const AOrigin, ATarget: TIdVec3;
      const ATravelFlags: Integer; var AObstacles: array of TAasObstacle;
      const ACallback: IAasAreaCallback): Boolean;
    /// <summary>The last path was asked to fly</summary>
    property Flew: Boolean read FFlew;
    /// <summary>The travel flags of the last path</summary>
    property TravelFlags: Integer read FTravelFlags;
    /// <summary>The centres of the areas from 1 on, in the order of the search of a goal; empty: no goal</summary>
    property Centers: TArray<TIdVec3> read FCenters write FCenters;
  end;

implementation

uses
  System.SysUtils;

constructor TD3FakeNavigator.Create;
begin
  inherited Create;
  FSettings := TAasSettings.Create;
end;

destructor TD3FakeNavigator.Destroy;
begin
  FreeAndNil(FSettings);
  inherited Destroy;
end;

function TD3FakeNavigator.GetSettings: TAasSettings;
begin
  Result := FSettings;
end;

function TD3FakeNavigator.PointAreaNum(const AOrigin: TIdVec3): Integer;
begin
  Result := 1;
end;

function TD3FakeNavigator.PointReachableAreaNum(const AOrigin: TIdVec3; const ASearchBounds: TGeoBounds;
  const AAreaFlags: Integer): Integer;
begin
  Result := 1;
end;

function TD3FakeNavigator.BoundsReachableAreaNum(const ABounds: TGeoBounds; const AAreaFlags: Integer): Integer;
begin
  Result := 1;
end;

procedure TD3FakeNavigator.PushPointIntoAreaNum(const AAreaNum: Integer; var AOrigin: TIdVec3);
begin
end;

function TD3FakeNavigator.AreaCenter(const AAreaNum: Integer): TIdVec3;
begin
  Result := Default(TIdVec3);
  if (AAreaNum > 0) and (AAreaNum <= Length(FCenters)) then
    Result := FCenters[AAreaNum - 1];
end;

function TD3FakeNavigator.AreaFlags(const AAreaNum: Integer): Integer;
begin
  Result := 0;
end;

function TD3FakeNavigator.AreaTravelFlags(const AAreaNum: Integer): Integer;
begin
  Result := 0;
end;

function TD3FakeNavigator.Trace(var ATrace: TAasTrace; const AStart, AEnd: TIdVec3): Boolean;
begin
  Result := False;
end;

function TD3FakeNavigator.GetPlane(const APlaneNum: Integer): TGeoPlane;
begin
  Result := Default(TGeoPlane);
end;

function TD3FakeNavigator.GetWallEdges(const AAreaNum: Integer; const ABounds: TGeoBounds;
  const ATravelFlags: Integer; var AEdges: TArray<Integer>; const AMaxEdges: Integer): Integer;
begin
  Result := 0;
end;

procedure TD3FakeNavigator.SortWallEdges(var AEdges: TArray<Integer>; const ANumEdges: Integer);
begin
end;

procedure TD3FakeNavigator.GetEdgeVertexNumbers(const AEdgeNum: Integer; out AVertex0, AVertex1: Integer);
begin
  AVertex0 := 0;
  AVertex1 := 0;
end;

procedure TD3FakeNavigator.GetEdge(const AEdgeNum: Integer; out AStart, AEnd: TIdVec3);
begin
  AStart := Default(TIdVec3);
  AEnd := Default(TIdVec3);
end;

function TD3FakeNavigator.SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer;
  const ADisabled: Boolean): Boolean;
begin
  Result := False;
end;

function TD3FakeNavigator.AddObstacle(const ABounds: TGeoBounds): Integer;
begin
  Result := -1;
end;

procedure TD3FakeNavigator.RemoveObstacle(const AHandle: Integer);
begin
end;

procedure TD3FakeNavigator.RemoveAllObstacles;
begin
end;

function TD3FakeNavigator.TravelTimeToGoalArea(const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum, ATravelFlags: Integer): Integer;
begin
  Result := 0;
end;

function TD3FakeNavigator.RouteToGoalArea(const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum, ATravelFlags: Integer; out ATravelTime: Integer; out AReach: TAasReachability): Boolean;
begin
  ATravelTime := 0;
  AReach := nil;
  Result := False;
end;

function TD3FakeNavigator.WalkPathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3; const ATravelFlags: Integer): Boolean;
begin
  APath := Default(TAasPath);
  APath.MoveGoal := AGoalOrigin;
  APath.MoveAreaNum := AGoalAreaNum;
  FFlew := False;
  FTravelFlags := ATravelFlags;
  Result := True;
end;

function TD3FakeNavigator.WalkPathValid(const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3; const ATravelFlags: Integer; out AEndPos: TIdVec3;
  out AEndAreaNum: Integer): Boolean;
begin
  AEndPos := AGoalOrigin;
  AEndAreaNum := AGoalAreaNum;
  Result := True;
end;

function TD3FakeNavigator.FlyPathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3; const ATravelFlags: Integer): Boolean;
begin
  Result := WalkPathToGoal(APath, AAreaNum, AOrigin, AGoalAreaNum, AGoalOrigin, ATravelFlags);
  FFlew := True;
end;

function TD3FakeNavigator.FlyPathValid(const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3; const ATravelFlags: Integer; out AEndPos: TIdVec3;
  out AEndAreaNum: Integer): Boolean;
begin
  Result := WalkPathValid(AAreaNum, AOrigin, AGoalAreaNum, AGoalOrigin, ATravelFlags, AEndPos, AEndAreaNum);
end;

function TD3FakeNavigator.FindNearestGoal(out AGoal: TAasGoal; const AAreaNum: Integer; const AOrigin,
  ATarget: TIdVec3; const ATravelFlags: Integer; var AObstacles: array of TAasObstacle;
  const ACallback: IAasAreaCallback): Boolean;
var
  LAreaNum: Integer;
begin
  AGoal := Default(TAasGoal);
  Result := False;
  for LAreaNum := 1 to Length(FCenters) do
    if ACallback.TestArea(Self, LAreaNum) then
    begin
      AGoal.AreaNum := LAreaNum;
      AGoal.Origin := AreaCenter(LAreaNum);
      Exit(True);
    end;
end;

end.
