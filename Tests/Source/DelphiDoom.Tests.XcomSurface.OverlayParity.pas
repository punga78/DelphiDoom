{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom surface library - TXcomSurfaceEnlarger.  }
{  Overlay on TVideoScreenOps.CopyTransparent8 of Framework\Sistema\Video against a }
{  copy of the loop it had before (issue #259): the same bytes                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomSurface.OverlayParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomSurface')]
  TTestXcomSurfaceOverlayParity = class
  public
    [Test]
    procedure DovrebbeDareGliStessiByteDelVecchioCicloSuOgniMisuraPiccola;
    [Test]
    procedure DovrebbeDareGliStessiByteDelVecchioCicloSuUnoSchermoQuasiVuoto;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.Enlarger;

const
  ROUNDS_PER_SIZE = 20;

/// <summary>TXcomSurfaceEnlarger.Overlay before issue #259 (the loop on the bytes), copied as it was</summary>
procedure LegacyOverlay(const ASource: TBytes; var ATarget: TBytes; ACount: Integer);
var
  LIndex: Integer;
begin
  LIndex := 0;
  while LIndex < ACount do
  begin
    if (LIndex + SizeOf(Cardinal) <= ACount) and (PCardinal(@ASource[LIndex])^ = 0) then
    begin
      Inc(LIndex, SizeOf(Cardinal));
      Continue;
    end;
    if ASource[LIndex] <> 0 then
      ATarget[LIndex] := ASource[LIndex];
    Inc(LIndex);
  end;
end;

/// <summary>A byte from a xorshift state</summary>
function NextByte(var AState: Cardinal): Byte;
begin
  AState := AState xor (AState shl 13);
  AState := AState xor (AState shr 17);
  AState := AState xor (AState shl 5);
  Result := Byte(AState shr 11);
end;

/// <summary>Fills a surface with random pixels, 0 with the chance AEmpty out of 256 (so runs of zeros too)</summary>
procedure FillRandom(ASurface: TXcomSurface; AEmpty: Integer; var AState: Cardinal);
var
  LPixels: TBytes;
  LIndex: Integer;
begin
  LPixels := ASurface.Pixels;
  for LIndex := 0 to High(LPixels) do
    if NextByte(AState) < AEmpty then
      LPixels[LIndex] := 0
    else
      LPixels[LIndex] := NextByte(AState) or 1;
end;

/// <summary>Overlays a random source on a random target with the new code and with the old loop, and compares</summary>
procedure CheckSize(AWidth, AHeight, AEmpty: Integer; var AState: Cardinal);
var
  LSource: TXcomSurface;
  LTarget: TXcomSurface;
  LExpected: TBytes;
  LActual: TBytes;
begin
  LSource := TXcomSurface.Create(AWidth, AHeight);
  LTarget := TXcomSurface.Create(AWidth, AHeight);
  try
    FillRandom(LSource, AEmpty, AState);
    FillRandom(LTarget, 32, AState);
    LExpected := Copy(LTarget.Pixels);
    LegacyOverlay(LSource.Pixels, LExpected, AWidth * AHeight);
    TXcomSurfaceEnlarger.Overlay(LSource, LTarget);
    LActual := LTarget.Pixels;
    Assert.AreEqual(Length(LExpected), Length(LActual));
    Assert.IsTrue(CompareMem(@LExpected[0], @LActual[0], Length(LExpected)),
      Format('%dx%d, empty %d/256', [AWidth, AHeight, AEmpty]));
  finally
    LTarget.Free;
    LSource.Free;
  end;
end;

{ TTestXcomSurfaceOverlayParity }

procedure TTestXcomSurfaceOverlayParity.DovrebbeDareGliStessiByteDelVecchioCicloSuOgniMisuraPiccola;
var
  LState: Cardinal;
  LWidth: Integer;
  LHeight: Integer;
  LRound: Integer;
begin
  LState := 2463534242;
  // every count from 1 to 81 pixels, so that every tail after the groups of four is seen
  for LWidth := 1 to 9 do
    for LHeight := 1 to 9 do
      for LRound := 1 to ROUNDS_PER_SIZE do
        CheckSize(LWidth, LHeight, (LRound * 13) mod 256, LState);
end;

procedure TTestXcomSurfaceOverlayParity.DovrebbeDareGliStessiByteDelVecchioCicloSuUnoSchermoQuasiVuoto;
var
  LState: Cardinal;
begin
  LState := 88172645;
  CheckSize(320, 200, 250, LState);
  CheckSize(640, 400, 255, LState);
  CheckSize(321, 201, 200, LState);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSurfaceOverlayParity);

end.
