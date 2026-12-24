{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the navigation of the        }
{  scenarios of the sight                                                      }
{                                                                              }
{  The idAAS of Tools\Verifica\255\harness_sight.cpp written in Delphi (the    }
{  command "aas 1"): the area numbers and the answers of the paths come from  }
{  two queues (0 and false when they are empty) and every question is written  }
{  as a line of the golden format.                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SightNavigator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.Plane, DelphiDoom.MapFile.Aas.Reachability, DelphiDoom.MapFile.Aas.Settings,
  DelphiDoom.MapFile.Aas.Trace, DelphiDoom.Aas.D3.Types, DelphiDoom.Aas.D3.Intf;

type
  /// <summary>An <c>IAasNavigator</c> that answers from queues and writes what it is asked</summary>
  TD3SightQueueNavigator = class(TInterfacedObject, IAasNavigator)
  strict private
    FOut: TStrings;
    FAreas: TList<Integer>;
    FPaths: TList<Integer>;
    FSettings: TAasSettings;
    function Pop(const AQueue: TList<Integer>): Integer;
    function AnswerPath(const AWhat: string; const AAreaNum: Integer; const AOrigin: TGeoVec3;
      const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer): Boolean;
  public
    /// <summary>The navigation of the runner: its output and its two queues (not owned)</summary>
    constructor Create(const AOut: TStrings; const AAreas, APaths: TList<Integer>);
    /// <summary>Frees the settings</summary>
    destructor Destroy; override;
    /// <summary>The default box of idAASSettings</summary>
    function GetSettings: TAasSettings;
    /// <summary>Not asked by the scenarios: 0</summary>
    function PointAreaNum(const AOrigin: TGeoVec3): Integer;
    /// <summary>The next area of the queue</summary>
    function PointReachableAreaNum(const AOrigin: TGeoVec3; const ASearchBounds: TGeoBounds;
      const AAreaFlags: Integer): Integer;
    /// <summary>Not asked by the scenarios: 0</summary>
    function BoundsReachableAreaNum(const ABounds: TGeoBounds; const AAreaFlags: Integer): Integer;
    /// <summary>Nothing moves</summary>
    procedure PushPointIntoAreaNum(const AAreaNum: Integer; var AOrigin: TGeoVec3);
    /// <summary>Not asked by the scenarios: the origin</summary>
    function AreaCenter(const AAreaNum: Integer): TGeoVec3;
    /// <summary>Not asked by the scenarios: 0</summary>
    function AreaFlags(const AAreaNum: Integer): Integer;
    /// <summary>Not asked by the scenarios: 0</summary>
    function AreaTravelFlags(const AAreaNum: Integer): Integer;
    /// <summary>Not asked by the scenarios: false</summary>
    function Trace(var ATrace: TAasTrace; const AStart, AEnd: TGeoVec3): Boolean;
    /// <summary>Not asked by the scenarios</summary>
    function GetPlane(const APlaneNum: Integer): TGeoPlane;
    /// <summary>Not asked by the scenarios: none</summary>
    function GetWallEdges(const AAreaNum: Integer; const ABounds: TGeoBounds; const ATravelFlags: Integer;
      var AEdges: TArray<Integer>; const AMaxEdges: Integer): Integer;
    /// <summary>Not asked by the scenarios</summary>
    procedure SortWallEdges(var AEdges: TArray<Integer>; const ANumEdges: Integer);
    /// <summary>Not asked by the scenarios</summary>
    procedure GetEdgeVertexNumbers(const AEdgeNum: Integer; out AVertex0, AVertex1: Integer);
    /// <summary>Not asked by the scenarios</summary>
    procedure GetEdge(const AEdgeNum: Integer; out AStart, AEnd: TGeoVec3);
    /// <summary>Not asked by the scenarios: false</summary>
    function SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const ADisabled: Boolean): Boolean;
    /// <summary>Not asked by the scenarios: -1</summary>
    function AddObstacle(const ABounds: TGeoBounds): Integer;
    /// <summary>Not asked by the scenarios</summary>
    procedure RemoveObstacle(const AHandle: Integer);
    /// <summary>Not asked by the scenarios</summary>
    procedure RemoveAllObstacles;
    /// <summary>Not asked by the scenarios: 0</summary>
    function TravelTimeToGoalArea(const AAreaNum: Integer; const AOrigin: TGeoVec3; const AGoalAreaNum,
      ATravelFlags: Integer): Integer;
    /// <summary>Not asked by the scenarios: false</summary>
    function RouteToGoalArea(const AAreaNum: Integer; const AOrigin: TGeoVec3; const AGoalAreaNum,
      ATravelFlags: Integer; out ATravelTime: Integer; out AReach: TAasReachability): Boolean;
    /// <summary>The next answer of the queue of the paths</summary>
    function WalkPathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TGeoVec3;
      const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer): Boolean;
    /// <summary>Not asked by the scenarios: false</summary>
    function WalkPathValid(const AAreaNum: Integer; const AOrigin: TGeoVec3; const AGoalAreaNum: Integer;
      const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer; out AEndPos: TGeoVec3;
      out AEndAreaNum: Integer): Boolean;
    /// <summary>The next answer of the queue of the paths</summary>
    function FlyPathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TGeoVec3;
      const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer): Boolean;
    /// <summary>Not asked by the scenarios: false</summary>
    function FlyPathValid(const AAreaNum: Integer; const AOrigin: TGeoVec3; const AGoalAreaNum: Integer;
      const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer; out AEndPos: TGeoVec3;
      out AEndAreaNum: Integer): Boolean;
    /// <summary>Not asked by the scenarios: false</summary>
    function FindNearestGoal(out AGoal: TAasGoal; const AAreaNum: Integer; const AOrigin, ATarget: TGeoVec3;
      const ATravelFlags: Integer; var AObstacles: array of TAasObstacle;
      const ACallback: IAasAreaCallback): Boolean;
  end;

