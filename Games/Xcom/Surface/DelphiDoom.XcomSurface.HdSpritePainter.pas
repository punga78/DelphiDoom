{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the sprites of the HD pack laid over a   }
{  picture of 8 bits in the order of its blits (issue 217)                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.HdSpritePainter;

{$I DelphiDoom.XcomSurface.inc}

// the key of the table of the placements is a hash: its products wrap on purpose
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.HdImage,
  DelphiDoom.XcomSurface.HdSpriteIndex;

type
  /// <summary>
  ///   Makes, next to a picture of 8 bits drawn by blits (the map of the battle), the same picture where the sprites
  ///   of the HD pack are: Scale pixels of the screen for each pixel of the picture, $FFRRGGBB where a sprite of the
  ///   pack is seen and 0 elsewhere, ready to be laid over the frame (IXcomTintLayers of the composer). The picture
  ///   of 8 bits is not touched.
  ///   The owner of the picture brackets every blit of a sprite that has a picture in the pack with BeginSprite and
  ///   EndSprite; EndFrame works out what is seen:
  ///   (1) a sprite of the pack is drawn only on the pixels its sprite of 8 bits covers (the shape of the game);
  ///   (2) its colors are darkened as the game darkened that pixel: the light of the palette color drawn over the
  ///   light of the color of the sprite (the ramps of the palette, pixel by pixel);
  ///   (3) what it covers is the color of the pixel before the blit, or the sprite of the pack drawn there before
  ///   when nothing else was drawn in between;
  ///   (4) a pixel that something drawn later changed (a unit, a sprite without a picture in the pack, a particle)
  ///   shows the picture of 8 bits. Limit: a pixel covered later by the same index is taken for not covered.
  ///   EndFrame works out again only the pixels of the picture where something differs from the frame before (a
  ///   placement, the picture of 8 bits): a picture that does not move costs the comparison only, a bubble that rises
  ///   the pixels of the sprites under it. Every pixel depends only on the placements that cover it, in order.
  ///   When the owner says where the camera put the picture (SetOrigin) and the camera moved, the tints of the frame
  ///   before are moved with it and a placement is compared with the one of the frame before at the same place of the
  ///   map: only the bands the camera uncovered and what really changed are worked out again. A pixel is painted only
  ///   from the last sprite that hides what is under it (no sprite of the pack seen through it, or all the pixels of
  ///   its picture there opaque): the sprites under it would be painted and covered
  /// </summary>
  TXcomHdSpritePainter = class
  strict private
    const
      OPAQUE = $FF000000;
      FULL_LIGHT = 256;
      EMPTY_SLOT = -1;
    type
      TPlacement = record
        Image: TXcomHdImage;
        Sprite: TXcomSurface;
        X: Integer;
        Y: Integer;
        Left: Integer;
        Top: Integer;
        Right: Integer;
        Bottom: Integer;
        Before: TBytes;
        After: TBytes;
      end;
      PPlacement = ^TPlacement;
    var
      FIndex: TXcomHdSpriteIndex;
      FWidth: Integer;
      FHeight: Integer;
      FScale: Integer;
      FColors: array[0..255] of Cardinal;
      FPlacements: TArray<TPlacement>;
      FCount: Integer;
      FOpen: Boolean;
      FTints: TArray<Cardinal>;
      FOwners: TArray<Integer>;
      FVersion: Integer;
      FReady: Boolean;
      FVisible: Boolean;
      /// <summary>How many pixels of the picture show a sprite of the pack</summary>
      FSeenCount: Integer;
      /// <summary>What the last frame was made from: its placements, its picture, its palette</summary>
      FLast: TArray<TPlacement>;
      FLastCount: Integer;
      FLastSurface: TBytes;
      FLastColors: array[0..255] of Cardinal;
      /// <summary>Where the camera put the picture of this frame and of the last one</summary>
      FOriginX: Integer;
      FOriginY: Integer;
      FLastOriginX: Integer;
      FLastOriginY: Integer;
      /// <summary>The pixels of the picture to work out again (not 0), the box that holds them, and on every row
      /// the columns that hold them</summary>
      FDirty: TBytes;
      FDirtyLeft: Integer;
      FDirtyTop: Integer;
      FDirtyRight: Integer;
      FDirtyBottom: Integer;
      FRowLeft: TArray<Integer>;
      FRowRight: TArray<Integer>;
      /// <summary>For every placement of the last frame, the one of this frame that is the same moved with the
      /// camera, or NO_OWNER</summary>
      FCurrentOfLast: TArray<Integer>;
      /// <summary>The placements of the last frame by sprite and place (open addressing)</summary>
      FSlots: TArray<Integer>;
      /// <summary>
      ///   For every pixel to work out again: the last placement that covers it while the placements are walked the
      ///   first time, and the lowest one whose colors can still be seen (the ones under it are covered whole)
      /// </summary>
      FChain: TArray<Integer>;
      FStart: TArray<Integer>;
    class procedure CopyRect(ASurface: TXcomSurface; const APlacement: TPlacement; var ATarget: TBytes); static;
    class procedure ShiftBlock(ABase: PByte; AElementSize, AWidth, AHeight, AShiftX, AShiftY: Integer;
      AFill: Byte); static;
    class function Mix(AUnder, AColor, AAlpha: Cardinal): Cardinal; static; inline;
    class function Light(AColor: Cardinal): Cardinal; static; inline;
    class function Darken(AColor, AFactor: Cardinal): Cardinal; static; inline;
    class function SlotOf(ASprite: TXcomSurface; AX, AY, AMask: Integer): Integer; static; inline;
    class function SamePlacement(const ACurrent, ALast: TPlacement; AShiftX, AShiftY: Integer): Boolean; static;
    procedure MarkDirty(ALeft, ATop, ARight, ABottom: Integer);
    procedure Scroll(AShiftX, AShiftY: Integer);
    function MatchPlacements(AShiftX, AShiftY: Integer): Boolean;
    procedure RenumberOwners;
    function FindDirty(ASurface: TXcomSurface; AShiftX, AShiftY: Integer): Boolean;
    procedure ClearDirty;
    procedure FindStart(AIndex: Integer);
    procedure Paint(AIndex: Integer);
    procedure KeepSeen(ASurface: TXcomSurface);
  public
    /// <summary>A painter that finds the pictures of the frames in AIndex (not owned, not nil)</summary>
    constructor Create(AIndex: TXcomHdSpriteIndex);
    /// <summary>
    ///   Before the picture is drawn: its size, the scale of the screen (below 2 nothing is done) and the palette
    ///   the frame is going to be composed with
    /// </summary>
    procedure BeginFrame(AWidth, AHeight, AScale: Integer; const APalette: array of TXcomColor);
    /// <summary>
    ///   Where the camera puts the picture of this frame (the offset of the map on the picture). Only a hint: when
    ///   it moved by (dx, dy) the tints of the frame before are moved by as much before they are compared, and the
    ///   result is the same as without it
    /// </summary>
    procedure SetOrigin(AX, AY: Integer);
    /// <summary>The picture of a frame at the scale of this frame, or nil (no picture in the pack, or scale below 2)</summary>
    function Find(ASprite: TXcomSurface): TXcomHdImage;
    /// <summary>Right before the blit of ASprite at AX, AY on ASurface (the picture); AHalf: only its right half</summary>
    procedure BeginSprite(AImage: TXcomHdImage; ASprite, ASurface: TXcomSurface; AX, AY: Integer; AHalf: Boolean);
    /// <summary>Right after that blit</summary>
    procedure EndSprite(ASurface: TXcomSurface);
    /// <summary>
    ///   After the picture is drawn: works out Tints. True when a sprite of the pack is seen (Tints is worth laying
    ///   over the frame)
    /// </summary>
    function EndFrame(ASurface: TXcomSurface): Boolean;
    /// <summary>The scale of the frame</summary>
    property Scale: Integer read FScale;
    /// <summary>Width x Scale by Height x Scale pixels, $FFRRGGBB where a sprite of the pack is seen, 0 elsewhere</summary>
    property Tints: TArray<Cardinal> read FTints;
    /// <summary>Changes whenever Tints does</summary>
    property Version: Integer read FVersion;
    /// <summary>How many sprites of the pack the last frame drew</summary>
    property Count: Integer read FCount;
  end;

implementation

const
  NO_OWNER = -1;

constructor TXcomHdSpritePainter.Create(AIndex: TXcomHdSpriteIndex);
begin
  inherited Create;
  if not Assigned(AIndex) then
    raise EArgumentNilException.Create('AIndex');
  FIndex := AIndex;
end;

procedure TXcomHdSpritePainter.BeginFrame(AWidth, AHeight, AScale: Integer; const APalette: array of TXcomColor);
var
  LIndex: Integer;
begin
  FWidth := AWidth;
  FHeight := AHeight;
  FScale := AScale;
  FCount := 0;
  FOpen := False;
  for LIndex := 0 to 255 do
    if LIndex <= High(APalette) then
      FColors[LIndex] := OPAQUE or (Cardinal(APalette[LIndex].Red) shl 16) or (Cardinal(APalette[LIndex].Green) shl 8)
        or Cardinal(APalette[LIndex].Blue)
    else
      FColors[LIndex] := OPAQUE;
end;

procedure TXcomHdSpritePainter.SetOrigin(AX, AY: Integer);
begin
  FOriginX := AX;
  FOriginY := AY;
end;

function TXcomHdSpritePainter.Find(ASprite: TXcomSurface): TXcomHdImage;
begin
  if (FScale < 2) or (not Assigned(ASprite)) then
    Exit(nil);
  Result := FIndex.Find(ASprite, FScale);
end;

class procedure TXcomHdSpritePainter.CopyRect(ASurface: TXcomSurface; const APlacement: TPlacement;
  var ATarget: TBytes);
var
  LRow: Integer;
  LWidth: Integer;
  LPixels: TBytes;
begin
  LWidth := APlacement.Right - APlacement.Left;
  SetLength(ATarget, LWidth * (APlacement.Bottom - APlacement.Top));
  LPixels := ASurface.Pixels;
  for LRow := APlacement.Top to APlacement.Bottom - 1 do
    Move(LPixels[LRow * ASurface.Width + APlacement.Left], ATarget[(LRow - APlacement.Top) * LWidth], LWidth);
end;

class procedure TXcomHdSpritePainter.ShiftBlock(ABase: PByte; AElementSize, AWidth, AHeight, AShiftX, AShiftY: Integer;
  AFill: Byte);
var
  LRow: Integer;
  LRowBytes: NativeInt;
  LFrom: NativeInt;
  LTo: NativeInt;
  LBytes: NativeInt;
begin
  // the element at (x, y) goes to (x + AShiftX, y + AShiftY); what nothing comes to takes AFill in every byte
  LRowBytes := NativeInt(AWidth) * AElementSize;
  LBytes := NativeInt(AWidth - Abs(AShiftX)) * AElementSize;
  if AShiftX >= 0 then
  begin
    LFrom := 0;
    LTo := NativeInt(AShiftX) * AElementSize;
  end
  else
  begin
    LFrom := NativeInt(-AShiftX) * AElementSize;
    LTo := 0;
  end;
  // the rows are taken in the order that reads a row before it is written
  if AShiftY >= 0 then
  begin
    for LRow := AHeight - 1 downto AShiftY do
      Move((ABase + NativeInt(LRow - AShiftY) * LRowBytes + LFrom)^, (ABase + NativeInt(LRow) * LRowBytes + LTo)^,
        LBytes);
    FillChar(ABase^, NativeInt(AShiftY) * LRowBytes, AFill);
  end
  else
  begin
    for LRow := 0 to AHeight - 1 + AShiftY do
      Move((ABase + NativeInt(LRow - AShiftY) * LRowBytes + LFrom)^, (ABase + NativeInt(LRow) * LRowBytes + LTo)^,
        LBytes);
    FillChar((ABase + NativeInt(AHeight + AShiftY) * LRowBytes)^, NativeInt(-AShiftY) * LRowBytes, AFill);
  end;
  if AShiftX > 0 then
    for LRow := 0 to AHeight - 1 do
      FillChar((ABase + NativeInt(LRow) * LRowBytes)^, LTo, AFill)
  else if AShiftX < 0 then
    for LRow := 0 to AHeight - 1 do
      FillChar((ABase + NativeInt(LRow) * LRowBytes + LBytes)^, LFrom, AFill);
end;

procedure TXcomHdSpritePainter.BeginSprite(AImage: TXcomHdImage; ASprite, ASurface: TXcomSurface; AX, AY: Integer;
  AHalf: Boolean);
var
  LLeft: Integer;
begin
  FOpen := False;
  if (not Assigned(AImage)) or (not Assigned(ASprite)) or (not Assigned(ASurface)) or (AImage.Scale <> FScale)
    or (ASurface.Width <> FWidth) or (ASurface.Height <> FHeight) then
    Exit;
  if FCount = Length(FPlacements) then
    SetLength(FPlacements, FCount + 64);
  LLeft := AX;
  if AHalf then
    Inc(LLeft, ASprite.Width div 2);
  FPlacements[FCount].Image := AImage;
  FPlacements[FCount].Sprite := ASprite;
  FPlacements[FCount].X := AX;
  FPlacements[FCount].Y := AY;
  if LLeft < 0 then
    LLeft := 0;
  FPlacements[FCount].Left := LLeft;
  if AY < 0 then
    FPlacements[FCount].Top := 0
  else
    FPlacements[FCount].Top := AY;
  if AX + ASprite.Width > FWidth then
    FPlacements[FCount].Right := FWidth
  else
    FPlacements[FCount].Right := AX + ASprite.Width;
  if AY + ASprite.Height > FHeight then
    FPlacements[FCount].Bottom := FHeight
  else
    FPlacements[FCount].Bottom := AY + ASprite.Height;
  // a sprite all out of the picture leaves nothing
  if (FPlacements[FCount].Right <= FPlacements[FCount].Left)
    or (FPlacements[FCount].Bottom <= FPlacements[FCount].Top) then
    Exit;
  CopyRect(ASurface, FPlacements[FCount], FPlacements[FCount].Before);
  FOpen := True;
end;

procedure TXcomHdSpritePainter.EndSprite(ASurface: TXcomSurface);
begin
  if not FOpen then
    Exit;
  FOpen := False;
  CopyRect(ASurface, FPlacements[FCount], FPlacements[FCount].After);
  Inc(FCount);
end;

class function TXcomHdSpritePainter.Mix(AUnder, AColor, AAlpha: Cardinal): Cardinal;
var
  LRest: Cardinal;
begin
  if AAlpha = 0 then
    Exit(AUnder or OPAQUE);
  if AAlpha >= 255 then
    Exit(AColor or OPAQUE);
  LRest := 255 - AAlpha;
  Result := OPAQUE
    or (((((AColor shr 16) and $FF) * AAlpha + ((AUnder shr 16) and $FF) * LRest + 127) div 255) shl 16)
    or (((((AColor shr 8) and $FF) * AAlpha + ((AUnder shr 8) and $FF) * LRest + 127) div 255) shl 8)
    or (((AColor and $FF) * AAlpha + (AUnder and $FF) * LRest + 127) div 255);
end;

class function TXcomHdSpritePainter.Light(AColor: Cardinal): Cardinal;
begin
  Result := ((AColor shr 16) and $FF) * 77 + ((AColor shr 8) and $FF) * 150 + (AColor and $FF) * 29;
end;

class function TXcomHdSpritePainter.Darken(AColor, AFactor: Cardinal): Cardinal;
begin
  if AFactor >= FULL_LIGHT then
    Exit(AColor and $FFFFFF);
  // each channel (c x f + 128) div 256, red and blue in one product: c x f + 128 stays under 65536, no carry
  Result := ((((AColor and $FF00FF) * AFactor + $800080) shr 8) and $FF00FF)
    or ((((AColor and $FF00) * AFactor + $8000) shr 8) and $FF00);
end;

class function TXcomHdSpritePainter.SlotOf(ASprite: TXcomSurface; AX, AY, AMask: Integer): Integer;
var
  LHash: Cardinal;
begin
  LHash := Cardinal(NativeUInt(ASprite) shr 4) * Cardinal($9E3779B1) + Cardinal(AX) * Cardinal($9DCB)
    + Cardinal(AY) * Cardinal($85EBCA6B);
  LHash := LHash xor (LHash shr 15);
  Result := Integer(LHash and Cardinal(AMask));
end;

class function TXcomHdSpritePainter.SamePlacement(const ACurrent, ALast: TPlacement;
  AShiftX, AShiftY: Integer): Boolean;
begin
  // the same sprite at the same place of the map, cut the same way by the edges, over the same pixels
  Result := (ACurrent.Image = ALast.Image) and (ACurrent.Image.Id = ALast.Image.Id)
    and (ACurrent.Sprite = ALast.Sprite) and (ACurrent.X - AShiftX = ALast.X) and (ACurrent.Y - AShiftY = ALast.Y)
    and (ACurrent.Left - AShiftX = ALast.Left) and (ACurrent.Top - AShiftY = ALast.Top)
    and (ACurrent.Right - AShiftX = ALast.Right) and (ACurrent.Bottom - AShiftY = ALast.Bottom)
    and (Length(ACurrent.Before) = Length(ALast.Before))
    and CompareMem(Pointer(ACurrent.Before), Pointer(ALast.Before), Length(ACurrent.Before))
    and CompareMem(Pointer(ACurrent.After), Pointer(ALast.After), Length(ACurrent.After));
end;

procedure TXcomHdSpritePainter.MarkDirty(ALeft, ATop, ARight, ABottom: Integer);
var
  LY: Integer;
begin
  if ALeft < 0 then
    ALeft := 0;
  if ATop < 0 then
    ATop := 0;
  if ARight > FWidth then
    ARight := FWidth;
  if ABottom > FHeight then
    ABottom := FHeight;
  if (ARight <= ALeft) or (ABottom <= ATop) then
    Exit;
  for LY := ATop to ABottom - 1 do
  begin
    FillChar(FDirty[LY * FWidth + ALeft], ARight - ALeft, 1);
    if ALeft < FRowLeft[LY] then
      FRowLeft[LY] := ALeft;
    if ARight > FRowRight[LY] then
      FRowRight[LY] := ARight;
  end;
  if ALeft < FDirtyLeft then
    FDirtyLeft := ALeft;
  if ATop < FDirtyTop then
    FDirtyTop := ATop;
  if ARight > FDirtyRight then
    FDirtyRight := ARight;
  if ABottom > FDirtyBottom then
    FDirtyBottom := ABottom;
end;

procedure TXcomHdSpritePainter.Scroll(AShiftX, AShiftY: Integer);
begin
  // the tints, their owners and the picture of the frame before go where the camera took them; the bands the
  // camera uncovered have no owner and no tint (FindDirty works them out again)
  ShiftBlock(PByte(@FTints[0]), SizeOf(Cardinal), FWidth * FScale, FHeight * FScale, AShiftX * FScale,
    AShiftY * FScale, 0);
  ShiftBlock(PByte(@FOwners[0]), SizeOf(Integer), FWidth, FHeight, AShiftX, AShiftY, $FF);
  ShiftBlock(PByte(@FLastSurface[0]), SizeOf(Byte), FWidth, FHeight, AShiftX, AShiftY, 0);
end;

function TXcomHdSpritePainter.MatchPlacements(AShiftX, AShiftY: Integer): Boolean;
var
  LSize: Integer;
  LMask: Integer;
  LIndex: Integer;
  LLast: Integer;
  LSlot: Integer;
  LFound: Integer;
  LPrevious: Integer;
begin
  // every placement of this frame is looked for among those of the last one at the same place of the map; the
  // pairs found keep their order, so that a pixel covered by pairs only is covered in the same order as before.
  // What has no pair is worked out again where it is now and where it was. True: every placement is the one of
  // the last frame with the same number
  if Length(FCurrentOfLast) < FLastCount then
    SetLength(FCurrentOfLast, FLastCount);
  for LLast := 0 to FLastCount - 1 do
    FCurrentOfLast[LLast] := NO_OWNER;
  LSize := 64;
  while LSize < 2 * FLastCount do
    LSize := LSize * 2;
  if Length(FSlots) <> LSize then
    SetLength(FSlots, LSize);
  FillChar(FSlots[0], LSize * SizeOf(Integer), $FF);
  LMask := LSize - 1;
  for LLast := 0 to FLastCount - 1 do
  begin
    LSlot := SlotOf(FLast[LLast].Sprite, FLast[LLast].X + AShiftX, FLast[LLast].Y + AShiftY, LMask);
    while FSlots[LSlot] <> EMPTY_SLOT do
      LSlot := (LSlot + 1) and LMask;
    FSlots[LSlot] := LLast;
  end;
  Result := (FCount = FLastCount) and (AShiftX = 0) and (AShiftY = 0);
  LPrevious := NO_OWNER;
  for LIndex := 0 to FCount - 1 do
  begin
    LFound := NO_OWNER;
    LSlot := SlotOf(FPlacements[LIndex].Sprite, FPlacements[LIndex].X, FPlacements[LIndex].Y, LMask);
    while FSlots[LSlot] <> EMPTY_SLOT do
    begin
      LLast := FSlots[LSlot];
      if (LLast > LPrevious) and (FCurrentOfLast[LLast] = NO_OWNER)
        and SamePlacement(FPlacements[LIndex], FLast[LLast], AShiftX, AShiftY) then
      begin
        LFound := LLast;
        Break;
      end;
      LSlot := (LSlot + 1) and LMask;
    end;
    if LFound = NO_OWNER then
    begin
      Result := False;
      MarkDirty(FPlacements[LIndex].Left, FPlacements[LIndex].Top, FPlacements[LIndex].Right,
        FPlacements[LIndex].Bottom);
    end
    else
    begin
      FCurrentOfLast[LFound] := LIndex;
      LPrevious := LFound;
      if LFound <> LIndex then
        Result := False;
    end;
  end;
  for LLast := 0 to FLastCount - 1 do
    if FCurrentOfLast[LLast] = NO_OWNER then
    begin
      Result := False;
      MarkDirty(FLast[LLast].Left + AShiftX, FLast[LLast].Top + AShiftY, FLast[LLast].Right + AShiftX,
        FLast[LLast].Bottom + AShiftY);
    end;
end;

procedure TXcomHdSpritePainter.RenumberOwners;
var
  LCell: Integer;
  LOwner: Integer;
begin
  // the owners are numbers of the placements of the last frame: they become those of this frame (a placement
  // without a pair has none, its pixels are worked out again); FSeenCount counts the pixels with an owner
  FSeenCount := 0;
  for LCell := 0 to High(FOwners) do
  begin
    LOwner := FOwners[LCell];
    if LOwner = NO_OWNER then
      Continue;
    LOwner := FCurrentOfLast[LOwner];
    FOwners[LCell] := LOwner;
    if LOwner <> NO_OWNER then
      Inc(FSeenCount);
  end;
end;

function TXcomHdSpritePainter.FindDirty(ASurface: TXcomSurface; AShiftX, AShiftY: Integer): Boolean;
var
  LPixels: TBytes;
  LCell: Integer;
  LRow: Integer;
begin
  FillChar(FDirty[0], Length(FDirty), 0);
  for LRow := 0 to FHeight - 1 do
  begin
    FRowLeft[LRow] := FWidth;
    FRowRight[LRow] := 0;
  end;
  FDirtyLeft := FWidth;
  FDirtyTop := FHeight;
  FDirtyRight := 0;
  FDirtyBottom := 0;
  // the bands the camera uncovered
  if AShiftX > 0 then
    MarkDirty(0, 0, AShiftX, FHeight)
  else if AShiftX < 0 then
    MarkDirty(FWidth + AShiftX, 0, FWidth, FHeight);
  if AShiftY > 0 then
    MarkDirty(0, 0, FWidth, AShiftY)
  else if AShiftY < 0 then
    MarkDirty(0, FHeight + AShiftY, FWidth, FHeight);
  // the placements that changed, where they are now and where they were
  if (not MatchPlacements(AShiftX, AShiftY)) or (AShiftX <> 0) or (AShiftY <> 0) then
    RenumberOwners;
  // and the pixels of the picture that changed: what covers a sprite of the pack decides what is seen
  LPixels := ASurface.Pixels;
  if not CompareMem(Pointer(LPixels), Pointer(FLastSurface), Length(LPixels)) then
    for LCell := 0 to High(LPixels) do
      if LPixels[LCell] <> FLastSurface[LCell] then
        MarkDirty(LCell mod FWidth, LCell div FWidth, LCell mod FWidth + 1, LCell div FWidth + 1);
  Result := FDirtyRight > FDirtyLeft;
end;

procedure TXcomHdSpritePainter.ClearDirty;
var
  LX: Integer;
  LY: Integer;
  LSubY: Integer;
  LTintWidth: Integer;
begin
  LTintWidth := FWidth * FScale;
  for LY := FDirtyTop to FDirtyBottom - 1 do
    for LX := FRowLeft[LY] to FRowRight[LY] - 1 do
    begin
      if FDirty[LY * FWidth + LX] = 0 then
        Continue;
      // after KeepSeen a pixel with an owner is one that shows its sprite
      if FOwners[LY * FWidth + LX] <> NO_OWNER then
        Dec(FSeenCount);
      FOwners[LY * FWidth + LX] := NO_OWNER;
      FChain[LY * FWidth + LX] := NO_OWNER;
      FStart[LY * FWidth + LX] := 0;
      for LSubY := 0 to FScale - 1 do
        FillChar(FTints[(LY * FScale + LSubY) * LTintWidth + LX * FScale], FScale * SizeOf(Cardinal), 0);
    end;
end;

procedure TXcomHdSpritePainter.FindStart(AIndex: Integer);
var
  LPlacement: PPlacement;
  LOther: PPlacement;
  LX: Integer;
  LY: Integer;
  LTop: Integer;
  LBottom: Integer;
  LRowLeft: Integer;
  LRowRight: Integer;
  LCell: Integer;
  LWidth: Integer;
  LOwner: Integer;
  LBefore: Byte;
  LUnderHd: Boolean;
  LCellsWide: Integer;
  LSprite: TBytes;
  LOpaque: TBytes;
begin
  // the same walk as Paint without the colors: a placement covers whole what is under it where it does not show it
  // through (nothing of the pack under it, rule 3) or where the pixels of its picture are all opaque; Paint starts
  // from the last one that does
  LPlacement := @FPlacements[AIndex];
  LTop := LPlacement.Top;
  if LTop < FDirtyTop then
    LTop := FDirtyTop;
  LBottom := LPlacement.Bottom;
  if LBottom > FDirtyBottom then
    LBottom := FDirtyBottom;
  LWidth := LPlacement.Right - LPlacement.Left;
  LCellsWide := LPlacement.Image.Width div FScale;
  LSprite := LPlacement.Sprite.Pixels;
  LOpaque := LPlacement.Image.OpaqueCells;
  for LY := LTop to LBottom - 1 do
  begin
    LRowLeft := LPlacement.Left;
    if LRowLeft < FRowLeft[LY] then
      LRowLeft := FRowLeft[LY];
    LRowRight := LPlacement.Right;
    if LRowRight > FRowRight[LY] then
      LRowRight := FRowRight[LY];
    for LX := LRowLeft to LRowRight - 1 do
    begin
      LCell := LY * FWidth + LX;
      if (FDirty[LCell] = 0) or (LSprite[(LY - LPlacement.Y) * LPlacement.Sprite.Width + LX - LPlacement.X] = 0) then
        Continue;
      LBefore := LPlacement.Before[(LY - LPlacement.Top) * LWidth + LX - LPlacement.Left];
      LOwner := FChain[LCell];
      LUnderHd := False;
      if LOwner <> NO_OWNER then
      begin
        LOther := @FPlacements[LOwner];
        LUnderHd := LOther.After[(LY - LOther.Top) * (LOther.Right - LOther.Left) + LX - LOther.Left] = LBefore;
      end;
      if (not LUnderHd) or (LOpaque[(LY - LPlacement.Y) * LCellsWide + LX - LPlacement.X] <> 0) then
        FStart[LCell] := AIndex;
      FChain[LCell] := AIndex;
    end;
  end;
end;

procedure TXcomHdSpritePainter.Paint(AIndex: Integer);
var
  LPlacement: PPlacement;
  LOther: PPlacement;
  LX: Integer;
  LY: Integer;
  LTop: Integer;
  LBottom: Integer;
  LRowLeft: Integer;
  LRowRight: Integer;
  LSubX: Integer;
  LSubY: Integer;
  LCell: Integer;
  LLocal: Integer;
  LWidth: Integer;
  LOwner: Integer;
  LSource: Byte;
  LBefore: Byte;
  LAfter: Byte;
  LUnderHd: Boolean;
  LSourceLight: Cardinal;
  LFactor: Cardinal;
  LPixel: Cardinal;
  LAlpha: Cardinal;
  LTint: Integer;
  LImage: Integer;
  LImageWidth: Integer;
  LTintWidth: Integer;
  LSprite: TBytes;
begin
  LPlacement := @FPlacements[AIndex];
  // only the pixels to work out again: the rows of the box, the columns of every row
  LTop := LPlacement.Top;
  if LTop < FDirtyTop then
    LTop := FDirtyTop;
  LBottom := LPlacement.Bottom;
  if LBottom > FDirtyBottom then
    LBottom := FDirtyBottom;
  LWidth := LPlacement.Right - LPlacement.Left;
  LImageWidth := LPlacement.Image.Width;
  LTintWidth := FWidth * FScale;
  LSprite := LPlacement.Sprite.Pixels;
  for LY := LTop to LBottom - 1 do
  begin
    LRowLeft := LPlacement.Left;
    if LRowLeft < FRowLeft[LY] then
      LRowLeft := FRowLeft[LY];
    LRowRight := LPlacement.Right;
    if LRowRight > FRowRight[LY] then
      LRowRight := FRowRight[LY];
    for LX := LRowLeft to LRowRight - 1 do
    begin
      LCell := LY * FWidth + LX;
      // a pixel that a placement drawn later covers whole is not worked out (FindStart)
      if (FDirty[LCell] = 0) or (AIndex < FStart[LCell]) then
        Continue;
      // (1) only where the sprite of the game has a pixel
      LSource := LSprite[(LY - LPlacement.Y) * LPlacement.Sprite.Width + LX - LPlacement.X];
      if LSource = 0 then
        Continue;
      LLocal := (LY - LPlacement.Top) * LWidth + LX - LPlacement.Left;
      LBefore := LPlacement.Before[LLocal];
      LAfter := LPlacement.After[LLocal];
      // (3) a sprite of the pack under this one counts when nothing was drawn on the pixel in between
      LOwner := FOwners[LCell];
      LUnderHd := False;
      if LOwner <> NO_OWNER then
      begin
        LOther := @FPlacements[LOwner];
        LUnderHd := LOther.After[(LY - LOther.Top) * (LOther.Right - LOther.Left) + LX - LOther.Left] = LBefore;
      end;
      // (2) the light the game gave this pixel
      LSourceLight := Light(FColors[LSource]);
      if LSourceLight = 0 then
        LFactor := FULL_LIGHT
      else
      begin
        LFactor := Light(FColors[LAfter]) * FULL_LIGHT div LSourceLight;
        if LFactor > FULL_LIGHT then
          LFactor := FULL_LIGHT;
      end;
      for LSubY := 0 to FScale - 1 do
      begin
        LImage := ((LY - LPlacement.Y) * FScale + LSubY) * LImageWidth + (LX - LPlacement.X) * FScale;
        LTint := (LY * FScale + LSubY) * LTintWidth + LX * FScale;
        for LSubX := 0 to FScale - 1 do
        begin
          LPixel := LPlacement.Image.Pixels[LImage + LSubX];
          LAlpha := LPixel shr 24;
          // the usual cases first: an opaque pixel, a transparent one over what was there
          if LAlpha = $FF then
            FTints[LTint + LSubX] := OPAQUE or Darken(LPixel, LFactor)
          else if LAlpha = 0 then
          begin
            if not LUnderHd then
              FTints[LTint + LSubX] := FColors[LBefore];
          end
          else if LUnderHd then
            FTints[LTint + LSubX] := Mix(FTints[LTint + LSubX], Darken(LPixel, LFactor), LAlpha)
          else
            FTints[LTint + LSubX] := Mix(FColors[LBefore], Darken(LPixel, LFactor), LAlpha);
        end;
      end;
      FOwners[LCell] := AIndex;
    end;
  end;
end;

procedure TXcomHdSpritePainter.KeepSeen(ASurface: TXcomSurface);
var
  LX: Integer;
  LY: Integer;
  LSubY: Integer;
  LOwner: Integer;
  LCell: Integer;
  LTintWidth: Integer;
  LPixels: TBytes;
  LOther: PPlacement;
begin
  // (4) a pixel changed after the sprite of the pack shows the picture of 8 bits
  LPixels := ASurface.Pixels;
  LTintWidth := FWidth * FScale;
  for LY := FDirtyTop to FDirtyBottom - 1 do
    for LX := FRowLeft[LY] to FRowRight[LY] - 1 do
    begin
      LCell := LY * FWidth + LX;
      LOwner := FOwners[LCell];
      if (FDirty[LCell] = 0) or (LOwner = NO_OWNER) then
        Continue;
      LOther := @FPlacements[LOwner];
      if LPixels[LCell] = LOther.After[(LY - LOther.Top) * (LOther.Right - LOther.Left) + LX - LOther.Left] then
      begin
        Inc(FSeenCount);
        Continue;
      end;
      FOwners[LCell] := NO_OWNER;
      for LSubY := 0 to FScale - 1 do
        FillChar(FTints[(LY * FScale + LSubY) * LTintWidth + LX * FScale], FScale * SizeOf(Cardinal), 0);
    end;
end;

function TXcomHdSpritePainter.EndFrame(ASurface: TXcomSurface): Boolean;
var
  LIndex: Integer;
  LWhole: Boolean;
  LShiftX: Integer;
  LShiftY: Integer;
  LSwap: TArray<TPlacement>;
  LPixels: TBytes;
begin
  FOpen := False;
  if (FCount = 0) or (FScale < 2) or (not Assigned(ASurface)) or (ASurface.Width <> FWidth)
    or (ASurface.Height <> FHeight) then
  begin
    if FReady then
      Inc(FVersion);
    FReady := False;
    FVisible := False;
    Exit(False);
  end;
  LPixels := ASurface.Pixels;
  LShiftX := FOriginX - FLastOriginX;
  LShiftY := FOriginY - FLastOriginY;
  // another size, scale or palette, or a camera that moved by the whole picture: everything is worked out again
  LWhole := (not FReady) or (Length(FTints) <> FWidth * FScale * FHeight * FScale)
    or (Length(FLastSurface) <> Length(LPixels)) or not CompareMem(@FColors[0], @FLastColors[0], SizeOf(FColors))
    or (Abs(LShiftX) >= FWidth) or (Abs(LShiftY) >= FHeight);
  if LWhole then
  begin
    SetLength(FTints, FWidth * FScale * FHeight * FScale);
    SetLength(FOwners, FWidth * FHeight);
    SetLength(FChain, FWidth * FHeight);
    SetLength(FStart, FWidth * FHeight);
    SetLength(FDirty, FWidth * FHeight);
    SetLength(FRowLeft, FHeight);
    SetLength(FRowRight, FHeight);
    SetLength(FLastSurface, Length(LPixels));
    FillChar(FDirty[0], Length(FDirty), 1);
    for LIndex := 0 to FHeight - 1 do
    begin
      FRowLeft[LIndex] := 0;
      FRowRight[LIndex] := FWidth;
    end;
    FDirtyLeft := 0;
    FDirtyTop := 0;
    FDirtyRight := FWidth;
    FDirtyBottom := FHeight;
    for LIndex := 0 to High(FOwners) do
      FOwners[LIndex] := NO_OWNER;
    FSeenCount := 0;
  end
  else
  begin
    if (LShiftX <> 0) or (LShiftY <> 0) then
      Scroll(LShiftX, LShiftY);
    if not FindDirty(ASurface, LShiftX, LShiftY) then
    begin
      // nothing changed: the same tints, the same version
      LSwap := FLast;
      FLast := FPlacements;
      FPlacements := LSwap;
      Exit(FVisible);
    end;
  end;
  ClearDirty;
  // two walks of the placements: the first finds where every pixel starts to be seen, the second paints from there
  for LIndex := 0 to FCount - 1 do
    if (FPlacements[LIndex].Right > FDirtyLeft) and (FPlacements[LIndex].Left < FDirtyRight)
      and (FPlacements[LIndex].Bottom > FDirtyTop) and (FPlacements[LIndex].Top < FDirtyBottom) then
      FindStart(LIndex);
  for LIndex := 0 to FCount - 1 do
    if (FPlacements[LIndex].Right > FDirtyLeft) and (FPlacements[LIndex].Left < FDirtyRight)
      and (FPlacements[LIndex].Bottom > FDirtyTop) and (FPlacements[LIndex].Top < FDirtyBottom) then
      Paint(LIndex);
  KeepSeen(ASurface);
  Move(LPixels[0], FLastSurface[0], Length(LPixels));
  Move(FColors[0], FLastColors[0], SizeOf(FColors));
  FLastCount := FCount;
  FLastOriginX := FOriginX;
  FLastOriginY := FOriginY;
  // the placements of this frame are the ones to compare with next time; their buffers are used again after that
  LSwap := FLast;
  FLast := FPlacements;
  FPlacements := LSwap;
  if Length(FPlacements) < Length(FLast) then
    SetLength(FPlacements, Length(FLast));
  FReady := True;
  Inc(FVersion);
  FVisible := FSeenCount > 0;
  Result := FVisible;
end;

end.
