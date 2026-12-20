{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - pm_stamina as the player reads it         }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.StaminaCVar.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   <c>pm_stamina</c> as the player reads it (the world writes 0 there for a map with <c>no_stamina</c>, through
  ///   <c>ID3WorldCVars</c>)
  /// </summary>
  ID3StaminaCVar = interface
    ['{5D8A2F61-0B47-4C93-A1E6-3F9C7B2D04E8}']
    /// <summary>pm_stamina.GetFloat()</summary>
    function GetStamina: Single;
  end;

implementation

end.
