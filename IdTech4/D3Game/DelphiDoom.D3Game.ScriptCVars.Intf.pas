{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars of the script host              }
{                                                                              }
{  Written for this repository (the original reads idCVar globals).            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ScriptCVars.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The cvars the script system asks its host about</summary>
  ID3ScriptCVars = interface
    ['{D2A6B7F4-1C39-4E85-9B20-7F5E48C1A936}']
    /// <summary>g_debugScript</summary>
    function GetDebugScript: Boolean;
    /// <summary>developer</summary>
    function GetDeveloper: Boolean;
    /// <summary>g_disasm</summary>
    function GetDisassemble: Boolean;
  end;

implementation

end.
