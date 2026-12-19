{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the place of the muzzle flash             }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WeaponFlash.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3;

type
  /// <summary>
  ///   What idWeapon::UpdateFlashPosition reads: the joint <c>flash</c> of the view model and of the world model in
  ///   world space (GetGlobalJointTransform), the axis of the view of the player and the owner that the trace skips
  /// </summary>
  TD3FlashPlacement = record
    ViewOrigin: TIdVec3;
    ViewAxis: TIdMat3;
    WorldOrigin: TIdVec3;
    WorldAxis: TIdMat3;
    PlayerViewAxis: TIdMat3;
    Owner: TObject;
  end;

implementation

end.
