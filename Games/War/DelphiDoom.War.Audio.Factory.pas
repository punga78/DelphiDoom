{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the factory of the audio                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Audio.Factory;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.GameHost.Audio.Intf, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf, DelphiDoom.War.Audio.Intf,
  DelphiDoom.War.AudioLibrary.Intf, DelphiDoom.War.MusicConverter.Intf, DelphiDoom.War.Music.Intf;

type
  /// <summary>
  ///   The only place that knows the concrete classes of the audio. In its own unit so that who uses the archive
  ///   and the graphics of Games\War does not need Framework\Audio\Midi\Xmi and Framework\Sistema\GameHost
  /// </summary>
  TWarAudioFactory = class
  public
    /// <summary>The converter of the songs: TXmiConverter of Framework\Audio\Midi\Xmi</summary>
    class function CreateMusicConverter: IWarMusicConverter; static;
    /// <summary>The sounds and songs of an archive</summary>
    class function CreateLibrary(const AArchive: IWarArchive; const ACatalog: IWarCatalog): IWarAudioLibrary; overload; static;
    /// <summary>The same with another converter (a fake in a test)</summary>
    class function CreateLibrary(const AArchive: IWarArchive; const ACatalog: IWarCatalog;
      const AConverter: IWarMusicConverter): IWarAudioLibrary; overload; static;
    /// <summary>Creates a sound mixer over the audio library.</summary>
    class function CreateMixer(const ALibrary: IWarAudioLibrary): IWarSoundMixer; static;
    /// <summary>The mixer for IGameHostPcmOutput.Open(WAR_PLAYBACK_RATE, ...)</summary>
    class function CreatePcmSource(const AMixer: IWarSoundMixer): IGameHostPcmSource; overload; static;
    /// <summary>The same with a song mixed under the effects</summary>
    class function CreatePcmSource(const AMixer: IWarSoundMixer; const AMusic: IWarMusicPlayer): IGameHostPcmSource;
      overload; static;
  end;

implementation

uses
  DelphiDoom.War.Audio.XmiMusicConverter, DelphiDoom.War.Audio.Records, DelphiDoom.War.Audio.Mixer,
  DelphiDoom.War.Audio.PcmSource;

{ TWarAudioFactory }

class function TWarAudioFactory.CreateMusicConverter: IWarMusicConverter;
begin
  Result := TWarXmiMusicConverter.Create;
end;

class function TWarAudioFactory.CreateLibrary(const AArchive: IWarArchive; const ACatalog: IWarCatalog): IWarAudioLibrary;
begin
  Result := CreateLibrary(AArchive, ACatalog, CreateMusicConverter);
end;

class function TWarAudioFactory.CreateLibrary(const AArchive: IWarArchive; const ACatalog: IWarCatalog;
  const AConverter: IWarMusicConverter): IWarAudioLibrary;
begin
  Result := TWarAudioLibrary.Create(AArchive, ACatalog, AConverter);
end;

class function TWarAudioFactory.CreateMixer(const ALibrary: IWarAudioLibrary): IWarSoundMixer;
begin
  Result := TWarSoundMixer.Create(ALibrary);
end;

class function TWarAudioFactory.CreatePcmSource(const AMixer: IWarSoundMixer): IGameHostPcmSource;
begin
  Result := TWarPcmSource.Create(AMixer);
end;

class function TWarAudioFactory.CreatePcmSource(const AMixer: IWarSoundMixer;
  const AMusic: IWarMusicPlayer): IGameHostPcmSource;
begin
  Result := TWarPcmSource.Create(AMixer, AMusic);
end;

end.
