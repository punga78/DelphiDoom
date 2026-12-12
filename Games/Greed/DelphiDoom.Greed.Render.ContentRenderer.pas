{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the doors and the sprites of the renderer        }
{  Port of xGreed (Jim Valavanis): r_conten.pas                                 }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Render.ContentRenderer;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Greed.Actor.Types, DelphiDoom.Greed.LinkedPool, DelphiDoom.Greed.World.Intf,
  DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.Render.State;

type
  /// <summary>
  ///   Puts the doors of the tile that the state holds and all the sprites of the level in the list of spans, as
  ///   RenderDoor and RenderSprites do. The animation of a sprite advances here, as in the original (a picture that
  ///   was drawn is the one that moves on), and a sprite that only exists to animate and die is removed from the pool
  /// </summary>
  TGreedContentRenderer = class
  strict private
    FState: TGreedRenderState;
    FWorld: IGreedWorld;
    FSprites: TGreedLinkedPool<TGreedSprite>;
    FClock: IGreedRenderClock;
    /// <summary>rtimecount: the time of the game when the frame started</summary>
    FRenderTime: Integer;
    function TransformPoint(AX, AY: Integer): PGreedRenderVertex;
    function ClipDoor: Boolean;
    function SetupDoorFace(const ADoor: TGreedDoor; AOffset: Integer; out ATextureAdjust, ABaseAngle,
      ADistance: Integer): Boolean;
    procedure SetupDoorEdge(const ADoor: TGreedDoor; out ATextureAdjust, ABaseAngle, ADistance: Integer);
    function PostDoorColumns(const AWall: PGreedRenderWall; ABaseAngle, ADistance, ATextureAdjust, ACeiling,
      AFloor: Integer; AKind: TGreedSpanKind; AStopWhenFar: Boolean): Boolean;
    function SwapAndClip: Boolean;
    function HasColumns: Boolean;
    function RenderSprite(AIndex: Integer): Integer;
  public
    /// <summary>Draws the sprites of the pool with the state and the clock of the renderer, not owned</summary>
    constructor Create(AState: TGreedRenderState; ASprites: TGreedLinkedPool<TGreedSprite>;
      const AClock: IGreedRenderClock);
    /// <summary>RenderDoor: the doors of the current tile (the three parts of each door)</summary>
    procedure RenderDoor;
    /// <summary>RenderSprites</summary>
    procedure RenderSprites;
    /// <summary>rtimecount: the time of the frame, set before each frame</summary>
    property RenderTime: Integer read FRenderTime write FRenderTime;
    /// <summary>The level whose doors are drawn: set before each frame</summary>
    property World: IGreedWorld read FWorld write FWorld;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.FixedMath, DelphiDoom.MathCore.FixedMath;

type
  FM = TGreedFixedMath;

const
  TILE_SIZE_UNITS = 64 * GREED_FRACUNIT;

{ TGreedContentRenderer }

constructor TGreedContentRenderer.Create(AState: TGreedRenderState; ASprites: TGreedLinkedPool<TGreedSprite>;
  const AClock: IGreedRenderClock);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(ASprites) then
    raise EArgumentNilException.Create('ASprites');
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  FState := AState;
  FSprites := ASprites;
  FClock := AClock;
end;

// returns the vertex of a transformed point
function TGreedContentRenderer.TransformPoint(AX, AY: Integer): PGreedRenderVertex;
var
  LState: TGreedRenderState;
  LTTRX, LTTRY, LScale: Integer;
  LValue: Int64;
begin
  LState := FState;
  if LState.VertexCount >= GREED_MAX_VIS_VERTEXES then
    LState.VertexCount := GREED_MAX_VIS_VERTEXES - 1; // the original writes past the list
  Result := @LState.VertexList[LState.VertexCount];
  Inc(LState.VertexCount);
  // the pixels of a corner behind the view are not set (the record keeps what the last frame left in it, as in the original)
  LTTRX := AX - LState.ViewX;
  LTTRY := AY - LState.ViewY;
  Result^.TX := FM.Mul(LTTRY, LState.ViewCos) + FM.Mul(LTTRX, LState.ViewSin);
  Result^.TZ := FM.Mul(LTTRX, LState.ViewCos) - FM.Mul(LTTRY, LState.ViewSin);
  if Result^.TZ >= GREED_MIN_Z then
  begin
    LScale := FM.Divide(LState.FScale, Result^.TZ);
    LValue := FM.Mul64(Result^.TX, LScale);
    LValue := LValue div GREED_FRACUNIT;
    Result^.PX := LState.CenterX + LValue;
  end;
