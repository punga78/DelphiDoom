{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the drawing of the spans of the renderer         }
{  Port of xGreed (Jim Valavanis): DrawSpans, DrawSprite,                       }
{  DrawDoorPost and the post and row loops of r_spans.pas                       }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Render.SpanDrawer;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.Render.State;

type
  /// <summary>
  ///   Sorts the spans of the frame from the farthest to the nearest and draws them into the picture: the rows of the
  ///   floors and ceilings (flat or sloping, with the sky behind the transparent ones), the posts of the doors, the
  ///   steps and the transparent walls, and the sprites column by column. Drawing from the back to the front is how
  ///   the renderer solves what hides what
  /// </summary>
  TGreedSpanDrawer = class
  strict private
    FState: TGreedRenderState;
    // mr_*: the row that is mapped
    FMrCount, FMrXFrac, FMrYFrac, FMrXStep, FMrYStep: Integer;
    FMrDest: PByte;
    FMrColormap: PByte;
    FMrPicture: PByte;
    FPointZ: Integer;
    FSpanX: Integer;
    procedure ScaleMaskedPost;
    procedure ScaleTransPost;
    procedure MapRow;
    procedure DrawDoorPost(ASpan: PGreedSpan);
    procedure DrawSprite(ASpan: PGreedSpan);
    procedure DrawSkyRow(ASpan: PGreedSpan; ACenter, AWidthHalf: Integer; var AX2: Integer; AOverlay: Boolean);
    function RowColormap(ASpan: PGreedSpan): Boolean;
    procedure DrawPendingPost(ASpan: PGreedSpan; AMasked: Boolean);
  public
    /// <summary>Draws with the state of the renderer, that is not owned</summary>
    constructor Create(AState: TGreedRenderState);
    /// <summary>DrawSpans: sorts the list and draws it</summary>
    procedure DrawSpans;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Greed.World.Intf, DelphiDoom.Greed.Types, DelphiDoom.Greed.Actor.Types, DelphiDoom.Greed.FixedMath,
  DelphiDoom.MathCore.FixedMath, DelphiDoom.Greed.Render.SpanSorter, DelphiDoom.Greed.Render.WallRenderer;

type
  FM = TGreedFixedMath;

{ TGreedSpanDrawer }

constructor TGreedSpanDrawer.Create(AState: TGreedRenderState);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  FState := AState;
end;

procedure TGreedSpanDrawer.ScaleMaskedPost;
var
  LState: TGreedRenderState;
  LDest: PByte;
  LColor: Byte;
begin
  LState := FState;
  LState.SpDest := LState.SpDest - LState.WindowWidth * (LState.SpCount - 1); // go to the top
  LDest := LState.Buffer + LState.SpDest;
  while LState.SpCount > 0 do
  begin
    LColor := LState.SpSource[LState.SpFrac div GREED_FRACUNIT];
    if LColor <> 0 then
      LDest^ := LState.SpColormap[LColor];
    Inc(LDest, LState.WindowWidth);
    LState.SpFrac := LState.SpFrac + LState.SpFracStep;
    LState.SpFrac := LState.SpFrac and LState.SpLoopValue;
    Dec(LState.SpCount);
  end;
  LState.SpDest := LDest - LState.Buffer;
end;

procedure TGreedSpanDrawer.ScaleTransPost;
var
  LState: TGreedRenderState;
  LDest: PByte;
  LColor: Byte;
begin
  LState := FState;
  LState.SpDest := LState.SpDest - LState.WindowWidth * (LState.SpCount - 1); // go to the top
  LDest := LState.Buffer + LState.SpDest;
  while LState.SpCount > 0 do
  begin
    Dec(LState.SpCount);
    if LState.SpCount = 0 then
      Break;
    LColor := LState.SpSource[LState.SpFrac div GREED_FRACUNIT];
    if LColor <> 0 then
      LDest^ := LState.Transparency[((LState.SpColormap[LColor] - 1) and 255) * 256 + LDest^];
    Inc(LDest, LState.WindowWidth);
    LState.SpFrac := LState.SpFrac + LState.SpFracStep;
    LState.SpFrac := LState.SpFrac and LState.SpLoopValue;
  end;
  LState.SpDest := LDest - LState.Buffer;
