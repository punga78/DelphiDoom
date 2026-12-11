{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the contract of the voxel item of the renderer         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Voxel.ItemBuilder.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Voxel.Types,
  vx_base;

type
  /// <summary>
  ///   Fills the part of an item of the voxel manager that depends on the renderer: the offset and the scale as
  ///   the renderer keeps them (fixed point in the software one, with the offset in map units; floats in
  ///   OpenGL) and the model (columns in the software one, a display list in OpenGL)
  /// </summary>
  IEngineVoxelItemBuilder = interface
    ['{2D9A6E41-5B7C-4F03-8E2A-C61B0F4D7A95}']
    /// <summary>
    ///   Sets offset, scale and voxel of AItem, whose name and flags the caller has already set: the model
    ///   takes its name from the item
    /// </summary>
    procedure Build(const ADefinition: TVoxelDefinitionItem; var AItem: voxelmanageritem_t);
  end;

implementation

end.
