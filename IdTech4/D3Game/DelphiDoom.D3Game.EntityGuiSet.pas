{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - renderEntity.gui of an entity             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (UpdateGuiParms,              }
{  AddRenderGui, the gui loop of idGameEdit::ParseSpawnArgsToRenderEntity and  }
{  of idEntity::Spawn, Event_SetGuiParm, Event_SetGuiFloat, TriggerGuis, the   }
{  gui loop of UpdateChangeableSpawnArgs) and the guis of                      }
{  idSaveGame::WriteRenderEntity.                                              }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EntityGuiSet;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.HudGuis.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

const
  /// <summary>MAX_RENDERENTITY_GUI: gui, gui2 and gui3</summary>
  D3_ENTITY_GUI_SLOTS = 3;

type
  /// <summary>
  ///   renderEntity.gui[] of an entity: the guis of the keys <c>gui</c>, <c>gui2</c>, <c>gui3</c> (unique when the
  ///   entity has a <c>gui_parm</c> key) with the <c>gui_parm</c> keys in their state, and the states the scripts
  ///   wrote since the spawn (<c>setGuiParm</c>, <c>setGuiFloat</c>). The save holds every gui whole, as
  ///   WriteUserInterface (state, time, cursor, windows), and the states written by the scripts (for the digest).
  /// </summary>
  TD3EntityGuiSet = class
  strict private
    FGuis: array[0..D3_ENTITY_GUI_SLOTS - 1] of ID3HudGui;
    FNames: array[0..D3_ENTITY_GUI_SLOTS - 1] of AnsiString;
    FUnique: array[0..D3_ENTITY_GUI_SLOTS - 1] of Boolean;
    FWritten: TIdDict;
    class procedure UpdateGuiParms(const AGui: ID3HudGui; const AArgs: TIdDict; const ATime: Integer); static;
    function GetGui(const AIndex: Integer): ID3HudGui;
  public
    /// <summary>An empty set: no gui and no state written</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   The guis of the spawn arguments (AddRenderGui with UpdateGuiParms, then UpdateGuiParms again as
    ///   idEntity::Spawn does); nil if the entity has no gui key. A gui that cannot be read leaves its slot empty.
    ///   EArgumentNilException when the manager or the arguments are nil.
    /// </summary>
    class function CreateFromSpawnArgs(const AGuis: ID3HudGuis; const ASpawnArgs: TIdDict;
      const ATime: Integer): TD3EntityGuiSet; static;
    /// <summary>
    ///   idEntity::Event_SetGuiParm: every gui gets the state (a key <c>gui_*</c> goes to the spawn arguments too) and
    ///   StateChanged; nothing without a gui
    /// </summary>
    procedure SetGuiParm(const AKey, AValue: AnsiString; const ASpawnArgs: TIdDict; const ATime: Integer);
    /// <summary>idEntity::Event_SetGuiFloat: the value as <c>%f</c> (six decimals); nothing without a gui</summary>
    procedure SetGuiFloat(const AKey: AnsiString; const AValue: Single; const ATime: Integer);
    /// <summary>The key of the spawn arguments of a slot: <c>gui</c>, <c>gui2</c>, <c>gui3</c></summary>
    class function GuiKey(const AIndex: Integer): AnsiString; static;
    /// <summary>idEntity::TriggerGuis: idUserInterface::Trigger of every gui at the time given</summary>
    procedure Trigger(const ATime: Integer);
    /// <summary>
    ///   The gui loop of idEntity::UpdateChangeableSpawnArgs: UpdateGuiParms of every gui from the arguments given
    ///   (the <c>gui_parm</c> keys, <c>noninteractive</c>, StateChanged). The states are not kept as written by the
    ///   scripts. EArgumentNilException when the arguments are nil
    /// </summary>
    procedure UpdateFromArgs(const AArgs: TIdDict; const ATime: Integer);
    /// <summary>
    ///   SetStateString and StateChanged of every gui (idMover::SetGuiState and SetGuiStates on renderEntity.gui[]).
    ///   The state is not kept as written by the scripts: the save does not hold it
    /// </summary>
    procedure SetState(const AKey, AValue: AnsiString; const ATime: Integer);
    /// <summary>At least one slot has a gui</summary>
    function HasGui: Boolean;
    /// <summary>The states the scripts wrote since the spawn (in the order of their first write)</summary>
    property Written: TIdDict read FWritten;
    /// <summary>renderEntity.gui[ index ] (0 .. 2); nil where there is none</summary>
    property Guis[const AIndex: Integer]: ID3HudGui read GetGui;
    /// <summary>
    ///   The part of WriteRenderEntity of the guis: the states written by the scripts, then WriteUserInterface of
    ///   every slot (name, unique, the whole gui)
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The restore of <c>SaveTo</c>: every gui of the map populated again (made by the spawn) reads its block and
    ///   gets <c>StateChanged</c> at the time given. <c>ASet</c> nil (an entity with no gui here) reads the save and
    ///   drops it; a slot whose gui has another name than the save is an error of the restore.
    /// </summary>
    class procedure RestoreFrom(const ASet: TD3EntityGuiSet; const ARestore: ID3RestoreGame;
      const ATime: Integer); static;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.D3Game.GuiSave;

