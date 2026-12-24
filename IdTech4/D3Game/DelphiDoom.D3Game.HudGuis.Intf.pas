{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the guis that the player finds            }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.HudGuis.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.HudCVars.Intf;

type
  /// <summary>
  ///   What the hud of the player asks of the engine: uiManager->FindGui and common->GetLanguageDict()->GetString
  /// </summary>
  ID3HudGuis = interface
    ['{0C5D8E27-A4B1-4396-B7F2-91E3D6A04C58}']
    /// <summary>uiManager->FindGui( name, true, needUnique, forceNOTUnique ); nil if the gui cannot be read</summary>
    function FindGui(const AName: AnsiString; const ANeedUnique, AForceNotUnique: Boolean): ID3HudGui;
    /// <summary>idLangDict::GetString: the text of a #str_ id, any other text as it is</summary>
    function GetLanguageString(const AText: AnsiString): AnsiString;
  end;

  /// <summary>
  ///   What a game gives to its local player for the hud (Supports on the game): the guis (nil without them: the
  ///   player has no hud, as a player of the original whose spawn args have no key hud) and the cvars of the hud
  /// </summary>
  // stile-ok: S05 la sorgente esiste solo per dare i due servizi dichiarati qui e in HudCVars.Intf
  ID3PlayerHudSource = interface
    ['{93F1B6D2-5E0A-4C47-A81C-3D7E2B95F06A}']
    /// <summary>The guis of the hud; nil without them</summary>
    function GetHudGuis: ID3HudGuis;
    /// <summary>The cvars of the hud; nil without them (g_showHud on, the other ones 0)</summary>
    function GetHudCVars: ID3HudCVars;
  end;

implementation

end.
