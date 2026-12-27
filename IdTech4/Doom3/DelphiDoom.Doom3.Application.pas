{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - options, frames and summary           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Application;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.InputFeed.Intf, DelphiDoom.D3Host.RecordedInput, DelphiDoom.D3Game.Composition,
  DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine, DelphiDoom.Doom3.ScriptedEvents.Types,
  DelphiDoom.Doom3.ScriptedEvents;

const
  /// <summary>Frames run when <c>-frames</c> is not given</summary>
  D3_DEFAULT_FRAMES = 60;

type
  /// <summary>
  ///   <c>Doom3 -headless [-frames N] [-events file | -guievents script] [-sound] [-soundrecord file.wav]
  ///   [-savegame F file] [-loadgame file] [-gamedigest] +set fs_basepath folder +map name</c>: starts the engine,
  ///   runs N frames of the map and prints a summary. A map may ask for another one (the run goes on there) or end
  ///   the game (the run stops there, which is not an error). Every argument that is not an option of the program
  ///   goes to the engine.
  ///   <para><c>-savegame F file</c> saves the game at the end of frame F (a game that cannot be saved prints the
  ///   classes that keep it from it, with their number of entities, and the run ends with 1 after the summary);
  ///   <c>-loadgame file</c> restores the save into the map loaded by <c>+map</c>, before its first frame;
  ///   <c>-gamedigest</c> prints the digest of the state of the game (<c>TD3GameDigest</c>) at the end, and at the
  ///   save and after the restore, and after every save of the menus and every load of the session
  ///   (<c>session save</c>, <c>session load</c>). With <c>-guievents</c> (the menus start the game) the options
  ///   <c>-savegame</c> and <c>-loadgame</c> are not allowed.</para>
  ///   <para>With <c>-events</c> every frame runs also when the map is no longer in game (died, disconnect): the
  ///   recorded events can click the restart menu or the main menu; <c>-savegame F</c> counts the frames of the program
  ///   and is refused at a frame without a map. Without it the run stops there, as before.</para>
  /// </summary>
  TD3HeadlessApplication = class
  strict private
    FEnvironment: TD3EngineEnvironment;
    FFrames: Integer;
    FHeadless: Boolean;
    FEngineArguments: TArray<AnsiString>;
    FEventsFile: string;
    // not counted: the interface given to the engine keeps it alive while the engine runs
    FRecorded: TD3RecordedInput;
    FGuiEvents: TArray<TD3ScriptedEventEntry>;
    FWithGuiEvents: Boolean;
    FSaveFrame: Integer;
    FSaveFile: string;
    FLoadFile: string;
    FGameDigest: Boolean;
    FSaveFailed: Boolean;
    // the frames the loop of Play ran
    FProgramFrames: Integer;
    function LoadEvents: ID3InputFeed;
    procedure PrintInput(const AEngine: TD3Engine);
    procedure Print(const AText: string);
    function TryParse(const AArguments: TArray<string>): Boolean;
    function Play(const AEngine: TD3Engine): Integer;
    function PlayWithGuiEvents(const AEngine: TD3Engine; const AEvents: TD3ScriptedEvents): Integer;
    procedure SaveGame(const AEngine: TD3Engine; const AFrame: Integer);
    procedure RestoreGame(const AGame: TD3GameComposition);
    procedure WatchSessionSaves(const AEngine: TD3Engine);
    procedure PrintSummary(const AEngine: TD3Engine);
    procedure PrintRenderSummary(const AEngine: TD3Engine);
    procedure PrintPlayerView(const AEngine: TD3Engine);
    procedure PrintSoundSummary(const AEngine: TD3Engine);
    function Execute(const AArguments: TArray<string>): Integer;
  public
    /// <summary>A program on the given environment</summary>
    constructor Create(const AEnvironment: TD3EngineEnvironment);
    /// <summary>The exit code: 0 done, 1 the engine or the map failed, 2 wrong command line</summary>
    class function Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment): Integer; static;
  end;

implementation

uses
  DelphiDoom.D3Host.Session, DelphiDoom.D3Host.SessionCommand, DelphiDoom.D3Game.Types, DelphiDoom.D3Sound.Types,
  DelphiDoom.D3Game.RenderPresentation.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.Doom3.RenderSummary, DelphiDoom.Doom3.RenderSummary.Types, DelphiDoom.Doom3.GuiSystem,
  DelphiDoom.Doom3.GuiDrawing.Types, DelphiDoom.D3Game.HeadStats.Intf, DelphiDoom.D3Game.DamageZoneStats.Intf,
  DelphiDoom.D3Game.SmokeParticles,
  DelphiDoom.D3Game.SmokeRunner, DelphiDoom.D3Game.SmokeRenderModel,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Weapon, DelphiDoom.D3Game.Weapon.Melee,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.PlayerAnimation, DelphiDoom.D3Game.PlayerAnimation.Types,
  DelphiDoom.Models.Anim.Types, DelphiDoom.Audio.SoundSample.Statistics,
  DelphiDoom.Doom3.AICombatSummary, DelphiDoom.Doom3.DeadActorsSummary, System.Classes, DelphiDoom.D3Host.Types,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.Doom3.EventsFile, DelphiDoom.Doom3.SessionMapsLine,
  DelphiDoom.Doom3.HudSummary, DelphiDoom.Doom3.ViewScreen, DelphiDoom.Doom3.GuiWindowProbe.Intf,
  DelphiDoom.Doom3.SessionReport,
  DelphiDoom.Doom3.GameDigest, DelphiDoom.Doom3.SaveGameFile, DelphiDoom.Doom3.HudGuis;

