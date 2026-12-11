{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvar of the nightmare mode            }
{                                                                              }
{  Written for this repository (the original writes the cvar system global).   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.NightmareCVar.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The cvar the end of the game writes (<c>idTarget_EndLevel</c> with <c>endOfGame</c>)</summary>
  ID3NightmareCVar = interface
    ['{A5D93C71-2E48-4B0F-96D2-7C1F8A3E5B64}']
    /// <summary>g_nightmare</summary>
    procedure SetNightmare(const AValue: Boolean);
  end;

implementation

end.
