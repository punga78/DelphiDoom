{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - parity of the mixing of a     }
{  channel with the real C++ (AddChannelContribution)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.MixGolden;

{$I DelphiDoom.D3Sound.inc}

// The formula of the samples of a channel wraps on purpose, as the unsigned arithmetic of the harness.
{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework;

type
  /// <summary>
  ///   The scenarios of <c>Tests\Data\D3Sound\mix\scenarios</c> run by the classes of the repository
  ///   (<c>TD3ChannelGainCalculator</c>, <c>TD3SoundFade</c>, <c>TD3SpeakerMixer</c>) as the sound world calls them, line
  ///   by line against the golden that the REAL <c>AddChannelContribution</c>, <c>CalcEars</c>, <c>dB2Scale</c>,
  ///   <c>FadeDbAt44kHz</c> and <c>Simd_Generic</c> of Doom 3 wrote (<c>Tools\Verifica\255\Build-Harness-Sound.ps1</c>):
  ///   commands, flags and integers equal, floats within a tolerance (the x87 of the harness rounds elsewhere)
  /// </summary>
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundMixGolden = class
  strict private
    class function Run(const AScenario: TStrings): TStringList; static;
    class function Ulps(const AExpected, AActual: Single): Int64; static;
    procedure Check(const AName: string);
  public
    [Test]
    procedure DovrebbeDareIDecibelDelC;
    [Test]
    procedure DovrebbeDareIBordiDelMixaggioDelC;
    [Test]
    procedure DovrebbeMescolareICanaliCasualiComeIlC;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Audio.D3.Types,
  DelphiDoom.Audio.D3.ChannelGain, DelphiDoom.Audio.D3.SpeakerMixer, DelphiDoom.D3Sound.Fade,
  DelphiDoom.Tests.Shared.Files;

const
  SArea = 'D3Sound\mix';
  MIX_BLOCK = 4096;
  PROBES = 16;
  // the x87 of the harness keeps more bits than a Single between two operations, the Pascal rounds each one: the volumes may be
  // a few units in the last place apart, the mix buffer (sums of 4096 ramps) a little more, a sample one unit
  MAX_VOLUME_ULPS = 16;
  MAX_MIX_RELATIVE = 1.0E-5;
  MAX_MIX_ABSOLUTE = 1.0E-2;
  MAX_SAMPLE_DIFFERENCE = 1;
  SLineCount = '%s: %d lines in the golden, %d made';
  SLineDiffers = '%s, line %d: expected "%s", got "%s"';
  SSummary = 'D3Sound mix golden %s: %d lines, %d floats not equal, the largest %d ulps; %d samples not equal';

function HexFloat(const AText: string): Single;
var
  LBits: Cardinal;
begin
  LBits := Cardinal(StrToInt64('$' + AText));
  Result := PSingle(@LBits)^;
end;

function FloatBits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

{ TTestD3SoundMixGolden }

class function TTestD3SoundMixGolden.Run(const AScenario: TStrings): TStringList;
var
  LCvars: TD3SoundCvars;
  LGain: TD3ChannelGainCalculator;
  LInput: TD3ChannelInput;
  LState: TD3ChannelState;
  LResult: TD3ChannelGain;
  LFade: TD3SoundFade;
  LClassFades: array[0..3] of TD3SoundFade;
  LClass: Integer;
  LSeed: Cardinal;
  LMix: TArray<Single>;
  LShorts: TArray<SmallInt>;
  LSamples: TArray<Single>;
  LLine: string;
  LWords: TArray<string>;
  LSpeakers: Integer;
  LCount: Integer;
  LOffset: Integer;
  LIndex: Integer;
  LText: string;
begin
  Result := TStringList.Create;
  LCvars := TD3SoundCvars.Defaults;
  LGain := TD3ChannelGainCalculator.Create(LCvars);
  try
    LInput := Default(TD3ChannelInput);
    LInput.ListenerAxis := TIdMat3.Identity;
    LState := Default(TD3ChannelState);
    LFade.Clear;
    for LClass := 0 to High(LClassFades) do
      LClassFades[LClass].Clear;
    LClass := 0;
    LSeed := 0;
    SetLength(LMix, 6 * MIX_BLOCK);
    SetLength(LShorts, 6 * MIX_BLOCK);
    SetLength(LSamples, 2 * MIX_BLOCK);
    for LLine in AScenario do
    begin
      if (LLine = '') or LLine.StartsWith('#') then
        Continue;
      Result.Add('CMD ' + LLine);
      LWords := LLine.Split([' ']);
      if LWords[0] = 'cvars' then
      begin
        LCvars.VolumeDb := HexFloat(LWords[1]);
        LCvars.QuadraticFalloff := LWords[2] <> '0';
        LCvars.UseOcclusion := LWords[3] <> '0';
        LCvars.DotBias6 := HexFloat(LWords[4]);
        LCvars.MinVolume6 := HexFloat(LWords[5]);
        LCvars.DotBias2 := HexFloat(LWords[6]);
        LCvars.MinVolume2 := HexFloat(LWords[7]);
        LCvars.SpatializationDecay := HexFloat(LWords[8]);
        LCvars.SubFraction := HexFloat(LWords[9]);
        LCvars.GlobalFraction := HexFloat(LWords[10]);
        LCvars.ClipVolumes := LWords[11] <> '0';
        LCvars.PlayDefaultSound := LWords[12] <> '0';
        LGain.Free;
        LGain := TD3ChannelGainCalculator.Create(LCvars);
      end
      else if LWords[0] = 'listener' then
      begin
        LInput.ListenerPrivateId := StrToInt(LWords[1]);
        LInput.ListenerPosition := TIdVec3.Create(HexFloat(LWords[2]), HexFloat(LWords[3]), HexFloat(LWords[4]));
        LInput.ListenerAxis := TIdMat3.Create(HexFloat(LWords[5]), HexFloat(LWords[6]), HexFloat(LWords[7]),
          HexFloat(LWords[8]), HexFloat(LWords[9]), HexFloat(LWords[10]), HexFloat(LWords[11]),
          HexFloat(LWords[12]), HexFloat(LWords[13]));
      end
      else if LWords[0] = 'emitter' then
      begin
        LInput.EmitterListenerId := StrToInt(LWords[1]);
        LInput.EmitterOrigin := TIdVec3.Create(HexFloat(LWords[2]), HexFloat(LWords[3]), HexFloat(LWords[4]));
        LInput.SpatializedOrigin := TIdVec3.Create(HexFloat(LWords[5]), HexFloat(LWords[6]), HexFloat(LWords[7]));
        LInput.RealDistance := HexFloat(LWords[8]);
        LInput.Distance := HexFloat(LWords[9]);
      end
      else if LWords[0] = 'channel' then
      begin
        LInput.SoundShaderFlags := StrToInt(LWords[1]);
        LInput.VolumeDb := HexFloat(LWords[2]);
        LInput.MinDistance := HexFloat(LWords[3]);
        LInput.MaxDistance := HexFloat(LWords[4]);
        LInput.SpeakerMask := StrToInt(LWords[5]);
        LInput.LeadinVolumeDb := HexFloat(LWords[6]);
        LInput.SampleChannels := StrToInt(LWords[7]);
        LInput.SampleIsDefault := LWords[8] <> '0';
        LInput.SampleLength44kHz := StrToInt(LWords[9]);
        LInput.Trigger44kHzTime := StrToInt(LWords[10]);
        LSeed := Cardinal(StrToInt(LWords[11]));
        LClass := StrToInt(LWords[12]);
        LState := Default(TD3ChannelState);
        LFade.Clear;
      end
      else if LWords[0] = 'fade' then
      begin
        LFade.FadeStart44kHz := StrToInt(LWords[1]);
        LFade.FadeEnd44kHz := StrToInt(LWords[2]);
        LFade.FadeStartVolume := HexFloat(LWords[3]);
        LFade.FadeEndVolume := HexFloat(LWords[4]);
      end
      else if LWords[0] = 'classfade' then
      begin
        LIndex := StrToInt(LWords[1]);
        LClassFades[LIndex].FadeStart44kHz := StrToInt(LWords[2]);
        LClassFades[LIndex].FadeEnd44kHz := StrToInt(LWords[3]);
        LClassFades[LIndex].FadeStartVolume := HexFloat(LWords[4]);
        LClassFades[LIndex].FadeEndVolume := HexFloat(LWords[5]);
      end
      else if LWords[0] = 'clear' then
        FillChar(LMix[0], StrToInt(LWords[1]) * MIX_BLOCK * SizeOf(Single), 0)
      else if LWords[0] = 'block' then
      begin
        // as TD3SoundWorld.AddChannelContribution: the fades at that time, the gain, the samples, the mixing
        LInput.Current44kHz := StrToInt(LWords[1]);
        LSpeakers := StrToInt(LWords[2]);
        LInput.NumSpeakers := LSpeakers;
        LInput.ChannelFadeDb := LFade.FadeDbAt44kHz(LInput.Current44kHz);
        LInput.ClassFadeDb := LClassFades[LClass].FadeDbAt44kHz(LInput.Current44kHz);
        LResult := LGain.Calculate(LInput, LState);
        if LResult.Audible then
        begin
          LOffset := LInput.Current44kHz - LInput.Trigger44kHzTime;
          LCount := MIX_BLOCK;
          if LInput.SampleChannels = 2 then
          begin
            LOffset := LOffset * 2;
            LCount := MIX_BLOCK * 2;
          end;
          // the formula of the fake GatherChannelSamples of the harness
          for LIndex := 0 to LCount - 1 do
            LSamples[LIndex] := Integer((Cardinal(LOffset + LIndex) * Cardinal(2654435761) + LSeed * 40503) shr 16)
              - 32768;
          TD3SpeakerMixer.Mix(LSpeakers, LInput.SampleChannels = 2, @LMix[0], @LSamples[0], LState.LastV,
            LResult.Ears);
          LState.LastV := LResult.Ears;
        end;
        LText := Format('BLOCK %d %s', [Ord(LResult.Audible), FloatBits(LState.LastVolume)]);
        for LIndex := 0 to 5 do
          LText := LText + ' ' + FloatBits(LState.LastV[LIndex]);
        Result.Add(LText);
      end
      else if LWords[0] = 'flush' then
      begin
        LCount := StrToInt(LWords[1]) * MIX_BLOCK;
        TD3SpeakerMixer.ToSamples(@LShorts[0], @LMix[0], LCount);
        // the 16 probes of the harness: the floats, then the samples
        LText := 'MIX';
        for LIndex := 0 to PROBES - 1 do
          LText := LText + ' ' + FloatBits(LMix[Int64(LIndex) * (LCount - 1) div (PROBES - 1)]);
        for LIndex := 0 to PROBES - 1 do
          LText := LText + ' ' + IntToStr(LShorts[Int64(LIndex) * (LCount - 1) div (PROBES - 1)]);
        Result.Add(LText);
      end
      else if LWords[0] = 'db' then
        Result.Add(Format('DB %s %s', [LWords[1], FloatBits(LGain.DbToScale(HexFloat(LWords[1])))]))
      else
        Result.Add('ERROR unknown command');
    end;
  finally
    LGain.Free;
  end;
end;

class function TTestD3SoundMixGolden.Ulps(const AExpected, AActual: Single): Int64;
var
  LExpected: Int64;
  LActual: Int64;
begin
  // the distance in units in the last place, across zero too (the bits as a line of integers)
  LExpected := PInteger(@AExpected)^;
  LActual := PInteger(@AActual)^;
  if LExpected < 0 then
    LExpected := Int64(Low(Integer)) - LExpected;
  if LActual < 0 then
    LActual := Int64(Low(Integer)) - LActual;
  Result := Abs(LExpected - LActual);
end;

procedure TTestD3SoundMixGolden.Check(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LLine: Integer;
  LExpectedWords: TArray<string>;
  LActualWords: TArray<string>;
  LWord: Integer;
  LExpected: Single;
  LValue: Single;
  LDistance: Int64;
  LGood: Boolean;
  LLargest: Int64;
  LUnequal: Integer;
  LUnequalSamples: Integer;
begin
  LLargest := 0;
  LUnequal := 0;
  LUnequalSamples := 0;
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(SArea, 'scenarios\' + AName + '.scn'));
  try
    LGolden := TTestFiles.Lines(TTestFiles.DataFile(SArea, 'golden\' + AName + '.golden.txt'));
    try
      LActual := Run(LScenario);
      try
        Assert.AreEqual(LGolden.Count, LActual.Count, Format(SLineCount, [AName, LGolden.Count, LActual.Count]));
        for LLine := 0 to LGolden.Count - 1 do
        begin
          if LGolden[LLine] = LActual[LLine] then
            Continue;
          LExpectedWords := LGolden[LLine].Split([' ']);
          LActualWords := LActual[LLine].Split([' ']);
          // a command, the flag of a block, the input of a dB: equal; a float or a sample: within the tolerance
          LGood := (Length(LExpectedWords) = Length(LActualWords)) and (LExpectedWords[0] <> 'CMD') and
            ((LExpectedWords[0] = 'MIX') or (LExpectedWords[1] = LActualWords[1]));
          for LWord := 1 to High(LExpectedWords) do
          begin
            if not LGood then
              Break;
            if (LExpectedWords[LWord] = LActualWords[LWord]) or ((LWord = 1) and (LExpectedWords[0] <> 'MIX')) then
              Continue;
            if (LExpectedWords[0] = 'MIX') and (LWord > PROBES) then
            begin
              Inc(LUnequalSamples);
              LGood := Abs(StrToInt(LExpectedWords[LWord]) - StrToInt(LActualWords[LWord])) <= MAX_SAMPLE_DIFFERENCE;
              Continue;
            end;
            LExpected := HexFloat(LExpectedWords[LWord]);
            LValue := HexFloat(LActualWords[LWord]);
            LDistance := Ulps(LExpected, LValue);
            Inc(LUnequal);
            if LDistance > LLargest then
              LLargest := LDistance;
            if LExpectedWords[0] = 'MIX' then
              LGood := Abs(LExpected - LValue) <= MAX_MIX_ABSOLUTE + MAX_MIX_RELATIVE * Abs(LExpected)
            else
              LGood := LDistance <= MAX_VOLUME_ULPS;
          end;
          if not LGood then
            Assert.Fail(Format(SLineDiffers, [AName, LLine + 1, LGolden[LLine], LActual[LLine]]));
        end;
        System.Writeln(Format(SSummary, [AName, LGolden.Count, LUnequal, LLargest, LUnequalSamples]));
      finally
        LActual.Free;
      end;
    finally
      LGolden.Free;
    end;
  finally
    LScenario.Free;
  end;
end;

procedure TTestD3SoundMixGolden.DovrebbeDareIDecibelDelC;
begin
  Check('db');
end;

procedure TTestD3SoundMixGolden.DovrebbeDareIBordiDelMixaggioDelC;
begin
  Check('edges');
end;

procedure TTestD3SoundMixGolden.DovrebbeMescolareICanaliCasualiComeIlC;
begin
  Check('mix');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundMixGolden);

end.
