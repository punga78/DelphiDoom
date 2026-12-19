{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the guis of the entities              }
{                                                                              }
{  Port of AddRenderGui, UpdateGuiParms (game\Entity.cpp) and of the gui loop  }
{  of idGameEdit::ParseSpawnArgsToRenderEntity and idEntity::Spawn of the Doom }
{  3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media }
{  company.                                                                    }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EntityGuis;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.Gui.UserInterface, DelphiDoom.Gui.Manager;

const
  /// <summary>MAX_RENDERENTITY_GUI: gui, gui2 and gui3 of an entity</summary>
  D3_ENTITY_GUIS = 3;

type
  /// <summary>The guis of an entity (renderEntity.gui[]): nil where it has none or it could not be read</summary>
  TD3EntityGuiSlots = array[0..D3_ENTITY_GUIS - 1] of TGuiUserInterface;

  /// <summary>
  ///   renderEntity.gui of the entities: for every key gui, gui2, gui3 of the spawn arguments AddRenderGui (FindGui
  ///   with autoload, unique when the entity has a gui_parm key) and UpdateGuiParms (the gui_parm keys into the state,
  ///   noninteractive, StateChanged), then UpdateGuiParms again for every gui (idEntity::Spawn). The guis belong to
  ///   the manager (not owned); the manager outlives this object
  /// </summary>
  TD3EntityGuis = class
  strict private
    FManager: TGuiUserInterfaceManager;
    FEntities: TDictionary<Integer, TD3EntityGuiSlots>;
    FKeys: Integer;
    FFailed: Integer;
    class procedure UpdateGuiParms(const AGui: TGuiUserInterface; const AArgs: TIdDict;
      const ATime: Integer); static;
    class function GuiKey(const AIndex: Integer): AnsiString; static;
  public
    /// <summary>EArgumentNilException when the manager is nil</summary>
    constructor Create(const AManager: TGuiUserInterfaceManager);
    destructor Destroy; override;
    /// <summary>The guis of an entity from its spawn arguments at the game time</summary>
    procedure AddEntity(const AEntityNumber: Integer; const ASpawnArgs: TIdDict; const ATime: Integer);
    /// <summary>The gui AIndex (0 .. 2) of the entity; nil if there is none</summary>
    function Gui(const AEntityNumber, AIndex: Integer): TGuiUserInterface;
    /// <summary>The entities with at least one gui key</summary>
    function EntityCount: Integer;
    /// <summary>The gui keys of the entities given</summary>
    property Keys: Integer read FKeys;
    /// <summary>The gui keys whose gui could not be read (FindGui gave nil)</summary>
    property Failed: Integer read FFailed;
  end;

implementation

uses
  System.SysUtils;

const
  SGuiParm = 'gui_parm';

{ TD3EntityGuis }

constructor TD3EntityGuis.Create(const AManager: TGuiUserInterfaceManager);
begin
  inherited Create;
  if not Assigned(AManager) then
    raise EArgumentNilException.Create('AManager');
  FManager := AManager;
  FEntities := TDictionary<Integer, TD3EntityGuiSlots>.Create;
end;

destructor TD3EntityGuis.Destroy;
begin
  FEntities.Free;
  inherited Destroy;
end;

class function TD3EntityGuis.GuiKey(const AIndex: Integer): AnsiString;
begin
  if AIndex = 0 then
    Result := 'gui'
  else
    Result := AnsiString(Format('gui%d', [AIndex + 1]));
end;

class procedure TD3EntityGuis.UpdateGuiParms(const AGui: TGuiUserInterface; const AArgs: TIdDict;
  const ATime: Integer);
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
  AGui.SetStateBool('noninteractive', AArgs.GetBool('gui_noninteractive'));
  AGui.StateChanged(ATime, False);
end;

procedure TD3EntityGuis.AddEntity(const AEntityNumber: Integer; const ASpawnArgs: TIdDict; const ATime: Integer);
var
  LSlots: TD3EntityGuiSlots;
  LIndex: Integer;
  LName: AnsiString;
  LAny, LUnique: Boolean;
begin
  LAny := False;
  for LIndex := 0 to D3_ENTITY_GUIS - 1 do
  begin
    LSlots[LIndex] := nil;
    LName := ASpawnArgs.GetString(GuiKey(LIndex));
    if LName = '' then
      Continue;
    LAny := True;
    Inc(FKeys);
    // AddRenderGui: a gui with parameters of its own is unique
    LUnique := ASpawnArgs.MatchPrefix(SGuiParm) >= 0;
    LSlots[LIndex] := FManager.FindGui(LName, True, LUnique);
    if not Assigned(LSlots[LIndex]) then
      Inc(FFailed);
    UpdateGuiParms(LSlots[LIndex], ASpawnArgs, ATime);
  end;
  if not LAny then
    Exit;
  // idEntity::Spawn updates the guis once more after ParseSpawnArgsToRenderEntity
  for LIndex := 0 to D3_ENTITY_GUIS - 1 do
    UpdateGuiParms(LSlots[LIndex], ASpawnArgs, ATime);
  FEntities.AddOrSetValue(AEntityNumber, LSlots);
end;

function TD3EntityGuis.Gui(const AEntityNumber, AIndex: Integer): TGuiUserInterface;
var
  LSlots: TD3EntityGuiSlots;
begin
  Result := nil;
  if (AIndex >= 0) and (AIndex < D3_ENTITY_GUIS) and FEntities.TryGetValue(AEntityNumber, LSlots) then
    Result := LSlots[AIndex];
end;

function TD3EntityGuis.EntityCount: Integer;
begin
  Result := FEntities.Count;
end;

end.
