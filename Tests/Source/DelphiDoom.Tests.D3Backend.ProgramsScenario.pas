{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scenarios of the ARB programs }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ProgramsScenario;

{$I DelphiDoom.D3Backend.inc}

// Runs a scenario of Tests\Data\D3Backend\programs on TD3ArbPrograms with the recording device and writes the same
// lines as Tools\Verifica\255\harness_programs.cpp writes for the real draw_arb2.cpp (the format is in the header of
// the driver).

interface

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.ProgramSource.Intf,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.D3Backend.ArbPrograms,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  /// <summary>
  ///   The scenario runner: one table of programs for the whole scenario, made at the first command that needs it
  ///   (the config before it is the one of the table, a config after it changes the table as glConfig changes the
  ///   original)
  /// </summary>
  TTestD3ProgramsScenario = class
  strict private
    FOutput: TStrings;
    FScenarioFolder: string;
    FSource: ID3ProgramSource;
    FSourceGiven: Boolean;
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FAnswers: TD3GlDriverAnswers;
    FAnswersReference: IInterface;
    FConfig: TD3ProgramConfig;
    FPrograms: TD3ArbPrograms;
    FProgramsReference: IInterface;
    function GetPrograms: TD3ArbPrograms;
    procedure Configure(const AArguments: string);
    procedure Answer(const AArguments: string);
    procedure Find(const AArguments: string);
    procedure Dump;
    procedure Stat(const AName: string);
    procedure Run(const ACommand, AArguments: string);
    procedure Flush;
    class function Number(const AText: string): Integer; static;
  public
    /// <summary>
    ///   The lines go to AOutput, which the caller owns; the folder of a 'folder' command is relative to
    ///   AScenarioFolder. With a source (the programs of the game in their pk4) the 'folder' commands are ignored
    /// </summary>
    constructor Create(const AOutput: TStrings; const AScenarioFolder: string;
      const ASource: ID3ProgramSource = nil);
    /// <summary>Runs every command of the scenario, then gives what the console keeps</summary>
    procedure Execute(const AScenario: TStrings);
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FolderProgramSource,
  DelphiDoom.Tests.D3Backend.ProgramsLog;

const
  SUnknownCommand = 'comando sconosciuto: %s';
  SNoFolder = 'manca il comando folder prima dei programmi';

{ TTestD3ProgramsScenario }

constructor TTestD3ProgramsScenario.Create(const AOutput: TStrings; const AScenarioFolder: string;
  const ASource: ID3ProgramSource);
begin
  inherited Create;
  FOutput := AOutput;
  FScenarioFolder := AScenarioFolder;
  FSource := ASource;
  FSourceGiven := Assigned(ASource);
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FAnswers := TD3GlDriverAnswers.Create;
  FAnswersReference := FAnswers;
  // the glConfig of the driver before a config command
  FConfig := TD3ProgramConfig.Make;
end;

class function TTestD3ProgramsScenario.Number(const AText: string): Integer;
var
  LText: string;
begin
  LText := Trim(AText);
  if LText.StartsWith('0x', True) then
    LText := '$' + LText.Substring(2);
  Result := Integer(StrToInt64(LText));
end;

function TTestD3ProgramsScenario.GetPrograms: TD3ArbPrograms;
begin
  if not Assigned(FPrograms) then
  begin
    if not Assigned(FSource) then
      raise Exception.Create(SNoFolder);
    FPrograms := TD3ArbPrograms.Create(TD3RecordingGlDevice.Create(FRecorder, FAnswers), FSource,
      TTestD3ProgramsLog.Create(FRecorder.Lines), FConfig);
    FProgramsReference := FPrograms;
  end;
  Result := FPrograms;
end;

procedure TTestD3ProgramsScenario.Configure(const AArguments: string);
var
  LPair: string;
  LKey: string;
  LValue: Boolean;
begin
  for LPair in AArguments.Split([' '], TStringSplitOptions.ExcludeEmpty) do
  begin
    LKey := LPair.Substring(0, LPair.IndexOf('='));
    LValue := Number(LPair.Substring(LPair.IndexOf('=') + 1)) <> 0;
    if LKey = 'initialized' then
      FConfig.IsInitialized := LValue
    else if LKey = 'vp' then
      FConfig.VertexProgramAvailable := LValue
    else if LKey = 'fp' then
      FConfig.FragmentProgramAvailable := LValue;
  end;
  // glConfig is read at every call of the original: the table keeps its programs and takes the new configuration
  if Assigned(FPrograms) then
    FPrograms.SetConfig(FConfig);
end;

procedure TTestD3ProgramsScenario.Answer(const AArguments: string);
var
  LSpace: Integer;
  LKind: string;
  LValue: string;