end;

// sets p1.px and p2.px correctly for Z values below MINZ; false if the entire door is too close or too far
function TGreedContentRenderer.ClipDoor: Boolean;
var
  LState: TGreedRenderState;
  LFrac, LClip: Integer;
begin
  LState := FState;
  if ((LState.P1^.TZ > GREED_MAX_Z) and (LState.P2^.TZ > GREED_MAX_Z)) or ((LState.P1^.TZ <= 0) and
    (LState.P2^.TZ <= 0)) then
    Exit(False);
  if LState.P1^.TZ < GREED_MIN_Z then
  begin
    if LState.P1^.TZ = 0 then
      LClip := LState.P1^.TX
    else
    begin
      if LState.P2^.TZ = LState.P1^.TZ then
        Exit(False);
      LFrac := FM.Divide(LState.P2^.TZ, LState.P2^.TZ - LState.P1^.TZ);
      LClip := LState.P2^.TX + FM.Mul(LState.P1^.TX - LState.P2^.TX, LFrac);
    end;
    if LClip < 0 then
      LState.P1^.PX := 0
    else
      LState.P1^.PX := LState.WindowWidth;
  end
  else if LState.P2^.TZ < GREED_MIN_Z then
  begin
    if LState.P2^.TZ = 0 then
      LClip := LState.P2^.TX
    else
    begin
      if LState.P2^.TZ = LState.P1^.TZ then
        Exit(False);
      LFrac := FM.Divide(LState.P1^.TZ, LState.P1^.TZ - LState.P2^.TZ);
      LClip := LState.P1^.TX + FM.Mul(LState.P2^.TX - LState.P1^.TX, LFrac);
    end;
    if LClip < 0 then
      LState.P2^.PX := 0
    else
      LState.P2^.PX := LState.WindowWidth;
  end;
  Result := True;
end;

// the faces of a door at AOffset units from the start of the tile (27 and 37): the points, the angle and the distance
function TGreedContentRenderer.SetupDoorFace(const ADoor: TGreedDoor; AOffset: Integer; out ATextureAdjust,
  ABaseAngle, ADistance: Integer): Boolean;
var
  LState: TGreedRenderState;
  LTX, LTY, LPosition: Integer;
