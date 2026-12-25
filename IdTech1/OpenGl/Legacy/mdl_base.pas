//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    Base model class (Abstract). The models read their files with the
//    classes of Framework\Formati\Models (TModelsFactory): there is no service to configure.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit mdl_base;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  TBaseModel = class(TObject)
  protected
  public
    /// <summary>
    /// Base constructor of a model; it keeps nothing, the descendants take the name, offsets, scales and frames to merge.
    /// </summary>
    constructor Create(const AName: string;
      const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float;
      const AAdditionalframes: TDStringList); virtual;
    destructor Destroy; override;
    /// <summary>
    /// Draws the model interpolated between frames frm1 and frm2; offset is the interpolation fraction. Implemented by descendants.
    /// </summary>
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float); virtual; abstract;
    /// <summary>Draws a single frame of the model without interpolation. Implemented by descendants.</summary>
    procedure DrawSimple(const AFrm: integer); virtual; abstract;
    /// <summary>
    /// Draws the model of a thing of the map (AThing is its mobj_t). The base class draws frame AFrm
    /// with DrawSimple; a model that looks different for each thing (the cars of Speed Haste) overrides it.
    /// </summary>
    procedure DrawThing(const AThing: Pointer; const AFrm: integer); virtual;
  end;

implementation

//==============================================================================
//
// TBaseModel.Create
//
//==============================================================================
constructor TBaseModel.Create(const AName: string;
  const AXoffset, AYoffset, AZoffset: float;
  const AXscale, AYscale, AZscale: float;
  const AAdditionalframes: TDStringList);
begin
  Inherited Create;
end;

//==============================================================================
//
// TBaseModel.Destroy
//
//==============================================================================
destructor TBaseModel.Destroy;
begin
  Inherited;
end;

//==============================================================================
//
// TBaseModel.DrawThing
//
//==============================================================================
procedure TBaseModel.DrawThing(const AThing: Pointer; const AFrm: integer);
begin
  DrawSimple(AFrm);
end;

end.
