{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - reading g_dormancy                        }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DormancyCVar.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   <c>g_dormancy</c>, a cvar of this port (the original has none: its entities always can go dormant): off by
  ///   default, so that the PVS is not made and nothing goes dormant
  /// </summary>
  ID3DormancyCVar = interface
    ['{5E9B2C74-D1A8-4F36-B07C-8A43E6D2F915}']
    /// <summary>g_dormancy.GetBool()</summary>
    function GetDormancy: Boolean;
  end;

implementation

end.
