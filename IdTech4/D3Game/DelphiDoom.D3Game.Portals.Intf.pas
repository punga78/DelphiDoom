{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the portals of the render world seen by   }
{  the game (contract)                                                         }
{                                                                              }
{  What doors and movers ask of gameRenderWorld and gameLocal.SetPortalState.  }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Portals.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>
  ///   The area portals of the map for the entities. The game answers it (an entity asks it with <c>Supports</c> on
  ///   its game); with no render world every portal is 0 and nothing changes
  /// </summary>
  ID3GamePortals = interface
    ['{8E5B3A91-2C47-4F0D-B6E8-1A9C7D3F5E02}']
    /// <summary>The game has a render world (without, there are no portals and no areas)</summary>
    function HasPortals: Boolean;
    /// <summary>gameRenderWorld->FindPortal: the first portal whose winding touches the box, 0 if none</summary>
    function FindPortal(const AMins, AMaxs: TIdVec3): Integer;
    /// <summary>gameLocal.SetPortalState: the blocking bits (D3_PS_BLOCK_*) of a portal; 0 does nothing</summary>
    procedure SetPortalState(const AHandle, ABlockingBits: Integer);
    /// <summary>gameRenderWorld->GetPortalState: 0 for portal 0</summary>
    function GetPortalState(const AHandle: Integer): Integer;
    /// <summary>gameRenderWorld->PointInArea: the area of a point, -1 in solid or with no render world</summary>
    function PointInArea(const APoint: TIdVec3): Integer;
    /// <summary>
    ///   gameRenderWorld->AreasAreConnected: two areas with a way between them through portals that do not block the
    ///   connection (one D3_PS_BLOCK_* bit); false with no render world or for an area -1
    /// </summary>
    function AreasAreConnected(const AArea1, AArea2, AConnection: Integer): Boolean;
    /// <summary>gameLocal.vacuumAreaNum: the area outside the airtight ones, -1 if the map has none</summary>
    function GetVacuumAreaNum: Integer;
    /// <summary>Sets gameLocal.vacuumAreaNum</summary>
    procedure SetVacuumAreaNum(const AAreaNum: Integer);
  end;

implementation

end.
