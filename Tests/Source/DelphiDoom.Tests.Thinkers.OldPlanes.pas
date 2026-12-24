{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the planes as the old code      }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldPlanes;

// The statements of the functions are the ones of T_MovePlane (Doom, Heretic and Strife p_floor.pas),
// of TH_MovePlane and TH_FloorWaggle (udmf_floor.pas) before the library, copied as they were. Only
// what they call is replaced: the sector is a record with the same field names, P_ChangeSector and
// P_DynamicSlope go to a fake host and G_PlayingEngineVersion is a variable of the test. The tests
// run the old and the new code side by side on the same sectors
{$Q-}
{$R-}

interface

uses
  DelphiDoom.Thinkers.Plane.Intf;

type
  fixed_t = Integer;

  sector_t = record
    floorheight: fixed_t;
    ceilingheight: fixed_t;
  end;
  Psector_t = ^sector_t;

  result_e = (
    ok,
    crushed,
    pastdest,
    RES_OK,
    RES_CRUSHED,
    RES_PASTDEST
  );

  /// <summary>floorWaggle_t of the old code, with the sector of the test</summary>
  TOldWaggle = record
    sector: Psector_t;
    originalHeight: fixed_t;
    accumulator: fixed_t;
    accDelta: fixed_t;
    targetScale: fixed_t;
    scale: fixed_t;
    scaleDelta: fixed_t;
    ticker: Integer;
    state: Integer;
    /// <summary>Set where the old code removes the thinker (and frees the sector)</summary>
    removed: Boolean;
  end;
  POldWaggle = ^TOldWaggle;

const
  VERSION115 = 115;
  WGLSTATE_EXPAND = 1;
  WGLSTATE_STABLE = 2;
  WGLSTATE_REDUCE = 3;

var
  /// <summary>What the old code asks (P_ChangeSector, P_DynamicSlope): set by the test before a call</summary>
  OldPlaneHost: IPlaneSectorHost;
  /// <summary>What G_PlayingEngineVersion gives</summary>
  OldEngineVersion: Integer = 207;
  /// <summary>The bobbing table of the old waggle (FloatBobOffsets): set by the test</summary>
  OldBobOffsets: array[0..63] of Integer;

function OldDoomMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
function OldHereticMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
function OldStrifeMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
function OldUdmfMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADir: integer): result_e;
procedure OldFloorWaggle(AWaggle: POldWaggle);

implementation

uses
  DelphiDoom.MathCore.FixedMath;

const
  FRACBITS = 16;

function P_ChangeSector(ASector: Psector_t; ACrunch: boolean): boolean;
begin
  Result := OldPlaneHost.ChangeSector(ASector, ACrunch);
end;

procedure P_DynamicSlope(const ASec: Psector_t);
begin
  OldPlaneHost.PlaneMoved(ASec);
end;

function G_PlayingEngineVersion: Integer;
begin
  Result := OldEngineVersion;
end;

function FixedMul(const AA, AB: fixed_t): fixed_t;
begin
  Result := TFixedMath.Mul(AA, AB);
end;

function _SHR(const AX: integer; const ABits: integer): integer;
begin
  Result := TFixedMath.ShiftRight(AX, ABits);
end;


// from T_MovePlane (old_doom.txt)
function OldDoomMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
var
  LLastpos: fixed_t;
  LFlag: boolean;
