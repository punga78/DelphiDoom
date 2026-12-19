//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - the names of the lumps for the voxel sprites
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.Voxel.LumpNames;

interface

uses
  DelphiDoom.Voxel.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>The lumps of the WAD directory of the engine, asked at each call</summary>
  TEngineVoxelLumpNames = class(TInterfacedObject, IVoxelLumpNames)
  strict private
    FLumps: IEngineLumps;
  public
    /// <summary>
    ///   ALumps is the engine lump directory that is asked for names at each call; it is kept. Raises
    ///   EArgumentNilException if it is nil.
    /// </summary>
    constructor Create(const ALumps: IEngineLumps);
    /// <summary>
    ///   Returns the number of lumps in the engine WAD directory, read at each call so lumps added at runtime are
    ///   counted.
    /// </summary>
    function LumpCount: Integer;
    /// <summary>
    ///   Returns the name of the lump number AIndex of the engine directory, used by the voxel loader to find voxel
    ///   lumps.
    /// </summary>
    function LumpName(const AIndex: Integer): string;
  end;

implementation

uses
  System.SysUtils;

{ TEngineVoxelLumpNames }

constructor TEngineVoxelLumpNames.Create(const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  FLumps := ALumps;
end;

function TEngineVoxelLumpNames.LumpCount: Integer;
begin
  Result := FLumps.Count;
end;

function TEngineVoxelLumpNames.LumpName(const AIndex: Integer): string;
begin
  Result := FLumps.NameOf(AIndex);
end;

end.