const
  SHeadlessOption = '-headless';
  SFramesOption = '-frames';
  SSoundOption = '-sound';
  SSoundRecordOption = '-soundrecord';
  SEventsOption = '-events';
  SGuiEventsOption = '-guievents';
  SSaveGameOption = '-savegame';
  SLoadGameOption = '-loadgame';
  SGameDigestOption = '-gamedigest';
  SUsage = 'usage: Doom3 -headless [-frames N] [-events <file> | -guievents "frame action; ..."] [-sound] ' +
    '[-soundrecord <file.wav>] [-savegame <frame> <file>] [-loadgame <file>] [-gamedigest] ' +
    '+set fs_basepath <folder> [+map <name>]';
  SNoMapToSave = 'no map is running';
  SSummaryInput = 'input: %d events of %d read from %s, %d keys bound';
  SBadGuiEvents = 'bad -guievents: %s';
  SMenuQuit = 'the menu quit the program in frame %d';
  SSaved = 'savegame: frame %d, %d bytes, %s';
  SSaveRefused = 'savegame: frame %d, refused: %s';
  SUnsavedClass = 'savegame: cannot be saved: %s';
  SLoaded = 'loadgame: %s, game time %d ms, game frame %d';
  SDigestSaved = 'saved %s';
  SDigestRestored = 'restored %s';
  SSessionSaved = 'session save ''%s'': %s';
  SSessionRestored = 'session load ''%s'': %s';
  SFailure = 'Fatal: %s: %s';
  SNoMap = 'no map is running: %d frames of %d';
  SSummaryMap = 'map: %s';
  SSummaryFrames = 'frames: %d';
  SSummaryTime = 'game time: %d ms';
  SSummaryEntities = 'entities: %d';
  SSummaryWarnings = 'warnings: %d';
  SSummarySoundEmitters = 'sound emitters: %d (%d playing)';
  SSummarySounds = 'sounds playing: %d';
  SSummarySoundBlocks = 'sound blocks: %d (%d with sound, peak %d, most sounds in a block %d)';
  SSummaryCommand = 'session command: %s';
  SSummaryRenderDefs = 'render world (presented by the game): %d point lights (%d with a prelight model), ' +
    '%d projected lights (%d in areas), %d models of the .proc, %d md5 models, %d models without a render model';
  SSummaryRenderCalls = 'render world calls: entities %d added, %d updated, %d freed; lights %d added, %d updated, ' +
    '%d freed';
  SSummaryRenderViews = 'render, %d views from the player: %d ambient surfaces, %d lights (%d projected, %d fog, ' +
    '%d blend), %d light surfaces (%d with triangles, %d lit indexes; %d of projected lights), %d shadows ' +
    '(%d volumes: %d turbo, %d static, %d prelight; %d of md5 models, %d of projected lights), %d interactions';
  SSummaryRenderFlow = 'render lights and passes: %d lights, %d area references; %d flowed through the portals ' +
    '(%d references, %d with an area twice); %d models with a skin; %d draw passes in the views (%d lights drawn, ' +
    '%d fog, %d blend)';
  SSummaryRenderGuis = 'render guis and subviews: %d gui surfaces (%d of an entity), %d subviews (%d mirrors), ' +
    '%d decal surfaces in the views';
  SSummaryRenderDecals = 'render decals: the game projected %d decals and %d overlays; %d entities with %d decal ' +
    'blocks (%d triangles), %d with overlays; %d subview scenes, depth %d';
  SSummaryRenderParticles = 'render particles: %d entities with a particle model; %d particle surfaces in the ' +
    'views, %d particles alive (%d indexes)';
  SSummaryRenderStaticFiles = 'render static models: %d entities with a static model of a file (.ase, .lwo, ' +
    '.ma); %d distinct models (%d default cubes), %d surfaces, %d vertexes, %d indexes';
  SSummaryRenderEffects = 'render effects: the model and particle actions of the effects added %d entity ' +
    'definitions, updated %d, freed %d; %d without a model';
  SSummaryRenderGuiDrawing = 'render guis drawn: %d guis loaded (%d unique) for %d gui keys of %d entities ' +
    '(%d not read), %d materials; %d gui surfaces in the views, %d drawn (%d without a gui, %d without texture ' +
    'coordinates, %d of decals), %d quads drawn by the guis; the gui model emitted %d surfaces, %d vertexes, ' +
    '%d indexes; %d gui warnings ' +
    '(%d distinct)';
  SGuiWarning = 'gui warning: %s';
  SSummaryProjectiles = 'projectiles: %d launched, %d exploded, %d fizzled';
  SSummaryDamage = 'damage: %d hits, %d health, %d killed, %d splash, %d splash victims';
  SSummaryHeads = 'heads: %d of shown actors, %d presented, %d with the combat model linked (last frame); ' +
    '%d damages passed to the body';
  SSummaryZones = 'damage zones: %d hits on a zone of an actor, %d on the head; %d damage before the scales of the ' +
    'zones, %d after';
  SSummarySmoke = 'smoke: %d particles emitted, %d alive in %d stages; the last view that made the smoke drew %d ' +
    'particles in %d surfaces';
  SSummaryPlayerView = 'player view: eye %s, fov %s x %s, %d recoil kicks, %d damage kicks, largest kick %s ' +
    'degrees; view weapon placed %d times, largest gun angle %s degrees, muzzle rise in %d frames; muzzle flash ' +
    'lights %d added, %d freed';
  SSummaryPlayerAnimation = 'player animation: %d torso states, %d legs states, %d torso anims, %d legs anims, ' +
    '%d turns; torso %s (%s), legs %s (%s)';
  SSummaryPlayerPhysics = 'player physics: origin (%s %s %s), speed %s, on ground %d, crouched %d, water level %d; ' +
    'travelled %s, %d jumps, %d frames stepped, %d landings, largest fall delta %s, stamina %s, health %d; ' +
    'frozen %d frames (last at %d ms)';
  SSummaryViewFade = 'player view fade: %d fades, %d flashes, %d views covered; colour now (%s %s %s %s)';
  SSummaryMelee = 'player melee: %d swings, %d hits, %d that took damage, %d strikes on a surface';
  SGameEnded = 'the game ended the session after %d frames';
  SSummarySoundSamples = 'sound samples: %d asked for (%d loaded, %d defaulted, %d stereo), %d samples, %d kB, ' +
    '%d ms as listSounds, %d ms of sound';
  SSummarySoundMix = 'sound mix: %d blocks, %d values, digest %s';
  SSummarySoundRecord = 'sound record: %s, %d bytes of samples';
  SSummarySoundDevice = 'sound device: %s, %d blocks queued, %d dropped, %d underruns';
  SSummaryViewScreen = 'view screen: %d pictures over the view (textures/decals/bfgvision %d)';
  SBfgVisionMaterial: AnsiString = 'textures/decals/bfgvision';
  SDeviceOpen = 'open';
  SDeviceClosed = 'not open';

