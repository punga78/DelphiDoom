{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TImagingColorFlatBuilder (issue #266)                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Imaging.ColorFlatBuilder;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf,
  DelphiDoom.Imaging.ColorFlatBuilder,
  DelphiDoom.Palette.NearestColor,
  DelphiDoom.Texture.Image,
  DelphiDoom.Texture.Alpha;

type
  /// <summary>
  ///   The old R_TextureAsFlat of r_pk3textures.pas, copied in this unit on the real TTextureImage of
  ///   Framework\Formati\Texture (the texture of the engine only forwards to it): TImagingColorFlatBuilder, which
  ///   r_pk3textures now asks, must write the same bytes, because they end in the cache DATA\WADS\pk3flat_*.wad
  /// </summary>
  [TestFixture]
  [Category('imaging')]
  TTestImagingColorFlatBuilder = class(TObject)
  strict private
    FBuilder: IImagingColorFlatBuilder;
    FNearest: IImagingColorIndex;
    FPalette: TImagingPixels;
    function Picture(AWidth, AHeight: Integer; ASeed: Cardinal): TImagingPixels;
    procedure CompareWithOld(const AColors: TImagingPixels; AWidth, AHeight, AThreads: Integer;
      const ABuilder: IImagingColorFlatBuilder; const ANearest: IImagingColorIndex);
  public
    /// <summary>Builds the writer under test and a palette</summary>
    [Setup]
    procedure Setup;

    /// <summary>Sides that are kept, taken up to a power of two, or repeated</summary>
    [TestCase('quadrato di 64', '64,64')]
    [TestCase('quadrato di 128', '128,128')]
    [TestCase('quadrato di 1', '1,1')]
    [TestCase('quadrato di 63', '63,63')]
    [TestCase('quadrato di 65', '65,65')]
    [TestCase('quadrato di 100', '100,100')]
    [TestCase('largo il doppio', '64,32')]
    [TestCase('alto il doppio', '32,64')]
    [TestCase('largo e da scalare', '100,25')]
    [TestCase('alto e da scalare', '25,100')]
    [TestCase('striscia', '5,1')]
    [TestCase('colonna', '1,300')]
    [TestCase('lato di 513', '513,513')]
    procedure DovrebbeScrivereLoStessoFlatDelVecchio(AWidth, AHeight: Integer);
    /// <summary>A side above 4096 shrinks to 4096</summary>
    [Test]
    procedure DovrebbeRimpicciolireComeIlVecchioOltre4096;
    /// <summary>The old code converted the colors on several threads: the bytes do not depend on their number</summary>
    [TestCase('un thread', '1')]
    [TestCase('due thread', '2')]
    [TestCase('tre thread', '3')]
    [TestCase('sette thread', '7')]
    [TestCase('sessantaquattro thread', '64')]
    procedure DovrebbeNonDipendereDalNumeroDiThreadDelVecchio(AThreads: Integer);
    /// <summary>Black is looked for as $010101 and the top byte is not looked at</summary>
    [Test]
    procedure DovrebbeTrattareIlNeroComeIlVecchio;
    /// <summary>Sides that are not one a multiple of the other, and a side of 0</summary>
    [TestCase('3x2', '3,2')]
    [TestCase('2x3', '2,3')]
    [TestCase('96x64', '96,64')]
    [TestCase('larghezza 0', '0,5')]
    [TestCase('altezza 0', '5,0')]
    [TestCase('vuota', '0,0')]
    procedure DovrebbeDareFalsoSeILatiNonVanno(AWidth, AHeight: Integer);
    /// <summary>The search of the palette is asked once for each color</summary>
    [Test]
    procedure DovrebbeChiedereLaRicercaUnaVoltaPerColore;
    /// <summary>A picture with fewer colors than its size says</summary>
    [Test]
    procedure DovrebbeRifiutareUnaImmagineConMenoColoriDelleDimensioni;
    /// <summary>A negative size</summary>
    [Test]
    procedure DovrebbeRifiutareUnaDimensioneNegativa;
    /// <summary>A palette with fewer than 256 colors</summary>
    [Test]
    procedure DovrebbeRifiutareUnaPaletteCorta;
    /// <summary>No search of the palette</summary>
    [Test]
    procedure DovrebbeRifiutareUnaRicercaNil;
  end;

implementation

const
  SLengthDiffers = 'the two flats have different lengths';
  SBytesDiffer = 'the two flats have different bytes';

type
  TFlatNearestFake = class(TInterfacedObject, IImagingColorIndex)
  public
    function Nearest(const APalette: TImagingPixels; AColor: Cardinal; ALow, AHigh: Integer): Integer;
  end;

  // cheap, for the large sides: the repetition and the scale do not depend on the search
  TFlatLowByteFake = class(TInterfacedObject, IImagingColorIndex)
  strict private
    FCalls: PInteger;
  public
    constructor Create(ACalls: PInteger = nil);
    function Nearest(const APalette: TImagingPixels; AColor: Cardinal; ALow, AHigh: Integer): Integer;
  end;

{ TFlatNearestFake }

// V_FindAproxColorIndex of v_video.pas is TNearestColor.Find
function TFlatNearestFake.Nearest(const APalette: TImagingPixels; AColor: Cardinal; ALow,
  AHigh: Integer): Integer;
begin
  Result := TNearestColor.Find(@APalette[0], AColor, ALow, AHigh);
end;

{ TFlatLowByteFake }

constructor TFlatLowByteFake.Create(ACalls: PInteger);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TFlatLowByteFake.Nearest(const APalette: TImagingPixels; AColor: Cardinal; ALow,
  AHigh: Integer): Integer;
begin
  if Assigned(FCalls) then
    Inc(FCalls^);
  Result := AColor and $FF;
end;

// R_TextureAsFlat of r_pk3textures.pas before issue #266: the same steps, with TTextureImage in place of the texture
// (TTexture forwards to it), arrays in place of malloc, a search in place of V_FindAproxColorIndex and the threads
// of MT_Iterate run one after the other (each one took the pixels idx, idx + numidxs, ...)
function OldTextureAsFlat(ATexture: TTextureImage; const APalette: TImagingPixels;
  const ANearest: IImagingColorIndex; AThreads: Integer; out AFlat: TBytes): Boolean;
var
  LWidth, LHeight: Integer;
  LSide: Integer;
  LCache: TArray<TArray<Cardinal>>;
  LIndex: Integer;
  LThread: Integer;
  LSource: PTextureColorArray;
  LSize: Integer;
begin
  Result := False;
  AFlat := nil;

  LWidth := ATexture.Width;
  LHeight := ATexture.Height;

  if (LWidth = 0) or (LHeight = 0) then
    Exit;

  if (LWidth mod LHeight <> 0) and (LHeight mod LWidth <> 0) then
    Exit;

  Result := True;

  ATexture.ConvertTo32bit;
  TTextureAlpha.RemoveTransparency(ATexture);

  if LWidth > LHeight then
  begin
    LSide := LWidth;
    SetLength(LCache, LHeight);
    for LIndex := 0 to LHeight - 1 do
    begin
      SetLength(LCache[LIndex], LWidth);
      ATexture.GetRow32(LIndex, LWidth, @LCache[LIndex][0]);
    end;
    ATexture.SetHeight(LWidth);
    for LIndex := 0 to LWidth - 1 do
      ATexture.SetRow32(LIndex, @LCache[LIndex mod LHeight][0]);
  end
  else if LHeight > LWidth then
  begin
    LSide := LHeight;
    SetLength(LCache, LWidth);
    for LIndex := 0 to LWidth - 1 do
    begin
      SetLength(LCache[LIndex], LHeight);
      ATexture.GetColumn32(LIndex, LHeight, @LCache[LIndex][0]);
    end;
    ATexture.SetWidth(LHeight);
    for LIndex := 0 to LHeight - 1 do
      ATexture.SetColumn32(LIndex, @LCache[LIndex mod LWidth][0]);
  end
  else
    LSide := LHeight;

  if (LSide <> 64) and (LSide <> 128) and (LSide <> 256) and (LSide <> 512) and
    (LSide <> 1024) and (LSide <> 2048) and (LSide <> 4096) then
  begin
    if LSide < 64 then
      LSide := 64
    else if LSide < 128 then
      LSide := 128
    else if LSide < 256 then
      LSide := 256
    else if LSide < 512 then
      LSide := 512
    else if LSide < 1024 then
      LSide := 1024
    else if LSide < 2048 then
      LSide := 2048
    else
      LSide := 4096;
    ATexture.ScaleTo(LSide, LSide);
  end;

  LSize := LSide * LSide;
  SetLength(AFlat, LSize);
  LSource := PTextureColorArray(ATexture.PixelsPointer);
  for LThread := 0 to AThreads - 1 do
  begin
    LIndex := LThread;
    while LIndex < LSize do
    begin
      AFlat[LIndex] := Byte(ANearest.Nearest(APalette, LSource^[LIndex], 0, 255));
      Inc(LIndex, AThreads);
    end;
  end;
end;

{ TTestImagingColorFlatBuilder }

procedure TTestImagingColorFlatBuilder.Setup;
var
  LIndex: Integer;
begin
  FNearest := TFlatNearestFake.Create;
  FBuilder := TImagingColorFlatBuilder.Create(FNearest);
  SetLength(FPalette, IMAGING_PALETTE_SIZE);
  for LIndex := 0 to IMAGING_PALETTE_SIZE - 1 do
    FPalette[LIndex] := Cardinal((LIndex * 37 and $FF) or ((LIndex * 91 and $FF) shl 8) or
      ((LIndex * 13 and $FF) shl 16));
end;

// few different colors (so that the searches of the old code do not make the test slow), black ones included, with
// every value of the top byte
function TTestImagingColorFlatBuilder.Picture(AWidth, AHeight: Integer; ASeed: Cardinal): TImagingPixels;
var
  LIndex: Integer;
  LSeed: Cardinal;
  LColor: Cardinal;
begin
  SetLength(Result, AWidth * AHeight);
  LSeed := ASeed;
  for LIndex := 0 to High(Result) do
  begin
    LSeed := LSeed * 1664525 + 1013904223;
    LColor := (LSeed shr 24) * $00010307 and $00FFFFFF;
    if (LSeed shr 16) mod 7 = 0 then
      LColor := 0;
    Result[LIndex] := LColor or (((LSeed shr 8) and $FF) shl 24);
  end;
end;

procedure TTestImagingColorFlatBuilder.CompareWithOld(const AColors: TImagingPixels; AWidth, AHeight,
  AThreads: Integer; const ABuilder: IImagingColorFlatBuilder; const ANearest: IImagingColorIndex);
var
  LTexture: TTextureImage;
  LOld: TBytes;
  LNew: TBytes;
  LOldDone: Boolean;
  LNewDone: Boolean;
begin
  LTexture := TTextureImage.Create;
  try
    LTexture.SetBytesPerPixel(4);
    LTexture.SetWidth(AWidth);
    LTexture.SetHeight(AHeight);
    if Length(AColors) > 0 then
      Move(AColors[0], LTexture.PixelsPointer^, Length(AColors) * SizeOf(Cardinal));
    LOldDone := OldTextureAsFlat(LTexture, FPalette, ANearest, AThreads, LOld);
  finally
    LTexture.Free;
  end;

  LNewDone := ABuilder.Build(AColors, AWidth, AHeight, FPalette, LNew);

  Assert.AreEqual<Boolean>(LOldDone, LNewDone);
  Assert.AreEqual<Integer>(Length(LOld), Length(LNew), SLengthDiffers);
  if Length(LOld) > 0 then
    Assert.IsTrue(CompareMem(@LOld[0], @LNew[0], Length(LOld)), SBytesDiffer);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeScrivereLoStessoFlatDelVecchio(AWidth, AHeight: Integer);
begin
  CompareWithOld(Picture(AWidth, AHeight, Cardinal(AWidth * 1000 + AHeight)), AWidth, AHeight, 4,
    FBuilder, FNearest);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeRimpicciolireComeIlVecchioOltre4096;
var
  LNearest: IImagingColorIndex;
begin
  LNearest := TFlatLowByteFake.Create;
  CompareWithOld(Picture(4100, 1, 41), 4100, 1, 1, TImagingColorFlatBuilder.Create(LNearest), LNearest);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeNonDipendereDalNumeroDiThreadDelVecchio(AThreads: Integer);
begin
  CompareWithOld(Picture(90, 30, 17), 90, 30, AThreads, FBuilder, FNearest);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeTrattareIlNeroComeIlVecchio;
var
  LColors: TImagingPixels;
  LFlat: TBytes;
begin
  // black with any top byte, in a palette that has both black and $010101
  FPalette[5] := 0;
  FPalette[9] := $010101;
  SetLength(LColors, 64 * 64);
  LColors[1] := $FF000000;
  LColors[2] := $80000000;

  CompareWithOld(LColors, 64, 64, 1, FBuilder, FNearest);

  Assert.IsTrue(FBuilder.Build(LColors, 64, 64, FPalette, LFlat));
  Assert.AreEqual<Integer>(TNearestColor.Find(@FPalette[0], $010101, 0, 255), LFlat[0]);
  Assert.AreEqual<Integer>(LFlat[0], LFlat[1]);
  Assert.AreEqual<Integer>(LFlat[0], LFlat[2]);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeDareFalsoSeILatiNonVanno(AWidth, AHeight: Integer);
var
  LFlat: TBytes;
begin
  CompareWithOld(Picture(AWidth, AHeight, 3), AWidth, AHeight, 1, FBuilder, FNearest);
  Assert.IsFalse(FBuilder.Build(Picture(AWidth, AHeight, 3), AWidth, AHeight, FPalette, LFlat));
  Assert.AreEqual<Integer>(0, Length(LFlat));
end;

procedure TTestImagingColorFlatBuilder.DovrebbeChiedereLaRicercaUnaVoltaPerColore;
var
  LCalls: Integer;
  LBuilder: IImagingColorFlatBuilder;
  LColors: TImagingPixels;
  LFlat: TBytes;
begin
  LCalls := 0;
  LBuilder := TImagingColorFlatBuilder.Create(TFlatLowByteFake.Create(@LCalls));
  SetLength(LColors, 64 * 64);
  LColors[1] := $11;
  LColors[2] := $FF000011;
  LColors[3] := $22;

  Assert.IsTrue(LBuilder.Build(LColors, 64, 64, FPalette, LFlat));

  // black (as $010101), $11 and $22
  Assert.AreEqual<Integer>(3, LCalls);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeRifiutareUnaImmagineConMenoColoriDelleDimensioni;
begin
  Assert.WillRaise(
    procedure
    var
      LColors: TImagingPixels;
      LFlat: TBytes;
    begin
      SetLength(LColors, 3);
      FBuilder.Build(LColors, 2, 2, FPalette, LFlat);
    end, EImagingException);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeRifiutareUnaDimensioneNegativa;
begin
  Assert.WillRaise(
    procedure
    var
      LFlat: TBytes;
    begin
      FBuilder.Build(nil, -1, 4, FPalette, LFlat);
    end, EImagingException);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeRifiutareUnaPaletteCorta;
begin
  Assert.WillRaise(
    procedure
    var
      LPalette: TImagingPixels;
      LFlat: TBytes;
    begin
      SetLength(LPalette, 255);
      FBuilder.Build(Picture(2, 2, 1), 2, 2, LPalette, LFlat);
    end, EImagingException);
end;

procedure TTestImagingColorFlatBuilder.DovrebbeRifiutareUnaRicercaNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TImagingColorFlatBuilder.Create(nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestImagingColorFlatBuilder);

end.