begin
  LState := FState;
  Result := True;
  LTX := LState.TileX * TILE_SIZE_UNITS;
  LTY := LState.TileY * TILE_SIZE_UNITS;
  LPosition := ADoor.Position;
  case ADoor.Orientation of
    gdoHorizontal:
      begin
        LTY := LTY + GREED_FRACUNIT * AOffset;
        LState.P1 := TransformPoint(LTX + LPosition, LTY);
        LState.P2 := TransformPoint(LTX, LTY);
        ATextureAdjust := LState.ViewX + GREED_TILE_GLOBAL - (LTX + LPosition);
        ABaseAngle := GREED_TAN_ANGLES * 2;
        ADistance := LState.ViewY - LTY;
        if LState.NorthMap[LState.MapSpot] = 0 then
          LState.NorthMap[LState.MapSpot] := GREED_DOOR_COLOR;
      end;
    gdoVertical:
      begin
        LTX := LTX + GREED_FRACUNIT * AOffset;
        LState.P1 := TransformPoint(LTX, LTY + LPosition);
        LState.P2 := TransformPoint(LTX, LTY);
        ATextureAdjust := LState.ViewY + GREED_TILE_GLOBAL - (LTY + LPosition);
        ABaseAngle := GREED_TAN_ANGLES;
        ADistance := LTX - LState.ViewX;
        if LState.WestMap[LState.MapSpot] = 0 then
          LState.WestMap[LState.MapSpot] := GREED_DOOR_COLOR;
      end;
    gdoHorizontal2:
      begin
        LTX := LTX + GREED_TILE_GLOBAL;
        LTY := LTY + GREED_FRACUNIT * AOffset;
        LState.P1 := TransformPoint(LTX - LPosition, LTY);
        LState.P2 := TransformPoint(LTX, LTY);
        ATextureAdjust := LState.ViewX + GREED_TILE_GLOBAL - (LTX - LPosition);
        ABaseAngle := GREED_TAN_ANGLES * 2;
        ADistance := LState.ViewY - LTY;
        if LState.NorthMap[LState.MapSpot] = 0 then
          LState.NorthMap[LState.MapSpot] := GREED_DOOR_COLOR;
      end;
    gdoVertical2:
      begin
        LTX := LTX + GREED_FRACUNIT * AOffset;
        LTY := LTY + GREED_TILE_GLOBAL;
        LState.P1 := TransformPoint(LTX, LTY - LPosition);
        LState.P2 := TransformPoint(LTX, LTY);
        ATextureAdjust := LState.ViewY + GREED_TILE_GLOBAL - (LTY - LPosition);
        ABaseAngle := GREED_TAN_ANGLES;
        ADistance := LTX - LState.ViewX;
        if LState.WestMap[LState.MapSpot] = 0 then
          LState.WestMap[LState.MapSpot] := GREED_DOOR_COLOR;
      end;
  else
    Result := False;
  end;
end;

// the third part of a door: the narrow edge, 5 units on each side of its middle
procedure TGreedContentRenderer.SetupDoorEdge(const ADoor: TGreedDoor; out ATextureAdjust, ABaseAngle,
  ADistance: Integer);
var
  LState: TGreedRenderState;
  LTX, LTY, LPosition: Integer;
begin
  LState := FState;
  LTX := LState.TileX * TILE_SIZE_UNITS;
  LTY := LState.TileY * TILE_SIZE_UNITS;
  LPosition := ADoor.Position;
  ATextureAdjust := 0;
  ABaseAngle := 0;
  ADistance := 0;
  case ADoor.Orientation of
    gdoHorizontal:
      begin
        LTY := LTY + GREED_FRACUNIT * 32;
        LTX := LTX + LPosition;
        LState.P1 := TransformPoint(LTX, LTY + (5 * GREED_FRACUNIT));
        LState.P2 := TransformPoint(LTX, LTY - (5 * GREED_FRACUNIT));
        ATextureAdjust := LState.ViewY + GREED_TILE_GLOBAL - LTY;
        ABaseAngle := GREED_TAN_ANGLES;
        ADistance := LTX - LState.ViewX;
      end;
    gdoVertical:
      begin
        LTX := LTX + GREED_FRACUNIT * 32;
        LTY := LTY + LPosition;
        LState.P1 := TransformPoint(LTX + (5 * GREED_FRACUNIT), LTY);
        LState.P2 := TransformPoint(LTX - (5 * GREED_FRACUNIT), LTY);
        ATextureAdjust := LState.ViewX + GREED_TILE_GLOBAL - LTX;
        ABaseAngle := GREED_TAN_ANGLES * 2;
        ADistance := LState.ViewY - LTY;
      end;
    gdoHorizontal2:
      begin
        LTY := LTY + GREED_FRACUNIT * 32;
        LTX := LTX + GREED_FRACUNIT * 64 - LPosition;
        LState.P1 := TransformPoint(LTX, LTY + (5 * GREED_FRACUNIT));
        LState.P2 := TransformPoint(LTX, LTY - (5 * GREED_FRACUNIT));
        ATextureAdjust := LState.ViewY + GREED_TILE_GLOBAL - LTY;
        ABaseAngle := GREED_TAN_ANGLES;
        ADistance := LTX - LState.ViewX;
      end;
    gdoVertical2:
      begin
        LTX := LTX + GREED_FRACUNIT * 32;
        LTY := LTY + GREED_FRACUNIT * 64 - LPosition;
        LState.P1 := TransformPoint(LTX + (5 * GREED_FRACUNIT), LTY);
        LState.P2 := TransformPoint(LTX - (5 * GREED_FRACUNIT), LTY);
        ATextureAdjust := LState.ViewX + GREED_TILE_GLOBAL - LTX;
        ABaseAngle := GREED_TAN_ANGLES * 2;
        ADistance := LState.ViewY - LTY;
      end;
  else
    LState.P1 := TransformPoint(0, 0);
    LState.P2 := LState.P1;
  end;
