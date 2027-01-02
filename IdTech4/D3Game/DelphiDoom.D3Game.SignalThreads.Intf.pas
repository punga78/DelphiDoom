{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script threads that the signals of an }
{  entity run                                                                  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SignalThreads.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   What <c>idEntity::Signal</c> and <c>idEntity::Restore</c> ask of the script machine. The object that answers
  ///   <c>ID3ScriptThreads</c> may answer it too; without it a signal runs nothing
  /// </summary>
  ID3SignalThreads = interface
    ['{7B1D3E58-94C2-4A6F-8E07-5D2F61C9A3B4}']
    /// <summary>gameLocal.program.FindFunction( name ) != NULL</summary>
    function HasSignalFunction(const AFunctionName: AnsiString): Boolean;
    /// <summary>
    ///   idThread::GetThread( num ), then CallFunction( entity, function, true ) and Execute: the thread leaves what it
    ///   was doing and runs the function at once. Nothing if the thread is gone
    /// </summary>
    procedure RunSignal(const AThreadNum, AEntityNumber: Integer; const AFunctionName: AnsiString);
  end;

implementation

end.
