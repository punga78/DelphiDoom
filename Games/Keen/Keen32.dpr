{******************************************************************************}
{                                                                              }
{  Keen32: Commander Keen in Keen Dreams, port of the source code of           }
{  id Software (1991) to Delphi. Without arguments it is the game, in a window: }
{  the start screens, the control panel, the levels. With -list, -map, -view or  }
{  -png it writes the maps of the game as text or as PNG pictures and stops;    }
{  with -sound it plays a sound effect and writes what the mixer did; with      }
{  -script the game runs without a window, driven by a file of keys             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program Keen32;

{$APPTYPE CONSOLE}

{$R 'Keen32_Icon.res' 'Keen32_Icon.rc'}

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.CommandLineCursor.Intf,
  DelphiDoom.CommandLine.ProgramFactory,
  DelphiDoom.Keen.Types in 'DelphiDoom.Keen.Types.pas',
  DelphiDoom.Keen.GameTypes in 'DelphiDoom.Keen.GameTypes.pas',
  DelphiDoom.Keen.ActionContext.Intf in 'DelphiDoom.Keen.ActionContext.Intf.pas',
  DelphiDoom.Keen.ActionGroup.Intf in 'DelphiDoom.Keen.ActionGroup.Intf.pas',
  DelphiDoom.Keen.Actions.Intf in 'DelphiDoom.Keen.Actions.Intf.pas',
  DelphiDoom.Keen.ActionView.Intf in 'DelphiDoom.Keen.ActionView.Intf.pas',
  DelphiDoom.Keen.ActorPhysics.Intf in 'DelphiDoom.Keen.ActorPhysics.Intf.pas',
  DelphiDoom.Keen.ActorSpawner.Intf in 'DelphiDoom.Keen.ActorSpawner.Intf.pas',
  DelphiDoom.Keen.AdLibPort.Intf in 'DelphiDoom.Keen.AdLibPort.Intf.pas',
  DelphiDoom.Keen.AudioLock.Intf in 'DelphiDoom.Keen.AudioLock.Intf.pas',
  DelphiDoom.Keen.AudioMixer.Intf in 'DelphiDoom.Keen.AudioMixer.Intf.pas',
  DelphiDoom.Keen.ChunkLayout.Intf in 'DelphiDoom.Keen.ChunkLayout.Intf.pas',
  DelphiDoom.Keen.ChunkSource.Intf in 'DelphiDoom.Keen.ChunkSource.Intf.pas',
  DelphiDoom.Keen.DataFiles.Intf in 'DelphiDoom.Keen.DataFiles.Intf.pas',
  DelphiDoom.Keen.EgaMemory.Intf in 'DelphiDoom.Keen.EgaMemory.Intf.pas',
  DelphiDoom.Keen.FlowerChanger.Intf in 'DelphiDoom.Keen.FlowerChanger.Intf.pas',
  DelphiDoom.Keen.GameData.Intf in 'DelphiDoom.Keen.GameData.Intf.pas',
  DelphiDoom.Keen.GameEvents.Intf in 'DelphiDoom.Keen.GameEvents.Intf.pas',
  DelphiDoom.Keen.Graphics.Intf in 'DelphiDoom.Keen.Graphics.Intf.pas',
  DelphiDoom.Keen.Huffman.Intf in 'DelphiDoom.Keen.Huffman.Intf.pas',
  DelphiDoom.Keen.ImageEncoder.Intf in 'DelphiDoom.Keen.ImageEncoder.Intf.pas',
  DelphiDoom.Keen.Input.Intf in 'DelphiDoom.Keen.Input.Intf.pas',
  DelphiDoom.Keen.InputPump.Intf in 'DelphiDoom.Keen.InputPump.Intf.pas',
  DelphiDoom.Keen.Joysticks.Intf in 'DelphiDoom.Keen.Joysticks.Intf.pas',
  DelphiDoom.Keen.Map.Intf in 'DelphiDoom.Keen.Map.Intf.pas',
  DelphiDoom.Keen.MapExporter.Intf in 'DelphiDoom.Keen.MapExporter.Intf.pas',
  DelphiDoom.Keen.MapRenderer.Intf in 'DelphiDoom.Keen.MapRenderer.Intf.pas',
  DelphiDoom.Keen.MapSource.Intf in 'DelphiDoom.Keen.MapSource.Intf.pas',
  DelphiDoom.Keen.Mouse.Intf in 'DelphiDoom.Keen.Mouse.Intf.pas',
  DelphiDoom.Keen.ObjectList.Intf in 'DelphiDoom.Keen.ObjectList.Intf.pas',
  DelphiDoom.Keen.OffsetTable.Intf in 'DelphiDoom.Keen.OffsetTable.Intf.pas',
  DelphiDoom.Keen.PlayerFunctions.Intf in 'DelphiDoom.Keen.PlayerFunctions.Intf.pas',
  DelphiDoom.Keen.PlayState.Intf in 'DelphiDoom.Keen.PlayState.Intf.pas',
  DelphiDoom.Keen.Random.Intf in 'DelphiDoom.Keen.Random.Intf.pas',
  DelphiDoom.Keen.Refresh.Intf in 'DelphiDoom.Keen.Refresh.Intf.pas',
  DelphiDoom.Keen.Rlew.Intf in 'DelphiDoom.Keen.Rlew.Intf.pas',
  DelphiDoom.Keen.SampleSource.Intf in 'DelphiDoom.Keen.SampleSource.Intf.pas',
  DelphiDoom.Keen.SoundManager.Intf in 'DelphiDoom.Keen.SoundManager.Intf.pas',
  DelphiDoom.Keen.Speaker.Intf in 'DelphiDoom.Keen.Speaker.Intf.pas',
  DelphiDoom.Keen.SpriteCache.Intf in 'DelphiDoom.Keen.SpriteCache.Intf.pas',
  DelphiDoom.Keen.StateTable.Intf in 'DelphiDoom.Keen.StateTable.Intf.pas',
  DelphiDoom.Keen.TileInfo.Intf in 'DelphiDoom.Keen.TileInfo.Intf.pas',
  DelphiDoom.Keen.Video.Intf in 'DelphiDoom.Keen.Video.Intf.pas',
  DelphiDoom.Keen.ViewExporter.Intf in 'DelphiDoom.Keen.ViewExporter.Intf.pas',
  DelphiDoom.Keen.WorkingMap.Intf in 'DelphiDoom.Keen.WorkingMap.Intf.pas',
  DelphiDoom.Keen.Intf in 'DelphiDoom.Keen.Intf.pas',
  DelphiDoom.Keen.HostAudio in 'DelphiDoom.Keen.HostAudio.pas',
  DelphiDoom.Keen.HostClock in 'DelphiDoom.Keen.HostClock.pas',
  DelphiDoom.Keen.HostEvents in 'DelphiDoom.Keen.HostEvents.pas',
  DelphiDoom.Keen.GameRunner in 'DelphiDoom.Keen.GameRunner.pas',
  DelphiDoom.Keen.Parameters in 'DelphiDoom.Keen.Parameters.pas',
  DelphiDoom.Keen.Composition in 'DelphiDoom.Keen.Composition.pas';

const
  SImportSaveNeedsExe = 'Keen: -importsave needs -exe with the KDREAMS.EXE that wrote the game';

procedure ShowUsage;
begin
  Writeln('Keen32 [-data <folder>]... [-map <number>] [-png <file>] [-list] [-view <tile x> <tile y>]');
  Writeln('  -view   the screen of the game (320x200, the video manager and the refresh manager) with the origin at a tile');
  Writeln('  -data   a folder with KDREAMS.EGA, KDREAMS.MAP, KDREAMS.AUD and the .KDR headers (default: the current one)');
  Writeln('  -map    the map to draw (default 0)');
  Writeln('  -png    the file to write (default keen_map<number>.png)');
  Writeln('  -list   write the maps of the game and stop');
  Writeln('  -sound  play a sound effect (0..27) and write what the mixer did; -pcspeaker for the PC speaker instead of');
  Writeln('          the AdLib card, -nodevice to leave the sound output of the machine closed');
  Writeln('Without -list, -map, -png, -view and -sound the game starts (the data next to the program if no -data):');
  Writeln('  -scale <n>       the size of a pixel in the window (default 3)');
  Writeln('  -save <folder>   where KDREAMS.CFG and the saved games go (default: the first data folder)');
  Writeln('  -nodevice        no sound device');
  Writeln('  -comp            the compatibility mode of the original for the scrolling');
  Writeln('  -warp <level>    start a game at a level (0 is the world map)');
  Writeln('  -quitafter <s>   close the window after some seconds');
  Writeln('  -script <file>   no window: the keys and the pictures of a script, a tic of the game for each wait');
  Writeln('  -shots <folder>  where the pictures of the script go');
  Writeln('  -report          write the speed (tics, refreshes, pictures a second), the state of the game and of the mixer at the end');
  Writeln('  nomouse, nojoys, noal, comp, TEDLEVEL <n>  the parameters of the original, with or without a dash (nosb, nodr, noss, sst, ss1..ss3 and HIDDENCARD are accepted and change nothing)');
  Writeln('  -importsave <file> -exe <KDREAMS.EXE> [-slot <0..6>] [-save <folder>]  make a saved game of the DOS program one of this port');
  Writeln('  -coarsetimer     leave the timer of Windows at its tick of 15.6 ms (to compare the speed of the game)');
end;

var
  LFolders: TArray<string>;
  LMapNumber: Integer;
  LPng: string;
  LList: Boolean;
  LView: Boolean;
  LViewX: Integer;
  LViewY: Integer;
  LArgument: string;
  LCursor: ICommandLineCursor;
  LData: IKeenGameData;
  LMap: IKeenMap;
  LNumber: Integer;
  LSound: Integer;
  LSoundMode: TKeenSoundMode;
  LUseDevice: Boolean;
  LExport: Boolean;
  LOptions: TKeenRunOptions;
  LProgramFolder: string;
  LOriginal: TArray<string>;
  LInformation: string;
  LImportSave: string;
  LImportExe: string;
  LImportSlot: Integer;
  LParameters: TKeenOriginalParameters;

begin
{$IFDEF DEBUG}
  // a debug build says what it did not free when it ends
  ReportMemoryLeaksOnShutdown := True;
{$ENDIF}
  try
    // main of kd_main.c: /VER and /? as the first argument write a text and end
    if (ParamCount >= 1) and TKeenParameters.TryInformation(ParamStr(1), LInformation) then
    begin
      Write(LInformation);
      Exit;
    end;
    LMapNumber := 0;
    LImportSlot := 0;
    LPng := '';
    LList := False;
    LView := False;
    LViewX := 0;
    LViewY := 0;
    LSound := -1;
    LSoundMode := ksmAdLib;
    LUseDevice := True;
    LExport := False;
    LOptions := TKeenRunOptions.Defaults;
    LCursor := TProgramCommandLineFactory.CreateCursor(TProgramCommandLineFactory.CreateProcessCommandLine);
    while LCursor.Next(LArgument) do
    begin
      if (LArgument = '-data') and (LCursor.Remaining >= 1) then
      begin
        SetLength(LFolders, Length(LFolders) + 1);
        LFolders[High(LFolders)] := LCursor.Value;
      end
      else if (LArgument = '-map') and (LCursor.Remaining >= 1) then
      begin
        LMapNumber := StrToInt(LCursor.Value);
        LExport := True;
      end
      else if (LArgument = '-png') and (LCursor.Remaining >= 1) then
      begin
        LPng := LCursor.Value;
        LExport := True;
      end
      else if (LArgument = '-view') and (LCursor.Remaining >= 2) then
      begin
        // the screen of the game with the origin at a tile of the map
        LView := True;
        LViewX := StrToInt(LCursor.Value) * 256;
        LViewY := StrToInt(LCursor.Value) * 256;
        LExport := True;
      end
      else if (LArgument = '-sound') and (LCursor.Remaining >= 1) then
        LSound := StrToInt(LCursor.Value)
      else if LArgument = '-pcspeaker' then
        LSoundMode := ksmPC
      else if LArgument = '-nodevice' then
      begin
        LUseDevice := False;
        LOptions.UseSoundDevice := False;
      end
      else if LArgument = '-list' then
      begin
        LList := True;
        LExport := True;
      end
      else if (LArgument = '-scale') and (LCursor.Remaining >= 1) then
        LOptions.Scale := StrToInt(LCursor.Value)
      else if (LArgument = '-save') and (LCursor.Remaining >= 1) then
        LOptions.SaveFolder := LCursor.Value
      else if LArgument = '-comp' then
        LOptions.Compatibility := True
      else if (LArgument = '-warp') and (LCursor.Remaining >= 1) then
        LOptions.StartLevel := StrToInt(LCursor.Value)
      else if (LArgument = '-quitafter') and (LCursor.Remaining >= 1) then
        LOptions.QuitAfterSeconds := StrToFloat(LCursor.Value, TFormatSettings.Invariant)
      else if (LArgument = '-script') and (LCursor.Remaining >= 1) then
        LOptions.ScriptFile := LCursor.Value
      else if (LArgument = '-shots') and (LCursor.Remaining >= 1) then
        LOptions.ShotFolder := LCursor.Value
      else if LArgument = '-report' then
        LOptions.Report := True
      else if LArgument = '-coarsetimer' then
        LOptions.CoarseTimer := True
      else if (LArgument = '-importsave') and (LCursor.Remaining >= 1) then
        LImportSave := LCursor.Value
      else if (LArgument = '-exe') and (LCursor.Remaining >= 1) then
        LImportExe := LCursor.Value
      else if (LArgument = '-slot') and (LCursor.Remaining >= 1) then
        LImportSlot := StrToInt(LCursor.Value)
      else if TKeenParameters.IsOriginal(LArgument) then
      begin
        // the parameters of the original (nomouse, nojoys, comp, noal, TEDLEVEL <n>...), with or without the dash
        LOriginal := LOriginal + [LArgument];
        if TKeenParameters.TakesValue(LArgument) and (LCursor.Remaining >= 1) then
          LOriginal := LOriginal + [LCursor.Value];
      end
      else
      begin
        ShowUsage;
        System.ExitCode := 2;
        Exit;
      end;
    end;
    if LImportSave <> '' then
    begin
      // a saved game of the DOS program becomes one of this port
      if LImportExe = '' then
        raise EKeenException.Create(SImportSaveNeedsExe);
      if LOptions.SaveFolder = '' then
        LOptions.SaveFolder := GetCurrentDir;
      Writeln(TKeenComposition.ImportDosSave(LImportSave, LImportExe, LOptions.SaveFolder, LImportSlot));
      Exit;
    end;
    LParameters := TKeenParameters.Parse(LOriginal);
    LOptions.NoMouse := LParameters.NoMouse;
    LOptions.NoJoysticks := LParameters.NoJoysticks;
    LOptions.NoAdLib := LParameters.NoAdLibDetection;
    if LParameters.Compatibility then
      LOptions.Compatibility := True;
    if (not LExport) and (LSound < 0) then
    begin
      // the game: the data next to the program when no folder is given, as the original has them
      if Length(LFolders) = 0 then
      begin
        LProgramFolder := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
        if FileExists(LProgramFolder + PathDelim + 'KDREAMS.EGA') then
          LFolders := [LProgramFolder]
        else
          LFolders := [GetCurrentDir];
      end;
      LOptions.Folders := LFolders;
      System.ExitCode := TKeenGameRunner.Run(LOptions);
      Exit;
    end;
    if Length(LFolders) = 0 then
      LFolders := [GetCurrentDir];
    if LPng = '' then
      LPng := Format('keen_map%d.png', [LMapNumber]);

    LData := TKeenComposition.OpenGameData(LFolders);
    if LList then
    begin
      for LNumber in LData.Maps.MapNumbers do
      begin
        LMap := LData.Maps.LoadMap(LNumber);
        Writeln(Format('%2d  %-18s %3d x %3d', [LNumber, LMap.Name, LMap.Width, LMap.Height]));
      end;
      Exit;
    end;
    if LSound >= 0 then
    begin
      Writeln(TKeenComposition.PlaySoundReport(LData, LSound, LSoundMode, LUseDevice));
      Exit;
    end;
    if LView then
    begin
      TKeenComposition.CreateViewExporter(LData).SaveViewPicture(LMapNumber, LViewX, LViewY, [], LPng);
      Writeln('View of the map ', LMapNumber, ' saved in ', LPng);
      Exit;
    end;
    TKeenComposition.CreateMapExporter(LData).SaveMapPicture(LMapNumber, LPng);
    Writeln('Map ', LMapNumber, ' saved in ', LPng);
  except
    on E: Exception do
    begin
      Writeln(ErrOutput, E.ClassName, ': ', E.Message);
      System.ExitCode := 1;
    end;
  end;
end.