end;

// the swap of the two points, the clipping and the range of columns; False if nothing of the door is in view
function TGreedContentRenderer.SwapAndClip: Boolean;
var
  LState: TGreedRenderState;
  LPoint: PGreedRenderVertex;
begin
  LState := FState;
  if LState.P1^.PX > LState.P2^.PX then
  begin
    LPoint := LState.P1;
    LState.P1 := LState.P2;
    LState.P2 := LPoint;
  end;
  Result := ClipDoor;
end;

// whether the columns of the door are inside the clipping window of the tile
function TGreedContentRenderer.HasColumns: Boolean;
var
  LX1, LX2: Integer;
begin
  LX1 := FState.P1^.PX;
  LX2 := FState.P2^.PX;
  if LX1 < FState.XClipL then
    LX1 := FState.XClipL;
  if LX2 > FState.XClipH + 1 then
    LX2 := FState.XClipH + 1;
  Result := LX1 < LX2;
end;

// the posts of a face of a door: one span for each column, from the post the ray hits
function TGreedContentRenderer.PostDoorColumns(const AWall: PGreedRenderWall; ABaseAngle, ADistance, ATextureAdjust,
  ACeiling, AFloor: Integer; AKind: TGreedSpanKind; AStopWhenFar: Boolean): Boolean;
var
  LState: TGreedRenderState;
  LX, LX1, LX2, LAngle, LAngleCos, LPointZ, LTexture, LAbsDistance: Integer;
  LSpan: PGreedSpan;
begin
  LState := FState;
  Result := True;
  LX1 := LState.P1^.PX;
  LX2 := LState.P2^.PX;
  // calculate the textures to post into the span list
  if LX1 < LState.XClipL then
    LX1 := LState.XClipL;
  if LX2 > LState.XClipH + 1 then
    LX2 := LState.XClipH + 1;
  if LX1 >= LX2 then
    Exit; // totally clipped off side
  ABaseAngle := ABaseAngle + LState.ViewFineAngle;
  if ADistance < 0 then
    LAbsDistance := -ADistance
  else
    LAbsDistance := ADistance;
  // step through the individual posts
  for LX := LX1 to LX2 - 1 do
  begin
    LAngle := ABaseAngle + LState.PixelAngle^[LX];
    LAngle := LAngle and (GREED_TAN_ANGLES * 2 - 1);
    // the z distance of the post hit is walldistance * cos(screenangle)
    LAngleCos := LState.Cosines^[(LAngle - GREED_TAN_ANGLES) and (GREED_TAN_ANGLES * 4 - 1)];
    if LAngleCos < 8000 then
      Continue;
    LPointZ := FM.Divide(LAbsDistance, LAngleCos);
    LPointZ := FM.Mul(LPointZ, LState.PixelCosine^[LX]);
    if LPointZ > GREED_MAX_Z then
    begin
      if AStopWhenFar then
        Exit(False);
      Continue;
    end;
    if LPointZ < GREED_MIN_Z then
      Continue;

    // calculate the texture post along the wall that was hit
    LTexture := (ATextureAdjust + FM.Mul(ADistance, LState.Tangents^[LAngle])) div GREED_FRACUNIT;
    LTexture := LTexture and 63;

    // post the span in the draw list
    LSpan := LState.NewSpan(Cardinal(LPointZ), LX);
    if not Assigned(LSpan) then
      Exit;
    LSpan^.Kind := AKind;
    LSpan^.Picture := AWall^.Posts[LTexture];
    LSpan^.Y := ACeiling;
    LSpan^.YH := AFloor;
    LSpan^.Light := LState.MapLight;
    LSpan^.Shadow := LState.WallShadow;
  end;
