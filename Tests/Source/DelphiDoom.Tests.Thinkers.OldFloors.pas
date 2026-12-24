{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the floors as the old code      }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldFloors;

// The statements are the ones of the case of EV_DoFloor of Doom and of Strife, of the changes
// of T_MoveFloor at the destination (the same text in the two games) and of the values of
// EV_BuildStairs (p_floor.pas of each game) before the library, copied as they were. Only what
// they touch is replaced: sector, side and floor are records of the test with the same field
// names, the heights around the sector, the model sector and the version of the engine are
// variables of the test. floor_e is the one of Strife, which has every name of the one of Doom
{$Q-}
{$R-}

interface

type
  fixed_t = Integer;

  Psector_t = ^sector_t;
  sector_t = record
    floorheight: fixed_t;
    ceilingheight: fixed_t;
    floorpic: Integer;
    special: Integer;
    oldspecial: Integer;
    linecount: Integer;
    tag: Integer;
  end;

  Pside_t = ^side_t;
  side_t = record
    bottomtexture: Integer;
  end;

  Pline_t = ^line_t;
  line_t = record
    frontsector: Psector_t;
  end;

  floor_e = (
    lowerFloor,
    lowerFloorToLowest,
    turboLower,
    raiseFloor,
    raiseFloorToNearest,
    lowerFloorToNearest,
    lowerFloor24,
    lowerFloor32Turbo,
    raiseToTexture,
    lowerAndChange,
    raiseFloor64,
    raiseFloor24,
    raiseFloor32Turbo,
    raiseFloor24AndChange,
    raiseFloorCrush,
    raiseFloorTurbo,
    donutRaise,
    raiseFloor512,
    raiseFloor512AndChange,
    genFloor,
    genFloorChg,
    genFloorChg0,
    genFloorChgT,
    buildStair,
    genBuildStair,
    FLEV_LOWERFLOOR
  );

  stair_e = (
    build8,
    turbo16,
    buildDown16,
    stairOther
  );

  Pfloormove_t = ^floormove_t;
  floormove_t = record
    _type: floor_e;
    crush: boolean;
    sector: Psector_t;
    direction: integer;
    newspecial: integer;
    oldspecial: smallint;
    texture: smallint;
    floordestheight: fixed_t;
    speed: fixed_t;
  end;

const
  FRACUNIT = 65536;
  FLOORSPEED = FRACUNIT;
  VERSION115 = 115;
  MAXINT = $7fffffff;
  OLD_FLOOR_SIDES = 4;

var
  /// <summary>What G_PlayingEngineVersion gives</summary>
  OldFloorEngineVersion: Integer = 207;
  /// <summary>What the P_Find... of the old code give</summary>
  OldFloorHighestFloor: fixed_t;
  OldFloorLowestFloor: fixed_t;
  OldFloorNextLowestFloor: fixed_t;
  OldFloorNextHighestFloor: fixed_t;
  OldFloorLowestCeiling: fixed_t;
  /// <summary>The model sector of lowerAndChange (nil: none)</summary>
  OldFloorModelSector: Psector_t;
  /// <summary>The lines of the sector: two sided or not, and the lower textures of their two sides</summary>
  OldFloorTwoSided: array[0..OLD_FLOOR_SIDES - 1] of Boolean;
  OldFloorSides: array[0..OLD_FLOOR_SIDES - 1, 0..1] of side_t;
  /// <summary>The heights of the textures</summary>
  textureheight: array[0..7] of fixed_t;

