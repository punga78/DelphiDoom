//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//  Copyright (C) 2005 Simon Howard (Strife)
//  Copyright (C) 2010 James Haley, Samuel Villarreal (Strife)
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
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Silent teleportation (by Lee Killough): EV_SilentTeleport and
//  EV_SilentLineTeleport. They were the same text in the p_telept of Doom and of
//  Strife (Heretic has no silent teleporters; EV_Teleport differs in each game
//  and stays in the p_telept of the game).
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit DelphiDoom.Engine.World.SilentTeleport;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSilentTeleportRoutines = class sealed
  public
    /// <summary>Teleports without fog to a tagged teleport destination</summary>
    class function EV_SilentTeleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t): integer; static;
    /// <summary>Teleports without fog from line to line</summary>
    class function EV_SilentLineTeleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t; AReverse: boolean): integer; static;
  end;

implementation

uses
  d_delphi,
  d_think,
  d_player,
  info_h,
  g_game,
  p_setup,
  p_tick,
  p_mobj,
  p_map,
  DelphiDoom.Engine.World.SectorSearch,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_user,
  r_main,
  tables,
  DelphiDoom.Thinkers.Teleport.Geometry,
  DelphiDoom.Thinkers.Teleport.LineExit,
  DelphiDoom.Engine.Teleport.LineSide;

//==============================================================================
// EV_SilentTeleport
//
// Silent TELEPORTATION, by Lee Killough
// Primarily for rooms-over-rooms etc.
//
//==============================================================================
class function TSilentTeleportRoutines.EV_SilentTeleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t): integer;
var
  LI: integer;
  LM: Pmobj_t;
  LTh: Pthinker_t;
  LZ: fixed_t;
  LS: fixed_t;
  LC: fixed_t;
  LMomx: fixed_t;
  LMomy: fixed_t;
  LAngle: angle_t;
  LPlayer: Pplayer_t;
  LDeltaviewheight: fixed_t;
begin

  // don't teleport missiles
  // Don't teleport if hit back of line,
  // so you can get out of teleporter.

  if (ASide <> 0) or (AThing.flags and MF_MISSILE <> 0) then
  begin
    result := 0;
    exit;
  end;

  LI := -1;
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LI) >= 0 do
  begin
    LTh := TTickState.ThinkerCap.next;
    while LTh <> @TTickState.ThinkerCap do
    begin
      LM := Pmobj_t(LTh);
      if (@LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker) and
         (LM._type = Ord(MT_TELEPORTMAN)) and
         (TDelphiRoutines.pDiff(Psubsector_t(LM.subsector).sector, TSetupBaseRoutines.sectors, SizeOf(sector_t)) = LI) then
        begin
          // Height of thing above ground, in of mid-air teleports:
          LZ := AThing.z - AThing.floorz;

          // Get the angle between the exit thing and source linedef.
          // Rotate 90 degrees, so that walking perpendicularly across
          // teleporter linedef causes thing to exit in the direction
          // indicated by the exit thing.
          LAngle := TTeleportGeometry.SilentExitAngle(TRendererMain.R_PointToAngle2(0, 0, ALine.dx, ALine.dy), LM.angle);

          // Sine, cosine of angle adjustment
          LS := TTeleportGeometry.SineOf(LAngle);
          LC := TTeleportGeometry.CosineOf(LAngle);

          // Momentum of thing crossing teleporter linedef
          LMomx := AThing.momx;
          LMomy := AThing.momy;

          // Whether this is a player, and if so, a pointer to its player_t
          LPlayer := AThing.player;

          // Attempt to teleport, aborting if blocked
          if not TMapBaseRoutines.P_TeleportMove(AThing, LM.x, LM.y) then
          begin
            result := 0;
            exit;
          end;

          // Rotate thing according to difference in angles
          AThing.angle := AThing.angle + LAngle;

          // Adjust z position to be same height above ground as before
          AThing.z := LZ + AThing.floorz;

          // Rotate thing's momentum to come out of exit just like it entered
          AThing.momx := TTeleportGeometry.RotatedMomentumX(LMomx, LMomy, LS, LC);
          AThing.momy := TTeleportGeometry.RotatedMomentumY(LMomx, LMomy, LS, LC);

          // Adjust player's view, in there has been a height change
          // Voodoo dolls are excluded by making sure player.mo = thing.
          if Assigned(LPlayer) then
            if LPlayer.mo = AThing then
            begin
              // Save the current deltaviewheight, used in stepping
              LDeltaviewheight := LPlayer.deltaviewheight;

              // Clear deltaviewheight, since we don't want any changes
              LPlayer.deltaviewheight := 0;

              // Set player's view according to the newly set parameters
              TPlayerThinkRoutines.P_CalcHeight(LPlayer);

              // Reset the delta to have the same dynamics as before
              LPlayer.deltaviewheight := LDeltaviewheight;
            end;
          result := 1;
          exit;
        end;
        LTh := LTh.next;
      end;
  end;
  result := 0;
end;

