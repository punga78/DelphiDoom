{******************************************************************************}
{                                                                              }
{  DelphiDoom: fakes for the tests of the music and of the sounds of Games\War }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.MusicFakes;

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Music.Types, DelphiDoom.War.Music.Intf,
  DelphiDoom.War.MusicDevice.Intf, DelphiDoom.War.MusicSynth.Intf, DelphiDoom.War.MusicTimeline.Intf,
  DelphiDoom.War.Sound.Intf,
  DelphiDoom.War.Audio.Types, DelphiDoom.War.Audio.Intf;

type
  /// <summary>A synth that writes down its calls as text (the same format as war_music_ref.c) and adds a constant to the samples</summary>
  TFakeMusicSynth = class(TInterfacedObject, IWarMusicSynth)
  strict private
    FCalls: TStringList;
    FRendered: Integer;
    FLevel: SmallInt;
  public
    /// <summary>A synth that adds ALevel to every sample it renders.</summary>
    constructor Create(ALevel: SmallInt = 0);
    destructor Destroy; override;
    /// <summary>Records the call as "PC".</summary>
    procedure ProgramChange(AChannel, AProgram: Integer; AIsDrums: Boolean);
    /// <summary>Records the call as "ON" with the bits of the velocity.</summary>
    procedure NoteOn(AChannel, AKey: Integer; AVelocity: Single);
    /// <summary>Records the call as "OF".</summary>
    procedure NoteOff(AChannel, AKey: Integer);
    /// <summary>Records the call as "PB".</summary>
    procedure PitchBend(AChannel, AValue: Integer);
    /// <summary>Records the call as "CC".</summary>
    procedure ControlChange(AChannel, AController, AValue: Integer);
    /// <summary>Records the call as "AO".</summary>
    procedure AllNotesOff;
    /// <summary>Adds the level to the samples and counts them.</summary>
    procedure Render(ABuffer: PSmallInt; ASampleCount: Integer);
    /// <summary>One line for each call, with the number of samples rendered until then: "pos ON ch key bits"</summary>
    property Calls: TStringList read FCalls;
    /// <summary>Number of samples rendered.</summary>
    property Rendered: Integer read FRendered;
  end;

  /// <summary>A synth that is also a device: it writes down the gains and the resets the player gives it</summary>
  TFakeDeviceSynth = class(TFakeMusicSynth, IWarMusicDevice)
  public
    Gains: TArray<Integer>;
    Resets: Integer;
    /// <summary>Records the gain.</summary>
    procedure SetGain(AGain: Integer);
    /// <summary>Counts the reset.</summary>
    procedure ResetChannels;
  end;

  /// <summary>A timeline that gives the events it is given (and refuses what it is told to)</summary>
  TFakeMusicTimeline = class(TInterfacedObject, IWarMusicTimeline)
  strict private
    FEvents: TArray<TWarMusicEvent>;
    FNext: Integer;
    FAccepts: Boolean;
  public
    LoadCount: Integer;
    RewindCount: Integer;
    /// <summary>A timeline that gives AEvents; AAccepts is what Load answers.</summary>
    constructor Create(const AEvents: TArray<TWarMusicEvent>; AAccepts: Boolean = True);
    /// <summary>Counts the load, goes back to the first event and returns the answer chosen.</summary>
    function Load(const AMidi: TBytes): Boolean;
    /// <summary>The next event; False with an empty event when they are over.</summary>
    function TryNext(out AEvent: TWarMusicEvent): Boolean;
    /// <summary>Goes back to the first event and counts it.</summary>
    procedure Rewind;
  end;

  /// <summary>A generator that gives the numbers it is given in order, and writes down the limits it was asked for</summary>
  TScriptedRandom = class(TInterfacedObject, IWarRandom)
  strict private
    FValues: TArray<Integer>;
    FIndex: Integer;
  public
    Limits: TArray<Integer>;
    /// <summary>A generator that gives AValues in order.</summary>
    constructor Create(const AValues: array of Integer);
    /// <summary>Records the limit and gives the next value, 0 when they are over.</summary>
    function Below(ALimit: Integer): Integer;
  end;

  /// <summary>A mixer that only writes down what it is asked to play</summary>
  TFakeSoundMixer = class(TInterfacedObject, IWarSoundMixer)
  strict private
    FPlayed: TArray<Integer>;
    FStopped: TArray<Integer>;
    FNextHandle: Integer;
  public
    /// <summary>What Mix adds to every sample</summary>
    Level: SmallInt;
    /// <summary>Records the sound and returns a new handle; nothing is played.</summary>
    function Play(ASoundIndex: Integer; ALoop: Boolean): Integer;
    /// <summary>Same as Play: the position is ignored.</summary>
    function PlayAt(ASoundIndex: Integer; AX, AY: Single; ALoop: Boolean): Integer;
    /// <summary>Records the handle stopped.</summary>
    procedure Stop(AHandle: Integer);
    /// <summary>Does nothing.</summary>
    procedure StopAll;
    /// <summary>Does nothing.</summary>
    procedure SetViewport(AX, AY, AWidth, AHeight: Single);
    /// <summary>Does nothing.</summary>
    procedure SetVolume(AVolume: Single; AEnabled: Boolean);
    /// <summary>Does nothing.</summary>
    procedure SetSilenced(ASilenced: Boolean);
    /// <summary>Adds Level to every sample.</summary>
    procedure Mix(ABuffer: PSmallInt; ASampleCount: Integer);
    /// <summary>Sounds played minus handles stopped.</summary>
    function ActiveVoices: Integer;
    /// <summary>The sounds played, in order.</summary>
    property Played: TArray<Integer> read FPlayed;
    /// <summary>The handles stopped, in order.</summary>
    property Stopped: TArray<Integer> read FStopped;
  end;