/// <summary>The case of EV_DoFloor of Doom on a new floor (kind set, crush false)</summary>
procedure OldDoomSpawnFloor(AFloor: Pfloormove_t; ASec: Psector_t; ALine: Pline_t; AFloortype: floor_e);
/// <summary>The case of EV_DoFloor of Strife on a new floor (kind set, crush false)</summary>
procedure OldStrifeSpawnFloor(AFloor: Pfloormove_t; ASec: Psector_t; ALine: Pline_t; AFloortype: floor_e);
/// <summary>What T_MoveFloor of Doom and of Strife does to the sector of a floor that arrived</summary>
procedure OldFloorArrival(AFloor: Pfloormove_t);
/// <summary>The values of EV_BuildStairs of Doom: first and next are two zeroed floors</summary>
procedure OldDoomStairs(AType: stair_e; AFirst, ANext: Pfloormove_t; out ASpeed, AStairsize: fixed_t);
/// <summary>The values of EV_BuildStairs of Strife: first and next are two zeroed floors</summary>
procedure OldStrifeStairs(AType: stair_e; AFirst, ANext: Pfloormove_t; out ASpeed, AStairsize: fixed_t);

implementation

uses
  DelphiDoom.MathCore.FixedMath;

var
  sectors: Psector_t = nil;

function G_PlayingEngineVersion: Integer;
begin
  Result := OldFloorEngineVersion;
end;

function FixedInt(const AX: integer): integer;
begin
  Result := TFixedMath.ToInteger(AX);
end;

function P_FindHighestFloorSurrounding(ASec: Psector_t): fixed_t;
begin
  Result := OldFloorHighestFloor;
end;

function P_FindLowestFloorSurrounding(ASec: Psector_t): fixed_t;
begin
  Result := OldFloorLowestFloor;
end;

