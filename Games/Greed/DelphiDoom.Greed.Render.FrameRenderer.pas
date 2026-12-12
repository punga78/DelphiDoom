{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the renderer of a picture of the game            }
{  Port of xGreed (Jim Valavanis): RF_RenderView of                             }
{  r_public.pas and the flow through the tiles of r_render.pas (Raven 3D)       }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Render.FrameRenderer;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.SaveTypes, DelphiDoom.Greed.Actor.Types,
  DelphiDoom.Greed.LinkedPool, DelphiDoom.Greed.World.Intf, DelphiDoom.Greed.Frame.Intf, DelphiDoom.Greed.Random,
  DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.Render.State, DelphiDoom.Greed.Render.Assets.Intf,
  DelphiDoom.Greed.Render.WallRenderer, DelphiDoom.Greed.Render.PlaneRenderer,
  DelphiDoom.Greed.Render.ContentRenderer, DelphiDoom.Greed.Render.SpanDrawer,
  DelphiDoom.Greed.Render.SpriteInterpolator;

type
  /// <summary>
  ///   The first person view of the game (RF_RenderView): from the tile of the player it flows through the tiles that
  ///   can be seen, putting walls, steps, floors, ceilings, doors and sprites in a list of spans, and then draws the
  ///   list from the farthest to the nearest into the picture of the frame. It draws 8 bit pixels, the indexes of the
  ///   palette of the game. Each frame reads the level from the world and the sprites from the pool; the object keeps
  ///   what the original keeps in its globals (the cache of transformed corners, the effects of the walls)
  /// </summary>
  TGreedFrameRenderer = class(TInterfacedObject, IGreedFrameRenderer)
  strict private
    FState: TGreedRenderState;
    FWalls: TGreedWallRenderer;
    FPlanes: TGreedPlaneRenderer;
    FContent: TGreedContentRenderer;
    FDrawer: TGreedSpanDrawer;
    FInterpolator: TGreedSpriteInterpolator;
    FClock: IGreedRenderClock;
    FRandom: IGreedRandom;
    FActionHook: IGreedRenderActionHook;
    procedure CheckActionFlag;
    procedure CopyLevel(const AWorld: IGreedWorld);
    function TransformVertex(ATileX, ATileY: Integer): PGreedRenderVertex;
    function ClipEdge: Boolean;
    procedure RenderTileWalls(AEntry: PGreedRenderEntry);
    procedure SetupFrame;
    procedure FlowView;
    procedure RenderScene(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; AX, AY, AZ: TGreedFixed;
      AAngle, AScrollMin: Integer; AUpdateTime: Boolean; var AFrame: TGreedFrame);
  public
    /// <summary>Makes the parts of the renderer; none of the arguments is owned</summary>
    constructor Create(const AAssets: IGreedRenderAssets; ASprites: TGreedLinkedPool<TGreedSprite>;
      const AClock: IGreedRenderClock; const ARandom: IGreedRandom);
    destructor Destroy; override;
    /// <summary>
    ///   Draws the view of the player (its position, height and angle) into the frame, which is any size up to
    ///   640 x 400. The walls mark the maps of the player (north map and west map of the record). The vertical look
    ///   of the player (ScrollMin) moves the view up and down
    /// </summary>
    procedure Render(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; var AFrame: TGreedFrame);
    /// <summary>
    ///   RF_RenderView(x, y, z, angle): the view from a place that is not the one of the record of the player (the
    ///   game adds the bobbing of the head to z). The maps of the walls seen and the scroll are the ones of APlayer
    /// </summary>
    procedure RenderView(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; AX, AY, AZ: TGreedFixed;
      AAngle: Integer; var AFrame: TGreedFrame);
    /// <summary>
    ///   RF_RenderView as RearView of raven.pas calls it: the same as RenderView, but the view is not moved up or
    ///   down (scrollmin 0), whatever the look of the player is. The record of the player is not changed for it
    /// </summary>
    procedure RenderCamera(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; AX, AY, AZ: TGreedFixed;
      AAngle: Integer; var AFrame: TGreedFrame);
    /// <summary>
    ///   Called where the original calls RF_CheckActionFlag; nil (the default) calls nothing. What it does can change
    ///   the level: the planes are read again before the view flows through the tiles
    /// </summary>
    property ActionHook: IGreedRenderActionHook read FActionHook write FActionHook;
    /// <summary>What the game changes between pictures: the lights added by the sprites, the animation tables</summary>
    property State: TGreedRenderState read FState;
    /// <summary>The floors and the ceilings, for their options</summary>
    property Planes: TGreedPlaneRenderer read FPlanes;
    /// <summary>The positions of the sprites between two tics</summary>
    property Interpolator: TGreedSpriteInterpolator read FInterpolator;
  end;