constructor TD3HeadlessApplication.Create(const AEnvironment: TD3EngineEnvironment);
begin
  inherited Create;
  FEnvironment := AEnvironment;
  FFrames := D3_DEFAULT_FRAMES;
end;

class function TD3HeadlessApplication.Run(const AArguments: TArray<string>;
  const AEnvironment: TD3EngineEnvironment): Integer;
var
  LApplication: TD3HeadlessApplication;
begin
  LApplication := TD3HeadlessApplication.Create(AEnvironment);
  try
    Result := LApplication.Execute(AArguments);
  finally
    LApplication.Free;
  end;
end;

procedure TD3HeadlessApplication.Print(const AText: string);
begin
  FEnvironment.Output(AText + sLineBreak);
end;

function TD3HeadlessApplication.TryParse(const AArguments: TArray<string>): Boolean;
var
  LIndex: Integer;
  LEngineStarted: Boolean;
  LArgument: string;
  LError: string;
begin
  LEngineStarted := False;
  LIndex := 0;
  while LIndex <= High(AArguments) do
  begin
    LArgument := AArguments[LIndex];
    // the options of the program come before the first + command (whose values may start with -)
    LEngineStarted := LEngineStarted or LArgument.StartsWith('+');
    if SameText(LArgument, SHeadlessOption) and not LEngineStarted then
      FHeadless := True
    else if SameText(LArgument, SFramesOption) and not LEngineStarted then
    begin
      Inc(LIndex);
      if (LIndex > High(AArguments)) or not TryStrToInt(AArguments[LIndex], FFrames) or (FFrames < 1) then
        Exit(False);
    end
    else if SameText(LArgument, SSoundOption) and not LEngineStarted then
      FEnvironment.Sound.Device := True
    else if SameText(LArgument, SSoundRecordOption) and not LEngineStarted then
    begin
      Inc(LIndex);
      if (LIndex > High(AArguments)) or (AArguments[LIndex] = '') then
        Exit(False);
      FEnvironment.Sound.RecordPath := AArguments[LIndex];
    end
    else if SameText(LArgument, SEventsOption) and not LEngineStarted then
    begin
      Inc(LIndex);
      if LIndex > High(AArguments) then
        Exit(False);
      FEventsFile := AArguments[LIndex];
    end
    else if SameText(LArgument, SGuiEventsOption) and not LEngineStarted then
    begin
      Inc(LIndex);
      if LIndex > High(AArguments) then
        Exit(False);
      if not TD3ScriptedEvents.TryParse(AArguments[LIndex], FGuiEvents, LError) then
      begin
        Print(Format(SBadGuiEvents, [LError]));
        Exit(False);
      end;
      FWithGuiEvents := True;
    end
    else if SameText(LArgument, SSaveGameOption) and not LEngineStarted then
    begin
      // the file is not a command of the engine
      if (LIndex + 2 > High(AArguments)) or not TryStrToInt(AArguments[LIndex + 1], FSaveFrame) or
        (FSaveFrame < 1) or (AArguments[LIndex + 2] = '') or AArguments[LIndex + 2].StartsWith('+') then
        Exit(False);
      FSaveFile := AArguments[LIndex + 2];
      Inc(LIndex, 2);
    end
    else if SameText(LArgument, SLoadGameOption) and not LEngineStarted then
    begin
      Inc(LIndex);
      if (LIndex > High(AArguments)) or (AArguments[LIndex] = '') or AArguments[LIndex].StartsWith('+') then
        Exit(False);
      FLoadFile := AArguments[LIndex];
    end
    else if SameText(LArgument, SGameDigestOption) and not LEngineStarted then
      FGameDigest := True
    else if LEngineStarted then
      FEngineArguments := FEngineArguments + [AnsiString(LArgument)]
    else
      Exit(False);
    Inc(LIndex);
  end;
  // there is no renderer: the program has only the headless mode; the events come from one source only (the
  // recorded devices or the script of the menus); the menus start the game when they like, so with them there is no
  // frame to save at and no map to restore into
  Result := FHeadless and not (FWithGuiEvents and ((FEventsFile <> '') or (FSaveFile <> '') or (FLoadFile <> '')));
