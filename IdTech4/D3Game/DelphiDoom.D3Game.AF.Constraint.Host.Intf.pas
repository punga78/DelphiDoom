{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what a constraint of an articulated       }
{  figure asks of its physics                                                  }
{                                                                              }
{  The calls of idAFConstraint and its subclasses to idPhysics_AF              }
{  (game\physics\Physics_AF.cpp of Doom 3: AddFrameConstraint, GetMasterBody,  }
{  GetJointFrictionScale, GetContactFrictionScale, SetChanged) and the af_*    }
{  cvars they read.                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Constraint.Host.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.AF.Types, DelphiDoom.D3Game.AF.Body;

type
  /// <summary>idPhysics_AF as a constraint sees it</summary>
  ID3AFConstraintHost = interface
    ['{6B0D5E1F-2C47-4A8E-9F13-7E5D2B9C4A61}']
    /// <summary>
    ///   idPhysics_AF::AddFrameConstraint: a constraint (a TD3AFConstraint: the unit of the constraints uses this one)
    ///   that lives for this step only
    /// </summary>
    procedure AddFrameConstraint(const AConstraint: TObject);
    /// <summary>idPhysics_AF::GetMasterBody: nil while the figure is not bound to a master</summary>
    function GetMasterBody: TD3AFBody;
    /// <summary>idPhysics_AF::GetJointFrictionScale</summary>
    function GetJointFrictionScale: Single;
    /// <summary>idPhysics_AF::GetContactFrictionScale</summary>
    function GetContactFrictionScale: Single;
    /// <summary>idPhysics_AF::SetChanged: the trees must be built again</summary>
    procedure SetChanged;
    /// <summary>The af_* cvars</summary>
    function GetSettings: TD3AFSettings;
  end;

implementation

end.
