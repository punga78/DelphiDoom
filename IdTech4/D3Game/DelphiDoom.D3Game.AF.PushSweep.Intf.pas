{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the clip queries of an articulated figure }
{  that idPush moves (contract)                                                }
{                                                                              }
{  The four gameLocal.clip queries that idPhysics_AF::ClipTranslation and     }
{  ClipRotation make for every body, as an interface: the game answers them    }
{  with its clip, a parity test with a fake. Written for this repository;      }
{  licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.PushSweep.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>The sweeps of the clip model of one body of a figure (gameLocal.clip of idPhysics_AF)</summary>
  ID3AFPushSweep = interface
    ['{6B2C1E84-7D39-4A5F-8E12-C4A9B3D7E5F1}']
    /// <summary>gameLocal.clip.Translation( results, start, end, model, axis, mask, pass )</summary>
    procedure Translation(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3; const AModel: TD3ClipModel;
      const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
    /// <summary>
    ///   gameLocal.clip.TranslationModel( results, start, end, model, axis, mask, other->Handle(), other->GetOrigin(),
    ///   other->GetAxis() )
    /// </summary>
    procedure TranslationModel(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3; const AModel: TD3ClipModel;
      const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
    /// <summary>gameLocal.clip.Rotation( results, start, rotation, model, axis, mask, pass )</summary>
    procedure Rotation(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
      const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
    /// <summary>gameLocal.clip.RotationModel against the clip model <c>AOther</c>, as TranslationModel</summary>
    procedure RotationModel(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
      const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
  end;

implementation

end.
