{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the weapon entity of a player (contract)  }
{                                                                              }
{  What idPlayer calls of its idWeapon. Written for the repository.            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerWeapon.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.WeaponOwner.Intf;

type
  /// <summary>
  ///   The weapon entity as its player sees it (idWeapon). The entity implements it without reference counting: the
  ///   table of the game owns it, a reference is valid only while the entity is there.
  /// </summary>
  ID3PlayerWeapon = interface
    ['{91C4E7A2-5B38-4D60-8F1A-2E7D9C03B645}']
    /// <summary>The weapon entity</summary>
    function GetEntity: TD3Entity;
    /// <summary>idWeapon::SetOwner</summary>
    procedure SetOwner(const AOwner: ID3WeaponOwner);
    /// <summary>idWeapon::Clear</summary>
    procedure Clear;
    /// <summary>idWeapon::GetWeaponDef</summary>
    procedure GetWeaponDef(const AObjectName: AnsiString; const AAmmoInClip: Integer);
    /// <summary>idWeapon::PresentWeapon, at the view of the player</summary>
    procedure PresentWeapon(const AViewOrigin: TIdVec3; const AViewAxis: TIdMat3);
    /// <summary>idWeapon::Raise</summary>
    procedure RequestRaise;
    /// <summary>idWeapon::PutAway</summary>
    procedure PutAway;
    /// <summary>idWeapon::Reload</summary>
    procedure Reload;
    /// <summary>idWeapon::LowerWeapon</summary>
    procedure LowerWeapon;
    /// <summary>idWeapon::RaiseWeapon</summary>
    procedure RaiseWeapon;
    /// <summary>idWeapon::HideWeapon</summary>
    procedure HideWeapon;
    /// <summary>idWeapon::BeginAttack</summary>
    procedure BeginAttack;
    /// <summary>idWeapon::EndAttack</summary>
    procedure EndAttack;
    /// <summary>idWeapon::EnterCinematic</summary>
    procedure EnterCinematic;
    /// <summary>idWeapon::ExitCinematic</summary>
    procedure ExitCinematic;
    /// <summary>idWeapon::IsReady</summary>
    function IsReady: Boolean;
    /// <summary>idWeapon::IsReloading</summary>
    function IsReloading: Boolean;
    /// <summary>idWeapon::IsHolstered</summary>
    function IsHolstered: Boolean;
    /// <summary>idWeapon::IsLinked</summary>
    function IsLinked: Boolean;
    /// <summary>idWeapon::AmmoInClip</summary>
    function AmmoInClip: Integer;
    /// <summary>idWeapon::AmmoAvailable</summary>
    function AmmoAvailable: Integer;
    /// <summary>idWeapon::ClipSize: the key clipSize of the def (0 without a def)</summary>
    function ClipSize: Integer;
    /// <summary>idWeapon::LowAmmo: the key lowAmmo of the def (0 without a def)</summary>
    function LowAmmo: Integer;
    /// <summary>idWeapon::Icon: the key icon of the def (empty without a def)</summary>
    function Icon: AnsiString;
    /// <summary>idWeapon::ShowCrosshair</summary>
    function ShowCrosshair: Boolean;
  end;

implementation

end.