implementation

uses
  DelphiDoom.Greed.FixedMath, DelphiDoom.MathCore.FixedMath, DelphiDoom.Greed.TrigTables,
  DelphiDoom.Greed.Render.Tables;

type
  FM = TGreedFixedMath;

const
  ADJACENT_X: array[0..3] of Integer = (0, 1, 0, -1);
  ADJACENT_Y: array[0..3] of Integer = (-1, 0, 1, 0);

{ TGreedFrameRenderer }

constructor TGreedFrameRenderer.Create(const AAssets: IGreedRenderAssets; ASprites: TGreedLinkedPool<TGreedSprite>;
  const AClock: IGreedRenderClock; const ARandom: IGreedRandom);
begin
  inherited Create;
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  FClock := AClock;
  FRandom := ARandom;
  FState := TGreedRenderState.Create(AAssets);
  FWalls := TGreedWallRenderer.Create(FState);
  FPlanes := TGreedPlaneRenderer.Create(FState);
  FContent := TGreedContentRenderer.Create(FState, ASprites, AClock);
  FDrawer := TGreedSpanDrawer.Create(FState);
  FInterpolator := TGreedSpriteInterpolator.Create(ASprites, AClock);
end;

destructor TGreedFrameRenderer.Destroy;
begin
  FreeAndNil(FInterpolator);
  FreeAndNil(FDrawer);
  FreeAndNil(FContent);
  FreeAndNil(FPlanes);
  FreeAndNil(FWalls);
  FreeAndNil(FState);
  inherited Destroy;
end;

procedure TGreedFrameRenderer.CopyLevel(const AWorld: IGreedWorld);
var
  LState: TGreedRenderState;
begin
  LState := FState;
  AWorld.CopyPlane(gpNorthWall, @LState.NorthWall[0]);
  AWorld.CopyPlane(gpNorthFlags, @LState.NorthFlags[0]);
  AWorld.CopyPlane(gpWestWall, @LState.WestWall[0]);
  AWorld.CopyPlane(gpWestFlags, @LState.WestFlags[0]);
  AWorld.CopyPlane(gpFloorPic, @LState.FloorPic[0]);
  AWorld.CopyPlane(gpCeilingPic, @LState.CeilingPic[0]);
  AWorld.CopyPlane(gpCeilingFlags, @LState.CeilingFlags[0]);
  AWorld.CopyPlane(gpFloorHeight, @LState.FloorHeight[0]);
  AWorld.CopyPlane(gpCeilingHeight, @LState.CeilingHeight[0]);
  AWorld.CopyPlane(gpFloorDef, @LState.FloorDef[0]);
  AWorld.CopyPlane(gpFloorDefFlags, @LState.FloorDefFlags[0]);
  AWorld.CopyPlane(gpCeilingDef, @LState.CeilingDef[0]);
  AWorld.CopyPlane(gpCeilingDefFlags, @LState.CeilingDefFlags[0]);
  AWorld.CopyPlane(gpMapLights, @LState.MapLights[0]);
  AWorld.CopyPlane(gpMapEffects, @LState.MapEffects[0]);
  AWorld.CopyMapFlags(@LState.MapFlags[0]);
end;

// Returns the vertex for a given coordinate: tx, tz are the transformed coordinates, and px, the heights are valid if
// tz >= MINZ. A corner is used by up to four tiles and is calculated once for the same heights
function TGreedFrameRenderer.TransformVertex(ATileX, ATileY: Integer): PGreedRenderVertex;
var
  LState: TGreedRenderState;
  LTTRX, LTTRY: Integer;
  LScale: Double;
  LMapSpot2, LFloor, LCeiling: Integer;
