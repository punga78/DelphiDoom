{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom audio library - the mixer (the channels of SDL_mixer: the  }
{  sounds, the music that is hooked, the volumes) Derived from OpenXcom (the   }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomAudio.Mixer;

interface

uses
  System.SysUtils, System.SyncObjs, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomAudio.Intf,
  DelphiDoom.AudioMix.StereoChannelVoice, DelphiDoom.AudioMix.LevelMeter;

type
  /// <summary>
  ///   Mix_OpenAudio, Mix_AllocateChannels(16), Mix_ReserveChannels(4) and the hook of the music: IXcomAudioDevice
  ///   for the effects (a sound goes to the first free channel from 4 to 15, none free: it is dropped as
  ///   Mix_PlayChannel does), IXcomChannelMixer for the battlescape (a chosen channel, loops, position, the volume of
  ///   each channel), IXcomMusicSink for the music and IXcomPcmSource for the output that asks for samples from its
  ///   own thread. The calls from the game and the callback of the output never run together
  /// </summary>
  /// <remarks>
  ///   The sounds of PlayWave come with the volume applied (TXcomGame.PlaySound), those of PlayChannel take the volume
  ///   of their channel as Mix_Volume does. A SetVolume with no sound and no interface volume (backgroundMute) silences
  ///   the sounds of PlayWave too
  /// </remarks>
  TXcomMixer = class(TInterfacedObject, IXcomAudioDevice, IXcomChannelMixer, IXcomMusicSink, IXcomPcmSource,
    IXcomMixerMeter)
  strict private
    const
      CHANNEL_COUNT = 16;
      RESERVED_CHANNELS = 4;
      AMBIENT_CHANNEL = 3;
      MAX_VOLUME = 128;
    var
      FOutput: IXcomPcmOutput;
      FRate: Integer;
      FDecoder: IXcomSampleDecoder;
      FLock: TCriticalSection;
      FChannels: array[0..CHANNEL_COUNT - 1] of TPcmStereoChannelVoice;
      FChannelVolume: array[0..CHANNEL_COUNT - 1] of Integer;
      FAmbientVolume: Double;
      FSilenced: Boolean;
      FTrack: IXcomMusicTrack;
      FPaused: Boolean;
      FMusicVolume: Single;
      FTemp: TArray<SmallInt>;
      FStats: TXcomMixerStatistics;
      FMeter: TPcmLevelMeter;
      FOpen: Boolean;
    procedure Start(AIndex: Integer; const ASamples: TArray<SmallInt>; ALoops: Integer; ABaked: Boolean);
  public
    /// <param name="AOutput">Where the mix goes (nil: nothing plays, as with no audio device)</param>
    /// <param name="ARate">Options::audioSampleRate</param>
    /// <param name="ADecoder">Reads the sound files (Mix_LoadWAV_RW); EArgumentNilException when nil</param>
    /// <summary>Creates the mixer that writes to the PCM output at the given rate and decodes with the decoder.</summary>
    constructor Create(const AOutput: IXcomPcmOutput; ARate: Integer; const ADecoder: IXcomSampleDecoder);
    destructor Destroy; override;
    /// <summary>Mix_OpenAudio: opens the output; false when there is none, and the game goes on without sound</summary>
    function Open: Boolean;
    /// <summary>Closes the mixer and its output.</summary>
    procedure Close;
    /// <summary>Tells whether the audio device is available.</summary>
    function IsAvailable: Boolean;
    /// <summary>Sets the volume of sounds, music and interface sounds.</summary>
    procedure SetVolume(ASound, AMusic, AUi: Integer);
    /// <summary>Plays a wave on a free channel.</summary>
    procedure PlayWave(const AWave: TBytes);
    /// <summary>Plays a wave on the given channel for the given number of loops and returns the channel used.</summary>
    function PlayChannel(const AWave: TBytes; AChannel, ALoops: Integer): Integer;
    /// <summary>Sets the angle and the distance of a channel.</summary>
    procedure SetPosition(AChannel, AAngle, ADistance: Integer);
    /// <summary>Stops the channel.</summary>
    procedure HaltChannel(AChannel: Integer);
    /// <summary>Tells whether the channel is playing.</summary>
    function IsChannelPlaying(AChannel: Integer): Boolean;
    /// <summary>Sets the volume of the channel.</summary>
    procedure SetChannelVolume(AChannel, AVolume: Integer);
    /// <summary>Returns a free channel reserved for interface sounds.</summary>
    function FreeInterfaceChannel: Integer;
    /// <summary>Sets the volume of the ambient sound.</summary>
    procedure SetAmbientVolume(AValue: Double);
    /// <summary>Plays the music track, looping the given number of times.</summary>
    procedure PlayTrack(const ATrack: IXcomMusicTrack; ALoop: Integer);
    /// <summary>Stops the music track.</summary>
    procedure StopTrack;
    /// <summary>Pauses or resumes the music track.</summary>
    procedure PauseTrack(APaused: Boolean);
    /// <summary>Returns the track that is playing.</summary>
    function CurrentTrack: IXcomMusicTrack;
    /// <summary>The callback of the audio: fills the buffer with the sounds and the music</summary>
    procedure Render(ABuffer: PByte; ABytes: Integer);
    /// <summary>Returns the statistics of the mixer.</summary>
    function Statistics: TXcomMixerStatistics;
    /// <summary>The number of channels that play a sound now</summary>
    function ActiveChannels: Integer;
    /// <summary>The sample rate of the mixer.</summary>
    property Rate: Integer read FRate;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomEngine.Volume, DelphiDoom.XcomAudio.Types, DelphiDoom.AudioMix.Saturation;

{ TXcomMixer }

constructor TXcomMixer.Create(const AOutput: IXcomPcmOutput; ARate: Integer; const ADecoder: IXcomSampleDecoder);
var
  LIndex: Integer;
begin
  inherited Create;
  if not Assigned(ADecoder) then
    raise EArgumentNilException.Create('ADecoder');
  FOutput := AOutput;
  FRate := ARate;
  FDecoder := ADecoder;
  FLock := TCriticalSection.Create;
  FMeter := TPcmLevelMeter.Create;
  FMusicVolume := 1;
  // Game::setVolume without a battle: the ambience is half of the sounds
  FAmbientVolume := 0.5;
  for LIndex := 0 to CHANNEL_COUNT - 1 do
  begin
    FChannelVolume[LIndex] := MAX_VOLUME;
    FChannels[LIndex] := TPcmStereoChannelVoice.Create;
  end;
end;

destructor TXcomMixer.Destroy;
var
  LIndex: Integer;
begin
  Close;
  FTrack := nil;
  for LIndex := 0 to CHANNEL_COUNT - 1 do
    FChannels[LIndex].Free;
  FMeter.Free;
  FLock.Free;
  inherited Destroy;
end;

function TXcomMixer.Open: Boolean;
begin
  if not Assigned(FOutput) then
    Exit(False);
  if not FOpen then
    FOpen := FOutput.Open(FRate, Self);
  Result := FOpen;
end;

procedure TXcomMixer.Close;
begin
  if FOpen then
  begin
    // the output stops asking for samples before the mixer goes
    FOutput.Close;
    FOpen := False;
  end;
end;

function TXcomMixer.IsAvailable: Boolean;
begin
  Result := FOpen;
end;

procedure TXcomMixer.SetVolume(ASound, AMusic, AUi: Integer);
var
  LValue: Integer;
  LIndex: Integer;
begin
  FLock.Enter;
  try
    if ASound >= 0 then
    begin
      // Game::setVolume: every channel, then the ambience channel
      LValue := TXcomVolume.Mixer(ASound);
      for LIndex := 0 to CHANNEL_COUNT - 1 do
        FChannelVolume[LIndex] := LValue;
      FChannelVolume[AMBIENT_CHANNEL] := Trunc(LValue * FAmbientVolume);
      FSilenced := (ASound = 0) and (AUi = 0);
    end;
    if AUi >= 0 then
    begin
      FChannelVolume[1] := TXcomVolume.Mixer(AUi);
      FChannelVolume[2] := TXcomVolume.Mixer(AUi);
    end;
    // the sounds come with the volume applied (TXcomGame.PlaySound); the music is scaled when it is rendered
    if AMusic >= 0 then
      FMusicVolume := TXcomVolume.Exponent(AMusic);
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.Start(AIndex: Integer; const ASamples: TArray<SmallInt>; ALoops: Integer; ABaked: Boolean);
begin
  FChannels[AIndex].Start(ASamples, ALoops, ABaked);
  Inc(FStats.SoundsStarted);
end;

procedure TXcomMixer.PlayWave(const AWave: TBytes);
var
  LSamples: TArray<SmallInt>;
  LIndex: Integer;
begin
  if not FOpen then
    Exit;
  if not FDecoder.TryDecode(AWave, FRate, LSamples) then
    Exit;
  FLock.Enter;
  try
    for LIndex := RESERVED_CHANNELS to CHANNEL_COUNT - 1 do
      if not FChannels[LIndex].Active then
      begin
        Start(LIndex, LSamples, 0, True);
        Exit;
      end;
  finally
    FLock.Leave;
  end;
end;

function TXcomMixer.PlayChannel(const AWave: TBytes; AChannel, ALoops: Integer): Integer;
var
  LSamples: TArray<SmallInt>;
  LIndex: Integer;
begin
  Result := -1;
  if (not FOpen) or (AChannel >= CHANNEL_COUNT) or (AChannel < -1) then
    Exit;
  if not FDecoder.TryDecode(AWave, FRate, LSamples) then
    Exit;
  FLock.Enter;
  try
    if AChannel >= 0 then
    begin
      Start(AChannel, LSamples, ALoops, False);
      Exit(AChannel);
    end;
    for LIndex := RESERVED_CHANNELS to CHANNEL_COUNT - 1 do
      if not FChannels[LIndex].Active then
      begin
        Start(LIndex, LSamples, ALoops, False);
        Exit(LIndex);
      end;
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.SetPosition(AChannel, AAngle, ADistance: Integer);
var
  LPan: Double;
  LDistance: Single;
begin
  if (AChannel < 0) or (AChannel >= CHANNEL_COUNT) then
    Exit;
  // angle modulo 360, 0 in front, 90 to the right, 270 to the left: the other side fades out completely at 90
  LPan := Sin(DegToRad(Abs(AAngle) mod 360));
  LDistance := (255 - EnsureRange(ADistance, 0, 255)) / 255;
  FLock.Enter;
  try
    FChannels[AChannel].SetGains((1 - Max(0, LPan)) * LDistance, (1 + Min(0, LPan)) * LDistance);
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.HaltChannel(AChannel: Integer);
var
  LIndex: Integer;
begin
  FLock.Enter;
  try
    for LIndex := 0 to CHANNEL_COUNT - 1 do
      if (AChannel < 0) or (AChannel = LIndex) then
      begin
        FChannels[LIndex].Halt;
      end;
  finally
    FLock.Leave;
  end;
end;

function TXcomMixer.IsChannelPlaying(AChannel: Integer): Boolean;
begin
  Result := False;
  if (AChannel < 0) or (AChannel >= CHANNEL_COUNT) then
    Exit;
  FLock.Enter;
  try
    Result := FChannels[AChannel].Active;
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.SetChannelVolume(AChannel, AVolume: Integer);
var
  LIndex: Integer;
begin
  AVolume := EnsureRange(AVolume, 0, MAX_VOLUME);
  FLock.Enter;
  try
    for LIndex := 0 to CHANNEL_COUNT - 1 do
      if (AChannel < 0) or (AChannel = LIndex) then
        FChannelVolume[LIndex] := AVolume;
  finally
    FLock.Leave;
  end;
end;

function TXcomMixer.FreeInterfaceChannel: Integer;
var
  LIndex: Integer;
begin
  Result := -1;
  FLock.Enter;
  try
    for LIndex := 1 to 2 do
      if not FChannels[LIndex].Active then
        Exit(LIndex);
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.SetAmbientVolume(AValue: Double);
begin
  FLock.Enter;
  try
    FAmbientVolume := AValue;
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.PlayTrack(const ATrack: IXcomMusicTrack; ALoop: Integer);
begin
  FLock.Enter;
  try
    if Assigned(FTrack) and (FTrack <> ATrack) then
      FTrack.Stop;
    FTrack := ATrack;
    FPaused := False;
    if Assigned(FTrack) then
      FTrack.Start(ALoop);
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.StopTrack;
begin
  FLock.Enter;
  try
    if Assigned(FTrack) then
      FTrack.Stop;
    FTrack := nil;
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.PauseTrack(APaused: Boolean);
begin
  FLock.Enter;
  try
    FPaused := APaused;
  finally
    FLock.Leave;
  end;
end;

function TXcomMixer.CurrentTrack: IXcomMusicTrack;
begin
  FLock.Enter;
  try
    Result := FTrack;
  finally
    FLock.Leave;
  end;
end;

procedure TXcomMixer.Render(ABuffer: PByte; ABytes: Integer);
var
  LCount: Integer;
  LChannel: Integer;
begin
  if (ABytes <= 0) or ((ABytes and 3) <> 0) then
    raise EXcomAudioException.Create(SXcomBufferNotWhole);
  LCount := ABytes div 2;
  FillChar(ABuffer^, ABytes, 0);
  FLock.Enter;
  try
    if Assigned(FTrack) and (not FPaused) then
    begin
      if Length(FTemp) < LCount then
        SetLength(FTemp, LCount);
      FillChar(FTemp[0], ABytes, 0);
      FTrack.Render(@FTemp[0], ABytes, FMusicVolume);
      TPcmSaturation.AddSaturated(PSmallInt(ABuffer), @FTemp[0], LCount);
    end;
    for LChannel := 0 to CHANNEL_COUNT - 1 do
      FChannels[LChannel].Render(PSmallInt(ABuffer), LCount, FChannelVolume[LChannel] / MAX_VOLUME, FSilenced);
    FMeter.Measure(PSmallInt(ABuffer), ABytes div 4);
    Inc(FStats.RenderedBytes, ABytes);
  finally
    FLock.Leave;
  end;
end;

function TXcomMixer.Statistics: TXcomMixerStatistics;
begin
  FLock.Enter;
  try
    Result := FStats;
    Result.Peak := FMeter.Peak;
    Result.Rms := FMeter.Rms;
  finally
    FLock.Leave;
  end;
end;

function TXcomMixer.ActiveChannels: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  FLock.Enter;
  try
    for LIndex := 0 to CHANNEL_COUNT - 1 do
      if FChannels[LIndex].Active then
        Inc(Result);
  finally
    FLock.Leave;
  end;
end;

end.
