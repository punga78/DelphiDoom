{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars of the hud of the player        }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.HudCVars.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The cvars that idPlayer::DrawHUD and idPlayer::UpdateHud read: g_showHud, g_showProjectilePct and the
  ///   s_showLevelMeter of the sound system
  /// </summary>
  ID3HudCVars = interface
    ['{4E91A6C3-7B28-4F05-8D3E-C25B9F0A7D14}']
    /// <summary>g_showHud.GetBool()</summary>
    function GetShowHud: Boolean;
    /// <summary>g_showProjectilePct.GetInteger()</summary>
    function GetShowProjectilePct: Integer;
    /// <summary>cvarSystem->GetCVarInteger( "s_showLevelMeter" ): 0 when the cvar is not there</summary>
    function GetShowLevelMeter: Integer;
  end;

implementation

end.