begin
  LSpace := AArguments.IndexOf(' ');
  if LSpace < 0 then
  begin
    LKind := AArguments;
    LValue := '';
  end
  else
  begin
    LKind := AArguments.Substring(0, LSpace);
    LValue := AArguments.Substring(LSpace + 1).TrimLeft;
  end;
  if LKind = 'error' then
    FAnswers.QueueError(Cardinal(Number(LValue)))
  else if LKind = 'position' then
    FAnswers.QueueInteger(D3_GL_PROGRAM_ERROR_POSITION, Number(LValue))
  else if LKind = 'string' then
    FAnswers.QueueString(D3_GL_PROGRAM_ERROR_STRING, AnsiString(LValue))
  else
    raise Exception.CreateFmt(SUnknownCommand, ['answer ' + LKind]);
end;

procedure TTestD3ProgramsScenario.Find(const AArguments: string);
var
  LSpace: Integer;
  LTarget: Cardinal;
begin
  LSpace := AArguments.IndexOf(' ');
  if AArguments.Substring(0, LSpace) = 'vp' then
    LTarget := D3_GL_VERTEX_PROGRAM
  else
    LTarget := D3_GL_FRAGMENT_PROGRAM;
  FRecorder.Lines.Add(Format('IDENT %d', [GetPrograms.FindProgram(LTarget,
    AnsiString(AArguments.Substring(LSpace + 1).TrimLeft))]));
end;

procedure TTestD3ProgramsScenario.Dump;
var
  LPrograms: TD3ArbPrograms;
  LIndex: Integer;
  LEntry: TD3ProgramEntry;
begin
  LPrograms := GetPrograms;
  for LIndex := 0 to LPrograms.Count - 1 do
  begin
    LEntry := LPrograms.Entry(LIndex);
    FRecorder.Lines.Add(Format('PROG %d $%.4X %d %s', [LIndex, LEntry.Target, LEntry.Ident, string(LEntry.Name)]));
  end;
end;

procedure TTestD3ProgramsScenario.Stat(const AName: string);
var
  LData: TBytes;
  LIndex: Integer;
  LLines: Integer;
  LInstructions: Integer;
begin
  if not Assigned(FSource) then
    raise Exception.Create(SNoFolder);
  if not FSource.ReadFile(AnsiString('glprogs/' + AName), LData) then
  begin
    FRecorder.Lines.Add(Format('STAT %s missing', [AName]));
    Exit;
  end;
  LLines := 0;
  LInstructions := 0;
  for LIndex := 0 to High(LData) do
  begin
    if LData[LIndex] = 10 then
      Inc(LLines);
    if LData[LIndex] = Ord(';') then
      Inc(LInstructions);
  end;
  if (Length(LData) > 0) and (LData[High(LData)] <> 10) then
    Inc(LLines);
  FRecorder.Lines.Add(Format('STAT %s bytes=%d lines=%d instructions=%d', [AName, Length(LData), LLines,
    LInstructions]));
end;

procedure TTestD3ProgramsScenario.Run(const ACommand, AArguments: string);
begin
  if ACommand = 'folder' then
  begin
    if not FSourceGiven then
      FSource := TTestD3FolderProgramSource.Create(TPath.Combine(FScenarioFolder, AArguments));
  end
  else if ACommand = 'config' then
    Configure(AArguments)
  else if ACommand = 'answer' then
    Answer(AArguments)
  else if ACommand = 'init' then
    FRecorder.Lines.Add(Format('ALLOW %d', [Ord(GetPrograms.InitArb2Path)]))
  else if ACommand = 'reload' then
    GetPrograms.ReloadPrograms
  else if ACommand = 'find' then
    Find(AArguments)
  else if ACommand = 'load' then
    GetPrograms.LoadProgram(Number(AArguments))
  else if ACommand = 'dump' then
    Dump
  else if ACommand = 'stat' then
    Stat(AArguments)
  else
    raise Exception.CreateFmt(SUnknownCommand, [ACommand]);
end;

procedure TTestD3ProgramsScenario.Flush;
begin
  FOutput.AddStrings(FRecorder.Lines);
  FRecorder.Lines.Clear;
end;

procedure TTestD3ProgramsScenario.Execute(const AScenario: TStrings);
var
  LLine: string;
  LText: string;
  LSpace: Integer;
  LCommand: string;
  LArguments: string;
begin
  for LLine in AScenario do
  begin
    LText := Trim(LLine);
    if (LText = '') or LText.StartsWith('#') then
      Continue;
    FOutput.Add('> ' + LText);
    LSpace := LText.IndexOf(' ');
    if LSpace < 0 then
    begin
      LCommand := LText;
      LArguments := '';
    end
    else
    begin
      LCommand := LText.Substring(0, LSpace);
      LArguments := Trim(LText.Substring(LSpace + 1));
    end;
    try
      Run(LCommand, LArguments);
      Flush;
    except
      on LError: ED3BackendException do
      begin
        // common->Error of the driver: the calls made before the error, then its text
        Flush;
        FOutput.Add('ERROR ' + LError.Message);
      end;
    end;
  end;
  if Assigned(FPrograms) then
    FPrograms.FlushConsole;
  Flush;
end;

end.
