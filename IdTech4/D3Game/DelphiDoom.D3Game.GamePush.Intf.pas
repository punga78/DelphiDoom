{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - gameLocal.push (contract)                 }
{                                                                              }
{  What the entities and their physics ask of the push of the game. Written    }
{  for this repository; licensed under the GNU General Public License,         }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.GamePush.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Push.Intf,
  DelphiDoom.D3Game.Push;

type
  /// <summary>
  ///   <c>gameLocal.push</c> and the physics of the entities as it moves them. A game that does not support it
  ///   (Supports on the game) pushes nothing: its movers are never blocked.
  /// </summary>
  ID3GamePush = interface
    ['{8B4E2D71-6A93-4C05-B1F8-3E7D9A2C5F40}']
    /// <summary>gameLocal.push</summary>
    function GetPush: TD3Push;
    /// <summary><c>GetPhysics()</c> of an entity as idPush sees it</summary>
    function GetBody(const AEntity: TObject): ID3PushBody;
    /// <summary>idPush::ClipPush with the entity as the pusher; nothing for an entity with no clip model</summary>
    function ClipPush(const APusher: TObject; var AResults: TCollisionTrace; const AFlags: Integer;
      const AOldOrigin: TIdVec3; const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single;
    /// <summary>idPush::ClipTranslationalPush with the entity as the pusher</summary>
    function ClipTranslationalPush(const APusher: TObject; var AResults: TCollisionTrace; const AFlags: Integer;
      const ANewOrigin, ATranslation: TIdVec3): Single;
  end;

implementation

end.
