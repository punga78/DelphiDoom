{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a script thread of an entity in a save    }
{                                                                              }
{  Written for this repository: what idSaveGame::WriteObject and               }
{  idRestoreGame::ReadObject do for the idThread of an entity.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SavedScriptThread.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The thread of an entity (<c>ID3ScriptThread</c>) as a save sees it: its place in the list of the threads of
  ///   the machine, which the machine saves in that order, and the thread of the same place after a restore of the
  ///   machine (which frees every thread and makes the ones of the save)
  /// </summary>
  ID3SavedScriptThread = interface
    ['{3A9D6E21-4C7B-4F18-9E05-B2D8C1A7F643}']
    /// <summary>The place of the thread in the list of the threads of the machine; -1 if it is not there</summary>
    function GetThreadIndex: Integer;
    /// <summary>
    ///   After a restore of the machine: the thread is the one at that place of the list. Raises EArgumentException
    ///   for a place that is not in the list, for a thread that is not under manual control and manual delete (the
    ///   queue would run and free it) and for one another owner has taken already.
    /// </summary>
    procedure RebindThread(const AIndex: Integer);
  end;

implementation

end.