begin
  LState := FState;
  LMapSpot2 := ATileY * GREED_MAP_SIZE + ATileX;
  if LState.MapSpot <> LMapSpot2 then
  begin
    if LState.MapFlags[LState.MapSpot] and GREED_FL_FLOOR <> 0 then
      LFloor := (LState.FloorHeight[LMapSpot2] * GREED_FRACUNIT) - LState.ViewZ
    else
      LFloor := (LState.FloorHeight[LState.MapSpot] * GREED_FRACUNIT) - LState.ViewZ;
    if LState.MapFlags[LState.MapSpot] and GREED_FL_CEILING <> 0 then
      LCeiling := (LState.CeilingHeight[LMapSpot2] * GREED_FRACUNIT) - LState.ViewZ
    else
      LCeiling := (LState.CeilingHeight[LState.MapSpot] * GREED_FRACUNIT) - LState.ViewZ;
  end
  else
  begin
    LFloor := (LState.FloorHeight[LMapSpot2] * GREED_FRACUNIT) - LState.ViewZ;
    LCeiling := (LState.CeilingHeight[LMapSpot2] * GREED_FRACUNIT) - LState.ViewZ;
  end;
  if (LState.FrameValid[LMapSpot2] = LState.FrameOn) and (LState.FrameFl[LMapSpot2] = LFloor) and
    (LState.FrameCh[LMapSpot2] = LCeiling) then
    Exit(LState.CornerVertex[LMapSpot2]);
  if LState.VertexCount >= GREED_MAX_VIS_VERTEXES then
    LState.VertexCount := GREED_MAX_VIS_VERTEXES - 1; // the original writes past the list
  Result := @LState.VertexList[LState.VertexCount];
  Inc(LState.VertexCount);
  // the pixels of a corner behind the view are not set (the record keeps what the last frame left in it, as in the original)
  Result^.FloorHeight := LFloor;
  Result^.CeilingHeight := LCeiling;
  LTTRX := (FM.ShiftLeft(ATileX, GREED_FRACBITS + 6)) - LState.ViewX;
  LTTRY := (FM.ShiftLeft(ATileY, GREED_FRACBITS + 6)) - LState.ViewY;
  Result^.TX := FM.Mul(LTTRX, LState.ViewSin) + FM.Mul(LTTRY, LState.ViewCos);
  Result^.TZ := FM.Mul(LTTRX, LState.ViewCos) - FM.Mul(LTTRY, LState.ViewSin);
  if Result^.TZ >= GREED_MIN_Z then
  begin
    LScale := LState.FScale / Result^.TZ;
    Result^.PX := LState.CenterX + GreedRint((Result^.TX / GREED_FRACUNIT) * LScale);
    Result^.FloorY := LState.CenterY - GreedRint((Result^.FloorHeight / GREED_FRACUNIT) * LScale);
    Result^.CeilingY := LState.CenterY - GreedRint((Result^.CeilingHeight / GREED_FRACUNIT) * LScale);
  end;
  LState.FrameValid[LMapSpot2] := LState.FrameOn;
  LState.CornerVertex[LMapSpot2] := Result;
  LState.FrameFl[LMapSpot2] := LFloor;
  LState.FrameCh[LMapSpot2] := LCeiling;
end;

// Sets p1.px and p2.px correctly for Z values below MINZ; false if the entire edge is too close or too far
function TGreedFrameRenderer.ClipEdge: Boolean;
var
  LState: TGreedRenderState;
  LLeftFrac, LRightFrac, LClipZ, LDX, LDZ: Integer;
begin
  LState := FState;
  LLeftFrac := 0;
  if (LState.P1^.TZ > GREED_MAX_Z) and (LState.P2^.TZ > GREED_MAX_Z) then
    Exit(False); // entire face is too far away
  if (LState.P1^.TZ <= 0) and (LState.P2^.TZ <= 0) then
    Exit(False); // totally behind the projection plane
  if (LState.P1^.TZ < GREED_MIN_Z) or (LState.P2^.TZ < GREED_MIN_Z) then
  begin
    LDX := LState.P2^.TX - LState.P1^.TX;
    LDZ := LState.P2^.TZ - LState.P1^.TZ;
    if LState.P1^.TZ < GREED_MIN_Z then
    begin
      if Abs(LDX + LDZ) < 1024 then
        Exit(False);
      LLeftFrac := FM.Divide(-LState.P1^.TX - LState.P1^.TZ, LDX + LDZ);
    end;
    if LState.P2^.TZ < GREED_MIN_Z then
    begin
      if Abs(LDZ - LDX) < 1024 then
        Exit(False);
      LRightFrac := FM.Divide(LState.P1^.TX - LState.P1^.TZ, LDZ - LDX);
      if (LState.P1^.TZ < GREED_MIN_Z) and (LRightFrac < LLeftFrac) then
        Exit(False); // back face
      LClipZ := LState.P1^.TZ + FM.Mul(LDZ, LRightFrac);
      if LClipZ < 0 then
        Exit(False);
      LState.P2^.PX := LState.WindowWidth;
    end;
    if LState.P1^.TZ < GREED_MIN_Z then
    begin
      LClipZ := LState.P1^.TZ + FM.Mul(LDZ, LLeftFrac);
      if LClipZ < 0 then
        Exit(False);
      LState.P1^.PX := 0;
    end;
  end;
  Result := LState.P1^.PX <> LState.P2^.PX;