const
  SSaveGuiName = 'idRestoreGame::ReadUserInterface: the save has the gui ''%s'' where the entity has ''%s''';
  SGuiParm = 'gui_parm';
  SGuiPrefix = 'gui_';
  SNonInteractive = 'noninteractive';
  SGuiNonInteractive = 'gui_noninteractive';
  SFloatFormat = '0.000000';

constructor TD3EntityGuiSet.Create;
begin
  inherited Create;
  FWritten := TIdDict.Create;
end;

destructor TD3EntityGuiSet.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := Low(FGuis) to High(FGuis) do
    FGuis[LIndex] := nil;
  FWritten.Free;
  inherited Destroy;
end;

class function TD3EntityGuiSet.GuiKey(const AIndex: Integer): AnsiString;
begin
  if AIndex = 0 then
    Result := 'gui'
  else
    Result := AnsiString(Format('gui%d', [AIndex + 1]));
end;

class procedure TD3EntityGuiSet.UpdateGuiParms(const AGui: ID3HudGui; const AArgs: TIdDict; const ATime: Integer);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
begin
  if not Assigned(AGui) then
    Exit;
  LIndex := AArgs.MatchPrefix(SGuiParm);
  while LIndex >= 0 do
  begin
    if AArgs.TryGetKeyVal(LIndex, LKeyValue) then
      AGui.SetStateString(LKeyValue.Key, LKeyValue.Value);
    LIndex := AArgs.MatchPrefix(SGuiParm, LIndex);
  end;
  AGui.SetStateBool(SNonInteractive, AArgs.GetBool(SGuiNonInteractive));
  AGui.StateChanged(ATime);
end;

class function TD3EntityGuiSet.CreateFromSpawnArgs(const AGuis: ID3HudGuis; const ASpawnArgs: TIdDict;
  const ATime: Integer): TD3EntityGuiSet;
var
  LIndex: Integer;
  LName: AnsiString;
  LUnique: Boolean;
begin
  if not Assigned(AGuis) then
    raise EArgumentNilException.Create('AGuis');
  if not Assigned(ASpawnArgs) then
    raise EArgumentNilException.Create('ASpawnArgs');
  Result := nil;
  try
    // idGameEdit::ParseSpawnArgsToRenderEntity: init any guis, including entity-specific states
    for LIndex := 0 to D3_ENTITY_GUI_SLOTS - 1 do
    begin
      LName := ASpawnArgs.GetString(GuiKey(LIndex));
      if LName = '' then
        Continue;
      if not Assigned(Result) then
        Result := TD3EntityGuiSet.Create;
      // AddRenderGui: a gui with parameters of its own is unique
      LUnique := ASpawnArgs.MatchPrefix(SGuiParm) >= 0;
      Result.FGuis[LIndex] := AGuis.FindGui(LName, LUnique, False);
      Result.FNames[LIndex] := LName;
      Result.FUnique[LIndex] := LUnique;
      UpdateGuiParms(Result.FGuis[LIndex], ASpawnArgs, ATime);
    end;
    if not Assigned(Result) then
      Exit;
    // idEntity::Spawn updates the guis once more
    for LIndex := 0 to D3_ENTITY_GUI_SLOTS - 1 do
      UpdateGuiParms(Result.FGuis[LIndex], ASpawnArgs, ATime);
  except
    Result.Free;
    raise;
  end;
