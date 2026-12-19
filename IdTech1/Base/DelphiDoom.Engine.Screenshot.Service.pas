{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the screenshots of the game over Framework\Sistema\Screenshot }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Screenshot.Service;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.SaveFileNames.Intf,
  DelphiDoom.Screenshot.Intf,
  DelphiDoom.Engine.Screenshot.Intf,
  DelphiDoom.Engine.Video.DisplayOutput.Intf;

type
  /// <summary>
  ///   M_ScreenShot and M_FixScreenshotFormat of the old m_misc.pas: the screen is read once with
  ///   IEngineDisplayOutput.ReadScreen32 and given to the writer of Framework\Sistema\Screenshot, which
  ///   chooses the names and the encoders (and the copy in JPEG of the option mirrorjpgsshot)
  /// </summary>
  TEngineScreenshotService = class(TInterfacedObject, IEngineScreenshot)
  strict private
    FWriter: IScreenshotWriter;
    FTargets: IScreenshotTargets;
    FSaveFileNames: ISaveFileNames;
    FDisplay: IEngineDisplayOutput;
  public
    /// <summary>Builds the service over its writer, names, folders and display</summary>
    /// <param name="ASaveFileNames">Where the folder DATA goes (the working folder of the CD-ROM when needed)</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const AWriter: IScreenshotWriter; const ATargets: IScreenshotTargets;
      const ASaveFileNames: ISaveFileNames; const ADisplay: IEngineDisplayOutput);
    /// <summary>
    ///   Writes the screen to AFileName, or to a file of DATA\SCREENSHOTS with a generated name,
    ///   and tells the player unless ASilent
    /// </summary>
    procedure Take(const AFileName: string = ''; const ASilent: Boolean = False);
    /// <summary>Makes the format of the settings one of PNG, JPG and TGA</summary>
    procedure FixFormat;
  end;

implementation

uses
  d_delphi,
  doomdef,
{$IFDEF DOOM}
  doomstat,
{$ENDIF}
  d_player,
  g_game,
  d_main,
  m_base,
  m_misc,
  DelphiDoom.Screenshot.Types,
  DelphiDoom.Screenshot.Formats;

const
  SWriterIsNil = 'TEngineScreenshotService: the writer is nil';
  STargetsIsNil = 'TEngineScreenshotService: the names of the files are nil';
  SSaveFileNamesIsNil = 'TEngineScreenshotService: the names of the saved files are nil';
  SDisplayIsNil = 'TEngineScreenshotService: the display is nil';
  SScreenshotFailed = 'Couldn''t create a screenshot';
  SScreenshotDone = 'screen shot';

{ TEngineScreenshotService }

constructor TEngineScreenshotService.Create(const AWriter: IScreenshotWriter;
  const ATargets: IScreenshotTargets; const ASaveFileNames: ISaveFileNames;
  const ADisplay: IEngineDisplayOutput);
begin
  inherited Create;
  if not Assigned(AWriter) then
    raise EArgumentNilException.Create(SWriterIsNil);
  if not Assigned(ATargets) then
    raise EArgumentNilException.Create(STargetsIsNil);
  if not Assigned(ASaveFileNames) then
    raise EArgumentNilException.Create(SSaveFileNamesIsNil);
  if not Assigned(ADisplay) then
    raise EArgumentNilException.Create(SDisplayIsNil);
  FWriter := AWriter;
  FTargets := ATargets;
  FSaveFileNames := ASaveFileNames;
  FDisplay := ADisplay;
end;

procedure TEngineScreenshotService.FixFormat;
begin
  TDelphiRoutines.trimprocU(TMiscState.screenshotformat);
  if TDelphiRoutines.CharPos('.', TMiscState.screenshotformat) = 1 then
    Delete(TMiscState.screenshotformat, 1, 1);
  if TMiscState.screenshotformat = '' then
  begin
    TMiscState.screenshotformat := 'PNG';
    Exit;
  end;
  if TMiscState.screenshotformat <> 'PNG' then
    if TMiscState.screenshotformat <> 'JPG' then
      if TMiscState.screenshotformat <> 'TGA' then
        TMiscState.screenshotformat := 'PNG';
end;

procedure TEngineScreenshotService.Take(const AFileName: string = ''; const ASilent: Boolean = False);
var
  LTarget: TScreenshotTarget;
  LFormat: TScreenshotFormat;
  LBuffer: TBytes;
  LGame: string;
  LSaved: Boolean;
  LFolder: string;
  LDate: TDateTime;
  LStamp: string;
begin
  FixFormat;
  LFolder := FSaveFileNames.ResolveName('DATA');
  TDelphiRoutines.MkDir(LFolder);
  TDelphiRoutines.MkDir(LFolder + '\SCREENSHOTS');
  TDelphiRoutines.MkDir(LFolder + '\SCREENSHOTS\TGA');
  TDelphiRoutines.MkDir(LFolder + '\SCREENSHOTS\JPG');
  TDelphiRoutines.MkDir(LFolder + '\SCREENSHOTS\PNG');
  if AFileName = '' then
  begin
{$IFDEF DOOM}
    if TGameStatState.customgame in [cg_chex, cg_chex2] then
      LGame := 'CHEX'
    else if TGameStatState.customgame = cg_hacx then
      LGame := 'HACX'
    else
{$ENDIF}
    LGame := _GAME;

    LDate := TDelphiRoutines.NowTime;
    LStamp := TDelphiRoutines.formatDateTimeAsString('yyyymmdd', LDate) + '_' + TDelphiRoutines.formatDateTimeAsString('hhnnsszzz', LDate);

    TScreenshotFormats.TryParse(TMiscState.screenshotformat, LFormat);
    LTarget := FTargets.ForGenerated(LGame, LStamp, LFormat);
  end
  else
    LTarget := FTargets.ForFileName(AFileName);

  SetLength(LBuffer, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * 4);
  FDisplay.ReadScreen32(Pointer(LBuffer));
  LSaved := FWriter.Save(LTarget, Pointer(LBuffer), TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT,
    FDisplay.IsScreenBottomUp, TMiscState.mirrorjpgsshot);

  if not ASilent then
  begin
    if LSaved then
      TGameSession.Players[TGameSession.ConsolePlayer]._message := SScreenshotDone
    else
      TGameSession.Players[TGameSession.ConsolePlayer]._message := SScreenshotFailed;
  end;
end;

end.
