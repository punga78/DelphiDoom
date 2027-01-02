{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the PVS of the map asked by the AIs       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.MapPvs;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.PVS.Intf, DelphiDoom.D3Game.AI.AttackPosition.Intf, DelphiDoom.D3Game.MapPvs.Intf;

type
  /// <summary>The questions of the AIs over the PVS of the map, that the dormancy makes and drops</summary>
  TD3MapPvs = class(TInterfacedObject, ID3MapPvs)
  strict private
    FPvs: ID3PVS;
  public
    /// <summary>The questions over a PVS that somebody else makes and drops; must be given</summary>
    constructor Create(const APvs: ID3PVS);
    /// <inheritdoc/>
    function AreasShareView(const ASource: TArray<Integer>; const ASourceCount: Integer;
      const ATarget: TArray<Integer>; const ATargetCount: Integer): Boolean;
    /// <inheritdoc/>
    function CreateTarget: ID3AttackPositionPvs;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PvsTarget;

constructor TD3MapPvs.Create(const APvs: ID3PVS);
begin
  inherited Create;
  if not Assigned(APvs) then
    raise EArgumentNilException.Create('APvs');
  FPvs := APvs;
end;

function TD3MapPvs.AreasShareView(const ASource: TArray<Integer>; const ASourceCount: Integer;
  const ATarget: TArray<Integer>; const ATargetCount: Integer): Boolean;
var
  LHandle: TD3PVSHandle;
begin
  if not FPvs.IsReady then
    Exit(True);
  LHandle := FPvs.SetupCurrentPVS(ASource, ASourceCount);
  try
    Result := FPvs.InCurrentPVS(LHandle, ATarget, ATargetCount);
  finally
    FPvs.FreeCurrentPVS(LHandle);
  end;
end;

function TD3MapPvs.CreateTarget: ID3AttackPositionPvs;
begin
  if FPvs.IsReady then
    Result := TD3PvsTarget.Create(FPvs)
  else
    Result := TD3PvsTarget.Create(nil);
end;

end.
