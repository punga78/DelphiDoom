{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the view of the game in      }
{  progress on the map (what BattlescapeGame asks of Map and Camera) Derived   }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattlescape.MapView;

{$I DelphiDoom.XcomBattlescape.inc}

interface

uses
  DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomSave.BattleUnitKills, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.View.Intf,
  DelphiDoom.XcomBattlescape.Map;

type
  /// <summary>
  ///   IXcomBattleView for a game that draws: the calls about the camera, the cursor and the drawings of the
  ///   units go to the map; the rest (messages, sounds, the screens of the turns, the explosions and the
  ///   projectiles that the map does not draw yet) to another view, given by the owner
  /// </summary>
  TXcomBattleMapView = class(TInterfacedObject, IXcomBattleView)
  strict private
    FMap: TXcomBattleMap;
    FOther: IXcomBattleView;
  public
    /// <param name="AMap">The map (not owned)</param>
    /// <param name="AOther">The view that gets what the map does not draw</param>
    /// <summary>Creates the view that drives the map and forwards the remaining calls to the other view.</summary>
    constructor Create(const AMap: TXcomBattleMap; const AOther: IXcomBattleView);
    /// <summary>Forwards the warning message to the other view.</summary>
    procedure Warning(const AMessage: string);
    /// <summary>Forwards the debug message to the other view.</summary>
    procedure Debug(const AMessage: string);
    /// <summary>Forwards the soldier info refresh to the other view.</summary>
    procedure UpdateSoldierInfo;
    /// <summary>Centers the map camera on the position and forwards the call to the other view.</summary>
    procedure CenterOnPosition(const APosition: TXcomPosition; AGraphic: Boolean = True);
    /// <summary>Sets the map camera level and forwards the call to the other view.</summary>
    procedure SetViewLevel(ALevel: Integer);
    /// <summary>Asks the map camera whether the position is on screen.</summary>
    function IsOnScreen(const APosition: TXcomPosition; AUnitWalking: Boolean; AUnitSize: Integer;
      ABoundary: Boolean): Boolean;
    /// <summary>Rebuilds the cached unit sprites of the map.</summary>
    procedure CacheUnits;
    /// <summary>Rebuilds the cached sprite of one unit on the map.</summary>
    procedure CacheUnit(const AUnit: TXcomBattleUnit);
    /// <summary>Forwards the state interval to the other view.</summary>
    procedure SetStateInterval(AMilliseconds: Integer);
    /// <summary>Forwards the psi button visibility to the other view.</summary>
    procedure ShowPsiButton(AShow: Boolean);
    /// <summary>Forwards the launch button visibility to the other view.</summary>
    procedure ShowLaunchButton(AShow: Boolean);
    /// <summary>Sets the dying flag on the map and forwards it to the other view.</summary>
    procedure SetUnitDying(ADying: Boolean);
    /// <summary>Sets the cursor type and size on the map.</summary>
    procedure SetCursorType(ACursorType: Integer; ASize: Integer = 1);
    /// <summary>Forwards the sound to the other view.</summary>
    procedure PlaySound(ASound: Integer; const APosition: TXcomPosition);
    /// <summary>Forwards the explosion to the other view.</summary>
    procedure AddExplosion(const ACenter: TXcomPosition; AStartFrame, AFrameDelay: Integer; ABig, AHit: Boolean);
    /// <summary>Adds a vapor cloud to the map.</summary>
    procedure AddVaporCloud(const AVoxel: TXcomPosition; ADensity, AColor: Integer);
    /// <summary>Resets the obstacles of the map.</summary>
    procedure ResetObstacles;
    /// <summary>Enables the obstacles of the map.</summary>
    procedure EnableObstacles;
    /// <summary>Disables the obstacles of the map.</summary>
    procedure DisableObstacles;
    /// <summary>Forwards the projectile to the other view.</summary>
    procedure SetProjectile(const AProjectile: TObject);
    /// <summary>Forwards the blast flash flag to the other view.</summary>
    procedure SetBlastFlash(AFlash: Boolean);
    /// <summary>Returns the blast flash flag of the other view.</summary>
    function BlastFlash: Boolean;
    /// <summary>Returns the explosion animation result of the other view.</summary>
    function AnimateExplosions: Boolean;
    /// <summary>Forwards the soldier-killed notification to the other view.</summary>
    procedure SoldierKilled(const AUnit: TXcomBattleUnit; ACause: TXcomBattleUnitKills);
    /// <summary>Forwards the unit message to the other view.</summary>
    procedure ShowUnitMessage(const AUnit: TXcomBattleUnit; const AMessage: string; ANeedsConfirmation: Boolean);
    /// <summary>Forwards the end of the battle to the other view.</summary>
    procedure FinishBattle(AAbort: Boolean; AInExitArea: Integer);
    /// <summary>Forwards the next-turn request to the other view.</summary>
    procedure NextTurn;
    /// <summary>Forwards the cursor visibility to the other view.</summary>
    procedure ShowCursor(AVisible: Boolean);
    /// <summary>Returns the map offset of the camera.</summary>
    function CameraOffset: TXcomPosition;
    /// <summary>Sets the map offset of the camera and invalidates the map.</summary>
    procedure SetCameraOffset(const AOffset: TXcomPosition);
    /// <summary>Appends a waypoint to the map.</summary>
    procedure AddWaypoint(const APosition: TXcomPosition);
    /// <summary>Removes the last waypoint of the map, if any.</summary>
    procedure RemoveLastWaypoint;
    /// <summary>Removes all waypoints of the map.</summary>
    procedure ClearWaypoints;
    /// <summary>Forwards the unit info request to the other view.</summary>
    procedure ShowUnitInfo(const AUnit: TXcomBattleUnit);
  end;

