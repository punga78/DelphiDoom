{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the items of idInventory                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (inventory.items of           }
{  idInventory: GetPersistantData, RestoreInventory, Save, Restore; idPlayer:: }
{  GiveInventoryItem, FindInventoryItem, RemoveInventoryItem and the items of  }
{  the new activation of a gui in UpdateFocus).                                }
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
unit DelphiDoom.D3Game.PlayerItems;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.HudGui.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   inventory.items: the items the player carries, each one a copy of all the keys of the item, in the order they
  ///   were given (an item can be there twice). The copies are owned.
  /// </summary>
  TD3PlayerItems = class
  strict private
    FItems: TObjectList<TIdDict>;
    function GetItem(const AIndex: Integer): TIdDict;
    function GetCount: Integer;
    class function StripPrefix(const AKey, APrefix: AnsiString): AnsiString; static;
  public
    /// <summary>No item</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>inventory.items.Append( new idDict( *item ) )</summary>
    procedure Give(const AItemArgs: TIdDict);
    /// <summary>An item with only its <c>inv_name</c> (the items of the tests and of the parity harness)</summary>
    procedure GiveNamed(const AName: AnsiString);
    /// <summary>
    ///   idPlayer::FindInventoryItem: the first item whose <c>inv_name</c> is not empty and equal to the name, case
    ///   ignored; nil if none
    /// </summary>
    function Find(const AName: AnsiString): TIdDict;
    /// <summary>idPlayer::RemoveInventoryItem( name ): takes away (and frees) the item that Find gives</summary>
    procedure Remove(const AName: AnsiString);
    /// <summary>The <c>inv_name</c> of every item, each after a space</summary>
    function NamesText: string;
    /// <summary>
    ///   The items of the new activation of a gui (idPlayer::UpdateFocus): <c>inv_count</c>, then for each item
    ///   <c>inv_name_N</c>, <c>inv_icon_N</c>, <c>inv_text_N</c>, the value of its first key that starts with
    ///   <c>inv_id</c> as <c>inv_id_N</c> (none without one), and the state with the name of the item at 1; then the
    ///   state of every security clearance that is not empty at 1
    /// </summary>
    procedure WriteToGui(const AGui: ID3HudGui; const APdaSecurity: TList<AnsiString>);
    /// <summary>
    ///   The items of idInventory::GetPersistantData: the keys that start with <c>inv_</c> of each item as
    ///   <c>item_N key</c> (an item with none is not counted and is not kept), then <c>items</c>
    /// </summary>
    procedure GetPersistantData(const ADict: TIdDict);
    /// <summary>
    ///   The items of idInventory::RestoreInventory: <c>items</c> items, each one with the keys that start with
    ///   <c>item_N </c>, the prefix stripped
    /// </summary>
    procedure RestorePersistantData(const ADict: TIdDict);
    /// <summary>The items of idInventory::Save: the number of items and each dictionary</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>The number of items</summary>
    property Count: Integer read GetCount;
    /// <summary>An item (owned by this list)</summary>
    property Items[const AIndex: Integer]: TIdDict read GetItem; default;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings;

const
  SInventoryName = 'inv_name';
  SInventoryIcon = 'inv_icon';
  SInventoryText = 'inv_text';
  SInventoryId = 'inv_id';
  SInventoryPrefix = 'inv_';
  SInventoryCount = 'inv_count';
  SPersistantItem = 'item_%d %s';
  SPersistantItemPrefix = 'item_%d ';
  SPersistantItems = 'items';
  SSaveCount = 'idPlayer::Restore: invalid number of items (%d)';
  // a list longer than this is a damaged save
  MAX_SAVED_ITEMS = 65536;

constructor TD3PlayerItems.Create;
begin
  inherited Create;
  FItems := TObjectList<TIdDict>.Create(True);
end;

destructor TD3PlayerItems.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TD3PlayerItems.GetItem(const AIndex: Integer): TIdDict;
begin
  Result := FItems[AIndex];
end;

function TD3PlayerItems.GetCount: Integer;
begin
  Result := FItems.Count;
end;

procedure TD3PlayerItems.Give(const AItemArgs: TIdDict);
var
  LCopy: TIdDict;
begin
  LCopy := TIdDict.Create;
  try
    LCopy.Assign(AItemArgs);
    FItems.Add(LCopy);
  except
    LCopy.Free;
    raise;
  end;
end;

procedure TD3PlayerItems.GiveNamed(const AName: AnsiString);
var
  LItem: TIdDict;
begin
  LItem := TIdDict.Create;
  try
    LItem.SetValue(SInventoryName, AName);
    FItems.Add(LItem);
  except
    LItem.Free;
    raise;
  end;
end;

function TD3PlayerItems.Find(const AName: AnsiString): TIdDict;
var
  LItem: TIdDict;
  LName: AnsiString;
begin
  for LItem in FItems do
  begin
    LName := LItem.GetString(SInventoryName);
    if (LName <> '') and (TIdStrings.Icmp(AName, LName) = 0) then
      Exit(LItem);
  end;
  Result := nil;
end;

