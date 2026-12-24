{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL level geometry - the OLD checks on the      }
{  sectors (gld_PrepareSectorSpecialEffects and the vcheck loops of            }
{  gld_PreprocessSectors, copied as they were, on arrays instead of pointers)  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OldSectorPreprocessor;

interface

type
  TOldLine = record
    V1, V2: Integer;
    Sidenum: array[0..1] of Integer;
    SideSector: array[0..1] of Integer;
    Textures: array[0..1, 0..1] of Integer; // [side, 0 = top, 1 = bottom]
    Isolated: Boolean;
  end;

  TOldSector = record
    Lines: TArray<TOldLine>;
    NoTopTextures: Boolean;
    NoBottomTextures: Boolean;
  end;

  TOldLevel = record
    VertexCount: Integer;
    Sectors: TArray<TOldSector>;
  end;

/// <summary>The old code on a level of arrays (valid vertex numbers only: the old second loop read garbage otherwise)</summary>
procedure OldPreprocessSectors(var ALevel: TOldLevel);

implementation

procedure OldPrepareSectorSpecialEffects(var ASector: TOldSector);
var
  LI: Integer;
begin
  ASector.NoTopTextures := True;
  ASector.NoBottomTextures := True;

  for LI := 0 to Length(ASector.Lines) - 1 do
  begin
    if (ASector.Lines[LI].Sidenum[0] <> -1) and (ASector.Lines[LI].Sidenum[1] <> -1) then
    begin
      if ASector.Lines[LI].Textures[0, 0] <> 0 then
        ASector.NoTopTextures := False;
      if ASector.Lines[LI].Textures[0, 1] <> 0 then
        ASector.NoBottomTextures := False;
      if ASector.Lines[LI].Textures[1, 0] <> 0 then
        ASector.NoTopTextures := False;
      if ASector.Lines[LI].Textures[1, 1] <> 0 then
        ASector.NoBottomTextures := False;
    end
    else
    begin
      ASector.NoTopTextures := False;
      ASector.NoBottomTextures := False;
      Exit;
    end;
  end;
end;

procedure OldPreprocessSectors(var ALevel: TOldLevel);
var
  LVcheck1, LVcheck2: array of Integer;
  LI, LJ, LPpl: Integer;
  LV1num, LV2num: Integer;
begin
  SetLength(LVcheck1, ALevel.VertexCount);
  SetLength(LVcheck2, ALevel.VertexCount);
  for LI := 0 to Length(ALevel.Sectors) - 1 do
  begin
    OldPrepareSectorSpecialEffects(ALevel.Sectors[LI]);

    for LJ := 0 to ALevel.VertexCount - 1 do
    begin
      LVcheck1[LJ] := 0;
      LVcheck2[LJ] := 0;
    end;

    LPpl := 0;
    for LJ := 0 to Length(ALevel.Sectors[LI].Lines) - 1 do
    begin
      LV1num := ALevel.Sectors[LI].Lines[LPpl].V1;
      LV2num := ALevel.Sectors[LI].Lines[LPpl].V2;
      if (LV1num >= ALevel.VertexCount) or (LV2num >= ALevel.VertexCount) then
        Continue;

      Inc(LVcheck2[LV1num]);
      Inc(LVcheck2[LV2num]);

      if ALevel.Sectors[LI].Lines[LPpl].Sidenum[0] <> -1 then
        if ALevel.Sectors[LI].Lines[LPpl].SideSector[0] = LI then
        begin
          LVcheck1[LV1num] := LVcheck1[LV1num] or 1;
          LVcheck1[LV2num] := LVcheck1[LV2num] or 2;
        end;
      if ALevel.Sectors[LI].Lines[LPpl].Sidenum[1] <> -1 then
        if ALevel.Sectors[LI].Lines[LPpl].SideSector[1] = LI then
        begin
          LVcheck1[LV1num] := LVcheck1[LV1num] or 2;
          LVcheck1[LV2num] := LVcheck1[LV2num] or 1;
        end;
      Inc(LPpl);
    end;

    LPpl := 0;
    for LJ := 0 to Length(ALevel.Sectors[LI].Lines) - 1 do
    begin
      LV1num := ALevel.Sectors[LI].Lines[LPpl].V1;
      LV2num := ALevel.Sectors[LI].Lines[LPpl].V2;
      if (LVcheck2[LV1num] < 2) and (LVcheck2[LV2num] < 2) then
        ALevel.Sectors[LI].Lines[LPpl].Isolated := True;
      Inc(LPpl);
    end;
  end;
end;

end.
