{******************************************************************************}
{                                                                              }
{  Warcraft32: the composition root of the program                             }
{                                                                              }
{  The only place that knows the classes of Games\War that make the game, and  }
{  the adapters of this folder (window, sound device, file of the saved game): }
{  it opens DATA.WAR, makes the sound, the game of the scenes and the session  }
{  that saves it, and runs the loop                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Composition;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf, DelphiDoom.War.Graphics.Intf,
  DelphiDoom.War.Graphics.Types,
  DelphiDoom.War.Font.Intf, DelphiDoom.War.Campaign.Intf, DelphiDoom.War.Cinematic.Intf,
  DelphiDoom.War.Audio.Intf, DelphiDoom.War.AudioLibrary.Intf,
  DelphiDoom.War.Music.Intf, DelphiDoom.War.MusicSynth.Intf, DelphiDoom.Midi.Output.Intf,
  DelphiDoom.War.Ui.Intf, DelphiDoom.War.Ui.Game, DelphiDoom.War.App.Options, DelphiDoom.War.App.Settings,
  DelphiDoom.War.App.SceneAudio, DelphiDoom.War.App.SessionTypes, DelphiDoom.War.App.Session;

type
  /// <summary>
  ///   One run of the program. Everything the game needs is made here from the options and handed down as interfaces;
  ///   nothing below this unit knows a concrete class of the others. The data are in a folder that the player gives
  ///   (-data): DATA.WAR is a commercial file and is not in the repository
  /// </summary>
  TWarComposition = class
  strict private
    FOptions: TWarAppOptions;
    FExecutableFolder: string;
    FWrite: TProc<string>;
    FCatalog: IWarCatalog;
    FArchive: IWarArchive;
    FGraphics: IWarGraphics;
    FMetrics: IWarFontMetrics;
    FImages: TArray<TWarImage>;
    FCampaigns: IWarCampaigns;
    FLibrary: IWarAudioLibrary;
    FMixer: IWarSoundMixer;
    FMusic: IWarMusicPlayer;
    /// <summary>The MIDI device of the songs; nil when the songs have none (-music none, headless, script, no sound)</summary>
    FMidiOutput: IMidiShortOutput;
    FSceneAudio: IWarSceneAudio;
    FSceneAudioObject: TWarSceneAudio;
    FSettings: TWarAppSettings;
    FDataSize: Cardinal;
    /// <summary>The folder of DATA.WAR: the animations (CAVE1.WAR and the others) are files next to it</summary>
    FDataFolder: string;
    FCinematics: IWarCinematicDirector;
    constructor Create(const AOptions: TWarAppOptions; const AExecutableFolder: string; const AWrite: TProc<string>);
    procedure Say(const AText: string);
    function SettingsPath: string;
    function QuickSlotPath: string;
    procedure LoadData;
    procedure CreateAudio;
    /// <summary>The synth of the songs: the MIDI of Windows when the program plays sound in a window, the silent one else</summary>
    function CreateMusicSynth: IWarMusicSynth;
    procedure LoadSettings;
    procedure SaveSettings(const AGame: IWarGameSettings);
    function MakeUiGame(const AStart: TWarSessionStart; const ARequests: IWarSessionRequests;
      const AAudio: IWarSceneAudio): TWarUiGame;
    function MakeSessionGame(const AStart: TWarSessionStart; const ARequests: IWarSessionRequests): IWarSessionGame;
    procedure SaveShot(const APixels: TArray<Byte>; AWidth, AHeight: Integer);
    procedure WriteAudioStatistics(AHost: TObject);
    function RunScript: Integer;
    procedure LoadAtStart(const ASession: TWarSession);
    function RunSession: Integer;
    function Execute: Integer;
  public
    /// <summary>
    ///   Runs the program: returns the frames played (a script counts its own). Whatever cannot start (no DATA.WAR, no
    ///   fonts, a saved game that is not usable) is an exception with a message that says what to do
    /// </summary>
    class function Run(const AOptions: TWarAppOptions; const AExecutableFolder: string;
      const AWrite: TProc<string>): Integer; static;
  end;

implementation

uses
  System.Classes, System.IOUtils, System.Diagnostics, DelphiDoom.Clock.Intf,
  DelphiDoom.Clock.TimerResolutionLease.Intf, DelphiDoom.Clock.Factory,
  DelphiDoom.Configuration.Factory,
  DelphiDoom.GameHost.Audio.Intf, DelphiDoom.GameHost.Video.Intf, DelphiDoom.GameHost.Factory, DelphiDoom.GameHost.Win.Window,
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Logging.Intf, DelphiDoom.Logging.Factory,
  DelphiDoom.Platform.DataFolder.Intf, DelphiDoom.Platform.DataFolder.Factory, DelphiDoom.Png.Provider,
  DelphiDoom.Png.Intf, DelphiDoom.War.Types, DelphiDoom.War.Factory, DelphiDoom.War.Campaign.Catalog,
  DelphiDoom.War.Level.Factory, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Map.Factory, DelphiDoom.War.Sound.SeededRandom,
  DelphiDoom.War.Sound.Intf, DelphiDoom.War.Audio.Factory, DelphiDoom.War.Audio.Types,
  DelphiDoom.War.Music.Factory, DelphiDoom.War.Ui.Factory, DelphiDoom.War.Ui.FontImageLoader,
  DelphiDoom.War.Ui.ScriptRunner, DelphiDoom.War.MapUi.Launcher, DelphiDoom.War.App.DataLocator,
  DelphiDoom.War.App.Intf, DelphiDoom.War.SaveStorage.Intf, DelphiDoom.War.App.Runner,
  DelphiDoom.War.App.UiSessionGame, DelphiDoom.War.App.SessionEventSink, DelphiDoom.War.App.FrameConverter,
  DelphiDoom.War.HostWindow, DelphiDoom.War.HostAudio, DelphiDoom.War.FileSaveStorage,
  DelphiDoom.War.Cinematic.Factory, DelphiDoom.War.Sound.Factory, DelphiDoom.Cinematic.Flic.SceneFactory;

resourcestring
  SWarNoDataWar = 'DATA.WAR of Warcraft: Orcs & Humans was not found. The game is not in this program: give the folder ' +
    'that has it (or its folder DATA) with -data <folder>. Looked in:' + sLineBreak + '%s';
  SWarNoFont = 'The font %s of the remake (the images war1_font_1.png and war1_font_2.png, in Reference\war1\assets) ' +
    'was not found: give their folder with -fonts <folder>, or put them in the data folder. Looked in:' + sLineBreak +
    '%s';
  SWarScriptWithSave = '-save and -load do not work with -script: a script moves the input of the game itself, ' +
    'and that is not in a saved game';
  SWarLoadedAtStart = 'Game loaded by %s (%d frames) in %.1f ms; check against the replay: %s';
  SWarSnapshotRefused = 'The snapshot of the saved game was refused, the game was played again: %s';

const
  PICTURE_WIDTH = 320;
  PICTURE_HEIGHT = 200;
  WINDOW_TITLE = 'Warcraft32';
  // 1/60 of a second of the sound of a run with no device, at 44100 samples a second
  HEADLESS_SAMPLES_PER_FRAME = 735;
  // a run with no window that is not told how long to go plays half a minute of the game
  HEADLESS_DEFAULT_FRAMES = 1800;

{ TWarComposition }

class function TWarComposition.Run(const AOptions: TWarAppOptions; const AExecutableFolder: string;
  const AWrite: TProc<string>): Integer;
var
  LProgram: TWarComposition;
begin
  LProgram := TWarComposition.Create(AOptions, AExecutableFolder, AWrite);
  try
    Result := LProgram.Execute;
  finally
    LProgram.Free;
  end;
end;

constructor TWarComposition.Create(const AOptions: TWarAppOptions; const AExecutableFolder: string;
  const AWrite: TProc<string>);
begin
  inherited Create;
  FOptions := AOptions;
  FExecutableFolder := AExecutableFolder;
  FWrite := AWrite;
  FSettings := TWarAppSettings.Standard;
end;

procedure TWarComposition.Say(const AText: string);
begin
  if Assigned(FWrite) then
    FWrite(AText);
end;

function TWarComposition.SettingsPath: string;
begin
  Result := TPath.Combine(FExecutableFolder, WAR_SETTINGS_FILE_NAME);
end;

function TWarComposition.QuickSlotPath: string;
begin
  Result := TPath.Combine(TPath.Combine(FExecutableFolder, 'SAVES'), 'quick.war1sav');
end;

procedure TWarComposition.LoadData;
var
  LLocator: IDataFolderLocator;
  LFolders: TArray<string>;
  LFontFolders: TArray<string>;
  LPath: string;
  LFont: Integer;
  LStream: TFileStream;
  LExists: TWarFileExists;
begin
  LExists := function(const APath: string): Boolean
    begin
      Result := TFile.Exists(APath);
    end;
  LLocator := TDataFolderFactory.CreateLocator;
  LFolders := [LLocator.Locate(FExecutableFolder, FOptions.DataFolder)];
  if FOptions.DataFolder = '' then
    LFolders := LFolders + [FExecutableFolder, GetCurrentDir];
  LPath := TWarDataLocator.FindDataWar(LFolders, LExists);
  if LPath = '' then
    raise EWarException.CreateFmt(SWarNoDataWar, [string.Join(sLineBreak, TWarDataLocator.DataWarCandidates(LFolders))]);
  LFontFolders := LFolders;
  if FOptions.FontFolder <> '' then
    LFontFolders := [FOptions.FontFolder] + LFolders;
  SetLength(FImages, 2);
  for LFont := 0 to 1 do
  begin
    LPath := TWarDataLocator.FindFont(LFont, LFontFolders, LExists);
    if LPath = '' then
      raise EWarException.CreateFmt(SWarNoFont, [Format('war1_font_%d.png', [LFont + 1]),
        string.Join(sLineBreak, LFontFolders)]);
    FImages[LFont] := TWarFontImageLoader.Load(LPath, TPngProvider.Client);
  end;
  LPath := TWarDataLocator.FindDataWar(LFolders, LExists);
  LStream := TFileStream.Create(LPath, fmOpenRead or fmShareDenyNone);
  try
    FDataSize := Cardinal(LStream.Size);
    FDataFolder := ExtractFilePath(LPath);
  finally
    LStream.Free;
  end;
  FCatalog := TWarFactory.CreateCatalog;
  FArchive := TWarFactory.OpenFile(LPath, FCatalog);
  FGraphics := TWarFactory.CreateGraphics(FArchive, FCatalog);
  FMetrics := TWarFactory.CreateFontMetrics;
  FCampaigns := TWarCampaigns.Create;
end;

function TWarComposition.CreateMusicSynth: IWarMusicSynth;
var
  LOutput: IMidiShortOutput;
begin
  // no device is opened by a run that has no window (the tests and the scripts of the golden files): there the songs are
  // followed and heard by nobody
  if (FOptions.Music <> wmmMidi) or FOptions.Headless or FOptions.NoSound or (FOptions.ScriptPath <> '') then
    Exit(TWarMusicFactory.CreateSilentSynth);
  LOutput := TWarMusicFactory.CreateWindowsMidiOutput;
  if not LOutput.Open then
  begin
    Say('No MIDI device: the game is played without music');
    Exit(TWarMusicFactory.CreateSilentSynth);
  end;
  FMidiOutput := LOutput;
  Result := TWarMusicFactory.CreateMidiSynth(LOutput);
end;

procedure TWarComposition.CreateAudio;
var
  LLog: ILog;
begin
  LLog := TLogFactory.CreateLog(nil, nil);
  FLibrary := TWarAudioFactory.CreateLibrary(FArchive, FCatalog);
  FMixer := TWarAudioFactory.CreateMixer(FLibrary);
  // the songs are read and followed (the timeline of Framework\Audio\Midi\Midi) and sent to the MIDI of Windows: the SoundFont synth of
  // the remake has no declared license and is not ported (see Games\War\CLAUDE.md)
  FMusic := TWarMusicFactory.CreatePlayer(CreateMusicSynth, TWarMusicFactory.CreateTimeline(LLog));
  FSceneAudioObject := TWarSceneAudio.Create(FLibrary, FMixer, FMusic);
  FSceneAudio := FSceneAudioObject;
  // the animations are files of the DOS game next to DATA.WAR (CAVE1.WAR...); a missing one is skipped. Their voices play on
  // the mixer, and a generator of their own picks the ones that are events of the game, so the game's one is not touched
  FCinematics := TWarCinematicFactory.CreateDirector(TFlicSceneFactory.CreateMaker(TFlicSceneFactory.CreateFolderSource(
    FDataFolder, '.WAR')), FMixer, TWarSoundFactory.CreatePicker(TWarSeededRandom.Create(1)));
end;

procedure TWarComposition.LoadSettings;
var
  LLines: TArray<string>;
begin
  if TFile.Exists(SettingsPath) then
  begin
    LLines := TFile.ReadAllLines(SettingsPath);
    TWarAppSettings.TryFromLines(TConfigurationFactory.CreateFormat, LLines, FSettings);
  end;
end;

procedure TWarComposition.SaveSettings(const AGame: IWarGameSettings);
begin
  TFile.WriteAllLines(SettingsPath, TWarAppSettings.FromGame(AGame).ToLines(TConfigurationFactory.CreateFormat));
end;

function TWarComposition.MakeUiGame(const AStart: TWarSessionStart; const ARequests: IWarSessionRequests;
  const AAudio: IWarSceneAudio): TWarUiGame;
var
  LLauncher: TWarMapLauncher;
  LLauncherIntf: IWarMapLauncher;
begin
  // one generator of random numbers for the whole game: the interface and the model draw from it in the order of the
  // original. The directions are the ones of the C built with gcc, which is where the golden files come from
  LLauncher := TWarMapLauncher.Create(TWarLevelFactory.CreateLevelLoader(FArchive, FCatalog), FGraphics,
    TWarMapFactory.CreateUnitCatalog, TWarLevelFactory.CreateObjectives, TWarSeededRandom.Create(AStart.Seed), True);
  LLauncherIntf := LLauncher;
  // the rules of missions that the port adds to the table of the C (the rescue of Lothar, issue 253)
  LLauncher.PortMissions := TWarPortMissions.Create;
  Result := TWarUiFactory.CreateGame(FArchive, FCatalog, FGraphics, FMetrics, FImages, FCampaigns, AAudio,
    LLauncherIntf, PICTURE_WIDTH, PICTURE_HEIGHT, ARequests, FCinematics, AStart.Introduction,
    AStart.Endings);
  FSettings.ApplyTo(Result.Settings);
end;

function TWarComposition.MakeSessionGame(const AStart: TWarSessionStart;
  const ARequests: IWarSessionRequests): IWarSessionGame;
begin
  Result := TWarUiSessionGame.Create(MakeUiGame(AStart, ARequests, FSceneAudio), AStart, FCampaigns, PICTURE_WIDTH, PICTURE_HEIGHT);
end;

procedure TWarComposition.SaveShot(const APixels: TArray<Byte>; AWidth, AHeight: Integer);
begin
  if FOptions.ShotPath = '' then
    Exit;
  TFile.WriteAllBytes(FOptions.ShotPath, TPngProvider.Client.Encode(TWarFrameConverter.ToBgra(APixels,
    AWidth * AHeight), AWidth, AHeight, DDPNG_FORMAT_BGRA));
  Say('Picture saved in ' + FOptions.ShotPath);
end;

procedure TWarComposition.WriteAudioStatistics(AHost: TObject);
begin
  Say(Format('Sounds started %d, songs started %d, songs stopped %d, sounds that could not be played %d, voices still ' +
    'sounding %d', [FSceneAudioObject.SoundsStarted, FSceneAudioObject.SongsStarted, FSceneAudioObject.SongsStopped,
    FSceneAudioObject.Failures, FMixer.ActiveVoices]));
  if AHost is TWarHostAudio then
    Say(Format('Buffers played by the sound device %d', [TWarHostAudio(AHost).CompletedBuffers]));
end;

function TWarComposition.RunScript: Integer;
var
  LGame: TWarUiGame;
  LOutput: TStringList;
  LRunner: TWarUiScriptRunner;
  LStart: TWarSessionStart;
  LLine: string;
begin
  if (FOptions.SavePath <> '') or (FOptions.LoadPath <> '') then
    raise EWarException.Create(SWarScriptWithSave);
  LStart := Default(TWarSessionStart);
  LStart.Seed := FOptions.Seed;
  // a script drives the game as the harness of the C does: no animations of the port, "Replay introduction" stays inert
  FCinematics := nil;
  // and no audio: like the harness, which has no device, it plays nothing and keeps the entities of the sounds
  LGame := MakeUiGame(LStart, nil, nil);
  try
    LOutput := TStringList.Create;
    try
      LRunner := TWarUiScriptRunner.Create(LGame, LOutput, nil);
      try
        LRunner.RunFile(FOptions.ScriptPath);
      finally
        LRunner.Free;
      end;
      for LLine in LOutput do
        Say(LLine);
      Result := LGame.Manager.FrameCount;
    finally
      LOutput.Free;
    end;
    SaveShot(LGame.Canvas.Blitter.Pixels, PICTURE_WIDTH, PICTURE_HEIGHT);
  finally
    LGame.Free;
  end;
end;

procedure TWarComposition.LoadAtStart(const ASession: TWarSession);
const
  KIND_NAMES: array[TWarLoadKind] of string = ('nothing', 'replay', 'snapshot');
  CHECK_NAMES: array[TWarLoadCheck] of string = ('not done', 'same', 'different');
var
  LWatch: TStopwatch;
begin
  // how the game was loaded and how long it took: the measure of the snapshot against the replay (issue #253)
  LWatch := TStopwatch.StartNew;
  ASession.Load(TFile.ReadAllBytes(FOptions.LoadPath));
  LWatch.Stop;
  Say(Format(SWarLoadedAtStart, [KIND_NAMES[ASession.LastLoad], ASession.FrameCount,
    LWatch.Elapsed.TotalMilliseconds, CHECK_NAMES[ASession.LastCheck]], TFormatSettings.Invariant));
  if ASession.LastSnapshotError <> '' then
    Say(Format(SWarSnapshotRefused, [ASession.LastSnapshotError]));
end;

function TWarComposition.RunSession: Integer;
var
  LStart: TWarSessionStart;
  LSession: TWarSession;
  LRunner: TWarRunner;
  LStorage: IWarSaveStorage;
  LSink: TWarSettingsSink;
  LBuffer: TArray<SmallInt>;
  LSessionSink: IGameHostEventSink;
  LWindow: TGameHostWinWindow;
  LDevice: IGameHostVideoDevice;
  LPresenter: IWarFramePresenter;
  LAudio: TWarHostAudio;
  LClock: IClock;
  LFrames: Integer;
  LCenter: TGameHostEvent;
  LTimer: ITimerResolutionLease;
begin
  LStart := Default(TWarSessionStart);
  LStart.Seed := FOptions.Seed;
  if FOptions.PlayMission > 0 then
  begin
    LStart.Race := Byte(Ord(FOptions.PlayRace));
    LStart.Mission := Byte(FOptions.PlayMission);
  end;
  // every new game of the program has the endings (a loaded game has its own flag in the file)
  LStart.Endings := True;
  // the introduction after the logo: a game in a window that starts from the title and is not loaded (a loaded game has its own
  // flag in the file)
  LStart.Introduction := (not FOptions.NoIntroduction) and (not FOptions.Headless) and (FOptions.PlayMission = 0) and
    (FOptions.LoadPath = '');
  LStorage := TWarFileSaveStorage.Create(QuickSlotPath);
  LSession := TWarSession.Create(
    function(const AStart: TWarSessionStart; const ARequests: IWarSessionRequests): IWarSessionGame
    begin
      Result := MakeSessionGame(AStart, ARequests);
    end, LStart, FDataSize,
    procedure
    begin
      FSceneAudioObject.Muted := True;
      // the voices of the animations play on the mixer and not through the scene audio: nothing is heard while old frames
      // are played again, and what they started is stopped at the end
      FMixer.SetSilenced(True);
    end,
    procedure
    begin
      FMixer.StopAll;
      FMixer.SetSilenced(False);
      FSceneAudioObject.Muted := False;
    end);
  try
    LSession.VerifyLoad := FOptions.VerifyLoad;
    LSession.UseSnapshots := not FOptions.ReplayLoad;
    if FOptions.LoadPath <> '' then
      LoadAtStart(LSession);
    LAudio := nil;
    LWindow := nil;
    if FOptions.Headless then
    begin
      // no device: the mixer is driven by the frames, as a device would drive it, so that the voices end
      SetLength(LBuffer, HEADLESS_SAMPLES_PER_FRAME);
      if FOptions.LoadPath = '' then
      begin
        // the mouse of a run with no window is in the middle of the picture, not in a corner where the map would scroll
        LCenter := TGameHostEvent.Make(hekMouseMotion);
        LCenter.X := PICTURE_WIDTH div 2;
        LCenter.Y := PICTURE_HEIGHT div 2;
        LSession.Post(LCenter);
      end;
      LSink := procedure(const ASettings: IWarGameSettings)
        begin
          FSceneAudioObject.Synchronize(ASettings);
          FMixer.Mix(@LBuffer[0], Length(LBuffer));
        end;
      LRunner := TWarRunner.Create(LSession, nil, nil, nil, LStorage, LSink);
      try
        LFrames := FOptions.QuitAfterFrames;
        if LFrames = 0 then
          LFrames := HEADLESS_DEFAULT_FRAMES;
        Result := LRunner.Run(LFrames);
      finally
        LRunner.Free;
      end;
      if FOptions.AudioStatistics then
        WriteAudioStatistics(nil);
    end
    else
    begin
      LSessionSink := TWarSessionEventSink.Create(LSession, FOptions.Scale);
      LWindow := TGameHostFactory.CreateWindow(WINDOW_TITLE, LSessionSink, True);
      try
        // Alt and F10 are keys of the game: they must not open the menu of the window
        LWindow.Translator.SuppressKeyMenu := True;
        LDevice := TGameHostFactory.CreateGdiDevice(LWindow);
        LPresenter := TWarHostWindow.Create(LDevice, WINDOW_TITLE, PICTURE_WIDTH * FOptions.Scale,
          PICTURE_HEIGHT * FOptions.Scale);
        if not FOptions.NoSound then
        begin
          LAudio := TWarHostAudio.Create(TGameHostFactory.CreatePcmOutput, TWarAudioFactory.CreatePcmSource(FMixer,
            FMusic), WAR_PLAYBACK_RATE);
          if not LAudio.Open then
            Say('No sound device: the game is played without sound');
        end;
        // a wait of a millisecond lasts a millisecond, not the 15 of the default timer: the loop waits for 1/60 of a second
        LTimer := TClockFactory.AcquireTimerResolution(1);
        LClock := TClockFactory.CreateClock(TLogFactory.CreateLog(nil, nil));
        LRunner := TWarRunner.Create(LSession, LPresenter, LClock,
          function: Boolean
          begin
            Result := LWindow.Pump;
          end, LStorage,
          procedure(const ASettings: IWarGameSettings)
          begin
            FSceneAudioObject.Synchronize(ASettings);
          end);
        try
          Result := LRunner.Run(FOptions.QuitAfterFrames);
        finally
          LRunner.Free;
        end;
        SaveSettings(LSession.Game.Settings);
        if FOptions.AudioStatistics then
          WriteAudioStatistics(LAudio);
      finally
        LAudio.Free;
        // the song is not sent any more: its notes stop before the MIDI device is closed
        if Assigned(FMusic) then
          FMusic.Stop(0);
        LPresenter := nil;
        LDevice := nil;
        LWindow.Free;
      end;
    end;
    SaveShot(LSession.Game.Pixels, LSession.Game.Width, LSession.Game.Height);
    if FOptions.SavePath <> '' then
    begin
      ForceDirectories(ExtractFilePath(ExpandFileName(FOptions.SavePath)));
      TFile.WriteAllBytes(FOptions.SavePath, LSession.Save);
      Say(Format('Game saved in %s (%d frames)', [FOptions.SavePath, LSession.FrameCount]));
    end;
  finally
    LSession.Free;
  end;
end;

function TWarComposition.Execute: Integer;
begin
  LoadData;
  CreateAudio;
  LoadSettings;
  if FOptions.ScriptPath <> '' then
    Result := RunScript
  else
    Result := RunSession;
end;

end.