implementation

{ TFakeMusicSynth }

constructor TFakeMusicSynth.Create(ALevel: SmallInt);
begin
  inherited Create;
  FCalls := TStringList.Create;
  FLevel := ALevel;
end;

destructor TFakeMusicSynth.Destroy;
begin
  FCalls.Free;
  inherited;
end;

procedure TFakeMusicSynth.ProgramChange(AChannel, AProgram: Integer; AIsDrums: Boolean);
begin
  FCalls.Add(Format('%d PC %d %d %d', [FRendered, AChannel, AProgram, Ord(AIsDrums)]));
end;

procedure TFakeMusicSynth.NoteOn(AChannel, AKey: Integer; AVelocity: Single);
var
  LBits: Cardinal;
begin
  Move(AVelocity, LBits, SizeOf(LBits));
  FCalls.Add(Format('%d ON %d %d %s', [FRendered, AChannel, AKey, LowerCase(IntToHex(LBits, 8))]));
end;

procedure TFakeMusicSynth.NoteOff(AChannel, AKey: Integer);
begin
  FCalls.Add(Format('%d OF %d %d', [FRendered, AChannel, AKey]));
end;

procedure TFakeMusicSynth.PitchBend(AChannel, AValue: Integer);
begin
  FCalls.Add(Format('%d PB %d %d', [FRendered, AChannel, AValue]));
end;

procedure TFakeMusicSynth.ControlChange(AChannel, AController, AValue: Integer);
begin
  FCalls.Add(Format('%d CC %d %d %d', [FRendered, AChannel, AController, AValue]));
end;

procedure TFakeMusicSynth.AllNotesOff;
begin
  FCalls.Add(Format('%d AO', [FRendered]));
end;

procedure TFakeDeviceSynth.SetGain(AGain: Integer);
begin
  Gains := Gains + [AGain];
end;

procedure TFakeDeviceSynth.ResetChannels;
begin
  Inc(Resets);
end;

procedure TFakeMusicSynth.Render(ABuffer: PSmallInt; ASampleCount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to ASampleCount - 1 do
  begin
    ABuffer^ := ABuffer^ + FLevel;
    Inc(ABuffer);
  end;
  Inc(FRendered, ASampleCount);
end;

{ TFakeMusicTimeline }

constructor TFakeMusicTimeline.Create(const AEvents: TArray<TWarMusicEvent>; AAccepts: Boolean);
begin
  inherited Create;
  FEvents := AEvents;
  FAccepts := AAccepts;
end;

function TFakeMusicTimeline.Load(const AMidi: TBytes): Boolean;
begin
  Inc(LoadCount);
  FNext := 0;
  Result := FAccepts;
end;

function TFakeMusicTimeline.TryNext(out AEvent: TWarMusicEvent): Boolean;
begin
  Result := FNext <= High(FEvents);
  if Result then
  begin
    AEvent := FEvents[FNext];
    Inc(FNext);
  end
  else
    AEvent := Default(TWarMusicEvent);
end;

procedure TFakeMusicTimeline.Rewind;
begin
  Inc(RewindCount);
  FNext := 0;
end;

{ TScriptedRandom }

constructor TScriptedRandom.Create(const AValues: array of Integer);
var
  LIndex: Integer;
begin
  inherited Create;
  SetLength(FValues, Length(AValues));
  for LIndex := 0 to High(AValues) do
    FValues[LIndex] := AValues[LIndex];
end;

function TScriptedRandom.Below(ALimit: Integer): Integer;
begin
  SetLength(Limits, Length(Limits) + 1);
  Limits[High(Limits)] := ALimit;
  if FIndex < Length(FValues) then
    Result := FValues[FIndex]
  else
    Result := 0;
  Inc(FIndex);
end;

{ TFakeSoundMixer }

function TFakeSoundMixer.Play(ASoundIndex: Integer; ALoop: Boolean): Integer;
begin
  Inc(FNextHandle);
  SetLength(FPlayed, Length(FPlayed) + 1);
  FPlayed[High(FPlayed)] := ASoundIndex;
  Result := FNextHandle;
end;

function TFakeSoundMixer.PlayAt(ASoundIndex: Integer; AX, AY: Single; ALoop: Boolean): Integer;
begin
  Result := Play(ASoundIndex, ALoop);
end;

procedure TFakeSoundMixer.Stop(AHandle: Integer);
begin
  SetLength(FStopped, Length(FStopped) + 1);
  FStopped[High(FStopped)] := AHandle;
end;

procedure TFakeSoundMixer.StopAll;
begin
end;

procedure TFakeSoundMixer.SetViewport(AX, AY, AWidth, AHeight: Single);
begin
end;

procedure TFakeSoundMixer.SetVolume(AVolume: Single; AEnabled: Boolean);
begin
end;

procedure TFakeSoundMixer.SetSilenced(ASilenced: Boolean);
begin
end;

procedure TFakeSoundMixer.Mix(ABuffer: PSmallInt; ASampleCount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to ASampleCount - 1 do
  begin
    ABuffer^ := ABuffer^ + Level;
    Inc(ABuffer);
  end;
end;

function TFakeSoundMixer.ActiveVoices: Integer;
begin
  Result := Length(FPlayed) - Length(FStopped);
end;

end.
