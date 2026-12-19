{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - a battle without a screen Derived    }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.View.Null;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomSave.BattleUnitKills,
  DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.View.Intf;

type
  /// <summary>
  ///   IXcomBattleView that shows nothing: the messages are kept (for the tests and the logs), the explosions
  ///   are over at once and no unit is ever on the screen. The battle on a server, the tests and the parity runs
  ///   use it
  /// </summary>
  TXcomBattleNullView = class(TInterfacedObject, IXcomBattleView)
  strict private
    FWarnings: TList<string>;
    FFinished: Boolean;
    FAborted: Boolean;
    FInExitArea: Integer;
    FNextTurns: Integer;
    FKilledSoldiers: Integer;
    FExplosionSprites: Integer;
  public
    /// <summary>Creates the view that does nothing and records the warnings.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Records the warning message.</summary>
    procedure Warning(const AMessage: string);
    /// <summary>Ignores the debug message.</summary>
    procedure Debug(const AMessage: string);
    /// <summary>Does nothing.</summary>
    procedure UpdateSoldierInfo;
    /// <summary>Does nothing.</summary>
    procedure CenterOnPosition(const APosition: TXcomPosition; AGraphic: Boolean = True);
    /// <summary>Does nothing.</summary>
    procedure SetViewLevel(ALevel: Integer);
    /// <summary>Always returns False.</summary>
    function IsOnScreen(const APosition: TXcomPosition; AUnitWalking: Boolean; AUnitSize: Integer;
      ABoundary: Boolean): Boolean;
    /// <summary>Does nothing.</summary>
    procedure CacheUnits;
    /// <summary>Does nothing.</summary>
    procedure CacheUnit(const AUnit: TXcomBattleUnit);
    /// <summary>Does nothing.</summary>
    procedure SetStateInterval(AMilliseconds: Integer);
    /// <summary>Does nothing.</summary>
    procedure ShowPsiButton(AShow: Boolean);
    /// <summary>Does nothing.</summary>
    procedure ShowLaunchButton(AShow: Boolean);
    /// <summary>Does nothing.</summary>
    procedure SetUnitDying(ADying: Boolean);
    /// <summary>Does nothing.</summary>
    procedure SetCursorType(ACursorType: Integer; ASize: Integer = 1);
    /// <summary>Does nothing.</summary>
    procedure PlaySound(ASound: Integer; const APosition: TXcomPosition);
    /// <summary>Does nothing.</summary>
    procedure AddExplosion(const ACenter: TXcomPosition; AStartFrame, AFrameDelay: Integer; ABig, AHit: Boolean);
    /// <summary>Does nothing.</summary>
    procedure AddVaporCloud(const AVoxel: TXcomPosition; ADensity, AColor: Integer);
    /// <summary>Does nothing.</summary>
    procedure ResetObstacles;
    /// <summary>Does nothing.</summary>
    procedure EnableObstacles;
    /// <summary>Does nothing.</summary>
    procedure DisableObstacles;
    /// <summary>Does nothing.</summary>
    procedure SetProjectile(const AProjectile: TObject);
    /// <summary>Does nothing.</summary>
    procedure SetBlastFlash(AFlash: Boolean);
    /// <summary>Always returns False.</summary>
    function BlastFlash: Boolean;
    /// <summary>Always returns False.</summary>
    function AnimateExplosions: Boolean;
    /// <summary>Counts the killed soldier.</summary>
    procedure SoldierKilled(const AUnit: TXcomBattleUnit; ACause: TXcomBattleUnitKills);
    /// <summary>Does nothing.</summary>
    procedure ShowUnitMessage(const AUnit: TXcomBattleUnit; const AMessage: string; ANeedsConfirmation: Boolean);
    /// <summary>Records whether the battle was aborted and the units in the exit area.</summary>
    procedure FinishBattle(AAbort: Boolean; AInExitArea: Integer);
    /// <summary>Does nothing.</summary>
    procedure NextTurn;
    /// <summary>Does nothing.</summary>
    procedure ShowCursor(AVisible: Boolean);
    /// <summary>Returns a fixed offset.</summary>
    function CameraOffset: TXcomPosition;
    /// <summary>Does nothing.</summary>
    procedure SetCameraOffset(const AOffset: TXcomPosition);
    /// <summary>Does nothing.</summary>
    procedure AddWaypoint(const APosition: TXcomPosition);
    /// <summary>Does nothing.</summary>
    procedure RemoveLastWaypoint;
    /// <summary>Does nothing.</summary>
    procedure ClearWaypoints;
    /// <summary>Does nothing.</summary>
    procedure ShowUnitInfo(const AUnit: TXcomBattleUnit);
    /// <summary>The warnings shown so far, in order</summary>
    property Warnings: TList<string> read FWarnings;
    /// <summary>finishBattle was called</summary>
    property Finished: Boolean read FFinished;
    /// <summary>True when FinishBattle was called with abort.</summary>
    property Aborted: Boolean read FAborted;
    /// <summary>Units in the exit area passed to FinishBattle.</summary>
    property InExitArea: Integer read FInExitArea;
    /// <summary>How many times the next turn screen would have been shown</summary>
    property NextTurns: Integer read FNextTurns;
    /// <summary>Number of soldiers reported as killed.</summary>
    property KilledSoldiers: Integer read FKilledSoldiers;
    /// <summary>How many explosion sprites the battle asked for</summary>
    property ExplosionSprites: Integer read FExplosionSprites;
  end;