end;

procedure TGreedSpanDrawer.MapRow;
var
  LSpot, LSkipped: Integer;
  LRoom: NativeInt;
begin
  // A row can end past the right side of the view (its end is the column of a vertex of a wider picture): the
  // original goes on in the rows below, which are the bytes that follow in its buffer, and so does this. What
  // would go past the end of the picture is not written, but the texture moves on as if it were
  LSkipped := 0;
  if FMrCount > 0 then
  begin
    LRoom := (FState.Buffer + FState.BufferSize) - FMrDest;
    if LRoom < 0 then
      LRoom := 0;
    if FMrCount > LRoom then
    begin
      LSkipped := FMrCount - Integer(LRoom);
      FMrCount := Integer(LRoom);
    end;
  end;
  if LSkipped > 0 then
  begin
    while FMrCount > 0 do
    begin
      LSpot := (FMrYFrac shr (GREED_FRACBITS - 6)) and (63 * 64) + ((FMrXFrac div GREED_FRACUNIT) and 63);
      FMrDest^ := FMrColormap[FMrPicture[LSpot]];
      Inc(FMrDest);
      FMrXFrac := FMrXFrac + FMrXStep;
      FMrYFrac := FMrYFrac + FMrYStep;
      Dec(FMrCount);
    end;
    Inc(FMrDest, LSkipped);
    FMrXFrac := FMrXFrac + FMrXStep * LSkipped;
    FMrYFrac := FMrYFrac + FMrYStep * LSkipped;
    Exit;
  end;
  while FMrCount > 0 do
  begin
    LSpot := (FMrYFrac shr (GREED_FRACBITS - 6)) and (63 * 64) + ((FMrXFrac div GREED_FRACUNIT) and 63);
    FMrDest^ := FMrColormap[FMrPicture[LSpot]];
    Inc(FMrDest);
    FMrXFrac := FMrXFrac + FMrXStep;
    FMrYFrac := FMrYFrac + FMrYStep;
    Dec(FMrCount);
  end;
end;

procedure TGreedSpanDrawer.DrawDoorPost(ASpan: PGreedSpan);
var
  LState: TGreedRenderState;
  LTop, LBottom, LTopY, LBottomY, LFracAdjust, LScale, LLight: Integer;
