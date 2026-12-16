{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the painter of the HD pack of sprites (issue     }
{  217): shape of the game, light of the game, what is under, what covers      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdSpritePainter;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomSurface.Shade, DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomSurface.HdImage,
  DelphiDoom.XcomSurface.HdCatalog, DelphiDoom.XcomSurface.HdSpriteIndex, DelphiDoom.XcomSurface.HdSpritePainter,
  DelphiDoom.Tests.XcomSurface.HdFakes;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdSpritePainter = class
  strict private
    FCatalogRef: IXcomHdCatalog;
    FIndex: TXcomHdSpriteIndex;
    FPainter: TXcomHdSpritePainter;
    FSurface: TXcomSurface;
    FSprite: TXcomSurface;
    FPalette: array[0..255] of TXcomColor;
    FImages: array of TXcomHdImage;
    function Image(AColor: Cardinal; AScale: Integer): TXcomHdImage;
    procedure Blit(AImage: TXcomHdImage; ASprite: TXcomSurface; AX, AY, AShade: Integer; AHalf: Boolean = False);
    function TintAt(AX, AY, ASubX, ASubY: Integer): Cardinal;
    function Gray(AIndex: Byte): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDisegnareSoloDoveLoSpriteDelGiocoHaUnPixel;
    [Test]
    procedure DovrebbeScurireComeIlGiocoHaScuritoIlPixel;
    [Test]
    procedure UnPixelTrasparenteDovrebbeMostrareCioCheCeraPrima;
    [Test]
    procedure UnoSpriteDelPacchettoSottoDovrebbeVedersiAttraversoLAlpha;
    [Test]
    procedure UnBlitInMezzoDovrebbeFarUsareIlPixelDelGiocoSotto;
    [Test]
    procedure UnPixelCopertoDopoDovrebbeTornareAlGioco;
    [Test]
    procedure LaMetaSinistraNonDovrebbeEssereDisegnataConMeta;
    [Test]
    procedure UnoSpriteFuoriDalBordoDovrebbeEssereRitagliato;
    [Test]
    procedure LoStessoFotogrammaNonDovrebbeCambiareVersione;
    [Test]
    procedure UnFotogrammaDiversoDovrebbeCambiareVersione;
    [Test]
    procedure AScalaUnoNonDovrebbeFareNulla;
    [Test]
    procedure SenzaSpriteDelPacchettoNonDovrebbeEsserciNulla;
    [Test]
    procedure UnPittoreCheViveDovrebbeDareIColoriDiUnoNuovoAOgniFotogramma;
  end;

implementation

const
  SURFACE_WIDTH = 8;
  SURFACE_HEIGHT = 4;
  SCALE = 2;
  BACKGROUND = 7;
  SPRITE_INDEX = 20;
  RED = $FFFF0000;
  HALF_BLUE = $800000FF;

procedure TTestXcomHdSpritePainter.Setup;
var
  LIndex: Integer;
  LCatalog: TXcomHdCatalog;
  LFiles: IXcomHdFiles;
begin
  // a gray palette that gets darker with the index: the light of a color is 255 - index
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(255 - LIndex);
    FPalette[LIndex].Green := Byte(255 - LIndex);
    FPalette[LIndex].Blue := Byte(255 - LIndex);
    FPalette[LIndex].Alpha := 255;
  end;
  LFiles := TFakeHdFiles.Create;
  LCatalog := TXcomHdCatalog.Create(LFiles);
  FCatalogRef := LCatalog;
  FIndex := TXcomHdSpriteIndex.Create(FCatalogRef);
  FPainter := TXcomHdSpritePainter.Create(FIndex);
  FSurface := TXcomSurface.Create(SURFACE_WIDTH, SURFACE_HEIGHT);
  FSurface.Clear(BACKGROUND);
  // a sprite of 2x2: a diagonal of the color 20
  FSprite := TXcomSurface.Create(2, 2);
  FSprite.SetPixel(0, 0, SPRITE_INDEX);
  FSprite.SetPixel(1, 1, SPRITE_INDEX);
  FPainter.BeginFrame(SURFACE_WIDTH, SURFACE_HEIGHT, SCALE, FPalette);
end;

procedure TTestXcomHdSpritePainter.TearDown;
var
  LImage: TXcomHdImage;
begin
  for LImage in FImages do
    LImage.Free;
  FImages := nil;
  FSprite.Free;
  FSurface.Free;
  FPainter.Free;
  FIndex.Free;
  FCatalogRef := nil;
end;

function TTestXcomHdSpritePainter.Image(AColor: Cardinal; AScale: Integer): TXcomHdImage;
var
  LPixels: TArray<Cardinal>;
  LIndex: Integer;
begin
  SetLength(LPixels, 2 * AScale * 2 * AScale);
  for LIndex := 0 to High(LPixels) do
    LPixels[LIndex] := AColor;
  Result := TXcomHdImage.Create(2 * AScale, 2 * AScale, AScale, LPixels);
  FImages := FImages + [Result];
end;

procedure TTestXcomHdSpritePainter.Blit(AImage: TXcomHdImage; ASprite: TXcomSurface; AX, AY, AShade: Integer;
  AHalf: Boolean);
begin
  if Assigned(AImage) then
    FPainter.BeginSprite(AImage, ASprite, FSurface, AX, AY, AHalf);
  TXcomSurfaceShader.Blit(ASprite, FSurface, AX, AY, AShade, AHalf);
  if Assigned(AImage) then
    FPainter.EndSprite(FSurface);
end;

function TTestXcomHdSpritePainter.TintAt(AX, AY, ASubX, ASubY: Integer): Cardinal;
begin
  Result := FPainter.Tints[(AY * SCALE + ASubY) * SURFACE_WIDTH * SCALE + AX * SCALE + ASubX];
end;

function TTestXcomHdSpritePainter.Gray(AIndex: Byte): Cardinal;
begin
  Result := $FF000000 or (Cardinal(255 - AIndex) * $010101);
end;

procedure TTestXcomHdSpritePainter.DovrebbeDisegnareSoloDoveLoSpriteDelGiocoHaUnPixel;
begin
  Blit(Image(RED, SCALE), FSprite, 1, 1, 0);
  Assert.IsTrue(FPainter.EndFrame(FSurface));
  Assert.AreEqual(Cardinal(RED), TintAt(1, 1, 0, 0));
  Assert.AreEqual(Cardinal(RED), TintAt(1, 1, 1, 1));
  Assert.AreEqual(Cardinal(RED), TintAt(2, 2, 1, 0));
  // the transparent pixels of the sprite of the game and the rest of the picture: nothing
  Assert.AreEqual(Cardinal(0), TintAt(2, 1, 0, 0));
  Assert.AreEqual(Cardinal(0), TintAt(1, 2, 0, 0));
  Assert.AreEqual(Cardinal(0), TintAt(0, 0, 0, 0));
end;

procedure TTestXcomHdSpritePainter.DovrebbeScurireComeIlGiocoHaScuritoIlPixel;
begin
  // shade 5: 20 becomes 25 (the ramp of 16 of the game), light 230 out of 235: 255 * (230 * 256 div 235) / 256
  Blit(Image(RED, SCALE), FSprite, 1, 1, 5);
  Assert.AreEqual(Byte(25), FSurface.GetPixel(1, 1));
  FPainter.EndFrame(FSurface);
  Assert.AreEqual(Cardinal($FFF90000), TintAt(1, 1, 0, 0));
end;

procedure TTestXcomHdSpritePainter.UnPixelTrasparenteDovrebbeMostrareCioCheCeraPrima;
begin
  Blit(Image(0, SCALE), FSprite, 1, 1, 0);
  FPainter.EndFrame(FSurface);
  // the sprite of the game covers the pixel, the one of the pack does not: the color of the background
  Assert.AreEqual(Gray(BACKGROUND), TintAt(1, 1, 0, 0));
end;

procedure TTestXcomHdSpritePainter.UnoSpriteDelPacchettoSottoDovrebbeVedersiAttraversoLAlpha;
begin
  Blit(Image(RED, SCALE), FSprite, 1, 1, 0);
  Blit(Image(HALF_BLUE, SCALE), FSprite, 1, 1, 0);
  FPainter.EndFrame(FSurface);
  // red under blue at 128 of 255: (255 * 127 + 127) div 255 = 127, (255 * 128 + 127) div 255 = 128
  Assert.AreEqual(Cardinal($FF7F0080), TintAt(1, 1, 0, 0));
end;

procedure TTestXcomHdSpritePainter.UnBlitInMezzoDovrebbeFarUsareIlPixelDelGiocoSotto;
var
  LOther: TXcomSurface;
begin
  LOther := TXcomSurface.Create(1, 1);
  try
    LOther.SetPixel(0, 0, 40);
    Blit(Image(RED, SCALE), FSprite, 1, 1, 0);
    // a sprite without a picture in the pack changes the pixel between the two
    Blit(nil, LOther, 1, 1, 0);
    Blit(Image(HALF_BLUE, SCALE), FSprite, 1, 1, 0);
    FPainter.EndFrame(FSurface);
    Assert.AreEqual(Cardinal($FF000000) or ((((255 - 40) * 127 + 127) div 255) * $010100)
      or (((255 - 40) * 127 + 255 * 128 + 127) div 255), TintAt(1, 1, 0, 0));
  finally
    LOther.Free;
  end;
end;

procedure TTestXcomHdSpritePainter.UnPixelCopertoDopoDovrebbeTornareAlGioco;
var
  LOther: TXcomSurface;
begin
  LOther := TXcomSurface.Create(1, 1);
  try
    LOther.SetPixel(0, 0, 40);
    Blit(Image(RED, SCALE), FSprite, 1, 1, 0);
    Blit(nil, LOther, 2, 2, 0);
    Assert.IsTrue(FPainter.EndFrame(FSurface));
    Assert.AreEqual(Cardinal(RED), TintAt(1, 1, 0, 0));
    Assert.AreEqual(Cardinal(0), TintAt(2, 2, 0, 0));
    Assert.AreEqual(Cardinal(0), TintAt(2, 2, 1, 1));
  finally
    LOther.Free;
  end;
end;

procedure TTestXcomHdSpritePainter.LaMetaSinistraNonDovrebbeEssereDisegnataConMeta;
begin
  Blit(Image(RED, SCALE), FSprite, 1, 1, 0, True);
  FPainter.EndFrame(FSurface);
  Assert.AreEqual(Byte(BACKGROUND), FSurface.GetPixel(1, 1));
  Assert.AreEqual(Cardinal(0), TintAt(1, 1, 0, 0));
  Assert.AreEqual(Cardinal(RED), TintAt(2, 2, 0, 0));
end;

procedure TTestXcomHdSpritePainter.UnoSpriteFuoriDalBordoDovrebbeEssereRitagliato;
begin
  Blit(Image(RED, SCALE), FSprite, -1, -1, 0);
  Blit(Image(RED, SCALE), FSprite, SURFACE_WIDTH - 1, SURFACE_HEIGHT - 1, 0);
  Assert.IsTrue(FPainter.EndFrame(FSurface));
  // the pixel (1,1) of the first sprite is (0,0) of the picture; the (0,0) of the second is the last pixel
  Assert.AreEqual(Cardinal(RED), TintAt(0, 0, 0, 0));
  Assert.AreEqual(Cardinal(RED), TintAt(SURFACE_WIDTH - 1, SURFACE_HEIGHT - 1, 1, 1));
end;

procedure TTestXcomHdSpritePainter.LoStessoFotogrammaNonDovrebbeCambiareVersione;
var
  LImage: TXcomHdImage;
  LVersion: Integer;
begin
  LImage := Image(RED, SCALE);
  Blit(LImage, FSprite, 1, 1, 0);
  FPainter.EndFrame(FSurface);
  LVersion := FPainter.Version;
  FSurface.Clear(BACKGROUND);
  FPainter.BeginFrame(SURFACE_WIDTH, SURFACE_HEIGHT, SCALE, FPalette);
  Blit(LImage, FSprite, 1, 1, 0);
  Assert.IsTrue(FPainter.EndFrame(FSurface));
  Assert.AreEqual(LVersion, FPainter.Version);
end;

procedure TTestXcomHdSpritePainter.UnFotogrammaDiversoDovrebbeCambiareVersione;
var
  LImage: TXcomHdImage;
  LVersion: Integer;
begin
  LImage := Image(RED, SCALE);
  Blit(LImage, FSprite, 1, 1, 0);
  FPainter.EndFrame(FSurface);
  LVersion := FPainter.Version;
  FSurface.Clear(BACKGROUND);
  FPainter.BeginFrame(SURFACE_WIDTH, SURFACE_HEIGHT, SCALE, FPalette);
  Blit(LImage, FSprite, 2, 1, 0);
  FPainter.EndFrame(FSurface);
  Assert.AreNotEqual(LVersion, FPainter.Version);
  Assert.AreEqual(Cardinal(0), TintAt(1, 1, 0, 0));
  Assert.AreEqual(Cardinal(RED), TintAt(2, 1, 0, 0));
end;

procedure TTestXcomHdSpritePainter.AScalaUnoNonDovrebbeFareNulla;
begin
  FPainter.BeginFrame(SURFACE_WIDTH, SURFACE_HEIGHT, 1, FPalette);
  Assert.IsNull(FPainter.Find(FSprite));
  Blit(Image(RED, 1), FSprite, 1, 1, 0);
  Assert.IsFalse(FPainter.EndFrame(FSurface));
end;

procedure TTestXcomHdSpritePainter.SenzaSpriteDelPacchettoNonDovrebbeEsserciNulla;
begin
  Assert.IsNull(FPainter.Find(FSprite));
  Blit(nil, FSprite, 1, 1, 0);
  Assert.IsFalse(FPainter.EndFrame(FSurface));
  Assert.AreEqual(0, FPainter.Count);
end;

procedure TTestXcomHdSpritePainter.UnPittoreCheViveDovrebbeDareIColoriDiUnoNuovoAOgniFotogramma;
const
  FRAMES = 60;
var
  LFresh: TXcomHdSpritePainter;
  LImages: array[0..1] of TXcomHdImage;
  LDot: TXcomSurface;
  LState: Cardinal;
  LFrame: Integer;
  LIndex: Integer;
  LLiving: TArray<Cardinal>;
  LNew: TArray<Cardinal>;
  LSeen: Boolean;
  LFreshSeen: Boolean;

  function NextRandom: Cardinal;
  begin
    // xorshift32: the same story at every run
    LState := LState xor (LState shl 13);
    LState := LState xor (LState shr 17);
    LState := LState xor (LState shl 5);
    Result := LState;
  end;

  function Draw(APainter: TXcomHdSpritePainter; ASeed: Cardinal): Boolean;
  var
    LStep: Integer;
    LX: Integer;
    LY: Integer;
    LKind: Cardinal;
  begin
    LState := ASeed;
    FSurface.Clear(BACKGROUND);
    APainter.BeginFrame(SURFACE_WIDTH, SURFACE_HEIGHT, SCALE, FPalette);
    for LStep := 0 to 5 do
    begin
      LX := Integer(NextRandom mod 10) - 1;
      LY := Integer(NextRandom mod 6) - 1;
      LKind := NextRandom mod 4;
      if LKind = 3 then
      begin
        // a sprite without a picture in the pack
        LDot.SetPixel(0, 0, Byte(30 + NextRandom mod 4));
        TXcomSurfaceShader.Blit(LDot, FSurface, LX, LY, 0);
      end
      else
      begin
        APainter.BeginSprite(LImages[LKind mod 2], FSprite, FSurface, LX, LY, LKind = 2);
        TXcomSurfaceShader.Blit(FSprite, FSurface, LX, LY, Integer(NextRandom mod 6), LKind = 2);
        APainter.EndSprite(FSurface);
      end;
    end;
    Result := APainter.EndFrame(FSurface);
  end;

begin
  // the painter that lives works out again only what changed; a new one works out everything
  LImages[0] := Image(RED, SCALE);
  LImages[1] := Image(HALF_BLUE, SCALE);
  LDot := TXcomSurface.Create(1, 1);
  try
    for LFrame := 0 to FRAMES - 1 do
    begin
      // a story that often repeats the frame before, sometimes not
      LSeen := Draw(FPainter, Cardinal(LFrame div 3) * 7919 + 1);
      LLiving := Copy(FPainter.Tints);
      LFresh := TXcomHdSpritePainter.Create(FIndex);
      try
        LFreshSeen := Draw(LFresh, Cardinal(LFrame div 3) * 7919 + 1);
        LNew := Copy(LFresh.Tints);
      finally
        LFresh.Free;
      end;
      // without a sprite of the pack seen the tints are not laid over the frame: nothing to compare
      Assert.AreEqual(LFreshSeen, LSeen, Format('visibile al fotogramma %d', [LFrame]));
      if not LFreshSeen then
        Continue;
      Assert.AreEqual(Length(LNew), Length(LLiving), Format('misura al fotogramma %d', [LFrame]));
      for LIndex := 0 to High(LNew) do
        Assert.AreEqual(LNew[LIndex], LLiving[LIndex], Format('fotogramma %d pixel %d', [LFrame, LIndex]));
    end;
  finally
    LDot.Free;
  end;
end;

end.