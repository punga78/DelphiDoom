{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the scripts at the start and end of a map 
}
{                                                                              }
{  Written for this repository (the original asks gameLocal.program).          
}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.MapScript.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The script side of the start and of the end of a map</summary>
  ID3MapScript = interface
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

implementation

end.
