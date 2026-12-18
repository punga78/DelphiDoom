{******************************************************************************}
{                                                                              }
{  DelphiDoom: parity of the patches of the textures of a PK3 (issue #266)     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Imaging.Pk3TexturePatch;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf,
  DelphiDoom.Imaging.PatchWriter,
  DelphiDoom.Imaging.ColorPatchBuilder;

type
  /// <summary>
  ///   The old R_TextureAsPatch of r_pk3textures.pas, rewritten in this unit (with a picture in place of the
  ///   texture): TImagingColorPatchBuilder, which r_pk3textures now asks, must write the same bytes, because
  ///   they end in the cache DATA\WADS\pk3tex_*.wad. It differed from the old
  ///   W_TextureAsPatch only in how the result was allocated: the literal copy of that one is the proof in
  ///   DelphiDoom.Tests.Imaging.ColorPatchBuilder
  /// </summary>
  [TestFixture]
  [Category('imaging')]
  TTestImagingPk3TexturePatch = class(TObject)
  strict private
    FBuilder: IImagingColorPatchBuilder;
    FPalette: TImagingPixels;
    function Picture(AWidth, AHeight: Integer; ASeed: Cardinal; ATransparentOneIn: Integer): TImagingPixels;
    procedure CompareWithOld(const AColors: TImagingPixels; AWidth, AHeight, ALeftOffset,
      ATopOffset: Integer);
  public
    /// <summary>Builds the writer under test and a palette</summary>
    [Setup]
    procedure Setup;

    /// <summary>Heights around the limit of the tall patches and posts longer than 128</summary>
    [TestCase('bassa', '24,40,4')]
    [TestCase('post di 129', '3,129,0')]
    [TestCase('post di 256', '3,256,0')]
    [TestCase('altezza 254', '6,254,5')]
    [TestCase('altezza 255', '6,255,5')]
    [TestCase('altezza 256', '6,256,0')]
    [TestCase('altezza 600', '8,600,40')]
    [TestCase('altissima piena', '2,1500,0')]
    [TestCase('altissima bucata', '2,1500,300')]
    procedure DovrebbeScrivereLaStessaPatchDelVecchio(AWidth, AHeight, ATransparentOneIn: Integer);
    /// <summary>The offsets of the texture, negative ones included, go in the header</summary>
    [Test]
    procedure DovrebbeScrivereGliStessiOffsetNegativi;
    /// <summary>A hole longer than 254 rows between two posts</summary>
    [Test]
    procedure DovrebbeScrivereLaStessaPatchConBuchiLunghi;
    /// <summary>Random pictures of many sizes</summary>
    [Test]
    procedure DovrebbeScrivereLaStessaPatchSuImmaginiCasuali;
    /// <summary>A picture without pixels is only the header</summary>
    [Test]
    procedure DovrebbeScrivereLaStessaPatchConImmagineVuota;
  end;

implementation

const
  SLengthDiffers = 'the two patches have different lengths';
  SBytesDiffer = 'the two patches have different bytes';

type
  TPk3NearestFake = class(TInterfacedObject, IImagingColorIndex)
  public
    function Nearest(const APalette: TImagingPixels; AColor: Cardinal; ALow, AHigh: Integer): Integer;
  end;

// V_FindAproxColorIndex of v_video.pas: the nearest color by the sum of the squares, the first of the equal ones
function OldNearest(const APalette: TImagingPixels; AColor: Cardinal; ALow, AHigh: Integer): Integer;
var
  LIndex: Integer;
  LRed: Integer;
  LGreen: Integer;
  LBlue: Integer;
  LDistance: Cardinal;
  LBest: Cardinal;
begin
  Result := ALow;
  LBest := High(Cardinal);
  for LIndex := ALow to AHigh do
  begin
    LRed := Integer(AColor and $FF) - Integer(APalette[LIndex] and $FF);
    LGreen := Integer((AColor shr 8) and $FF) - Integer((APalette[LIndex] shr 8) and $FF);
    LBlue := Integer((AColor shr 16) and $FF) - Integer((APalette[LIndex] shr 16) and $FF);
    LDistance := LRed * LRed + LGreen * LGreen + LBlue * LBlue;
    if LDistance < LBest then
    begin
      Result := LIndex;
      if LDistance = 0 then
        Exit;
      LBest := LDistance;
    end;
  end;
end;

{ TPk3NearestFake }

function TPk3NearestFake.Nearest(const APalette: TImagingPixels; AColor: Cardinal; ALow,
  AHigh: Integer): Integer;
begin
  Result := OldNearest(APalette, AColor, ALow, AHigh);
end;

// R_TextureAsPatch of r_pk3textures.pas before issue #266, rewritten: the same steps, with the picture colors (rows
// of AWidth) in place of the texture, a TList<Byte> in place of TDByteList and a byte array in place of malloc.
// The variable of the for of the rows is read after the loop by FlashColumnData, as the original does.
function OldTextureAsPatch(const AColors: TImagingPixels; AWidth, AHeight, ALeftOffset, ATopOffset: Integer;
  const APalette: TImagingPixels): TBytes;
var
  LPosts: TMemoryStream;
  LHead: TMemoryStream;
  LHeader: TImagingPatchHeader;
  LTopDelta: Byte;
  LLength: Byte;
  LOffsets: TList<Integer>;
  LRun: TList<Byte>;
  LBytes: TBytes;
  LX, LY: Integer;
  LColor: Cardinal;
  LIndex: Integer;
  LLastDelta: Integer;

  procedure WriteColumnHeader;
  begin
    LPosts.Write(LTopDelta, 1);
    LPosts.Write(LLength, 1);
  end;

  procedure WriteZero;
  var
    LZero: Byte;
  begin
    LZero := 0;
    LPosts.Write(LZero, SizeOf(LZero));
  end;

  procedure WriteSkip;
  begin
    LTopDelta := 254;
    LLength := 0;
    WriteColumnHeader;
    WriteZero;
    WriteZero;
  end;

  procedure FlashColumnData;
  var
    LRealDelta: Integer;
    LRestDelta: Integer;
  begin
    if LRun.Count > 0 then
    begin
      LRealDelta := LY - LRun.Count;
      if LRealDelta >= 254 then
      begin
        if LLastDelta < 254 then
        begin
          LRestDelta := LRealDelta - 254;
          WriteSkip;
        end
        else
          LRestDelta := LRealDelta - LLastDelta;
        while LRestDelta >= 255 do
        begin
          LRestDelta := LRestDelta - 254;
          WriteSkip;
        end;
        LTopDelta := Byte(LRestDelta);
      end
      else
        LTopDelta := Byte(LY - LRun.Count);
      LLastDelta := LRealDelta;
      LLength := Byte(LRun.Count);
      WriteColumnHeader;
      WriteZero;
      LBytes := LRun.ToArray;
      LPosts.Write(LBytes[0], Length(LBytes));
      WriteZero;
      LRun.Clear;
    end;
  end;

begin
  LPosts := nil;
  LHead := nil;
  LOffsets := nil;
  LRun := nil;
  try
    LPosts := TMemoryStream.Create;
    LHead := TMemoryStream.Create;
    LOffsets := TList<Integer>.Create;
    LRun := TList<Byte>.Create;

    LHeader.Width := SmallInt(AWidth);
    LHeader.Height := SmallInt(AHeight);
    LHeader.LeftOffset := SmallInt(ALeftOffset);
    LHeader.TopOffset := SmallInt(ATopOffset);
    LHead.Write(LHeader, SizeOf(LHeader));

    for LX := 0 to AWidth - 1 do
    begin
      LOffsets.Add(LPosts.Position + SizeOf(LHeader) + AWidth * SizeOf(Integer));
      LRun.Clear;
      LLastDelta := -1;
      for LY := 0 to AHeight - 1 do
      begin
        LColor := AColors[LY * AWidth + LX];
        if LColor and $FFFFFF = 0 then
        begin
          FlashColumnData;
          Continue;
        end;
        if LRun.Count = 128 then
          FlashColumnData;
        LRun.Add(Byte(OldNearest(APalette, LColor, 0, 255)));
      end;
      FlashColumnData;
      LTopDelta := 255;
      LLength := 0;
      WriteColumnHeader;
    end;

    for LIndex := 0 to LOffsets.Count - 1 do
    begin
      LX := LOffsets[LIndex];
      LHead.Write(LX, SizeOf(Integer));
    end;

    SetLength(Result, LHead.Size + LPosts.Size);
    Move(LHead.Memory^, Result[0], LHead.Size);
    if LPosts.Size > 0 then
      Move(LPosts.Memory^, Result[LHead.Size], LPosts.Size);
  finally
    LRun.Free;
    LOffsets.Free;
    LHead.Free;
    LPosts.Free;
  end;
end;

{ TTestImagingPk3TexturePatch }

procedure TTestImagingPk3TexturePatch.Setup;
var
  LIndex: Integer;
begin
  FBuilder := TImagingColorPatchBuilder.Create(TImagingPatchWriter.Create, TPk3NearestFake.Create);
  SetLength(FPalette, IMAGING_PALETTE_SIZE);
  for LIndex := 0 to IMAGING_PALETTE_SIZE - 1 do
    FPalette[LIndex] := Cardinal((LIndex * 37 and $FF) or ((LIndex * 91 and $FF) shl 8) or
      ((LIndex * 13 and $FF) shl 16));
end;

function TTestImagingPk3TexturePatch.Picture(AWidth, AHeight: Integer; ASeed: Cardinal;
  ATransparentOneIn: Integer): TImagingPixels;
var
  LIndex: Integer;
  LSeed: Cardinal;
begin
  SetLength(Result, AWidth * AHeight);
  LSeed := ASeed;
  for LIndex := 0 to High(Result) do
  begin
    LSeed := LSeed * 1664525 + 1013904223;
    if (ATransparentOneIn > 0) and ((LSeed shr 16) mod Cardinal(ATransparentOneIn) = 0) then
      Result[LIndex] := $FF000000
    else
      Result[LIndex] := (LSeed shr 8) or $FF000000;
  end;
end;

procedure TTestImagingPk3TexturePatch.CompareWithOld(const AColors: TImagingPixels; AWidth, AHeight,
  ALeftOffset, ATopOffset: Integer);
var
  LOld: TBytes;
  LNew: TBytes;
begin
  LOld := OldTextureAsPatch(AColors, AWidth, AHeight, ALeftOffset, ATopOffset, FPalette);
  LNew := FBuilder.Build(AColors, AWidth, AHeight, ALeftOffset, ATopOffset, FPalette,
    IMAGING_SPRITE_POST_LENGTH);
  Assert.AreEqual<Integer>(Length(LOld), Length(LNew), SLengthDiffers);
  Assert.IsTrue(CompareMem(@LOld[0], @LNew[0], Length(LOld)), SBytesDiffer);
end;

procedure TTestImagingPk3TexturePatch.DovrebbeScrivereLaStessaPatchDelVecchio(AWidth, AHeight,
  ATransparentOneIn: Integer);
begin
  CompareWithOld(Picture(AWidth, AHeight, Cardinal(AHeight), ATransparentOneIn), AWidth, AHeight, 7, 9);
end;

procedure TTestImagingPk3TexturePatch.DovrebbeScrivereGliStessiOffsetNegativi;
begin
  CompareWithOld(Picture(5, 60, 3, 4), 5, 60, -12, -34);
end;

procedure TTestImagingPk3TexturePatch.DovrebbeScrivereLaStessaPatchConBuchiLunghi;
var
  LColors: TImagingPixels;
  LRow: Integer;
  LColumn: Integer;
begin
  LColors := Picture(5, 700, 13, 0);
  for LColumn := 0 to 4 do
    for LRow := 10 + LColumn to 409 do
      LColors[LRow * 5 + LColumn] := 0;
  CompareWithOld(LColors, 5, 700, 0, 0);
end;

procedure TTestImagingPk3TexturePatch.DovrebbeScrivereLaStessaPatchSuImmaginiCasuali;
var
  LCase: Integer;
  LWidth: Integer;
  LHeight: Integer;
begin
  for LCase := 0 to 59 do
  begin
    LWidth := 1 + (LCase * 7) mod 9;
    LHeight := 1 + (LCase * 53) mod 700;
    CompareWithOld(Picture(LWidth, LHeight, Cardinal(100 + LCase), (LCase mod 6) * 3), LWidth, LHeight,
      LCase - 30, LCase);
  end;
end;

procedure TTestImagingPk3TexturePatch.DovrebbeScrivereLaStessaPatchConImmagineVuota;
var
  LColors: TImagingPixels;
begin
  SetLength(LColors, 0);
  CompareWithOld(LColors, 0, 0, 1, 2);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestImagingPk3TexturePatch);

end.