begin
  case AFloorOrCeiling of
    0:
      begin
        // FLOOR
        if ADirection = -1 then
        begin
        // DOWN
          if ASector.floorheight - ASpeed < ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := pastdest;
            exit;
          end
          else
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end;
          end;
        end
        else if ADirection = 1 then
        begin
        // UP
          if (G_PlayingEngineVersion > VERSION115) and (ADest > ASector.ceilingheight) then
            ADest := ASector.ceilingheight;

          if ASector.floorheight + ASpeed > ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := pastdest;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight + ASpeed;
            LFlag := P_ChangeSector(ASector, ACrush);
            if LFlag then
            begin
              if G_PlayingEngineVersion <= VERSION115 then
                if ACrush then
                begin
                  result := crushed;
                  exit;
                end;
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end
          end;
        end;
      end;
    1:
      begin
      // CEILING
        if ADirection = -1 then
        begin
        // DOWN
          if (G_PlayingEngineVersion > VERSION115) and (ADest < ASector.floorheight) then
            ADest := ASector.floorheight;

          if ASector.ceilingheight - ASpeed < ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := pastdest;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ASector.ceilingheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              if ACrush then
              begin
                result := crushed;
                exit;
              end;
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end;
          end;
        end
        else if ADirection = 1 then
        begin
        // UP
          if ASector.ceilingheight + ASpeed > ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := pastdest;
            exit;
          end
          else
          begin
            ASector.ceilingheight := ASector.ceilingheight + ASpeed;
            P_ChangeSector(ASector, ACrush);
          end;
        end;
      end;
  end;
  P_DynamicSlope(ASector); // JVAL: Slopes
  result := ok;
end;

// from T_MovePlane (old_heretic.txt)
function OldHereticMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
var
  LLastpos: fixed_t;
begin
  case AFloorOrCeiling of
    0:
      begin
        // FLOOR
        if ADirection = -1 then
        begin
        // DOWN
          if ASector.floorheight - ASpeed < ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := pastdest;
            exit;
          end
          else
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end;
          end;
        end
        else if ADirection = 1 then
        begin
        // UP
          if ASector.floorheight + ASpeed > ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := pastdest;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight + ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              if ACrush then
              begin
                result := crushed;
                exit;
              end;
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end
          end;
        end;
      end;
    1:
      begin
      // CEILING
        if ADirection = -1 then
        begin
        // DOWN
          if ASector.ceilingheight - ASpeed < ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := pastdest;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ASector.ceilingheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              if ACrush then
              begin
                result := crushed;
                exit;
              end;
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end;
          end;
        end
        else if ADirection = 1 then
        begin
        // UP
          if ASector.ceilingheight + ASpeed > ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := pastdest;
            exit;
          end
          else
          begin
//            lastpos := sector.ceilingheight;
            ASector.ceilingheight := ASector.ceilingheight + ASpeed;
            P_ChangeSector(ASector, ACrush);
// UNUSED
//#if 0
//    if (flag == true)
//    {
//        sector->ceilingheight = lastpos;
//        P_ChangeSector(sector,crush);
//        return crushed;
//    }
//#endif
          end;
        end;
      end;
  end;
  P_DynamicSlope(ASector); // JVAL: Slopes
  result := ok;
end;

// from T_MovePlane (old_strife.txt)
function OldStrifeMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
var
  LLastpos: fixed_t;
  LFlag: boolean;
begin
  case AFloorOrCeiling of
    0:
      begin
        // FLOOR
        if ADirection = -1 then
        begin
        // DOWN
          if ASector.floorheight - ASpeed < ADest then
          begin
            //lastpos := sector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
            {  sector.floorheight := lastpos;
              P_ChangeSector(sector, crush); }
            //return crushed;
            end;
            result := pastdest;
            exit;
          end
          else
          begin
            //lastpos := sector.floorheight;
            ASector.floorheight := ASector.floorheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
{              sector.floorheight := lastpos;
              P_ChangeSector(sector, crush);
              result := crushed;
              exit;  }
            end;
          end;
        end
        else if ADirection = 1 then
        begin
        // UP
          if ADest > ASector.ceilingheight then
            ADest := ASector.ceilingheight;

          if ASector.floorheight + ASpeed > ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := pastdest;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight + ASpeed;
            LFlag := P_ChangeSector(ASector, ACrush);
            if LFlag then
            begin
              if ACrush then
              begin
                result := crushed;
                exit;
              end;
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end
          end;
        end;
      end;
    1:
      begin
      // CEILING
        if ADirection = -1 then
        begin
        // DOWN
          if ADest < ASector.floorheight then
            ADest := ASector.floorheight;

          if ASector.ceilingheight - ASpeed < ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := pastdest;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ASector.ceilingheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              if ACrush then
              begin
                result := crushed;
                exit;
              end;
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := crushed;
              exit;
            end;
          end;
        end
        else if ADirection = 1 then
        begin
        // UP
          if ASector.ceilingheight + ASpeed > ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := pastdest;
            exit;
          end
          else
          begin
            ASector.ceilingheight := ASector.ceilingheight + ASpeed;
            P_ChangeSector(ASector, ACrush);
          end;
        end;
      end;
  end;
  P_DynamicSlope(ASector); // JVAL: Slopes
  result := ok;
