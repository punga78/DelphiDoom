{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the body that the physics of the player   }
{  moves                                                                       }
{                                                                              }
{  What idPhysics_Player asks of gameLocal.clip and of its clip model: the     }
{  translations, the contents and the contacts of the box of the player, its   }
{  height (CheckDuck loads a new trace model) and its link in the world. The   }
{  game gives it on idClip (TD3PlayerClipBody); the parity tests give a world  }
{  of planes.                                                                  }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerBody.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel;

type
  /// <summary>
  ///   The clip model of the player and the queries of the world it takes part in. Every query passes the entity of
  ///   the player as the pass entity and uses the axis of the clip model.
  /// </summary>
  ID3PlayerBody = interface
    ['{6F2C8B14-93D7-4A5E-B1C0-27E8D4F31A96}']
    /// <summary>gameLocal.clip.Translation of the clip model from <c>AStart</c> to <c>AEnd</c></summary>
    procedure Translation(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3; const AContentMask: Integer);
    /// <summary>gameLocal.clip.Contents of the clip model at <c>AOrigin</c></summary>
    function Contents(const AOrigin: TIdVec3; const AContentMask: Integer): Integer;
    /// <summary>gameLocal.clip.Contents of a point (no clip model, the identity axis)</summary>
    function PointContents(const APoint: TIdVec3; const AContentMask: Integer): Integer;
    /// <summary>
    ///   gameLocal.clip.Contacts of the clip model at its origin moved <c>ADepth</c> along <c>ADirection</c>;
    ///   <c>AContacts</c> is emptied first, the result is their number
    /// </summary>
    function Contacts(const AContacts: TList<TContactInfo>; const AMaxContacts: Integer;
      const ADirection: TIdVec3; const ADepth: Single; const AContentMask: Integer): Integer;
    /// <summary>idClipModel::GetBounds</summary>
    function GetBounds: TGeoBounds;
    /// <summary>idClipModel::LoadModel( idTraceModel( bounds ) ): a box of those bounds</summary>
    procedure SetBounds(const ABounds: TGeoBounds);
    /// <summary>idClipModel::SetContents</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>idClipModel::GetContents</summary>
    function GetContents: Integer;
    /// <summary>idClipModel::GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idClipModel::GetAxis</summary>
    function GetAxis: TIdMat3;
    /// <summary>idClipModel::SetPosition: moves the model without relinking it</summary>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>idClipModel::Link( gameLocal.clip, self, 0, origin, axis )</summary>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>idClipModel::Unlink</summary>
    procedure Unlink;
    /// <summary>idPhysics_Base::IsOutsideWorld: the absolute bounds do not touch the world grown by 128</summary>
    function IsOutsideWorld: Boolean;
    /// <summary>
    ///   idPhysics_Actor::ClipContents: the contents of the box in <c>AModel</c> (gameLocal.clip.ContentsModel), in the
    ///   world if <c>AModel</c> is nil
    /// </summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>The clip model of the game; nil for a body that is not on idClip</summary>
    function GetClipModel: TD3ClipModel;
  end;

implementation

end.