end;

procedure TGreedFrameRenderer.RenderTileWalls(AEntry: PGreedRenderEntry);
var
  LState: TGreedRenderState;
  LXL, LXH, LTX, LTY, LX1, LX2: Integer;
begin
  LState := FState;
  LState.TileX := AEntry^.TileX;
  LState.TileY := AEntry^.TileY;
  LState.XClipL := AEntry^.XMin;
  LState.XClipH := AEntry^.XMax;
  LState.MapSpot := LState.TileY * GREED_MAP_SIZE + LState.TileX;
  LState.MapLight := (LState.MapLights[LState.MapSpot] * 8) + LState.RealLight[LState.MapSpot];
  LState.WallShadow := LState.MapEffects[LState.MapSpot];
  // validate or transform the four corner vertexes
  LState.Vertex[0] := TransformVertex(LState.TileX, LState.TileY);
  LState.Vertex[1] := TransformVertex(LState.TileX + 1, LState.TileY);
  LState.Vertex[2] := TransformVertex(LState.TileX + 1, LState.TileY + 1);
  LState.Vertex[3] := TransformVertex(LState.TileX, LState.TileY + 1);
  // handle a door if present
  if LState.MapFlags[LState.MapSpot] and GREED_FL_DOOR <> 0 then
  begin
    LState.DoorTile := True;
    FContent.RenderDoor;
  end
  else
    LState.DoorTile := False;
  // draw or flow through the walls
  LState.Side := -1;
  while LState.Side < 3 do
  begin
    Inc(LState.Side);
    LState.P1 := LState.Vertex[LState.Side];
    LState.P2 := LState.Vertex[(LState.Side + 1) and 3];
    if not ClipEdge then
      Continue;
    if LState.P1^.PX >= LState.P2^.PX then
      Continue;
    case LState.Side of
      0: // north
        begin
          LState.WallType := LState.NorthWall[LState.MapSpot];
          LState.WallFlags := LState.NorthFlags[LState.MapSpot];
        end;
      1: // east
        begin
          LState.WallType := LState.WestWall[LState.MapSpot + 1];
          LState.WallFlags := LState.WestFlags[LState.MapSpot + 1];
        end;
      2: // south
        begin
          LState.WallType := LState.NorthWall[LState.MapSpot + GREED_MAP_SIZE];
          LState.WallFlags := LState.NorthFlags[LState.MapSpot + GREED_MAP_SIZE];
        end;
      3: // west
        begin
          LState.WallType := LState.WestWall[LState.MapSpot];
          LState.WallFlags := LState.WestFlags[LState.MapSpot];
        end;
    end;
    if LState.P1^.PX < LState.XClipL then
      LX1 := LState.XClipL
    else
      LX1 := LState.P1^.PX;
    if LState.P2^.PX - 1 > LState.XClipH then
      LX2 := LState.XClipH
    else
      LX2 := LState.P2^.PX - 1;
    if LX1 <= LX2 then
    begin // totally clipped off side
      if LState.WallType <> 0 then
        FWalls.DrawWall(LX1, LX2);
      FWalls.DrawSteps(LX1, LX2);
    end;
    if (LState.WallType = 0) or (LState.WallFlags and GREED_WALL_TRANSPARENT <> 0) then
    begin
      // restrict outward flow by the door, if present, and by the clipping window
      LXL := LState.P1^.PX;
      LXH := LState.P2^.PX - 1;
      if LXL < LState.XClipL then
        LXL := LState.XClipL;
      if LXH > LState.XClipH then
        LXH := LState.XClipH;
      // flow into the adjacent tile if there is at least a one pixel
      if LXH >= LXL then
      begin
        LTX := LState.TileX + ADJACENT_X[LState.Side];
        LTY := LState.TileY + ADJACENT_Y[LState.Side];
        if (LTX < 0) or (LTX >= GREED_MAP_SIZE - 1) or (LTY < 0) or (LTY >= GREED_MAP_SIZE - 1) then
          Continue;
        if LState.EntryNext >= GREED_MAX_ENTRIES then
          Continue; // the original writes past the list
        LState.Entries[LState.EntryNext].TileX := LTX;
        LState.Entries[LState.EntryNext].TileY := LTY;
        LState.Entries[LState.EntryNext].XMin := LXL;
        LState.Entries[LState.EntryNext].XMax := LXH;
        LState.Entries[LState.EntryNext].MapSpot := (LTY * 64) + LTX;
        Inc(LState.EntryCounter);
        LState.Entries[LState.EntryNext].Counter := LState.EntryCounter;
        LState.EntryCount[LState.Entries[LState.EntryNext].MapSpot] := LState.EntryCounter;
        Inc(LState.EntryNext);
      end;
    end;
  end;
