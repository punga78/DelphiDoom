{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the voxel item of the OpenGL renderer                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlVoxelItemBuilder;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Voxel.ItemBuilder.Intf,
  DelphiDoom.Voxel.Intf,
  DelphiDoom.Voxel.Types,
  vx_base;

type
  /// <summary>
  ///   IEngineVoxelItemBuilder of the OpenGL renderer: float offset and scale, the display lists of gl_voxels.pas
  /// </summary>
  TEngineGlVoxelItemBuilder = class(TInterfacedObject, IEngineVoxelItemBuilder)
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
  gl_voxels;

{ TEngineGlVoxelItemBuilder }

constructor TEngineGlVoxelItemBuilder.Create(const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
begin
  inherited Create;
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create('ALoader');
  if not Assigned(ACubes) then
    raise EArgumentNilException.Create('ACubes');
  FLoader := ALoader;
  FCubes := ACubes;
end;

procedure TEngineGlVoxelItemBuilder.Build(const ADefinition: TVoxelDefinitionItem; var AItem: voxelmanageritem_t);
begin
  AItem.offset := ADefinition.Offset;
  AItem.scale := ADefinition.Scale;
  // the name of the model is the one the manager keeps (64 characters at most)
  AItem.voxel := TGlVoxelModel.Create(string(AItem.name), AItem.offset, AItem.scale, FLoader, FCubes);
end;

end.
