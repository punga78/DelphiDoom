{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what an entity asks of the game to go     }
{  dormant (contract)                                                          }
{                                                                              }
{  The PVS side of idEntity::DoDormantTests (Entity.cpp): gameLocal.pvs and    }
{  gameLocal.InPlayerPVS / InPlayerConnectedArea (Game_local.cpp). Written     }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Dormancy.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

const
  /// <summary>DELAY_DORMANT_TIME: how long an entity cut off from the player waits before it goes dormant (ms)</summary>
  D3_DELAY_DORMANT_TIME = 3000;
  /// <summary>idEntity::MAX_PVS_AREAS: the areas an entity remembers</summary>
  D3_MAX_PVS_AREAS = 4;

type
  /// <summary>
  ///   What an entity asks of the game to decide whether it is dormant. The game answers it (an entity asks with
  ///   <c>Supports</c> on its game); a game without it, or with dormancy off, never makes an entity dormant.
  /// </summary>
  ID3GameDormancy = interface
    ['{A3D5F81C-2B64-4E97-8C10-59E7B6A4D3F2}']
    /// <summary>
    ///   The entities can go dormant: the cvar <c>g_dormancy</c> is on and the PVS of the map has been made. The
    ///   original has no switch (an entity always can)
    /// </summary>
    function IsDormancyEnabled: Boolean;
    /// <summary>
    ///   The PVS of the map has been made: <c>InPlayerPVS</c> has an answer, also with <c>g_dormancy</c> off
    /// </summary>
    function HasPVS: Boolean;
    /// <summary>gameLocal.pvs.GetPVSAreas: the areas a box touches (at most <c>AMaxAreas</c>)</summary>
    function GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    /// <summary>idGameLocal::InPlayerPVS: one of the first <c>ACount</c> areas is in the PVS of the players</summary>
    function InPlayerPVS(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
    /// <summary>
    ///   idGameLocal::InPlayerConnectedArea: one of the first <c>ACount</c> areas is connected to a player by
    ///   portals that are open for the view
    /// </summary>
    function InPlayerConnectedArea(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
  end;

implementation

end.