//
// Silent linedef-based TELEPORTATION, by Lee Killough
// Primarily for rooms-over-rooms etc.
// This is the complete player-preserving kind of teleporter.
// It has advantages over the teleporter with thing exits.
//

// (the maximum fixed_t units to move object to avoid hiccups is
// TELEPORT_FUDGE_FACTOR of TTeleportLineExit)

//==============================================================================
//
// EV_SilentLineTeleport
//
//==============================================================================
class function TSilentTeleportRoutines.EV_SilentLineTeleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t; AReverse: boolean): integer;
var
  LI: integer;
  LL: Pline_t;
  LAngle: angle_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LS: fixed_t;
  LC: fixed_t;
  LLineinput: TTeleportLineInput;
  LLineoutput: TTeleportLineOutput;
  LPlayer: Pplayer_t;
  LStepdown: boolean;
  LDeltaviewheight: fixed_t;
begin
  if (ASide <> 0) or (AThing.flags and MF_MISSILE <> 0) then
  begin
    result := 0;
    exit;
  end;

  LI := -1;
  while TSectorSearchRoutines.P_FindLineFromLineTag2(ALine, LI) >= 0 do
  begin
    LL := @TSetupBaseRoutines.lines[LI];
    if (LL <> ALine) and (Assigned(LL.backsector)) then
    begin
      // Whether this is a player, and if so, a pointer to its player_t.
      // Voodoo dolls are excluded by making sure thing.player.mo==thing.
      LPlayer := nil;
      if Assigned(AThing.player) then
        if Pplayer_t(AThing.player).mo = AThing then
          LPlayer := AThing.player;

      // Whether walking towards first side of exit linedef steps down
      LStepdown := LL.frontsector.floorheight < LL.backsector.floorheight;

      // Height of thing above ground
      LZ := AThing.z - AThing.floorz;

      // The exit position and the rotation (TTeleportLineExit, IdTech1\Thinkers): the position of
      // the thing along the source linedef, the angle between the two linedefs (180 degrees more,
      // or the position flipped across the exit linedef, if reversed), the interpolated position
      // across the exit linedef and the sine and cosine of the angle. The position is moved
      // by at most FUDGEFACTOR units until it is on the correct side of the exit linedef:
      // the side is 1 for a reversed teleporter or a player that steps down, 0 otherwise.
      LLineinput.SourceDx := ALine.dx;
      LLineinput.SourceDy := ALine.dy;
      LLineinput.SourceStartX := ALine.v1.x;
      LLineinput.SourceStartY := ALine.v1.y;
      LLineinput.SourceAngle := TRendererMain.R_PointToAngle2(0, 0, ALine.dx, ALine.dy);
      LLineinput.ExitDx := LL.dx;
      LLineinput.ExitDy := LL.dy;
      LLineinput.ExitEndX := LL.v2.x;
      LLineinput.ExitEndY := LL.v2.y;
      LLineinput.ExitAngle := TRendererMain.R_PointToAngle2(0, 0, LL.dx, LL.dy);
      LLineinput.ThingX := AThing.x;
      LLineinput.ThingY := AThing.y;
      LLineinput.Reverse := AReverse;
      LLineinput.ThingIsPlayer := Assigned(LPlayer);
      LLineinput.StepDown := LStepdown;
      TTeleportLineExit.Compute(LLineinput, TEngineTeleportLineSide.Create(LL), LLineoutput);
      LX := LLineoutput.X;
      LY := LLineoutput.Y;
      LAngle := LLineoutput.Angle;
      LS := LLineoutput.Sine;
      LC := LLineoutput.Cosine;

      // Attempt to teleport, aborting if blocked
      if not TMapBaseRoutines.P_TeleportMove(AThing, LX, LY) then
      begin
        result := 0;
        exit;
      end;

      // Adjust z position to be same height above ground as before.
      // Ground level at the exit is measured as the higher of the
      // two floor heights at the exit linedef.
      AThing.z := LZ + TSetupBaseRoutines.sides[LL.sidenum[TDelphiRoutines.intval(LStepdown)]].sector.floorheight;

      // Rotate thing's orientation according to difference in linedef angles
      AThing.angle := AThing.angle + LAngle;

      // Momentum of thing crossing teleporter linedef
      LX := AThing.momx;
      LY := AThing.momy;

      // Rotate thing's momentum to come out of exit just like it entered
      AThing.momx := TTeleportGeometry.RotatedMomentumX(LX, LY, LS, LC);
      AThing.momy := TTeleportGeometry.RotatedMomentumY(LX, LY, LS, LC);

      // Adjust a player's view, in there has been a height change
      if Assigned(LPlayer) then
      begin
        // Save the current deltaviewheight, used in stepping
        LDeltaviewheight := LPlayer.deltaviewheight;

        // Clear deltaviewheight, since we don't want any changes now
        LPlayer.deltaviewheight := 0;

        // Set player's view according to the newly set parameters
        TPlayerThinkRoutines.P_CalcHeight(LPlayer);

        // Reset the delta to have the same dynamics as before
        LPlayer.deltaviewheight := LDeltaviewheight;
      end;

      result := 1;
      exit;
    end;
  end;
  result := 0;
end;

end.