end;

function TD3HeadlessApplication.LoadEvents: ID3InputFeed;
begin
  Result := nil;
  FRecorded := nil;
  if FEventsFile = '' then
    Exit;
  FRecorded := TD3EventsFile.Load(FEnvironment.Disk, FEventsFile);
  Result := FRecorded;
end;

function TD3HeadlessApplication.Execute(const AArguments: TArray<string>): Integer;
var
  LEngine: TD3Engine;
  LInput: ID3InputFeed;
  LEnvironment: TD3EngineEnvironment;
  LEvents: TD3ScriptedEvents;
  LEventsRef: IInterface;
begin
  if not TryParse(AArguments) then
  begin
    Print(SUsage);
    Exit(D3_EXIT_USAGE);
  end;
  LEvents := nil;
  LEnvironment := FEnvironment;
  if FWithGuiEvents then
  begin
    LEvents := TD3ScriptedEvents.Create(FGuiEvents);
    LEventsRef := LEvents;
    LEnvironment.Events := LEvents;
  end;
  try
    LInput := LoadEvents;
    LEngine := TD3Engine.Create(LEnvironment, LInput);
    try
      if FGameDigest then
        WatchSessionSaves(LEngine);
      if Assigned(LEvents) then
      begin
        // a click looks for its window in the active gui of the session
        LEvents.AttachProbe(
          function: ID3GuiWindowProbe
          begin
            if not Supports(LEngine.SessionMenu.ActiveGui, ID3GuiWindowProbe, Result) then
              Result := nil;
          end);
        LEngine.Init(FEngineArguments);
        Result := PlayWithGuiEvents(LEngine, LEvents);
      end
      else
      begin
        LEngine.Init(FEngineArguments);
        if FLoadFile <> '' then
          LEngine.SetMapLoaded(
            procedure(AGame: TD3GameComposition)
            begin
              RestoreGame(AGame);
            end);
        Result := Play(LEngine);
      end;
    finally
      // the probe reads the engine
      if Assigned(LEvents) then
        LEvents.AttachProbe(nil);
      LEngine.Free;
    end;
  except
    on E: ED3ProgramExit do
      Result := E.ExitCode;
    on E: Exception do
    begin
      Print(Format(SFailure, [E.ClassName, E.Message]));
      Result := D3_EXIT_FAILURE;
    end;
  end;
end;

function TD3HeadlessApplication.Play(const AEngine: TD3Engine): Integer;
var
  LFrame: Integer;
  LGoesOn: Boolean;
begin
  // with recorded events the menus can take the game back (the restart menu after died, the main menu after
  // disconnect): every frame runs; without them nobody can, and the run stops when the map is no longer in game
  LGoesOn := Assigned(FRecorded);
  for LFrame := 1 to FFrames do
  begin
    AEngine.RunFrame;
    FProgramFrames := LFrame;
    // the first frame runs the map command; a frame that drops stops the game
    if AEngine.Session.Status <> TD3SessionState.ssInGame then
    begin
      if not LGoesOn then
        Break;
      if LFrame = FSaveFrame then
      begin
        FSaveFailed := True;
        Print(Format(SSaveRefused, [LFrame, SNoMapToSave]));
      end;
      Continue;
    end;
    if LFrame = FSaveFrame then
      SaveGame(AEngine, LFrame);
  end;
  if AEngine.Session.GameCommand <> '' then
  begin
    Print(Format(SSummaryCommand, [string(AEngine.Session.GameCommand)]));
    // died (the restart menu is up, nobody clicks it) or disconnect: there is no map to sum up
    if (AEngine.Session.Status = TD3SessionState.ssIdle) and
      (TD3SessionCommand.Parse(AEngine.Session.GameCommand).Action in [saStop, saDied]) then
    begin
      Print(Format(SGameEnded, [AEngine.Session.GameFrames]));
      PrintInput(AEngine);
      Exit(D3_EXIT_OK);
    end;
  end;
  // when the run goes on outside the game the frames of the game are fewer than those of the program
  if (AEngine.Session.Status <> TD3SessionState.ssInGame) or
    (not LGoesOn and (AEngine.Session.GameFrames <> FFrames)) then
  begin
    Print(Format(SNoMap, [AEngine.Session.GameFrames, FFrames]));
    Exit(D3_EXIT_FAILURE);
  end;
  PrintSummary(AEngine);
  PrintInput(AEngine);
  if FGameDigest then
  begin
    Print(TD3GameDigest.Line(AEngine.Game.Game));
    Print(TD3GameDigest.GuiLine(AEngine.Game.Game));
  end;
  if FSaveFailed then
    Exit(D3_EXIT_FAILURE);
  Result := D3_EXIT_OK;
