{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the body model of the player              }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerBodyModel.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Anim.Animator;

type
  /// <summary>
  ///   The model of the body of the player for its presentation (renderEntity of idPlayer: the MD5 of the
  ///   <c>model</c> key posed by the animator); TD3PlayerAnimation implements it. The player itself does not use it
  ///   (the projects of its tests have no models).
  /// </summary>
  ID3PlayerBodyModel = interface
    ['{4F8B2C17-E3D6-4A59-9C02-B7E15A3D6F84}']
    /// <summary>The animator of the model of the player; nil without a model</summary>
    function GetBodyAnimator: TAnimator;
  end;

implementation

end.
