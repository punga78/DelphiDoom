{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - music backend of the MIDI files (played with MCI)       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Music.MidiFileBackend;

interface

uses
  DelphiDoom.Audio.Types,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Platform.Intf,
  DelphiDoom.Engine.Music.Intf,
  DelphiDoom.Engine.Music.BackendBase;

type
  /// <summary>
  ///   A standard MIDI file is written to a temporary file and played from there. It plays at
  ///   once when it is registered. Starting it closes the midi stream of the MUS songs
  /// </summary>
  TMidiFileMusicBackend = class(TEngineMusicBackendBase)
  strict private
    FTempFiles: ITempFiles;
    FMidiStream: IEngineMidiStream;
    FLog: ILog;
  protected
    /// <summary>The log that receives the warning of a song that can not be played</summary>
    property Log: ILog read FLog;
    /// <summary>A new temporary file for a song, deleted when the engine shuts down</summary>
    function NewSongFile: string;
    /// <summary>Plays a file; false if the file could not be made</summary>
    procedure PlayFile(const AFileName: string);
    /// <summary>Closes the midi stream of the MUS songs before a file plays</summary>
    procedure CloseMidiStream;
  public
    /// <summary>
    ///   ATempFiles gives the file a song is written to; AMidiStream is the stream of the MUS songs.
    ///   ALog receives the warning of a song that can not be played;
    ///   EArgumentNilException if one of them is nil
    /// </summary>
    constructor Create(const ATempFiles: ITempFiles; const AMidiStream: IEngineMidiStream;
      const ALog: ILog);
    procedure Initialize; override;
    procedure Shutdown; override;
    function Register(AData: Pointer; ASize: Integer;
      out AContext: NativeInt): TMusicRegisterResult; override;
    procedure Stop(AContext: NativeInt); override;
    procedure Pause(AContext: NativeInt); override;
    procedure Resume(AContext: NativeInt); override;
    procedure SetVolume(AVolume: Integer); override;
    procedure Process; override;
    procedure PrepareForNewSong; override;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  m_base,
  i_midi,
  s_sound;

{ TMidiFileMusicBackend }

constructor TMidiFileMusicBackend.Create(const ATempFiles: ITempFiles;
  const AMidiStream: IEngineMidiStream; const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('TMidiFileMusicBackend.Create(): ALog is nil');
  FLog := ALog;
  if not Assigned(ATempFiles) then
    raise EArgumentNilException.Create('TMidiFileMusicBackend.Create(): ATempFiles is nil');
  if not Assigned(AMidiStream) then
    raise EArgumentNilException.Create('TMidiFileMusicBackend.Create(): AMidiStream is nil');
  FTempFiles := ATempFiles;
  FMidiStream := AMidiStream;
end;

procedure TMidiFileMusicBackend.CloseMidiStream;
begin
  FMidiStream.Close;
end;

function TMidiFileMusicBackend.NewSongFile: string;
begin
  Result := FTempFiles.NewTempFile(_GAME + '.mid');
end;

procedure TMidiFileMusicBackend.Initialize;
begin
  TMidiRoutines.I_InitMidi;
end;

procedure TMidiFileMusicBackend.Shutdown;
begin
  TMidiRoutines.I_StopMidi;
  TMidiRoutines.I_ShutDownMidi;
end;

procedure TMidiFileMusicBackend.PlayFile(const AFileName: string);
begin
  TMidiRoutines.I_PlayMidi(AFileName);
  TMidiRoutines.I_SetMusicVolumeMidi(TSoundRoutines.snd_MusicVolume);
end;

function TMidiFileMusicBackend.Register(AData: Pointer; ASize: Integer;
  out AContext: NativeInt): TMusicRegisterResult;
var
  LFileName: string;
  LFile: file;
  LDone: boolean;
begin
  AContext := 0;
  if not ((ASize > 4) and (PLongWord(AData)^ = MThd)) then
  begin
    Result := TMusicRegisterResult.NotRecognized;
    Exit;
  end;

  CloseMidiStream;

  LFileName := NewSongFile;

  LDone := TDelphiRoutines.fopen(LFile, LFileName, fCreate);
  if LDone then
  begin
    {$I-}
    BlockWrite(LFile, AData^, ASize);
    close(LFile);
    {$I+}
    LDone := IOResult = 0;
  end;

  if not LDone then
  begin
    Log.Warning('I_RegisterSong(): Could not initialize MCI'#13#10);
    Result := TMusicRegisterResult.Failed;
    Exit;
  end;

  PlayFile(LFileName);
  Result := TMusicRegisterResult.Registered;
end;

procedure TMidiFileMusicBackend.Stop(AContext: NativeInt);
begin
  TMidiRoutines.I_StopMidi;
end;

procedure TMidiFileMusicBackend.Pause(AContext: NativeInt);
begin
  TMidiRoutines.I_PauseMidi;
end;

procedure TMidiFileMusicBackend.Resume(AContext: NativeInt);
begin
  TMidiRoutines.I_ResumeMidi;
end;

procedure TMidiFileMusicBackend.SetVolume(AVolume: Integer);
begin
  TMidiRoutines.I_SetMusicVolumeMidi(AVolume);
end;

procedure TMidiFileMusicBackend.Process;
begin
  TMidiRoutines.I_ProcessMidi;
end;

procedure TMidiFileMusicBackend.PrepareForNewSong;
begin
  TMidiRoutines.I_StopMidi;
end;

end.
