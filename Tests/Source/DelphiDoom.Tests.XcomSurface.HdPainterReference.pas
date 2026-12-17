{******************************************************************************}
{                                                                              }
{  DelphiDoom: the painter of the HD pack as it was before it followed the    }
{  camera (issue 217, commit 5aec7f9a), kept unchanged as the reference the   }
{  tests compare the painter of the program with                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomSurface.HdPainterReference;

{$I DelphiDoom.XcomSurface.inc}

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
  ///   the pixels of the sprites under it. Every pixel depends only on the placements that cover it, in order
  /// </summary>
  TXcomHdReferencePainter = class
  strict private
    const
      OPAQUE = $FF000000;
      FULL_LIGHT = 256;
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
      /// <summary>The pixels of the picture to work out again (not 0), and the box that holds them</summary>
      FDirty: TBytes;
      FDirtyLeft: Integer;
      FDirtyTop: Integer;
      FDirtyRight: Integer;
      FDirtyBottom: Integer;
    class procedure CopyRect(ASurface: TXcomSurface; const APlacement: TPlacement; var ATarget: TBytes); static;
    class function Mix(AUnder, AColor, AAlpha: Cardinal): Cardinal; static; inline;
    class function Light(AColor: Cardinal): Cardinal; static; inline;
    class function Darken(AColor, AFactor: Cardinal): Cardinal; static; inline;
    class function SamePlacement(const AFirst, ASecond: TPlacement): Boolean; static;
    procedure MarkDirty(ALeft, ATop, ARight, ABottom: Integer);
    function FindDirty(ASurface: TXcomSurface): Boolean;
    procedure ClearDirty;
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

constructor TXcomHdReferencePainter.Create(AIndex: TXcomHdSpriteIndex);
begin
  inherited Create;
  if not Assigned(AIndex) then
    raise EArgumentNilException.Create('AIndex');
  FIndex := AIndex;
end;

procedure TXcomHdReferencePainter.BeginFrame(AWidth, AHeight, AScale: Integer; const APalette: array of TXcomColor);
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

function TXcomHdReferencePainter.Find(ASprite: TXcomSurface): TXcomHdImage;
begin
  if (FScale < 2) or (not Assigned(ASprite)) then
    Exit(nil);
  Result := FIndex.Find(ASprite, FScale);
end;

class procedure TXcomHdReferencePainter.CopyRect(ASurface: TXcomSurface; const APlacement: TPlacement;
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

procedure TXcomHdReferencePainter.BeginSprite(AImage: TXcomHdImage; ASprite, ASurface: TXcomSurface; AX, AY: Integer;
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

procedure TXcomHdReferencePainter.EndSprite(ASurface: TXcomSurface);
begin
  if not FOpen then
    Exit;
  FOpen := False;
  CopyRect(ASurface, FPlacements[FCount], FPlacements[FCount].After);
  Inc(FCount);
end;

class function TXcomHdReferencePainter.Mix(AUnder, AColor, AAlpha: Cardinal): Cardinal;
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

class function TXcomHdReferencePainter.Light(AColor: Cardinal): Cardinal;
begin
  Result := ((AColor shr 16) and $FF) * 77 + ((AColor shr 8) and $FF) * 150 + (AColor and $FF) * 29;
end;

class function TXcomHdReferencePainter.Darken(AColor, AFactor: Cardinal): Cardinal;
begin
  if AFactor >= FULL_LIGHT then
    Exit(AColor and $FFFFFF);
  // each channel (c x f + 128) div 256, red and blue in one product: c x f + 128 stays under 65536, no carry
  Result := ((((AColor and $FF00FF) * AFactor + $800080) shr 8) and $FF00FF)
    or ((((AColor and $FF00) * AFactor + $8000) shr 8) and $FF00);
end;

class function TXcomHdReferencePainter.SamePlacement(const AFirst, ASecond: TPlacement): Boolean;
begin
  Result := (AFirst.Image = ASecond.Image) and (AFirst.Image.Id = ASecond.Image.Id) and (AFirst.Sprite = ASecond.Sprite)
    and (AFirst.X = ASecond.X) and (AFirst.Y = ASecond.Y) and (AFirst.Left = ASecond.Left)
    and (AFirst.Top = ASecond.Top) and (AFirst.Right = ASecond.Right) and (AFirst.Bottom = ASecond.Bottom)
    and (Length(AFirst.Before) = Length(ASecond.Before))
    and CompareMem(Pointer(AFirst.Before), Pointer(ASecond.Before), Length(AFirst.Before))
    and CompareMem(Pointer(AFirst.After), Pointer(ASecond.After), Length(AFirst.After));
end;

procedure TXcomHdReferencePainter.MarkDirty(ALeft, ATop, ARight, ABottom: Integer);
var
  LY: Integer;
begin
  if (ARight <= ALeft) or (ABottom <= ATop) then
    Exit;
  for LY := ATop to ABottom - 1 do
    FillChar(FDirty[LY * FWidth + ALeft], ARight - ALeft, 1);
  if ALeft < FDirtyLeft then
    FDirtyLeft := ALeft;
  if ATop < FDirtyTop then
    FDirtyTop := ATop;
  if ARight > FDirtyRight then
    FDirtyRight := ARight;
  if ABottom > FDirtyBottom then
    FDirtyBottom := ABottom;
end;

function TXcomHdReferencePainter.FindDirty(ASurface: TXcomSurface): Boolean;
var
  LIndex: Integer;
  LPixels: TBytes;
  LCell: Integer;
begin
  FillChar(FDirty[0], Length(FDirty), 0);
  FDirtyLeft := FWidth;
  FDirtyTop := FHeight;
  FDirtyRight := 0;
  FDirtyBottom := 0;
  // the placements that changed, where they are now and where they were
  for LIndex := 0 to FCount - 1 do
    if not SamePlacement(FPlacements[LIndex], FLast[LIndex]) then
    begin
      MarkDirty(FPlacements[LIndex].Left, FPlacements[LIndex].Top, FPlacements[LIndex].Right,
        FPlacements[LIndex].Bottom);
      MarkDirty(FLast[LIndex].Left, FLast[LIndex].Top, FLast[LIndex].Right, FLast[LIndex].Bottom);
    end;
  // and the pixels of the picture that changed: what covers a sprite of the pack decides what is seen
  LPixels := ASurface.Pixels;
  if not CompareMem(Pointer(LPixels), Pointer(FLastSurface), Length(LPixels)) then
    for LCell := 0 to High(LPixels) do
      if LPixels[LCell] <> FLastSurface[LCell] then
        MarkDirty(LCell mod FWidth, LCell div FWidth, LCell mod FWidth + 1, LCell div FWidth + 1);
  Result := FDirtyRight > FDirtyLeft;
end;

procedure TXcomHdReferencePainter.ClearDirty;
var
  LX: Integer;
  LY: Integer;
  LSubY: Integer;
  LTintWidth: Integer;
begin
  LTintWidth := FWidth * FScale;
  for LY := FDirtyTop to FDirtyBottom - 1 do
    for LX := FDirtyLeft to FDirtyRight - 1 do
    begin
      if FDirty[LY * FWidth + LX] = 0 then
        Continue;
      // after KeepSeen a pixel with an owner is one that shows its sprite
      if FOwners[LY * FWidth + LX] <> NO_OWNER then
        Dec(FSeenCount);
      FOwners[LY * FWidth + LX] := NO_OWNER;
      for LSubY := 0 to FScale - 1 do
        FillChar(FTints[(LY * FScale + LSubY) * LTintWidth + LX * FScale], FScale * SizeOf(Cardinal), 0);
    end;
end;

procedure TXcomHdReferencePainter.Paint(AIndex: Integer);
var
  LPlacement: PPlacement;
  LOther: PPlacement;
  LX: Integer;
  LY: Integer;
  LLeft: Integer;
  LTop: Integer;
  LRight: Integer;
  LBottom: Integer;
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
  // only the pixels to work out again
  LLeft := LPlacement.Left;
  if LLeft < FDirtyLeft then
    LLeft := FDirtyLeft;
  LTop := LPlacement.Top;
  if LTop < FDirtyTop then
    LTop := FDirtyTop;
  LRight := LPlacement.Right;
  if LRight > FDirtyRight then
    LRight := FDirtyRight;
  LBottom := LPlacement.Bottom;
  if LBottom > FDirtyBottom then
    LBottom := FDirtyBottom;
  LWidth := LPlacement.Right - LPlacement.Left;
  LImageWidth := LPlacement.Image.Width;
  LTintWidth := FWidth * FScale;
  LSprite := LPlacement.Sprite.Pixels;
  for LY := LTop to LBottom - 1 do
    for LX := LLeft to LRight - 1 do
    begin
      LCell := LY * FWidth + LX;
      if FDirty[LCell] = 0 then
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

procedure TXcomHdReferencePainter.KeepSeen(ASurface: TXcomSurface);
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
    for LX := FDirtyLeft to FDirtyRight - 1 do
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

function TXcomHdReferencePainter.EndFrame(ASurface: TXcomSurface): Boolean;
var
  LIndex: Integer;
  LWhole: Boolean;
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
  // another size, scale, palette or number of placements: everything is worked out again
  LWhole := (not FReady) or (FCount <> FLastCount) or (Length(FTints) <> FWidth * FScale * FHeight * FScale)
    or (Length(FLastSurface) <> Length(LPixels)) or not CompareMem(@FColors[0], @FLastColors[0], SizeOf(FColors));
  if LWhole then
  begin
    SetLength(FTints, FWidth * FScale * FHeight * FScale);
    SetLength(FOwners, FWidth * FHeight);
    SetLength(FDirty, FWidth * FHeight);
    SetLength(FLastSurface, Length(LPixels));
    FillChar(FDirty[0], Length(FDirty), 1);
    FDirtyLeft := 0;
    FDirtyTop := 0;
    FDirtyRight := FWidth;
    FDirtyBottom := FHeight;
    for LIndex := 0 to High(FOwners) do
      FOwners[LIndex] := NO_OWNER;
    FSeenCount := 0;
  end
  else if not FindDirty(ASurface) then
  begin
    // nothing changed: the same tints, the same version
    LSwap := FLast;
    FLast := FPlacements;
    FPlacements := LSwap;
    Exit(FVisible);
  end;
  ClearDirty;
  for LIndex := 0 to FCount - 1 do
    if (FPlacements[LIndex].Right > FDirtyLeft) and (FPlacements[LIndex].Left < FDirtyRight)
      and (FPlacements[LIndex].Bottom > FDirtyTop) and (FPlacements[LIndex].Top < FDirtyBottom) then
      Paint(LIndex);
  KeepSeen(ASurface);
  Move(LPixels[0], FLastSurface[0], Length(LPixels));
  Move(FColors[0], FLastColors[0], SizeOf(FColors));
  FLastCount := FCount;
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
