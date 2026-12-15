{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom audio library - the 16 bit cut of the    }
{  digital, tracker and MIDI tracks on TPcmSaturation.Clamp of                 }
{  Framework\AudioMix against copies of the two cuts they had before (issue    }
{  #259): the same sample for every sum                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.TrackClampParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('xcom')]
  TTestXcomEngineTrackClampParity = class
  public
    [Test]
    procedure DovrebbeTagliareComeIlVecchioCodiceDeiBraniDigitaliETracker;
    [Test]
    procedure DovrebbeTagliareComeIlVecchioCodiceDelBranoMidi;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.AudioMix.Saturation;

const
  // the sums a track can make: a sample of the buffer plus a sample times a volume, and the extremes of Integer
  NEAR_RANGE = 200000;

/// <summary>The cut of TXcomDigitalTrack and TXcomTrackerTrack before issue #259, copied as it was</summary>
function LegacyIfCut(ASum: Integer): SmallInt;
var
  LSum: Integer;
begin
  LSum := ASum;
  if LSum > 32767 then
    LSum := 32767
  else if LSum < -32768 then
    LSum := -32768;
  Result := SmallInt(LSum);
end;

/// <summary>The cut of TXcomMidiTrack before issue #259, copied as it was</summary>
function LegacyRangeCut(ASum: Integer): SmallInt;
begin
  Result := SmallInt(EnsureRange(ASum, -32768, 32767));
end;

function Sums: TArray<Integer>;
var
  LIndex: Integer;
begin
  SetLength(Result, 2 * NEAR_RANGE + 1 + 4);
  for LIndex := -NEAR_RANGE to NEAR_RANGE do
    Result[LIndex + NEAR_RANGE] := LIndex;
  Result[2 * NEAR_RANGE + 1] := Low(Integer);
  Result[2 * NEAR_RANGE + 2] := High(Integer);
  Result[2 * NEAR_RANGE + 3] := Low(Integer) + 1;
  Result[2 * NEAR_RANGE + 4] := High(Integer) - 1;
end;

{ TTestXcomEngineTrackClampParity }

procedure TTestXcomEngineTrackClampParity.DovrebbeTagliareComeIlVecchioCodiceDeiBraniDigitaliETracker;
var
  LSum: Integer;
begin
  for LSum in Sums do
    if LegacyIfCut(LSum) <> TPcmSaturation.Clamp(LSum) then
      Assert.Fail('sum ' + LSum.ToString);
  Assert.Pass;
end;

procedure TTestXcomEngineTrackClampParity.DovrebbeTagliareComeIlVecchioCodiceDelBranoMidi;
var
  LSum: Integer;
begin
  for LSum in Sums do
    if LegacyRangeCut(LSum) <> TPcmSaturation.Clamp(LSum) then
      Assert.Fail('sum ' + LSum.ToString);
  Assert.Pass;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomEngineTrackClampParity);

end.
