{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script thread of an entity in a save  }
{                                                                              }
{  Written for this repository: idSaveGame::WriteObject( thread ) and          }
{  idRestoreGame::ReadObject of the threads that an entity holds, over         }
{  ID3SavedScriptThread.                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SaveScriptThread;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The thread an entity holds (the script of an actor, the state of an animation channel), as a place in the list
  ///   of the threads of the machine: the restore of the machine freed the thread of the spawn and made the ones of
  ///   the save, so the entity takes the thread of the same place
  /// </summary>
  TD3SaveScriptThread = class sealed
  public
    /// <summary>The place of the thread, -1 for none or a thread that cannot be saved</summary>
    class procedure WriteThread(const ASave: ID3SaveGame; const AThread: ID3ScriptThread); static;
    /// <summary>
    ///   Rebinds the thread of the spawn to the place of the save. A thread in the save and none in the entity (or
    ///   the other way round), or a place that is not in the list, is an error of the restore.
    /// </summary>
    class procedure ReadThread(const ARestore: ID3RestoreGame; const AThread: ID3ScriptThread); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.SavedScriptThread.Intf;

const
  SSaveThread: AnsiString = 'idRestoreGame::ReadObject: the thread of the entity differs from the save';

class procedure TD3SaveScriptThread.WriteThread(const ASave: ID3SaveGame; const AThread: ID3ScriptThread);
var
  LSaved: ID3SavedScriptThread;
  LIndex: Integer;
begin
  LIndex := -1;
  if Supports(AThread, ID3SavedScriptThread, LSaved) then
    LIndex := LSaved.GetThreadIndex;
  ASave.WriteInt(LIndex);
end;

class procedure TD3SaveScriptThread.ReadThread(const ARestore: ID3RestoreGame; const AThread: ID3ScriptThread);
var
  LSaved: ID3SavedScriptThread;
  LIndex: Integer;
begin
  LIndex := ARestore.ReadInt;
  if Supports(AThread, ID3SavedScriptThread, LSaved) <> (LIndex >= 0) then
    ARestore.Error(SSaveThread);
  if not Assigned(LSaved) then
    Exit;
  try
    LSaved.RebindThread(LIndex);
  except
    on E: EArgumentException do
      ARestore.Error(AnsiString(E.Message));
  end;
end;

end.
