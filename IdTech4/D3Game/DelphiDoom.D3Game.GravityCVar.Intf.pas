{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - reading g_gravity                         }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.GravityCVar.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary><c>g_gravity</c> as the entities read it (the world writes it through <c>ID3WorldCVars</c>)</summary>
  ID3GravityCVar = interface
    ['{7B1E4C92-6A3D-4F58-9E07-D2C5A81B4F36}']
    /// <summary>g_gravity.GetFloat()</summary>
    function GetGravity: Single;
  end;

implementation

end.
