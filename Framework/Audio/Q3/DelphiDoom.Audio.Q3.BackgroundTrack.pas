{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio library - Quake III sound, the background track           }
{  Based on the Quake III Arena GPL Source Code (id Software)                  }
{  Copyright (C) 1999-2005 Id Software, Inc.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Audio.Q3.BackgroundTrack;
{$I DelphiDoom.Audio.inc}

interface

uses
  System.SysUtils, DelphiDoom.Sndfile.Intf, DelphiDoom.Audio.Q3.Intf,
  DelphiDoom.Audio.Q3.State, DelphiDoom.Audio.Q3.RawStream;

type
  /// <summary>
  ///   S_StartBackgroundTrack, S_UpdateBackgroundTrack and S_StopBackgroundTrack of
  ///   snd_dma.c: a file of music (the intro, then the loop over and over) fed to the raw
  ///   samples of the mixer a piece per frame, as much as the ring has room for, at the
  ///   volume of s_musicvolume (with the smoothing of the C, which settles at two thirds
  ///   of the variable)
  /// </summary>
  /// <remarks>
  ///   Differences from the original: the file is read and decoded whole when it starts
  ///   (the last one is kept, so a loop does not decode again); any sound of the ISndfile
  ///   is accepted, so also the Ogg Vorbis of ioquake3, and a missing ".wav" is looked for
  ///   as ".ogg" and the other way round, as ioquake3 does with its codecs; 8 bit stereo
  ///   samples are unsigned (the C reads them as signed); a piece of no frames ends the
  ///   work of the frame (with a rate below the one of the device the C loops for ever)
  /// </remarks>
  TQ3BackgroundTrack = class(TInterfacedObject, IQ3BackgroundMusic)
  strict private
    FState: TQ3SoundState;
    FRaw: TQ3RawStream;
    FSndfile: ISndfile;
    FFiles: IQ3SoundFileSource;
    FWarn: TProc<string>;
    // the decoded file that was read last, interleaved
    FSamples: TArray<SmallInt>;
    FSamplesName: string;
    FRate: Integer;
    FChannels: Integer;
    // frames already given to the mixer
    FPosition: Integer;
    FPlaying: Boolean;
    FLoopName: string;
    // the static musicVolume of S_UpdateBackgroundTrack
    FVolume: Single;
    procedure Warn(const AText: string);
    function ReadTrack(const AName: string; out ABytes: TBytes): Boolean;
    function Load(const AName: string): Boolean;
  public
    /// <summary>
    ///   AState and ARaw are the ones of the sound system (not owned); AWarn takes the
    ///   lines the C prints and can be nil
    /// </summary>
    constructor Create(AState: TQ3SoundState; ARaw: TQ3RawStream; const ASndfile: ISndfile;
      const AFiles: IQ3SoundFileSource; const AWarn: TProc<string>);
    /// <inheritdoc/>
    procedure Start(const AIntro, ALoop: string);
    /// <inheritdoc/>
    procedure ClearLoop;
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    procedure Update;
    /// <inheritdoc/>
    function IsPlaying: Boolean;
  end;

implementation

uses
  DelphiDoom.Audio.Q3.Types;

const
  // MAX_QPATH of q_shared.h
  MAX_PATH_LENGTH = 64;
  // the bytes that S_UpdateBackgroundTrack reads at most at a time
  CHUNK_BYTES = 30000;
  MAX_FRAMES = $4000000;
  WAVE_EXTENSION = '.wav';
  OGG_EXTENSION = '.ogg';

resourcestring
  SQ3MusicNotFound = '^3WARNING: couldn''t open music file %s';
  SQ3MusicNotReadable = '^3WARNING: the music file %s is not a sound of one or two channels';
  SQ3MusicFormat = '^3WARNING: music file %s is not 22k stereo';

{ TQ3BackgroundTrack }

constructor TQ3BackgroundTrack.Create(AState: TQ3SoundState; ARaw: TQ3RawStream;
  const ASndfile: ISndfile; const AFiles: IQ3SoundFileSource; const AWarn: TProc<string>);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(ARaw) then
    raise EArgumentNilException.Create('ARaw');
  if not Assigned(ASndfile) then
    raise EArgumentNilException.Create('ASndfile');
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FState := AState;
  FRaw := ARaw;
  FSndfile := ASndfile;
  FFiles := AFiles;
  FWarn := AWarn;
  FVolume := 0.5;
end;

procedure TQ3BackgroundTrack.Warn(const AText: string);
begin
  if Assigned(FWarn) then
    FWarn(AText);
end;

function TQ3BackgroundTrack.ReadTrack(const AName: string; out ABytes: TBytes): Boolean;
var
  LExtension: string;
begin
  if FFiles.ReadFile(AName, ABytes) then
    Exit(True);
  LExtension := ExtractFileExt(AName);
  if SameText(LExtension, WAVE_EXTENSION) then
    Result := FFiles.ReadFile(ChangeFileExt(AName, OGG_EXTENSION), ABytes)
  else if SameText(LExtension, OGG_EXTENSION) then
    Result := FFiles.ReadFile(ChangeFileExt(AName, WAVE_EXTENSION), ABytes)
  else
    Result := False;
end;

function TQ3BackgroundTrack.Load(const AName: string): Boolean;
var
  LBytes: TBytes;
  LSound: ISoundFile;
  LInfo: TSoundFileInfo;
  LRead: Int64;
begin
  if Assigned(FSamples) and SameText(AName, FSamplesName) then
    Exit(True);
  Result := False;
  if not ReadTrack(AName, LBytes) then
  begin
    Warn(Format(SQ3MusicNotFound, [AName]));
    Exit;
  end;
  FSamples := nil;
  FSamplesName := '';
  if (Length(LBytes) = 0) or (FSndfile.OpenMemory(@LBytes[0], Length(LBytes), LSound) <> SNDFILE_OK) or
    (LSound.GetInfo(LInfo) <> SNDFILE_OK) or (LInfo.Channels < 1) or (LInfo.Channels > 2) or
    (LInfo.Frames < 1) or (LInfo.Frames > MAX_FRAMES) or (LInfo.SampleRate <= 0) then
  begin
    Warn(Format(SQ3MusicNotReadable, [AName]));
    Exit;
  end;
  SetLength(FSamples, LInfo.Frames * LInfo.Channels);
  LRead := 0;
  if (LSound.ReadShort(@FSamples[0], LInfo.Frames, LRead) <> SNDFILE_OK) or (LRead < 1) then
  begin
    FSamples := nil;
    Warn(Format(SQ3MusicNotReadable, [AName]));
    Exit;
  end;
  // what really decodes may be less than what the header says
  SetLength(FSamples, LRead * LInfo.Channels);
  FChannels := LInfo.Channels;
  FRate := LInfo.SampleRate;
  FSamplesName := AName;
  Result := True;
end;

procedure TQ3BackgroundTrack.Start(const AIntro, ALoop: string);
var
  LName, LLoop: string;
begin
  LLoop := ALoop;
  if LLoop = '' then
    LLoop := AIntro;
  // nothing to play: the track that runs goes on
  if AIntro = '' then
    Exit;
  FLoopName := Copy(LLoop, 1, MAX_PATH_LENGTH - 1);
  LName := Copy(AIntro, 1, MAX_PATH_LENGTH - 5);
  // COM_DefaultExtension
  if LName.LastIndexOf('.') <= LName.LastIndexOf('/') then
    LName := LName + WAVE_EXTENSION;
  // the track of before is closed; s_rawend stays
  FPlaying := False;
  if not Load(LName) then
    Exit;
  if (FChannels <> 2) or (FRate <> 22050) then
    Warn(Format(SQ3MusicFormat, [LName]));
  FPosition := 0;
  FPlaying := True;
end;

procedure TQ3BackgroundTrack.ClearLoop;
begin
  FLoopName := '';
end;

procedure TQ3BackgroundTrack.Stop;
begin
  if not FPlaying then
    Exit;
  FPlaying := False;
  FState.RawEnd := 0;
end;

procedure TQ3BackgroundTrack.Update;
var
  LFree, LFrames: Integer;
  LLoop: string;
begin
  if (not FPlaying) or (not FState.SoundStarted) or FState.SoundMuted or (FState.Dma.Speed <= 0) then
    Exit;

  FVolume := Single(FVolume + FState.MusicVolume * Single(2)) / Single(4);
  // don't bother playing anything if the music volume is 0
  if FVolume <= 0 then
    Exit;

  if FState.RawEnd < FState.SoundTime then
    FState.RawEnd := FState.SoundTime;

  while FState.RawEnd < FState.SoundTime + Q3_MAX_RAW_SAMPLES do
  begin
    LFree := Q3_MAX_RAW_SAMPLES - (FState.RawEnd - FState.SoundTime);
    LFrames := Int64(LFree) * FRate div FState.Dma.Speed;
    // don't try and read past the end of the file, nor more than the buffer of the C
    if LFrames > Length(FSamples) div FChannels - FPosition then
      LFrames := Length(FSamples) div FChannels - FPosition;
    if LFrames > CHUNK_BYTES div (FChannels * SizeOf(SmallInt)) then
      LFrames := CHUNK_BYTES div (FChannels * SizeOf(SmallInt));
    if LFrames <= 0 then
      Exit;

    FRaw.RawSamples(LFrames, FRate, SizeOf(SmallInt), FChannels,
      PByte(@FSamples[FPosition * FChannels]), FVolume);
    Inc(FPosition, LFrames);

    if FPosition >= Length(FSamples) div FChannels then
    begin
      if FLoopName = '' then
      begin
        FPlaying := False;
        Exit;
      end;
      // a copy: Start writes the name of the loop
      LLoop := FLoopName;
      Start(LLoop, LLoop);
      if not FPlaying then
        Exit;
    end;
  end;
end;

function TQ3BackgroundTrack.IsPlaying: Boolean;
begin
  Result := FPlaying;
end;

end.