end;

procedure TGreedFrameRenderer.SetupFrame;
var
  LState: TGreedRenderState;
  LIndex: Integer;
begin
  LState := FState;
  // clears the wallz array, so posts that fade out into the distance won't block sprites
  for LIndex := 0 to LState.WindowWidth - 1 do
    LState.WallZ[LIndex] := GREED_MAX_Z + 1;

  // reset span counters
  LState.NumSpans := 0;
  LState.TransparentPosts := 0;
  Inc(LState.FrameOn);
  LState.VertexCount := 0;

  // special effects
  if FContent.RenderTime > LState.FxTimeCount then
  begin
    Inc(LState.WallGlowIndex);
    if LState.WallGlowIndex = 32 then
      LState.WallGlowIndex := 0;
    if LState.WallGlowIndex < 16 then
      LState.WallGlow := LState.WallGlowIndex * 2
    else
      LState.WallGlow := (32 - LState.WallGlowIndex) * 2;
    if LState.WallRotate = 63 then
      LState.WallRotate := 0
    else
      Inc(LState.WallRotate);
    LState.WallFlicker1 := FRandom.Next and 63;
    LState.WallFlicker2 := FRandom.Next and 63;
    LState.WallFlicker3 := FRandom.Next and 63;
    if LState.FrameOn and 1 <> 0 then
      LState.WallFlicker4 := (FRandom.Next mod 63) - 32;
    Inc(LState.WallCycle);
    LState.WallCycle := LState.WallCycle and 3;
    LState.FxTimeCount := FClock.GetTimeCount + 5;
  end;

  LState.ViewTileX := LState.ViewX div GREED_FRACTILEUNIT;
  LState.ViewTileY := LState.ViewY div GREED_FRACTILEUNIT;
  LState.ViewFineAngle := LState.ViewAngle * GREED_FINE_UNIT;
  LState.ViewCos := TGreedTrigTables.Cosine(LState.ViewAngle);
  LState.ViewSin := TGreedTrigTables.Sine(LState.ViewAngle);
  LState.XScale := FM.Divide(LState.ViewSin, LState.FScale);
  LState.YScale := FM.Divide(LState.ViewCos, LState.FScale);
end;

procedure TGreedFrameRenderer.FlowView;
var
  LState: TGreedRenderState;
  LProcess, LNext: Integer;
  LEntry: PGreedRenderEntry;
begin
  LState := FState;
  LState.Entries[0].TileX := LState.ViewTileX;
  LState.Entries[0].TileY := LState.ViewTileY;
  LState.Entries[0].MapSpot := (LState.ViewTileY * 64) + LState.ViewTileX;
  LState.Entries[0].XMin := 0;
  LState.Entries[0].XMax := LState.WindowWidth - 1;
  LState.EntryNext := 1;
  FillChar(LState.EntryCount, SizeOf(LState.EntryCount), 0);
  LState.EntryCounter := 1;
  LProcess := 0;
  while LProcess < LState.EntryNext do
  begin
    LEntry := @LState.Entries[LProcess];
    if LEntry^.MapSpot = -1 then // entry has been merged
    begin
      Inc(LProcess);
      Continue;
    end;

    // check for mergeable entries
    if LState.EntryCount[LEntry^.MapSpot] > LEntry^.Counter then // mergeable tile
    begin
      LNext := LProcess + 1;
      while LNext < LState.EntryNext do // scan for mergeable entries
      begin
        if LState.Entries[LNext].MapSpot = LEntry^.MapSpot then
        begin
          if LState.Entries[LNext].XMin = LEntry^.XMax + 1 then
            LEntry^.XMax := LState.Entries[LNext].XMax
          else if LState.Entries[LNext].XMax = LEntry^.XMin - 1 then
            LEntry^.XMin := LState.Entries[LNext].XMin;
          // a bad combination is an error in the original; here the entry is left alone
          LState.EntryCount[LState.Entries[LNext].MapSpot] := 0;
          LState.Entries[LNext].MapSpot := -1;
        end;
        Inc(LNext);
      end;
    end;

    // check for a duplicate entry
    if LState.EntryMap[LEntry^.MapSpot] <> LState.FrameOn then
    begin
      LState.EntryMap[LEntry^.MapSpot] := LState.FrameOn;
      RenderTileWalls(LEntry);
      FPlanes.RenderTileEnds;
    end;
    Inc(LProcess);
  end;
