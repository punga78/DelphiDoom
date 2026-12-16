{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the sprites of the HD pack in the frame composed  }
{  in true color (issue 217): the painter of the map and the tint layers of    }
{  the composer together, as the widget of the map uses them                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.HdSpriteComposition;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomSurface.Shade, DelphiDoom.XcomSurface.HdImage, DelphiDoom.XcomSurface.Hd.Intf,
  DelphiDoom.XcomSurface.HdCatalog, DelphiDoom.XcomSurface.HdDiskFiles, DelphiDoom.XcomSurface.HdSpriteIndex,
  DelphiDoom.XcomSurface.HdSpritePainter,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.Options,
  DelphiDoom.XcomEngine.Screen, DelphiDoom.XcomEngine.TrueColor.Intf, DelphiDoom.XcomEngine.TrueColorComposer,
  DelphiDoom.XcomEngine.MemoryTrueColorVideoDevice;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdSpriteComposition = class
  strict private
    FOptions: TXcomOptions;
    FDevice: TXcomMemoryTrueColorVideoDevice;
    FDeviceRef: IXcomVideoDevice;
    FComposerRef: IXcomFrameComposer;
    FScreen: TXcomScreen;
    FPalette: TXcomColors;
    FCatalogRef: IXcomHdCatalog;
    FIndex: TXcomHdSpriteIndex;
    FPainter: TXcomHdSpritePainter;
    FMap: TXcomSurface;
    FSprite: TXcomSurface;
    FImage: TXcomHdImage;
    procedure DrawMap;
    procedure FlipWithPack;
    function FrameAt(AX, AY: Integer): Cardinal;
    function ColorOf(AIndex: Byte): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LoSpriteDelPacchettoDovrebbeEssereNelFotogrammaAllaRisoluzioneVera;
    [Test]
    procedure IlRestoDelFotogrammaDovrebbeEssereQuelloDelGioco;
    [Test]
    procedure UnaFinestraSopraLaMappaDovrebbeCoprireLoSpriteDelPacchetto;
    [Test]
    procedure SenzaPacchettoIlFotogrammaDovrebbeEssereQuelloDelGioco;
  end;

implementation

const
  SPRITE_X = 10;
  SPRITE_Y = 20;
  BACKGROUND = 15;
  SPRITE_INDEX = 33;
  HD_COLOR = $FF20C040;

procedure TTestXcomHdSpriteComposition.Setup;
var
  LIndex: Integer;
  LPixels: TArray<Cardinal>;
  LFiles: IXcomHdFiles;
  LComposer: TXcomTrueColorComposer;
begin
  FOptions := TXcomOptions.Create;
  FOptions.DisplayWidth := 640;
  FOptions.DisplayHeight := 400;
  FOptions.BaseXResolution := 320;
  FOptions.BaseYResolution := 200;
  FDevice := TXcomMemoryTrueColorVideoDevice.Create;
  FDeviceRef := FDevice;
  LComposer := TXcomTrueColorComposer.Create(FDevice);
  FComposerRef := LComposer;
  for LIndex := 0 to 255 do
  begin
    FPalette[LIndex].Red := Byte(LIndex);
    FPalette[LIndex].Green := Byte(LIndex);
    FPalette[LIndex].Blue := Byte(LIndex);
    FPalette[LIndex].Alpha := 255;
  end;
  FScreen := TXcomScreen.Create(FOptions, FDeviceRef, FComposerRef);
  FScreen.SetPalette(@FPalette[0], 0, 256);
  // an empty pack: the painter is given the picture directly
  LFiles := TXcomHdDiskFiles.Create('');
  FCatalogRef := TXcomHdCatalog.Create(LFiles);
  FIndex := TXcomHdSpriteIndex.Create(FCatalogRef);
  FPainter := TXcomHdSpritePainter.Create(FIndex);
  FMap := TXcomSurface.Create(320, 200);
  // a sprite of 4x4 all of one color, and its picture in the pack at the scale of the screen
  FSprite := TXcomSurface.Create(4, 4);
  FSprite.Clear(SPRITE_INDEX);
  SetLength(LPixels, 8 * 8);
  for LIndex := 0 to High(LPixels) do
    LPixels[LIndex] := HD_COLOR;
  FImage := TXcomHdImage.Create(8, 8, 2, LPixels);
end;

procedure TTestXcomHdSpriteComposition.TearDown;
begin
  FImage.Free;
  FSprite.Free;
  FMap.Free;
  FPainter.Free;
  FIndex.Free;
  FCatalogRef := nil;
  FScreen.Free;
  FComposerRef := nil;
  FDeviceRef := nil;
  FOptions.Free;
end;

procedure TTestXcomHdSpriteComposition.DrawMap;
begin
  // what the map does: clear, blit the sprite telling the painter, finish the frame
  FMap.Clear(BACKGROUND);
  FPainter.BeginFrame(320, 200, (FComposerRef as IXcomTintLayers).TintScale, FPalette);
  FPainter.BeginSprite(FImage, FSprite, FMap, SPRITE_X, SPRITE_Y, False);
  TXcomSurfaceShader.Blit(FSprite, FMap, SPRITE_X, SPRITE_Y, 0);
  FPainter.EndSprite(FMap);
  Assert.IsTrue(FPainter.EndFrame(FMap));
  // what the widget does: copy the map on the screen, then leave the tint layer
  Move(FMap.PixelPointer(0, 0)^, FScreen.GetSurface.PixelPointer(0, 0)^, 320 * 200);
end;

procedure TTestXcomHdSpriteComposition.FlipWithPack;
begin
  (FComposerRef as IXcomTintLayers).AddTintLayer(FScreen.GetSurface, 0, 0, 320, 200, FPainter.Tints, FPainter.Version);
end;

function TTestXcomHdSpriteComposition.FrameAt(AX, AY: Integer): Cardinal;
begin
  Result := FDevice.TrueColorPixels[AY * FDevice.TrueColorWidth + AX];
end;

function TTestXcomHdSpriteComposition.ColorOf(AIndex: Byte): Cardinal;
begin
  Result := $FF000000 or (Cardinal(AIndex) * $010101);
end;

procedure TTestXcomHdSpriteComposition.LoSpriteDelPacchettoDovrebbeEssereNelFotogrammaAllaRisoluzioneVera;
begin
  DrawMap;
  FlipWithPack;
  FScreen.Flip;
  Assert.AreEqual(Cardinal(HD_COLOR), FrameAt(SPRITE_X * 2, SPRITE_Y * 2));
  Assert.AreEqual(Cardinal(HD_COLOR), FrameAt(SPRITE_X * 2 + 7, SPRITE_Y * 2 + 7));
end;

procedure TTestXcomHdSpriteComposition.IlRestoDelFotogrammaDovrebbeEssereQuelloDelGioco;
begin
  DrawMap;
  FlipWithPack;
  FScreen.Flip;
  Assert.AreEqual(ColorOf(BACKGROUND), FrameAt(SPRITE_X * 2 - 1, SPRITE_Y * 2));
  Assert.AreEqual(ColorOf(BACKGROUND), FrameAt(SPRITE_X * 2 + 8, SPRITE_Y * 2 + 8));
  Assert.AreEqual(ColorOf(BACKGROUND), FrameAt(0, 0));
end;

procedure TTestXcomHdSpriteComposition.UnaFinestraSopraLaMappaDovrebbeCoprireLoSpriteDelPacchetto;
begin
  DrawMap;
  FlipWithPack;
  // a window drawn on the screen after the map covers a pixel of the sprite
  FScreen.GetSurface.SetPixel(SPRITE_X + 1, SPRITE_Y + 1, 90);
  FScreen.Flip;
  Assert.AreEqual(ColorOf(90), FrameAt(SPRITE_X * 2 + 2, SPRITE_Y * 2 + 2));
  Assert.AreEqual(Cardinal(HD_COLOR), FrameAt(SPRITE_X * 2, SPRITE_Y * 2));
end;

procedure TTestXcomHdSpriteComposition.SenzaPacchettoIlFotogrammaDovrebbeEssereQuelloDelGioco;
begin
  DrawMap;
  FScreen.Flip;
  Assert.AreEqual(ColorOf(SPRITE_INDEX), FrameAt(SPRITE_X * 2, SPRITE_Y * 2));
  Assert.AreEqual(ColorOf(BACKGROUND), FrameAt(0, 0));
end;

end.
