{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewImageLoader and TD3ViewImageSource          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.ImageLoader;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Imaging.Rgba.Image, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Doom3.View.ImageLoader, DelphiDoom.Tests.Wad.MemoryDisk;

type
  /// <summary>The image of a material</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewImageLoader = class
  strict private
    FDisk: TMemoryGameDisk;
    FDiskRef: IGameDisk;
    function TryLoad(const AName: string; const AMaxSide: Integer; out AImage: TImagingRgbaImage): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareUnTgaInRgba;
    [Test]
    procedure DovrebbeRipiegareSulDdsPrecompresso;
    [Test]
    procedure DovrebbeRidurreUnImmagineGrande;
    [Test]
    procedure DovrebbeDireDiNoSenzaImmagineOConUnFileRotto;
  end;

implementation

uses
  DelphiDoom.Texture.IdImage.Intf, DelphiDoom.Texture.IdImage.Loader, DelphiDoom.Doom3.View.ImageSource,
  DelphiDoom.Tests.Doom3.View.Data;

procedure TTestD3ViewImageLoader.Setup;
begin
  FDisk := TD3ViewTestData.CreateDisk;
  FDiskRef := FDisk;
  FDisk.AddFile(TD3ViewTestData.GAME_FOLDER + 'dds\textures\t\packed.dds', TD3ViewTestData.Dds(4, 4, 1, 2, 3));
  FDisk.AddFile(TD3ViewTestData.GAME_FOLDER + 'textures\t\big.tga', TD3ViewTestData.Tga(8, 4, 1, 1, 1));
  FDisk.AddText(TD3ViewTestData.GAME_FOLDER + 'textures\t\broken.tga', 'not an image at all');
end;

procedure TTestD3ViewImageLoader.TearDown;
begin
  FDiskRef := nil;
end;

function TTestD3ViewImageLoader.TryLoad(const AName: string; const AMaxSide: Integer;
  out AImage: TImagingRgbaImage): Boolean;
var
  LSource: IIdImageSource;
  LLoader: TD3ViewImageLoader;
begin
  LSource := TD3ViewImageSource.Create(TD3ViewTestData.CreateFileSystem(FDiskRef));
  LLoader := TD3ViewImageLoader.Create(LSource, TIdImageLoader.Create(LSource), AMaxSide);
  try
    Result := LLoader.TryLoad(AName, AImage);
  finally
    LLoader.Free;
  end;
end;

procedure TTestD3ViewImageLoader.DovrebbeCaricareUnTgaInRgba;
var
  LImage: TImagingRgbaImage;
begin
  Assert.IsTrue(TryLoad('textures/t/wall_d', 512, LImage));
  Assert.AreEqual(2, LImage.Width);
  Assert.AreEqual(10, Integer(LImage.Pixels[0]));
  Assert.AreEqual(30, Integer(LImage.Pixels[2]));
end;

procedure TTestD3ViewImageLoader.DovrebbeRipiegareSulDdsPrecompresso;
var
  LImage: TImagingRgbaImage;
begin
  Assert.IsTrue(TryLoad('textures/t/packed.tga', 512, LImage));
  Assert.AreEqual(4, LImage.Height);
  Assert.AreEqual(1, Integer(LImage.Pixels[0]));
end;

procedure TTestD3ViewImageLoader.DovrebbeRidurreUnImmagineGrande;
var
  LImage: TImagingRgbaImage;
begin
  Assert.IsTrue(TryLoad('textures/t/big', 2, LImage));
  Assert.AreEqual(2, LImage.Width);
  Assert.AreEqual(1, LImage.Height);
end;

procedure TTestD3ViewImageLoader.DovrebbeDireDiNoSenzaImmagineOConUnFileRotto;
var
  LImage: TImagingRgbaImage;
begin
  Assert.IsFalse(TryLoad('textures/t/none', 512, LImage));
  Assert.IsFalse(TryLoad('textures/t/broken', 512, LImage));
  Assert.IsFalse(TryLoad('', 512, LImage));
  Assert.IsTrue(LImage.IsEmpty);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewImageLoader);

end.