end;

procedure TD3HeadlessApplication.PrintInput(const AEngine: TD3Engine);
var
  LKey: Integer;
  LBound: Integer;
begin
  // only with -events: the summary of before does not change
  if not Assigned(FRecorded) then
    Exit;
  LBound := 0;
  for LKey := 0 to D3_MAX_KEYS - 1 do
    if AEngine.Keys.GetBinding(LKey) <> '' then
      Inc(LBound);
  Print(Format(SSummaryInput, [FRecorded.Delivered, FRecorded.Count, FEventsFile, LBound]));
  Print(TD3SessionMapsLine.Line(AEngine.Session, FProgramFrames));
end;

function TD3HeadlessApplication.PlayWithGuiEvents(const AEngine: TD3Engine;
  const AEvents: TD3ScriptedEvents): Integer;
var
  LFrame: Integer;
  LLine: TD3ReportLine;
begin
  // every frame runs, whatever the session does: the menus are up when no map is
  LLine := procedure(const AText: string)
    begin
      Print(AText);
    end;
  try
    for LFrame := 1 to FFrames do
    begin
      AEvents.AdvanceFrame;
      AEngine.RunFrame;
    end;
  except
    // the quit of a menu: common->Quit shut the engine down
    on E: ED3ProgramExit do
    begin
      TD3SessionReport.Write(AEngine, AEvents, LLine);
      if E.ExitCode = D3_EXIT_OK then
        Print(Format(SMenuQuit, [AEvents.Frame]))
      else
        Print(Format(SFailure, [E.ClassName, E.Message]));
      Exit(E.ExitCode);
    end;
  end;
  TD3SessionReport.Write(AEngine, AEvents, LLine);
  if AEngine.Session.Status = TD3SessionState.ssInGame then
    PrintSummary(AEngine);
  Result := D3_EXIT_OK;
end;

procedure TD3HeadlessApplication.SaveGame(const AEngine: TD3Engine; const AFrame: Integer);
var
  LLine: string;
  LSize: Int64;
  LFile: TD3SaveGameFile;
begin
  LFile := TD3SaveGameFile.Create(FEnvironment.Disk, FEnvironment.DiskWriter);
  try
    try
      LSize := LFile.Save(AEngine.Game, FSaveFile);
    except
      on E: ED3GameException do
      begin
        // what keeps the game from being saved, counted, the most frequent first
        FSaveFailed := True;
        Print(Format(SSaveRefused, [AFrame, E.Message]));
        for LLine in TD3SaveGameFile.UnsavedLines(AEngine.Game) do
          Print(Format(SUnsavedClass, [LLine]));
        Exit;
      end;
    end;
  finally
    LFile.Free;
  end;
  Print(Format(SSaved, [AFrame, LSize, FSaveFile]));
  if FGameDigest then
    Print(Format(SDigestSaved, [TD3GameDigest.Line(AEngine.Game.Game)]));
end;

procedure TD3HeadlessApplication.RestoreGame(const AGame: TD3GameComposition);
var
  LFileName: string;
  LFile: TD3SaveGameFile;
begin
  // only the map of +map: a map that the game asks for afterwards starts as a new one
  LFileName := FLoadFile;
  FLoadFile := '';
  if LFileName = '' then
    Exit;
  LFile := TD3SaveGameFile.Create(FEnvironment.Disk, FEnvironment.DiskWriter);
  try
    LFile.Restore(AGame, LFileName);
  finally
    LFile.Free;
  end;
  Print(Format(SLoaded, [LFileName, AGame.Game.Time, AGame.Game.FrameNum]));
  if FGameDigest then
    Print(Format(SDigestRestored, [TD3GameDigest.Line(AGame.Game)]));
end;

procedure TD3HeadlessApplication.WatchSessionSaves(const AEngine: TD3Engine);
begin
  // the saves and loads of the session (the menus, the restart): the state at the save and after the restore
  AEngine.SessionSaves.OnSaved :=
    procedure(const ASaveName: AnsiString; const AGame: TD3GameComposition)
    begin
      Print(Format(SSessionSaved, [string(ASaveName), TD3GameDigest.Line(AGame.Game)]));
    end;
  AEngine.SessionSaves.OnRestored :=
    procedure(const ASaveName: AnsiString; const AGame: TD3GameComposition)
    begin
      Print(Format(SSessionRestored, [string(ASaveName), TD3GameDigest.Line(AGame.Game)]));
    end;
end;

procedure TD3HeadlessApplication.PrintSummary(const AEngine: TD3Engine);
var
  LNumber: Integer;
  LEntities: Integer;
  LSound: TD3SoundWorldStatistics;
  LLine: string;
  LScreen: TD3ViewScreen;
