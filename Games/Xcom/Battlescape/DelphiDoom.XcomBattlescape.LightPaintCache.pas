{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the colors of the smooth     }
{  light of the last frame, given again when nothing changed (issue 211)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.LightPaintCache;

interface

uses
  DelphiDoom.XcomSurface.Types, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.BlendOverlay,
  DelphiDoom.XcomBattlescape.TileLight, DelphiDoom.XcomBattlescape.LightPainter;

type
  /// <summary>
  ///   The map is drawn again at every frame and, in a scene that does not move, every lit sprite gets the same
  ///   colors as in the frame before. The cache keeps, for the n-th PaintField of a frame, what it was asked (sprite,
  ///   place, shade, range, field of the tile) and the colors it gave; when the n-th call of the next frame asks the
  ///   same, the colors are given to the overlay again without working them out. Anything that changes the picture
  ///   changes one of those (visibility and light change the field or the shade, the camera the place, the
  ///   animation the sprite, a level the sprites drawn) or the palette, which empties the whole cache.
  ///   The pixels of a sprite of the terrain never change: the sprite is known by its address
  /// </summary>
  TXcomLightPaintCache = class
  strict private
    type
      TEntry = record
        Known: Boolean;
        Sprite: TXcomSurface;
        X: Integer;
        Y: Integer;
        Shade: Integer;
        TileX: Integer;
        TileY: Integer;
        Range: TXcomGraphSubset;
        Light: TXcomTileLight;
        Runs: TArray<TXcomColorRun>;
        RunCount: Integer;
        Colors: TArray<Cardinal>;
        ColorCount: Integer;
      end;

      PEntry = ^TEntry;
    var
      FEntries: TArray<TEntry>;
      FNext: Integer;
      FPalette: array[0..255] of Cardinal;
      FWidth: Integer;
      FHeight: Integer;
      FRecording: PEntry;
      FHits: Int64;
      FMisses: Int64;
    procedure Forget;
    procedure KeepRow(AX, AY, ACount: Integer; AColors: PCardinal; AMask: PByte);
    class function Same(const AEntry: TEntry; ASprite: TXcomSurface; AX, AY, AShade: Integer;
      const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer): Boolean; static;
  public
    /// <summary>
    ///   Before the map is drawn, with the overlay of the frame (its palette already set): the calls are counted from
    ///   the first again, and every color is forgotten if the palette or the size of the overlay changed
    /// </summary>
    procedure BeginFrame(AOverlay: TXcomBlendOverlay);
    /// <summary>TXcomLightPainter.PaintField, the same colors to the overlay</summary>
    procedure PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY, AShade: Integer;
      const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer);
    /// <summary>The calls given from the cache since it was made (for the tests)</summary>
    property Hits: Int64 read FHits;
    /// <summary>The calls worked out since it was made (for the tests)</summary>
    property Misses: Int64 read FMisses;
  end;

implementation

uses
  System.SysUtils;

procedure TXcomLightPaintCache.Forget;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FEntries) do
    FEntries[LIndex].Known := False;
end;

procedure TXcomLightPaintCache.BeginFrame(AOverlay: TXcomBlendOverlay);
begin
  FNext := 0;
  if (AOverlay.Width <> FWidth) or (AOverlay.Height <> FHeight) or
    (not CompareMem(AOverlay.PaletteColors, @FPalette[0], SizeOf(FPalette))) then
  begin
    FWidth := AOverlay.Width;
    FHeight := AOverlay.Height;
    Move(AOverlay.PaletteColors^, FPalette[0], SizeOf(FPalette));
    Forget;
  end;
end;

class function TXcomLightPaintCache.Same(const AEntry: TEntry; ASprite: TXcomSurface; AX, AY, AShade: Integer;
  const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer): Boolean;
begin
  Result := AEntry.Known and (AEntry.Sprite = ASprite) and (AEntry.X = AX) and (AEntry.Y = AY) and
    (AEntry.Shade = AShade) and (AEntry.TileX = ATileX) and (AEntry.TileY = ATileY) and
    (AEntry.Range.BegX = ARange.BegX) and (AEntry.Range.EndX = ARange.EndX) and
    (AEntry.Range.BegY = ARange.BegY) and (AEntry.Range.EndY = ARange.EndY) and AEntry.Light.SameField(ALight);
end;

procedure TXcomLightPaintCache.KeepRow(AX, AY, ACount: Integer; AColors: PCardinal; AMask: PByte);
var
  LIndex: Integer;
  LStart: Integer;
  LRun: Integer;
begin
  // the pixels of the row that take a color, as runs one after the other
  LIndex := 0;
  while LIndex < ACount do
  begin
    if AMask[LIndex] = 0 then
    begin
      Inc(LIndex);
      Continue;
    end;
    LStart := LIndex;
    while (LIndex < ACount) and (AMask[LIndex] <> 0) do
      Inc(LIndex);
    LRun := FRecording.RunCount;
    if LRun = Length(FRecording.Runs) then
      SetLength(FRecording.Runs, 2 * LRun + 8);
    if FRecording.ColorCount + LIndex - LStart > Length(FRecording.Colors) then
      SetLength(FRecording.Colors, 2 * (FRecording.ColorCount + LIndex - LStart) + 64);
    FRecording.Runs[LRun].X := AX + LStart;
    FRecording.Runs[LRun].Y := AY;
    FRecording.Runs[LRun].Count := LIndex - LStart;
    FRecording.Runs[LRun].First := FRecording.ColorCount;
    Move(PCardinal(PByte(AColors) + LStart * SizeOf(Cardinal))^, FRecording.Colors[FRecording.ColorCount],
      (LIndex - LStart) * SizeOf(Cardinal));
    Inc(FRecording.ColorCount, LIndex - LStart);
    Inc(FRecording.RunCount);
  end;
end;

procedure TXcomLightPaintCache.PaintField(AOverlay: TXcomBlendOverlay; ASprite: TXcomSurface; AX, AY,
  AShade: Integer; const ARange: TXcomGraphSubset; const ALight: TXcomTileLight; ATileX, ATileY: Integer);
var
  LEntry: PEntry;
begin
  if FNext = Length(FEntries) then
    SetLength(FEntries, 2 * FNext + 64);
  LEntry := @FEntries[FNext];
  Inc(FNext);
  if Same(LEntry^, ASprite, AX, AY, AShade, ARange, ALight, ATileX, ATileY) then
    Inc(FHits)
  else
  begin
    Inc(FMisses);
    LEntry.Known := False;
    LEntry.Sprite := ASprite;
    LEntry.X := AX;
    LEntry.Y := AY;
    LEntry.Shade := AShade;
    LEntry.TileX := ATileX;
    LEntry.TileY := ATileY;
    LEntry.Range := ARange;
    LEntry.Light := ALight;
    LEntry.RunCount := 0;
    LEntry.ColorCount := 0;
    FRecording := LEntry;
    try
      TXcomLightPainter.PaintField(AOverlay, ASprite, AX, AY, AShade, ARange, ALight, ATileX, ATileY, KeepRow);
    finally
      FRecording := nil;
    end;
    LEntry.Known := True;
  end;
  // the colors go to the overlay from what is kept, also the first time: the two ways are one
  if LEntry.RunCount > 0 then
    AOverlay.SetColorRuns(@LEntry.Runs[0], LEntry.RunCount, @LEntry.Colors[0]);
end;

end.
