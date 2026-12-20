{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars of the damage of the player     }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerDamageCVars.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The cvars that idPlayer::Damage, idPlayer::Think and idPlayer::Spawn read and write: g_armorProtection,
  ///   g_knockback, g_damageScale (written by the dynamic protection) and g_useDynamicProtection
  /// </summary>
  ID3PlayerDamageCVars = interface
    ['{E2B4F7A1-6C3D-4E85-9A20-7D1F5B83C649}']
    /// <summary>g_armorProtection: the part of the damage the armor takes</summary>
    function GetArmorProtection: Single;
    /// <summary>g_armorProtection.SetFloat</summary>
    procedure SetArmorProtection(const AValue: Single);
    /// <summary>g_knockback</summary>
    function GetKnockback: Single;
    /// <summary>g_damageScale: the scale of the final damage on the player</summary>
    function GetDamageScale: Single;
    /// <summary>g_damageScale.SetFloat</summary>
    procedure SetDamageScale(const AValue: Single);
    /// <summary>g_useDynamicProtection</summary>
    function GetUseDynamicProtection: Boolean;
  end;

  /// <summary>
  ///   What a game gives to its player for the damage (Supports on the game): the cvars of the damage, nil without
  ///   them (the defaults of SysCvar.cpp, kept by the player)
  /// </summary>
  // stile-ok: S05 la sorgente esiste solo per dare le cvar dichiarate sopra
  ID3PlayerDamageSource = interface
    ['{5A93C1E8-2F47-4B6D-8E15-C04A7B2D9F36}']
    /// <summary>The cvars of the damage of the player; nil without them</summary>
    function GetPlayerDamageCVars: ID3PlayerDamageCVars;
  end;

implementation

end.