implementation

uses
  System.SysUtils;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TGeoVec3): string;
begin
  Result := ' ' + Bits(AVector.X) + ' ' + Bits(AVector.Y) + ' ' + Bits(AVector.Z);
end;

constructor TD3SightQueueNavigator.Create(const AOut: TStrings; const AAreas, APaths: TList<Integer>);
begin
  inherited Create;
  FOut := AOut;
  FAreas := AAreas;
  FPaths := APaths;
  FSettings := TAasSettings.Create;
end;

destructor TD3SightQueueNavigator.Destroy;
begin
  FreeAndNil(FSettings);
  inherited Destroy;
end;

function TD3SightQueueNavigator.Pop(const AQueue: TList<Integer>): Integer;
begin
  Result := 0;
  if AQueue.Count > 0 then
  begin
    Result := AQueue[0];
    AQueue.Delete(0);
  end;
end;

function TD3SightQueueNavigator.AnswerPath(const AWhat: string; const AAreaNum: Integer; const AOrigin: TGeoVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer): Boolean;
var
  LAnswer: Integer;
begin
  LAnswer := Pop(FPaths);
  FOut.Add(AWhat + ' ' + IntToStr(AAreaNum) + VectorBits(AOrigin) + ' ' + IntToStr(AGoalAreaNum) +
    VectorBits(AGoalOrigin) + ' ' + IntToStr(ATravelFlags) + ' -> ' + IntToStr(LAnswer));
  Result := LAnswer <> 0;
end;

function TD3SightQueueNavigator.GetSettings: TAasSettings;
begin
  Result := FSettings;
end;

function TD3SightQueueNavigator.PointAreaNum(const AOrigin: TGeoVec3): Integer;
begin
  Result := 0;
end;

function TD3SightQueueNavigator.PointReachableAreaNum(const AOrigin: TGeoVec3; const ASearchBounds: TGeoBounds;
  const AAreaFlags: Integer): Integer;
begin
  Result := Pop(FAreas);
  FOut.Add('AREA' + VectorBits(AOrigin) + VectorBits(ASearchBounds.Mins) + VectorBits(ASearchBounds.Maxs) + ' ' +
    IntToStr(AAreaFlags) + ' -> ' + IntToStr(Result));
end;

function TD3SightQueueNavigator.BoundsReachableAreaNum(const ABounds: TGeoBounds; const AAreaFlags: Integer): Integer;
begin
  Result := 0;
end;

procedure TD3SightQueueNavigator.PushPointIntoAreaNum(const AAreaNum: Integer; var AOrigin: TGeoVec3);
begin
end;

function TD3SightQueueNavigator.AreaCenter(const AAreaNum: Integer): TGeoVec3;
begin
  Result := Default(TGeoVec3);
end;

function TD3SightQueueNavigator.AreaFlags(const AAreaNum: Integer): Integer;
begin
  Result := 0;
