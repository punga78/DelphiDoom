{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the weapon asks of its owner for the }
{  view model                                                                  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WeaponViewOwner.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.PlayerView.Types;

type
  /// <summary>What idWeapon::PresentWeapon asks of its owner for the view model</summary>
  ID3WeaponViewOwner = interface
    ['{C41F7A08-9D25-4E63-A7B2-0E85D3F6B194}']
    /// <summary>idPlayer::CalculateViewWeaponPos with the offsets of the weapon</summary>
    procedure CalculateViewWeaponPos(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3;
      out AAxis: TIdMat3);
  end;

implementation

end.
