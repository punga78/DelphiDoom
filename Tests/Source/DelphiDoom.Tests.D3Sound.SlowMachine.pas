{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - a slow machine with a sound   }
{  card that plays in its time                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.SlowMachine;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.Clock.Intf, DelphiDoom.Tests.D3Sound.FakePcmOutput;

type
  /// <summary>
  ///   The clock of a machine where every reading of the time costs AStepMilliseconds (the program reads it a few
  ///   times a frame: the frames are slower than the 16 ms of a tic) and its sound card, a fake without a thread,
  ///   plays as the time goes: 44100 frames of two speakers a second, pulled from the source when the time moves
  /// </summary>
  TD3SlowMachineClock = class(TInterfacedObject, IClock)
  strict private
    const
      FREQUENCY = 44100;
      SPEAKERS = 2;
    var
      FStepMilliseconds: Integer;
      FCard: TFakePcmOutput;
      FMilliseconds: Int64;
      FPlayedFrames: Int64;
      FReadings: Integer;
    procedure Advance(const AMilliseconds: Integer);
  public
    /// <summary>Every reading costs AStepMilliseconds; ACard (not owned) plays while it is open</summary>
    constructor Create(const AStepMilliseconds: Integer; const ACard: TFakePcmOutput);
    /// <summary>The time, after the cost of the reading</summary>
    function Seconds: Double;
    /// <summary>Steps of the time, after the cost of the reading</summary>
    function Steps(ARate: Integer): Integer;
    /// <summary>Scaled steps of the time, after the cost of the reading</summary>
    function ScaledSteps(ARate, AScale: Integer): Integer;
    /// <summary>The time moves on (the card plays it)</summary>
    procedure Sleep(AMilliseconds: Integer);
    /// <summary>As Sleep</summary>
    procedure Wait(AMilliseconds: Integer);
    /// <summary>The time of the machine in milliseconds</summary>
    property Milliseconds: Int64 read FMilliseconds;
    /// <summary>The readings of the time</summary>
    property Readings: Integer read FReadings;
  end;

implementation

{ TD3SlowMachineClock }

constructor TD3SlowMachineClock.Create(const AStepMilliseconds: Integer; const ACard: TFakePcmOutput);
begin
  inherited Create;
  FStepMilliseconds := AStepMilliseconds;
  FCard := ACard;
end;

procedure TD3SlowMachineClock.Advance(const AMilliseconds: Integer);
var
  LTarget: Int64;
begin
  Inc(FMilliseconds, AMilliseconds);
  LTarget := FMilliseconds * FREQUENCY div 1000;
  // a closed card plays nothing: the time it lost is not played later
  if not FCard.IsOpen then
  begin
    FPlayedFrames := LTarget;
    Exit;
  end;
  if LTarget > FPlayedFrames then
    FCard.Pull(Integer(LTarget - FPlayedFrames) * SPEAKERS);
  FPlayedFrames := LTarget;
end;

function TD3SlowMachineClock.Seconds: Double;
begin
  Inc(FReadings);
  Advance(FStepMilliseconds);
  Result := FMilliseconds / 1000;
end;

function TD3SlowMachineClock.Steps(ARate: Integer): Integer;
begin
  Result := Trunc(Seconds * ARate);
end;

function TD3SlowMachineClock.ScaledSteps(ARate, AScale: Integer): Integer;
begin
  Result := Trunc(Seconds * ARate * AScale);
end;

procedure TD3SlowMachineClock.Sleep(AMilliseconds: Integer);
begin
  if AMilliseconds > 0 then
    Advance(AMilliseconds);
end;

procedure TD3SlowMachineClock.Wait(AMilliseconds: Integer);
begin
  Sleep(AMilliseconds);
end;

end.
