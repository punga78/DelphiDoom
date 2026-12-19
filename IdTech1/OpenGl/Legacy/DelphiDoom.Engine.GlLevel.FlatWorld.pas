//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - the BSP of the level for the carver of the flats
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

unit DelphiDoom.Engine.GlLevel.FlatWorld;

interface

uses
  DelphiDoom.GlLevel.Types,
  DelphiDoom.GlLevel.Intf;

type
  /// <summary>The nodes, subsectors and segs of the level (nodes, subsectors, segs of p_setup), read at each call</summary>
  TEngineGlFlatWorld = class(TInterfacedObject, IGlFlatWorld)
  public
    /// <summary>Returns the number of subsectors of the loaded level.</summary>
    function GetSubsectorCount: Integer;
    /// <summary>Returns the partition line and the two children of a BSP node of the loaded level.</summary>
    function GetNode(const AIndex: Integer): TGlCarverNode;
    /// <summary>Returns the sector id, first seg and seg count of a subsector of the loaded level.</summary>
    function GetSubsector(const AIndex: Integer): TGlCarverSubsector;
    /// <summary>Returns the start and end vertex of a seg of the loaded level.</summary>
    function GetSeg(const AIndex: Integer): TGlCarverSeg;
  end;

implementation

uses
  p_setup;

{ TEngineGlFlatWorld }

function TEngineGlFlatWorld.GetSubsectorCount: Integer;
begin
  Result := TSetupBaseRoutines.numsubsectors;
end;

function TEngineGlFlatWorld.GetNode(const AIndex: Integer): TGlCarverNode;
begin
  Result.Line.X := TSetupBaseRoutines.nodes[AIndex].x;
  Result.Line.Y := TSetupBaseRoutines.nodes[AIndex].y;
  Result.Line.DX := TSetupBaseRoutines.nodes[AIndex].dx;
  Result.Line.DY := TSetupBaseRoutines.nodes[AIndex].dy;
  // the children are 32 bit words: the old code passed them as integers
  Result.Children[0] := Integer(TSetupBaseRoutines.nodes[AIndex].children[0]);
  Result.Children[1] := Integer(TSetupBaseRoutines.nodes[AIndex].children[1]);
end;

function TEngineGlFlatWorld.GetSubsector(const AIndex: Integer): TGlCarverSubsector;
begin
  Result.SectorId := TSetupBaseRoutines.subsectors[AIndex].sector.iSectorID;
  Result.FirstLine := TSetupBaseRoutines.subsectors[AIndex].firstline;
  Result.LineCount := TSetupBaseRoutines.subsectors[AIndex].numlines;
end;

function TEngineGlFlatWorld.GetSeg(const AIndex: Integer): TGlCarverSeg;
begin
  Result.Start.X := TSetupBaseRoutines.segs[AIndex].v1.x;
  Result.Start.Y := TSetupBaseRoutines.segs[AIndex].v1.y;
  Result.Finish.X := TSetupBaseRoutines.segs[AIndex].v2.x;
  Result.Finish.Y := TSetupBaseRoutines.segs[AIndex].v2.y;
end;

end.