end;

procedure TGreedFrameRenderer.CheckActionFlag;
begin
  if Assigned(FActionHook) then
    FActionHook.CheckActionFlag;
end;

procedure TGreedFrameRenderer.Render(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord;
  var AFrame: TGreedFrame);
begin
  RenderView(AWorld, APlayer, APlayer.X, APlayer.Y, APlayer.Z, APlayer.Angle, AFrame);
end;

procedure TGreedFrameRenderer.RenderView(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; AX, AY,
  AZ: TGreedFixed; AAngle: Integer; var AFrame: TGreedFrame);
begin
  RenderScene(AWorld, APlayer, AX, AY, AZ, AAngle, APlayer.ScrollMin, True, AFrame);
end;

procedure TGreedFrameRenderer.RenderCamera(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; AX, AY,
  AZ: TGreedFixed; AAngle: Integer; var AFrame: TGreedFrame);
begin
  RenderScene(AWorld, APlayer, AX, AY, AZ, AAngle, 0, False, AFrame);
end;

procedure TGreedFrameRenderer.RenderScene(const AWorld: IGreedWorld; var APlayer: TGreedPlayerRecord; AX, AY,
  AZ: TGreedFixed; AAngle, AScrollMin: Integer; AUpdateTime: Boolean; var AFrame: TGreedFrame);
var
  LState: TGreedRenderState;
begin
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if Length(AFrame.Pixels) < AFrame.Width * AFrame.Height then
    raise EGreedRenderException.CreateFmt(SGreedRenderSize, [AFrame.Width, AFrame.Height, GREED_RENDER_MAX_WIDTH,
      GREED_RENDER_MAX_HEIGHT]);
  LState := FState;
  LState.ScrollMin := AScrollMin;
  LState.Configure(AFrame.Width, AFrame.Height);
  LState.Buffer := PByte(AFrame.Pixels);
  LState.BufferSize := AFrame.Width * AFrame.Height;
  FillChar(LState.Buffer^, LState.WindowWidth * LState.WindowHeight, 0);
  CopyLevel(AWorld);
  LState.NorthMap := @APlayer.NorthMap[0];
  LState.WestMap := @APlayer.WestMap[0];
  FContent.World := AWorld;
  // rtimecount is set by UpdateView, not by RearView: the camera draws with the time of the last view of the player
  if AUpdateTime then
    FContent.RenderTime := FClock.GetTimeCount;
  LState.ViewX := AX;
  LState.ViewY := AY;
  LState.ViewZ := AZ;
  LState.ViewAngle := AAngle and GREED_ANGLES;
  CheckActionFlag;
  SetupFrame;
  if Assigned(FActionHook) then
  begin
    FActionHook.CheckActionFlag;
    // the original reads the planes of the map where they are: what the hooks changed is seen by the flow
    CopyLevel(AWorld);
  end;
  // the tile of the player has to be inside the map
  if LState.ViewTileX < 0 then
    LState.ViewTileX := 0
  else if LState.ViewTileX > GREED_MAP_SIZE - 1 then
    LState.ViewTileX := GREED_MAP_SIZE - 1;
  if LState.ViewTileY < 0 then
    LState.ViewTileY := 0
  else if LState.ViewTileY > GREED_MAP_SIZE - 1 then
    LState.ViewTileY := GREED_MAP_SIZE - 1;
  FlowView;
  if Assigned(FActionHook) then
  begin
    FActionHook.CheckActionFlag;
    // the sprites take the light and the effect of their tile from the map as it is now
    CopyLevel(AWorld);
  end;
  FInterpolator.Interpolate(AWorld);
  FContent.RenderSprites;
  FInterpolator.Restore;
  FDrawer.DrawSpans;
  CheckActionFlag;
end;

end.
