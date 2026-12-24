{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the search of the areas an AI can    }
{  attack from asks of the game                                                }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AI.AttackPosition.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>idAI::GetAimDir( fromPos, target, self, dir ): a projectile from there reaches the target</summary>
  TD3AttackAimFunc = reference to function(const AFromPosition: TIdVec3): Boolean;

  /// <summary>
  ///   The PVS of the target of idAASFindAttackPosition: <c>Setup</c> is the constructor (the areas of the box of the
  ///   target), <c>Contains</c> asks whether one of the areas of a box is in that set, <c>FreeTarget</c> is the
  ///   destructor
  /// </summary>
  ID3AttackPositionPvs = interface
    ['{3E7B1C52-9A40-4D86-B2F1-6C08D5E3A917}']
    /// <summary>gameLocal.pvs.SetupCurrentPVS of the areas of the box of the target</summary>
    procedure Setup(const AMins, AMaxs: TIdVec3);
    /// <summary>gameLocal.pvs.InCurrentPVS of the areas of the box</summary>
    function Contains(const AMins, AMaxs: TIdVec3): Boolean;
    /// <summary>gameLocal.pvs.FreeCurrentPVS</summary>
    procedure FreeTarget;
  end;

implementation

end.
