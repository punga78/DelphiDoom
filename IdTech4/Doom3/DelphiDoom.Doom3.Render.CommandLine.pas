{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the command line of the modes with a backend   }
{                                                                              }
{  Doom3 -record <file> [-frames N] [-from F] [-width W] [-height H]           }
{    [-events <file>] +...                                                     }
{  Doom3 -glwindow [-frames N] [-width W] [-height H] [-events <file>]         }
{    [-sound] +...                                                             }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Render.CommandLine;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>The mode of the program with the backend</summary>
  TD3RenderMode = (None, Recording, GlWindow);

  /// <summary>
  ///   The options of the modes with the ARB2 backend; they come before the first + command, every argument from it
  ///   on goes to the engine
  /// </summary>
  TD3RenderCommandLine = record
    Mode: TD3RenderMode;
    /// <summary>The file of the GL calls of -record</summary>
    FileName: string;
    /// <summary>The frames of the game to run</summary>
    Frames: Integer;
    /// <summary>The first frame of the game that is drawn (-record)</summary>
    FirstFrame: Integer;
    /// <summary>The size of the view (and of the window)</summary>
    Width: Integer;
    Height: Integer;
    /// <summary>The file of the recorded events of -events (empty: no input)</summary>
    EventsFile: string;
    /// <summary>-sound of -glwindow: the mixing is played on the sound card</summary>
    Sound: Boolean;
    /// <summary>The arguments of the engine</summary>
    EngineArguments: TArray<AnsiString>;
    /// <summary>True when the arguments ask for -record or -glwindow</summary>
    class function IsRequested(const AArguments: TArray<string>): Boolean; static;
    /// <summary>
    ///   The mode the arguments name first before the first + command (None without one): the program chooses its
    ///   application by it, so that wrong options of a mode print the usage of that mode
    /// </summary>
    class function RequestedMode(const AArguments: TArray<string>): TD3RenderMode; static;
    /// <summary>False when the options are wrong (an unknown option, a missing or bad value, no mode)</summary>
    class function TryParse(const AArguments: TArray<string>; out ACommandLine: TD3RenderCommandLine): Boolean; static;
  end;

const
  /// <summary>Frames run when -frames is not given</summary>
  D3_RENDER_DEFAULT_FRAMES = 60;
  /// <summary>The size of the views of the render summary</summary>
  D3_RENDER_DEFAULT_WIDTH = 640;
  D3_RENDER_DEFAULT_HEIGHT = 480;

implementation

uses
  System.SysUtils;

const
  SRecordOption = '-record';
  SGlWindowOption = '-glwindow';
  SFramesOption = '-frames';
  SFromOption = '-from';
  SWidthOption = '-width';
  SHeightOption = '-height';
  SEventsOption = '-events';
  SSoundOption = '-sound';

{ TD3RenderCommandLine }

class function TD3RenderCommandLine.IsRequested(const AArguments: TArray<string>): Boolean;
begin
  Result := RequestedMode(AArguments) <> TD3RenderMode.None;
end;

class function TD3RenderCommandLine.RequestedMode(const AArguments: TArray<string>): TD3RenderMode;
var
  LArgument: string;
begin
  // the first mode named before the first + command, whatever the other options are
  Result := TD3RenderMode.None;
  for LArgument in AArguments do
  begin
    if LArgument.StartsWith('+') then
      Exit;
    if SameText(LArgument, SRecordOption) then
      Exit(TD3RenderMode.Recording);
    if SameText(LArgument, SGlWindowOption) then
      Exit(TD3RenderMode.GlWindow);
  end;
end;

class function TD3RenderCommandLine.TryParse(const AArguments: TArray<string>;
  out ACommandLine: TD3RenderCommandLine): Boolean;
var
  LIndex: Integer;
  LArgument: string;
  LEngineStarted: Boolean;
  LFramesGiven: Boolean;

  function NextNumber(out AValue: Integer): Boolean;
  begin
    Inc(LIndex);
    Result := (LIndex <= High(AArguments)) and TryStrToInt(AArguments[LIndex], AValue) and (AValue >= 1);
  end;

begin
  ACommandLine := Default(TD3RenderCommandLine);
  ACommandLine.Frames := D3_RENDER_DEFAULT_FRAMES;
  ACommandLine.FirstFrame := 1;
  ACommandLine.Width := D3_RENDER_DEFAULT_WIDTH;
  ACommandLine.Height := D3_RENDER_DEFAULT_HEIGHT;
  LEngineStarted := False;
  LFramesGiven := False;
  LIndex := 0;
  while LIndex <= High(AArguments) do
  begin
    LArgument := AArguments[LIndex];
    // the options come before the first + command (whose values may start with -)
    LEngineStarted := LEngineStarted or LArgument.StartsWith('+');
    if LEngineStarted then
      ACommandLine.EngineArguments := ACommandLine.EngineArguments + [AnsiString(LArgument)]
    else if SameText(LArgument, SRecordOption) and (ACommandLine.Mode = TD3RenderMode.None) then
    begin
      Inc(LIndex);
      if LIndex > High(AArguments) then
        Exit(False);
      ACommandLine.Mode := TD3RenderMode.Recording;
      ACommandLine.FileName := AArguments[LIndex];
    end
    else if SameText(LArgument, SGlWindowOption) and (ACommandLine.Mode = TD3RenderMode.None) then
      ACommandLine.Mode := TD3RenderMode.GlWindow
    else if SameText(LArgument, SFramesOption) then
    begin
      if not NextNumber(ACommandLine.Frames) then
        Exit(False);
      LFramesGiven := True;
    end
    else if SameText(LArgument, SFromOption) then
    begin
      if not NextNumber(ACommandLine.FirstFrame) then
        Exit(False);
    end
    else if SameText(LArgument, SWidthOption) then
    begin
      if not NextNumber(ACommandLine.Width) then
        Exit(False);
    end
    else if SameText(LArgument, SHeightOption) then
    begin
      if not NextNumber(ACommandLine.Height) then
        Exit(False);
    end
    else if SameText(LArgument, SEventsOption) then
    begin
      Inc(LIndex);
      if (LIndex > High(AArguments)) or (AArguments[LIndex] = '') or AArguments[LIndex].StartsWith('+') then
        Exit(False);
      ACommandLine.EventsFile := AArguments[LIndex];
    end
    else if SameText(LArgument, SSoundOption) then
      ACommandLine.Sound := True
    else
      Exit(False);
    Inc(LIndex);
  end;
  // the window runs until it is closed, unless the frames are given
  if (ACommandLine.Mode = TD3RenderMode.GlWindow) and not LFramesGiven then
    ACommandLine.Frames := 0;
  // the calls of -record are not played: the sound card is only for the window
  Result := ((ACommandLine.Mode = TD3RenderMode.Recording) and (ACommandLine.FileName <> '') and
    not ACommandLine.Sound) or
    (ACommandLine.Mode = TD3RenderMode.GlWindow);
end;

end.