implementation

constructor TXcomBattleMapView.Create(const AMap: TXcomBattleMap; const AOther: IXcomBattleView);
begin
  inherited Create;
  FMap := AMap;
  FOther := AOther;
end;

procedure TXcomBattleMapView.Warning(const AMessage: string);
begin
  FOther.Warning(AMessage);
end;

procedure TXcomBattleMapView.Debug(const AMessage: string);
begin
  FOther.Debug(AMessage);
end;

procedure TXcomBattleMapView.UpdateSoldierInfo;
begin
  FOther.UpdateSoldierInfo;
end;

procedure TXcomBattleMapView.CenterOnPosition(const APosition: TXcomPosition; AGraphic: Boolean);
begin
  FMap.Camera.CenterOnPosition(APosition);
  FOther.CenterOnPosition(APosition, AGraphic);
end;

procedure TXcomBattleMapView.SetViewLevel(ALevel: Integer);
begin
  FMap.Camera.SetViewLevel(ALevel);
  FOther.SetViewLevel(ALevel);
end;

function TXcomBattleMapView.IsOnScreen(const APosition: TXcomPosition; AUnitWalking: Boolean; AUnitSize: Integer;
  ABoundary: Boolean): Boolean;
begin
  Result := FMap.Camera.IsOnScreen(APosition, AUnitWalking, AUnitSize, ABoundary);
end;

procedure TXcomBattleMapView.CacheUnits;
begin
  FMap.CacheUnits;
end;

procedure TXcomBattleMapView.CacheUnit(const AUnit: TXcomBattleUnit);
begin
  FMap.CacheUnit(AUnit);
end;

procedure TXcomBattleMapView.SetStateInterval(AMilliseconds: Integer);
begin
  FOther.SetStateInterval(AMilliseconds);
end;

procedure TXcomBattleMapView.ShowPsiButton(AShow: Boolean);
begin
  FOther.ShowPsiButton(AShow);
end;

procedure TXcomBattleMapView.ShowLaunchButton(AShow: Boolean);
begin
  FOther.ShowLaunchButton(AShow);
