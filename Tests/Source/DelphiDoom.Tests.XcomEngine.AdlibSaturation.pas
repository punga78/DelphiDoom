{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom audio library - the sum of an Adlib      }
{  track on TPcmSaturation of Framework\AudioMix against a copy of the loop    }
{  it had before (issue #259): the same samples, byte by byte                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.AdlibSaturation;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('xcom')]
  TTestXcomEngineAdlibSaturation = class
  public
    [Test]
    procedure DovrebbeDareGliStessiCampioniDelVecchioCicloSuBufferACaso;
    [Test]
    procedure DovrebbeTagliareAgliEstremiComeIlVecchioCiclo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.XcomAdlib.Intf, DelphiDoom.XcomAudio.Intf, DelphiDoom.XcomAudio.AdlibTrack,
  DelphiDoom.Tests.XcomEngine.AudioFakes;

const
  SEEDS = 40;
  STEPS = 20;
  MAX_FRAMES = 1024;

type
  /// <summary>An Adlib player that renders the samples it is given, one after the other, and never ends</summary>
  TSequenceAdlibPlayer = class(TInterfacedObject, IXcomAdlibPlayer)
  strict private
    FSamples: TArray<SmallInt>;
    FPosition: Integer;
  public
    constructor Create(const ASamples: TArray<SmallInt>);
    procedure Load(const ASong: TBytes);
    procedure Play(AVolume: Single);
    procedure Stop;
    procedure Fade;
    function IsPlaying: Boolean;
    procedure SetTempo(AValue: Integer);
    procedure SetVolume(AValue: Integer);
    function Polyphony: Integer;
    procedure SaveState(AIndex: Integer);
    procedure LoadState(AIndex: Integer);
    function PendingBytes: Integer;
    procedure Render(const ABuffer: TArray<SmallInt>; ABytes: Integer; AVolume: Single);
  end;

{ TSequenceAdlibPlayer }

constructor TSequenceAdlibPlayer.Create(const ASamples: TArray<SmallInt>);
begin
  inherited Create;
  FSamples := ASamples;
end;

procedure TSequenceAdlibPlayer.Load(const ASong: TBytes);
begin
end;

procedure TSequenceAdlibPlayer.Play(AVolume: Single);
begin
end;

procedure TSequenceAdlibPlayer.Stop;
begin
end;

procedure TSequenceAdlibPlayer.Fade;
begin
end;

function TSequenceAdlibPlayer.IsPlaying: Boolean;
begin
  Result := True;
end;

procedure TSequenceAdlibPlayer.SetTempo(AValue: Integer);
begin
end;

procedure TSequenceAdlibPlayer.SetVolume(AValue: Integer);
begin
end;

function TSequenceAdlibPlayer.Polyphony: Integer;
begin
  Result := 0;
end;

procedure TSequenceAdlibPlayer.SaveState(AIndex: Integer);
begin
end;

procedure TSequenceAdlibPlayer.LoadState(AIndex: Integer);
begin
end;

function TSequenceAdlibPlayer.PendingBytes: Integer;
begin
  Result := 0;
end;

procedure TSequenceAdlibPlayer.Render(const ABuffer: TArray<SmallInt>; ABytes: Integer; AVolume: Single);
var
  LIndex: Integer;
begin
  for LIndex := 0 to ABytes div 2 - 1 do
  begin
    ABuffer[LIndex] := FSamples[FPosition];
    FPosition := (FPosition + 1) mod Length(FSamples);
  end;
end;

/// <summary>The loop of TXcomAdlibTrack.Render before issue #259, copied as it was</summary>
procedure LegacyAddSaturated(ABuffer: PSmallInt; const ASamples: TArray<SmallInt>; ABytes: Integer);
var
  LIndex: Integer;
  LSum: Integer;
begin
  for LIndex := 0 to ABytes div 2 - 1 do
  begin
    LSum := Integer(ABuffer^) + Integer(ASamples[LIndex]);
    if LSum > 32767 then
      LSum := 32767
    else if LSum < -32768 then
      LSum := -32768;
    ABuffer^ := SmallInt(LSum);
    Inc(ABuffer);
  end;
end;

/// <summary>A 16 bit sample from a xorshift state: one in eight is an end of the range</summary>
function NextSample(var AState: Cardinal): SmallInt;
begin
  AState := AState xor (AState shl 13);
  AState := AState xor (AState shr 17);
  AState := AState xor (AState shl 5);
  case AState and 15 of
    0:
      Result := 32767;
    1:
      Result := -32768;
  else
    Result := SmallInt(Word(AState shr 8));
  end;
end;

/// <summary>Renders ASteps blocks of the track over ABuffer and the old loop over a copy, and compares them</summary>
procedure CompareRenders(const APlayerSamples: TArray<SmallInt>; var AState: Cardinal; ASteps: Integer;
  const AContext: string);
var
  LTrack: IXcomMusicTrack;
  LActual: TArray<SmallInt>;
  LExpected: TArray<SmallInt>;
  LStep: Integer;
  LBytes: Integer;
  LIndex: Integer;
  LPosition: Integer;
  LSamples: TArray<SmallInt>;
begin
  LTrack := TXcomAdlibTrack.Create(TSequenceAdlibPlayer.Create(APlayerSamples), TFakeSettings.Create,
    TBytes.Create(1), 1);
  LTrack.Start(-1);
  LPosition := 0;
  for LStep := 1 to ASteps do
  begin
    LBytes := (1 + Integer(AState mod MAX_FRAMES)) * 4;
    SetLength(LActual, LBytes div 2);
    SetLength(LSamples, LBytes div 2);
    for LIndex := 0 to High(LActual) do
    begin
      LActual[LIndex] := NextSample(AState);
      LSamples[LIndex] := APlayerSamples[LPosition];
      LPosition := (LPosition + 1) mod Length(APlayerSamples);
    end;
    LExpected := Copy(LActual);
    LegacyAddSaturated(@LExpected[0], LSamples, LBytes);
    LTrack.Render(@LActual[0], LBytes, 1);
    Assert.IsTrue(CompareMem(@LExpected[0], @LActual[0], LBytes),
      Format('%s, passo %d: campioni diversi dal vecchio ciclo', [AContext, LStep]));
  end;
end;

{ TTestXcomEngineAdlibSaturation }

procedure TTestXcomEngineAdlibSaturation.DovrebbeDareGliStessiCampioniDelVecchioCicloSuBufferACaso;
var
  LSeed: Integer;
  LState: Cardinal;
  LPlayerSamples: TArray<SmallInt>;
  LIndex: Integer;
begin
  for LSeed := 1 to SEEDS do
  begin
    LState := Cardinal((UInt64(LSeed) * 2654435761) and $FFFFFFFF) or 1;
    SetLength(LPlayerSamples, 997);
    for LIndex := 0 to High(LPlayerSamples) do
      LPlayerSamples[LIndex] := NextSample(LState);
    CompareRenders(LPlayerSamples, LState, STEPS, Format('seme %d', [LSeed]));
  end;
end;

procedure TTestXcomEngineAdlibSaturation.DovrebbeTagliareAgliEstremiComeIlVecchioCiclo;
var
  LTrack: IXcomMusicTrack;
  LBuffer: TArray<SmallInt>;
begin
  LTrack := TXcomAdlibTrack.Create(TSequenceAdlibPlayer.Create(TArray<SmallInt>.Create(1, -1, 32767, -32768)),
    TFakeSettings.Create, TBytes.Create(1), 1);
  LTrack.Start(-1);
  LBuffer := TArray<SmallInt>.Create(32767, -32768, 32767, -32768);
  LTrack.Render(@LBuffer[0], 8, 1);
  Assert.AreEqual(32767, Integer(LBuffer[0]), 'sopra il massimo');
  Assert.AreEqual(-32768, Integer(LBuffer[1]), 'sotto il minimo');
  Assert.AreEqual(32767, Integer(LBuffer[2]), 'massimo piu'' massimo');
  Assert.AreEqual(-32768, Integer(LBuffer[3]), 'minimo piu'' minimo');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomEngineAdlibSaturation);

end.
