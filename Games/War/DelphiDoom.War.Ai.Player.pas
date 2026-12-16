{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - one computer player                                }
{                                                                              }
{  Port of war1 (acoto87/war1), war_ai.c (WarAI, wai_createAI, wai_initAI,      }
{  wai_getNextAICommand, wai_updateAICurrentCommands, wai_updateAINextCommands, }
{  wai_removeCompletedAICommands, wai_updateAIPlayer), (c) 2019 Alejandro Coto   }
{  Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an altered }
{  version, not the original.                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ai.Player;

{$I DelphiDoom.War.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.War.Ai.Command, DelphiDoom.War.Ai.Environment,
  DelphiDoom.War.Ai.Registry;

type
  /// <summary>
  ///   The state of one computer player (WarAI and its customData): the script of its race as commands, how far it has got,
  ///   the commands that are running and the queue of the next. Two players share nothing; the registry of the kinds of
  ///   command is the one of the system. Update is wai_updateAIPlayer and is run once per tic
  /// </summary>
  TWarComputerPlayer = class
  strict private
    FEnvironment: TWarAiEnvironment;
    FRegistry: TWarAiCommandRegistry;
    FStaticCommandId: Cardinal;
    FScript: TObjectList<TWarAiCommand>;
    FScriptIndex: Integer;
    FCurrent: TList<TWarAiCommand>;
    FNext: TList<TWarAiCommand>;
    function CreateCommand(ACommandType: Integer): TWarAiCommand;
    function GetNextCommand: TWarAiCommand;
    function UpdateCurrentCommands: Boolean;
    procedure UpdateNextCommands;
    procedure RemoveCompletedCommands;
    function GetCurrentCount: Integer;
    function GetCurrent(AIndex: Integer): TWarAiCommand;
    function GetNextCount: Integer;
    procedure SaveCommandFields(const AStream: TStream; const ACommand: TWarAiCommand);
    procedure LoadCommandFields(const AStream: TStream; const ACommand: TWarAiCommand);
    procedure SaveList(const AStream: TStream; const AList: TList<TWarAiCommand>);
    function LoadList(const AStream: TStream): TArray<TWarAiCommand>;
    procedure FreeOwnCommands(const ACommands: array of TWarAiCommand);
  public
    /// <summary>
    ///   wai_initAIPlayer: the environment is owned by the player; the registry is not. The script is made from the race of the
    ///   player at this moment (wai_initAI)
    /// </summary>
    constructor Create(const AEnvironment: TWarAiEnvironment; const ARegistry: TWarAiCommandRegistry);
    destructor Destroy; override;
    /// <summary>wai_updateAIPlayer</summary>
    procedure Update;
    /// <summary>wai_applyUnitRequestProgress for the command with that id (a training that was ordered by it has been paid)</summary>
    procedure UnitRequestProgress(ACommandId: Cardinal);
    /// <summary>The running or scripted command with that id, nil if there is none</summary>
    function FindCommand(ACommandId: Cardinal): TWarAiCommand;
    /// <summary>wai_createWaitForUnit, wai_createUnitRequest and wai_createSleepForTime are made by the script; this adds a command by hand to the queue (a handler of another kind may)</summary>
    procedure Enqueue(const ACommand: TWarAiCommand);
    /// <summary>A new command of a kind with the next id (ids count from 1; wai_createAICommand). The player owns it once it is enqueued</summary>
    function NewCommand(ACommandType: Integer): TWarAiCommand;
    /// <summary>
    ///   The last id, the index of the script, what the commands of the script hold and the commands that run and wait
    ///   (a command of the script by its index, a sleep with its fields), one field at a time (issue #253)
    /// </summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>
    ///   Takes back what SaveTo wrote, on a player of the same race. EWarException for data of another script or
    ///   damaged; the player is then to be thrown away
    /// </summary>
    procedure LoadFrom(const AStream: TStream);
    /// <summary>Environment used by the player to act on the world.</summary>
    property Environment: TWarAiEnvironment read FEnvironment;
    /// <summary>staticCommandId: the id of the last command made</summary>
    property StaticCommandId: Cardinal read FStaticCommandId;
    /// <summary>The index of the next command of the script (customData->index)</summary>
    property ScriptIndex: Integer read FScriptIndex;
    /// <summary>Number of commands currently running.</summary>
    property CurrentCount: Integer read GetCurrentCount;
    /// <summary>Command currently running at the given index.</summary>
    property Current[AIndex: Integer]: TWarAiCommand read GetCurrent;
    /// <summary>Number of commands queued for the next update.</summary>
    property NextCount: Integer read GetNextCount;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Types, DelphiDoom.War.Ai.Types, DelphiDoom.War.Ai.Tables.Data,
  DelphiDoom.War.Model.Context, DelphiDoom.War.StreamFields;

const
  SComputerPlayerNeedsEnvironment = 'A computer player needs its environment and its registry';
  SAiCommandNotRunning = 'AI command %d is not running';
  SAiOtherScript = 'The saved state of the computer player is not of this script';
  // a list holds the commands of the script and the sleeps that wait: far fewer than this
  MAX_SAVED_COMMANDS = 4096;
  // the command of a list that is not in the script (a sleep)
  OWN_COMMAND = -1;

{ TWarComputerPlayer }

constructor TWarComputerPlayer.Create(const AEnvironment: TWarAiEnvironment; const ARegistry: TWarAiCommandRegistry);
var
  LIndex: Integer;
  LEntry: TWarAiScriptEntry;
  LCommand: TWarAiCommand;
  LRace: Integer;
begin
  inherited Create;
  if not Assigned(AEnvironment) or not Assigned(ARegistry) then
    raise EWarException.Create(SComputerPlayerNeedsEnvironment);
  FEnvironment := AEnvironment;
  FRegistry := ARegistry;
  FScript := TObjectList<TWarAiCommand>.Create(True);
  FCurrent := TList<TWarAiCommand>.Create;
  FNext := TList<TWarAiCommand>.Create;
  LRace := Ord(FEnvironment.Player^.Race);
  for LIndex := 0 to WAR_AI_SCRIPT_LENGTH - 1 do
  begin
    LEntry := WAR_AI_SCRIPT[LRace, LIndex];
    LCommand := CreateCommand(LEntry.Kind);
    LCommand.UnitType := LEntry.UnitType;
    LCommand.Count := LEntry.Count;
    FScript.Add(LCommand);
  end;
end;

destructor TWarComputerPlayer.Destroy;
var
  LIndex: Integer;
begin
  // the commands of the script belong to FScript; the others (the sleeps) to whoever holds them (the lists do not exist if
  // the constructor refused its arguments)
  if Assigned(FCurrent) and Assigned(FScript) then
    for LIndex := 0 to FCurrent.Count - 1 do
      if FScript.IndexOf(FCurrent[LIndex]) < 0 then
        FCurrent[LIndex].Free;
  if Assigned(FNext) and Assigned(FScript) then
    for LIndex := 0 to FNext.Count - 1 do
      if FScript.IndexOf(FNext[LIndex]) < 0 then
        FNext[LIndex].Free;
  FNext.Free;
  FCurrent.Free;
  FScript.Free;
  FEnvironment.Free;
  inherited;
end;

function TWarComputerPlayer.CreateCommand(ACommandType: Integer): TWarAiCommand;
begin
  Inc(FStaticCommandId);
  Result := TWarAiCommand.Create(FStaticCommandId, ACommandType);
end;

function TWarComputerPlayer.NewCommand(ACommandType: Integer): TWarAiCommand;
begin
  Result := CreateCommand(ACommandType);
end;

procedure TWarComputerPlayer.Enqueue(const ACommand: TWarAiCommand);
begin
  FNext.Add(ACommand);
end;

function TWarComputerPlayer.GetNextCommand: TWarAiCommand;
begin
  if FScriptIndex < FScript.Count then
  begin
    Result := FScript[FScriptIndex];
    Inc(FScriptIndex);
    Exit;
  end;
  // wai_createSleepForTime(10): the script is over, the player sleeps and then asks again
  Result := CreateCommand(WAR_AI_COMMAND_SLEEP);
  Result.EndRealTime := FEnvironment.World.Context.RealTime + WAR_AI_IDLE_SLEEP_SECONDS;
end;

function TWarComputerPlayer.UpdateCurrentCommands: Boolean;
var
  LIndex: Integer;
begin
  Result := True;
  for LIndex := 0 to FCurrent.Count - 1 do
    if not FRegistry.Execute(FEnvironment, FCurrent[LIndex]) then
      Result := False;
end;

procedure TWarComputerPlayer.UpdateNextCommands;
var
  LCommand: TWarAiCommand;
begin
  if FNext.Count = 0 then
    Exit;
  repeat
    LCommand := FNext[0];
    FNext.Delete(0);
    FCurrent.Add(LCommand);
    // a wait or a sleep ends the burst: what follows waits for it
  until (FNext.Count = 0) or (LCommand.CommandType = WAR_AI_COMMAND_WAIT) or
    (LCommand.CommandType = WAR_AI_COMMAND_SLEEP);
end;

procedure TWarComputerPlayer.RemoveCompletedCommands;
var
  LIndex: Integer;
  LCommand: TWarAiCommand;
begin
  for LIndex := FCurrent.Count - 1 downto 0 do
  begin
    LCommand := FCurrent[LIndex];
    if LCommand.Status = WAR_AI_STATUS_COMPLETED then
    begin
      FCurrent.Delete(LIndex);
      // the original never frees them: the sleeps would pile up for the whole game
      if FScript.IndexOf(LCommand) < 0 then
        LCommand.Free;
    end;
  end;
end;

procedure TWarComputerPlayer.Update;
begin
  if UpdateCurrentCommands then
  begin
    Enqueue(GetNextCommand);
    UpdateNextCommands;
  end;
  RemoveCompletedCommands;
end;

function TWarComputerPlayer.FindCommand(ACommandId: Cardinal): TWarAiCommand;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FScript.Count - 1 do
    if FScript[LIndex].Id = ACommandId then
      Exit(FScript[LIndex]);
  for LIndex := 0 to FCurrent.Count - 1 do
    if FCurrent[LIndex].Id = ACommandId then
      Exit(FCurrent[LIndex]);
  Result := nil;
end;

procedure TWarComputerPlayer.UnitRequestProgress(ACommandId: Cardinal);
var
  LCommand: TWarAiCommand;
begin
  LCommand := FindCommand(ACommandId);
  if Assigned(LCommand) then
    LCommand.ApplyUnitRequestProgress;
end;

function TWarComputerPlayer.GetCurrentCount: Integer;
begin
  Result := FCurrent.Count;
end;

function TWarComputerPlayer.GetCurrent(AIndex: Integer): TWarAiCommand;
begin
  if (AIndex < 0) or (AIndex >= FCurrent.Count) then
    raise EWarException.CreateFmt(SAiCommandNotRunning, [AIndex]);
  Result := FCurrent[AIndex];
end;

function TWarComputerPlayer.GetNextCount: Integer;
begin
  Result := FNext.Count;
end;

procedure TWarComputerPlayer.SaveCommandFields(const AStream: TStream; const ACommand: TWarAiCommand);
begin
  TWarStreamFields.WriteInteger(AStream, ACommand.Status);
  TWarStreamFields.WriteInteger(AStream, ACommand.UnitType);
  TWarStreamFields.WriteInteger(AStream, ACommand.Count);
  TWarStreamFields.WriteDouble(AStream, ACommand.EndRealTime);
end;

procedure TWarComputerPlayer.LoadCommandFields(const AStream: TStream; const ACommand: TWarAiCommand);
begin
  ACommand.Status := TWarStreamFields.ReadInteger(AStream);
  ACommand.UnitType := TWarStreamFields.ReadInteger(AStream);
  ACommand.Count := TWarStreamFields.ReadInteger(AStream);
  ACommand.EndRealTime := TWarStreamFields.ReadDouble(AStream);
end;

procedure TWarComputerPlayer.SaveList(const AStream: TStream; const AList: TList<TWarAiCommand>);
var
  LCommand: TWarAiCommand;
  LIndex: Integer;
begin
  TWarStreamFields.WriteInteger(AStream, AList.Count);
  for LCommand in AList do
  begin
    LIndex := FScript.IndexOf(LCommand);
    TWarStreamFields.WriteInteger(AStream, LIndex);
    if LIndex = OWN_COMMAND then
    begin
      TWarStreamFields.WriteCardinal(AStream, LCommand.Id);
      TWarStreamFields.WriteInteger(AStream, LCommand.CommandType);
      SaveCommandFields(AStream, LCommand);
    end;
  end;
end;

function TWarComputerPlayer.LoadList(const AStream: TStream): TArray<TWarAiCommand>;
var
  LCount: Integer;
  LIndex: Integer;
  LScriptIndex: Integer;
  LId: Cardinal;
  LType: Integer;
begin
  LCount := TWarStreamFields.ReadIntegerIn(AStream, 0, MAX_SAVED_COMMANDS);
  SetLength(Result, LCount);
  try
    for LIndex := 0 to LCount - 1 do
    begin
      LScriptIndex := TWarStreamFields.ReadIntegerIn(AStream, OWN_COMMAND, FScript.Count - 1);
      if LScriptIndex <> OWN_COMMAND then
        Result[LIndex] := FScript[LScriptIndex]
      else
      begin
        LId := TWarStreamFields.ReadCardinal(AStream);
        LType := TWarStreamFields.ReadInteger(AStream);
        Result[LIndex] := TWarAiCommand.Create(LId, LType);
        LoadCommandFields(AStream, Result[LIndex]);
      end;
    end;
  except
    FreeOwnCommands(Result);
    raise;
  end;
end;

procedure TWarComputerPlayer.FreeOwnCommands(const ACommands: array of TWarAiCommand);
var
  LCommand: TWarAiCommand;
begin
  for LCommand in ACommands do
    if Assigned(LCommand) and (FScript.IndexOf(LCommand) < 0) then
      LCommand.Free;
end;

procedure TWarComputerPlayer.SaveTo(const AStream: TStream);
var
  LCommand: TWarAiCommand;
begin
  TWarStreamFields.WriteCardinal(AStream, FStaticCommandId);
  TWarStreamFields.WriteInteger(AStream, FScriptIndex);
  TWarStreamFields.WriteInteger(AStream, FScript.Count);
  for LCommand in FScript do
  begin
    TWarStreamFields.WriteCardinal(AStream, LCommand.Id);
    TWarStreamFields.WriteInteger(AStream, LCommand.CommandType);
    SaveCommandFields(AStream, LCommand);
  end;
  SaveList(AStream, FCurrent);
  SaveList(AStream, FNext);
end;

procedure TWarComputerPlayer.LoadFrom(const AStream: TStream);
var
  LStaticId: Cardinal;
  LScriptIndex: Integer;
  LCommand: TWarAiCommand;
  LCurrent: TArray<TWarAiCommand>;
  LNext: TArray<TWarAiCommand>;
begin
  LStaticId := TWarStreamFields.ReadCardinal(AStream);
  LScriptIndex := TWarStreamFields.ReadIntegerIn(AStream, 0, FScript.Count);
  if TWarStreamFields.ReadInteger(AStream) <> FScript.Count then
    raise EWarException.Create(SAiOtherScript);
  for LCommand in FScript do
  begin
    if (TWarStreamFields.ReadCardinal(AStream) <> LCommand.Id) or
      (TWarStreamFields.ReadInteger(AStream) <> LCommand.CommandType) then
      raise EWarException.Create(SAiOtherScript);
    LoadCommandFields(AStream, LCommand);
  end;
  LCurrent := LoadList(AStream);
  try
    LNext := LoadList(AStream);
  except
    FreeOwnCommands(LCurrent);
    raise;
  end;
  // the sleeps that ran or waited before belong to this player: they go, the saved ones take their place
  FreeOwnCommands(FCurrent.ToArray);
  FreeOwnCommands(FNext.ToArray);
  FCurrent.Clear;
  FCurrent.AddRange(LCurrent);
  FNext.Clear;
  FNext.AddRange(LNext);
  FStaticCommandId := LStaticId;
  FScriptIndex := LScriptIndex;
end;

end.