begin
  LEntities := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if Assigned(AEngine.Game.Game.Entities[LNumber]) then
      Inc(LEntities);
  Print(Format(SSummaryMap, [string(AEngine.Session.MapName)]));
  Print(Format(SSummaryFrames, [AEngine.Session.GameFrames]));
  Print(Format(SSummaryTime, [AEngine.Game.Game.Time]));
  Print(Format(SSummaryEntities, [LEntities]));
  Print(Format(SSummaryWarnings, [AEngine.Common.Diagnostics.WarningCount]));
  // the sound world on the null device: nothing is heard, the counters say what would be
  if Assigned(AEngine.Sound) and Assigned(AEngine.Sound.System) then
  begin
    LSound := AEngine.Sound.Statistics;
    Print(Format(SSummarySoundEmitters, [LSound.Emitters, LSound.PlayingEmitters]));
    Print(Format(SSummarySounds, [LSound.PlayingChannels]));
    Print(Format(SSummarySoundBlocks, [AEngine.Sound.Output.Blocks, AEngine.Sound.Output.AudibleBlocks,
      AEngine.Sound.Output.Peak, AEngine.Sound.System.MostActiveSounds]));
  end;
  PrintRenderSummary(AEngine);
  PrintSoundSummary(AEngine);
  // the hud of the player, last: the lines before do not move
  for LLine in TD3HudSummary.Lines(AEngine.Game.Game) do
    Print(LLine);
  // the pictures idPlayerView drew over the view (the BFG vision), only when there are some
  if Assigned(AEngine.Game.Game.ViewScreen) and ((AEngine.Game.Game.ViewScreen as TObject) is TD3ViewScreen) then
  begin
    LScreen := TD3ViewScreen(AEngine.Game.Game.ViewScreen as TObject);
    if LScreen.Total > 0 then
      Print(Format(SSummaryViewScreen, [LScreen.Total, LScreen.Pictures(SBfgVisionMaterial)]));
  end;
end;

procedure TD3HeadlessApplication.PrintRenderSummary(const AEngine: TD3Engine);
var
  LSummary: TD3RenderSummary;
  LResult: TD3RenderSummaryResult;
  LStats: TD3RenderPresentStats;
  LGuis: TD3GuiSystem;
  LDrawn: TD3GuiDrawStats;
  LGuiLine, LWarning: string;
  LGuiWarnings: TArray<string>;
  LHeads: ID3HeadStats;
  LZones: ID3DamageZoneStats;