procedure TD3PlayerItems.Remove(const AName: AnsiString);
var
  LItem: TIdDict;
begin
  LItem := Find(AName);
  if Assigned(LItem) then
    FItems.Remove(LItem);
end;

function TD3PlayerItems.NamesText: string;
var
  LItem: TIdDict;
begin
  Result := '';
  for LItem in FItems do
    Result := Result + ' ' + string(LItem.GetString(SInventoryName));
end;

procedure TD3PlayerItems.WriteToGui(const AGui: ID3HudGui; const APdaSecurity: TList<AnsiString>);
var
  LIndex: Integer;
  LItem: TIdDict;
  LName: AnsiString;
  LIdIndex: Integer;
  LKeyValue: TIdKeyValue;
  LSecurity: AnsiString;
begin
  AGui.SetStateInt(SInventoryCount, FItems.Count);
  for LIndex := 0 to FItems.Count - 1 do
  begin
    LItem := FItems[LIndex];
    LName := LItem.GetString(SInventoryName);
    AGui.SetStateString(AnsiString(Format('inv_name_%d', [LIndex])), LName);
    AGui.SetStateString(AnsiString(Format('inv_icon_%d', [LIndex])), LItem.GetString(SInventoryIcon));
    AGui.SetStateString(AnsiString(Format('inv_text_%d', [LIndex])), LItem.GetString(SInventoryText));
    LIdIndex := LItem.MatchPrefix(SInventoryId);
    if (LIdIndex >= 0) and LItem.TryGetKeyVal(LIdIndex, LKeyValue) then
      AGui.SetStateString(AnsiString(Format('inv_id_%d', [LIndex])), LKeyValue.Value);
    AGui.SetStateInt(LName, 1);
  end;
  if Assigned(APdaSecurity) then
    for LSecurity in APdaSecurity do
      if LSecurity <> '' then
        AGui.SetStateInt(LSecurity, 1);
end;

procedure TD3PlayerItems.GetPersistantData(const ADict: TIdDict);
var
  LItem: TIdDict;
  LNumber: Integer;
  LMatch: Integer;
  LKeyValue: TIdKeyValue;
begin
  LNumber := 0;
  for LItem in FItems do
  begin
    // copy all keys with "inv_"
    LMatch := LItem.MatchPrefix(SInventoryPrefix);
    if LMatch < 0 then
      Continue;
    while LMatch >= 0 do
    begin
      if LItem.TryGetKeyVal(LMatch, LKeyValue) then
        ADict.SetValue(AnsiString(Format(SPersistantItem, [LNumber, string(LKeyValue.Key)])), LKeyValue.Value);
      LMatch := LItem.MatchPrefix(SInventoryPrefix, LMatch);
    end;
    Inc(LNumber);
  end;
  ADict.SetInt(SPersistantItems, LNumber);
end;

class function TD3PlayerItems.StripPrefix(const AKey, APrefix: AnsiString): AnsiString;
var
  LLength: Integer;
begin
  // idStr::Strip( string ): the leading and then the trailing copies, case sensitive
  Result := AKey;
  LLength := Length(APrefix);
  if LLength = 0 then
    Exit;
  while Copy(Result, 1, LLength) = APrefix do
    Delete(Result, 1, LLength);
  while (Length(Result) >= LLength) and (Copy(Result, Length(Result) - LLength + 1, LLength) = APrefix) do
    SetLength(Result, Length(Result) - LLength);
end;

procedure TD3PlayerItems.RestorePersistantData(const ADict: TIdDict);
var
  LCount: Integer;
  LIndex: Integer;
  LPrefix: AnsiString;
  LItem: TIdDict;
  LMatch: Integer;
  LKeyValue: TIdKeyValue;
begin
  FItems.Clear;
  LCount := ADict.GetInt(SPersistantItems);
  for LIndex := 0 to LCount - 1 do
  begin
    LItem := TIdDict.Create;
    FItems.Add(LItem);
    LPrefix := AnsiString(Format(SPersistantItemPrefix, [LIndex]));
    LMatch := ADict.MatchPrefix(LPrefix);
    while LMatch >= 0 do
    begin
      if ADict.TryGetKeyVal(LMatch, LKeyValue) then
        LItem.SetValue(StripPrefix(LKeyValue.Key, LPrefix), LKeyValue.Value);
      LMatch := ADict.MatchPrefix(LPrefix, LMatch);
    end;
  end;
end;

procedure TD3PlayerItems.SaveTo(const ASave: ID3SaveGame);
var
  LItem: TIdDict;
begin
  ASave.WriteInt(FItems.Count);
  for LItem in FItems do
    ASave.WriteDict(LItem);
end;

procedure TD3PlayerItems.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LCount: Integer;
  LIndex: Integer;
  LItem: TIdDict;
begin
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > MAX_SAVED_ITEMS) then
    ARestore.Error(AnsiString(Format(SSaveCount, [LCount])));
  FItems.Clear;
  for LIndex := 1 to LCount do
  begin
    LItem := TIdDict.Create;
    FItems.Add(LItem);
    ARestore.ReadDict(LItem);
  end;
end;

end.