end;

// Posts one pixel wide span events for each visible post of the doors of the tile
procedure TGreedContentRenderer.RenderDoor;
var
  LState: TGreedRenderState;
  LIndex, LFound, LPart: Integer;
  LDoor: TGreedDoor;
  LTextureAdjust, LBaseAngle, LDistance, LCeiling, LFloor: Integer;
  LKind: TGreedSpanKind;
  LWall: PGreedRenderWall;
  LType: Integer;
begin
  LState := FState;
  // scan the doors for the matching tile (this only happens a couple of times a frame)
  LFound := -1;
  for LIndex := 0 to FWorld.DoorCount - 1 do
  begin
    LDoor := FWorld.GetDoor(LIndex);
    if (LDoor.TileX = LState.TileX) and (LDoor.TileY = LState.TileY) then
    begin
      LFound := LIndex;
      Break;
    end;
  end;
  if LFound < 0 then
    Exit;
  // the heights that the original has left in the locals when the first two parts are not drawn
  LCeiling := LState.Vertex[0]^.CeilingHeight;
  LFloor := -LState.Vertex[0]^.FloorHeight;
  LKind := gskDoor;

  for LPart := 1 to 2 do
  begin
    if not SetupDoorFace(LDoor, 27 + (LPart - 1) * 10, LTextureAdjust, LBaseAngle, LDistance) then
      Exit;
    if (LDoor.Position = 0) or not SwapAndClip or not HasColumns then
      Continue;
    // set up for loop
    if LDoor.Transparent then
    begin
      LKind := gskMaskedDoor;
      LState.DoorTile := False;
    end
    else
      LKind := gskDoor;
    LType := LDoor.Pic;
    if (LType >= 0) and (LType < Length(LState.WallTranslation)) then
      LType := LState.WallTranslation[LType]; // global animation
    LWall := LState.WallAt(LType);
    if not Assigned(LWall) then
      Continue;
    LCeiling := LState.Vertex[0]^.CeilingHeight;
    LFloor := -LState.Vertex[0]^.FloorHeight;
    if not PostDoorColumns(LWall, LBaseAngle, LDistance, LTextureAdjust, LCeiling, LFloor, LKind, LPart = 2) then
      Exit;
  end;

  // the edge of the door (the third part)
  SetupDoorEdge(LDoor, LTextureAdjust, LBaseAngle, LDistance);
  if (LDoor.Position = 0) or not SwapAndClip or not HasColumns then
    Exit;
  LWall := LState.WallAt(3);
  if not Assigned(LWall) then
    Exit;
  PostDoorColumns(LWall, LBaseAngle, LDistance, LTextureAdjust, LCeiling, LFloor, LKind, True);
end;

// For each sprite, if its bounding rect touches a tile with a vertex, transform and clip the projected view rect. If
// still visible a span goes in the list. Returns the index of the sprite from which the loop goes on
function TGreedContentRenderer.RenderSprite(AIndex: Integer): Integer;
var
  LState: TGreedRenderState;
  LSprite: PGreedSprite;
  LDeltaX, LDeltaY, LPointX, LPointZ, LGXT, LGYT, LPicNum: Integer;
  LSpan: PGreedSpan;
  LGraphic, LMax, LDelay: Byte;
  LMapX, LMapY, LMapSpot, LNext: Integer;
  LPicture: PByte;
