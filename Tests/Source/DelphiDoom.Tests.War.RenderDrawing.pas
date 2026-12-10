{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a blitter that does not draw         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.RenderDrawing;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Graphics.Types, DelphiDoom.War.Render.Types,
  DelphiDoom.War.Render.Blitter;

type
  /// <summary>
  ///   With Drawing off (the frames played again to load a saved game) no drawing writes a pixel, the arguments are
  ///   still checked, and what is drawn afterwards is what a blitter that never stopped draws
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarRenderDrawing = class(TObject)
  strict private
    FBlitter: TWarImageBlitter;
    function Color(ARed, AAlpha: Integer): TWarRgba;
    function Source: TWarImage;
    function Blit(AWidth: Integer): TWarBlit;
    procedure DrawEverything(const ABlitter: TWarImageBlitter);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDipingereAppenaCreato;
    [Test]
    procedure DovrebbeLasciareIPixelComeSonoSeNonDipinge;
    [Test]
    procedure DovrebbeRifiutareUnaParteFuoriDallaSorgenteAncheSeNonDipinge;
    [Test]
    procedure DovrebbeDipingereDopoCiocheDipingeChiNonHaMaiSmesso;
  end;

implementation

uses
  DelphiDoom.War.Types;

{ TTestWarRenderDrawing }

procedure TTestWarRenderDrawing.Setup;
begin
  FBlitter := TWarImageBlitter.Create(8, 8);
end;

procedure TTestWarRenderDrawing.TearDown;
begin
  FreeAndNil(FBlitter);
end;

function TTestWarRenderDrawing.Color(ARed, AAlpha: Integer): TWarRgba;
begin
  Result.R := ARed;
  Result.G := 20;
  Result.B := 30;
  Result.A := AAlpha;
end;

function TTestWarRenderDrawing.Source: TWarImage;
var
  LIndex: Integer;
begin
  Result.Width := 2;
  Result.Height := 2;
  SetLength(Result.Pixels, 2 * 2 * 4);
  for LIndex := 0 to High(Result.Pixels) do
    Result.Pixels[LIndex] := 255;
end;

function TTestWarRenderDrawing.Blit(AWidth: Integer): TWarBlit;
begin
  Result := Default(TWarBlit);
  Result.Source.Width := AWidth;
  Result.Source.Height := 2;
  Result.Destination.Width := AWidth;
  Result.Destination.Height := 2;
  Result.Color.R := 255;
  Result.Color.G := 255;
  Result.Color.B := 255;
  Result.Color.A := 255;
end;

procedure TTestWarRenderDrawing.DrawEverything(const ABlitter: TWarImageBlitter);
var
  LRect: TWarRectF;
begin
  LRect.X := 3;
  LRect.Y := 3;
  LRect.Width := 4;
  LRect.Height := 4;
  ABlitter.Draw(Source, Blit(2));
  ABlitter.FillRect(LRect, Color(100, 128));
  ABlitter.StrokeRect(LRect, Color(200, 255));
  ABlitter.StrokeLine(0, 7, 7, 7, Color(50, 255));
  ABlitter.StrokeLine(0, 0, 7, 5, Color(60, 255));
end;

procedure TTestWarRenderDrawing.DovrebbeDipingereAppenaCreato;
begin
  Assert.IsTrue(FBlitter.Drawing);
end;

procedure TTestWarRenderDrawing.DovrebbeLasciareIPixelComeSonoSeNonDipinge;
var
  LBefore: TBytes;
begin
  FBlitter.Clear(Color(10, 255));
  LBefore := Copy(FBlitter.Pixels);
  FBlitter.Drawing := False;
  FBlitter.Clear(Color(90, 255));
  DrawEverything(FBlitter);
  Assert.AreEqual<Integer>(Length(LBefore), Length(FBlitter.Pixels));
  Assert.IsTrue(CompareMem(@LBefore[0], @FBlitter.Pixels[0], Length(LBefore)));
end;

procedure TTestWarRenderDrawing.DovrebbeRifiutareUnaParteFuoriDallaSorgenteAncheSeNonDipinge;
begin
  FBlitter.Drawing := False;
  Assert.WillRaise(
    procedure
    begin
      FBlitter.Draw(Source, Blit(3));
    end, EWarException);
end;

procedure TTestWarRenderDrawing.DovrebbeDipingereDopoCiocheDipingeChiNonHaMaiSmesso;
var
  LOther: TWarImageBlitter;
begin
  LOther := TWarImageBlitter.Create(8, 8);
  try
    // a frame that is not drawn, then one that is: every frame starts from a cleared canvas
    FBlitter.Drawing := False;
    FBlitter.Clear(Color(10, 255));
    DrawEverything(FBlitter);
    FBlitter.Drawing := True;
    FBlitter.Clear(Color(10, 255));
    DrawEverything(FBlitter);
    LOther.Clear(Color(10, 255));
    DrawEverything(LOther);
    Assert.IsTrue(CompareMem(@LOther.Pixels[0], @FBlitter.Pixels[0], Length(LOther.Pixels)));
  finally
    LOther.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestWarRenderDrawing);

end.
