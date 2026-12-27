{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the hud of the player reads          }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerHud.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict;

type
  /// <summary>idItemInfo: a name and an icon in the queue of the pickups of the hud</summary>
  TD3HudPickupItem = record
    Name: AnsiString;
    Icon: AnsiString;
  end;

  /// <summary>What idPlayer::UpdateHudStats reads of the player</summary>
  TD3HudPlayerStats = record
    Health: Integer;
    Armor: Integer;
    HeartRate: Integer;
    Stamina: Single;
    /// <summary>pm_stamina.GetFloat()</summary>
    MaxStamina: Single;
    /// <summary>healthPulse: the health pool gave health since the hud was last drawn</summary>
    HealthPulse: Boolean;
  end;

  /// <summary>What the hud reads of weapon.GetEntity() (Present false: the player has no weapon entity)</summary>
  TD3HudWeaponInfo = record
    Present: Boolean;
    AmmoInClip: Integer;
    AmmoAvailable: Integer;
    ClipSize: Integer;
    LowAmmo: Integer;
    Ready: Boolean;
    Icon: AnsiString;
    ShowCrosshair: Boolean;
  end;

  /// <summary>What idPlayer::UpdateHudWeapon reads: the def_weaponN keys, inventory.weapons and idealWeapon</summary>
  TD3HudWeaponSlots = record
    /// <summary>The spawn args of the player (not owned); nil: no slot has a weapon def</summary>
    SpawnArgs: TIdDict;
    Weapons: Integer;
    IdealWeapon: Integer;
  end;

  /// <summary>Why idPlayer::DrawHUD or idPlayerView::SingleView did not draw the hud</summary>
  TD3HudSkip = (hsNone, hsNoWeapon, hsCamera, hsSpectating, hsHidden, hsInfluence);

  /// <summary>The view of the player when the hud is drawn (idGameLocal::Draw, idPlayerView::SingleView)</summary>
  TD3HudView = record
    /// <summary>gameLocal.GetCamera() or privateCameraView: a camera is the view</summary>
    Camera: Boolean;
    /// <summary>influenceActive != INFLUENCE_NONE: no hud</summary>
    Influence: Boolean;
    /// <summary>spectating: SingleView returns before DrawHUD</summary>
    Spectating: Boolean;
  end;

  /// <summary>The counts of the drawing of the hud</summary>
  TD3HudDrawCounts = record
    /// <summary>Frames the hud was drawn (Redraw)</summary>
    Drawn: Integer;
    /// <summary>The cursor drawn (the crosshair)</summary>
    CursorDrawn: Integer;
    /// <summary>Not drawn, by reason</summary>
    Skipped: array[TD3HudSkip] of Integer;
  end;

implementation

end.
