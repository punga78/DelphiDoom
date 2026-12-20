{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - who gives the player its animations       }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerAnimations.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.PlayerAnimation.Intf;

type
  /// <summary>
  ///   The factory of the animations and of the script of the player. A game without it (the fakes and the rigs of
  ///   the tests) leaves the player without animator and script, as before.
  /// </summary>
  ID3PlayerAnimations = interface
    ['{4F2C8B71-93D6-4E0A-A5B8-6D17E3C90F42}']
    /// <summary>
    ///   A new component, owned by the caller; nil when it is switched off (<c>g_playerScript 0</c>) or the game has
    ///   no script objects
    /// </summary>
    function CreateAnimation: ID3PlayerAnimation;
  end;

  /// <summary>What the player asks of the game to have its animations (TD3GameLocal implements it)</summary>
  // stile-ok: S05 la fabbrica e la fonte che la da' al giocatore si usano insieme
  ID3PlayerAnimationSource = interface
    ['{B81E04D6-2A7F-4C39-9E15-3F60D8A2C7E9}']
    /// <summary>The factory; nil if the composition root gave none</summary>
    function GetPlayerAnimations: ID3PlayerAnimations;
  end;

implementation

end.
