{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the voxel manager as the sink of VOXELDEF              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Voxel.DefinitionSink;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Voxel.ItemBuilder.Intf,
  DelphiDoom.Voxel.Types,
  DelphiDoom.Voxel.Intf;

type
  /// <summary>
  ///   Gives what the VOXELDEF parser finds to the voxel manager of vx_base (voxels, states and
  ///   the names of the sprites that a voxel replaces). A voxel that is not there yet gets from
  ///   the builder the offset, the scale and the model of the renderer of this program.
  /// </summary>
  TEngineVoxelDefinitionSink = class(TInterfacedObject, IVoxelDefinitionSink)
  strict private
    FBuilder: IEngineVoxelItemBuilder;
  public
    /// <summary>Receives the builder of the items of the renderer of this program</summary>
    /// <remarks>Raises EArgumentNilException if it is nil</remarks>
    constructor Create(const ABuilder: IEngineVoxelItemBuilder);
    /// <summary>The index of the voxel in the manager, which gets it if it is not there yet</summary>
    function AddVoxel(const AItem: TVoxelDefinitionItem): Integer;
    /// <summary>Gives the manager the voxel of a frame or of a state</summary>
    procedure AddState(const AState: TVoxelDefinitionState);
    /// <summary>Gives the manager the sprite that a voxel replaces</summary>
    procedure CheckSprite(const ASpriteName, AVoxelName: string);
  end;

implementation

uses
  System.SysUtils,
  vx_base;

{ TEngineVoxelDefinitionSink }

constructor TEngineVoxelDefinitionSink.Create(const ABuilder: IEngineVoxelItemBuilder);
begin
  inherited Create;
  if not Assigned(ABuilder) then
    raise EArgumentNilException.Create('ABuilder');
  FBuilder := ABuilder;
end;

function TEngineVoxelDefinitionSink.AddVoxel(const AItem: TVoxelDefinitionItem): Integer;
var
  LItem: voxelmanageritem_t;
begin
  LItem.name := ShortString(AItem.Name);
  Result := TVoxelRoutines.VX_FindVoxel(string(LItem.name));
  if Result >= 0 then
    Exit;

  LItem.angleoffset := AItem.AngleOffset;
  LItem.droppedspin := AItem.DroppedSpin;
  LItem.placedspin := AItem.PlacedSpin;
  LItem.flags := AItem.Flags;
  FBuilder.Build(AItem, LItem);
  Result := TVoxelRoutines.VX_AddVoxel(LItem);
end;

procedure TEngineVoxelDefinitionSink.AddState(const AState: TVoxelDefinitionState);
var
  LState: voxelstate_t;
begin
  LState.voxelidx := AState.VoxelIndex;
  LState.frame := AState.Frame;
  LState.state := AState.State;
  TVoxelRoutines.VX_AddVoxelState(LState);
end;

procedure TEngineVoxelDefinitionSink.CheckSprite(const ASpriteName, AVoxelName: string);
begin
  TVoxelRoutines.VX_CheckVoxelSprite(ASpriteName, AVoxelName);
end;

end.