begin
  LState := FState;
  LScale := FM.Mul(FPointZ, LState.IScale);
  LState.SpSource := ASpan^.Picture;

  LState.SpColormap := LState.ColorMaps;
  if ASpan^.Shadow = 0 then
  begin
    LLight := (FPointZ div GREED_FRACUNIT) + ASpan^.Light;
    if LLight > GREED_MAX_Z_LIGHT then
      Exit;
    LState.SpColormap := LState.LightColormap(LLight);
  end
  else if ASpan^.Shadow = 1 then
    LState.SpColormap := @LState.ColorMaps[LState.WallGlow * 256]
  else if ASpan^.Shadow = 2 then
    LState.SpColormap := @LState.ColorMaps[LState.WallFlicker1 * 256]
  else if ASpan^.Shadow = 3 then
    LState.SpColormap := @LState.ColorMaps[LState.WallFlicker2 * 256]
  else if ASpan^.Shadow = 4 then
    LState.SpColormap := @LState.ColorMaps[LState.WallFlicker3 * 256]
  else if (ASpan^.Shadow >= 5) and (ASpan^.Shadow <= 8) then
  begin
    if LState.WallCycle = ASpan^.Shadow - 5 then
      LState.SpColormap := LState.ColorMaps
    else
      LState.SpColormap := LState.LightColormap((FPointZ div GREED_FRACUNIT) + ASpan^.Light);
  end
  else if ASpan^.Shadow = 9 then
    LState.SpColormap := LState.LightColormap((FPointZ div GREED_FRACUNIT) + ASpan^.Light + LState.WallFlicker4);

  LState.SpFracStep := FM.Mul(FPointZ, LState.IScale);
  LTop := FM.Divide(ASpan^.Y, LScale);
  LTopY := LTop div GREED_FRACUNIT;
  LFracAdjust := LTop and (GREED_FRACUNIT - 1);
  LState.SpFrac := FM.Mul(LFracAdjust, LState.SpFracStep);
  LTopY := LState.CenterY - LTopY;
  LState.SpLoopValue := 256 * GREED_FRACUNIT - 1;
  if LTopY < LState.ScrollMin then
  begin
    LState.SpFrac := LState.SpFrac + (LState.ScrollMin - LTopY) * LScale;
    while LState.SpFrac > LState.SpLoopValue do
      LState.SpFrac := LState.SpFrac - LState.SpLoopValue - 1;
    LTopY := LState.ScrollMin;
  end;
  LBottom := FM.Divide(ASpan^.YH, LScale);
  if LBottom >= (LState.CenterY + LState.ScrollMin) * GREED_FRACUNIT then
    LBottomY := LState.ScrollMax - 1
  else
    LBottomY := LState.CenterY + (LBottom div GREED_FRACUNIT);
  if (LBottomY <= LState.ScrollMin) or (LTopY >= LState.ScrollMax) then
    Exit;
  LState.SpCount := LBottomY - LTopY + 1;
  LState.SpDest := (LBottomY - LState.ScrollMin) * LState.WindowWidth + FSpanX;

  if ASpan^.Kind = gskMaskedDoor then
    ScaleMaskedPost
  else
    TGreedWallRenderer.ScalePostOf(LState);
end;

procedure TGreedSpanDrawer.DrawSprite(ASpan: PGreedSpan);
var
  LState: TGreedRenderState;
  LLeftX, LScale, LXFrac, LFracStep, LShapeBottom, LTopHeight, LBottomHeight: Integer;
  LPost, LX, LTopY, LBottomY, LLight, LShadow, LBitShift: Integer;
  LValue: Int64;
  LSpecial: TGreedSpecialType;
  LPic, LColumn: PByte;
  LWidth, LColumnOffset: Integer;
