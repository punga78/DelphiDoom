{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the PVS of the players and the dormancy   }
{  of the entities                                                             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (idGameLocal::            }
{  SetupPlayerPVS, FreePlayerPVS, InPlayerPVS, InPlayerConnectedArea).         }
{  Based on the Doom 3 GPL Source Code.                                        }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Dormancy;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PVS.Intf,
  DelphiDoom.D3Game.DormancyCVar.Intf, DelphiDoom.D3Game.Dormancy.Intf, DelphiDoom.D3Game.DormancyControl.Intf;

type
  /// <summary>
  ///   The PVS of the players for the frame and what the entities ask of it. The PVS of the map is made at the load
  ///   of a map only if <c>g_dormancy</c> is on (<c>InitMap</c>): with it off nothing is made, nothing is printed and
  ///   no entity goes dormant.
  ///   <para>As in the original both sets of the players (<c>playerPVS</c> and <c>playerConnectedAreas</c>) come
  ///   from <c>GetClientPVS</c>, which does not pass its <c>type</c> on: they are the same set, so an entity that is
  ///   in the connected areas is in the PVS, and "dormant before it wakes up" is the same test as "dormant after".</para>
  /// </summary>
  TD3GameDormancy = class(TInterfacedObject, ID3DormancyControl)
  strict private
    FPVS: ID3PVS;
    FCVar: ID3DormancyCVar;
    FPlayerPVS: TD3PVSHandle;
    FPlayerConnectedAreas: TD3PVSHandle;
    function GetClientPVS(const AAreas: TArray<Integer>): TD3PVSHandle;
    procedure Merge(var ATotal: TD3PVSHandle; const AOther: TD3PVSHandle);
  public
    /// <summary>The dormancy over a PVS; the cvar may be nil (dormancy is then off)</summary>
    constructor Create(const APVS: ID3PVS; const ACVar: ID3DormancyCVar);
    /// <summary>idPVS::Init at the load of a map, with <c>g_dormancy</c> on; otherwise the sets are dropped</summary>
    procedure InitMap;
    /// <summary>idPVS::Shutdown</summary>
    procedure Shutdown;
    /// <summary><c>g_dormancy</c> is on and the PVS has been made</summary>
    function IsDormancyEnabled: Boolean;
    /// <summary>gameLocal.pvs.GetPVSAreas</summary>
    function GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>;
      const AMaxAreas: Integer): Integer;
    /// <summary>idGameLocal::SetupPlayerPVS: the sets of the areas of every player, merged</summary>
    procedure SetupPlayerPVS(const APlayers: TArray<TArray<Integer>>);
    /// <summary>idGameLocal::FreePlayerPVS</summary>
    procedure FreePlayerPVS;
    /// <summary>idGameLocal::InPlayerPVS</summary>
    function InPlayerPVS(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
    /// <summary>idGameLocal::InPlayerConnectedArea</summary>
    function InPlayerConnectedArea(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
  end;

implementation

constructor TD3GameDormancy.Create(const APVS: ID3PVS; const ACVar: ID3DormancyCVar);
begin
  inherited Create;
  FPVS := APVS;
  FCVar := ACVar;
  FPlayerPVS := TD3PVSHandle.None;
  FPlayerConnectedAreas := TD3PVSHandle.None;
end;

procedure TD3GameDormancy.InitMap;
begin
  FreePlayerPVS;
  if Assigned(FCVar) and FCVar.GetDormancy then
    FPVS.Init
  else
    FPVS.Shutdown;
end;

procedure TD3GameDormancy.Shutdown;
begin
  FreePlayerPVS;
  FPVS.Shutdown;
end;

function TD3GameDormancy.IsDormancyEnabled: Boolean;
begin
  Result := Assigned(FCVar) and FCVar.GetDormancy and FPVS.IsReady;
end;

function TD3GameDormancy.GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>;
  const AMaxAreas: Integer): Integer;
begin
  Result := FPVS.GetPVSAreas(AMins, AMaxs, AAreas, AMaxAreas);
end;

function TD3GameDormancy.GetClientPVS(const AAreas: TArray<Integer>): TD3PVSHandle;
begin
  Result := FPVS.SetupCurrentPVS(AAreas, Length(AAreas));
end;

procedure TD3GameDormancy.Merge(var ATotal: TD3PVSHandle; const AOther: TD3PVSHandle);
var
  LNew: TD3PVSHandle;
begin
  if not ATotal.IsSet then
  begin
    ATotal := AOther;
    Exit;
  end;
  LNew := FPVS.MergeCurrentPVS(ATotal, AOther);
  FPVS.FreeCurrentPVS(ATotal);
  FPVS.FreeCurrentPVS(AOther);
  ATotal := LNew;
end;

procedure TD3GameDormancy.SetupPlayerPVS(const APlayers: TArray<TArray<Integer>>);
var
  LPlayer: Integer;
begin
  // a handle held from a frame that did not end is given back first: there are only eight
  FreePlayerPVS;
  if not IsDormancyEnabled then
    Exit;
  for LPlayer := 0 to High(APlayers) do
  begin
    Merge(FPlayerPVS, GetClientPVS(APlayers[LPlayer]));
    Merge(FPlayerConnectedAreas, GetClientPVS(APlayers[LPlayer]));
  end;
end;

procedure TD3GameDormancy.FreePlayerPVS;
begin
  if FPlayerPVS.IsSet then
  begin
    FPVS.FreeCurrentPVS(FPlayerPVS);
    FPlayerPVS := TD3PVSHandle.None;
  end;
  if FPlayerConnectedAreas.IsSet then
  begin
    FPVS.FreeCurrentPVS(FPlayerConnectedAreas);
    FPlayerConnectedAreas := TD3PVSHandle.None;
  end;
end;

function TD3GameDormancy.InPlayerPVS(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
begin
  if not FPlayerPVS.IsSet then
    Exit(False);
  Result := FPVS.InCurrentPVS(FPlayerPVS, AAreas, ACount);
end;

function TD3GameDormancy.InPlayerConnectedArea(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
begin
  if not FPlayerConnectedAreas.IsSet then
    Exit(False);
  Result := FPVS.InCurrentPVS(FPlayerConnectedAreas, AAreas, ACount);
end;

end.