end;

// from TH_MovePlane (old_udmf.txt)
function OldUdmfMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADir: integer): result_e;
var
  LLastpos: fixed_t;
begin
  case AFloorOrCeiling of
    0:
      begin
        // FLOOR
        if ADir = -1 then
        begin
        // DOWN
          if ASector.floorheight - ASpeed < ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := RES_PASTDEST;
            exit;
          end
          else
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := RES_CRUSHED;
              exit;
            end;
          end;
        end
        else if ADir = 1 then
        begin
        // UP
          if ASector.floorheight + ASpeed > ADest then
          begin
            LLastpos := ASector.floorheight;
            ASector.floorheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := RES_PASTDEST;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.floorheight;
            ASector.floorheight := ASector.floorheight + ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.floorheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := RES_CRUSHED;
              exit;
            end
          end;
        end;
      end;
    1:
      begin
      // CEILING
        if ADir = -1 then
        begin
        // DOWN
          if ASector.ceilingheight - ASpeed < ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            end;
            result := RES_PASTDEST;
            exit;
          end
          else
          begin
          // COULD GET CRUSHED
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ASector.ceilingheight - ASpeed;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
              result := RES_CRUSHED;
              exit;
            end;
          end;
        end
        else if ADir = 1 then
        begin
        // UP
          if ASector.ceilingheight + ASpeed > ADest then
          begin
            LLastpos := ASector.ceilingheight;
            ASector.ceilingheight := ADest;
            if P_ChangeSector(ASector, ACrush) then
            begin
              ASector.ceilingheight := LLastpos;
              P_ChangeSector(ASector, ACrush);
            //return crushed;
            end;
            result := RES_PASTDEST;
            exit;
          end
          else
          begin
            ASector.ceilingheight := ASector.ceilingheight + ASpeed;
            P_ChangeSector(ASector, ACrush);
          end;
        end;
      end;
  end;
  P_DynamicSlope(ASector); // JVAL: Slopes
  result := RES_OK;
end;

// TH_FloorWaggle of udmf_floor.pas: the body is the old one; what it called after the end of
// the waggle (the specialdata of the sector, P_TagFinished, P_RemoveThinker) is the flag "removed"
procedure OldFloorWaggle(AWaggle: POldWaggle);
const
  FloatBobOffsetsMask = 63;
begin
  case AWaggle.state of
    WGLSTATE_EXPAND:
      begin
        AWaggle.scale := AWaggle.scale + AWaggle.scaleDelta;
        if AWaggle.scale >= AWaggle.targetScale then
        begin
          AWaggle.scale := AWaggle.targetScale;
          AWaggle.state := WGLSTATE_STABLE;
        end;
      end;
    WGLSTATE_REDUCE:
      begin
        AWaggle.scale := AWaggle.scale - AWaggle.scaleDelta;
        if AWaggle.scale <= 0 then
        begin // Remove
          AWaggle.sector.floorheight := AWaggle.originalHeight;
          P_ChangeSector(AWaggle.sector, true);
          AWaggle.removed := true;
          exit;
        end;
      end;
    WGLSTATE_STABLE:
      begin
        if AWaggle.ticker <> -1 then
        begin
          dec(AWaggle.ticker); // JVAL SOS
          if AWaggle.ticker <> 0 then
            AWaggle.state := WGLSTATE_REDUCE;
        end;
      end;
  end;

  AWaggle.accumulator := AWaggle.accumulator + AWaggle.accDelta;
  AWaggle.sector.floorheight := AWaggle.originalHeight +
    FixedMul(OldBobOffsets[_SHR(AWaggle.accumulator, FRACBITS) and FloatBobOffsetsMask], AWaggle.scale);
  P_ChangeSector(AWaggle.sector, true);
end;

end.