function P_FindNextLowestFloor(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t;
begin
  Result := OldFloorNextLowestFloor;
end;

function P_FindNextHighestFloor(ASec: Psector_t; ACurrentheight: integer): fixed_t;
begin
  Result := OldFloorNextHighestFloor;
end;

function P_FindLowestCeilingSurrounding(ASec: Psector_t): fixed_t;
begin
  Result := OldFloorLowestCeiling;
end;

function P_FindModelFloorSector(AFloordestheight: fixed_t; ASecnum: integer): Psector_t;
begin
  Result := OldFloorModelSector;
end;

function pDiff(const AP1, AP2: Pointer; const ASize: Integer): Integer;
begin
  Result := 0;
end;

function twoSided(ASector: integer; ALine: integer): boolean;
begin
  Result := OldFloorTwoSided[ALine];
end;

function getSide(ACurrentSector: integer; ALine: integer; ASide: integer): Pside_t;
begin
  Result := @OldFloorSides[ALine, ASide];
end;
procedure OldDoomSpawnFloor(AFloor: Pfloormove_t; ASec: Psector_t; ALine: Pline_t; AFloortype: floor_e);
var
  LI: integer;
  LMinsize: integer;
  LSide: Pside_t;
  LSecnum: integer;
begin
  LSecnum := 0;
    case AFloortype of
      lowerFloor:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindHighestFloorSurrounding(ASec);
        end;
      //jff 02/03/30 support lowering floor by 24 absolute
      lowerFloor24:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 24 * FRACUNIT;
        end;
      //jff 02/03/30 support lowering floor by 32 absolute (fast)
      lowerFloor32Turbo:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := AFloor.sector.floorheight + 32 * FRACUNIT;
        end;
      lowerFloorToLowest:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindLowestFloorSurrounding(ASec);
        end;
      //jff 02/03/30 support lowering floor to next lowest floor
      lowerFloorToNearest:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindNextLowestFloor(ASec, AFloor.sector.floorheight);
        end;
      turboLower:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := P_FindHighestFloorSurrounding(ASec);
          if AFloor.floordestheight <> ASec.floorheight then
            AFloor.floordestheight := AFloor.floordestheight + 8 * FRACUNIT;
        end;
      raiseFloorCrush,
      raiseFloor:
        begin
          if AFloortype = raiseFloorCrush then
            AFloor.crush := true;
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindLowestCeilingSurrounding(ASec);
          if AFloor.floordestheight > ASec.ceilingheight then
            AFloor.floordestheight := ASec.ceilingheight;
          if AFloortype = raiseFloorCrush then // if floor.crush then
            AFloor.floordestheight := AFloor.floordestheight - 8 * FRACUNIT;
        end;
      raiseFloorTurbo:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := P_FindNextHighestFloor(ASec, ASec.floorheight);
        end;
      raiseFloorToNearest:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindNextHighestFloor(ASec, ASec.floorheight);
        end;
      raiseFloor24:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 24 * FRACUNIT;
        end;
      // jff 2/03/30 support straight raise by 32 (fast)
      raiseFloor32Turbo:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := AFloor.sector.floorheight + 32 * FRACUNIT;
        end;
      raiseFloor512:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 512 * FRACUNIT;
        end;
      raiseFloor24AndChange:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 24 * FRACUNIT;
          ASec.floorpic := ALine.frontsector.floorpic;
          ASec.special := ALine.frontsector.special;
          //jff 3/14/98 transfer both old and new special
          ASec.oldspecial := ALine.frontsector.oldspecial;
        end;
      raiseToTexture:
        begin
          if G_PlayingEngineVersion > VERSION115 then
            LMinsize := 32000 * FRACUNIT // Don't overflow
          else
            LMinsize := MAXINT;
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          for LI := 0 to ASec.linecount - 1 do
          begin
            if twoSided(LSecnum, LI) then
            begin
              LSide := getSide(LSecnum, LI, 0);
              if LSide.bottomtexture >= 0 then
                if textureheight[LSide.bottomtexture] < LMinsize then
                  LMinsize := textureheight[LSide.bottomtexture];
              LSide := getSide(LSecnum, LI, 1);
              if LSide.bottomtexture >= 0 then
                if textureheight[LSide.bottomtexture] < LMinsize then
                  LMinsize := textureheight[LSide.bottomtexture];
            end;
          end;
          if G_PlayingEngineVersion <= VERSION115 then
            AFloor.floordestheight := AFloor.sector.floorheight + LMinsize
          else
          begin
            AFloor.floordestheight := FixedInt(AFloor.sector.floorheight) + FixedInt(LMinsize);
            if AFloor.floordestheight > 32000 then
              AFloor.floordestheight := 32000 * FRACUNIT
            else
              AFloor.floordestheight := AFloor.floordestheight * FRACUNIT;
          end;
        end;
      lowerAndChange:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindLowestFloorSurrounding(ASec);
          AFloor.texture := ASec.floorpic;

          // jff 1/24/98 make sure floor.newspecial gets initialized
          // in no surrounding sector is at floordestheight
          // -. should not affect compatibility <--
          AFloor.newspecial := ASec.special;
          //jff 3/14/98 transfer both old and new special
          AFloor.oldspecial := ASec.oldspecial;

          //jff 5/23/98 use model subroutine to unify fixes and handling
          ASec := P_FindModelFloorSector(AFloor.floordestheight, pDiff(ASec, sectors, SizeOf(sector_t)));
          if Assigned(ASec) then
          begin
            AFloor.texture := ASec.floorpic;
            AFloor.newspecial := ASec.special;
            //jff 3/14/98 transfer both old and new special
            AFloor.oldspecial := ASec.oldspecial;
          end;
        end;
    end;
end;

procedure OldStrifeSpawnFloor(AFloor: Pfloormove_t; ASec: Psector_t; ALine: Pline_t; AFloortype: floor_e);
var
  LI: integer;
  LMinsize: integer;
  LSide: Pside_t;
  LSecnum: integer;
begin
  LSecnum := 0;
    case AFloortype of
      lowerFloor:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindHighestFloorSurrounding(ASec);
        end;
      //jff 02/03/30 support lowering floor by 24 absolute
      lowerFloor24:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 24 * FRACUNIT;
        end;
      //jff 02/03/30 support lowering floor by 32 absolute (fast)
      lowerFloor32Turbo:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := AFloor.sector.floorheight + 32 * FRACUNIT;
        end;
      lowerFloorToLowest:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindLowestFloorSurrounding(ASec);
        end;
      //jff 02/03/30 support lowering floor to next lowest floor
      lowerFloorToNearest:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindNextLowestFloor(ASec, AFloor.sector.floorheight);
        end;
      turboLower:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := P_FindHighestFloorSurrounding(ASec);
        end;
      raiseFloorCrush,
      raiseFloor:
        begin
          if AFloortype = raiseFloorCrush then
            AFloor.crush := true;
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindLowestCeilingSurrounding(ASec);
          if AFloor.floordestheight > ASec.ceilingheight then
            AFloor.floordestheight := ASec.ceilingheight;
          if AFloortype = raiseFloorCrush then // if floor.crush then
            AFloor.floordestheight := AFloor.floordestheight - 8 * FRACUNIT;
        end;
      raiseFloorTurbo:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := P_FindNextHighestFloor(ASec, ASec.floorheight);
        end;
      raiseFloorToNearest:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindNextHighestFloor(ASec, ASec.floorheight);
        end;
      raiseFloor64:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 64 * FRACUNIT;
        end;
      raiseFloor24:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 24 * FRACUNIT;
        end;
      // jff 2/03/30 support straight raise by 32 (fast)
      raiseFloor32Turbo:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED * 4;
          AFloor.floordestheight := AFloor.sector.floorheight + 32 * FRACUNIT;
        end;
      raiseFloor512:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 512 * FRACUNIT;
        end;
      raiseFloor24AndChange:
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 24 * FRACUNIT;
          ASec.floorpic := ALine.frontsector.floorpic;
          ASec.special := ALine.frontsector.special;
          //jff 3/14/98 transfer both old and new special
          ASec.oldspecial := ALine.frontsector.oldspecial;
        end;
      raiseFloor512AndChange: // [STRIFE] New floor type
        begin
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := AFloor.sector.floorheight + 512 * FRACUNIT;
          ASec.floorpic := ALine.frontsector.floorpic;
          ASec.special := ALine.frontsector.special;
        end;
      raiseToTexture:
        begin
          LMinsize := 32000 * FRACUNIT; // Don't overflow
          AFloor.direction := 1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          for LI := 0 to ASec.linecount - 1 do
          begin
            if twoSided(LSecnum, LI) then
            begin
              LSide := getSide(LSecnum, LI, 0);
              if LSide.bottomtexture >= 0 then
                if textureheight[LSide.bottomtexture] < LMinsize then
                  LMinsize := textureheight[LSide.bottomtexture];
              LSide := getSide(LSecnum, LI, 1);
              if LSide.bottomtexture >= 0 then
                if textureheight[LSide.bottomtexture] < LMinsize then
                  LMinsize := textureheight[LSide.bottomtexture];
            end;
          end;
          AFloor.floordestheight := FixedInt(AFloor.sector.floorheight) + FixedInt(LMinsize);
          if AFloor.floordestheight > 32000 then
            AFloor.floordestheight := 32000 * FRACUNIT
          else
            AFloor.floordestheight := AFloor.floordestheight * FRACUNIT;
        end;
      lowerAndChange:
        begin
          AFloor.direction := -1;
          AFloor.sector := ASec;
          AFloor.speed := FLOORSPEED;
          AFloor.floordestheight := P_FindLowestFloorSurrounding(ASec);
          AFloor.texture := ASec.floorpic;

          // jff 1/24/98 make sure floor.newspecial gets initialized
          // in no surrounding sector is at floordestheight
          // -. should not affect compatibility <--
          AFloor.newspecial := ASec.special;
          //jff 3/14/98 transfer both old and new special
          AFloor.oldspecial := ASec.oldspecial;

          //jff 5/23/98 use model subroutine to unify fixes and handling
          ASec := P_FindModelFloorSector(AFloor.floordestheight, pDiff(ASec, sectors, SizeOf(sector_t)));
          if Assigned(ASec) then
          begin
            AFloor.texture := ASec.floorpic;
            AFloor.newspecial := ASec.special;
            //jff 3/14/98 transfer both old and new special
            AFloor.oldspecial := ASec.oldspecial;
          end;
        end;
    end;
end;

procedure OldFloorArrival(AFloor: Pfloormove_t);
begin
    if AFloor.direction = 1 then
    begin
      case AFloor._type of
        donutRaise:
          begin
            AFloor.sector.special := AFloor.newspecial;
            AFloor.sector.floorpic := AFloor.texture;
          end;
        genFloorChgT,
        genFloorChg0,
        genFloorChg:
          begin
            if AFloor._type <> genFloorChg then
            begin
              AFloor.sector.special := AFloor.newspecial;
              //jff add to fix bug in special transfers from changes
              AFloor.sector.oldspecial := AFloor.oldspecial;
            end;
            //fall thru
            AFloor.sector.floorpic := AFloor.texture;
          end;
      end;
    end
    else if AFloor.direction = -1 then
    begin
      case AFloor._type of
        lowerAndChange:
          begin
            AFloor.sector.special := AFloor.newspecial;
            AFloor.sector.floorpic := AFloor.texture;
          end;
        genFloorChgT,
        genFloorChg0,
        genFloorChg:
          begin
            if AFloor._type <> genFloorChg then
            begin
              AFloor.sector.special := AFloor.newspecial;
              //jff add to fix bug in special transfers from changes
              AFloor.sector.oldspecial := AFloor.oldspecial;
            end;
            //fall thru
            AFloor.sector.floorpic := AFloor.texture;
          end;
      end;
    end;

end;

procedure OldDoomStairs(AType: stair_e; AFirst, ANext: Pfloormove_t; out ASpeed, AStairsize: fixed_t);
var
  LFloor: Pfloormove_t;
begin
  LFloor := AFirst;
    LFloor.direction := 1;
    LFloor._type := buildStair;
    case AType of
      build8:
        begin
          ASpeed := FLOORSPEED div 4;
          AStairsize := 8 * FRACUNIT;
          if G_PlayingEngineVersion > VERSION115 then
            LFloor.crush := false;
        end;
      turbo16:
        begin
          ASpeed := FLOORSPEED * 4;
          AStairsize := 16 * FRACUNIT;
          if G_PlayingEngineVersion > VERSION115 then
            LFloor.crush := true;
        end;
      else
      begin
        ASpeed := 0;
        AStairsize := 0;
      end;
    end;
    LFloor.speed := ASpeed;

  LFloor := ANext;
        LFloor.direction := 1;
        LFloor.speed := ASpeed;
        LFloor._type := buildStair;
        if G_PlayingEngineVersion > VERSION115 then
          LFloor.crush := AType <> build8;
end;

procedure OldStrifeStairs(AType: stair_e; AFirst, ANext: Pfloormove_t; out ASpeed, AStairsize: fixed_t);
var
  LFloor: Pfloormove_t;
  LDirection: integer;
begin
  case AType of
    build8:
      begin
        ASpeed := FLOORSPEED div 4;
        AStairsize := 8 * FRACUNIT;
        LDirection := 1;
      end;
    turbo16:
      begin
        ASpeed := FLOORSPEED * 4;
        AStairsize := 16 * FRACUNIT;
        LDirection := 1;
      end;
    buildDown16: // [STRIFE] New stair type
      begin
        ASpeed := FLOORSPEED;
        AStairsize := -16 * FRACUNIT;
        LDirection := -1;
      end;
  else
    begin
      ASpeed := 0;
      AStairsize := 0;
      LDirection := 0;
    end;
  end;

  LFloor := AFirst;
    LFloor.direction := LDirection;
    LFloor.speed := ASpeed;

  LFloor := ANext;
        LFloor.direction := LDirection;
        LFloor.speed := ASpeed;
        LFloor._type := buildStair;
        LFloor.crush := AType <> build8;
end;

end.
