{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the level triggers of a player            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.h (idLevelTriggerInfo),           }
{  Player.cpp (levelTriggers of idInventory: GetPersistantData,                }
{  RestoreInventory, Save, Restore; idPlayer::SetLevelTrigger,                 }
{  Event_LevelTrigger).                                                        }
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
unit DelphiDoom.D3Game.LevelTriggers;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   inventory.levelTriggers: what <c>idTarget_LevelTrigger</c> leaves in a level for another one. The player
  ///   carries them from map to map and never forgets one.
  /// </summary>
  TD3LevelTriggers = class
  strict private type
    // idLevelTriggerInfo: the map, without folder and extension, and the entity to activate in it
    TLevelTriggerInfo = record
      LevelName: AnsiString;
      TriggerName: AnsiString;
    end;
  strict private
    FItems: TList<TLevelTriggerInfo>;
    function GetCount: Integer;
  public
    /// <summary>An empty list</summary>
    constructor Create;
    /// <summary>Frees the list</summary>
    destructor Destroy; override;
    /// <summary>idPlayer::SetLevelTrigger: nothing if one of the names is empty</summary>
    procedure Add(const ALevelName, ATriggerName: AnsiString);
    /// <summary>
    ///   The entities of a map in the order of idPlayer::Event_LevelTrigger (the last added first).
    ///   <c>AMapName</c> may have a folder and an extension; the case does not count.
    /// </summary>
    function TriggersOf(const AMapName: AnsiString): TArray<AnsiString>;
    /// <summary>
    ///   The part of idInventory::GetPersistantData: <c>levelTriggers</c>, <c>levelTrigger_Level_N</c> and
    ///   <c>levelTrigger_Trigger_N</c>
    /// </summary>
    procedure GetPersistantData(const ADict: TIdDict);
    /// <summary>The part of idInventory::RestoreInventory: the list is the one of the keys</summary>
    procedure RestorePersistantData(const ADict: TIdDict);
    /// <summary>The part of idInventory::Save: the count, then the two names of each</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>How many there are</summary>
    property Count: Integer read GetCount;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings, DelphiDoom.IdLib.Text.Str;

const
  SCountKey = 'levelTriggers';
  SLevelKey = 'levelTrigger_Level_%d';
  STriggerKey = 'levelTrigger_Trigger_%d';

constructor TD3LevelTriggers.Create;
begin
  inherited Create;
  FItems := TList<TLevelTriggerInfo>.Create;
end;

destructor TD3LevelTriggers.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TD3LevelTriggers.GetCount: Integer;
begin
  Result := FItems.Count;
end;

procedure TD3LevelTriggers.Add(const ALevelName, ATriggerName: AnsiString);
var
  LInfo: TLevelTriggerInfo;
begin
  if (ALevelName = '') or (ATriggerName = '') then
    Exit;
  LInfo.LevelName := ALevelName;
  LInfo.TriggerName := ATriggerName;
  FItems.Add(LInfo);
end;

function TD3LevelTriggers.TriggersOf(const AMapName: AnsiString): TArray<AnsiString>;
var
  LName: TIdStr;
  LIndex: Integer;
begin
  Result := nil;
  LName := TIdStr.Create(AMapName);
  LName.StripPath;
  LName.StripFileExtension;
  for LIndex := FItems.Count - 1 downto 0 do
    if TIdStrings.Icmp(LName.Text, FItems[LIndex].LevelName) = 0 then
      Result := Result + [FItems[LIndex].TriggerName];
end;

procedure TD3LevelTriggers.GetPersistantData(const ADict: TIdDict);
var
  LIndex: Integer;
begin
  ADict.SetInt(SCountKey, FItems.Count);
  for LIndex := 0 to FItems.Count - 1 do
  begin
    ADict.SetValue(AnsiString(Format(SLevelKey, [LIndex])), FItems[LIndex].LevelName);
    ADict.SetValue(AnsiString(Format(STriggerKey, [LIndex])), FItems[LIndex].TriggerName);
  end;
end;

procedure TD3LevelTriggers.RestorePersistantData(const ADict: TIdDict);
var
  LInfo: TLevelTriggerInfo;
  LIndex: Integer;
begin
  FItems.Clear;
  for LIndex := 0 to ADict.GetInt(SCountKey) - 1 do
  begin
    LInfo.LevelName := ADict.GetString(AnsiString(Format(SLevelKey, [LIndex])));
    LInfo.TriggerName := ADict.GetString(AnsiString(Format(STriggerKey, [LIndex])));
    FItems.Add(LInfo);
  end;
end;

procedure TD3LevelTriggers.SaveTo(const ASave: ID3SaveGame);
var
  LInfo: TLevelTriggerInfo;
begin
  ASave.WriteInt(FItems.Count);
  for LInfo in FItems do
  begin
    ASave.WriteString(LInfo.LevelName);
    ASave.WriteString(LInfo.TriggerName);
  end;
end;

procedure TD3LevelTriggers.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LInfo: TLevelTriggerInfo;
  LIndex: Integer;
begin
  FItems.Clear;
  for LIndex := 0 to ARestore.ReadInt - 1 do
  begin
    LInfo.LevelName := ARestore.ReadString;
    LInfo.TriggerName := ARestore.ReadString;
    FItems.Add(LInfo);
  end;
end;

end.