begin
  LState := FState;
  // floor shadows
  LSpecial := TGreedSpecialType(ASpan^.Shadow div 256);
  LShadow := ASpan^.Shadow and 255;

  LState.SpColormap := LState.ColorMaps; // st_maxlight
  if LSpecial = gstTransparent then
    LState.SpColormap := LState.ColorMaps
  else if LShadow = 0 then
  begin
    LLight := (FPointZ div GREED_FRACUNIT) + ASpan^.Light;
    if LLight > GREED_MAX_Z_LIGHT then
      Exit;
    LState.SpColormap := LState.LightColormap(LLight);
  end
  else if ASpan^.Shadow = 1 then
    LState.SpColormap := @LState.ColorMaps[LState.WallGlow * 256]
  else if ASpan^.Shadow = 2 then
    LState.SpColormap := @LState.ColorMaps[LState.WallFlicker1 * 256]
  else if ASpan^.Shadow = 3 then
    LState.SpColormap := @LState.ColorMaps[LState.WallFlicker2 * 256]
  else if ASpan^.Shadow = 4 then
    LState.SpColormap := @LState.ColorMaps[LState.WallFlicker3 * 256]
  else if (ASpan^.Shadow >= 5) and (ASpan^.Shadow <= 8) then
  begin
    if LState.WallCycle = ASpan^.Shadow - 5 then
      LState.SpColormap := LState.ColorMaps
    else
      LState.SpColormap := LState.LightColormap((FPointZ div GREED_FRACUNIT) + ASpan^.Light);
  end
  else if LShadow = 9 then
    LState.SpColormap := LState.LightColormap((FPointZ div GREED_FRACUNIT) + ASpan^.Light + LState.WallFlicker4);

  LPic := ASpan^.Picture;
  if not Assigned(LPic) then
    Exit;
  LBitShift := GREED_FRACBITS - ASpan^.Scale;

  LShapeBottom := ASpan^.Y;
  // project the x and height
  LScale := FM.Divide(LState.FScale, FPointZ);
  LFracStep := FM.ShiftLeft(FM.Mul(FPointZ, LState.IScale), ASpan^.Scale);
  LState.SpFracStep := LFracStep;
  LLeftX := ASpan^.X2;
  LLeftX := LLeftX - FM.ShiftLeft(PSmallInt(LPic)^, LBitShift);
  LValue := FM.Mul64(LLeftX, LScale);
  LValue := LValue div GREED_FRACUNIT;
  LX := LState.CenterX + LValue;
  // step through the shape, drawing posts where visible
  LXFrac := 0;
  if LX < 0 then
  begin
    LXFrac := LXFrac - LFracStep * LX;
    LX := 0;
  end;
  LState.SpLoopValue := 256 * GREED_FRACUNIT - 1;
  LWidth := PSmallInt(LPic + 2)^;

  while LX < LState.WindowWidth do
  begin
    LPost := LXFrac div GREED_FRACUNIT;
    if LPost >= LWidth then
      Exit; // shape finished drawing
    LXFrac := LXFrac + LFracStep;
    if (FPointZ >= LState.WallZ[LX]) and ((FPointZ >= LState.WallZ[LX] + GREED_TILE_UNIT) or
      ((LSpecial <> gstNoClip) and (LSpecial <> gstTransparent))) then
    begin
      Inc(LX);
      Continue;
    end;
    // if the offset of the column is zero then there is no data for the post
    LColumnOffset := PSmallInt(LPic + 4 + LPost * 2)^;
    if LColumnOffset = 0 then
    begin
      Inc(LX);
      Continue;
    end;
    LColumn := LPic + LColumnOffset;
    LTopHeight := LShapeBottom + FM.ShiftLeft(LColumn[0], LBitShift);
    LBottomHeight := LShapeBottom + FM.ShiftLeft(LColumn[1], LBitShift);
    Inc(LColumn, 2);

    // scale a post
    LValue := FM.Mul64(LBottomHeight, LScale);
    LValue := LValue div GREED_FRACUNIT;
    LBottomY := LState.CenterY - LValue;
    if LBottomY < LState.ScrollMin then
    begin
      Inc(LX);
      Continue;
    end;
    if LBottomY >= LState.ScrollMax then
      LBottomY := LState.ScrollMax - 1;

    LValue := FM.Mul64(LTopHeight, LScale);
    LValue := LValue div GREED_FRACUNIT;
    LTopY := LState.CenterY - LValue;
    if LTopY < LState.ScrollMin then
    begin
      LState.SpFrac := (LState.ScrollMin - LTopY) * LState.SpFracStep;
      LTopY := LState.ScrollMin;
    end
    else
      LState.SpFrac := 0;

    if LTopY >= LState.ScrollMax then
    begin
      Inc(LX);
      Continue;
    end;

    LState.SpCount := LBottomY - LTopY;
    LState.SpDest := (LBottomY - LState.ScrollMin) * LState.WindowWidth + LX;
    LState.SpSource := LColumn;
    if LSpecial = gstTransparent then
      ScaleTransPost
    else
      ScaleMaskedPost;
    Inc(LX);
  end;
end;

// the part of the sky that shows through a transparent ceiling (AOverlay) or the whole sky row
procedure TGreedSpanDrawer.DrawSkyRow(ASpan: PGreedSpan; ACenter, AWidthHalf: Integer; var AX2: Integer;
  AOverlay: Boolean);
var
  LState: TGreedRenderState;
  LPX, LPY, LH1, LX, LX1, LA, LAFrac1, LCount: Integer;
  LDest, LEnd: PByte;
