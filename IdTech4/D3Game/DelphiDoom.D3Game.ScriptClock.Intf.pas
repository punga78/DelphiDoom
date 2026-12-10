{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the time given to the script machine      
}
{                                                                              }
{  Written for this repository (the original reads gameLocal.time).            
}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ScriptClock.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   Where <c>gameLocal.time</c> is told to the host of the script machine (the machine has no clock): the host of
  ///   the composition root answers its <c>GetTime</c> with the last value
  /// </summary>
  ID3ScriptClock = interface
    ['{B3D8217E-46CA-4F90-8A5B-0E9F72C1D534}']
    /// <summary>The time of the game, in milliseconds</summary>
    procedure SetTime(const ATime: Integer);
  end;

implementation

end.
