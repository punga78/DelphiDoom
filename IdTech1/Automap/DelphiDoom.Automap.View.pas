{******************************************************************************}
{                                                                              }
{  DelphiDoom: automap library - the view of the map and its navigation        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Automap.View;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Types, DelphiDoom.Automap.Types, DelphiDoom.Automap.Intf;

type
  /// <summary>
  ///   The state of the window of the automap (what the old am_map kept in its globals m_x, m_y,
  ///   scale_mtof, min_x, followplayer ...) with the rules that move it. It is both the view that
  ///   the drawing reads and the navigator that the keys and the tics drive.
  /// </summary>
  /// <remarks>
  ///   The wraparound of the fixed point products is wanted (as in the old code), so the unit
  ///   turns overflow and range checks off.
  /// </remarks>
  TAutomapView = class(TInterfacedObject, IAutomapView, IAutomapNavigator)
  strict private
    FWindow: TAutomapWindow;
    FFollowPlayer: Boolean;
    // the limits of the level, in map coordinates
    FLevelMinX: TFixed;
    FLevelMinY: TFixed;
    FLevelMaxX: TFixed;
    FLevelMaxY: TFixed;
    FMinScale: TFixed;
    FMaxScale: TFixed;
    // the place and scale kept for recovery
    FSavedMapX: TFixed;
    FSavedMapY: TFixed;
    FSavedMapWidth: TFixed;
    FSavedMapHeight: TFixed;
    // where the player was when the window followed it the last time
    FOldPlayerX: TFixed;
    FOldPlayerY: TFixed;
    FPanX: TFixed;
    FPanY: TFixed;
    FZoomMapToFrame: TFixed;
    FZoomFrameToMap: TFixed;
    procedure ActivateNewScale;
    procedure ChangeWindowLocation;
    procedure ChangeWindowScale;
    procedure FollowPlayerLocation(const APlayerX, APlayerY: TFixed);
    procedure SetScaleMapToFrame(const AValue: TFixed);
  public
    /// <summary>Starts with the window following the player, the initial scale and no zoom</summary>
    constructor Create;
    // IAutomapView
    /// <summary>Returns a copy of the window record</summary>
    function GetWindow: TAutomapWindow;
    /// <summary>
    /// Sets the position and size of the frame on the screen; the part of the map shown is not changed
    /// </summary>
    procedure SetFrame(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>Converts a frame distance to map units with the current scale</summary>
    function FrameToMap(const AValue: Integer): Integer;
    /// <summary>Converts a map distance to frame pixels with the current scale</summary>
    function MapToFrame(const AValue: Integer): Integer;
    /// <summary>Converts a map x to a frame x, relative to the window and the frame position</summary>
    function MapToFrameX(const AValue: Integer): Integer;
    /// <summary>
    /// Converts a map y to a frame y, relative to the window and the frame position, flipped vertically
    /// </summary>
    function MapToFrameY(const AValue: Integer): Integer;
    /// <summary>
    /// Clips the map line to the window through TAutomapLineClipper; returns False when it is all outside
    /// </summary>
    function ClipLine(const AMapLine: TAutomapLine; var AFrameLine: TAutomapFrameLine): Boolean;
    // IAutomapNavigator
    /// <summary>Returns whether the window follows the player</summary>
    function GetFollowPlayer: Boolean;
    /// <summary>Sets whether the window follows the player</summary>
    procedure SetFollowPlayer(const AValue: Boolean);
    /// <summary>Returns the pan step along x</summary>
    function GetPanX: TFixed;
    /// <summary>Sets the pan step along x, applied at each Tick</summary>
    procedure SetPanX(const AValue: TFixed);
    /// <summary>Returns the pan step along y</summary>
    function GetPanY: TFixed;
    /// <summary>Sets the pan step along y, applied at each Tick</summary>
    procedure SetPanY(const AValue: TFixed);
    /// <summary>Returns the per tic zoom factor of the map to frame scale</summary>
    function GetZoomMapToFrame: TFixed;
    /// <summary>Returns the per tic zoom factor of the frame to map scale</summary>
    function GetZoomFrameToMap: TFixed;
    /// <summary>Returns the smallest map to frame scale, set by FitToVertices</summary>
    function GetMinScale: TFixed;
    /// <summary>Returns the largest map to frame scale, set by FitToVertices</summary>
    function GetMaxScale: TFixed;
    /// <summary>
    /// Finds the bounding box of the vertices (AStride bytes apart) as the level limits and derives MinScale and MaxScale; needs the frame size already set
    /// </summary>
    procedure FitToVertices(const AVertices: PAutomapPoint; const ACount, AStride: Integer);
    /// <summary>Sets the starting scale to MinScale divided by 0.7, or MinScale when that exceeds MaxScale</summary>
    procedure InitializeScale;
    /// <summary>
    /// Resets pan and zoom, sizes the window to the frame, centers it on the player when there is one, clamps it to the level and saves the place
    /// </summary>
    procedure StartWindow(const AHasPlayer: Boolean; const APlayerX, APlayerY: TFixed);
    /// <summary>Sets the zoom factors applied at each Tick; (FIXED_ONE, FIXED_ONE) stops the zoom</summary>
    procedure SetZoom(const AMapToFrame, AFrameToMap: TFixed);
    /// <summary>Follows the player when asked, then applies the zoom and the pan that are active</summary>
    procedure Tick(const APlayerX, APlayerY: TFixed);
    /// <summary>
    /// Centers the window on the player, resizing it to the frame; the upper right corner is left as the tic set it
    /// </summary>
    procedure CenterOnPlayer(const APlayerX, APlayerY: TFixed);
    /// <summary>Forgets the last followed player position so that the next Tick recenters the window</summary>
    procedure ForgetPlayerLocation;
    /// <summary>Saves the origin and size of the window in the map</summary>
    procedure SaveScaleAndLocation;
    /// <summary>
    /// Restores the saved size, and the saved origin unless the window follows the player (then it centers on APlayerX, APlayerY); recomputes the scale
    /// </summary>
    procedure RestoreScaleAndLocation(const APlayerX, APlayerY: TFixed);
    /// <summary>Zooms out to MinScale so that the whole level fits</summary>
    procedure MinOutWindowScale;
    /// <summary>Zooms in to MaxScale</summary>
    procedure MaxOutWindowScale;
  end;

implementation

uses
  DelphiDoom.MathCore.FixedMath, DelphiDoom.Automap.Transform, DelphiDoom.Automap.LineClipper;

const
  // the value that means "the player was nowhere" (the old f_oldloc.x := MAXINT)
  NO_PLAYER_LOCATION = High(Integer);

{ TAutomapView }

constructor TAutomapView.Create;
begin
  inherited Create;
  FFollowPlayer := True;
  // the old code left the scale frame to map at 0 until the first level started
  SetScaleMapToFrame(AUTOMAP_INITIAL_SCALE);
  FZoomMapToFrame := FIXED_ONE;
  FZoomFrameToMap := FIXED_ONE;
end;

function TAutomapView.GetWindow: TAutomapWindow;
begin
  Result := FWindow;
end;

procedure TAutomapView.SetFrame(const AX, AY, AWidth, AHeight: Integer);
begin
  FWindow.FrameX := AX;
  FWindow.FrameY := AY;
  FWindow.FrameWidth := AWidth;
  FWindow.FrameHeight := AHeight;
end;

function TAutomapView.FrameToMap(const AValue: Integer): Integer;
begin
  Result := TAutomapTransform.FrameToMap(FWindow, AValue);
end;

function TAutomapView.MapToFrame(const AValue: Integer): Integer;
begin
  Result := TAutomapTransform.MapToFrame(FWindow, AValue);
end;

function TAutomapView.MapToFrameX(const AValue: Integer): Integer;
begin
  Result := TAutomapTransform.MapToFrameX(FWindow, AValue);
end;

function TAutomapView.MapToFrameY(const AValue: Integer): Integer;
begin
  Result := TAutomapTransform.MapToFrameY(FWindow, AValue);
end;

function TAutomapView.ClipLine(const AMapLine: TAutomapLine;
  var AFrameLine: TAutomapFrameLine): Boolean;
begin
  Result := TAutomapLineClipper.Clip(FWindow, AMapLine, AFrameLine);
end;

function TAutomapView.GetFollowPlayer: Boolean;
begin
  Result := FFollowPlayer;
end;

procedure TAutomapView.SetFollowPlayer(const AValue: Boolean);
begin
  FFollowPlayer := AValue;
end;

function TAutomapView.GetPanX: TFixed;
begin
  Result := FPanX;
end;

procedure TAutomapView.SetPanX(const AValue: TFixed);
begin
  FPanX := AValue;
end;

function TAutomapView.GetPanY: TFixed;
begin
  Result := FPanY;
end;

procedure TAutomapView.SetPanY(const AValue: TFixed);
begin
  FPanY := AValue;
end;

function TAutomapView.GetZoomMapToFrame: TFixed;
begin
  Result := FZoomMapToFrame;
end;

function TAutomapView.GetZoomFrameToMap: TFixed;
begin
  Result := FZoomFrameToMap;
end;

function TAutomapView.GetMinScale: TFixed;
begin
  Result := FMinScale;
end;

function TAutomapView.GetMaxScale: TFixed;
begin
  Result := FMaxScale;
end;

procedure TAutomapView.SetScaleMapToFrame(const AValue: TFixed);
begin
  FWindow.ScaleMapToFrame := AValue;
  FWindow.ScaleFrameToMap := TFixedMath.Divide(FIXED_ONE, AValue);
end;

procedure TAutomapView.ActivateNewScale;
begin
  FWindow.MapX := FWindow.MapX + FWindow.MapWidth div 2;
  FWindow.MapY := FWindow.MapY + FWindow.MapHeight div 2;
  FWindow.MapWidth := FrameToMap(FWindow.FrameWidth);
  FWindow.MapHeight := FrameToMap(FWindow.FrameHeight);
  FWindow.MapX := FWindow.MapX - FWindow.MapWidth div 2;
  FWindow.MapY := FWindow.MapY - FWindow.MapHeight div 2;
  FWindow.MapX2 := FWindow.MapX + FWindow.MapWidth;
  FWindow.MapY2 := FWindow.MapY + FWindow.MapHeight;
end;

procedure TAutomapView.ChangeWindowLocation;
begin
  if (FPanX <> 0) or (FPanY <> 0) then
  begin
    FFollowPlayer := False;
    FOldPlayerX := NO_PLAYER_LOCATION;
  end;

  FWindow.MapX := FWindow.MapX + FPanX;
  FWindow.MapY := FWindow.MapY + FPanY;

  if FWindow.MapX + FWindow.MapWidth div 2 > FLevelMaxX then
    FWindow.MapX := FLevelMaxX - FWindow.MapWidth div 2
  else if FWindow.MapX + FWindow.MapWidth div 2 < FLevelMinX then
    FWindow.MapX := FLevelMinX - FWindow.MapWidth div 2;

  if FWindow.MapY + FWindow.MapHeight div 2 > FLevelMaxY then
    FWindow.MapY := FLevelMaxY - FWindow.MapHeight div 2
  else if FWindow.MapY + FWindow.MapHeight div 2 < FLevelMinY then
    FWindow.MapY := FLevelMinY - FWindow.MapHeight div 2;

  FWindow.MapX2 := FWindow.MapX + FWindow.MapWidth;
  FWindow.MapY2 := FWindow.MapY + FWindow.MapHeight;
end;

procedure TAutomapView.ChangeWindowScale;
begin
  // Change the scaling multipliers
  SetScaleMapToFrame(TFixedMath.Mul(FWindow.ScaleMapToFrame, FZoomMapToFrame));

  if FWindow.ScaleMapToFrame < FMinScale then
    MinOutWindowScale
  else if FWindow.ScaleMapToFrame > FMaxScale then
    MaxOutWindowScale
  else
    ActivateNewScale;
end;

procedure TAutomapView.FollowPlayerLocation(const APlayerX, APlayerY: TFixed);
begin
  if (FOldPlayerX <> APlayerX) or (FOldPlayerY <> APlayerY) then
  begin
    FWindow.MapX := FrameToMap(MapToFrame(APlayerX div AUTOMAP_FRACTOMAPUNIT)) -
      FWindow.MapWidth div 2;
    FWindow.MapY := FrameToMap(MapToFrame(APlayerY div AUTOMAP_FRACTOMAPUNIT)) -
      FWindow.MapHeight div 2;
    FWindow.MapX2 := FWindow.MapX + FWindow.MapWidth;
    FWindow.MapY2 := FWindow.MapY + FWindow.MapHeight;
    FOldPlayerX := APlayerX;
    FOldPlayerY := APlayerY;
  end;
end;

procedure TAutomapView.FitToVertices(const AVertices: PAutomapPoint; const ACount, AStride: Integer);
var
  LIndex: Integer;
  LVertex: PAutomapPoint;
  LMinX: TFixed;
  LMinY: TFixed;
  LMaxX: TFixed;
  LMaxY: TFixed;
  LScaleX: TFixed;
  LScaleY: TFixed;
begin
  LMinX := High(Integer);
  LMinY := High(Integer);
  LMaxX := -High(Integer);
  LMaxY := -High(Integer);

  LVertex := AVertices;
  for LIndex := 0 to ACount - 1 do
  begin
    // the old code skipped the test of the maximum for a vertex that became the minimum, and
    // lost the first vertex when it was the biggest: both tests are made for every vertex
    if LVertex.X < LMinX then
      LMinX := LVertex.X;
    if LVertex.X > LMaxX then
      LMaxX := LVertex.X;
    if LVertex.Y < LMinY then
      LMinY := LVertex.Y;
    if LVertex.Y > LMaxY then
      LMaxY := LVertex.Y;
    LVertex := PAutomapPoint(PByte(LVertex) + AStride);
  end;

  FLevelMaxX := LMaxX div AUTOMAP_FRACTOMAPUNIT;
  FLevelMinX := LMinX div AUTOMAP_FRACTOMAPUNIT;
  FLevelMaxY := LMaxY div AUTOMAP_FRACTOMAPUNIT;
  FLevelMinY := LMinY div AUTOMAP_FRACTOMAPUNIT;

  LScaleX := TFixedMath.Divide(FWindow.FrameWidth * FIXED_ONE, FLevelMaxX - FLevelMinX);
  LScaleY := TFixedMath.Divide(FWindow.FrameHeight * FIXED_ONE, FLevelMaxY - FLevelMinY);

  if LScaleX < LScaleY then
    FMinScale := LScaleX
  else
    FMinScale := LScaleY;

  FMaxScale := TFixedMath.Divide(FWindow.FrameHeight * FIXED_ONE, 2 * AUTOMAP_PLAYERRADIUS);
end;

procedure TAutomapView.InitializeScale;
var
  LScale: TFixed;
begin
  LScale := TFixedMath.Divide(FMinScale, Trunc(0.7 * FIXED_ONE));
  if LScale > FMaxScale then
    LScale := FMinScale;
  SetScaleMapToFrame(LScale);
end;

procedure TAutomapView.StartWindow(const AHasPlayer: Boolean; const APlayerX, APlayerY: TFixed);
begin
  FOldPlayerX := NO_PLAYER_LOCATION;
  FPanX := 0;
  FPanY := 0;
  FZoomFrameToMap := FIXED_ONE;
  FZoomMapToFrame := FIXED_ONE;

  FWindow.MapWidth := FrameToMap(FWindow.FrameWidth);
  FWindow.MapHeight := FrameToMap(FWindow.FrameHeight);

  if AHasPlayer then
  begin
    FWindow.MapX := (APlayerX div AUTOMAP_FRACTOMAPUNIT) - FWindow.MapWidth div 2;
    FWindow.MapY := (APlayerY div AUTOMAP_FRACTOMAPUNIT) - FWindow.MapHeight div 2;
  end;

  ChangeWindowLocation;

  SaveScaleAndLocation;
end;

procedure TAutomapView.SetZoom(const AMapToFrame, AFrameToMap: TFixed);
begin
  FZoomMapToFrame := AMapToFrame;
  FZoomFrameToMap := AFrameToMap;
end;

procedure TAutomapView.Tick(const APlayerX, APlayerY: TFixed);
begin
  if FFollowPlayer then
    FollowPlayerLocation(APlayerX, APlayerY);

  // Change the zoom if necessary
  if FZoomFrameToMap <> FIXED_ONE then
    ChangeWindowScale;

  // Change x,y location
  if (FPanX <> 0) or (FPanY <> 0) then
    ChangeWindowLocation;
end;

procedure TAutomapView.CenterOnPlayer(const APlayerX, APlayerY: TFixed);
begin
  // the old AM_Drawer did not update the upper right corner here: it keeps the one of the tic
  FWindow.MapWidth := FrameToMap(FWindow.FrameWidth);
  FWindow.MapHeight := FrameToMap(FWindow.FrameHeight);
  FWindow.MapX := APlayerX div AUTOMAP_FRACTOMAPUNIT - FWindow.MapWidth div 2;
  FWindow.MapY := APlayerY div AUTOMAP_FRACTOMAPUNIT - FWindow.MapHeight div 2;
end;

procedure TAutomapView.ForgetPlayerLocation;
begin
  FOldPlayerX := NO_PLAYER_LOCATION;
end;

procedure TAutomapView.SaveScaleAndLocation;
begin
  FSavedMapX := FWindow.MapX;
  FSavedMapY := FWindow.MapY;
  FSavedMapWidth := FWindow.MapWidth;
  FSavedMapHeight := FWindow.MapHeight;
end;

procedure TAutomapView.RestoreScaleAndLocation(const APlayerX, APlayerY: TFixed);
begin
  FWindow.MapWidth := FSavedMapWidth;
  FWindow.MapHeight := FSavedMapHeight;
  if not FFollowPlayer then
  begin
    FWindow.MapX := FSavedMapX;
    FWindow.MapY := FSavedMapY;
  end
  else
  begin
    FWindow.MapX := (APlayerX div AUTOMAP_FRACTOMAPUNIT) - FWindow.MapWidth div 2;
    FWindow.MapY := (APlayerY div AUTOMAP_FRACTOMAPUNIT) - FWindow.MapHeight div 2;
  end;

  FWindow.MapX2 := FWindow.MapX + FWindow.MapWidth;
  FWindow.MapY2 := FWindow.MapY + FWindow.MapHeight;

  // Change the scaling multipliers
  SetScaleMapToFrame(TFixedMath.Divide(FWindow.FrameWidth * FIXED_ONE, FWindow.MapWidth));
end;

procedure TAutomapView.MinOutWindowScale;
begin
  SetScaleMapToFrame(FMinScale);
  ActivateNewScale;
end;

procedure TAutomapView.MaxOutWindowScale;
begin
  SetScaleMapToFrame(FMaxScale);
  ActivateNewScale;
end;

end.
