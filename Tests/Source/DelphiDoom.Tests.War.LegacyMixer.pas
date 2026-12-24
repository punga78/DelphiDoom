{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of War.LegacyMixer                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{ LEGACY COPY (parity tests of issue 228): DelphiDoom.War.Audio.Mixer as it was before it moved to Framework\AudioMix, commit b6fedafb. Do not tidy. }
unit DelphiDoom.Tests.War.LegacyMixer;

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.Generics.Collections, DelphiDoom.War.Audio.Types,
  DelphiDoom.War.Audio.Intf, DelphiDoom.War.AudioLibrary.Intf, DelphiDoom.Tests.AudioMix.LegacyWaveVoice;

type
  /// <summary>
  ///   The voices that play now. Called by two threads (the game starts and stops voices, the audio output mixes):
  ///   every method takes a lock. The voices of the original are entities of the world, removed by the main
  ///   thread when the audio thread says so; here a finished voice is removed by Mix itself
  /// </summary>
  TLegacyWarSoundMixer = class(TInterfacedObject, IWarSoundMixer)
  strict private
    type
      TVoice = class
        Handle: Integer;
        Wave: TLegacyWaveVoice;
        Positional: Boolean;
        X, Y: Single;
        destructor Destroy; override;
      end;
  strict private
    FLibrary: IWarAudioLibrary;
    FLock: TCriticalSection;
    FVoices: TObjectList<TVoice>;
    FNextHandle: Integer;
    FViewportX, FViewportY, FViewportWidth, FViewportHeight: Single;
    FVolume: Single;
    FEnabled: Boolean;
    FSilenced: Boolean;
    function Start(ASoundIndex: Integer; ALoop, APositional: Boolean; AX, AY: Single): Integer;
    function VolumeOf(AVoice: TVoice): Single;
  public
    /// <summary>Mixer that takes its sounds from ALibrary; raises EWarException when it is nil.</summary>
    constructor Create(const ALibrary: IWarAudioLibrary);
    destructor Destroy; override;
    /// <summary>Starts a voice heard at full volume and returns its handle.</summary>
    function Play(ASoundIndex: Integer; ALoop: Boolean): Integer;
    /// <summary>Starts a voice placed at (AX, AY), attenuated outside the viewport, and returns its handle.</summary>
    function PlayAt(ASoundIndex: Integer; AX, AY: Single; ALoop: Boolean): Integer;
    /// <summary>Removes the voice with that handle.</summary>
    procedure Stop(AHandle: Integer);
    /// <summary>Removes every voice.</summary>
    procedure StopAll;
    /// <summary>Sets the visible area used for the volume of the placed voices.</summary>
    procedure SetViewport(AX, AY, AWidth, AHeight: Single);
    /// <summary>Sets the volume, clamped to 0..1, and whether sounds are enabled.</summary>
    procedure SetVolume(AVolume: Single; AEnabled: Boolean);
    /// <summary>While silenced Mix adds nothing.</summary>
    procedure SetSilenced(ASilenced: Boolean);
    /// <summary>Adds the voices to the buffer in the order they were started, saturating.</summary>
    procedure Mix(ABuffer: PSmallInt; ASampleCount: Integer);
    /// <summary>Number of voices that are playing.</summary>
    function ActiveVoices: Integer;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Audio.Attenuation;

const
  SNilAudioLibrary = 'The audio library of the mixer is nil';

{ TLegacyWarSoundMixer.TVoice }

destructor TLegacyWarSoundMixer.TVoice.Destroy;
begin
  Wave.Free;
  inherited;
end;

{ TLegacyWarSoundMixer }

constructor TLegacyWarSoundMixer.Create(const ALibrary: IWarAudioLibrary);
begin
  inherited Create;
  if not Assigned(ALibrary) then
    raise EWarException.Create(SNilAudioLibrary);
  FLibrary := ALibrary;
  FLock := TCriticalSection.Create;
  FVoices := TObjectList<TVoice>.Create(True);
  FNextHandle := 1;
  // wa_initAudio: musicVolume and soundVolume are 1 and both enabled
  FVolume := 1;
  FEnabled := True;
end;

destructor TLegacyWarSoundMixer.Destroy;
begin
  FVoices.Free;
  FLock.Free;
  inherited;
end;

function TLegacyWarSoundMixer.Start(ASoundIndex: Integer; ALoop, APositional: Boolean; AX, AY: Single): Integer;
var
  LVoice: TVoice;
  LSound: TWarPcmBuffer;
begin
  // decoded outside the lock: it can take a while the first time
  LSound := FLibrary.GetSound(ASoundIndex);
  LVoice := TVoice.Create;
  LVoice.Wave := TLegacyWaveVoice.Create(LSound.Data, ALoop);
  LVoice.Positional := APositional;
  LVoice.X := AX;
  LVoice.Y := AY;
  FLock.Enter;
  try
    LVoice.Handle := FNextHandle;
    Inc(FNextHandle);
    FVoices.Add(LVoice);
    Result := LVoice.Handle;
  finally
    FLock.Leave;
  end;
end;

function TLegacyWarSoundMixer.Play(ASoundIndex: Integer; ALoop: Boolean): Integer;
begin
  Result := Start(ASoundIndex, ALoop, False, 0, 0);
end;

function TLegacyWarSoundMixer.PlayAt(ASoundIndex: Integer; AX, AY: Single; ALoop: Boolean): Integer;
begin
  Result := Start(ASoundIndex, ALoop, True, AX, AY);
end;

procedure TLegacyWarSoundMixer.Stop(AHandle: Integer);
var
  LIndex: Integer;
begin
  FLock.Enter;
  try
    for LIndex := FVoices.Count - 1 downto 0 do
      if FVoices[LIndex].Handle = AHandle then
        FVoices.Delete(LIndex);
  finally
    FLock.Leave;
  end;
end;

procedure TLegacyWarSoundMixer.StopAll;
begin
  FLock.Enter;
  try
    FVoices.Clear;
  finally
    FLock.Leave;
  end;
end;

procedure TLegacyWarSoundMixer.SetViewport(AX, AY, AWidth, AHeight: Single);
begin
  FLock.Enter;
  try
    FViewportX := AX;
    FViewportY := AY;
    FViewportWidth := AWidth;
    FViewportHeight := AHeight;
  finally
    FLock.Leave;
  end;
end;

procedure TLegacyWarSoundMixer.SetVolume(AVolume: Single; AEnabled: Boolean);
begin
  FLock.Enter;
  try
    // CLAMP(volume, 0, 1) of wg_setMusicVolume
    if AVolume < 0 then
      AVolume := 0
    else if AVolume > 1 then
      AVolume := 1;
    FVolume := AVolume;
    FEnabled := AEnabled;
  finally
    FLock.Leave;
  end;
end;

procedure TLegacyWarSoundMixer.SetSilenced(ASilenced: Boolean);
begin
  FLock.Enter;
  try
    FSilenced := ASilenced;
  finally
    FLock.Leave;
  end;
end;

function TLegacyWarSoundMixer.VolumeOf(AVoice: TVoice): Single;
var
  LSoundVolume: Single;
begin
  if FEnabled then
    LSoundVolume := FVolume
  else
    LSoundVolume := 0;
  Result := LSoundVolume;
  if AVoice.Positional then
    // the original gives a voice outside the viewport 0.75 * (...) whatever the sound volume, so a muted sound
    // is still heard from afar: here the factor scales the sound volume (the same where the volume is 1)
    Result := LSoundVolume * TWarSoundAttenuation.Factor(FViewportX, FViewportY, FViewportWidth, FViewportHeight,
      AVoice.X, AVoice.Y);
end;

procedure TLegacyWarSoundMixer.Mix(ABuffer: PSmallInt; ASampleCount: Integer);
var
  LIndex: Integer;
  LVoice: TVoice;
begin
  FLock.Enter;
  try
    if FSilenced or (ASampleCount <= 0) then
      Exit;
    // in the order they were started: the sum saturates, so the order is part of the result
    LIndex := 0;
    while LIndex < FVoices.Count do
    begin
      LVoice := FVoices[LIndex];
      if LVoice.Wave.Mix(ABuffer, ASampleCount, VolumeOf(LVoice)) then
        FVoices.Delete(LIndex)
      else
        Inc(LIndex);
    end;
  finally
    FLock.Leave;
  end;
end;

function TLegacyWarSoundMixer.ActiveVoices: Integer;
begin
  FLock.Enter;
  try
    Result := FVoices.Count;
  finally
    FLock.Leave;
  end;
end;

end.