end;

procedure TXcomBattleMapView.SetUnitDying(ADying: Boolean);
begin
  FMap.UnitDying := ADying;
  FOther.SetUnitDying(ADying);
end;

procedure TXcomBattleMapView.SetCursorType(ACursorType, ASize: Integer);
begin
  FMap.SetCursorType(ACursorType, ASize);
end;

procedure TXcomBattleMapView.PlaySound(ASound: Integer; const APosition: TXcomPosition);
begin
  FOther.PlaySound(ASound, APosition);
end;

procedure TXcomBattleMapView.AddExplosion(const ACenter: TXcomPosition; AStartFrame, AFrameDelay: Integer; ABig,
  AHit: Boolean);
begin
  FOther.AddExplosion(ACenter, AStartFrame, AFrameDelay, ABig, AHit);
end;

procedure TXcomBattleMapView.AddVaporCloud(const AVoxel: TXcomPosition; ADensity, AColor: Integer);
begin
  FMap.AddVaporCloud(AVoxel, ADensity, AColor);
end;

procedure TXcomBattleMapView.ResetObstacles;
begin
  FMap.ResetObstacles;
end;

procedure TXcomBattleMapView.EnableObstacles;
begin
  FMap.EnableObstacles;
end;

procedure TXcomBattleMapView.DisableObstacles;
begin
  FMap.DisableObstacles;
end;

procedure TXcomBattleMapView.SetProjectile(const AProjectile: TObject);
begin
  FOther.SetProjectile(AProjectile);
end;

procedure TXcomBattleMapView.SetBlastFlash(AFlash: Boolean);
begin
  FOther.SetBlastFlash(AFlash);
end;

function TXcomBattleMapView.BlastFlash: Boolean;
begin
  Result := FOther.BlastFlash;
end;

function TXcomBattleMapView.AnimateExplosions: Boolean;
begin
  Result := FOther.AnimateExplosions;
end;

procedure TXcomBattleMapView.SoldierKilled(const AUnit: TXcomBattleUnit; ACause: TXcomBattleUnitKills);
begin
  FOther.SoldierKilled(AUnit, ACause);
end;

procedure TXcomBattleMapView.ShowUnitMessage(const AUnit: TXcomBattleUnit; const AMessage: string;
  ANeedsConfirmation: Boolean);
begin
  FOther.ShowUnitMessage(AUnit, AMessage, ANeedsConfirmation);
end;

procedure TXcomBattleMapView.FinishBattle(AAbort: Boolean; AInExitArea: Integer);
begin
  FOther.FinishBattle(AAbort, AInExitArea);
end;

procedure TXcomBattleMapView.NextTurn;
begin
  FOther.NextTurn;
end;

procedure TXcomBattleMapView.ShowCursor(AVisible: Boolean);
begin
  FOther.ShowCursor(AVisible);
end;

function TXcomBattleMapView.CameraOffset: TXcomPosition;
begin
  Result := FMap.Camera.MapOffset;
end;

procedure TXcomBattleMapView.SetCameraOffset(const AOffset: TXcomPosition);
begin
  FMap.Camera.MapOffset := AOffset;
  FMap.Invalidate;
end;

procedure TXcomBattleMapView.AddWaypoint(const APosition: TXcomPosition);
begin
  FMap.Waypoints.Add(APosition);
end;

procedure TXcomBattleMapView.RemoveLastWaypoint;
begin
  if FMap.Waypoints.Count > 0 then
    FMap.Waypoints.Delete(FMap.Waypoints.Count - 1);
end;

procedure TXcomBattleMapView.ClearWaypoints;
begin
  FMap.Waypoints.Clear;
end;

procedure TXcomBattleMapView.ShowUnitInfo(const AUnit: TXcomBattleUnit);
begin
  FOther.ShowUnitInfo(AUnit);
end;

end.