implementation

constructor TXcomBattleNullView.Create;
begin
  inherited Create;
  FWarnings := TList<string>.Create;
end;

destructor TXcomBattleNullView.Destroy;
begin
  FWarnings.Free;
  inherited Destroy;
end;

procedure TXcomBattleNullView.Warning(const AMessage: string);
begin
  FWarnings.Add(AMessage);
end;

procedure TXcomBattleNullView.Debug(const AMessage: string);
begin
end;

procedure TXcomBattleNullView.UpdateSoldierInfo;
begin
end;

procedure TXcomBattleNullView.CenterOnPosition(const APosition: TXcomPosition; AGraphic: Boolean);
begin
end;

procedure TXcomBattleNullView.SetViewLevel(ALevel: Integer);
begin
end;

function TXcomBattleNullView.IsOnScreen(const APosition: TXcomPosition; AUnitWalking: Boolean; AUnitSize: Integer;
  ABoundary: Boolean): Boolean;
begin
  Result := False;
end;

procedure TXcomBattleNullView.CacheUnits;
begin
end;

procedure TXcomBattleNullView.CacheUnit(const AUnit: TXcomBattleUnit);
begin
end;

procedure TXcomBattleNullView.SetStateInterval(AMilliseconds: Integer);
begin
end;

procedure TXcomBattleNullView.ShowPsiButton(AShow: Boolean);
begin
end;

procedure TXcomBattleNullView.ShowLaunchButton(AShow: Boolean);
begin
end;

procedure TXcomBattleNullView.SetUnitDying(ADying: Boolean);
begin
end;

procedure TXcomBattleNullView.SetCursorType(ACursorType, ASize: Integer);
begin
end;

procedure TXcomBattleNullView.PlaySound(ASound: Integer; const APosition: TXcomPosition);
begin
end;

procedure TXcomBattleNullView.AddExplosion(const ACenter: TXcomPosition; AStartFrame, AFrameDelay: Integer;
  ABig, AHit: Boolean);
begin
  Inc(FExplosionSprites);
end;

procedure TXcomBattleNullView.AddVaporCloud(const AVoxel: TXcomPosition; ADensity, AColor: Integer);
begin
  // no map: no particles
end;

procedure TXcomBattleNullView.ResetObstacles;
begin
  // the obstacle marks only matter to the drawing
end;

procedure TXcomBattleNullView.EnableObstacles;
begin
end;

procedure TXcomBattleNullView.DisableObstacles;
begin
end;

procedure TXcomBattleNullView.SetProjectile(const AProjectile: TObject);
begin
end;

procedure TXcomBattleNullView.SetBlastFlash(AFlash: Boolean);
begin
end;

function TXcomBattleNullView.BlastFlash: Boolean;
begin
  Result := False;
end;

function TXcomBattleNullView.AnimateExplosions: Boolean;
begin
  Result := True;
end;

procedure TXcomBattleNullView.SoldierKilled(const AUnit: TXcomBattleUnit; ACause: TXcomBattleUnitKills);
begin
  Inc(FKilledSoldiers);
  // nobody keeps the cause of the death
  ACause.Free;
end;

procedure TXcomBattleNullView.ShowUnitMessage(const AUnit: TXcomBattleUnit; const AMessage: string;
  ANeedsConfirmation: Boolean);
begin
end;

procedure TXcomBattleNullView.FinishBattle(AAbort: Boolean; AInExitArea: Integer);
begin
  FFinished := True;
  FAborted := AAbort;
  FInExitArea := AInExitArea;
end;

procedure TXcomBattleNullView.NextTurn;
begin
  Inc(FNextTurns);
end;

procedure TXcomBattleNullView.ShowCursor(AVisible: Boolean);
begin
end;

function TXcomBattleNullView.CameraOffset: TXcomPosition;
begin
  // no screen: an action never comes back to a camera position
  Result := TXcomPosition.Make(0, 0, -1);
end;

procedure TXcomBattleNullView.SetCameraOffset(const AOffset: TXcomPosition);
begin
end;

procedure TXcomBattleNullView.AddWaypoint(const APosition: TXcomPosition);
begin
end;

procedure TXcomBattleNullView.RemoveLastWaypoint;
begin
end;

procedure TXcomBattleNullView.ClearWaypoints;
begin
end;

procedure TXcomBattleNullView.ShowUnitInfo(const AUnit: TXcomBattleUnit);
begin
end;

end.
