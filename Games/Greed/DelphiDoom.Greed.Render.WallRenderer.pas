{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the walls and the steps of the renderer          }
{  Port of xGreed (Jim Valavanis): DrawWall and DrawSteps of                    }
{  r_walls.pas                                                                  }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Render.WallRenderer;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Greed.Render.State;

type
  /// <summary>
  ///   Draws the four walls of the tile that the state holds: DrawWall scales the wall of a side column by column
  ///   into the picture (a transparent wall waits in the list of the spans), and DrawSteps puts the steps of a floor
  ///   that is higher than the one of the next tile and the lower part of a ceiling that is lower. Nothing here
  ///   keeps a state of its own
  /// </summary>
  TGreedWallRenderer = class
  strict private
    FState: TGreedRenderState;
    procedure ScalePost;
    procedure SetFixedColormap;
  public
    /// <summary>Draws with the state of the renderer, that is not owned</summary>
    constructor Create(AState: TGreedRenderState);
    /// <summary>DrawWall: the wall of the current side from the column AX1 to AX2</summary>
    procedure DrawWall(AX1, AX2: Integer);
    /// <summary>DrawSteps</summary>
    procedure DrawSteps(AX1, AX2: Integer);
    /// <summary>ScalePost: a post of AState registers into the picture</summary>
    class procedure ScalePostOf(AState: TGreedRenderState); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Greed.World.Intf, DelphiDoom.Greed.Types, DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.FixedMath,
  DelphiDoom.MathCore.FixedMath;

type
  FM = TGreedFixedMath;

{ TGreedWallRenderer }

constructor TGreedWallRenderer.Create(AState: TGreedRenderState);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  FState := AState;
end;

class procedure TGreedWallRenderer.ScalePostOf(AState: TGreedRenderState);
var
  LDest: PByte;
  LWidth: Integer;
begin
  with AState do
  begin
    LWidth := WindowWidth;
    SpDest := SpDest - LWidth * (SpCount - 1); // go to the top
    LDest := Buffer + SpDest;
    while SpCount > 0 do
    begin
      LDest^ := SpColormap[SpSource[SpFrac div GREED_FRACUNIT]];
      Inc(LDest, LWidth);
      SpFrac := SpFrac + SpFracStep;
      SpFrac := SpFrac and SpLoopValue;
      Dec(SpCount);
    end;
    SpDest := LDest - Buffer;
  end;
end;

procedure TGreedWallRenderer.ScalePost;
begin
  ScalePostOf(FState);
end;

// the color table of the tiles with a lighting effect of 1 to 4 (the rest is chosen for each post)
procedure TGreedWallRenderer.SetFixedColormap;
begin
  with FState do
    case WallShadow of
      1: SpColormap := @ColorMaps[WallGlow * 256];
      2: SpColormap := @ColorMaps[WallFlicker1 * 256];
      3: SpColormap := @ColorMaps[WallFlicker2 * 256];
      4: SpColormap := @ColorMaps[WallFlicker3 * 256];
    end;
end;

procedure TGreedWallRenderer.DrawWall(AX1, AX2: Integer);
var
  LState: TGreedRenderState;
  LBaseAngle, LDistance, LPointZ, LAngleCos, LTextureAdjust, LCeiling, LFloor, LTop, LBottom, LScale: Integer;
  LTopY, LBottomY, LFracAdjust, LAngle, LTexture, LX: Integer;
  LWall: PGreedRenderWall;
  LTransparent, LRotateRight, LRotateLeft, LRotateUp, LRotateDown, LInvisible, LFlagsBoth: Integer;
  LKind: TGreedSpanKind;
  LHeightPost: Integer;
