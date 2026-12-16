{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the computer players of a game                     }
{                                                                              }
{  Port of war1 (acoto87/war1), war_ai.c (wai_initAIPlayers,                    }
{  wai_updateAIPlayers), (c) 2019 Alejandro Coto Gutierrez, zlib License (see   }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ai.Players;

{$I DelphiDoom.War.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.War.Ai.Intf, DelphiDoom.War.Ai.Player,
  DelphiDoom.War.Ai.Registry, DelphiDoom.War.Model.World;

type
  /// <summary>
  ///   The players the computer plays (the original assumes the player 1 is the only one: TWarModelFactory.AttachComputerPlayers
  ///   gives it a list), the registry of the kinds of command they share, and what the world asks of them. It belongs to the
  ///   world that holds it (as an interface, so it lives as long as the world and the training states can still call it)
  /// </summary>
  TWarComputerPlayers = class(TInterfacedObject, IWarAiProgress, IWarComputerUpdate, IWarComputerState)
  strict private
    FWorld: TWarModelWorld;
    FRegistry: TWarAiCommandRegistry;
    FPlayers: TObjectList<TWarComputerPlayer>;
    function GetCount: Integer;
    function GetPlayer(AIndex: Integer): TWarComputerPlayer;
  public
    /// <summary>Creates the set of computer players for the world, using the registry to run commands.</summary>
    constructor Create(const AWorld: TWarModelWorld; const ARegistry: TWarAiCommandRegistry);
    destructor Destroy; override;
    /// <summary>wai_initAIPlayer: the player plays by the script of its race (EWarException if it is already a computer player)</summary>
    function AddPlayer(APlayerIndex: Integer): TWarComputerPlayer;
    /// <summary>The player of the AI for that player of the game, nil if a person plays it</summary>
    function FindPlayer(APlayerIndex: Integer): TWarComputerPlayer;
    /// <summary>wai_updateAIPlayers (IWarComputerUpdate)</summary>
    procedure UpdateComputerPlayers;
    /// <summary>IWarAiProgress: a training state paid; an unknown handle is ignored</summary>
    procedure UnitRequestProgress(AHandle: Cardinal);
    /// <summary>IWarComputerState: the players of the game and the state of each one</summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>IWarComputerState: EWarException if the saved players are not these ones</summary>
    procedure LoadFrom(const AStream: TStream);
    /// <summary>The kinds of command: register another handler to give the AI a new kind of command</summary>
    property Registry: TWarAiCommandRegistry read FRegistry;
    /// <summary>Number of computer players.</summary>
    property Count: Integer read GetCount;
    /// <summary>Computer player at the given index.</summary>
    property Players[AIndex: Integer]: TWarComputerPlayer read GetPlayer; default;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Ai.Command, DelphiDoom.War.Ai.Environment, DelphiDoom.War.StreamFields;

const
  SComputerPlayersOther = 'The saved computer players are not the ones of this game';
  SComputerPlayersNeedWorld = 'The computer players need a world and a registry of commands';
  SComputerPlayerNotFound = 'Computer player %d does not exist';
  SPlayerNotFound = 'Player %d does not exist';
  SAlreadyComputerPlayer = 'Player %d is a computer player already';

{ TWarComputerPlayers }

constructor TWarComputerPlayers.Create(const AWorld: TWarModelWorld; const ARegistry: TWarAiCommandRegistry);
begin
  inherited Create;
  if not Assigned(AWorld) or not Assigned(ARegistry) then
    raise EWarException.Create(SComputerPlayersNeedWorld);
  FWorld := AWorld;
  FRegistry := ARegistry;
  FPlayers := TObjectList<TWarComputerPlayer>.Create(True);
end;

destructor TWarComputerPlayers.Destroy;
begin
  FPlayers.Free;
  FRegistry.Free;
  inherited;
end;

function TWarComputerPlayers.GetCount: Integer;
begin
  Result := FPlayers.Count;
end;

function TWarComputerPlayers.GetPlayer(AIndex: Integer): TWarComputerPlayer;
begin
  if (AIndex < 0) or (AIndex >= FPlayers.Count) then
    raise EWarException.CreateFmt(SComputerPlayerNotFound, [AIndex]);
  Result := FPlayers[AIndex];
end;

function TWarComputerPlayers.FindPlayer(APlayerIndex: Integer): TWarComputerPlayer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FPlayers.Count - 1 do
    if FPlayers[LIndex].Environment.PlayerIndex = APlayerIndex then
      Exit(FPlayers[LIndex]);
  Result := nil;
end;

function TWarComputerPlayers.AddPlayer(APlayerIndex: Integer): TWarComputerPlayer;
var
  LEnvironment: TWarAiEnvironment;
begin
  if (APlayerIndex < 0) or (APlayerIndex >= FWorld.Context.PlayersCount) then
    raise EWarException.CreateFmt(SPlayerNotFound, [APlayerIndex]);
  if Assigned(FindPlayer(APlayerIndex)) then
    raise EWarException.CreateFmt(SAlreadyComputerPlayer, [APlayerIndex]);
  // the player owns the environment from here, also when its constructor fails
  LEnvironment := TWarAiEnvironment.Create(FWorld, APlayerIndex);
  Result := TWarComputerPlayer.Create(LEnvironment, FRegistry);
  FPlayers.Add(Result);
end;

procedure TWarComputerPlayers.UpdateComputerPlayers;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FPlayers.Count - 1 do
    FPlayers[LIndex].Update;
end;

procedure TWarComputerPlayers.UnitRequestProgress(AHandle: Cardinal);
var
  LPlayer: TWarComputerPlayer;
begin
  LPlayer := FindPlayer(TWarAiCommand.HandlePlayer(AHandle));
  if Assigned(LPlayer) then
    LPlayer.UnitRequestProgress(TWarAiCommand.HandleId(AHandle));
end;

procedure TWarComputerPlayers.SaveTo(const AStream: TStream);
var
  LPlayer: TWarComputerPlayer;
begin
  TWarStreamFields.WriteInteger(AStream, FPlayers.Count);
  for LPlayer in FPlayers do
  begin
    TWarStreamFields.WriteInteger(AStream, LPlayer.Environment.PlayerIndex);
    LPlayer.SaveTo(AStream);
  end;
end;

procedure TWarComputerPlayers.LoadFrom(const AStream: TStream);
var
  LPlayer: TWarComputerPlayer;
begin
  if TWarStreamFields.ReadInteger(AStream) <> FPlayers.Count then
    raise EWarException.Create(SComputerPlayersOther);
  for LPlayer in FPlayers do
  begin
    if TWarStreamFields.ReadInteger(AStream) <> LPlayer.Environment.PlayerIndex then
      raise EWarException.Create(SComputerPlayersOther);
    LPlayer.LoadFrom(AStream);
  end;
end;

end.