begin
  LState := FState;
  Result := FSprites.Next(AIndex);
  LSprite := PGreedSprite(FSprites.Item(AIndex));
  // calculate which image to display
  LPicNum := LSprite^.BasePic;
  if LSprite^.Rotate <> grOne then
  begin // this is only approximate, but ok for 8
    if LSprite^.Rotate = grEight then
      LPicNum := LPicNum + ((LState.ViewAngle - LSprite^.Angle + GREED_WEST + GREED_DEGREE45_2) div 128) and 7
    else
      LPicNum := LPicNum + ((LState.ViewAngle - LSprite^.Angle + GREED_WEST + GREED_DEGREE45) div 256) and 3;
  end;

  if (LSprite^.Animation <> 0) and (FRenderTime >= LSprite^.AnimationTime) then
  begin
    LGraphic := (LSprite^.Animation and GREED_ANIM_CG_MASK) div 2;
    LMax := (LSprite^.Animation and GREED_ANIM_MG_MASK) div 32;
    LDelay := (LSprite^.Animation and GREED_ANIM_DELAY_MASK) shr 9;
    if LGraphic < LMax - 1 then
      Inc(LGraphic)
    else if LSprite^.Animation and GREED_ANIM_LOOP_MASK <> 0 then
      LGraphic := 0
    else if LSprite^.Animation and GREED_ANIM_SELF_DESTRUCT <> 0 then
    begin
      // some sprites exist only to animate and die
      LNext := FSprites.Next(AIndex);
      FSprites.Remove(AIndex);
      Exit(LNext);
    end;
    LPicNum := LPicNum + LGraphic;
    LSprite^.Animation := (LSprite^.Animation and GREED_ANIM_LOOP_MASK) + (LGraphic * 2) + (LMax * 32) +
      (LDelay shl 9) + (LSprite^.Animation and GREED_ANIM_SELF_DESTRUCT);
    LSprite^.AnimationTime := FClock.GetTimeCount + LDelay;
  end
  else if LSprite^.Animation <> 0 then
    LPicNum := LPicNum + (LSprite^.Animation and GREED_ANIM_CG_MASK) div 2;

  LDeltaX := LSprite^.X - LState.ViewX;
  if (LDeltaX < -GREED_MAX_Z) or (LDeltaX > GREED_MAX_Z) then
    Exit;
  LDeltaY := LSprite^.Y - LState.ViewY;
  if (LDeltaY < -GREED_MAX_Z) or (LDeltaY > GREED_MAX_Z) then
    Exit;

  // transform the point
  LGXT := FM.Mul(LDeltaX, LState.ViewCos);
  LGYT := FM.Mul(LDeltaY, LState.ViewSin);
  LPointZ := LGXT - LGYT;
  if (LPointZ > GREED_MAX_Z) or (LPointZ < GREED_FRACUNIT * 8) then
    Exit;
  LPointX := FM.Mul(LDeltaX, LState.ViewSin) + FM.Mul(LDeltaY, LState.ViewCos);

  // post the span event
  LPicture := LState.SpritePicture(LPicNum);
  if not Assigned(LPicture) then
    Exit; // the original posts it and the drawing finds no picture
  LSpan := LState.NewSpan(Cardinal(LPointZ), 0);
  if not Assigned(LSpan) then
    Exit;
  LSpan^.Kind := gskShape;
  LSpan^.Picture := LPicture;
  LSpan^.X2 := LPointX;
  LSpan^.Y := LSprite^.Z - LState.ViewZ;
  LSpan^.Scale := LSprite^.Scale;
  LMapY := LSprite^.Y div GREED_FRACTILEUNIT;
  LMapX := LSprite^.X div GREED_FRACTILEUNIT;
  LMapSpot := LMapY * GREED_MAP_SIZE + LMapX;
  if (LMapSpot < 0) or (LMapSpot >= GREED_MAP_TILES) then
    LMapSpot := 0;
  if LSprite^.SpecialType = gstNoClip then
    LSpan^.Shadow := Ord(gstNoClip) * 256
  else
    LSpan^.Shadow := Ord(LSprite^.SpecialType) * 256 + LState.MapEffects[LMapSpot];
  if LSprite^.SpecialType = gstNoClip then
    LSpan^.Light := -1000
  else
    LSpan^.Light := (LState.MapLights[LMapSpot] * 4) + LState.RealLight[LMapSpot];
end;

procedure TGreedContentRenderer.RenderSprites;
var
  LIndex: Integer;
begin
  LIndex := FSprites.First;
  while LIndex <> GREED_POOL_NIL do
    LIndex := RenderSprite(LIndex);
end;

end.