begin
  LState := FState;
  if (LState.WallType >= 0) and (LState.WallType < Length(LState.WallTranslation)) then
    LState.WallType := LState.WallTranslation[LState.WallType];
  LWall := LState.WallAt(LState.WallType);
  if not Assigned(LWall) then
    Exit;
  LBaseAngle := LState.ViewFineAngle;
  LTransparent := LState.WallFlags and GREED_WALL_TRANSPARENT;
  LFloor := LState.FloorHeight[LState.MapSpot];
  LCeiling := LState.CeilingHeight[LState.MapSpot];
  LFlagsBoth := LState.MapFlags[LState.MapSpot] and (GREED_FL_CEILING + GREED_FL_FLOOR);
  case LState.Side of
    0: // south facing wall
      begin
        LDistance := LState.ViewY - (LState.TileY * GREED_FRACTILEUNIT);
        LTextureAdjust := LState.ViewX;
        LBaseAngle := LBaseAngle + GREED_TAN_ANGLES * 2;
        if LTransparent <> 0 then
          LState.NorthMap[LState.MapSpot] := GREED_TRANS_COLOR
        else
          LState.NorthMap[LState.MapSpot] := GREED_WALL_COLOR;
        if LFlagsBoth <> 0 then
        begin
          if LState.FloorHeight[LState.MapSpot + 1] < LFloor then
            LFloor := LState.FloorHeight[LState.MapSpot + 1];
          if LState.CeilingHeight[LState.MapSpot + 1] > LCeiling then
            LCeiling := LState.CeilingHeight[LState.MapSpot + 1];
        end;
      end;
    1: // west facing wall
      begin
        LDistance := ((LState.TileX + 1) * GREED_FRACTILEUNIT) - LState.ViewX;
        LTextureAdjust := LState.ViewY;
        LBaseAngle := LBaseAngle + GREED_TAN_ANGLES;
        if LTransparent <> 0 then
          LState.WestMap[LState.MapSpot + 1] := GREED_TRANS_COLOR
        else
          LState.WestMap[LState.MapSpot + 1] := GREED_WALL_COLOR;
        if LFlagsBoth <> 0 then
        begin
          if LState.FloorHeight[LState.MapSpot + GREED_MAP_SIZE + 1] < LFloor then
            LFloor := LState.FloorHeight[LState.MapSpot + GREED_MAP_SIZE + 1];
          if LState.CeilingHeight[LState.MapSpot + GREED_MAP_SIZE + 1] > LCeiling then
            LCeiling := LState.CeilingHeight[LState.MapSpot + GREED_MAP_SIZE + 1];
        end;
      end;
    2: // north facing wall
      begin
        LDistance := ((LState.TileY + 1) * GREED_FRACTILEUNIT) - LState.ViewY;
        LTextureAdjust := -LState.ViewX;
        LBaseAngle := LBaseAngle + GREED_TAN_ANGLES * 2;
        if LTransparent <> 0 then
          LState.NorthMap[LState.MapSpot + GREED_MAP_SIZE] := GREED_TRANS_COLOR
        else
          LState.NorthMap[LState.MapSpot + GREED_MAP_SIZE] := GREED_WALL_COLOR;
        if LFlagsBoth <> 0 then
        begin
          if LState.FloorHeight[LState.MapSpot + GREED_MAP_SIZE + 1] < LFloor then
            LFloor := LState.FloorHeight[LState.MapSpot + GREED_MAP_SIZE + 1];
          if LState.CeilingHeight[LState.MapSpot + GREED_MAP_SIZE + 1] > LCeiling then
            LCeiling := LState.CeilingHeight[LState.MapSpot + GREED_MAP_SIZE + 1];
        end;
      end;
    3: // east facing wall
      begin
        LDistance := LState.ViewX - (LState.TileX * GREED_FRACTILEUNIT);
        LTextureAdjust := -LState.ViewY;
        LBaseAngle := LBaseAngle + GREED_TAN_ANGLES;
        if LTransparent <> 0 then
          LState.WestMap[LState.MapSpot] := GREED_TRANS_COLOR
        else
          LState.WestMap[LState.MapSpot] := GREED_WALL_COLOR;
        if LFlagsBoth <> 0 then
        begin
          if LState.FloorHeight[LState.MapSpot + GREED_MAP_SIZE] < LFloor then
            LFloor := LState.FloorHeight[LState.MapSpot + GREED_MAP_SIZE];
          if LState.CeilingHeight[LState.MapSpot + GREED_MAP_SIZE] > LCeiling then
            LCeiling := LState.CeilingHeight[LState.MapSpot + GREED_MAP_SIZE];
        end;
      end;
  else
    Exit;
  end;

  // the floor and ceiling height is the max of the points
  LCeiling := (LCeiling * GREED_FRACUNIT) - LState.ViewZ;
  LFloor := -((LFloor * GREED_FRACUNIT) - LState.ViewZ); // distance below the view
  LHeightPost := LWall^.Height;
  LState.SpLoopValue := PSmallInt(LWall^.Data)^ * 4 * GREED_FRACUNIT - 1;

  // special effects
  if (LState.WallShadow >= 1) and (LState.WallShadow <= 4) then
    SetFixedColormap
  else if (LState.WallShadow >= 5) and (LState.WallShadow <= 8) then
  begin
    if LState.WallCycle = LState.WallShadow - 5 then
      LState.SpColormap := LState.ColorMaps
    else
      LState.SpColormap := LState.LightColormap(LState.MapLight);
  end;

  LRotateLeft := LState.WallFlags and GREED_WALL_LEFT;
  LRotateRight := LState.WallFlags and GREED_WALL_RIGHT;
  LRotateUp := LState.WallFlags and GREED_WALL_UP;
  LRotateDown := LState.WallFlags and GREED_WALL_DOWN;
  LInvisible := LState.WallFlags and GREED_WALL_DAMAGE;

  // step through the individual posts
  for LX := AX1 to AX2 do
  begin
    // first do the z clipping
    LAngle := LBaseAngle + LState.PixelAngle^[LX];
    LAngle := LAngle and (GREED_TAN_ANGLES * 2 - 1);
    LAngleCos := LState.Cosines^[(LAngle - GREED_TAN_ANGLES) and (GREED_TAN_ANGLES * 4 - 1)];
    LPointZ := FM.Divide(LDistance, LAngleCos);
    LPointZ := FM.Mul(LPointZ, LState.PixelCosine^[LX]);
    if LPointZ > GREED_MAX_Z then
      Exit;
    if LPointZ < GREED_MIN_Z then
      Continue;

    // wall special effects
    if LState.WallShadow = 0 then
      LState.SpColormap := LState.LightColormap((LPointZ div GREED_FRACUNIT) + LState.MapLight)
    else if LState.WallShadow = 9 then
      LState.SpColormap := LState.LightColormap((LPointZ div GREED_FRACUNIT) + LState.MapLight + LState.WallFlicker4);

    // calculate the texture post along the wall that was hit
    LTexture := (LTextureAdjust + FM.Mul(LDistance, LState.Tangents^[LAngle])) div GREED_FRACUNIT;
    if LRotateRight <> 0 then
      LTexture := LTexture - LState.WallRotate
    else if LRotateLeft <> 0 then
      LTexture := LTexture + LState.WallRotate
    else if (LX = AX1) and (LX <> 0) then
      LTexture := 0; // fix the incorrect looping problem
    LTexture := LTexture and 63;

    LState.SpSource := LWall^.Posts[LTexture];
    if LTransparent = 0 then
      LState.WallZ[LX] := LPointZ;

    // calculate the size and scale of the post
    LState.SpFracStep := FM.Mul(LPointZ, LState.IScale);
    LScale := LState.SpFracStep;
    if LScale < 1000 then
      Continue;

    LTop := FM.Divide(LCeiling, LScale) + GREED_FRACUNIT;
    LTopY := LState.CenterY - (LTop div GREED_FRACUNIT);
    LFracAdjust := LTop and (GREED_FRACUNIT - 1);
    LState.SpFrac := FM.Mul(LFracAdjust, LState.SpFracStep);

    if LRotateDown <> 0 then
      LState.SpFrac := LState.SpFrac + GREED_FRACUNIT * (63 - LState.WallRotate)
    else if LRotateUp <> 0 then
      LState.SpFrac := LState.SpFrac + GREED_FRACUNIT * LState.WallRotate;

    if LTopY < LState.ScrollMin then
    begin
      LState.SpFrac := LState.SpFrac + (LState.ScrollMin - LTopY) * LScale;
      while LState.SpFrac > LState.SpLoopValue do
        LState.SpFrac := LState.SpFrac - LState.SpLoopValue - 1;
      LTopY := LState.ScrollMin;
    end;
    LBottom := FM.Divide(LFloor, LScale) + GREED_FRACUNIT * 2;
    if LBottom >= (LState.CenterY + LState.ScrollMin) * GREED_FRACUNIT then
      LBottomY := LState.ScrollMax - 1
    else
      LBottomY := LState.CenterY + (LBottom div GREED_FRACUNIT);
    if (LBottomY < LState.ScrollMin) or (LTopY >= LState.ScrollMax) or (LTopY = LBottomY) then
      Continue;

    LState.SpCount := LBottomY - LTopY + 1;
    LState.SpDest := (LBottomY - LState.ScrollMin) * LState.WindowWidth + LX;
    if LTransparent <> 0 then
    begin
      if LInvisible <> 0 then
        LKind := gskInvisibleWall
      else
        LKind := gskTransparentWall;
      LState.PostWallSpan(LPointZ, LX, LKind, LState.SpSource, LState.SpFrac, LState.SpFracStep, LHeightPost);
    end
    else
      ScalePost;
  end;
