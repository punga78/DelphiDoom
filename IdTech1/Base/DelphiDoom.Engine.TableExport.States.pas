{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the states for the table exports                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.States;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Types,
  DelphiDoom.TableExport.Intf;

type
  /// <summary>The table of the states, the names of the engine for them and the sprites</summary>
  TEngineExportStates = class(TInterfacedObject, IExportStateSource)
  strict private
    FTable: Pointer;
    FTableCount: Integer;
    FTableSprites: TArray<string>;
    FTableActions: TArray<string>;
    FHasTableActions: Boolean;
    function StateAt(AIndex: Integer): Pointer;
  public
    /// <summary>The current table of the states of the engine</summary>
    constructor Create; overload;
    /// <summary>
    ///   A table of the states that is not the one of the engine (the built in one, the generated one): ATable
    ///   points to ACount records of state_t, ASpriteNames are the sprites it uses (issue #272, slice 4)
    /// </summary>
    constructor Create(ATable: Pointer; ACount: Integer; const ASpriteNames: TArray<string>); overload;
    /// <summary>
    ///   A table of the states whose actions are names, not the handlers of its records (issue #272, slice 6):
    ///   AActionNames has one name for each state, empty for a state with no action
    /// </summary>
    /// <exception cref="EArgumentException">AActionNames has not ACount names</exception>
    constructor Create(ATable: Pointer; ACount: Integer; const ASpriteNames, AActionNames: TArray<string>); overload;
    /// <summary>How many states the table has</summary>
    function Count: Integer;
    /// <summary>The state AIndex of the table</summary>
    function Get(AIndex: Integer): TExportState;
    /// <summary>How many states have a name of the engine</summary>
    function NameCount: Integer;
    /// <summary>The name of the state AIndex</summary>
    function StateName(AIndex: Integer): string;
    /// <summary>The things that own the state; empty for a table of its own</summary>
    function Owners(AIndex: Integer): TArray<Integer>;
    /// <summary>How many sprites the table has</summary>
    function SpriteCount: Integer;
    /// <summary>The four characters of the sprite AIndex</summary>
    function SpriteName(AIndex: Integer): string;
  end;

implementation

uses
  SysUtils,
  deh_base,
  info_h,
  info,
  sc_states;

const
  SActionCount = 'There are %d names of actions for %d states';

{ TEngineExportStates }

constructor TEngineExportStates.Create;
begin
  inherited Create;
end;

constructor TEngineExportStates.Create(ATable: Pointer; ACount: Integer; const ASpriteNames: TArray<string>);
begin
  inherited Create;
  if not Assigned(ATable) then
    raise EArgumentNilException.Create('ATable');
  FTable := ATable;
  FTableCount := ACount;
  FTableSprites := ASpriteNames;
end;

constructor TEngineExportStates.Create(ATable: Pointer; ACount: Integer;
  const ASpriteNames, AActionNames: TArray<string>);
begin
  Create(ATable, ACount, ASpriteNames);
  if Length(AActionNames) <> ACount then
    raise EArgumentException.CreateFmt(SActionCount, [Length(AActionNames), ACount]);
  FTableActions := AActionNames;
  FHasTableActions := True;
end;

function TEngineExportStates.StateAt(AIndex: Integer): Pointer;
begin
  if Assigned(FTable) then
    Result := Pointer(NativeInt(FTable) + AIndex * SizeOf(state_t))
  else
    Result := @TInfoRoutines.states[AIndex];
end;

function TEngineExportStates.Count: Integer;
begin
  if Assigned(FTable) then
    Result := FTableCount
  else
    Result := TInfoRoutines.numstates;
end;

function TEngineExportStates.NameCount: Integer;
begin
  Result := TStateNamesRoutines.statenames.Count;
  // a table of its own has no names for the states it has not
  if Assigned(FTable) and (Result > FTableCount) then
    Result := FTableCount;
end;

function TEngineExportStates.StateName(AIndex: Integer): string;
begin
  Result := TStateNamesRoutines.statenames.Strings[AIndex];
end;

function TEngineExportStates.SpriteCount: Integer;
begin
  if Assigned(FTable) then
    Result := Length(FTableSprites)
  else
    Result := TInfoRoutines.numsprites;
end;

function TEngineExportStates.SpriteName(AIndex: Integer): string;
var
  LBytes: PByteArray;
begin
  if Assigned(FTable) then
    Exit(FTableSprites[AIndex]);
  LBytes := PByteArray(@TInfoRoutines.sprnames[AIndex]);
  Result := Char(LBytes[0]) + Char(LBytes[1]) + Char(LBytes[2]) + Char(LBytes[3]);
end;

function TEngineExportStates.Owners(AIndex: Integer): TArray<Integer>;
var
  LIndex: Integer;
begin
  if Assigned(FTable) then
    Exit(nil);
  if not Assigned(TInfoRoutines.states[AIndex].owners) then
    Exit(nil);
  SetLength(Result, TInfoRoutines.states[AIndex].owners.Count);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := TInfoRoutines.states[AIndex].owners.Numbers[LIndex];
end;

function TEngineExportStates.Get(AIndex: Integer): TExportState;
var
  LState: Pstate_t;
begin
  Result := Default(TExportState);
  LState := StateAt(AIndex);
  Result.Numbers[sfSprite] := LState.sprite;
  Result.Numbers[sfFrame] := LState.frame;
  Result.Numbers[sfTics] := LState.tics;
  Result.Numbers[sfTics2] := LState.tics2;
  Result.Numbers[sfNextState] := Ord(LState.nextstate);
  Result.Numbers[sfMisc1] := LState.misc1;
  Result.Numbers[sfMisc2] := LState.misc2;
  Result.Numbers[sfFlagsEx] := LState.flags_ex;
  Result.Numbers[sfMbf21Bits] := LState.mbf21bits;
  if FHasTableActions and (FTableActions[AIndex] <> '') then
  begin
    Result.HasAction := True;
    Result.ActionName := FTableActions[AIndex];
  end
  else
  begin
    Result.HasAction := Assigned(LState.action.acv);
    Result.ActionName := TDehBaseRoutines.DEH_ActionName(LState.action);
  end;
  Result.HasParams := Assigned(LState.params);
  if Result.HasParams then
    Result.Params := LState.params.Declaration;
  if (LState.sprite >= 0) and (LState.sprite < SpriteCount) then
    Result.SpriteName := SpriteName(LState.sprite);
end;

end.