begin
  // after the warnings: the definitions the game presented and what the frontend makes of them, with their geometry
  if not Assigned(AEngine.Game.Presenter) then
    Exit;
  LStats := AEngine.Game.Presenter.Stats;
  // the guis of the entities, drawn on the gui surfaces of the eight views (the last lines of the summary): the guis
  // the game has, with what the scripts wrote into them; without them (TD3EngineSteps always gives them) no gui line
  LGuis := nil;
  LGuiLine := '';
  if (AEngine.Game.Game.EntityGuis as TObject) is TD3HudGuis then
    LGuis := TD3GuiSystem.Create(TD3HudGuis(AEngine.Game.Game.EntityGuis as TObject));
  try
    if Assigned(LGuis) then
      LGuis.LoadGame(AEngine.Game.Game);
    LSummary := TD3RenderSummary.Create(AEngine.Game.Game, AEngine.Game.Presenter, AEngine.Game.RenderMaterials);
    try
      if Assigned(LGuis) then
        LSummary.OnScene := procedure(const AView: TD3RenderView; const AScene: TD3SceneResult)
          begin
            LGuis.DrawScene(AView, AScene);
          end;
      LResult := LSummary.Run;
    finally
      LSummary.Free;
    end;
    if Assigned(LGuis) then
    begin
      LDrawn := LGuis.Stats;
      LGuiLine := Format(SSummaryRenderGuiDrawing, [LGuis.GuiCount, LGuis.UniqueGuiCount, LGuis.Keys,
        LGuis.EntityCount, LGuis.Failed, LGuis.Materials.Count, LDrawn.Surfaces, LDrawn.Drawn,
        LDrawn.WithoutGui, LDrawn.WithoutTextureCoordinates, LDrawn.Decals, LGuis.Quads, LDrawn.EmittedSurfaces,
        LDrawn.EmittedVerts,
        LDrawn.EmittedIndexes, LGuis.Log.WarningCount, LGuis.Log.Warnings.Count]);
      LGuiWarnings := LGuis.Log.Warnings.ToStringArray;
    end;
  finally
    LGuis.Free;
  end;
  Print(Format(SSummaryRenderDefs, [LStats.PointLights, LStats.PrelightLights, LStats.ProjectedLights,
    LStats.ProjectedLightsInAreas, LStats.InlineModels, LStats.Md5Models, LStats.OtherModels]));
  Print(Format(SSummaryRenderCalls, [LStats.EntityAdds, LStats.EntityUpdates, LStats.EntityFrees, LStats.LightAdds,
    LStats.LightUpdates, LStats.LightFrees]));
  Print(Format(SSummaryRenderViews, [LResult.Views, LResult.AmbientSurfaces, LResult.ViewLights,
    LResult.ProjectedViewLights, LResult.FogLights, LResult.BlendLights, LResult.LightSurfaces,
    LResult.LightSurfacesWithTriangles, LResult.LitIndexes, LResult.ProjectedLightSurfaces, LResult.Shadows,
    LResult.ShadowVolumes, LResult.TurboShadows, LResult.StaticShadows, LResult.PrelightShadows, LResult.Md5Shadows,
    LResult.ProjectedShadows, LResult.Interactions]));
  Print(Format(SSummaryRenderFlow, [LResult.LightDefs, LResult.LightRefs, LResult.FlowLights, LResult.FlowRefs,
    LResult.FlowDuplicateLights, LStats.SkinnedModels, LResult.DrawPasses, LResult.LightPasses, LResult.FogPasses,
    LResult.BlendPasses]));
  Print(Format(SSummaryRenderGuis, [LResult.GuiSurfaces, LResult.EntityGuiSurfaces, LResult.Subviews,
    LResult.MirrorSubviews, LResult.DecalSurfaces]));
  Print(Format(SSummaryRenderDecals, [LResult.GameDecals, LResult.GameOverlays, LResult.DecalEntities,
    LResult.DecalBlocks, LResult.DecalTriangles, LResult.OverlayEntities, LResult.SubviewScenes,
    LResult.SubviewDepth]));
  Print(Format(SSummaryRenderParticles, [LResult.ParticleEntities, LResult.ParticleSurfaces, LResult.LiveParticles,
    LResult.ParticleIndexes]));
  Print(Format(SSummaryRenderStaticFiles, [LResult.StaticFileEntities, LResult.StaticFileModels,
    LResult.StaticFileDefaultModels, LResult.StaticFileSurfaces, LResult.StaticFileVertexes,
    LResult.StaticFileIndexes]));
  if Assigned(AEngine.Game.FxRenderStats) then
    Print(Format(SSummaryRenderEffects, [AEngine.Game.FxRenderStats.GetAdded, AEngine.Game.FxRenderStats.GetUpdated,
      AEngine.Game.FxRenderStats.GetFreed, AEngine.Game.FxRenderStats.GetMissing]));
  if LGuiLine <> '' then
    Print(LGuiLine);
  for LWarning in LGuiWarnings do
    Print(Format(SGuiWarning, [LWarning]));
  if Assigned(AEngine.Game.ProjectileStats) then
    Print(Format(SSummaryProjectiles, [AEngine.Game.ProjectileStats.GetLaunched,
      AEngine.Game.ProjectileStats.GetExploded, AEngine.Game.ProjectileStats.GetFizzled]));
  if Assigned(AEngine.Game.DamageStats) then
    Print(Format(SSummaryDamage, [AEngine.Game.DamageStats.GetHits, AEngine.Game.DamageStats.GetHealth,
      AEngine.Game.DamageStats.GetKilled, AEngine.Game.DamageStats.GetRadiusDamages,
      AEngine.Game.DamageStats.GetRadiusVictims]));
  if Assigned(AEngine.Game.Smoke) then
    Print(Format(SSummarySmoke, [AEngine.Game.Smoke.TotalEmitted, AEngine.Game.Smoke.NumActiveSmokes,
      AEngine.Game.Smoke.NumActiveStages, AEngine.Game.SmokeRunner.Model.LastParticles,
      AEngine.Game.SmokeRunner.Model.LastSurfaces]));
  if Supports(AEngine.Game.DamageStats, ID3HeadStats, LHeads) then
    Print(Format(SSummaryHeads, [LHeads.GetHeads, LHeads.GetPresented, LHeads.GetLinked,
      LHeads.GetAttachmentDamages]));
  // only when a hit fell on a zone: the summary without fights stays as it was
  if Supports(AEngine.Game.DamageStats, ID3DamageZoneStats, LZones) and (LZones.GetZoneHits > 0) then
    Print(Format(SSummaryZones, [LZones.GetZoneHits, LZones.GetHeadHits, LZones.GetDamageBefore,
      LZones.GetDamageAfter]));
  PrintPlayerView(AEngine);
  // one line for every AI that has an enemy (none on a map where nobody fights)
  for LWarning in TD3AICombatSummary.Lines(AEngine.Game.Game) do
    Print(LWarning);
  // one line for every AI that is dead (none on a map where nobody dies)
  for LWarning in TD3DeadActorsSummary.Lines(AEngine.Game.Game) do
    Print(LWarning);
end;

function TryPlayerAnimationLine(const APlayer: TD3Player; out ALine: string): Boolean;
var
  LAnimation: TD3PlayerAnimation;
  LStats: TD3PlayerAnimationStats;
begin
  // only with g_playerScript on: the summary of before does not change
  ALine := '';
  Result := Assigned(APlayer.Animation);
  if not Result then
    Exit;
  LAnimation := APlayer.Animation as TD3PlayerAnimation;
  LStats := LAnimation.Stats;
  ALine := Format(SSummaryPlayerAnimation, [LStats.TorsoStates, LStats.LegsStates, LStats.TorsoAnims,
    LStats.LegsAnims, LStats.Turns, string(LAnimation.Anims.Torso.State),
    string(LAnimation.Animator.CurrentAnim(ANIMCHANNEL_TORSO).AnimName), string(LAnimation.Anims.Legs.State),
    string(LAnimation.Animator.CurrentAnim(ANIMCHANNEL_LEGS).AnimName)]);
end;

procedure TD3HeadlessApplication.PrintPlayerView(const AEngine: TD3Engine);
var
  LEntity: TD3Entity;
  LPlayer: TD3Player;
  LWeapon: ID3PlayerWeapon;
  LMuzzleRises: Integer;
  LFlashAdded: Integer;
  LFlashFreed: Integer;
  LLine: string;
  LMelee: TD3WeaponMelee;

  // two decimals: x87 and SSE can differ in the last bit of a float
  function Round2(const AValue: Single): string;
  begin
    Result := FormatFloat('0.00', AValue, TFormatSettings.Invariant);
  end;

