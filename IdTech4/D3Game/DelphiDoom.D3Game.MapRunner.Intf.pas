{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the map runner asks of the rest of   }
{  the engine                                                                  }
{                                                                              }
{  Written for this repository (the original reaches collisionModelManager,    }
{  gameLocal.program and gameLocal.time, three globals).                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.MapRunner.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.MapFile.Map;

type
  /// <summary><c>collisionModelManager->LoadMap</c> and <c>FreeMap</c></summary>
  ID3MapCollision = interface
    ['{7C1E9A54-3B08-4D62-A1F7-58D4C0B96E23}']
    /// <summary>The collision models of the map, in place of the ones of the map before</summary>
    procedure LoadMap(const AMap: TMapFile);
    /// <summary>Frees the models; harmless with none loaded</summary>
    procedure FreeMap;
  end;

  /// <summary>The script side of the start and of the end of a map</summary>
  ID3MapScript = interface // stile-ok: S05 contratti delle dipendenze di TD3MapRunner
    ['{2A64F0D9-8E17-4B3C-9D05-C7B1E34A68F2}']
    /// <summary>
    ///   <c>idGameLocal::InitScriptForMap</c>: the thread of the frame commands and the function <c>doom_main</c>
    /// </summary>
    procedure InitForMap;
    /// <summary>
    ///   <c>idProgram::Restart</c>: ends every thread and forgets what was compiled and set after the startup of
    ///   the program
    /// </summary>
    procedure Restart;
  end;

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
