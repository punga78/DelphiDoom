{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the spawn argument events of idEntity     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (Event_SetKey, Event_GetKey,  }
{  Event_GetIntKey, Event_GetFloatKey, Event_GetVectorKey,                     }
{  Event_GetEntityKey, Event_GetNextKey).                                      }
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
unit DelphiDoom.D3Game.Entity.KeyEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   The events of <c>idEntity</c> that read and write its spawn arguments: <c>setKey</c>, <c>getKey</c>,
  ///   <c>getIntKey</c>, <c>getFloatKey</c>, <c>getVectorKey</c>, <c>getEntityKey</c> and <c>getNextKey</c>.
  /// </summary>
  TD3EntityKeyEvents = class sealed
  strict private
    class procedure DeclareNumbers(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure ReturnEntityOfKey(const AGame: TD3GameLocal; const AEntity: TD3Entity;
      const AKey: AnsiString); static;
  public
    /// <summary>
    ///   idEntity::Event_GetNextKey: the first key with the prefix after the key <c>ALastMatch</c> (from the start
    ///   if it is empty or not a key of the entity); '' if there is none
    /// </summary>
    class function NextKey(const AEntity: TD3Entity; const APrefix, ALastMatch: AnsiString): AnsiString; static;
    /// <summary>The handlers on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict;

const
  SMissingEntity = 'Couldn''t find entity ''%s'' specified in ''%s'' key in entity ''%s''';

class procedure TD3EntityKeyEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('setKey', 'ss'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SpawnArgs.SetValue(AArgs[0].StringValue, AArgs[1].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('getKey', 's', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnString(TD3Entity(ATarget).SpawnArgs.GetString(AArgs[0].StringValue, ''));
    end);
  AType.AddEvent(ARegistry.Define('getNextKey', 'ss', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnString(NextKey(TD3Entity(ATarget), AArgs[0].StringValue, AArgs[1].StringValue));
    end);
  DeclareNumbers(AType, ARegistry, AGame);
  AType.AddEvent(ARegistry.Define('getEntityKey', 's', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnEntityOfKey(LGame, TD3Entity(ATarget), AArgs[0].StringValue);
    end);
end;

class procedure TD3EntityKeyEvents.DeclareNumbers(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  // scripts only have floats
  AType.AddEvent(ARegistry.Define('getIntKey', 's', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3Entity(ATarget).SpawnArgs.GetInt(AArgs[0].StringValue, '0'));
    end);
  AType.AddEvent(ARegistry.Define('getFloatKey', 's', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3Entity(ATarget).SpawnArgs.GetFloat(AArgs[0].StringValue, '0'));
    end);
  AType.AddEvent(ARegistry.Define('getVectorKey', 's', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnVector(TD3Entity(ATarget).SpawnArgs.GetVector(AArgs[0].StringValue, '0 0 0'));
    end);
end;

class function TD3EntityKeyEvents.NextKey(const AEntity: TD3Entity; const APrefix,
  ALastMatch: AnsiString): AnsiString;
var
  LPrevious, LIndex: Integer;
  LKeyValue: TIdKeyValue;
begin
  LPrevious := -1;
  if Length(ALastMatch) > 0 then
    LPrevious := AEntity.SpawnArgs.FindKeyIndex(ALastMatch);
  LIndex := AEntity.SpawnArgs.MatchPrefix(APrefix, LPrevious);
  Result := '';
  if (LIndex >= 0) and AEntity.SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
    Result := LKeyValue.Key;
end;

class procedure TD3EntityKeyEvents.ReturnEntityOfKey(const AGame: TD3GameLocal; const AEntity: TD3Entity;
  const AKey: AnsiString);
var
  LThreads: ID3ScriptThreads;
  LName: AnsiString;
  LEntity: TD3Entity;
  LNumber: Integer;
  LEngine: ID3EntityGame;
begin
  LThreads := AGame.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  LNumber := -1;
  if AEntity.SpawnArgs.GetString(AKey, '', LName) then
  begin
    LEntity := AGame.FindEntity(LName);
    if Assigned(LEntity) then
      LNumber := LEntity.EntityNumber
    else
    begin
      LEngine := AGame;
      LEngine.Warning(AnsiString(Format(SMissingEntity,
        [string(LName), string(AKey), string(AEntity.GetName)])));
    end;
  end;
  LThreads.ReturnEntity(LNumber);
end;

end.