end;

function TD3EntityGuiSet.GetGui(const AIndex: Integer): ID3HudGui;
begin
  Result := nil;
  if (AIndex >= Low(FGuis)) and (AIndex <= High(FGuis)) then
    Result := FGuis[AIndex];
end;

function TD3EntityGuiSet.HasGui: Boolean;
var
  LIndex: Integer;
begin
  for LIndex := Low(FGuis) to High(FGuis) do
    if Assigned(FGuis[LIndex]) then
      Exit(True);
  Result := False;
end;

procedure TD3EntityGuiSet.Trigger(const ATime: Integer);
var
  LIndex: Integer;
begin
  for LIndex := Low(FGuis) to High(FGuis) do
    if Assigned(FGuis[LIndex]) then
      FGuis[LIndex].Trigger(ATime);
end;

procedure TD3EntityGuiSet.UpdateFromArgs(const AArgs: TIdDict; const ATime: Integer);
var
  LIndex: Integer;
begin
  if not Assigned(AArgs) then
    raise EArgumentNilException.Create('AArgs');
  for LIndex := Low(FGuis) to High(FGuis) do
    UpdateGuiParms(FGuis[LIndex], AArgs, ATime);
end;

procedure TD3EntityGuiSet.SetState(const AKey, AValue: AnsiString; const ATime: Integer);
var
  LIndex: Integer;
begin
  for LIndex := Low(FGuis) to High(FGuis) do
    if Assigned(FGuis[LIndex]) then
    begin
      FGuis[LIndex].SetStateString(AKey, AValue);
      FGuis[LIndex].StateChanged(ATime);
    end;
end;

procedure TD3EntityGuiSet.SetGuiParm(const AKey, AValue: AnsiString; const ASpawnArgs: TIdDict;
  const ATime: Integer);
begin
  if not HasGui then
    Exit;
  if System.AnsiStrings.AnsiStrLIComp(PAnsiChar(AKey), PAnsiChar(SGuiPrefix), Length(SGuiPrefix)) = 0 then
    ASpawnArgs.SetValue(AKey, AValue);
  FWritten.SetValue(AKey, AValue);
  SetState(AKey, AValue, ATime);
end;

procedure TD3EntityGuiSet.SetGuiFloat(const AKey: AnsiString; const AValue: Single; const ATime: Integer);
var
  LText: AnsiString;
begin
  if not HasGui then
    Exit;
  LText := AnsiString(FormatFloat(SFloatFormat, AValue, TFormatSettings.Invariant));
  FWritten.SetValue(AKey, LText);
  SetState(AKey, LText, ATime);
end;

procedure TD3EntityGuiSet.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteDict(FWritten);
  // WriteRenderEntity: WriteUserInterface( gui[ i ], gui[ i ]->IsUniqued() ) of every slot
  for LIndex := Low(FGuis) to High(FGuis) do
    TD3GuiSave.WriteUserInterface(ASave, FGuis[LIndex], FNames[LIndex], FUnique[LIndex]);
end;

class procedure TD3EntityGuiSet.RestoreFrom(const ASet: TD3EntityGuiSet; const ARestore: ID3RestoreGame;
  const ATime: Integer);
var
  LIndex: Integer;
  LGui: ID3HudGui;
  LName: AnsiString;
  LDropped: TIdDict;
begin
  if Assigned(ASet) then
    ARestore.ReadDict(ASet.FWritten)
  else
  begin
    LDropped := TIdDict.Create;
    try
      ARestore.ReadDict(LDropped);
    finally
      LDropped.Free;
    end;
  end;
  // ReadUserInterface of every slot: the whole gui (the states the scripts wrote are in it)
  for LIndex := 0 to D3_ENTITY_GUI_SLOTS - 1 do
  begin
    LGui := nil;
    if Assigned(ASet) then
      LGui := ASet.FGuis[LIndex];
    LName := TD3GuiSave.ReadUserInterface(ARestore, LGui, ATime);
    if Assigned(LGui) and (LName <> ASet.FNames[LIndex]) then
      ARestore.Error(AnsiString(Format(SSaveGuiName, [string(LName), string(ASet.FNames[LIndex])])));
  end;
end;

end.
