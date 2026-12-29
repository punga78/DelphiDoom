{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a target and what is in its PVS           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PvsTarget;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PVS.Intf,
  DelphiDoom.D3Game.AI.AttackPosition.Intf;

type
  /// <summary>
  ///   The current PVS of a box, held from <c>Setup</c> to <c>FreeTarget</c> (or to its own end: there are only
  ///   <c>D3_MAX_CURRENT_PVS</c>). Without a PVS every box is in it.
  /// </summary>
  TD3PvsTarget = class(TInterfacedObject, ID3AttackPositionPvs)
  strict private
    FPvs: ID3PVS;
    FHandle: TD3PVSHandle;
    FHeld: Boolean;
  public
    /// <summary>No target yet</summary>
    /// <param name="APvs">a PVS that is ready; nil: every box is in it</param>
    constructor Create(const APvs: ID3PVS);
    /// <summary>Gives the set back if it is still held</summary>
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Setup(const AMins, AMaxs: TIdVec3);
    /// <inheritdoc/>
    function Contains(const AMins, AMaxs: TIdVec3): Boolean;
    /// <inheritdoc/>
    procedure FreeTarget;
  end;

implementation

constructor TD3PvsTarget.Create(const APvs: ID3PVS);
begin
  inherited Create;
  FPvs := APvs;
  FHandle := TD3PVSHandle.None;
end;

destructor TD3PvsTarget.Destroy;
begin
  FreeTarget;
  inherited Destroy;
end;

procedure TD3PvsTarget.Setup(const AMins, AMaxs: TIdVec3);
begin
  FreeTarget;
  if not Assigned(FPvs) then
    Exit;
  FHandle := FPvs.SetupCurrentPVS(AMins, AMaxs);
  FHeld := True;
end;

function TD3PvsTarget.Contains(const AMins, AMaxs: TIdVec3): Boolean;
begin
  Result := not FHeld or FPvs.InCurrentPVS(FHandle, AMins, AMaxs);
end;

procedure TD3PvsTarget.FreeTarget;
begin
  if not FHeld then
    Exit;
  FHeld := False;
  FPvs.FreeCurrentPVS(FHandle);
  FHandle := TD3PVSHandle.None;
end;

end.
