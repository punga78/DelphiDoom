{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the potentially visible set of the areas  }
{  (contract)                                                                  }
{                                                                              }
{  What the game asks of idPVS (game\Pvs.h). Written for the repository.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PVS.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PVS.Types;

type
  /// <summary>
  ///   idPVS: which areas can be seen from which. The set of every area is made once from the portals of the render
  ///   world; the current sets (at most <c>D3_MAX_CURRENT_PVS</c>) are made from it for a source and then closed to
  ///   the areas connected by open portals. A current set is held until <c>FreeCurrentPVS</c>.
  /// </summary>
  ID3PVS = interface
    ['{4D1B7E92-60A3-4F58-9C2E-8B37A1D5F604}']
    /// <summary>idPVS::Init: makes the sets of the areas of the render world (again if already made)</summary>
    procedure Init;
    /// <summary>idPVS::Shutdown</summary>
    procedure Shutdown;
    /// <summary>The sets of the areas have been made and the map has at least an area</summary>
    function IsReady: Boolean;
    /// <summary>The number of areas of the sets</summary>
    function NumAreas: Integer;
    /// <summary>idPVS::GetPVSArea: the area of a point, -1 in solid</summary>
    function GetPVSArea(const APoint: TIdVec3): Integer;
    /// <summary>
    ///   idPVS::GetPVSAreas: the areas a box touches (at most <c>AMaxAreas</c>), in <c>AAreas</c>; returns how many
    /// </summary>
    function GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    /// <summary>idPVS::SetupCurrentPVS( point ): the set of the area of the point</summary>
    function SetupCurrentPVS(const ASource: TIdVec3; const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::SetupCurrentPVS( bounds ): the sets of the areas the box touches (at most 16)</summary>
    function SetupCurrentPVS(const AMins, AMaxs: TIdVec3;
      const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::SetupCurrentPVS( sourceArea ): the set of an area; none outside the areas</summary>
    function SetupCurrentPVS(const ASourceArea: Integer;
      const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>
    ///   idPVS::SetupCurrentPVS( sourceAreas, numSourceAreas ): the sets of the first <c>ACount</c> areas merged
    /// </summary>
    function SetupCurrentPVS(const ASourceAreas: TArray<Integer>; const ACount: Integer;
      const AType: TD3PVSType = D3_PVS_NORMAL): TD3PVSHandle; overload;
    /// <summary>idPVS::MergeCurrentPVS: a new set with the areas of both; the two stay held</summary>
    function MergeCurrentPVS(const APVS1, APVS2: TD3PVSHandle): TD3PVSHandle;
    /// <summary>idPVS::FreeCurrentPVS</summary>
    procedure FreeCurrentPVS(const AHandle: TD3PVSHandle);
    /// <summary>idPVS::InCurrentPVS( handle, target ): the area of the point is in the set</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATarget: TIdVec3): Boolean; overload;
    /// <summary>idPVS::InCurrentPVS( handle, bounds ): one of the areas the box touches is in the set</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const AMins, AMaxs: TIdVec3): Boolean; overload;
    /// <summary>idPVS::InCurrentPVS( handle, targetArea )</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetArea: Integer): Boolean; overload;
    /// <summary>idPVS::InCurrentPVS( handle, targetAreas, numTargetAreas ): one of the first <c>ACount</c> areas</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetAreas: TArray<Integer>;
      const ACount: Integer): Boolean; overload;
  end;

implementation

end.