begin
  LState := FState;
  LPY := ASpan^.Y - LState.ScrollMin;
  LPX := FSpanX;
  LCount := ASpan^.X2 - FSpanX;
  LDest := LState.Buffer + LPY * LState.WindowWidth + LPX;
  // a row past the right side of the view goes on in the rows below; nothing is written past the picture
  LEnd := LState.Buffer + LState.BufferSize;
  if LState.WindowHeight = 400 then
    LPY := ASpan^.Y + 128
  else if LState.WindowHeight = 200 then
    LPY := ASpan^.Y + 64;
  LH1 := (LState.HFrac * LPY) div GREED_FRACUNIT;
  if LH1 <= 0 then
    LH1 := 0
  else if LH1 >= 255 then
    LH1 := 255;
  if LPX <= AWidthHalf then
  begin
    LAFrac1 := LState.AFrac;
    LA := ((GREED_TAN_ANGLES div 2) * GREED_FRACUNIT) + LState.AFrac * (AWidthHalf - LPX);
    while (LPX <= AWidthHalf) and (LCount > 0) do
    begin
      LX := LState.BackTangents^[(LA div GREED_FRACUNIT) and (GREED_TAN_ANGLES * 2 - 1)] * 320 div LState.WindowWidth;
      AX2 := (ACenter - LX + 320 - 257);
      AX2 := AX2 and 255;
      if (LDest < LEnd) and ((not AOverlay) or (LDest^ = 255)) then
        LDest^ := LState.Backdrop[LH1 * 256 + AX2];
      LA := LA - LState.AFrac;
      Inc(LPX);
      Dec(LCount);
      Inc(LDest);
    end;
    LState.AFrac := LAFrac1;
  end;
  if LPX > AWidthHalf then
  begin
    LAFrac1 := LState.AFrac;
    LA := ((GREED_TAN_ANGLES div 2) * GREED_FRACUNIT) + LState.AFrac * (LPX - AWidthHalf);
    while LCount > 0 do
    begin
      LX1 := ACenter + LState.BackTangents^[(LA div GREED_FRACUNIT) and
        (GREED_TAN_ANGLES * 2 - 1)] * 320 div LState.WindowWidth;
      LX1 := LX1 and 255;
      if (LDest < LEnd) and ((not AOverlay) or (LDest^ = 255)) then
        LDest^ := LState.Backdrop[LH1 * 256 + LX1];
      LA := LA + LState.AFrac;
      Dec(LCount);
      Inc(LDest);
    end;
    LState.AFrac := LAFrac1;
  end;
end;

// the color table of a floor or ceiling row; False if the row is too far to be seen
function TGreedSpanDrawer.RowColormap(ASpan: PGreedSpan): Boolean;
var
  LState: TGreedRenderState;
  LLight: Integer;
begin
  LState := FState;
  Result := True;
  if (ASpan^.Shadow = 0) or (not Assigned(ASpan^.Colormap) and (ASpan^.Shadow <> 9)) then
  begin
    LLight := (FPointZ div GREED_FRACUNIT) + ASpan^.Light;
    if LLight > GREED_MAX_Z_LIGHT then
      Exit(False);
    FMrColormap := LState.LightColormap(LLight);
  end
  else if ASpan^.Shadow = 9 then
  begin
    LLight := (FPointZ div GREED_FRACUNIT) + ASpan^.Light + LState.WallFlicker4;
    if LLight > GREED_MAX_Z_LIGHT then
      Exit(False);
    FMrColormap := LState.LightColormap(LLight);
  end
  else
    FMrColormap := ASpan^.Colormap;
end;

// the post of a transparent wall or step that waited in the pending lists
procedure TGreedSpanDrawer.DrawPendingPost(ASpan: PGreedSpan; AMasked: Boolean);
var
  LState: TGreedRenderState;
  LIndex: Integer;
