{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the voxel item of the software renderer                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Voxel.ItemBuilder;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Voxel.ItemBuilder.Intf,
  DelphiDoom.Voxel.Intf,
  DelphiDoom.Voxel.Types,
  vx_base;

type
  /// <summary>
  ///   IEngineVoxelItemBuilder of the software renderer: fixed point offset and scale, the voxel of r_voxels.pas
  /// </summary>
  TEngineVoxelItemBuilder = class(TInterfacedObject, IEngineVoxelItemBuilder)
  strict private
    FLoader: IVoxelLoader;
    FCubes: IVoxelCubeBuilder;
  public
    /// <summary>The loader and the cube builder that the model reads its voxel with</summary>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
    /// <summary>Sets offset, scale and voxel of the item</summary>
    procedure Build(const ADefinition: TVoxelDefinitionItem; var AItem: voxelmanageritem_t);
  end;

implementation

uses
  System.SysUtils,
  m_fixed,
  r_softgl,
  r_voxels;

{ TEngineVoxelItemBuilder }

constructor TEngineVoxelItemBuilder.Create(const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
begin
  inherited Create;
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create('ALoader');
  if not Assigned(ACubes) then
    raise EArgumentNilException.Create('ACubes');
  FLoader := ALoader;
  FCubes := ACubes;
end;

procedure TEngineVoxelItemBuilder.Build(const ADefinition: TVoxelDefinitionItem; var AItem: voxelmanageritem_t);
begin
  AItem.offset := TEngineFixedRoutines.FloatToFixed(MAP_COEFF * ADefinition.Offset);
  AItem.scale := TEngineFixedRoutines.FloatToFixed(ADefinition.Scale);
  // the name of the model is the one the manager keeps (64 characters at most)
  AItem.voxel := TVoxelModel.Create(string(AItem.name), AItem.offset, AItem.scale, AItem.flags, FLoader, FCubes);
end;

end.
