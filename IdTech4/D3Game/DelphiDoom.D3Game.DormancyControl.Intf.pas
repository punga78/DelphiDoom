{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the PVS of the players around the frame   }
{  (contract)                                                                  }
{                                                                              }
{  idGameLocal::SetupPlayerPVS and FreePlayerPVS and the load of the map.      }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DormancyControl.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Dormancy.Intf;

type
  /// <summary>
  ///   The PVS side of the game: what the game does around the frame (<c>SetupPlayerPVS</c> before the entities
  ///   think, <c>FreePlayerPVS</c> after the events) and at the load of a map, on top of what the entities ask
  /// </summary>
  ID3DormancyControl = interface(ID3GameDormancy)
    ['{C7A19E3B-58D2-4B60-9F84-1D3E0A6B7C25}']
    /// <summary>
    ///   idPVS::Init when the map is loaded, if <c>g_dormancy</c> is on; otherwise the sets are dropped (nothing is
    ///   made and nothing is printed)
    /// </summary>
    procedure InitMap;
    /// <summary>idPVS::Shutdown (MapShutdown)</summary>
    procedure Shutdown;
    /// <summary>
    ///   idGameLocal::SetupPlayerPVS: one set of PVS areas per player (its camera's or its own), merged
    /// </summary>
    procedure SetupPlayerPVS(const APlayers: TArray<TArray<Integer>>);
    /// <summary>idGameLocal::FreePlayerPVS</summary>
    procedure FreePlayerPVS;
  end;


implementation

end.