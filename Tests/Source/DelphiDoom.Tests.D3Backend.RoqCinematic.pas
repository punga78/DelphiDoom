{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a cinematic on the RoQ player     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.RoqCinematic;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendRoqCinematic = class(TObject)
  public
    [Test]
    procedure DovrebbeDareIPixelRgbaDelFotogramma;
    [Test]
    procedure DovrebbeDareUnFotogrammaSenzaImmagineSenzaPlayer;
    [Test]
    procedure DovrebbeDareUnFotogrammaSenzaImmagineSenzaFotogrammiNelFile;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Cinematic.RoqPlayerImage,
  DelphiDoom.D3Backend.Cinematic.Types,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.RoqCinematic,
  DelphiDoom.Tests.D3Backend.FakeRoqPlayer;

function Image(const AFrame: Integer): TRoqPlayerImage;
begin
  Result := Default(TRoqPlayerImage);
  Result.Width := 2;
  Result.Height := 1;
  Result.FrameIndex := AFrame;
  // $AABBGGRR: red is the low byte
  Result.Pixels := [$FF030201, $80060504];
end;

{ TTestD3BackendRoqCinematic }

procedure TTestD3BackendRoqCinematic.DovrebbeDareIPixelRgbaDelFotogramma;
var
  LPlayer: TTestD3BackendRoqPlayer;
  LCinematic: ID3BackendCinematic;
  LFrame: TD3BackendCinematicFrame;
begin
  LPlayer := TTestD3BackendRoqPlayer.Create(Image(0));
  LCinematic := TD3RoqCinematic.Create(LPlayer);
  LFrame := LCinematic.ImageForTime(1234);
  Assert.AreEqual(1234, LPlayer.LastTime);
  Assert.AreEqual(2, LFrame.Width);
  Assert.AreEqual(1, LFrame.Height);
  Assert.AreEqual(8, Integer(Length(LFrame.Pixels)));
  Assert.AreEqual(1, Integer(LFrame.Pixels[0]), 'R');
  Assert.AreEqual(3, Integer(LFrame.Pixels[2]), 'B');
  Assert.AreEqual($FF, Integer(LFrame.Pixels[3]), 'A');
  Assert.AreEqual($80, Integer(LFrame.Pixels[7]), 'A of the second pixel');
end;

procedure TTestD3BackendRoqCinematic.DovrebbeDareUnFotogrammaSenzaImmagineSenzaPlayer;
var
  LCinematic: ID3BackendCinematic;
begin
  LCinematic := TD3RoqCinematic.Create(nil);
  Assert.IsNull(LCinematic.ImageForTime(0).Pixels);
end;

procedure TTestD3BackendRoqCinematic.DovrebbeDareUnFotogrammaSenzaImmagineSenzaFotogrammiNelFile;
var
  LCinematic: ID3BackendCinematic;
begin
  LCinematic := TD3RoqCinematic.Create(TTestD3BackendRoqPlayer.Create(Image(-1)));
  Assert.IsNull(LCinematic.ImageForTime(0).Pixels);
end;

end.
