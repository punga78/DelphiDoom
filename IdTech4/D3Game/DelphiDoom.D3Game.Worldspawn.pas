{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idWorldspawn                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\WorldSpawn.cpp (idWorldspawn, the        }
{  entity 0 of a map file, in the world entity number): Spawn and              }
{  Event_Remove. Save and Restore are not ported.                              }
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
unit DelphiDoom.D3Game.Worldspawn;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   idWorldspawn: its spawn makes it the world entity (<c>gameLocal.world</c>), writes the gravity and the
  ///   stamina of the map, compiles <c>&lt;map&gt;.script</c> if there is one and starts its <c>main</c>, and starts
  ///   the functions that the <c>call...</c> keys name. The threads start with <c>DelayedStart( 0 )</c>. The world
  ///   cannot be removed.
  /// </summary>
  TD3Worldspawn = class(TD3Entity)
  strict private
    procedure SpawnWorld;
    procedure SetWorldCVars;
    procedure LoadLevelScript;
    procedure CallSpawnArgFunctions;
  public
    /// <summary>idWorldspawn::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>Event_Remove</c> for both the removes of <c>idClass</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARemove, ASafeRemove: TDoomScriptEventDef); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.IdLib.Text.Str, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Intf;

const
  // va( "%f", DEFAULT_GRAVITY )
  D3_DEFAULT_GRAVITY_TEXT: AnsiString = '1066.000000';
  D3_SCRIPT_EXTENSION: AnsiString = '.script';
  D3_MAIN_FUNCTION: AnsiString = 'main';
  D3_CALL_PREFIX: AnsiString = 'call';
  SFunctionNotFound = 'Function ''%s'' not found in script for ''%s'' key on worldspawn';
  SRemoveWorld = 'Tried to remove world';

class procedure TD3Worldspawn.DeclareEvents(const AType: TD3TypeInfo; const ARemove,
  ASafeRemove: TDoomScriptEventDef);
var
  LRemoveWorld: TD3EventHandler;
begin
  LRemoveWorld :=
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Worldspawn(ATarget).World.Error(AnsiString(SRemoveWorld));
    end;
  AType.AddEvent(ARemove, LRemoveWorld);
  AType.AddEvent(ASafeRemove, LRemoveWorld);
end;

class procedure TD3Worldspawn.SpawnClass(const AInstance: TD3Class);
begin
  TD3Worldspawn(AInstance).SpawnWorld;
end;

procedure TD3Worldspawn.SpawnWorld;
begin
  World.SetWorldEntity(Self);
  // a game with no ID3EntityGame has neither cvars nor scripts
  if not Assigned(Game) then
    Exit;
  SetWorldCVars;
  LoadLevelScript;
  CallSpawnArgFunctions;
end;

procedure TD3Worldspawn.SetWorldCVars;
var
  LCVars: ID3WorldCVars;
begin
  LCVars := Game.GetWorldCVars;
  if not Assigned(LCVars) then
    Exit;
  LCVars.SetGravity(SpawnArgs.GetFloat('gravity', D3_DEFAULT_GRAVITY_TEXT));
  // disable stamina on hell levels
  if SpawnArgs.GetBool('no_stamina') then
    LCVars.SetStamina(0);
end;

procedure TD3Worldspawn.LoadLevelScript;
var
  LScripts: ID3LevelScripts;
  LFunctions: ID3SpawnFunctions;
  LName: TIdStr;
begin
  LScripts := Game.GetLevelScripts;
  if not Assigned(LScripts) then
    Exit;
  LName := TIdStr.Create(Game.GetMapName);
  LName.SetFileExtension(D3_SCRIPT_EXTENSION);
  if not LScripts.CompileLevelScript(LName.Text) then
    Exit;
  // call the main function by default; a script with no main is fine
  LFunctions := Game.GetSpawnFunctions;
  if Assigned(LFunctions) then
    LFunctions.StartSpawnFunction(D3_MAIN_FUNCTION);
end;

procedure TD3Worldspawn.CallSpawnArgFunctions;
var
  LFunctions: ID3SpawnFunctions;
  LKeyValue: TIdKeyValue;
  LIndex: Integer;
begin
  LFunctions := Game.GetSpawnFunctions;
  if not Assigned(LFunctions) then
    Exit;
  LIndex := SpawnArgs.MatchPrefix(D3_CALL_PREFIX);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) and not LFunctions.StartSpawnFunction(LKeyValue.Value) then
      World.Error(AnsiString(Format(SFunctionNotFound, [string(LKeyValue.Value), string(LKeyValue.Key)])));
    LIndex := SpawnArgs.MatchPrefix(D3_CALL_PREFIX, LIndex);
  end;
end;

end.