end;

procedure TGreedWallRenderer.DrawSteps(AX1, AX2: Integer);
var
  LState: TGreedRenderState;
  LBaseAngle, LDistance, LPointZ, LAngleCos, LTextureAdjust, LCeiling1, LCeiling2, LFloor1, LFloor2: Integer;
  LTop, LBottom, LScale, LCClip1, LTopY, LBottomY, LFracAdjust, LAngle, LTexture, LTexture2, LX, LTileMap: Integer;
  LWall1, LWall2: PGreedRenderWall;
  LType1, LType2, LColor: Integer;
  LRotateRight1, LRotateRight2, LRotateLeft1, LRotateLeft2, LRotateUp1, LRotateUp2, LRotateDown1, LRotateDown2: Integer;
  LFloor, LCeiling: Boolean;
  LContinueCeiling: Boolean;
begin
  LState := FState;
  LFloor := False;
  LCeiling := False;
  LDistance := 0;
  // the original leaves these without a value when the floor has a slope; the distance is 0 then and no post is drawn
  LBaseAngle := 0;
  LTextureAdjust := 0;
  LCClip1 := 0;
  LCeiling1 := 0;
  LFloor1 := 0;
  LCeiling2 := 0;
  LFloor2 := 0;
  LWall1 := nil;
  LWall2 := nil;
  LRotateRight1 := 0;
  LRotateLeft1 := 0;
  LRotateUp1 := 0;
  LRotateDown1 := 0;
  LRotateRight2 := 0;
  LRotateLeft2 := 0;
  LRotateUp2 := 0;
  LRotateDown2 := 0;

  if LState.MapFlags[LState.MapSpot] and GREED_FL_FLOOR = 0 then
  begin
    LBaseAngle := LState.ViewFineAngle;
    case LState.Side of
      0:
        begin
          LDistance := LState.ViewY - (LState.TileY * GREED_FRACTILEUNIT);
          LTextureAdjust := LState.ViewX;
          LBaseAngle := LBaseAngle + GREED_TAN_ANGLES * 2;
          LTileMap := LState.MapSpot - GREED_MAP_SIZE;
        end;
      1:
        begin
          LDistance := ((LState.TileX + 1) * GREED_FRACTILEUNIT) - LState.ViewX;
          LTextureAdjust := LState.ViewY;
          LBaseAngle := LBaseAngle + GREED_TAN_ANGLES;
          LTileMap := LState.MapSpot + 1;
        end;
      2:
        begin
          LDistance := ((LState.TileY + 1) * GREED_FRACTILEUNIT) - LState.ViewY;
          LTextureAdjust := -LState.ViewX;
          LBaseAngle := LBaseAngle + GREED_TAN_ANGLES * 2;
          LTileMap := LState.MapSpot + GREED_MAP_SIZE;
        end;
      3:
        begin
          LDistance := LState.ViewX - (LState.TileX * GREED_FRACTILEUNIT);
          LTextureAdjust := -LState.ViewY;
          LBaseAngle := LBaseAngle + GREED_TAN_ANGLES;
          LTileMap := LState.MapSpot - 1;
        end;
    else
      Exit;
    end;
    // the north neighbor of a tile of the first row is before the map (the original reads what is there)
    if LTileMap < 0 then
      LTileMap := 0;
    LCeiling1 := LState.FloorHeight[LTileMap];
    LFloor1 := LState.FloorHeight[LState.MapSpot];
    if LCeiling1 > LFloor1 then
    begin
      if LCeiling1 >= LState.CeilingHeight[LState.MapSpot] then
        LState.WallType := 1; // clip beyond this tile
      LType1 := LState.FloorDef[LTileMap];
      if (LType1 >= 0) and (LType1 < Length(LState.WallTranslation)) then
        LType1 := LState.WallTranslation[LType1]; // global animation
      LWall1 := LState.WallAt(LType1);
      if Assigned(LWall1) then
      begin
        LFloor := True;
        LRotateRight1 := LState.FloorDefFlags[LTileMap] and GREED_WALL_RIGHT;
        LRotateLeft1 := LState.FloorDefFlags[LTileMap] and GREED_WALL_LEFT;
        LRotateUp1 := LState.FloorDefFlags[LTileMap] and GREED_WALL_UP;
        LRotateDown1 := LState.FloorDefFlags[LTileMap] and GREED_WALL_DOWN;
        LCClip1 := LCeiling1;
        LCeiling1 := (LCeiling1 * GREED_FRACUNIT) - LState.ViewZ;
        LFloor1 := -((LFloor1 * GREED_FRACUNIT) - LState.ViewZ); // distance below the view
      end;
    end;
  end;

  // the ceiling step
  LContinueCeiling := True;
  if LState.MapFlags[LState.MapSpot] and GREED_FL_CEILING <> 0 then
  begin
    if not LFloor then
      Exit;
    LContinueCeiling := False;
  end;
  if LContinueCeiling then
  begin
    case LState.Side of
      0: LTileMap := LState.MapSpot - GREED_MAP_SIZE;
      1: LTileMap := LState.MapSpot + 1;
      2: LTileMap := LState.MapSpot + GREED_MAP_SIZE;
      3: LTileMap := LState.MapSpot - 1;
    else
      Exit;
    end;
    if LTileMap < 0 then
      LTileMap := 0;
    LFloor2 := LState.CeilingHeight[LTileMap];
    LCeiling2 := LState.CeilingHeight[LState.MapSpot];
    if LCeiling2 <= LFloor2 then
    begin
      if not LFloor then
        Exit;
    end
    else
    begin
      if LFloor2 <= LState.FloorHeight[LState.MapSpot] then
        LState.WallType := 1; // clip beyond this tile
      if LFloor and (LCClip1 >= LFloor2) then
        LState.WallType := 1;
      LType2 := LState.CeilingDef[LTileMap];
      if (LType2 >= 0) and (LType2 < Length(LState.WallTranslation)) then
        LType2 := LState.WallTranslation[LType2]; // global animation
      LWall2 := LState.WallAt(LType2);
      if Assigned(LWall2) then
      begin
        LCeiling := True;
        LCeiling2 := (LCeiling2 * GREED_FRACUNIT) - LState.ViewZ;
        LFloor2 := -((LFloor2 * GREED_FRACUNIT) - LState.ViewZ); // distance below the view
        LRotateLeft2 := LState.CeilingDefFlags[LTileMap] and GREED_WALL_LEFT;
        LRotateRight2 := LState.CeilingDefFlags[LTileMap] and GREED_WALL_RIGHT;
        LRotateUp2 := LState.CeilingDefFlags[LTileMap] and GREED_WALL_UP;
        LRotateDown2 := LState.CeilingDefFlags[LTileMap] and GREED_WALL_DOWN;
      end
      else if not LFloor then
        Exit;
    end;
  end;

  SetFixedColormap;

  // step through the individual posts
  for LX := AX1 to AX2 do
  begin
    // first do the z clipping
    LAngle := LBaseAngle + LState.PixelAngle^[LX];
    LAngle := LAngle and (GREED_TAN_ANGLES * 2 - 1);
    LAngleCos := LState.Cosines^[(LAngle - GREED_TAN_ANGLES) and (GREED_TAN_ANGLES * 4 - 1)];
    LPointZ := FM.Divide(LDistance, LAngleCos);
    LPointZ := FM.Mul(LPointZ, LState.PixelCosine^[LX]);
    if (LPointZ > GREED_MAX_Z) or (LPointZ < GREED_MIN_Z) then
      Continue;

    // wall special effects
    if LState.WallShadow = 0 then
      LState.SpColormap := LState.LightColormap((LPointZ div GREED_FRACUNIT) + LState.MapLight)
    else if (LState.WallShadow >= 5) and (LState.WallShadow <= 8) then
    begin
      if LState.WallCycle = LState.WallShadow - 5 then
        LState.SpColormap := LState.ColorMaps
      else
        LState.SpColormap := LState.LightColormap((LPointZ div GREED_FRACUNIT) + LState.MapLight);
    end
    else if LState.WallShadow = 9 then
      LState.SpColormap := LState.LightColormap((LPointZ div GREED_FRACUNIT) + LState.MapLight + LState.WallFlicker4);

    LTexture := (LTextureAdjust + FM.Mul(LDistance, LState.Tangents^[LAngle])) div GREED_FRACUNIT;

    LScale := FM.Mul(LPointZ, LState.IScale);
    if LScale < 1000 then
      Continue;
    LState.SpFracStep := LScale;

    if LFloor then
    begin
      LTexture2 := LTexture;
      if LRotateRight1 <> 0 then
        LTexture2 := LTexture2 - LState.WallRotate
      else if LRotateLeft1 <> 0 then
        LTexture2 := LTexture2 + LState.WallRotate
      else if (LX = AX1) and (LX <> 0) then
        LTexture2 := 0; // fix the incorrect looping problem
      LTexture2 := LTexture2 and 63;
      LState.SpSource := LWall1^.Posts[LTexture2];
      LTop := FM.Divide(LCeiling1, LScale);
      LTopY := LState.CenterY - (LTop div GREED_FRACUNIT);
      LFracAdjust := LTop and (GREED_FRACUNIT - 1);
      LState.SpFrac := FM.Mul(LFracAdjust, LState.SpFracStep);

      if LTopY < LState.ScrollMin then
      begin
        LState.SpFrac := LState.SpFrac + (LState.ScrollMin - LTopY) * LScale;
        LState.SpLoopValue := PSmallInt(LWall1^.Data)^ * 4 * GREED_FRACUNIT - 1;
        while LState.SpFrac > LState.SpLoopValue do
          LState.SpFrac := LState.SpFrac - LState.SpLoopValue - 1;
        LTopY := LState.ScrollMin;
      end;
      if LRotateDown1 <> 0 then
        LState.SpFrac := LState.SpFrac + GREED_FRACUNIT * (63 - LState.WallRotate)
      else if LRotateUp1 <> 0 then
        LState.SpFrac := LState.SpFrac + GREED_FRACUNIT * LState.WallRotate;

      LBottom := FM.Divide(LFloor1, LScale) + GREED_FRACUNIT;
      if LBottom >= ((LState.CenterY + LState.ScrollMin) * GREED_FRACUNIT) then
        LBottomY := LState.ScrollMax - 1
      else
        LBottomY := LState.CenterY + (LBottom div GREED_FRACUNIT);
      if not ((LBottomY < LState.ScrollMin) or (LTopY >= LState.ScrollMax)) then
      begin
        LState.SpCount := LBottomY - LTopY + 1;
        LState.SpDest := (LBottomY - LState.ScrollMin) * LState.WindowWidth + LX;
        LState.PostWallSpan(LPointZ, LX, gskStep, LState.SpSource, LState.SpFrac, LState.SpFracStep,
          PSmallInt(LWall1^.Data)^ * 4);
      end;
    end;

    if LCeiling then
    begin
      LTexture2 := LTexture;
      if LRotateRight2 <> 0 then
        LTexture2 := LTexture2 - LState.WallRotate
      else if LRotateLeft2 <> 0 then
        LTexture2 := LTexture2 + LState.WallRotate
      else if (LX = AX1) and (LX <> 0) then
        LTexture2 := 0; // fix the incorrect looping problem
      LTexture2 := LTexture2 and 63;
      LState.SpSource := LWall2^.Posts[LTexture2];
      LTop := FM.Divide(LCeiling2, LScale) + GREED_FRACUNIT;
      LTopY := LState.CenterY - (LTop div GREED_FRACUNIT);
      LFracAdjust := LTop and (GREED_FRACUNIT - 1);
      LState.SpFrac := FM.Mul(LFracAdjust, LState.SpFracStep);

      if LTopY < LState.ScrollMin then
      begin
        LState.SpFrac := LState.SpFrac + (LState.ScrollMin - LTopY) * LScale;
        LState.SpLoopValue := PSmallInt(LWall2^.Data)^ * 4 * GREED_FRACUNIT - 1;
        while LState.SpFrac > LState.SpLoopValue do
          LState.SpFrac := LState.SpFrac - LState.SpLoopValue - 1;
        LTopY := LState.ScrollMin;
      end;
      if LRotateDown2 <> 0 then
        LState.SpFrac := LState.SpFrac + GREED_FRACUNIT * (63 - LState.WallRotate)
      else if LRotateUp2 <> 0 then
        LState.SpFrac := LState.SpFrac + GREED_FRACUNIT * LState.WallRotate;

      LBottom := FM.Divide(LFloor2, LScale) + GREED_FRACUNIT;
      if LBottom >= ((LState.CenterY + LState.ScrollMin) * GREED_FRACUNIT) then
        LBottomY := LState.ScrollMax - 1
      else
        LBottomY := LState.CenterY + (LBottom div GREED_FRACUNIT);
      if (LBottomY < LState.ScrollMin) or (LTopY >= LState.ScrollMax) then
        Continue;
      LState.SpCount := LBottomY - LTopY + 1;
      LState.SpDest := (LBottomY - LState.ScrollMin) * LState.WindowWidth + LX;
      LState.PostWallSpan(LPointZ, LX, gskStep, LState.SpSource, LState.SpFrac, LState.SpFracStep,
        PSmallInt(LWall2^.Data)^ * 4);
    end;
  end;

  if LFloor then
  begin
    if LState.WallType <> 0 then
      LColor := GREED_WALL_COLOR
    else
      LColor := GREED_STEP_COLOR;
    case LState.Side of
      0: LState.NorthMap[LState.MapSpot] := LColor;
      1: LState.WestMap[LState.MapSpot + 1] := LColor;
      2: LState.NorthMap[LState.MapSpot + GREED_MAP_SIZE] := LColor;
      3: LState.WestMap[LState.MapSpot] := LColor;
    end;
  end;
end;

end.