begin
  LEntity := AEngine.Game.Game.GetLocalPlayer;
  if not (LEntity is TD3Player) then
    Exit;
  LPlayer := TD3Player(LEntity);
  LMuzzleRises := 0;
  LFlashAdded := 0;
  LFlashFreed := 0;
  LWeapon := LPlayer.Weapons.GetWeapon;
  if Assigned(LWeapon) and (LWeapon.GetEntity is TD3Weapon) then
  begin
    LMuzzleRises := TD3Weapon(LWeapon.GetEntity).MuzzleRise.Applied;
    if Assigned(TD3Weapon(LWeapon.GetEntity).FlashLight) then
    begin
      LFlashAdded := TD3Weapon(LWeapon.GetEntity).FlashLight.Added;
      LFlashFreed := TD3Weapon(LWeapon.GetEntity).FlashLight.Freed;
    end;
  end;
  Print(Format(SSummaryPlayerView, [Round2(LPlayer.View.Bob.EyeHeight), Round2(LPlayer.RenderView.FovX),
    Round2(LPlayer.RenderView.FovY), LPlayer.View.Feedback.RecoilKicks, LPlayer.View.Feedback.DamageKicks,
    Round2(LPlayer.View.LargestKick), LPlayer.View.WeaponPlacements, Round2(LPlayer.View.LargestGunAngle),
    LMuzzleRises, LFlashAdded, LFlashFreed]));
  if Assigned(LPlayer.Movement.Physics) then
    Print(Format(SSummaryPlayerPhysics, [Round2(LPlayer.Movement.Physics.GetOrigin.X),
      Round2(LPlayer.Movement.Physics.GetOrigin.Y), Round2(LPlayer.Movement.Physics.GetOrigin.Z),
      Round2(LPlayer.Movement.Physics.GetLinearVelocity.Length), Ord(LPlayer.Movement.Physics.HasGroundContacts),
      Ord(LPlayer.Movement.Physics.IsCrouching), LPlayer.Movement.Physics.GetWaterLevel,
      Round2(LPlayer.Movement.Travelled), LPlayer.Movement.Jumps, LPlayer.Movement.Steps,
      LPlayer.Movement.Landings, Round2(LPlayer.Movement.HighestFall), Round2(LPlayer.Movement.Speed.Stamina),
      LPlayer.Health, LPlayer.Movement.FrozenFrames, LPlayer.Movement.LastFrozenTime]));
  if TryPlayerAnimationLine(LPlayer, LLine) then
    Print(LLine);
  // only when they happened: the summary of a run without them does not change
  if (LPlayer.View.Fading.Fades > 0) or (LPlayer.View.Fading.Flashes > 0) then
    Print(Format(SSummaryViewFade, [LPlayer.View.Fading.Fades, LPlayer.View.Fading.Flashes,
      LPlayer.View.Fading.CoveredViews, Round2(LPlayer.View.Fading.FadeColor.X),
      Round2(LPlayer.View.Fading.FadeColor.Y), Round2(LPlayer.View.Fading.FadeColor.Z),
      Round2(LPlayer.View.Fading.FadeColor.W)]));
  LMelee := nil;
  if Assigned(LWeapon) and (LWeapon.GetEntity is TD3Weapon) then
    LMelee := TD3Weapon(LWeapon.GetEntity).Melee;
  if Assigned(LMelee) and (LMelee.Swings > 0) then
    Print(Format(SSummaryMelee, [LMelee.Swings, LMelee.Hits, LMelee.Damages, LMelee.Strikes]));
end;

procedure TD3HeadlessApplication.PrintSoundSummary(const AEngine: TD3Engine);
var
  LSamples: TSoundSampleStatistics;
  LDeviceState: string;
begin
  // the last lines: the samples of the cache (as listSounds sums them) and what the devices of the mixing got
  if not Assigned(AEngine.Sound) or not Assigned(AEngine.Sound.Digest) then
    Exit;
  LSamples := AEngine.Sound.SampleStatistics;
  Print(Format(SSummarySoundSamples, [LSamples.Sounds, LSamples.Loaded, LSamples.Defaulted, LSamples.Stereo,
    LSamples.TotalSamples, LSamples.MemoryBytes shr 10, LSamples.ListedMilliseconds, LSamples.LoadedMilliseconds]));
  Print(Format(SSummarySoundMix, [AEngine.Sound.Digest.Blocks, AEngine.Sound.Digest.Values,
    AEngine.Sound.Digest.DigestText]));
  if Assigned(AEngine.Sound.Recorder) then
    Print(Format(SSummarySoundRecord, [FEnvironment.Sound.RecordPath, AEngine.Sound.Recorder.DataBytes]));
  if Assigned(AEngine.Sound.Device) then
  begin
    if AEngine.Sound.Device.IsOpen then
      LDeviceState := SDeviceOpen
    else
      LDeviceState := SDeviceClosed;
    Print(Format(SSummarySoundDevice, [LDeviceState, AEngine.Sound.Device.QueuedBlocks,
      AEngine.Sound.Device.DroppedBlocks, AEngine.Sound.Device.Underruns]));
  end;
end;

end.
