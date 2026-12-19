{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battle states library - the comforts of the battlescape    }
{  that OpenXcom does not have: the next unit not moved yet and the undo of    }
{  the last move (issue 210)                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.Comforts;

{$I DelphiDoom.XcomBattleStates.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.BattlescapeGame, DelphiDoom.XcomBattle.StepUndo,
  DelphiDoom.XcomBattleStates.Session.Intf;

type
  /// <summary>
  ///   What the battlescape asks for the two comforts: the keys, which unit has not moved, and the memory of the last
  ///   move (the order is given between BeforeOrder and AfterOrder; Settle is called at every think). The undo is off
  ///   until the options say otherwise. The options, the session and the game are not owned
  /// </summary>
  TXcomBattleComforts = class
  strict private
    FOptions: TXcomOptions;
    FSession: IXcomBattleSession;
    FGame: TXcomBattlescapeGame;
    FUndo: TXcomStepUndo;
    FCandidate: TXcomBattleUnit;
    FMoved: TXcomBattleUnit;
  public
    /// <summary>The options, the session and the game of the battlescape that asks</summary>
    constructor Create(AOptions: TXcomOptions; const ASession: IXcomBattleSession; AGame: TXcomBattlescapeGame);
    destructor Destroy; override;
    /// <summary>The key that goes to the next unit not moved</summary>
    function IsNextUnmovedKey(AKey: Integer): Boolean;
    /// <summary>The key of the undo, when the undo is on</summary>
    function IsUndoKey(AKey: Integer): Boolean;
    /// <summary>The next unit after the selected one that has not acted in this turn; nil when there is none</summary>
    function NextUnmovedUnit: TXcomBattleUnit;
    /// <summary>Before an order that may move the selected unit</summary>
    procedure BeforeOrder;
    /// <summary>After the same order: when the unit is walking the move is kept</summary>
    procedure AfterOrder;
    /// <summary>At every think: notes where a finished walk has left the unit</summary>
    procedure Settle;
    /// <summary>Takes the last move back and gives the unit; nil when it cannot be taken back</summary>
    function Undo: TXcomBattleUnit;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ComfortOptions, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.UnmovedUnits,
  DelphiDoom.XcomBattle.StepSubject, DelphiDoom.XcomBattle.StepSubject.Intf;

const
  SNoOptions = 'AOptions';
  SNoSession = 'ASession';
  SNoGame = 'AGame';
  SWalkState = 'UnitWalkBState';

constructor TXcomBattleComforts.Create(AOptions: TXcomOptions; const ASession: IXcomBattleSession;
  AGame: TXcomBattlescapeGame);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  if not Assigned(ASession) then
    raise EArgumentNilException.Create(SNoSession);
  if not Assigned(AGame) then
    raise EArgumentNilException.Create(SNoGame);
  FOptions := AOptions;
  FSession := ASession;
  FGame := AGame;
  FUndo := TXcomStepUndo.Create;
end;

destructor TXcomBattleComforts.Destroy;
begin
  FUndo.Free;
  inherited Destroy;
end;

function TXcomBattleComforts.IsNextUnmovedKey(AKey: Integer): Boolean;
begin
  Result := AKey = TXcomComfortOptions.NextUnmovedKey(FOptions);
end;

function TXcomBattleComforts.IsUndoKey(AKey: Integer): Boolean;
begin
  Result := TXcomComfortOptions.UndoMove(FOptions) and (AKey = TXcomComfortOptions.UndoMoveKey(FOptions));
end;

function TXcomBattleComforts.NextUnmovedUnit: TXcomBattleUnit;
var
  LIndex: Integer;
begin
  Result := nil;
  LIndex := TXcomUnmovedUnits.NextIndex(FSession.Battle.Units.Count,
    FSession.Battle.Units.IndexOf(FSession.Battle.SelectedUnit),
    function(AIndex: Integer): Boolean
    begin
      Result := TXcomUnmovedUnits.IsUnmoved(FSession.Battle.Units[AIndex], FSession.Battle.Side);
    end);
  if LIndex >= 0 then
    Result := FSession.Battle.Units[LIndex];
end;

procedure TXcomBattleComforts.BeforeOrder;
var
  LUnit: TXcomBattleUnit;
  LSubject: IXcomStepSubject;
begin
  FCandidate := nil;
  if not TXcomComfortOptions.UndoMove(FOptions) then
  begin
    FUndo.Clear;
    Exit;
  end;
  LUnit := FSession.Battle.SelectedUnit;
  if not Assigned(LUnit) or (LUnit.Faction <> FACTION_PLAYER) or FGame.IsBusy then
    Exit;
  LSubject := TXcomBattleStepSubject.Create(FSession.Battle, FSession.TileEngine, LUnit);
  FUndo.Prepare(LSubject);
  FCandidate := LUnit;
end;

procedure TXcomBattleComforts.AfterOrder;
var
  LWalking: Boolean;
begin
  if not Assigned(FCandidate) then
    Exit;
  LWalking := FGame.IsBusy and (FGame.FrontStateName = SWalkState);
  FUndo.Started(LWalking);
  if LWalking then
    FMoved := FCandidate;
  FCandidate := nil;
end;

procedure TXcomBattleComforts.Settle;
begin
  if not FGame.IsBusy then
    FUndo.Settle;
end;

function TXcomBattleComforts.Undo: TXcomBattleUnit;
begin
  Result := nil;
  if TXcomComfortOptions.UndoMove(FOptions) and not FGame.IsBusy and FUndo.Undo then
    Result := FMoved;
end;

end.
