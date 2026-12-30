{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the PVS of the map asked by the AIs       }
{  (contract)                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.MapPvs.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.AI.AttackPosition.Intf;

type
  /// <summary>
  ///   gameLocal.pvs for the questions that do not come from the dormancy (the AI looks for cover, or for a place the
  ///   enemy cannot see). In the original there is one PVS, made at the load of every map; here the one of
  ///   <c>ID3DormancyControl</c> is made only with <c>g_dormancy</c> on, and this one the first time it is asked for a
  ///   map. In a map without areas everything is in the PVS of everything. The game answers it: an entity asks with
  ///   <c>Supports</c> on its game.
  /// </summary>
  ID3MapPvs = interface
    ['{5B0C7E14-93A2-4D6F-8E51-2A7C90F4B6D3}']
    /// <summary>Another render world is loaded, or none: the sets made are dropped</summary>
    procedure Reset;
    /// <summary>
    ///   SetupCurrentPVS of the first <c>ASourceCount</c> areas, InCurrentPVS of the first <c>ATargetCount</c> others,
    ///   FreeCurrentPVS
    /// </summary>
    function AreasShareView(const ASource: TArray<Integer>; const ASourceCount: Integer;
      const ATarget: TArray<Integer>; const ATargetCount: Integer): Boolean;
    /// <summary>A target whose set can be kept while many boxes are asked (idAASFindCover)</summary>
    function CreateTarget: ID3AttackPositionPvs;
  end;

implementation

end.