end;

function TD3SightQueueNavigator.AreaTravelFlags(const AAreaNum: Integer): Integer;
begin
  Result := 0;
end;

function TD3SightQueueNavigator.Trace(var ATrace: TAasTrace; const AStart, AEnd: TGeoVec3): Boolean;
begin
  Result := False;
end;

function TD3SightQueueNavigator.GetPlane(const APlaneNum: Integer): TGeoPlane;
begin
  Result := Default(TGeoPlane);
end;

function TD3SightQueueNavigator.GetWallEdges(const AAreaNum: Integer; const ABounds: TGeoBounds;
  const ATravelFlags: Integer; var AEdges: TArray<Integer>; const AMaxEdges: Integer): Integer;
begin
  Result := 0;
end;

procedure TD3SightQueueNavigator.SortWallEdges(var AEdges: TArray<Integer>; const ANumEdges: Integer);
begin
end;

procedure TD3SightQueueNavigator.GetEdgeVertexNumbers(const AEdgeNum: Integer; out AVertex0, AVertex1: Integer);
begin
  AVertex0 := 0;
  AVertex1 := 0;
end;

procedure TD3SightQueueNavigator.GetEdge(const AEdgeNum: Integer; out AStart, AEnd: TGeoVec3);
begin
  AStart := Default(TGeoVec3);
  AEnd := Default(TGeoVec3);
end;

function TD3SightQueueNavigator.SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer;
  const ADisabled: Boolean): Boolean;
begin
  Result := False;
end;

function TD3SightQueueNavigator.AddObstacle(const ABounds: TGeoBounds): Integer;
begin
  Result := -1;
end;

procedure TD3SightQueueNavigator.RemoveObstacle(const AHandle: Integer);
begin
end;

procedure TD3SightQueueNavigator.RemoveAllObstacles;
begin
end;

function TD3SightQueueNavigator.TravelTimeToGoalArea(const AAreaNum: Integer; const AOrigin: TGeoVec3;
  const AGoalAreaNum, ATravelFlags: Integer): Integer;
begin
  Result := 0;
end;

function TD3SightQueueNavigator.RouteToGoalArea(const AAreaNum: Integer; const AOrigin: TGeoVec3;
  const AGoalAreaNum, ATravelFlags: Integer; out ATravelTime: Integer; out AReach: TAasReachability): Boolean;
begin
  ATravelTime := 0;
  AReach := nil;
  Result := False;
end;

function TD3SightQueueNavigator.WalkPathToGoal(out APath: TAasPath; const AAreaNum: Integer;
  const AOrigin: TGeoVec3; const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3;
  const ATravelFlags: Integer): Boolean;
begin
  APath := Default(TAasPath);
  Result := AnswerPath('WALKPATH', AAreaNum, AOrigin, AGoalAreaNum, AGoalOrigin, ATravelFlags);
end;

function TD3SightQueueNavigator.WalkPathValid(const AAreaNum: Integer; const AOrigin: TGeoVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer; out AEndPos: TGeoVec3;
  out AEndAreaNum: Integer): Boolean;
begin
  AEndPos := AOrigin;
  AEndAreaNum := AAreaNum;
  Result := False;
end;

function TD3SightQueueNavigator.FlyPathToGoal(out APath: TAasPath; const AAreaNum: Integer;
  const AOrigin: TGeoVec3; const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3;
  const ATravelFlags: Integer): Boolean;
begin
  APath := Default(TAasPath);
  Result := AnswerPath('FLYPATH', AAreaNum, AOrigin, AGoalAreaNum, AGoalOrigin, ATravelFlags);
end;

function TD3SightQueueNavigator.FlyPathValid(const AAreaNum: Integer; const AOrigin: TGeoVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TGeoVec3; const ATravelFlags: Integer; out AEndPos: TGeoVec3;
  out AEndAreaNum: Integer): Boolean;
begin
  AEndPos := AOrigin;
  AEndAreaNum := AAreaNum;
  Result := False;
end;

function TD3SightQueueNavigator.FindNearestGoal(out AGoal: TAasGoal; const AAreaNum: Integer; const AOrigin,
  ATarget: TGeoVec3; const ATravelFlags: Integer; var AObstacles: array of TAasObstacle;
  const ACallback: IAasAreaCallback): Boolean;
begin
  AGoal := Default(TAasGoal);
  Result := False;
end;

end.