begin
  LState := FState;
  LIndex := ASpan^.X2;
  LState.SpDest := LState.PendingDest[LIndex];
  LState.SpSource := ASpan^.Picture;
  LState.SpColormap := LState.PendingColormap[LIndex];
  LState.SpFrac := ASpan^.Y;
  LState.SpFracStep := ASpan^.YH;
  LState.SpCount := LState.PendingCount[LIndex];
  LState.SpLoopValue := ASpan^.Light * GREED_FRACUNIT - 1;
  if AMasked then
    ScaleMaskedPost
  else
    TGreedWallRenderer.ScalePostOf(LState);
end;

// Spans farther than MAXZ away should not have been entered into the list
procedure TGreedSpanDrawer.DrawSpans;
var
  LState: TGreedRenderState;
  LTagIndex, LSpanNum, LX2, LLastZ, LLen, LZeroCosine, LZeroSine, LZeroXFrac, LZeroYFrac, LXF2, LYF2: Integer;
  LAngle, LPY, LY1, LW, LCenter, LCount: Integer;
  LSpan: PGreedSpan;
  LDest: PByte;
  LColor: Byte;
  LRow: Integer;
begin
  LState := FState;
  // set up backdrop stuff
  LW := LState.WindowWidth div 2;
  LCenter := LState.ViewAngle and 255;

  // set up for drawing
  LState.SpColormap := LState.ColorMaps;
  if LState.NumSpans > 1 then
    TGreedSpanSorter.Sort(LState.SpanTags, LState.NumSpans);

  LAngle := LState.ViewFineAngle + LState.PixelAngle^[0];
  LAngle := LAngle and (GREED_TAN_ANGLES * 4 - 1);
  LZeroCosine := LState.Cosines^[LAngle];
  LZeroSine := LState.Sines^[LAngle];
  // draw from back to front
  LX2 := -1;
  LLastZ := -1;
  LZeroXFrac := 0;
  LZeroYFrac := 0;
  for LTagIndex := 0 to LState.NumSpans - 1 do
  begin
    FPointZ := Integer(LState.SpanTags[LTagIndex].Point);
    LSpanNum := LState.SpanTags[LTagIndex].Span;
    LSpan := @LState.Spans[LSpanNum];
    FSpanX := LState.SpansX[LSpanNum];
    case LSpan^.Kind of
      gskFlat, gskFlatSky:
        begin
          // floor / ceiling span
          if FPointZ <> LLastZ then
          begin
            LLastZ := FPointZ;
            FMrXStep := FM.Mul(FPointZ, LState.XScale);
            FMrYStep := FM.Mul(FPointZ, LState.YScale);
            // calculate starting texture point
            LLen := FM.Divide(FPointZ, LState.PixelCosine^[0]);
            FMrXFrac := LState.ViewX + FM.Mul(LLen, LZeroCosine);
            LZeroXFrac := FMrXFrac;
            FMrYFrac := LState.ViewY - FM.Mul(LLen, LZeroSine);
            LZeroYFrac := FMrYFrac;
            LX2 := 0;
          end;
          if FSpanX <> LX2 then
          begin
            FMrXFrac := LZeroXFrac + FMrXStep * FSpanX;
            FMrYFrac := LZeroYFrac + FMrYStep * FSpanX;
          end;

          // floor shadows
          if not RowColormap(LSpan) then
            Continue;

          LY1 := LSpan^.Y - LState.ScrollMin;
          if (LY1 >= GREED_RENDER_MAX_HEIGHT) or (LY1 < 0) then
            Continue;

          FMrDest := LState.Buffer + LY1 * LState.WindowWidth + FSpanX;
          FMrPicture := LSpan^.Picture;
          LX2 := LSpan^.X2;

          if (LX2 > GREED_RENDER_MAX_WIDTH) or (LX2 < 0) then
            Continue;

          FMrCount := LX2 - FSpanX;
          MapRow;

          if LSpan^.Kind = gskFlatSky then
            DrawSkyRow(LSpan, LCenter, LW, LX2, True);
        end;

      gskSky:
        begin
          LPY := LSpan^.Y - LState.ScrollMin;
          if (LPY >= GREED_RENDER_MAX_HEIGHT) or (LPY < 0) then
            Continue;
          if (LSpan^.X2 > GREED_RENDER_MAX_WIDTH) or (LSpan^.X2 < 0) then
            Continue;
          DrawSkyRow(LSpan, LCenter, LW, LX2, False);
        end;

      gskStep:
        DrawPendingPost(LSpan, False);

      gskShape:
        DrawSprite(LSpan);

      gskSlope, gskSlopeSky:
        begin
          // sloping floor / ceiling span
          LLastZ := -1; // we are going to get out of order here, so
          if not RowColormap(LSpan) then
            Continue;

          LX2 := LSpan^.X2;
          LY1 := LSpan^.Y - LState.ScrollMin;

          if (LY1 >= GREED_RENDER_MAX_HEIGHT) or (LY1 < 0) then
            Continue;
          if (LX2 > GREED_RENDER_MAX_WIDTH) or (LX2 < 0) then
            Continue;

          FMrDest := LState.Buffer + LY1 * LState.WindowWidth + FSpanX;
          FMrPicture := LSpan^.Picture;
          FMrCount := LX2 - FSpanX;
          // calculate starting texture point
          LLen := FM.Divide(FPointZ, LState.PixelCosine^[FSpanX]);
          LAngle := LState.ViewFineAngle + LState.PixelAngle^[FSpanX];
          LAngle := LAngle and (GREED_TAN_ANGLES * 4 - 1);
          FMrXFrac := LState.ViewX + FM.Mul(LLen, LState.Cosines^[LAngle]);
          FMrYFrac := LState.ViewY - FM.Mul(LLen, LState.Sines^[LAngle]);
          // calculate ending texture point (yh is pointz2 for the ending point)
          LLen := FM.Divide(LSpan^.YH, LState.PixelCosine^[LX2]);
          LAngle := LState.ViewFineAngle + LState.PixelAngle^[LX2];
          LAngle := LAngle and (GREED_TAN_ANGLES * 4 - 1);
          LXF2 := LState.ViewX + FM.Mul(LLen, LState.Cosines^[LAngle]);
          LYF2 := LState.ViewY - FM.Mul(LLen, LState.Sines^[LAngle]);
          if FMrCount = 0 then
            Continue; // the original divides by zero here
          FMrXStep := (LXF2 - FMrXFrac) div FMrCount;
          FMrYStep := (LYF2 - FMrYFrac) div FMrCount;
          MapRow;

          if LSpan^.Kind = gskSlopeSky then
            DrawSkyRow(LSpan, LCenter, LW, LX2, True);
        end;

      gskDoor, gskMaskedDoor:
        DrawDoorPost(LSpan);

      gskTransparentWall:
        DrawPendingPost(LSpan, True);

      gskInvisibleWall:
        begin
          LRow := LSpan^.X2;
          LState.SpDest := LState.PendingDest[LRow];
          LState.SpSource := LSpan^.Picture;
          LState.SpColormap := LState.PendingColormap[LRow];
          LState.SpFrac := LSpan^.Y;
          LState.SpFracStep := LSpan^.YH;
          LState.SpCount := LState.PendingCount[LRow];
          LState.SpLoopValue := LSpan^.Light * GREED_FRACUNIT - 1;
          LState.SpDest := LState.SpDest - LState.WindowWidth * (LState.SpCount - 1); // go to the top
          LDest := LState.Buffer + LState.SpDest;
          LCount := LState.SpCount;
          while LCount > 0 do
          begin
            Dec(LCount);
            LColor := LState.SpSource[LState.SpFrac div GREED_FRACUNIT];
            if LColor <> 0 then
              LDest^ := LState.Transparency[((LState.SpColormap[LColor] - 1) and 255) * 256 + LDest^];
            Inc(LDest, LState.WindowWidth);
            LState.SpFrac := LState.SpFrac + LState.SpFracStep;
            LState.SpFrac := LState.SpFrac and LState.SpLoopValue;
          end;
          LState.SpCount := 0;
          LState.SpDest := LDest - LState.Buffer;
        end;
    end;
  end;
end;

end.
