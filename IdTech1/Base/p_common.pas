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
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit p_common;

interface

uses
  DelphiDoom.Engine.Console.Intf,
  d_player,
  m_fixed,
  tables,
  info_h,
  p_pspr_h,
  p_mobj_h;

const
  CSP_AT_LEAST = 1;
  CSP_AT_MOST = 2;

const
  FLOATBOBSIZE = 64;
  FLOATBOBMASK = FLOATBOBSIZE - 1;

  FloatBobOffsets: array[0..FLOATBOBSIZE - 1] of fixed_t = (
         0,  51389, 102283, 152192,
    200636, 247147, 291278, 332604,
    370727, 405280, 435929, 462380,
    484378, 501712, 514213, 521763,
    524287, 521763, 514213, 501712,
    484378, 462380, 435929, 405280,
    370727, 332604, 291278, 247147,
    200636, 152192, 102283,  51389,
        -1, -51390,-102284,-152193,
   -200637,-247148,-291279,-332605,
   -370728,-405281,-435930,-462381,
   -484380,-501713,-514215,-521764,
   -524288,-521764,-514214,-501713,
   -484379,-462381,-435930,-405280,
   -370728,-332605,-291279,-247148,
   -200637,-152193,-102284, -51389
  );

const
// Sector Flags
// Ladder
  SF_LADDER = 1;
// Slip while descenting if sloped
  SF_SLIPSLOPEDESCENT = 2;
// Can not jump in sector
  SF_NOJUMP = $4;
// Can not crouch in sector
  SF_NOCROUCH = $8;

// A_SpawnItemEx Flags
const
  SIXF_TRANSFERTRANSLATION = 1;
  SIXF_ABSOLUTEPOSITION = 2;
  SIXF_ABSOLUTEANGLE = 4;
  SIXF_ABSOLUTEMOMENTUM = 8;
  SIXF_SETMASTER = 16;
  SIXF_NOCHECKPOSITION = 32;
  SIXF_TELEFRAG = 64;
  // 128 is used by Skulltag!
  SIXF_TRANSFERAMBUSHFLAG = 256;
  SIXF_TRANSFERPITCH = $200;
  SIXF_TRANSFERPOINTERS = $400;
  SIXF_USEBLOODCOLOR = $800;
  SIXF_CLEARCALLERTID = $1000;
  SIXF_MULTIPLYSPEED = $2000;
  SIXF_TRANSFERSCALE = $4000;
  SIXF_TRANSFERSPECIAL = $8000;
  SIXF_CLEARCALLERSPECIAL = $10000;
  SIXF_TRANSFERSTENCILCOL = $20000;
  SIXF_TRANSFERALPHA = $40000;
  SIXF_TRANSFERRENDERSTYLE = $80000;
  SIXF_SETTARGET = $100000;
  SIXF_SETTRACER = $200000;
  SIXF_NOPOINTERS = $400000;
  SIXF_ORIGINATOR = $800000;
  SIXF_TRANSFERSPRITEFRAME = $1000000;
  SIXF_TRANSFERROLL = $2000000;
  SIXF_ISTARGET = $4000000;
  SIXF_ISMASTER = $8000000;
  SIXF_ISTRACER = $10000000;
  SIXF_DROPPED = $20000000;

// A_CustomMissile
const
  CMF_AIMOFFSET = 1;
  CMF_AIMDIRECTION = 2;
  CMF_TRACKOWNER = 4;
  CMF_CHECKTARGETDEAD = 8;
  CMF_ABSOLUTEPITCH = 16;
  CMF_OFFSETPITCH = 32;
  CMF_SAVEPITCH = 64;
  CMF_ABSOLUTEANGLE = 128;

// P_DoRemoveThing
const
  RMVF_MISSILES = 0;
  RMVF_NOMONSTERS = 1;
  RMVF_MISC = 2;
  RMVF_EVERYTHING = 4;
  RMVF_EXFILTER = 8;
  RMVF_EXSPECIES = 16;
  RMVF_EITHER = 32;

const
  SPF_FORCECLAMP = 1; // players always clamp
  SPF_INTERPOLATE = 2;

const
  FTF_REMOVE = 1;
  FTF_CLAMP = 2;

// Flags for A_AlertMonsters
const
  AMF_TARGETEMITTER = 1;
  AMF_TARGETNONPLAYER = 2;
  AMF_EMITFROMTARGET = 4;

const
  xspeed: array[0..7] of fixed_t =
    (FRACUNIT, 47000, 0, -47000, -FRACUNIT, -47000, 0, 47000);

  yspeed: array[0..7] of fixed_t =
    (0, 47000, FRACUNIT, 47000, 0, -47000, -FRACUNIT, -47000);

//==============================================================================
//
// P_ConfigureConsole
// The console, given by the composition root
//
//==============================================================================
procedure P_ConfigureConsole(const AConsole: IEngineConsole);

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonStateBitActions = class sealed
  public
    //==============================================================================
    //
    // A_SetFrightened
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_FRIGHTENED in the actor's flags2_ex, which the monster AI uses to make the monster run away from
    ///   its target. Used as a state action in ACTORDEF/DECORATE states; the opposite is A_UnSetFrightened.
    /// </summary>
    class procedure A_SetFrightened(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFrightened
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_FRIGHTENED from the actor's flags2_ex, ending the frightened condition set by A_SetFrightened.
    /// </summary>
    class procedure A_UnSetFrightened(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetNoDamage
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_NODAMAGE in the actor's flags2_ex, making it ignore damage until A_UnSetNoDamage clears the
    ///   flag.
    /// </summary>
    class procedure A_SetNoDamage(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetNoDamage
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_NODAMAGE from the actor's flags2_ex so the actor can be damaged again.
    /// </summary>
    class procedure A_UnSetNoDamage(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Missile
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_MISSILE in the actor's flags, so it starts to behave as a projectile for collisions and damage.
    ///   Takes no parameters; the opposite is A_NoMissile.
    /// </summary>
    class procedure A_Missile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoMissile
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF_MISSILE from the actor's flags so it stops being treated as a projectile.
    /// </summary>
    class procedure A_NoMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Blocking
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_SOLID in the actor's flags so that it blocks movement again. Takes no parameters; same effect as
    ///   A_SetSolid.
    /// </summary>
    class procedure A_Blocking(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DoNotRunScripts
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_DONTRUNSCRIPTS in the actor's flags2_ex, so that line specials are no longer triggered by this
    ///   actor when it crosses, shoots or uses lines (the flag is tested in the line-crossing, shoot and use code).
    ///   Undone by A_DoRunScripts.
    /// </summary>
    class procedure A_DoNotRunScripts(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DoRunScripts
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_DONTRUNSCRIPTS from the actor's flags2_ex, so the actor can again trigger line specials when
    ///   it crosses, shoots or uses lines.
    /// </summary>
    class procedure A_DoRunScripts(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSolid
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_SOLID in the actor's flags so that other things can no longer walk through it.
    /// </summary>
    class procedure A_SetSolid(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetSolid
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF_SOLID from the actor's flags so that other things can walk through it.
    /// </summary>
    class procedure A_UnSetSolid(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloat
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_FLOAT in the actor's flags, making it a floating monster that moves freely in the vertical
    ///   direction.
    /// </summary>
    class procedure A_SetFloat(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloat
    //
    //==============================================================================
    /// <summary>
    ///   Clears both MF_FLOAT and MF_INFLOAT from the actor's flags, so it stops floating and falls under gravity.
    /// </summary>
    class procedure A_UnSetFloat(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetPushFactor
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's pushfactor (fixed point) to parameter 0 of the state, the multiplier applied when something
    ///   pushes the actor. Needs one parameter.
    /// </summary>
    class procedure A_SetPushFactor(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetGravity
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's gravity multiplier (fixed point) to parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloorBounce
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_FLOORBOUNCE in the actor's flags3_ex so it bounces when it hits a floor.
    /// </summary>
    class procedure A_SetFloorBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloorBounce
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_FLOORBOUNCE from the actor's flags3_ex.
    /// </summary>
    class procedure A_UnSetFloorBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetCeilingBounce
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_CEILINGBOUNCE in the actor's flags3_ex so it bounces when it hits a ceiling.
    /// </summary>
    class procedure A_SetCeilingBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetCeilingBounce
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_CEILINGBOUNCE from the actor's flags3_ex.
    /// </summary>
    class procedure A_UnSetCeilingBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWallBounce
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_WALLBOUNCE in the actor's flags3_ex so it bounces off walls.
    /// </summary>
    class procedure A_SetWallBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetWallBounce
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_WALLBOUNCE from the actor's flags3_ex.
    /// </summary>
    class procedure A_UnSetWallBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's mass to the integer in parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetMass(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the mass of the actor's target to the integer in parameter 0; does nothing without a target or
    ///   parameters.
    /// </summary>
    class procedure A_SetTargetMass(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTracerMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the mass of the actor's tracer to the integer in parameter 0; does nothing without a tracer or
    ///   parameters.
    /// </summary>
    class procedure A_SetTracerMass(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMasterMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the mass of the actor's master to the integer in parameter 0; does nothing without a master or
    ///   parameters.
    /// </summary>
    class procedure A_SetMasterMass(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloatBobPhase
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's bob phase to parameter 0, used as the starting index in the float-bob table; values outside
    ///   0 to FLOATBOBSIZE-1 are ignored.
    /// </summary>
    class procedure A_SetFloatBobPhase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSize
    //
    //==============================================================================
    /// <summary>
    ///   Changes the actor's radius (parameter 0) and height (parameter 1); negative values leave that dimension
    ///   unchanged. When the optional third parameter is true the new size is tested with P_TestMobjLocation and the
    ///   old size is restored if it does not fit.
    /// </summary>
    class procedure A_SetSize(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetHeight
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's height (fixed point) to parameter 0 of the state without testing whether it fits. Needs one
    ///   parameter.
    /// </summary>
    class procedure A_SetHeight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFriction
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's friction (fixed point) to parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetFriction(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetPainChance
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's painchance to the integer in parameter 0 of the state (0-255 scale).
    /// </summary>
    class procedure A_SetPainChance(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInteractive
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_INTERACTIVE in the actor's flags2_ex so the player's use action can activate it (a living actor
    ///   whose mobjinfo has an interact state enters that state when used).
    /// </summary>
    class procedure A_SetInteractive(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInteractive
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_INTERACTIVE from the actor's flags2_ex so the use action no longer triggers its interact
    ///   state.
    /// </summary>
    class procedure A_UnSetInteractive(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMonsterInfight
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_DONTINFIGHTMONSTERS in the actor's flags2_ex so the actor does not fight other monsters. Undone
    ///   by A_UnSetMonsterInfight.
    /// </summary>
    class procedure A_SetMonsterInfight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetMonsterInfight
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_DONTINFIGHTMONSTERS from the actor's flags2_ex so the actor may infight again.
    /// </summary>
    class procedure A_UnSetMonsterInfight(AActor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonAppearanceActions = class sealed
  public
    //==============================================================================
    //
    // A_SetTranslucent
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's alpha from parameter 0 (fixed point) and adjusts MF_SHADOW and the render style: alpha at
    ///   or below zero gives a shadow, alpha at or above one gives a normal opaque sprite, in between a translucent
    ///   style. An optional parameter 1 names the render style (normal, translucent, add, subtract).
    /// </summary>
    class procedure A_SetTranslucent(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut
    //
    //==============================================================================
    /// <summary>
    ///   Reduces the actor's alpha by parameter 0 (fixed point, default 10 percent), switching a normal render style
    ///   to translucent first. When alpha reaches zero the actor is removed with P_RemoveMobj.
    /// </summary>
    class procedure A_FadeOut(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut10
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor out by 10 percent of full alpha through the shared Do_FadeOut helper; the actor is removed
    ///   when it becomes fully transparent.
    /// </summary>
    class procedure A_FadeOut10(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut20
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor out by 20 percent of full alpha through the shared Do_FadeOut helper; the actor is removed
    ///   when it becomes fully transparent.
    /// </summary>
    class procedure A_FadeOut20(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut30
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor out by 30 percent of full alpha through the shared Do_FadeOut helper; the actor is removed
    ///   when it becomes fully transparent.
    /// </summary>
    class procedure A_FadeOut30(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn
    //
    //==============================================================================
    /// <summary>
    ///   Increases the actor's alpha by parameter 0 (fixed point, default 10 percent); does nothing for a normal
    ///   render style. When alpha reaches full it is clamped and the style returns to normal.
    /// </summary>
    class procedure A_FadeIn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn10
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor in by 10 percent of full alpha through the shared Do_FadeIn helper.
    /// </summary>
    class procedure A_FadeIn10(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn20
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor in by 20 percent of full alpha through the shared Do_FadeIn helper.
    /// </summary>
    class procedure A_FadeIn20(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn30
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor in by 30 percent of full alpha through the shared Do_FadeIn helper.
    /// </summary>
    class procedure A_FadeIn30(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GhostOn
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_SHADOW in the actor's flags so it is drawn with the fuzz (partial invisibility) effect.
    /// </summary>
    class procedure A_GhostOn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GhostOff
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF_SHADOW from the actor's flags so it is drawn normally again.
    /// </summary>
    class procedure A_GhostOff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetScale
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's sprite scale (fixed point) to parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetScale(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GlowLight
    //
    //==============================================================================
    /// <summary>
    ///   Makes the actor emit a dynamic light of the colour named in parameter 0 (WHITE, RED, GREEN, BLUE, YELLOW;
    ///   anything else means none). Clears MF_EX_LIGHT and sets the matching MF_EX light flag in flags_ex; the colour
    ///   name is resolved once and cached.
    /// </summary>
    class procedure A_GlowLight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_FLIPSPRITE in the actor's flags3_ex so its sprite is drawn mirrored.
    /// </summary>
    class procedure A_FlipSprite(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomFlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_FLIPSPRITE when a random byte is above parameter 0 (so parameter 0 is the chance of not
    ///   flipping, 0-255).
    /// </summary>
    class procedure A_RandomFlipSprite(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_FLIPSPRITE from the actor's flags3_ex so the sprite is drawn unmirrored.
    /// </summary>
    class procedure A_NoFlipSprite(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomNoFlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_FLIPSPRITE when a random byte is above parameter 0 of the state.
    /// </summary>
    class procedure A_RandomNoFlipSprite(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChangeSpriteFlip
    //
    //==============================================================================
    /// <summary>
    ///   Toggles the sprite flip flag. It acts always when there are no parameters or when parameter 0 is TRUE,
    ///   otherwise with a probability given by parameter 0 (compared with a random byte). Note that the test uses the
    ///   expression flags3_ex or MF3_EX_FLIPSPRITE which is always non zero, so as written it always clears the flag.
    /// </summary>
    class procedure A_ChangeSpriteFlip(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetRenderStyle
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's render style from the style name in parameter 0 and, if given, its alpha from parameter 1
    ///   (fixed point, clamped to 0..FRACUNIT).
    /// </summary>
    class procedure A_SetRenderStyle(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeTo
    //
    //==============================================================================
    /// <summary>
    ///   Moves the actor's alpha toward the target in parameter 0 by the amount in parameter 1 per call, without
    ///   overshooting. Optional parameter 2 holds FTF flags (or true meaning FTF_REMOVE): FTF_CLAMP clamps alpha to
    ///   0..1, FTF_REMOVE removes the actor once the target alpha is reached.
    /// </summary>
    class procedure A_FadeTo(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSpriteDX
    //
    //==============================================================================
    /// <summary>
    ///   Sets the horizontal sprite offset (spriteDX, fixed point) of the actor to parameter 0 of the state; the
    ///   renderer shifts the drawn sprite by this amount. Needs one parameter.
    /// </summary>
    class procedure A_SetSpriteDX(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSpriteDY
    //
    //==============================================================================
    /// <summary>
    ///   Sets the vertical sprite offset (spriteDY, fixed point) of the actor to parameter 0 of the state; the
    ///   renderer shifts the drawn sprite by this amount. Needs one parameter.
    /// </summary>
    class procedure A_SetSpriteDY(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTranslation
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's translationname from the string in parameter 0 and rebuilds its colour translation with
    ///   R_InitMobjTranslation. Uses the MBF21-style argument check.
    /// </summary>
    class procedure A_SetTranslation(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetBloodColor
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's bloodcolor to the id of the blood colour named in parameter 0 of the state. Uses the
    ///   MBF21-style argument check.
    /// </summary>
    class procedure A_SetBloodColor(AActor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSoundActions = class sealed
  public
    //==============================================================================
    //
    // A_CustomSound1
    //
    //==============================================================================
    /// <summary>
    ///   Plays the actor's customsound1 from the mobjinfo, if it is not zero. When MF_EX_RANDOMCUSTOMSOUND1 is set
    ///   the sound is a random list and A_RandomCustomSound1 picks one entry instead.
    /// </summary>
    class procedure A_CustomSound1(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomSound2
    //
    //==============================================================================
    /// <summary>
    ///   Plays the actor's customsound2 from the mobjinfo, if it is not zero. When MF_EX_RANDOMCUSTOMSOUND2 is set a
    ///   random entry of the sound list is played via A_RandomCustomSound2.
    /// </summary>
    class procedure A_CustomSound2(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomSound3
    //
    //==============================================================================
    /// <summary>
    ///   Plays the actor's customsound3 from the mobjinfo, if it is not zero. When MF_EX_RANDOMCUSTOMSOUND3 is set a
    ///   random entry of the sound list is played via A_RandomCustomSound3.
    /// </summary>
    class procedure A_CustomSound3(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_RandomSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound taken from the random sound list registered for ASoundNum, emitted by AActor. Does
    ///   nothing when ASoundNum is zero or has no list; passing nil as AActor plays it at full volume with no
    ///   position. Raises an engine error if the list is empty.
    /// </summary>
    class procedure P_RandomSound(const AActor: Pmobj_t; const ASoundnum: integer); static;

    //==============================================================================
    //
    // A_RandomPainSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's painsound list through P_RandomSound. The sound is played at full volume
    ///   (no emitter) when MF2_EX_FULLVOLPAIN is set.
    /// </summary>
    class procedure A_RandomPainSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomSeeSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's seesound list through P_RandomSound; at full volume with no emitter when
    ///   MF2_EX_FULLVOLSEE is set.
    /// </summary>
    class procedure A_RandomSeeSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomAttackSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's attacksound list through P_RandomSound; at full volume with no emitter
    ///   when MF2_EX_FULLVOLATTACK is set.
    /// </summary>
    class procedure A_RandomAttackSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomDeathSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's deathsound list through P_RandomSound; at full volume with no emitter
    ///   when MF2_EX_FULLVOLDEATH is set.
    /// </summary>
    class procedure A_RandomDeathSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomActiveSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's activesound list through P_RandomSound; at full volume with no emitter
    ///   when MF2_EX_FULLVOLACTIVE is set.
    /// </summary>
    class procedure A_RandomActiveSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomRipSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's ripsound list through P_RandomSound; at full volume with no emitter when
    ///   MF4_EX_FULLVOLRIP is set in flags4_ex.
    /// </summary>
    class procedure A_RandomRipSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound1
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's customsound1 list through P_RandomSound, emitted by the actor. Called by
    ///   A_CustomSound1 when MF_EX_RANDOMCUSTOMSOUND1 is set.
    /// </summary>
    class procedure A_RandomCustomSound1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound2
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's customsound2 list through P_RandomSound, emitted by the actor. Called by
    ///   A_CustomSound2 when MF_EX_RANDOMCUSTOMSOUND2 is set.
    /// </summary>
    class procedure A_RandomCustomSound2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound3
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's customsound3 list through P_RandomSound, emitted by the actor. Called by
    ///   A_CustomSound3 when MF_EX_RANDOMCUSTOMSOUND3 is set.
    /// </summary>
    class procedure A_RandomCustomSound3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound
    //
    //==============================================================================
    /// <summary>
    ///   Picks at random one of the actor's defined custom sounds (customsound1, 2 and 3 greater than zero) and plays
    ///   it through P_RandomSound. Does nothing if none is defined.
    /// </summary>
    class procedure A_RandomCustomSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomMeleeSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's meleesound list through P_RandomSound, emitted by the actor.
    /// </summary>
    class procedure A_RandomMeleeSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Playsound
    //
    //==============================================================================
    /// <summary>
    ///   Plays the sound named by parameter 0 of the state (resolved once to a sound number and cached in the
    ///   parameter list) from the actor. States without parameters follow the DEHEXTRA convention: misc1 is the sound
    ///   number, played with no emitter (full volume) when misc2 is not zero.
    /// </summary>
    class procedure A_Playsound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayWeaponsound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a sound like A_Playsound: it simply forwards to A_Playsound with the same actor and the same state
    ///   parameters.
    /// </summary>
    class procedure A_PlayWeaponsound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays one sound chosen at random among all the sound names listed in the state parameters (each resolved
    ///   once and cached). Does nothing if the parameters are missing or the chosen sound is not valid.
    /// </summary>
    class procedure A_RandomSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StopSound
    //
    //==============================================================================
    /// <summary>
    ///   Stops any sound currently playing from the actor.
    /// </summary>
    class procedure A_StopSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponSound
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 weapon sound: arg 0 is the sound and arg 1 is meant to select full volume. As written, the volume flag
    ///   is read from the same argument as the sound id, so any valid sound plays with no emitter (full volume).
    /// </summary>
    class procedure A_WeaponSound(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonCustomParamActions = class sealed
  public
    //==============================================================================
    //
    // A_SetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's custom parameter named by string parameter 0 to the integer in parameter 1 (creating it if
    ///   missing).
    /// </summary>
    class procedure A_SetCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Adds the integer in parameter 1 to the actor's custom parameter named by parameter 0; if the parameter does
    ///   not exist yet it is created with that value.
    /// </summary>
    class procedure A_AddCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Subtracts the integer in parameter 1 from the actor's custom parameter named by parameter 0; if missing it
    ///   is created as the negated value.
    /// </summary>
    class procedure A_SubtractCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetCustomParam but acts on the actor's target (parameter 0 name, parameter 1 value); does nothing
    ///   when there is no target.
    /// </summary>
    class procedure A_SetTargetCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_AddCustomParam but acts on the actor's target; does nothing when there is no target.
    /// </summary>
    class procedure A_AddTargetCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SubtractCustomParam but acts on the actor's target; does nothing when there is no target.
    /// </summary>
    class procedure A_SubtractTargetCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetCustomParam but acts on the actor's master; does nothing when there is no master.
    /// </summary>
    class procedure A_SetMasterCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_AddCustomParam but acts on the actor's master; does nothing when there is no master.
    /// </summary>
    class procedure A_AddMasterCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SubtractCustomParam but acts on the actor's master; does nothing when there is no master.
    /// </summary>
    class procedure A_SubtractMasterCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetCustomParam but acts on the actor's tracer; does nothing when there is no tracer.
    /// </summary>
    class procedure A_SetTracerCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_AddCustomParam but acts on the actor's tracer; does nothing when there is no tracer.
    /// </summary>
    class procedure A_AddTracerCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SubtractCustomParam but acts on the actor's tracer; does nothing when there is no tracer.
    /// </summary>
    class procedure A_SubtractTracerCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMapStr
    //
    //==============================================================================
    /// <summary>
    ///   Sets the map-wide script string variable named in parameter 0 to the remaining string parameters joined with
    ///   spaces. The variable is shared with the scripts of the current map.
    /// </summary>
    class procedure A_SetMapStr(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWorldStr
    //
    //==============================================================================
    /// <summary>
    ///   Sets the world-wide script string variable named in parameter 0 to the remaining string parameters joined
    ///   with spaces. World variables persist across maps.
    /// </summary>
    class procedure A_SetWorldStr(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMapInt
    //
    //==============================================================================
    /// <summary>
    ///   Sets the map script integer variable named in parameter 0 to the integer in parameter 1.
    /// </summary>
    class procedure A_SetMapInt(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWorldInt
    //
    //==============================================================================
    /// <summary>
    ///   Sets the world script integer variable named in parameter 0 to the integer in parameter 1.
    /// </summary>
    class procedure A_SetWorldInt(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMapFloat
    //
    //==============================================================================
    /// <summary>
    ///   Sets the map script float variable named in parameter 0 to the float in parameter 1.
    /// </summary>
    class procedure A_SetMapFloat(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWorldFloat
    //
    //==============================================================================
    /// <summary>
    ///   Sets the world script float variable named in parameter 0 to the float in parameter 1.
    /// </summary>
    class procedure A_SetWorldFloat(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetUserVar
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's custom (user) variable named in parameter 0 to the integer in parameter 1, creating it if
    ///   missing (ZDoom would give an error instead). Same as A_SetCustomParam.
    /// </summary>
    class procedure A_SetUserVar(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetUserArray
    //
    //==============================================================================
    /// <summary>
    ///   Sets one element of an actor's user array: it stores parameter 2 in the custom parameter named name[index]
    ///   built from parameters 0 and 1. No bounds check; the array is sparse.
    /// </summary>
    class procedure A_SetUserArray(AActor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonJumpActions = class sealed
  public
    //==============================================================================
    //
    // A_GoTo
    //
    //==============================================================================
    /// <summary>
    ///   Switches to a named state with a probability: parameter 0 is the chance (compared with a random byte,
    ///   0-255), parameter 1 the target state name. The state number is resolved once and cached in the parameter
    ///   list. Needs two parameters.
    /// </summary>
    class procedure A_GoTo(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCloser
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 1 when the distance to the target is less than parameter 0 (fixed
    ///   point). For a player the target is the autoaim target found with P_BulletSlope; no target means no jump.
    /// </summary>
    class procedure A_GoToIfCloser(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfHealthLower
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 1 when the actor's health is lower than the integer in parameter 0.
    ///   State number is resolved once and cached.
    /// </summary>
    class procedure A_GoToIfHealthLower(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIf
    //
    //==============================================================================
    /// <summary>
    ///   Evaluates the boolean expression in parameter 0 and, if true, jumps to one of the state offsets listed in
    ///   parameters 1 and following, chosen at random. Needs at least two parameters; skips the change if the picked
    ///   state is the current one.
    /// </summary>
    class procedure A_JumpIf(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the actor's custom parameter named in parameter 0 equals the
    ///   integer in parameter 1. No jump if the target state is the current one.
    /// </summary>
    class procedure A_JumpIfCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the actor's custom parameter named in parameter 0 is less than
    ///   the integer in parameter 1.
    /// </summary>
    class procedure A_JumpIfCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the actor's custom parameter named in parameter 0 is greater
    ///   than the integer in parameter 1.
    /// </summary>
    class procedure A_JumpIfCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParam but reads the custom parameter of the actor's target; does nothing when there is no
    ///   target.
    /// </summary>
    class procedure A_JumpIfTargetCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamLess but reads the custom parameter of the actor's target; does nothing when there
    ///   is no target.
    /// </summary>
    class procedure A_JumpIfTargetCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamGreater but reads the custom parameter of the actor's target; does nothing when
    ///   there is no target.
    /// </summary>
    class procedure A_JumpIfTargetCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParam but reads the custom parameter of the actor's master; does nothing when there is no
    ///   master.
    /// </summary>
    class procedure A_JumpIfMasterCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMasterCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamLess but reads the custom parameter of the actor's master; does nothing when there
    ///   is no master.
    /// </summary>
    class procedure A_JumpIfMasterCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMasterCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamGreater but reads the custom parameter of the actor's master; does nothing when
    ///   there is no master.
    /// </summary>
    class procedure A_JumpIfMasterCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParam but reads the custom parameter of the actor's tracer; does nothing when there is no
    ///   tracer.
    /// </summary>
    class procedure A_JumpIfTracerCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamLess but reads the custom parameter of the actor's tracer; does nothing when there
    ///   is no tracer.
    /// </summary>
    class procedure A_JumpIfTracerCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamGreater but reads the custom parameter of the actor's tracer; does nothing when
    ///   there is no tracer.
    /// </summary>
    class procedure A_JumpIfTracerCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script string variable named in parameter 0 equals the
    ///   string in parameter 1. No jump if the target state is the current one. Needs three parameters. Quirk: it
    ///   also does nothing when the actor has no target.
    /// </summary>
    class procedure A_JumpIfMapStringEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script string variable named in parameter 0 is less
    ///   than the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapStringLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script string variable named in parameter 0 is greater
    ///   than the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapStringGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script integer variable named in parameter 0 equals
    ///   the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapIntegerEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapIntegerLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapIntegerGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script integer variable named in parameter 0 is
    ///   greater than the integer in parameter 1. No jump if the target state is the current one. Needs three
    ///   parameters.
    /// </summary>
    class procedure A_JumpIfMapIntegerGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script float variable named in parameter 0 equals the
    ///   float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapFloatEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script float variable named in parameter 0 is less
    ///   than the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapFloatLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script float variable named in parameter 0 is greater
    ///   than the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapFloatGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script string variable named in parameter 0 equals
    ///   the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldStringEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script string variable named in parameter 0 is less
    ///   than the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldStringLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script string variable named in parameter 0 is
    ///   greater than the string in parameter 1. No jump if the target state is the current one. Needs three
    ///   parameters.
    /// </summary>
    class procedure A_JumpIfWorldStringGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script integer variable named in parameter 0 equals
    ///   the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldIntegerEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldIntegerLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldIntegerGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script integer variable named in parameter 0 is
    ///   greater than the integer in parameter 1. No jump if the target state is the current one. Needs three
    ///   parameters.
    /// </summary>
    class procedure A_JumpIfWorldIntegerGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script float variable named in parameter 0 equals
    ///   the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldFloatEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script float variable named in parameter 0 is less
    ///   than the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldFloatLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script float variable named in parameter 0 is
    ///   greater than the float in parameter 1. No jump if the target state is the current one. Needs three
    ///   parameters.
    /// </summary>
    class procedure A_JumpIfWorldFloatGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the actor's custom parameter named in parameter 0 equals the
    ///   integer in parameter 1. State resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the actor's custom parameter named in parameter 0 is less than
    ///   the integer in parameter 1.
    /// </summary>
    class procedure A_GoToIfCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the actor's custom parameter named in parameter 0 is greater
    ///   than the integer in parameter 1.
    /// </summary>
    class procedure A_GoToIfCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParam but reads the custom parameter of the actor's target; does nothing when there is no
    ///   target.
    /// </summary>
    class procedure A_GoToIfTargetCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTargetCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamLess but reads the custom parameter of the actor's target; does nothing when there
    ///   is no target.
    /// </summary>
    class procedure A_GoToIfTargetCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTargetCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamGreater but reads the custom parameter of the actor's target; does nothing when
    ///   there is no target.
    /// </summary>
    class procedure A_GoToIfTargetCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParam but reads the custom parameter of the actor's master; does nothing when there is no
    ///   master.
    /// </summary>
    class procedure A_GoToIfMasterCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMasterCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamLess but reads the custom parameter of the actor's master; does nothing when there
    ///   is no master.
    /// </summary>
    class procedure A_GoToIfMasterCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMasterCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamGreater but reads the custom parameter of the actor's master; does nothing when
    ///   there is no master.
    /// </summary>
    class procedure A_GoToIfMasterCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParam but reads the custom parameter of the actor's tracer; does nothing when there is no
    ///   tracer.
    /// </summary>
    class procedure A_GoToIfTracerCustomParam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTracerCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamLess but reads the custom parameter of the actor's tracer; does nothing when there
    ///   is no tracer.
    /// </summary>
    class procedure A_GoToIfTracerCustomParamLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTracerCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamGreater but reads the custom parameter of the actor's tracer; does nothing when
    ///   there is no tracer.
    /// </summary>
    class procedure A_GoToIfTracerCustomParamGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script string variable named in parameter 0 equals the
    ///   string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapStringEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script string variable named in parameter 0 is less
    ///   than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapStringLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script string variable named in parameter 0 is greater
    ///   than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapStringGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script integer variable named in parameter 0 equals the
    ///   integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapIntegerEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapIntegerLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapIntegerGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script integer variable named in parameter 0 is greater
    ///   than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapIntegerGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script float variable named in parameter 0 equals the
    ///   float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapFloatEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script float variable named in parameter 0 is less than
    ///   the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapFloatLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script float variable named in parameter 0 is greater
    ///   than the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapFloatGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script string variable named in parameter 0 equals
    ///   the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldStringEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script string variable named in parameter 0 is less
    ///   than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldStringLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script string variable named in parameter 0 is
    ///   greater than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldStringGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script integer variable named in parameter 0 equals
    ///   the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldIntegerEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldIntegerLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldIntegerGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script integer variable named in parameter 0 is
    ///   greater than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldIntegerGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script float variable named in parameter 0 equals the
    ///   float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldFloatEqual(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script float variable named in parameter 0 is less
    ///   than the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldFloatLess(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script float variable named in parameter 0 is greater
    ///   than the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldFloatGreater(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Jump
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to a random state offset: with a probability given by parameter 0 (compared with a random byte, 0-255)
    ///   it picks one of the state offsets in parameters 1 and following and switches the actor to it. Needs at least
    ///   two parameters.
    /// </summary>
    class procedure A_Jump(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCloser
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by a state offset (parameter 1) when the distance to the target is less than parameter 0 (fixed
    ///   point). For a player the target comes from the autoaim (P_BulletSlope); with no target it does nothing.
    /// </summary>
    class procedure A_JumpIfCloser(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfHealthLower
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 1 when the actor's health is lower than the integer in parameter 0.
    /// </summary>
    class procedure A_JumpIfHealthLower(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomGoto
    //
    //==============================================================================
    /// <summary>
    ///   Switches to a state chosen at random among the state names given as parameters (resolved once and cached).
    ///   Needs at least one parameter.
    /// </summary>
    class procedure A_RandomGoto(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetOutsideMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset in parameter 0 when the actor's target is NOT within melee range
    ///   (P_CheckMeleeRange false).
    /// </summary>
    class procedure A_JumpIfTargetOutsideMeleeRange(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetInsideMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset in parameter 0 when the actor's target is within melee range (P_CheckMeleeRange
    ///   true).
    /// </summary>
    class procedure A_JumpIfTargetInsideMeleeRange(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCloser
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 1 when the tracer is closer than parameter 0 (fixed point). In MBF21
    ///   mode it forwards to A_JumpIfTracerCloserMBF21; does nothing without a tracer.
    /// </summary>
    class procedure A_JumpIfTracerCloser(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomJump
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to state misc1 with a probability of misc2 in 256. Works for weapon sprite states (when called with a
    ///   player and its sprite) and for mobj states (checks that the object is a thing thinker).
    /// </summary>
    class procedure A_RandomJump(AObj: pointer; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_JumpIfHealthBelow
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state to jump to and arg 1 the threshold. Jumps when the actor's health is below the
    ///   threshold.
    /// </summary>
    class procedure A_JumpIfHealthBelow(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetInSight
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the field of view (0 means all directions). Jumps if the target is within
    ///   the field of view and line of sight.
    /// </summary>
    class procedure A_JumpIfTargetInSight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCloser
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the distance (fixed point). Jumps when the target is closer than that
    ///   distance.
    /// </summary>
    class procedure A_JumpIfTargetCloser(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerInSight
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the field of view (0 means all directions). Jumps if the tracer is within
    ///   the field of view and line of sight.
    /// </summary>
    class procedure A_JumpIfTracerInSight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCloserMBF21
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the distance (fixed point). Jumps when the tracer is closer than that
    ///   distance. Called by A_JumpIfTracerCloser in MBF21 mode.
    /// </summary>
    class procedure A_JumpIfTracerCloserMBF21(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfFlagsSet
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 standard flags and arg 2 MBF21 flags to test. Jumps when the actor has the
    ///   flags set.
    /// </summary>
    class procedure A_JumpIfFlagsSet(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponJump
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 weapon state jump: arg 0 is the state and arg 1 the chance out of 255. Jumps the weapon sprite when a
    ///   random byte is below the chance.
    /// </summary>
    class procedure A_WeaponJump(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonMovementActions = class sealed
  public
    //==============================================================================
    //
    // A_Stop
    //
    //==============================================================================
    /// <summary>
    ///   Sets momx, momy and momz of the actor to zero, stopping it completely.
    /// </summary>
    class procedure A_Stop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AdjustSideSpot
    //
    //==============================================================================
    /// <summary>
    ///   Moves the actor sideways: adds the fixed point offset in parameter 0 along the direction of its angle to x
    ///   and y (no collision check). Needs one parameter.
    /// </summary>
    class procedure A_AdjustSideSpot(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustZ
    //
    //==============================================================================
    /// <summary>
    ///   Adds parameter 0 (fixed point) to the actor's vertical momentum.
    /// </summary>
    class procedure A_ThrustZ(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustXY
    //
    //==============================================================================
    /// <summary>
    ///   Adds to the actor's x/y momentum the force in parameter 0 (fixed point) in the direction of its angle plus
    ///   the degrees in parameter 1.
    /// </summary>
    class procedure A_ThrustXY(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Turn
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by the degrees in parameter 0 (float). Without a parameter list it uses misc1 as degrees
    ///   (DEHEXTRA).
    /// </summary>
    class procedure A_Turn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Wander
    //
    //==============================================================================
    /// <summary>
    ///   Random wandering step: decrements the threshold, steers the angle toward the move direction, then moves;
    ///   when it cannot move or the count expires it picks a new random direction and adds 5 to movecount.
    /// </summary>
    class procedure A_Wander(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Turn5
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by 5 degrees by adding 5 times ANG1 to its angle.
    /// </summary>
    class procedure A_Turn5(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Turn10
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by 10 degrees by adding 10 times ANG1 to its angle.
    /// </summary>
    class procedure A_Turn10(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Recoil
    //
    //==============================================================================
    /// <summary>
    ///   Pushes the actor backwards: adds to its x/y momentum parameter 0 (fixed point) in the direction opposite to
    ///   its facing angle. Needs one parameter.
    /// </summary>
    class procedure A_Recoil(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ScaleVelocity
    //
    //==============================================================================
    /// <summary>
    ///   Multiplies the actor's momx, momy and momz by parameter 0 (fixed point), for ZDoom compatibility.
    /// </summary>
    class procedure A_ScaleVelocity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChangeVelocity
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: velx, vely, velz, flags. Adds the velocity to the actor's momentum, or replaces it when the
    ///   CVF_REPLACE flag (2) is set; with CVF_RELATIVE (1) the x/y part is first rotated by the actor's angle. Flags
    ///   are given as a name list and cached.
    /// </summary>
    class procedure A_ChangeVelocity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TraceNearestPlayer
    //
    //==============================================================================
    /// <summary>
    ///   Homing step toward the nearest living player: with a probability given by parameter 0 (compared with a
    ///   random byte) it turns the actor toward that player by at most the max turn (optional parameter 1 in degrees,
    ///   default DEFTRACEANGLE), then sets the momentum from the new angle and nudges momz toward the player's
    ///   height.
    /// </summary>
    class procedure A_TraceNearestPlayer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetAngle
    //
    //==============================================================================
    /// <summary>
    ///   Sets the angle of the actor selected by an optional pointer (parameter 2) to parameter 0 degrees. Flag
    ///   parameter 1 chooses whether the render interpolation is suppressed or kept.
    /// </summary>
    class procedure A_SetAngle(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Face
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by misc1 degrees: adds misc1 times ANG1 to the actor's angle.
    /// </summary>
    class procedure A_Face(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Tracer2
    //
    //==============================================================================
    /// <summary>
    ///   Homing missile step: turns the actor by TRACEANGLE2 toward its tracer, recomputes x/y momentum from the new
    ///   angle and, unless the actor hugs floors or ceilings, nudges momz toward the tracer's height. Does nothing
    ///   without a live tracer.
    /// </summary>
    class procedure A_Tracer2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Weave
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: xy speed, z speed, xy distance, z distance (defaults 2, 2, 2.0, 1.0). Makes a missile wobble
    ///   sinusoidally by moving the actor along FloatBobOffsets with its two weave indices, tracking the position
    ///   with P_TryMove.
    /// </summary>
    class procedure A_Weave(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWeaveIndexXY
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's horizontal weave index to parameter 0 masked to the float-bob table size. Used with
    ///   A_Weave.
    /// </summary>
    class procedure A_SetWeaveIndexXY(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWeaveIndexZ
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's vertical weave index to parameter 0 masked to the float-bob table size. Used with A_Weave.
    /// </summary>
    class procedure A_SetWeaveIndexZ(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWeaveIndexes
    //
    //==============================================================================
    /// <summary>
    ///   Sets both weave indices of the actor from parameters 0 (xy) and 1 (z), masked to the float-bob table size.
    /// </summary>
    class procedure A_SetWeaveIndexes(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MatchTargetZ
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: zspeed, threshold, optional max momz. Accelerates the actor's vertical momentum toward the
    ///   target's height so it follows the target vertically. Does nothing without a target.
    /// </summary>
    class procedure A_MatchTargetZ(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_FaceMobj
    //
    //==============================================================================
    /// <summary>
    ///   Computes how the source must turn to face the target: sets ADelta to the angle to turn and returns 1 for
    ///   clockwise or 0 for counter clockwise.
    /// </summary>
    class function P_FaceMobj(ASource: Pmobj_t; ATarget: Pmobj_t; var ADelta: angle_t): integer; static;

    //==============================================================================
    //
    // P_FloatSpeed
    //
    //==============================================================================
    /// <summary>
    ///   Returns the actor's vertical float speed in fixed point: the mobjinfo floatspeed (scaled by FRACUNIT when it
    ///   is below 256) or the default FLOATSPEED when none is set.
    /// </summary>
    class function P_FloatSpeed(const AActor: Pmobj_t): fixed_t; static;

    //==============================================================================
    //
    // P_ThrustMobj
    //
    //==============================================================================
    /// <summary>
    ///   Adds AForce along direction AAngle to the actor's x and y momentum.
    /// </summary>
    class procedure P_ThrustMobj(AActor: Pmobj_t; AAngle: angle_t; AForce: fixed_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSearchActions = class sealed
  public
    //==============================================================================
    //
    // A_GlobalEarthQuake
    //
    //==============================================================================
    /// <summary>
    ///   Starts an earthquake on every player in the game: quaketics is parameter 0 and quakeintensity is set to
    ///   FRACUNIT. Needs one parameter.
    /// </summary>
    class procedure A_GlobalEarthQuake(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckFloor
    //
    //==============================================================================
    /// <summary>
    ///   When the actor is on the floor jumps to the state named by the first parameter (default: its death state,
    ///   calling A_Gravity in that case). Does nothing while airborne.
    /// </summary>
    class procedure A_CheckFloor(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckCeiling
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset named by parameter 0 when the actor's z reaches its ceiling. Needs one parameter.
    /// </summary>
    class procedure A_CheckCeiling(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSight
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset in parameter 0 when no player can see the actor; returns without jumping as soon
    ///   as any player (other than the actor itself) has line of sight.
    /// </summary>
    class procedure A_CheckSight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSightOrRange
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: distance, offset, optional 3D flag. Jumps to the offset only when no player is within distance
    ///   of the actor (3D if requested) and none has line of sight to it.
    /// </summary>
    class procedure A_CheckSightOrRange(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckRange
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: distance, offset, optional 3D flag. Jumps to the offset when no player is within distance of the
    ///   actor (3D if the third parameter is true).
    /// </summary>
    class procedure A_CheckRange(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterRefire
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: probability, state offset. Faces the target and, unless a random byte is below the probability,
    ///   jumps to the state when the target is missing, dead or not visible.
    /// </summary>
    class procedure A_MonsterRefire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AlertMonsters
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: max distance, flags. Chooses the target (the actor or its target, depending on the AMF flags)
    ///   and the emitter, then alerts monsters via P_NoiseAlertEx.
    /// </summary>
    class procedure A_AlertMonsters(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LocalEarthQuake
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: tics, optional intensity (default 1.0), optional max distance (default unlimited). Starts a
    ///   local quake through P_LocalEarthQuake.
    /// </summary>
    class procedure A_LocalEarthQuake(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckFov
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when AT2 lies within the field of view AFfov centered on AT1's facing angle.
    /// </summary>
    class function P_CheckFov(AT1, AT2: Pmobj_t; AFfov: angle_t): boolean; static;

    //==============================================================================
    //
    // P_RoughTargetSearch
    //
    //==============================================================================
    /// <summary>
    ///   Searches the blockmap blocks around AMo, up to ADistance blocks, for a monster or player inside the field of
    ///   view AFfov, returning the first found or nil.
    /// </summary>
    class function P_RoughTargetSearch(AMo: Pmobj_t; AFfov: angle_t; ADistance: integer): Pmobj_t; static;

    //==============================================================================
    //
    // A_NoiseAlert
    //
    //==============================================================================
    /// <summary>
    ///   Alerts nearby monsters, through sound propagation, to the presence of the actor's target. Does nothing
    ///   without a target.
    /// </summary>
    class procedure A_NoiseAlert(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SeekTracer
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 seeker missile: arg 0 is the direct homing threshold and arg 1 the maximum turn angle (degrees in
    ///   fixed point); steers toward the tracer with P_SeekerMissileEx.
    /// </summary>
    class procedure A_SeekTracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FindTracer
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: if the actor has no tracer it searches for one with arg 0 as field of view (0 means all directions)
    ///   and arg 1 as distance in map blocks.
    /// </summary>
    class procedure A_FindTracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClearTracer
    //
    //==============================================================================
    /// <summary>
    ///   Clears the actor's tracer pointer (sets it to nil).
    /// </summary>
    class procedure A_ClearTracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponAlert
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: alerts monsters to the player's presence with P_NoiseAlert, handy with silent weapons.
    /// </summary>
    class procedure A_WeaponAlert(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_NoiseAlertEx
    //
    //==============================================================================
    /// <summary>
    ///   Wakes monsters within AMaxDist of AEmmiter by propagating the noise through sectors, setting ATarget as the
    ///   sound target.
    /// </summary>
    class procedure P_NoiseAlertEx(ATarget: Pmobj_t; AEmmiter: Pmobj_t; const AMaxdist: fixed_t); static;

    //==============================================================================
    //
    // P_LocalEarthQuake
    //
    //==============================================================================
    /// <summary>
    ///   Shakes players within AMaxDist (3D distance) of AActor: raises their quaketics to ATics and quakeintensity
    ///   to AIntensity scaled by a cosine falloff with distance.
    /// </summary>
    class procedure P_LocalEarthQuake(const AActor: Pmobj_t; const ATics: integer; const AIntensity: fixed_t; const AMaxdist: fixed_t); static;

    //==============================================================================
    //
    // P_NearestPlayer
    //
    //==============================================================================
    /// <summary>
    ///   Returns the nearest living player (other than AMo) by horizontal distance, or nil when there is none.
    /// </summary>
    class function P_NearestPlayer(const AMo: Pmobj_t): Pplayer_t; static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonStateParamActions = class sealed
  public
    //==============================================================================
    //
    // P_CheckStateParams
    //
    //==============================================================================
    /// <summary>
    ///   Checks that the actor's current state has a parameter list with the expected count (ANumParms, -1 for any;
    ///   AFlags CSP_AT_LEAST or CSP_AT_MOST relax the test). On failure it warns once per state
    ///   (MF_EX_STATE_PARAMS_ERROR) and returns false.
    /// </summary>
    class function P_CheckStateParams(AActor: Pmobj_t; const ANumparms: integer = -1; const AFlags: Cardinal = 0): boolean; static;

    //==============================================================================
    //
    // A_ConsoleCommand
    //
    //==============================================================================
    /// <summary>
    ///   Builds a console command line from all the string parameters of the state (separated by spaces) and queues
    ///   it on the engine console. Does nothing when the state has no parameters.
    /// </summary>
    class procedure A_ConsoleCommand(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Overrides the item dropped on death: sets the actor's dropitem to the thing type named in parameter 0 and
    ///   sets MF2_EX_CUSTOMDROPITEM.
    /// </summary>
    class procedure A_SetDropItem(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetDefaultDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Restores the default death drop: clears dropitem and MF2_EX_CUSTOMDROPITEM on the actor.
    /// </summary>
    class procedure A_SetDefaultDropItem(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TargetDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetDropItem but applied to the actor's target; does nothing without a target.
    /// </summary>
    class procedure A_TargetDropItem(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DefaultTargetDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Restores the default death drop of the actor's target: clears its dropitem and MF2_EX_CUSTOMDROPITEM; does
    ///   nothing without a target.
    /// </summary>
    class procedure A_DefaultTargetDropItem(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_ActorTarget
    //
    //==============================================================================
    /// <summary>
    ///   Returns the thing AActor is attacking: its target for monsters, or the autoaim target found with
    ///   P_BulletSlope for players. Returns nil when AActor is nil.
    /// </summary>
    class function P_ActorTarget(const AActor: Pmobj_t): Pmobj_t; static;

    //==============================================================================
    //
    // A_CountdownArg
    //
    //==============================================================================
    /// <summary>
    ///   Decrements the actor's arg (parameter 0, an index 0-4 or C_ARG1 to C_ARG5). When it reaches zero it jumps to
    ///   the state in parameter 1; without that state the actor explodes if a missile or is killed if shootable.
    /// </summary>
    class procedure A_CountdownArg(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetArg
    //
    //==============================================================================
    /// <summary>
    ///   Sets one of the actor's five args (parameter 0 is an index 0-4 or a name C_ARG1 to C_ARG5) to the integer in
    ///   parameter 1.
    /// </summary>
    class procedure A_SetArg(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMasterArg
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetArg but sets the arg on the actor's master; does nothing without a master.
    /// </summary>
    class procedure A_SetMasterArg(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetArg
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetArg but sets the arg on the actor's target; does nothing without a target.
    /// </summary>
    class procedure A_SetTargetArg(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTracerArg
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetArg but sets the arg on the actor's tracer; does nothing without a tracer.
    /// </summary>
    class procedure A_SetTracerArg(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's special to parameter 0 and optionally its five args from the parameters that follow.
    /// </summary>
    class procedure A_SetSpecial(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTics
    //
    //==============================================================================
    /// <summary>
    ///   Sets the remaining tics of the actor's current state to parameter 0.
    /// </summary>
    class procedure A_SetTics(AActor: Pmobj_t); static;

{$IFNDEF HEXEN}
    //==============================================================================
    //
    // A_LineEffect
    //
    //==============================================================================
    /// <summary>
    ///   Fakes a linedef trigger: uses misc1 as the line special and misc2 as the tag, tries to use it and then to
    ///   cross it on the actor with a temporary fake player. Once the special is cleared MF3_EX_LINEDONE is set so it
    ///   fires only once.
    /// </summary>
    class procedure A_LineEffect(AActor: Pmobj_t); static;
{$ENDIF}

    //==============================================================================
    //
    // A_RearrangePointers
    //
    //==============================================================================
    /// <summary>
    ///   Rewires the actor's target, master and tracer pointers from parameters 0-2 (AAPTR selectors) with optional
    ///   PTROP flags in parameter 3, verifying the pointer chains unless unsafe flags are given.
    /// </summary>
    class procedure A_RearrangePointers(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TransferPointer
    //
    //==============================================================================
    /// <summary>
    ///   Copies a pointer between actors: parameters select the source actor, the recipient, which field of the
    ///   source to read and optionally which field of the recipient to write, plus flags. The recipient never
    ///   receives a pointer to itself.
    /// </summary>
    class procedure A_TransferPointer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckStateArgs
    //
    //==============================================================================
    /// <summary>
    ///   Validates the MBF21 argument list of AState against the registered DEHACKED action, warns once about
    ///   unregistered actions or wrong counts and caches the outcome in the state's flags_ex. Returns true when the
    ///   arguments are usable.
    /// </summary>
    class function P_CheckStateArgs(AState: Pstate_t): boolean; static;

    //==============================================================================
    //
    // P_TicsFromState
    //
    //==============================================================================
    /// <summary>
    ///   Returns the tics to use for state ASt: its tics, or one of tics and tics2 at random
    ///   (MF_EX_STATE_RANDOM_SELECT), or a random value between them (MF_EX_STATE_RANDOM_RANGE).
    /// </summary>
    class function P_TicsFromState(const ASt: Pstate_t): integer; static;

    //==============================================================================
    //
    // P_SetMobjRelativeState
    //
    //==============================================================================
    /// <summary>
    ///   Sets the state of AMo to the state whose index is the current state index plus AOffset, so a state can jump
    ///   to a nearby state by offset. Goes through P_SetMobjState.
    /// </summary>
    class procedure P_SetMobjRelativeState(const AMo: Pmobj_t; const AOffset: integer); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonDamageActions = class sealed
  public
    //==============================================================================
    //
    // A_ScreamAndUnblock
    //
    //==============================================================================
    /// <summary>
    ///   Plays the death scream with A_Scream and then clears the solid flag with A_NoBlocking (Heretic version for
    ///   Heretic), so a dying monster screams and stops blocking in one action.
    /// </summary>
    class procedure A_ScreamAndUnblock(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ResetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Resets the actor's health to the spawn health of its mobjinfo, mirroring it into the player's health; does
    ///   nothing if the actor is already dead.
    /// </summary>
    class procedure A_ResetHealth(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's health to parameter 0, mirrored into the player's health. A value of zero or less kills the
    ///   actor with a huge damage; ignored when it is already dead.
    /// </summary>
    class procedure A_SetHealth(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ResetTargetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Resets the actor's target health to its mobjinfo spawn health; does nothing without a target.
    /// </summary>
    class procedure A_ResetTargetHealth(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Sets the target's health to parameter 0 as A_SetHealth does; zero or less kills it. Does nothing without a
    ///   target.
    /// </summary>
    class procedure A_SetTargetHealth(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageSelf
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor itself by parameter 0 through the shared damage helper.
    /// </summary>
    class procedure A_DamageSelf(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageTarget
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor's target by parameter 0 through the shared damage helper; does nothing without a target.
    /// </summary>
    class procedure A_DamageTarget(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageTracer
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor's tracer by parameter 0 through the shared damage helper; does nothing without a tracer.
    /// </summary>
    class procedure A_DamageTracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageMaster
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor's master by parameter 0 through the shared damage helper; does nothing without a master.
    /// </summary>
    class procedure A_DamageMaster(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillTarget
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor's target by inflicting its whole health as damage, with the actor as inflictor and source;
    ///   does nothing without a target.
    /// </summary>
    class procedure A_KillTarget(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillTracer
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor's tracer by inflicting its whole health as damage; does nothing without a tracer.
    /// </summary>
    class procedure A_KillTracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillMaster
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor's master by inflicting its whole health as damage; does nothing without a master.
    /// </summary>
    class procedure A_KillMaster(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveTarget
    //
    //==============================================================================
    /// <summary>
    ///   Removes the actor's target from the game using the remove flags in parameter 0; players are never removed.
    /// </summary>
    class procedure A_RemoveTarget(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveTracer
    //
    //==============================================================================
    /// <summary>
    ///   Removes the actor's tracer from the game using the remove flags in parameter 0; players are never removed.
    /// </summary>
    class procedure A_RemoveTracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveMaster
    //
    //==============================================================================
    /// <summary>
    ///   Removes the actor's master from the game using the remove flags in parameter 0; players are never removed.
    /// </summary>
    class procedure A_RemoveMaster(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Remove
    //
    //==============================================================================
    /// <summary>
    ///   Removes the thing selected by the actor pointer in parameter 0 using the RMVF flags in parameter 1.
    /// </summary>
    class procedure A_Remove(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseMaster
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects the actor's master through P_RaiseActor. Optional parameter 0 says whether to copy friendliness
    ///   to it; default true. Does nothing without a master.
    /// </summary>
    class procedure A_RaiseMaster(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseChildren
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects every corpse whose master is the actor through P_RaiseActor, optionally copying the actor's
    ///   friendliness (parameter 0, default true).
    /// </summary>
    class procedure A_RaiseChildren(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseSiblings
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects every corpse that shares the actor's master (except the actor), optionally copying friendliness
    ///   (parameter 0, default true).
    /// </summary>
    class procedure A_RaiseSiblings(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveChildren
    //
    //==============================================================================
    /// <summary>
    ///   Removes every thing whose master is the actor, applying the RMVF flags in parameter 0 (default 0).
    /// </summary>
    class procedure A_RemoveChildren(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveSiblings
    //
    //==============================================================================
    /// <summary>
    ///   Removes every other thing that shares the actor's master, applying the RMVF flags in parameter 0; does
    ///   nothing without a master.
    /// </summary>
    class procedure A_RemoveSiblings(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillChildren
    //
    //==============================================================================
    /// <summary>
    ///   Kills every thing whose master is the actor by inflicting its whole health as damage.
    /// </summary>
    class procedure A_KillChildren(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillSiblings
    //
    //==============================================================================
    /// <summary>
    ///   Kills every other thing sharing the actor's master; does nothing when the actor has no master.
    /// </summary>
    class procedure A_KillSiblings(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerHurtExplode
    //
    //==============================================================================
    /// <summary>
    ///   Radius attack against players only: damage is parameter 0 and radius parameter 1 (needs at least two),
    ///   attributed to the actor's target through P_RadiusAttackPlayer. If the actor is on the floor it also calls
    ///   P_HitFloor.
    /// </summary>
    class procedure A_PlayerHurtExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RadiusDamage
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 parameterized A_Explode: arg 0 is the damage and arg 1 the radius, applied around the actor on behalf
    ///   of its target. Does nothing without a target.
    /// </summary>
    class procedure A_RadiusDamage(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_HealCorpse
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a raisable corpse in the blocks around the actor's move direction within ARadius. If found it
    ///   faces the corpse, switches to AHealState, plays AHealSound on the corpse and returns true.
    /// </summary>
    class function P_HealCorpse(AActor: Pmobj_t; ARadius: integer; AHealstate: integer; AHealsound: integer): boolean; static;

    //==============================================================================
    //
    // A_HealChase
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 version of A_VileChase: arg 0 is the state to enter and arg 1 the sound. Tries to resurrect a corpse
    ///   through P_HealCorpse and otherwise does a normal A_Chase.
    /// </summary>
    class procedure A_HealChase(AActor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSpawnActions = class sealed
  public
    //==============================================================================
    //
    // A_CustomMissile
    //
    //==============================================================================
    /// <summary>
    ///   ZDoom-style missile. Parameters: missile type, spawn height, spawn offset, angle, aim mode (0 to 3), pitch.
    ///   Warns and does nothing for an unknown type; otherwise spawns it through P_CustomMissile, which aims at the
    ///   target or along the pitch.
    /// </summary>
    class procedure A_CustomMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomMissile
    //
    //==============================================================================
    /// <summary>
    ///   Fires one missile type chosen at random from the type names in the state parameters, aimed at the target.
    ///   The missile owner is traced back to the original shooter and a seeker missile receives the actor's tracer.
    /// </summary>
    class procedure A_RandomMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnItem
    //
    //==============================================================================
    /// <summary>
    ///   ZDoom A_SpawnItem. Parameters: type, distance, z height, angle. Spawns the thing in front of the actor
    ///   (distance plus the radii) with the actor's facing angle. Warns for an unknown type.
    /// </summary>
    class procedure A_SpawnItem(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnItemEx
    //
    //==============================================================================
    /// <summary>
    ///   ZDoom A_SpawnItemEx. Parameters: type, x/y/z offset, x/y/z momentum, angle, SIXF flags, chance. Spawns the
    ///   thing relative to the actor, optionally with transferred pointers, translation and friendliness; skipped
    ///   with the given chance.
    /// </summary>
    class procedure A_SpawnItemEx(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SeekerMissile
    //
    //==============================================================================
    /// <summary>
    ///   Homing missile action: turns the actor toward its tracer using P_SeekerMissile with a direction threshold
    ///   and a maximum turn angle, both given in degrees in parameters 0 and 1.
    /// </summary>
    class procedure A_SeekerMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Spawn
    //
    //==============================================================================
    /// <summary>
    ///   MBF spawn action: when misc1 of the state is positive it spawns the thing of type misc1 minus one at the
    ///   actor's x,y and at z plus misc2 map units, then copies the actor's friendliness to it.
    /// </summary>
    class procedure A_Spawn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnObject
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 spawn: args are type, angle, x/y/z offsets and x/y/z velocity (relative to the caller's angle). Spawns
    ///   the thing, sets its angle and velocity. Does nothing when the type is not valid or the arguments fail.
    /// </summary>
    class procedure A_SpawnObject(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterProjectile
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 monster missile: args are type, angle, pitch, xy offset and z offset. Faces the target, spawns the
    ///   missile, then adjusts its angle, vertical speed and position and sets its tracer to the actor's target.
    /// </summary>
    class procedure A_MonsterProjectile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_SeekerMissileEx
    //
    //==============================================================================
    /// <summary>
    ///   Steers a seeker projectile toward ATracer: turns by the angle (limited to ATurnMax once beyond AThresh) and
    ///   updates momentum, and vertical seeking when needed. Clears ATracer and returns false if the target died.
    /// </summary>
    class function P_SeekerMissileEx(AActor: Pmobj_t; var ATracer: Pmobj_t; const AThresh, ATurnMax: angle_t;
      const ACenterseek: boolean): boolean; static;

    //==============================================================================
    //
    // A_WeaponProjectile
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 player weapon projectile: args are type, angle, pitch, xy offset and z offset. Spawns the missile from
    ///   the player, adjusts it, and sets its tracer to the autoaim target. No ammo is consumed.
    /// </summary>
    class procedure A_WeaponProjectile(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonAttackActions = class sealed
  public
    class var
      bulletslope: fixed_t;
  public
    //==============================================================================
    //
    // A_MissileAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fires a missile at the target: the type comes from parameter 0 or, without parameters, from the actor's
    ///   mobjinfo missiletype. Scales a small speed to fixed point and, for seeker missiles, sets the tracer to the
    ///   target.
    /// </summary>
    class procedure A_MissileAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scratch
    //
    //==============================================================================
    /// <summary>
    ///   MBF melee attack: faces the target and, if it is within melee range, plays the sound in misc2 (when
    ///   positive) and damages the target by misc1. Does nothing without a target.
    /// </summary>
    class procedure A_Scratch(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: damage, hit sound, miss sound. Faces the target; if within melee range plays the hit sound and
    ///   damages the target, otherwise plays the miss sound. Sound names are resolved once and cached; does nothing
    ///   without a target.
    /// </summary>
    class procedure A_CustomMeleeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: missile type, spawn height, damage, melee sound. Faces the target; in melee range it plays the
    ///   sound and damages the target, otherwise it fires the missile from the given height.
    /// </summary>
    class procedure A_CustomComboAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BasicAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: melee damage, melee sound, missile type, missile height. Performs a melee attack when damage is
    ///   non zero and fires the missile when the type is valid, via P_DoAttack. Needs four parameters.
    /// </summary>
    class procedure A_BasicAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 hitscan attack: args are horizontal spread, vertical spread, bullet count, damage base and modulus.
    ///   Faces the target, plays the attack sound and fires the bullets with random spread.
    /// </summary>
    class procedure A_MonsterBulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 melee attack: args are damage base, modulus, hit sound and range. Faces the target and if within range
    ///   plays the sound and damages the target.
    /// </summary>
    class procedure A_MonsterMeleeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 player hitscan: args are horizontal spread, vertical spread, bullet count, damage base and modulus.
    ///   Fires bullets using the autoaim slope from P_BulletSlope. No ammo is consumed.
    /// </summary>
    class procedure A_WeaponBulletAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_BulletSlope
    //
    //==============================================================================
    /// <summary>
    ///   Computes the vertical aim slope for the player or monster AMo and stores it in bulletslope, trying the
    ///   facing angle and then 5.6 degrees to each side. From engine version 207 it first prefers non friendly
    ///   targets (MF2_EX_FRIEND flag).
    /// </summary>
    class procedure P_BulletSlope(AMo: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonFriendActions = class sealed
  public
    //==============================================================================
    //
    // P_InfightingImmune
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when the target has a non default infighting group equal to the source's group, i.e. it does
    ///   not fight things of the same group (MBF21).
    /// </summary>
    class function P_InfightingImmune(ATarget, ASource: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_ProjectileImmune
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when the target is immune to the source's projectile because of projectile groups (MBF21): same
    ///   type when default group, same group otherwise, and no immunity at all for the groupless unless the same
    ///   thing.
    /// </summary>
    class function P_ProjectileImmune(ATarget, ASource: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_SplashImmune
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when the target is immune to splash damage from ASpot because both have the same non default
    ///   splash group (MBF21).
    /// </summary>
    class function P_SplashImmune(ATarget, ASpot: Pmobj_t): boolean; static;

    //==============================================================================
    // A_SetProjectileGroup
    //
    // Non MBF21 codeptrs for manupulating MBF21 features
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's projectile group from the group name in parameter 0; unknown names are ignored.
    /// </summary>
    class procedure A_SetProjectileGroup(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInfightingGroup
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's infighting group from the group name in parameter 0; unknown names are ignored.
    /// </summary>
    class procedure A_SetInfightingGroup(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSplashGroup
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's splash group from the group name in parameter 0; unknown names are ignored.
    /// </summary>
    class procedure A_SetSplashGroup(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // PlayerToId
    //
    //==============================================================================
    /// <summary>
    ///   Returns the index of player AP in the players array, or -1 when the pointer is not one of the game's player
    ///   slots. Used to tell a player_t from a mobj_t passed in the same untyped pointer.
    /// </summary>
    class function PlayerToId(const AP: Pplayer_t): integer; static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonFlagActions = class sealed
  public
    //==============================================================================
    //
    // A_AddFlags
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: adds to the actor the standard flags in arg 0 and the MBF21 flags in arg 1.
    /// </summary>
    class procedure A_AddFlags(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveFlags
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: removes from the actor the standard flags in arg 0 and the MBF21 flags in arg 1.
    /// </summary>
    class procedure A_RemoveFlags(AActor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonWeaponActions = class sealed
  public
    //==============================================================================
    //
    // A_RefireTo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 nonzero to skip the ammo check. Jumps the weapon sprite when the player
    ///   still holds fire with no weapon change pending and is alive.
    /// </summary>
    class procedure A_RefireTo(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Delayfire
    //
    //==============================================================================
    /// <summary>
    ///   Sets the player's nextfire to the current level time plus parameter 0 tics (default TICRATE). Accepts a
    ///   player or a mobj.
    /// </summary>
    class procedure A_Delayfire(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonGameDependentActions = class sealed
  public
    //==============================================================================
    //
    // A_CStaffMissileSlither
    //
    //==============================================================================
    /// <summary>
    ///   Cleric staff missile wobble: moves the actor sideways by the difference of two successive FloatBobOffsets
    ///   entries (stored in special2 on Hexen and bob elsewhere) with P_TryMove, then advances the weave index by 3.
    /// </summary>
    class procedure A_CStaffMissileSlither(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChangeFlag
    //
    //==============================================================================
    /// <summary>
    ///   Sets or clears the named thing flag on the actor: parameter 0 is the flag name (with or without prefix),
    ///   parameter 1 true to set or false to clear. The name is looked up in the flag tables in turn.
    /// </summary>
    class procedure A_ChangeFlag(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckFlag
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: flag name, state offset, optional actor pointer selector. Looks up the flag in the thing flag
    ///   tables (flags, flags2 on Heretic/Hexen, flags_ex and the further ex words) of the selected actor and jumps
    ///   to the offset when it is set.
    /// </summary>
    class procedure A_CheckFlag(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DropItem
    //
    //==============================================================================
    /// <summary>
    ///   Spawns an item of the type named in parameter 0 at the actor with MF_DROPPED set, tossed up with random
    ///   horizontal speed. Parameter 2 is the drop chance compared with a random byte; parameter 1 (amount) is not
    ///   used.
    /// </summary>
    class procedure A_DropItem(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Detonate
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion centered on the actor with the actor's mobjinfo damage as both damage and radius (Hexen
    ///   adds the extra flag), attributed to its target. Like A_Explode but the damage is variable (killough 8/9/98).
    /// </summary>
    class procedure A_Detonate(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HealThing
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: amount, max. Adds amount health to the actor, mirroring it into the player's health. The cap max
    ///   is limited to the actor's spawn health, where 0 (or a non player actor) means spawn health and 1 means the
    ///   soulsphere limit in Doom (100 elsewhere); health already at or above max is left alone.
    /// </summary>
    class procedure A_HealThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetPushable
    //
    //==============================================================================
    /// <summary>
    ///   Marks the actor as pushable: sets MF2_EX_PUSHABLE in flags2_ex (Doom and Strife) or MF2_PUSHABLE in flags2
    ///   (Heretic and Hexen).
    /// </summary>
    class procedure A_SetPushable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetPushable
    //
    //==============================================================================
    /// <summary>
    ///   Clears the pushable flag: MF2_EX_PUSHABLE in flags2_ex (Doom and Strife) or MF2_PUSHABLE in flags2 (Heretic
    ///   and Hexen).
    /// </summary>
    class procedure A_UnSetPushable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckCustomMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Returns true if the actor's target is within AMRange horizontally, not a friend, and visible; in Doom and
    ///   Strife with MF3_EX_MELEECHECKZ the vertical overlap is also required.
    /// </summary>
    class function P_CheckCustomMeleeRange(AActor: Pmobj_t; AMrange: integer): boolean; static;

    //==============================================================================
    // P_ResolveMBF21Flags
    //
    // MBF21
    //
    //==============================================================================
    /// <summary>
    ///   Converts the MBF21 flag bits stored in the mobjinfo into the engine's normal flag words (flags, flags2,
    ///   flags_ex, flags2_ex, flags4_ex) using the MBF21 mask table.
    /// </summary>
    class procedure P_ResolveMBF21Flags(const AM: Pmobjinfo_t); static;

    //==============================================================================
    //
    // A_WeaponMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 player melee: args are damage base, modulus, berserk factor, hit sound and range. Attacks with a
    ///   slightly random angle and plays the hit sound when it connects.
    /// </summary>
    class procedure A_WeaponMeleeAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ConsumeAmmo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: removes from the player's ammo for the ready weapon the amount in arg 0 (zero means the weapon's ammo
    ///   per shot). Per game it uses weaponinfo, the Heretic level 1 or 2 info or Hexen mana.
    /// </summary>
    class procedure A_ConsumeAmmo(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CheckAmmo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the minimum ammo. Jumps when the ready weapon's ammo is lower than the
    ///   amount (zero means the ammo per shot).
    /// </summary>
    class procedure A_CheckAmmo(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlashTo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the flash state, arg 1 nonzero to leave the player's mobj state alone. Otherwise it puts the
    ///   player in its attack state; then sets the flash layer to the state.
    /// </summary>
    class procedure A_GunFlashTo(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_CopyFriendliness
    //
    //==============================================================================
    /// <summary>
    ///   Transfers friendliness: if AOriginator is a monster, AMo copies its friend flag (and the ally flag in
    ///   Strife); if AOriginator is a player, AMo becomes friendly to it.
    /// </summary>
    class procedure P_CopyFriendliness(const AOriginator, AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_RaiseActor
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects AThing, a corpse, if its raise state exists and there is room (radius and height restored from
    ///   its mobjinfo): plays the raise sound, enters the raise state, restores flags and health and clears the
    ///   target. Optionally copies friendliness from ARaiser. Returns true on success.
    /// </summary>
    class function P_RaiseActor(const AThing, ARaiser: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_CheckFlag
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when the thing has the flag named AFlag set. The name (optional plus prefix, case insensitive)
    ///   is looked up in the flag tables; false for nil thing or empty name.
    /// </summary>
    class function P_CheckFlag(const AMo: Pmobj_t; const AAflag: string): boolean; static;

    //==============================================================================
    //
    // P_GetPlayerMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Returns the melee range of player AP in fixed point: the vanilla MELEERANGE (PLAYERMELEERANGE in Strife) in
    ///   compatibility mode, otherwise the mobjinfo meleerange of the player thing.
    /// </summary>
    class function P_GetPlayerMeleeRange(const AP: Pplayer_t): fixed_t; static;
  end;


implementation

uses
  d_delphi,
  doomdata,
  doomdef,
  deh_main,
  deh_base,
  DelphiDoom.Actions.Intf,
  DelphiDoom.Actions.Mbf21Flags,
  d_event,
{$IFDEF DOOM_OR_STRIFE}
  d_items,
{$ENDIF}
  d_think,
  DelphiDoom.MathCore.Types,
  DelphiDoom.MathCore.VectorMath,
  i_system,
  c_con,
  g_game,
  info,
  info_common,
  info_rnd,
  p_aaptr,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_extra,
  p_friends,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_local,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_map,
  p_maputl,
  p_params,
  p_setup,
  p_sight,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  DelphiDoom.Engine.World.SwitchRules,
  p_switch,
  p_tick,
  p_user,
{$IFDEF HEXEN}
  DelphiDoom.Engine.World.UserRules,
{$ENDIF}
  psi_globals,
  r_renderstyle,
  r_defs,
  r_main,
  r_translations,
  DelphiDoom.Palette.TranslationBlood,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  sc_params,
  sc_tokens,
  sc_states,
  s_sound,
  sounddata,
  sounds,
  m_rnd;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TCommonData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root
      p_console_ref: IEngineConsole = nil;
  end;

//==============================================================================
//
// P_ConfigureConsole
//
//==============================================================================
procedure P_ConfigureConsole(const AConsole: IEngineConsole);
begin
  TCommonData.p_console_ref := AConsole;
end;

//==============================================================================
//
// P_Console
//
//==============================================================================
function P_Console: IEngineConsole;
begin
  if not Assigned(TCommonData.p_console_ref) then
    I_Error('P_ConfigureConsole() was not called: the console is missing');
  result := TCommonData.p_console_ref;
end;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonAttackActionsLocal = class sealed
  public
    class var
      soundtargetex: Pmobj_t;
      healtryx, healtryy: integer;
      healerobj: Pmobj_t;
      healcorpsehit: Pmobj_t;
      healtryradius: integer;
  public
    class procedure P_DoBulletSlope(AMo: Pmobj_t; const AIgflags: integer); static;
    class procedure P_DoAttack(const AActor: Pmobj_t; const ADomelee, ADomissile: boolean;
      const AMeleedamage: integer; const AMeleesound: integer; const AMissiletype: integer;
      const AMissileheight: integer); static;
  end;

//==============================================================================
// P_DoBulletSlope
//
// P_BulletSlope
// Sets a slope so a near miss is at aproximately
// the height of the intended target
//
//==============================================================================
class procedure TCommonAttackActionsLocal.P_DoBulletSlope(AMo: Pmobj_t; const AIgflags: integer);
var
  LAn: angle_t;
begin
  // see which target is to be aimed at
  LAn := AMo.angle;
  TCommonAttackActions.bulletslope := TMapBaseRoutines.P_AimLineAttack(AMo, LAn, 16 * 64 * FRACUNIT, AIgflags);

  if not Assigned(TMapAim.LineTarget) then
  begin
    LAn := LAn + $4000000;
    TCommonAttackActions.bulletslope := TMapBaseRoutines.P_AimLineAttack(AMo, LAn, 16 * 64 * FRACUNIT, AIgflags);
    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - $8000000;
      TCommonAttackActions.bulletslope := TMapBaseRoutines.P_AimLineAttack(AMo, LAn, 16 * 64 * FRACUNIT, AIgflags);
      if Assigned(AMo.player) then
        if TGameDefState.zaxisshift and (not Assigned(TMapAim.LineTarget)) then
          TCommonAttackActions.bulletslope := (Pplayer_t(AMo.player).lookdir * FRACUNIT) div 173;
    end;
  end;
end;

//==============================================================================
//
// P_BulletSlope
//
//==============================================================================
class procedure TCommonAttackActions.P_BulletSlope(AMo: Pmobj_t);
begin
  if TGameRoutines.G_PlayingEngineVersion >= 207 then
  begin
    TCommonAttackActionsLocal.P_DoBulletSlope(AMo, MF2_EX_FRIEND);
    if not Assigned(TMapAim.LineTarget) then
      TCommonAttackActionsLocal.P_DoBulletSlope(AMo, 0);
  end
  else
    TCommonAttackActionsLocal.P_DoBulletSlope(AMo, 0);
end;

//==============================================================================
//
// P_CheckStateParams
//
//==============================================================================
class function TCommonStateParamActions.P_CheckStateParams(AActor: Pmobj_t; const ANumparms: integer = -1; const AFlags: Cardinal = 0): boolean;
begin
  if ANumparms = 0 then
  begin
    if AActor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
    begin
      I_Warning('P_CheckStateParams(): Expected params can not be 0 in actor "%s"'#13#10, [TInfoCommonRoutines.Info_GetMobjName(AActor.info)]);
      AActor.state.flags_ex := AActor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
    end;
    result := false;
    exit;
  end;

  if not Assigned(AActor.state.params) then
  begin
    if AActor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
    begin
      I_Warning('P_CheckStateParams(): Parameter list is null in actor "%s"', [TInfoCommonRoutines.Info_GetMobjName(AActor.info)]);
      if ANumparms > 0 then
        I_Warning(', %d parameters expected', [ANumparms]);
      I_Warning(#13#10);
      AActor.state.flags_ex := AActor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
    end;
    result := false;
    exit;
  end;

  if ANumparms <> -1 then
  begin
    if (AFlags = 0) and (AActor.state.params.Count <> ANumparms) then
    begin
      if AActor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
      begin
        I_Warning('P_CheckStateParams(): Parameter list has %d parameters, but %d parameters expected in actor "%s"'#13#10, [AActor.state.params.Count, ANumparms, TInfoCommonRoutines.Info_GetMobjName(AActor.info)]);
        AActor.state.flags_ex := AActor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
      end;
      result := false;
      exit;
    end
    else if (AFlags and CSP_AT_LEAST <> 0) and (AActor.state.params.Count < ANumparms) then
    begin
      if AActor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
      begin
        I_Warning('P_CheckStateParams(): Parameter list has %d parameters, but at least %d parameters expected in actor "%s"'#13#10, [AActor.state.params.Count, ANumparms, TInfoCommonRoutines.Info_GetMobjName(AActor.info)]);
        AActor.state.flags_ex := AActor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
      end;
      result := false;
      exit;
    end
    else if (AFlags and CSP_AT_MOST <> 0) and (AActor.state.params.Count > ANumparms) then
    begin
      if AActor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
      begin
        I_Warning('P_CheckStateParams(): Parameter list has %d parameters, but at most %d parameters expected in actor "%s"'#13#10, [AActor.state.params.Count, ANumparms, TInfoCommonRoutines.Info_GetMobjName(AActor.info)]);
        AActor.state.flags_ex := AActor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
      end;
      result := false;
      exit;
    end;
  end;

  result := true;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoTo(propability, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoTo(AActor: Pmobj_t);
var
  LPropability: integer;
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  LPropability := AActor.state.params.IntVal[0];  // JVAL simple integer values are precalculated

  if TEngineRandomRoutines.N_Random < LPropability then
  begin
    if not AActor.state.params.IsComputed[1] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[1]);
      AActor.state.params.IntVal[1] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[1];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// A_GoToIfCloser(distancetotarget: float, newstate: integer)
// Jump conditionally to another state if distance to target is closer to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCloser(AActor: Pmobj_t);
var
  LDist: fixed_t;
  LTarget: Pmobj_t;
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.player) then
    LTarget := AActor.target
  else
  begin
    // Does the player aim at something that can be shot?
    TCommonAttackActions.P_BulletSlope(AActor);
    LTarget := TMapAim.LineTarget;
  end;

  // No target - no jump
  if not Assigned(LTarget) then
    exit;

  LDist := AActor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y) < LDist then
  begin
    if not AActor.state.params.IsComputed[1] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[1]);
      AActor.state.params.IntVal[1] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[1];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// A_GoToIfHealthLower(health: integer; newstate: integer)
// Jump conditionally to another state if health is lower to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfHealthLower(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if AActor.health < AActor.state.params.IntVal[0] then
  begin
    if not AActor.state.params.IsComputed[1] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[1]);
      AActor.state.params.IntVal[1] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[1];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_ConsoleCommand
//
//==============================================================================
class procedure TCommonStateParamActions.A_ConsoleCommand(AActor: Pmobj_t);
var
  LCmd: string;
  LI: integer;
begin
  if not P_CheckStateParams(AActor) then
    exit;

  LCmd := AActor.state.params.StrVal[0];
  for LI := 1 to AActor.state.params.Count - 1 do
    LCmd := LCmd + ' ' + AActor.state.params.StrVal[LI];

  P_Console.AddCommand(LCmd);
end;

//==============================================================================
//
// A_SetFrightened
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFrightened(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_FRIGHTENED;
end;

//==============================================================================
//
// A_UnSetFrightened
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetFrightened(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_FRIGHTENED;
end;

//==============================================================================
//
// A_SetNoDamage
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetNoDamage(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_NODAMAGE;
end;

//==============================================================================
//
// A_UnSetNoDamage
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetNoDamage(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_NODAMAGE;
end;

//==============================================================================
//
// A_SetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetCustomParam(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor, LSparm);
  if not Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, LSparm, AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, LSparm, LParm.value + AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor, LSparm);
  if Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, LSparm, LParm.value - AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, LSparm, - AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SetTargetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetTargetCustomParam(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor.target, AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddTargetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddTargetCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor.target, LSparm);
  if not Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.target, LSparm, AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.target, LSparm, LParm.value + AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractTargetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractTargetCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor.target, LSparm);
  if Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.target, LSparm, LParm.value - AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.target, LSparm, - AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SetMasterCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMasterCustomParam(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.master) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor.master, AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddMasterCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddMasterCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.master) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor.master, LSparm);
  if not Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.master, LSparm, AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.master, LSparm, LParm.value + AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractMasterCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractMasterCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.master) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor.master, LSparm);
  if Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.master, LSparm, LParm.value - AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.master, LSparm, - AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SetTracerCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetTracerCustomParam(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor.tracer, AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddTracerCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddTracerCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor.tracer, LSparm);
  if not Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.tracer, LSparm, AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.tracer, LSparm, LParm.value + AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractTracerCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractTracerCustomParam(AActor: Pmobj_t);
var
  LParm: Pmobjcustomparam_t;
  LSparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  LSparm := AActor.state.params.StrVal[0];
  LParm := TMobjParamRoutines.P_GetMobjCustomParam(AActor.tracer, LSparm);
  if Assigned(LParm) then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.tracer, LSparm, LParm.value - AActor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(AActor.tracer, LSparm, - AActor.state.params.IntVal[1])
end;

//==============================================================================
//
// JVAL
// Conditionally change state offset
// A_JumpIf(logical expression, offset to jump when true)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIf(AActor: Pmobj_t);
var
  LOffset: integer;
  LBoolret: boolean;
  LN: TDNumberList;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LBoolret := AActor.state.params.BoolVal[0];
  if LBoolret then
  begin
    LN := TDNumberList.Create;
    for LI := 1 to AActor.state.params.Count - 1 do
    begin
      LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[LI]);
      LN.Add(LOffset);
    end;
    if LN.Count > 0 then
    begin
      LOffset := LN.Numbers[TEngineRandomRoutines.N_Random mod LN.Count];
      if @TInfoRoutines.states[LOffset] <> AActor.state then
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
    end;
    LN.Free;
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCustomParam(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCustomParamLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCustomParamGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTargetCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCustomParam(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.target, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTargetCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCustomParamLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.target, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTargetCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCustomParamGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.target, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfMasterCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMasterCustomParam(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.master) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.master, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfMasterCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMasterCustomParamLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.master) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.master, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfMasterCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMasterCustomParamGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.master) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.master, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTracerCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCustomParam(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.tracer) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.tracer, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTracerCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCustomParamLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.tracer) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.tracer, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTracerCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCustomParamGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.tracer) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.tracer, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapStringEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapStringEqual(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[AActor.state.params.StrVal[0]] = AActor.state.params.StrVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapStringLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapStringLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[AActor.state.params.StrVal[0]] < AActor.state.params.StrVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapStringGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapStringGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[AActor.state.params.StrVal[0]] > AActor.state.params.StrVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapIntegerEqual(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[AActor.state.params.StrVal[0]] = AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapIntegerLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[AActor.state.params.StrVal[0]] < AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapIntegerGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[AActor.state.params.StrVal[0]] > AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapFloatEqual(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[AActor.state.params.StrVal[0]] = AActor.state.params.FloatVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapFloatLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[AActor.state.params.StrVal[0]] < AActor.state.params.FloatVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapFloatGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[AActor.state.params.StrVal[0]] > AActor.state.params.FloatVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldStringEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldStringEqual(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[AActor.state.params.StrVal[0]] = AActor.state.params.StrVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldStringLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldStringLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[AActor.state.params.StrVal[0]] < AActor.state.params.StrVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldStringGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldStringGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[AActor.state.params.StrVal[0]] > AActor.state.params.StrVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldIntegerEqual(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[AActor.state.params.StrVal[0]] = AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldIntegerLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[AActor.state.params.StrVal[0]] < AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldIntegerGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[AActor.state.params.StrVal[0]] > AActor.state.params.IntVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldFloatEqual(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[AActor.state.params.StrVal[0]] = AActor.state.params.FloatVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldFloatLess(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[AActor.state.params.StrVal[0]] < AActor.state.params.FloatVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldFloatGreater(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[AActor.state.params.StrVal[0]] > AActor.state.params.FloatVal[1] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[2]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCustomParam(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCustomParamLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCustomParamGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTargetCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTargetCustomParam(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.target, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTargetCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTargetCustomParamLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.target, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTargetCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTargetCustomParamGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.target, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMasterCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMasterCustomParam(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.master) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.master, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMasterCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMasterCustomParamLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.master) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.master, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMasterCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMasterCustomParamGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.master) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.master, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTracerCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTracerCustomParam(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.tracer) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.tracer, AActor.state.params.StrVal[0]) = AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTracerCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTracerCustomParamLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.tracer) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.tracer, AActor.state.params.StrVal[0]) < AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTracerCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTracerCustomParamGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not Assigned(AActor.tracer) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor.tracer, AActor.state.params.StrVal[0]) > AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMapStringEqual(map variable, value of map variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapStringEqual(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[AActor.state.params.StrVal[0]] = AActor.state.params.StrVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMapStringLess(map variable, value of map variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapStringLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[AActor.state.params.StrVal[0]] < AActor.state.params.StrVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMapStringGreater(map variable, value of map variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapStringGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[AActor.state.params.StrVal[0]] > AActor.state.params.StrVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapIntegerEqual(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[AActor.state.params.StrVal[0]] = AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapIntegerLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[AActor.state.params.StrVal[0]] < AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapIntegerGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[AActor.state.params.StrVal[0]] > AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapFloatEqual(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[AActor.state.params.StrVal[0]] = AActor.state.params.FloatVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapFloatLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[AActor.state.params.StrVal[0]] < AActor.state.params.FloatVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapFloatGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[AActor.state.params.StrVal[0]] > AActor.state.params.FloatVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfWorldStringEqual(World variable, value of World variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldStringEqual(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[AActor.state.params.StrVal[0]] = AActor.state.params.StrVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfWorldStringLess(World variable, value of World variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldStringLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[AActor.state.params.StrVal[0]] < AActor.state.params.StrVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfWorldStringGreater(World variable, value of World variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldStringGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[AActor.state.params.StrVal[0]] > AActor.state.params.StrVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldIntegerEqual(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[AActor.state.params.StrVal[0]] = AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldIntegerLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[AActor.state.params.StrVal[0]] < AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldIntegerGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[AActor.state.params.StrVal[0]] > AActor.state.params.IntVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldFloatEqual(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[AActor.state.params.StrVal[0]] = AActor.state.params.FloatVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldFloatLess(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[AActor.state.params.StrVal[0]] < AActor.state.params.FloatVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldFloatGreater(AActor: Pmobj_t);
var
  LNewstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[AActor.state.params.StrVal[0]] > AActor.state.params.FloatVal[1] then
  begin
    if not AActor.state.params.IsComputed[2] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_CustomSound1
//
//==============================================================================
class procedure TCommonSoundActions.A_CustomSound1(AMo: Pmobj_t);
begin
  if AMo.info.customsound1 <> 0 then
  begin
    if AMo.flags_ex and MF_EX_RANDOMCUSTOMSOUND1 <> 0 then
      A_RandomCustomSound1(AMo)
    else
      TSoundRoutines.S_StartSound(AMo, AMo.info.customsound1);
  end;
end;

//==============================================================================
//
// A_CustomSound2
//
//==============================================================================
class procedure TCommonSoundActions.A_CustomSound2(AMo: Pmobj_t);
begin
  if AMo.info.customsound2 <> 0 then
  begin
    if AMo.flags_ex and MF_EX_RANDOMCUSTOMSOUND2 <> 0 then
      A_RandomCustomSound2(AMo)
    else
      TSoundRoutines.S_StartSound(AMo, AMo.info.customsound2);
  end;
end;

//==============================================================================
//
// A_CustomSound3
//
//==============================================================================
class procedure TCommonSoundActions.A_CustomSound3(AMo: Pmobj_t);
begin
  if AMo.info.customsound3 <> 0 then
  begin
    if AMo.flags_ex and MF_EX_RANDOMCUSTOMSOUND3 <> 0 then
      A_RandomCustomSound3(AMo)
    else
      TSoundRoutines.S_StartSound(AMo, AMo.info.customsound3);
  end;
end;

//==============================================================================
//
// P_RandomSound
//
//==============================================================================
class procedure TCommonSoundActions.P_RandomSound(const AActor: Pmobj_t; const ASoundnum: integer);
var
  LRandomlist: TDNumberList;
  LRndidx: integer;
begin
  if ASoundnum <> 0 then
  begin
    LRandomlist := TSoundsRoutines.S_GetRandomSoundList(ASoundnum);
    if Assigned(LRandomlist) then
    begin
      if LRandomlist.Count > 0 then
      begin
        LRndidx := TEngineRandomRoutines.N_Random mod LRandomlist.Count;
        TSoundRoutines.S_StartSound(AActor, LRandomlist[LRndidx]);
      end
      else
      // JVAL: This should never happen, see S_GetRandomSoundList() in sounds.pas
        I_Error('P_RandomSound(): Random list is empty for sound no %d', [ASoundnum]);
    end;
  end;
end;

//==============================================================================
//
// A_RandomPainSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomPainSound(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLPAIN <> 0 then
    P_RandomSound(nil, AActor.info.painsound)
  else
    P_RandomSound(AActor, AActor.info.painsound);
end;

//==============================================================================
//
// A_RandomSeeSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomSeeSound(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLSEE <> 0 then
    P_RandomSound(nil, AActor.info.seesound)
  else
    P_RandomSound(AActor, AActor.info.seesound);
end;

//==============================================================================
//
// A_RandomAttackSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomAttackSound(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLATTACK <> 0 then
    P_RandomSound(nil, AActor.info.attacksound)
  else
    P_RandomSound(AActor, AActor.info.attacksound);
end;

//==============================================================================
//
// A_RandomDeathSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomDeathSound(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLDEATH <> 0 then
    P_RandomSound(nil, AActor.info.deathsound)
  else
    P_RandomSound(AActor, AActor.info.deathsound);
end;

//==============================================================================
//
// A_RandomActiveSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomActiveSound(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLACTIVE <> 0 then
    P_RandomSound(nil, AActor.info.activesound)
  else
    P_RandomSound(AActor, AActor.info.activesound);
end;

//==============================================================================
//
// A_RandomRipSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomRipSound(AActor: Pmobj_t);
begin
  if AActor.flags4_ex and MF4_EX_FULLVOLRIP <> 0 then
    P_RandomSound(nil, AActor.info.ripsound)
  else
    P_RandomSound(AActor, AActor.info.ripsound);
end;

//==============================================================================
//
// A_RandomCustomSound1
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound1(AActor: Pmobj_t);
begin
  P_RandomSound(AActor, AActor.info.customsound1);
end;

//==============================================================================
//
// A_RandomCustomSound2
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound2(AActor: Pmobj_t);
begin
  P_RandomSound(AActor, AActor.info.customsound2);
end;

//==============================================================================
//
// A_RandomCustomSound3
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound3(AActor: Pmobj_t);
begin
  P_RandomSound(AActor, AActor.info.customsound3);
end;

//==============================================================================
//
// A_RandomCustomSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound(AActor: Pmobj_t);
var
  LList: TDNumberList;
  LRndidx: integer;
begin
  LList := TDNumberList.Create;
  try
    if AActor.info.customsound1 > 0 then
      LList.Add(AActor.info.customsound1);
    if AActor.info.customsound2 > 0 then
      LList.Add(AActor.info.customsound2);
    if AActor.info.customsound3 > 0 then
      LList.Add(AActor.info.customsound3);
    if LList.Count > 0 then
    begin
      LRndidx := TEngineRandomRoutines.N_Random mod LList.Count;
      P_RandomSound(AActor, LList[LRndidx]);
    end;
  finally
    LList.Free;
  end;
end;

//==============================================================================
//
// A_RandomMeleeSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomMeleeSound(AActor: Pmobj_t);
begin
  P_RandomSound(AActor, AActor.info.meleesound);
end;

//==============================================================================
//
// JVAL
// Play a sound
// A_Playsound(soundname)
//
//==============================================================================
class procedure TCommonSoundActions.A_Playsound(AActor: Pmobj_t);
var
  LSndidx: integer;
begin
  // JVAL: 20210109 - DEHEXTRA support
  if not Assigned(AActor.state.params) then
  begin
    if AActor.state.misc2 <> 0 then
      TSoundRoutines.S_StartSound(nil, AActor.state.misc1)
    else
      TSoundRoutines.S_StartSound(AActor, AActor.state.misc1);
    exit;
  end;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LSndidx := AActor.state.params.IntVal[0]
  else
  begin
    LSndidx := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[0]);
    AActor.state.params.IntVal[0] := LSndidx;
  end;

  if LSndidx > 0 then
    TSoundRoutines.S_StartSound(AActor, LSndidx);
end;

//==============================================================================
//
// A_PlayWeaponsound
//
//==============================================================================
class procedure TCommonSoundActions.A_PlayWeaponsound(AActor: Pmobj_t);
begin
  A_Playsound(AActor);
end;

//==============================================================================
//
// JVAL
// Random sound
// A_RandomSound(sound1, sound2, ...)
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomSound(AActor: Pmobj_t);
var
  LSidxs: TDNumberList;
  LSndidx: integer;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  if AActor.state.params.Count = 0 then // Should never happen
    exit;

  LSidxs := TDNumberList.Create;
  try
    for LI := 0 to AActor.state.params.Count - 1 do
    begin
      if AActor.state.params.IsComputed[LI] then
        LSndidx := AActor.state.params.IntVal[LI]
      else
      begin
        LSndidx := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[LI]);
        AActor.state.params.IntVal[LI] := LSndidx;
      end;
      LSidxs.Add(LSndidx);
    end;
    LSndidx := TEngineRandomRoutines.N_Random mod LSidxs.Count;
    if LSidxs[LSndidx] > 0 then
      TSoundRoutines.S_StartSound(AActor, LSidxs[LSndidx]);
  finally
    LSidxs.Free;
  end;
end;

//==============================================================================
// A_Stop
//
// JVAL
// Set all momentum to zero
//
//==============================================================================
class procedure TCommonMovementActions.A_Stop(AActor: Pmobj_t);
begin
  AActor.momx := 0;
  AActor.momy := 0;
  AActor.momz := 0;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_Jump(propability, offset1, offset2, ....)
//
//==============================================================================
class procedure TCommonJumpActions.A_Jump(AActor: Pmobj_t);
var
  LPropability: integer;
  LOffset: integer;
  LN: TDNumberList;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LPropability := AActor.state.params.IntVal[0];  // JVAL simple integer values are precalculated

  if TEngineRandomRoutines.N_Random < LPropability then
  begin
    LN := TDNumberList.Create;
    for LI := 1 to AActor.state.params.Count - 1 do
    begin
      LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[LI]);
      LN.Add(LOffset);
    end;
    if LN.Count > 0 then
    begin
      LOffset := LN.Numbers[TEngineRandomRoutines.N_Random mod LN.Count];
      if @TInfoRoutines.states[LOffset] <> AActor.state then
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
    end;
    LN.Free;
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSpawnActionsLocal = class sealed
  public
    class procedure P_CustomMissile(const AActor: Pmobj_t; const AMissiletype: integer;
      const ASpawnheight: fixed_t; const ASpawnoffs: fixed_t; const AAngle: angle_t;
      const AAimmode: integer; const APitch: angle_t); static;
  end;

//==============================================================================
//
// P_CustomMissile
//
//==============================================================================
class procedure TCommonSpawnActionsLocal.P_CustomMissile(const AActor: Pmobj_t; const AMissiletype: integer;
  const ASpawnheight: fixed_t; const ASpawnoffs: fixed_t; const AAngle: angle_t;
  const AAimmode: integer; const APitch: angle_t);
var
  LMissile: Pmobj_t;
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
  LVx, LVz: fixed_t;
  LVelocity: TVec3;
  LMissilespeed: fixed_t;
  LOwner: Pmobj_t;
  LPitchang: angle_t;
begin
  if AMissiletype < 0 then
    exit;

  if TInfoRoutines.mobjinfo[AMissiletype].speed < 2048 then
    TInfoRoutines.mobjinfo[AMissiletype].speed := TInfoRoutines.mobjinfo[AMissiletype].speed * FRACUNIT;  // JVAL fix me!!!
  if (Assigned(AActor.target)) or (AAimmode = 2) then
  begin
    LAng := (AActor.angle - ANG90) shr ANGLETOFINESHIFT;
    LX := TEngineFixedRoutines.FixedMul(ASpawnoffs, TEngineTableRoutines.finecosine[LAng]);
    LY := TEngineFixedRoutines.FixedMul(ASpawnoffs, TEngineTableRoutines.finesine[LAng]);
    if AAimmode <> 0 then
      LZ := ASpawnheight
    else
      LZ := ASpawnheight - 32 * FRACUNIT;
    case AAimmode of
      1:
        begin
          LMissile := TMobjBaseRoutines.P_SpawnMissileXYZ(AActor.x + LX, AActor.y + LY, AActor.z + LZ, AActor, AActor.target, AMissiletype);
        end;
      2:
        begin
          LMissile := TMobjBaseRoutines.P_SpawnMissileAngleZ(AActor, AActor.z + LZ, AMissiletype, AActor.angle, 0, 0);

          // It is not necessary to use the correct angle here.
          // The only important thing is that the horizontal momentum is correct.
          // Therefore use 0 as the missile's angle and simplify the calculations accordingly.
          // The actual momentum vector is set below.
          if Assigned(LMissile) then
          begin
            LPitchang := APitch shr ANGLETOFINESHIFT;
            LVx := TEngineTableRoutines.finecosine[LPitchang];
            LVz := TEngineTableRoutines.finesine[LPitchang];
            LMissile.momx := TEngineFixedRoutines.FixedMul(LVx, LMissile.info.speed);
            LMissile.momy := 0;
            LMissile.momz := TEngineFixedRoutines.FixedMul(LVz, LMissile.info.speed);
          end;
        end;
      else
      begin
        inc(AActor.x, LX);
        inc(AActor.y, LY);
        inc(AActor.z, LZ);
        LMissile := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, AMissiletype);
        dec(AActor.x, LX);
        dec(AActor.y, LY);
        dec(AActor.z, LZ);

      end;
    end;  // case

    if Assigned(LMissile) then
    begin
      // Use the actual momentum instead of the missile's Speed property
      // so that this can handle missiles with a high vertical velocity
      // component properly.
      LVelocity[0] := LMissile.momx;
      LVelocity[1] := LMissile.momy;
      LVelocity[2] := 0.0;

      LMissilespeed := round(TVectorMath.Length3(LVelocity));

      LMissile.angle := LMissile.angle + AAngle;
      LAng := LMissile.angle shr ANGLETOFINESHIFT;
      LMissile.momx := TEngineFixedRoutines.FixedMul(LMissilespeed, TEngineTableRoutines.finecosine[LAng]);
      LMissile.momy := TEngineFixedRoutines.FixedMul(LMissilespeed, TEngineTableRoutines.finesine[LAng]);

      // handle projectile shooting projectiles - track the
      // links back to a real owner
      if (AActor.flags and MF_MISSILE <> 0) or (AAimmode and 4 <> 0) then
      begin
        LOwner := AActor;
        while (LOwner.flags and MF_MISSILE <> 0) and (Assigned(LOwner.target)) do
          LOwner := LOwner.target;
         LMissile.target := LOwner;
        // automatic handling of seeker missiles
        if AActor.flags_ex and LMissile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
          LMissile.tracer := AActor.tracer;
      end
      else if LMissile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
      // automatic handling of seeker missiles
        LMissile.tracer := AActor.target;

    end;
  end;
end;

//==============================================================================
//
// JVAL
// Custom missile, based on A_CustomMissile() of ZDoom
// A_CustomMissile(type, height, offset, angle, aimmode, pitch)
//
//==============================================================================
class procedure TCommonSpawnActions.A_CustomMissile(AActor: Pmobj_t);
var
  LMobjNo: integer;
  LSpawnheight: fixed_t;
  LSpawnoffs: fixed_t;
  LAngle: angle_t;
  LAimmode: integer;
  LPitch: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobjNo := AActor.state.params.IntVal[0]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_CustomMissile(): Unknown missile %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  LSpawnheight := AActor.state.params.FixedVal[1];
  LSpawnoffs := AActor.state.params.FixedVal[2];
  LAngle := ANG1 * AActor.state.params.IntVal[3];
  LAimmode := AActor.state.params.IntVal[4] and 3;
  LPitch := ANG1 * AActor.state.params.IntVal[5];

  TCommonSpawnActionsLocal.P_CustomMissile(AActor, LMobjNo, LSpawnheight, LSpawnoffs, LAngle, LAimmode, LPitch);
end;

//==============================================================================
//
// JVAL
// Standard random missile procedure
// A_RandomMissile(type1, type2, type3, ...)
//
//==============================================================================
class procedure TCommonSpawnActions.A_RandomMissile(AActor: Pmobj_t);
var
  LRidx: integer;
  LMobjNo: integer;
  LSpawnheight: fixed_t;
  LSpawnoffs: integer;
  LAngle: angle_t;
  LMissile: Pmobj_t;
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
  LVelocity: TVec3;
  LMissilespeed: fixed_t;
  LOwner: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  // Random index
  LRidx := TEngineRandomRoutines.N_Random mod AActor.state.params.Count;

  if AActor.state.params.IsComputed[LRidx] then
    LMobjNo := AActor.state.params.IntVal[LRidx]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[LRidx]);
    AActor.state.params.IntVal[LRidx] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_RandomMissile(): Unknown missile %s'#13#10, [AActor.state.params.StrVal[LRidx]]);
    exit;
  end;

  if TInfoRoutines.mobjinfo[LMobjNo].speed < 2048 then
    TInfoRoutines.mobjinfo[LMobjNo].speed := TInfoRoutines.mobjinfo[LMobjNo].speed * FRACUNIT;  // JVAL fix me!!!
  LSpawnheight := 0;
  LSpawnoffs := 0;
  LAngle := 0;

  if Assigned(AActor.target) then
  begin
    LAng := (AActor.angle - ANG90) shr ANGLETOFINESHIFT;
    LX := LSpawnoffs * TEngineTableRoutines.finecosine[LAng];
    LY := LSpawnoffs * TEngineTableRoutines.finesine[LAng];
    LZ := (LSpawnheight - 32) * FRACUNIT;
    inc(AActor.x, LX);
    inc(AActor.y, LY);
    inc(AActor.z, LZ);
    LMissile := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, LMobjNo);
    dec(AActor.x, LX);
    dec(AActor.y, LY);
    dec(AActor.z, LZ);

    if Assigned(LMissile) then
    begin
      // Use the actual momentum instead of the missile's Speed property
      // so that this can handle missiles with a high vertical velocity
      // component properly.
      LVelocity[0] := LMissile.momx;
      LVelocity[1] := LMissile.momy;
      LVelocity[2] := 0.0;

      LMissilespeed := round(TVectorMath.Length3(LVelocity));

      LMissile.angle := LMissile.angle + LAngle;
      LAng := LMissile.angle shr ANGLETOFINESHIFT;
      LMissile.momx := TEngineFixedRoutines.FixedMul(LMissilespeed, TEngineTableRoutines.finecosine[LAng]);
      LMissile.momy := TEngineFixedRoutines.FixedMul(LMissilespeed, TEngineTableRoutines.finesine[LAng]);

      LOwner := AActor;
      while (LOwner.flags and MF_MISSILE <> 0) and (Assigned(LOwner.target)) do
        LOwner := LOwner.target;
       LMissile.target := LOwner;
      // automatic handling of seeker missiles
      if AActor.flags_ex and LMissile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
        LMissile.tracer := AActor.tracer;

    end;
  end;
end;

//==============================================================================
//
// A_SpawnItem(type, distance, zheight, angle)
//
//==============================================================================
class procedure TCommonSpawnActions.A_SpawnItem(AActor: Pmobj_t);
var
  LMobjNo: integer;
  LDistance: fixed_t;
  LZheight: fixed_t;
  LMo: Pmobj_t;
  LAng: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobjNo := AActor.state.params.IntVal[0]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_SpawnItem(): Unknown item %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  LDistance := AActor.state.params.FixedVal[1] + AActor.radius + TInfoRoutines.mobjinfo[LMobjNo].radius;

  LZheight := AActor.state.params.FixedVal[2];
  LAng := ANG1 * AActor.state.params.IntVal[3];

  LAng := (LAng + AActor.angle) shr ANGLETOFINESHIFT;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x + TEngineFixedRoutines.FixedMul(LDistance, TEngineTableRoutines.finecosine[LAng]),
                    AActor.y + TEngineFixedRoutines.FixedMul(LDistance, TEngineTableRoutines.finesine[LAng]),
                    AActor.z{ - actor.floorz }+ LZheight, LMobjNo);
  if Assigned(LMo) then
    LMo.angle := AActor.angle;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonGameDependentActionsLocal = class sealed
  public
    class function InitSpawnedItem(const self, AMo: Pmobj_t; AFlags: integer): boolean; static;
    class procedure P_TransferFriendliness(const ASrc, ADest: Pmobj_t); static;
    class procedure P_SetMBF21Flags(const AM: Pmobj_t; const ABits, AMbf21bits: integer); static;
    class procedure P_UnSetMBF21Flags(const AM: Pmobj_t; const ABits, AMbf21bits: integer); static;
    class function P_CheckMBF21Flags(const AM: Pmobj_t; const ABits, AMbf21bits: integer): boolean; static;
  end;

//==============================================================================
//
// InitSpawnedItem
//
//==============================================================================
class function TCommonGameDependentActionsLocal.InitSpawnedItem(const self, AMo: Pmobj_t; AFlags: integer): boolean;
const
  MAXLOOP = 64;
var
  LOriginator: Pmobj_t;
  LLoop: integer;
begin
  if not Assigned(AMo) then
  begin
    result := false;
    exit;
  end;

  // JVAL: 20211118 - Dropped flag
  if AFlags and SIXF_DROPPED <> 0 then
{$IFDEF HEXEN}
    AMo.flags2 := AMo.flags2 or MF2_DROPPED;
{$ELSE}
    AMo.flags := AMo.flags or MF_DROPPED;
{$ENDIF}

  if AFlags and SIXF_TRANSFERTRANSLATION <> 0 then
    AMo.flags := (AMo.flags and not MF_TRANSLATION) or (self.flags and MF_TRANSLATION);

  if AFlags and SIXF_TRANSFERPOINTERS <> 0 then
  begin
    AMo.target := self.target;
    AMo.master := self.master; // This will be overridden later if SIXF_SETMASTER is set
    AMo.tracer := self.tracer;
  end;

  LOriginator := self;

  if AFlags and SIXF_ORIGINATOR = 0 then
  begin
    LLoop := 0;
    while Assigned(LOriginator) do
    begin
      if LOriginator.flags and MF_MISSILE = 0 then
        break;
      if LLoop = MAXLOOP then
        break;
      LOriginator := LOriginator.target;
      inc(LLoop);
    end;
  end;

  if AFlags and SIXF_TELEFRAG <> 0 then
  begin
    TMapBaseRoutines.P_TeleportMove(AMo, AMo.x, AMo.y);
    // This is needed to ensure consistent behavior.
    // Otherwise it will only spawn if nothing gets telefragged
    AFlags := AFlags or SIXF_NOCHECKPOSITION;
  end;

  if TInfoRandomRoutines.Info_IsMonster(AMo._type) then
  begin
    if (AFlags and SIXF_NOCHECKPOSITION = 0) and not TMapBaseRoutines.P_TestMobjLocation(AMo) then
    begin
      // The monster is blocked so don't spawn it at all!
      TMobjBaseRoutines.P_RemoveMobj(AMo);
      result := false;
      exit;
    end
    else if (Assigned(LOriginator)) and (AFlags and SIXF_NOPOINTERS = 0) then
      TCommonGameDependentActions.P_CopyFriendliness(LOriginator, AMo);
  end
  else if AFlags and SIXF_TRANSFERPOINTERS <> 0 then
  begin
    // If this is a missile or something else set the target to the originator
    if Assigned(LOriginator) then
      AMo.target := LOriginator
    else
      AMo.target := self;
  end;

  if AFlags and SIXF_NOPOINTERS <> 0 then
  begin
    //[MC]Intentionally eliminate pointers. Overrides TRANSFERPOINTERS, but is overridden by SETMASTER/TARGET/TRACER.
    AMo.target := nil;
    AMo.master := nil;
    AMo.tracer := nil;
  end;

  if AFlags and SIXF_SETMASTER <> 0 then
  begin
    // don't let it attack you (optional)!
    AMo.master := LOriginator;
  end;

  if AFlags and SIXF_SETTARGET <> 0 then
  begin
    AMo.target := LOriginator;
  end;

  if AFlags and SIXF_SETTRACER <> 0 then
  begin
    AMo.tracer := LOriginator;
  end;

  if AFlags and SIXF_TRANSFERSCALE <> 0 then
  begin
    AMo.scale := self.scale;
  end;

  if AFlags and SIXF_TRANSFERAMBUSHFLAG <> 0 then
  begin
    AMo.flags := (AMo.flags and not MF_AMBUSH) or (self.flags and MF_AMBUSH);
  end;

{$IFDEF HEXEN}
  if AFlags and SIXF_CLEARCALLERTID <> 0 then
  begin
    TMobjRoutines.P_RemoveMobjFromTIDList(self);
    self.tid := 0;
    TMobjRoutines.P_InsertMobjIntoTIDList(self, 0); // ?
  end;
{$ENDIF}

  if AFlags and SIXF_TRANSFERSPECIAL <> 0 then
  begin
    AMo.special := self.special;
    AMo.args := self.args;
  end;

  if AFlags and SIXF_CLEARCALLERSPECIAL <> 0 then
  begin
    self.special := 0;
    FillChar(self.args, SizeOf(self.args), Chr(0));
  end;

  if AFlags and SIXF_TRANSFERALPHA <> 0 then
  begin
    AMo.alpha := self.alpha;
  end;

  if AFlags and SIXF_TRANSFERRENDERSTYLE <> 0 then
  begin
    AMo.RenderStyle := self.RenderStyle;
  end;

  if AFlags and SIXF_TRANSFERSPRITEFRAME <> 0 then
  begin
    AMo.sprite := self.sprite;
    AMo.frame := self.frame;
  end;

  if AFlags and SIXF_ISTARGET <> 0 then
  begin
    self.target := AMo;
  end;

  if AFlags and SIXF_ISMASTER <> 0 then
  begin
    self.master := AMo;
  end;

  if AFlags and SIXF_ISTRACER <> 0 then
  begin
    self.tracer := AMo;
  end;

  result := true;
end;

//==============================================================================
//
// A_SpawnItemEx(type, xofs, yofs, zofs, momx, momy, momz, Angle, flags, chance)
//
// type -> parm0
// xofs -> parm1
// yofs -> parm2
// zofs -> parm3
// momx -> parm4
// momy -> parm5
// momz -> parm6
// Angle -> parm7
// flags -> parm8
// chance -> parm9
//
//==============================================================================
class procedure TCommonSpawnActions.A_SpawnItemEx(AActor: Pmobj_t);
var
  LMobjNo: integer;
  LX, LY: fixed_t;
  LXofs, LYofs, LZofs: fixed_t;
  LMomx, LMomy, LMomz: fixed_t;
  LNewxmom: fixed_t;
  LMo: Pmobj_t;
  LAng, LPang1: angle_t;
  LFlags: integer;
  LChance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LChance := AActor.state.params.IntVal[9];

  if (LChance > 0) and (LChance < TEngineRandomRoutines.N_Random) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobjNo := AActor.state.params.IntVal[0]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_SpawnItemEx(): Unknown item %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  // JVAL 20180222 -> IntVal changed to FixedVal
  LXofs := AActor.state.params.FixedVal[1];
  LYofs := AActor.state.params.FixedVal[2];
  LZofs := AActor.state.params.FixedVal[3];
  LMomx := AActor.state.params.FixedVal[4];
  LMomy := AActor.state.params.FixedVal[5];
  LMomz := AActor.state.params.FixedVal[6];
  LPang1 := round(AActor.state.params.FloatVal[7] * ANG1);
  LFlags := AActor.state.params.IntVal[8];

  if LFlags and SIXF_ABSOLUTEANGLE = 0 then
    LPang1 := LPang1 + AActor.angle;

  LAng := LPang1 shr ANGLETOFINESHIFT;

  if LFlags and SIXF_ABSOLUTEPOSITION <> 0 then
  begin
    LX := AActor.x + LXofs;
    LY := AActor.y + LYofs;
  end
  else
  begin
    // in relative mode negative y values mean 'left' and positive ones mean 'right'
    // This is the inverse orientation of the absolute mode!
    LX := AActor.x + TEngineFixedRoutines.FixedMul(LXofs, TEngineTableRoutines.finecosine[LAng]) + TEngineFixedRoutines.FixedMul(LYofs, TEngineTableRoutines.finesine[LAng]);
    LY := AActor.y + TEngineFixedRoutines.FixedMul(LXofs, TEngineTableRoutines.finesine[LAng]) - TEngineFixedRoutines.FixedMul(LYofs, TEngineTableRoutines.finecosine[LAng]);
  end;

  if LFlags and SIXF_ABSOLUTEMOMENTUM = 0 then
  begin
    // Same orientation issue here!
    LNewxmom := TEngineFixedRoutines.FixedMul(LMomx, TEngineTableRoutines.finecosine[LAng]) + TEngineFixedRoutines.FixedMul(LMomy, TEngineTableRoutines.finesine[LAng]);
    LMomy := TEngineFixedRoutines.FixedMul(LMomx, TEngineTableRoutines.finesine[LAng]) - TEngineFixedRoutines.FixedMul(LMomy, TEngineTableRoutines.finecosine[LAng]);
    LMomx := LNewxmom;
  end;

  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.z + LZofs, LMobjNo);

  if Assigned(LMo) then
  begin
    LMo.angle := ang1;
    TCommonGameDependentActionsLocal.InitSpawnedItem(AActor, LMo, LFlags);
    if LFlags and SIXF_MULTIPLYSPEED <> 0 then
    begin
      if LMo.info.speed < 64 then
      begin
        LMo.momx := LMomx * LMo.info.speed;
        LMo.momy := LMomy * LMo.info.speed;
        LMo.momz := LMomz * LMo.info.speed;
      end
      else
      begin
        LMo.momx := TEngineFixedRoutines.FixedMul(LMomx, LMo.info.speed);
        LMo.momy := TEngineFixedRoutines.FixedMul(LMomy, LMo.info.speed);
        LMo.momz := TEngineFixedRoutines.FixedMul(LMomz, LMo.info.speed);
      end;
    end
    else
    begin
      LMo.momx := LMomx;
      LMo.momy := LMomy;
      LMo.momz := LMomz;
    end;
  end;
end;

//==============================================================================
//
// Generic seeker missile function
//
// A_SeekerMissile(threshold: angle; turnMax: angle)
//
//==============================================================================
class procedure TCommonSpawnActions.A_SeekerMissile(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  TMobjBaseRoutines.P_SeekerMissile(AActor, AActor.state.params.IntVal[0] * ANG1, AActor.state.params.IntVal[1] * ANG1);
end;

//==============================================================================
//
// A_CStaffMissileSlither
//
//==============================================================================
class procedure TCommonGameDependentActions.A_CStaffMissileSlither(AActor: Pmobj_t);
var
  LNewX, LNewY: fixed_t;
  LWeaveXY: integer;
  LAngle: angle_t;
begin
  LWeaveXY :=
{$IFDEF HEXEN}AActor.special2
{$ELSE}AActor.bob
{$ENDIF};
  LAngle := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  LNewX := AActor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY]);
  LNewY := AActor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY]);
  LWeaveXY := (LWeaveXY + 3) and 63;
  LNewX := LNewX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY]);
  LNewY := LNewY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY]);
  TMapBaseRoutines.P_TryMove(AActor, LNewX, LNewY);
{$IFDEF HEXEN}AActor.special2
{$ELSE}AActor.bob
{$ENDIF} := LWeaveXY;
end;

//==============================================================================
//
// A_SetTranslucent
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetTranslucent(AActor: Pmobj_t);
var
  LNewstyle: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  AActor.alpha := AActor.state.params.FixedVal[0];

  if AActor.alpha <= 0 then
  begin
    AActor.renderstyle := mrs_normal;
    AActor.flags := AActor.flags or MF_SHADOW;
    AActor.alpha := 0;
  end
  else if AActor.alpha >= FRACUNIT then
  begin
    AActor.renderstyle := mrs_normal;
    AActor.flags := AActor.flags and not MF_SHADOW;
    AActor.alpha := FRACUNIT;
  end
  else
  begin
    if AActor.renderstyle = mrs_normal then
      AActor.renderstyle := mrs_translucent;
  end;

  if AActor.state.params.Count = 1 then
    Exit;

  if not AActor.state.params.IsComputed[1] then
    AActor.state.params.IntVal[1] := Ord(TRendererRenderStyles.R_GetRenderstyleForName(AActor.state.params.StrVal[1]));

  LNewstyle := AActor.state.params.IntVal[1];
  if LNewstyle = Ord(mrs_translucent) then
  begin
    AActor.renderstyle := mrs_translucent;
    AActor.flags := AActor.flags and not MF_SHADOW;
  end
  else if LNewstyle = Ord(mrs_add) then
  begin
    AActor.renderstyle := mrs_add;
    AActor.flags := AActor.flags and not MF_SHADOW;
  end
  else if LNewstyle = Ord(mrs_subtract) then
  begin
    AActor.renderstyle := mrs_subtract;
    AActor.flags := AActor.flags and not MF_SHADOW;
  end
  else if LNewstyle = Ord(mrs_normal) then
  begin
    AActor.renderstyle := mrs_normal;
    AActor.flags := AActor.flags and not MF_SHADOW;
  end;

end;

//==============================================================================
// A_FadeOut
//
// FadeOut(reduce = 10%)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut(AActor: Pmobj_t);
var
  LReduce: fixed_t;
begin
  LReduce := FRACUNIT div 10;

  if Assigned(AActor.state.params) then
    if AActor.state.params.Count > 0 then
      LReduce := AActor.state.params.FixedVal[0];

  if AActor.renderstyle = mrs_normal then
  begin
    AActor.renderstyle := mrs_translucent;
    AActor.alpha := FRACUNIT;
  end;

  AActor.alpha := AActor.alpha - LReduce;
  if AActor.alpha <= 0 then
    TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonAppearanceActionsLocal = class sealed
  public
    class procedure Do_FadeOut(AActor: Pmobj_t; const AReduce: integer); static;
    class procedure Do_FadeIn(AActor: Pmobj_t; const AIncriment: integer); static;
  end;

//==============================================================================
// Do_FadeOut
//
// reduce -> percentage to reduce fading
//
//==============================================================================
class procedure TCommonAppearanceActionsLocal.Do_FadeOut(AActor: Pmobj_t; const AReduce: integer);
begin
  if AActor.renderstyle = mrs_normal then
  begin
    AActor.renderstyle := mrs_translucent;
    AActor.alpha := FRACUNIT;
  end;

  AActor.alpha := AActor.alpha - (AReduce * FRACUNIT) div 100;
  if AActor.alpha <= 0 then
    TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

//==============================================================================
//
// A_FadeOut10
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut10(AActor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeOut(AActor, 10);
end;

//==============================================================================
//
// A_FadeOut20
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut20(AActor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeOut(AActor, 20);
end;

//==============================================================================
//
// A_FadeOut30
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut30(AActor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeOut(AActor, 30);
end;

//==============================================================================
// A_FadeIn
//
// FadeIn(incriment = 10%)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn(AActor: Pmobj_t);
var
  LIncriment: fixed_t;
begin
  if AActor.renderstyle = mrs_normal then
    exit;

  LIncriment := FRACUNIT div 10;

  if Assigned(AActor.state.params) then
    if AActor.state.params.Count > 0 then
      LIncriment := AActor.state.params.FixedVal[0];

  AActor.alpha := AActor.alpha + LIncriment;
  if AActor.alpha >= FRACUNIT then
  begin
    AActor.renderstyle := mrs_normal;
    AActor.alpha := FRACUNIT;
  end;
end;

//==============================================================================
// Do_FadeIn
//
// incriment -> percentage to inscrease fading
//
//==============================================================================
class procedure TCommonAppearanceActionsLocal.Do_FadeIn(AActor: Pmobj_t; const AIncriment: integer);
begin
  AActor.renderstyle := mrs_translucent;
  AActor.alpha := AActor.alpha + (AIncriment * FRACUNIT) div 100;
  if AActor.alpha > FRACUNIT then
  begin
    AActor.alpha := FRACUNIT;
    AActor.renderstyle := mrs_normal
  end;
end;

//==============================================================================
//
// A_FadeIn10
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn10(AActor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeIn(AActor, 10);
end;

//==============================================================================
//
// A_FadeIn20
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn20(AActor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeIn(AActor, 20);
end;

//==============================================================================
//
// A_FadeIn30
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn30(AActor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeIn(AActor, 30);
end;

//==============================================================================
//
// A_MissileAttack(missilename = actor.info.missiletype)
//
//==============================================================================
class procedure TCommonAttackActions.A_MissileAttack(AActor: Pmobj_t);
var
  LMissile: Pmobj_t;
  LMobjNo: integer;
begin
  LMobjNo := AActor.info.missiletype;

  if Assigned(AActor.state.params) then
  begin
    if AActor.state.params.IsComputed[0] then
      LMobjNo := AActor.state.params.IntVal[0]
    else
    begin
      LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
      AActor.state.params.IntVal[0] := LMobjNo;
    end;
    if LMobjNo = -1 then
    begin
      I_Warning('A_MissileAttack(): Unknown missile %s'#13#10, [AActor.state.params.StrVal[0]]);
      exit;
    end;
  end
  else if LMobjNo <= 0 then
  begin
    I_Warning('A_MissileAttack(): Unknown missile'#13#10);
    exit;
  end;

  if TInfoRoutines.mobjinfo[LMobjNo].speed < 256 then
    TInfoRoutines.mobjinfo[LMobjNo].speed := TInfoRoutines.mobjinfo[LMobjNo].speed * FRACUNIT;  // JVAL fix me!!!

  LMissile := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, LMobjNo);

  if Assigned(LMissile) then
  begin
    if LMissile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
      LMissile.tracer := AActor.target;
  end;

end;

//==============================================================================
//
// A_AdjustSideSpot(sideoffset: float)
//
//==============================================================================
class procedure TCommonMovementActions.A_AdjustSideSpot(AActor: Pmobj_t);
var
  LOffs: fixed_t;
  LAng: angle_t;
  LX, LY: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LOffs := AActor.state.params.Fixedval[0];

  LAng := AActor.angle shr ANGLETOFINESHIFT;

  LX := TEngineFixedRoutines.FixedMul(LOffs, TEngineTableRoutines.finecosine[LAng]);
  LY := TEngineFixedRoutines.FixedMul(LOffs, TEngineTableRoutines.finesine[LAng]);

  AActor.x := AActor.x + LX;
  AActor.y := AActor.y + LY;
end;

//==============================================================================
//
// JVAL
// A_ThrustZ(momz: float)
// Changes z momentum
//
//==============================================================================
class procedure TCommonMovementActions.A_ThrustZ(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.momz := AActor.momz + AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// JVAL
// A_ThrustXY(mom: float; ang: angle)
// Changes x, y momentum
//
//==============================================================================
class procedure TCommonMovementActions.A_ThrustXY(AActor: Pmobj_t);
var
  LAng: angle_t;
  LThrust: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LThrust := AActor.state.params.FixedVal[0];

  LAng := AActor.angle + round(AActor.state.params.FloatVal[1] * ANG1);
  LAng := LAng shr ANGLETOFINESHIFT;

  AActor.momx := AActor.momx + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finecosine[LAng]);
  AActor.momy := AActor.momy + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finesine[LAng]);
end;

//==============================================================================
//
// JVAL
// A_Turn(angle: float)
// Changes the actor's angle
//
//==============================================================================
class procedure TCommonMovementActions.A_Turn(AActor: Pmobj_t);
var
  LAng: angle_t;
begin
  // JVAL: 20210109 - DEHEXTRA support
  if not Assigned(AActor.state.params) then
  begin
    AActor.angle := AActor.angle + AActor.state.misc1 * ANG1;
    exit;
  end;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LAng := round(AActor.state.params.FloatVal[0] * ANG1);
  AActor.angle := AActor.angle + LAng;
end;

//==============================================================================
//
// JVAL
// A_JumpIfCloser(distancetotarget: float, offset: integer)
// Jump conditionally to another state if distance to target is closer to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCloser(AActor: Pmobj_t);
var
  LDist: fixed_t;
  LTarget: Pmobj_t;
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if not Assigned(AActor.player) then
    LTarget := AActor.target
  else
  begin
    // Does the player aim at something that can be shot?
    TCommonAttackActions.P_BulletSlope(AActor);
    LTarget := TMapAim.LineTarget;
  end;

  // No target - no jump
  if not Assigned(LTarget) then
    exit;

  LDist := AActor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y) < LDist then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// JVAL
// A_JumpIfHealthLower(health: integer; offset: integer)
// Jump conditionally to another state if health is lower to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfHealthLower(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  if AActor.health < AActor.state.params.IntVal[0] then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_ScreamAndUnblock
//
//==============================================================================
class procedure TCommonDamageActions.A_ScreamAndUnblock(AActor: Pmobj_t);
begin
  TMonsterBaseActions.A_Scream(AActor);
{$IFDEF HERETIC}
  THereticMonsterActions.A_NoBlocking(AActor);
{$ELSE}
  TExtraRoutines.A_NoBlocking(AActor);
{$ENDIF}
end;

//==============================================================================
//
// A_Missile
//
//==============================================================================
class procedure TCommonStateBitActions.A_Missile(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_MISSILE;
end;

//==============================================================================
//
// A_NoMissile
//
//==============================================================================
class procedure TCommonStateBitActions.A_NoMissile(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_MISSILE;
end;

//
// P_DoNewChaseDir
//
// killough 9/8/98:
//
// Most of P_NewChaseDir(), except for what
// determines the new direction to take
//
const
  opposite: array[0..8] of dirtype_t = (
    DI_WEST, DI_SOUTHWEST, DI_SOUTH, DI_SOUTHEAST,
    DI_EAST, DI_NORTHEAST, DI_NORTH, DI_NORTHWEST, DI_NODIR
  );

  diags: array[0..3] of dirtype_t = (
    DI_NORTHWEST, DI_NORTHEAST, DI_SOUTHWEST, DI_SOUTHEAST
  );

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonMovementActionsLocal = class sealed
  public
    class procedure P_RandomChaseDir(AActor: Pmobj_t); static;
  end;

//==============================================================================
//
// P_RandomChaseDir
//
//==============================================================================
class procedure TCommonMovementActionsLocal.P_RandomChaseDir(AActor: Pmobj_t);
var
  LTurndir, LTdir: integer;
  LOlddir: integer;
  LTurnaround: dirtype_t;
begin
  LOlddir := AActor.movedir;
  LTurnaround := opposite[LOlddir];

  // If the actor elects to continue in its current direction, let it do
  // so unless the way is blocked. Then it must turn.
  if TEngineRandomRoutines.N_Random < 150 then
  begin
    if TEnemyBaseRoutines.P_TryWalk(AActor) then
      exit;
  end;

  LTurndir := 1 - 2 * (TEngineRandomRoutines.N_Random and 1);

  if LOlddir = Ord(DI_NODIR) then
    LOlddir := TEngineRandomRoutines.N_Random and 7;

  LTdir := (Ord(LOlddir) + LTurndir) and 7;
  while LTdir <> LOlddir do
  begin
    if LTdir <> Ord(LTurnaround) then
    begin
      AActor.movedir := LTdir;
      if TEnemyBaseRoutines.P_TryWalk(AActor) then
        exit;
    end;
    LTdir := (LTdir + LTurndir) and 7;
  end;

  if LTurnaround <> DI_NODIR then
  begin
    AActor.movedir := Ord(LTurnaround);
    if TEnemyBaseRoutines.P_TryWalk(AActor) then
    begin
      AActor.movecount := TEngineRandomRoutines.N_Random and 15;
      exit;
    end;
  end;

  AActor.movedir := Ord(DI_NODIR);  // cannot move
end;

//==============================================================================
//
// A_Wander
//
//==============================================================================
class procedure TCommonMovementActions.A_Wander(AActor: Pmobj_t);
var
  LDelta: integer;
begin
  // modify target threshold
  if AActor.threshold <> 0 then
    AActor.threshold := AActor.threshold - 1;

  // turn towards movement direction if not there yet
  if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);

    if LDelta > 0 then
      AActor.angle := AActor.angle - ANG45
    else if LDelta < 0 then
      AActor.angle := AActor.angle + ANG45;
  end;

  dec(AActor.movecount);
  if (AActor.movecount < 0) or TEnemyBaseRoutines.P_Move(AActor) then
  begin
    TCommonMovementActionsLocal.P_RandomChaseDir(AActor);
    AActor.movecount := AActor.movecount + 5;
  end;
end;

//==============================================================================
//
// A_GhostOn
//
//==============================================================================
class procedure TCommonAppearanceActions.A_GhostOn(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SHADOW;
end;

//==============================================================================
//
// A_GhostOff
//
//==============================================================================
class procedure TCommonAppearanceActions.A_GhostOff(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SHADOW;
end;

//==============================================================================
//
// A_Turn5
//
//==============================================================================
class procedure TCommonMovementActions.A_Turn5(AActor: Pmobj_t);
var
  LAng: angle_t;
begin
  LAng := 5 * ANG1;
  AActor.angle := AActor.angle + LAng;
end;

//==============================================================================
//
// A_Turn10
//
//==============================================================================
class procedure TCommonMovementActions.A_Turn10(AActor: Pmobj_t);
var
  LAng: angle_t;
begin
  LAng := 10 * ANG1;
  AActor.angle := AActor.angle + LAng;
end;

//==============================================================================
// A_Blocking
//
// JVAL
// Set blocking flag
//
//==============================================================================
class procedure TCommonStateBitActions.A_Blocking(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SOLID;
end;

//==============================================================================
//
// A_DoNotRunScripts
//
//==============================================================================
class procedure TCommonStateBitActions.A_DoNotRunScripts(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_DONTRUNSCRIPTS;
end;

//==============================================================================
//
// A_DoRunScripts
//
//==============================================================================
class procedure TCommonStateBitActions.A_DoRunScripts(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_DONTRUNSCRIPTS;
end;

//==============================================================================
//
// A_SetDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetDropItem(AActor: Pmobj_t);
var
  LMobjNo: integer;
begin
  if not P_CheckStateParams(AActor, 1) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobjNo := AActor.state.params.IntVal[0]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_SetDropItem(): Unknown item %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  AActor.dropitem := LMobjNo;
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// A_SetDefaultDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetDefaultDropItem(AActor: Pmobj_t);
begin
  AActor.dropitem := 0;
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// A_TargetDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_TargetDropItem(AActor: Pmobj_t);
var
  LMobjNo: integer;
begin
  if not P_CheckStateParams(AActor, 1) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobjNo := AActor.state.params.IntVal[0]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_TargetDropItem(): Unknown item %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  AActor.target.dropitem := LMobjNo;
  AActor.target.flags2_ex := AActor.target.flags2_ex or MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// A_DefaultTargetDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_DefaultTargetDropItem(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  AActor.target.dropitem := 0;
  AActor.target.flags2_ex := AActor.target.flags2_ex and not MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// P_ActorTarget
//
//==============================================================================
class function TCommonStateParamActions.P_ActorTarget(const AActor: Pmobj_t): Pmobj_t;
begin
  if not Assigned(AActor) then
  begin
    result := nil;
    exit;
  end;

  if not Assigned(AActor.player) then
    result := AActor.target
  else
  begin
    // Does the player aim at something that can be shot?
    TCommonAttackActions.P_BulletSlope(AActor);
    result := TMapAim.LineTarget;
  end;
end;

//==============================================================================
//
// A_GlobalEarthQuake (tics: integer);
//
//==============================================================================
class procedure TCommonSearchActions.A_GlobalEarthQuake(AActor: Pmobj_t);
var
  LQtics: integer;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LQtics := AActor.state.params.IntVal[0] * FRACUNIT;
  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
    begin
      TGameSession.Players[LI].quaketics := LQtics;
      TGameSession.Players[LI].quakeintensity := FRACUNIT;
    end;
end;

// A_SetMapStr(var: string; value1: string; [value2: string],...)
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMapStr(AActor: Pmobj_t);
var
  LS: string;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LS := '';
  for LI := 1 to AActor.state.params.Count - 1 do
  begin
    LS := LS + AActor.state.params.StrVal[LI];
    if LI < AActor.state.params.Count - 1 then
      LS := LS + ' ';
  end;

  TScriptGlobalImports.PS_SetMapStr(AActor.state.params.StrVal[0], LS);
end;

// A_SetWorldStr(var: string; value1: string; [value2: string],...)
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetWorldStr(AActor: Pmobj_t);
var
  LS: string;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LS := '';
  for LI := 1 to AActor.state.params.Count - 1 do
  begin
    LS := LS + AActor.state.params.StrVal[LI];
    if LI < AActor.state.params.Count - 1 then
      LS := LS + ' ';
  end;

  TScriptGlobalImports.PS_SetWorldStr(AActor.state.params.StrVal[0], LS);
end;

// A_SetMapInt(var: string; value: integer);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMapInt(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TScriptGlobalImports.PS_SetMapInt(AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

// A_SetWorldInt(var: string; value: integer);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetWorldInt(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TScriptGlobalImports.PS_SetWorldInt(AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

// A_SetMapFloat(var: string; value: float);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMapFloat(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TScriptGlobalImports.PS_SetMapFloat(AActor.state.params.StrVal[0], AActor.state.params.FloatVal[1]);
end;

// A_SetWorldFloat(var: string; value: float);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetWorldFloat(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TScriptGlobalImports.PS_SetWorldFloat(AActor.state.params.StrVal[0], AActor.state.params.FloatVal[1]);
end;

//==============================================================================
//
// A_RandomGoto(state1, state2, ....)
//
//==============================================================================
class procedure TCommonJumpActions.A_RandomGoto(AActor: Pmobj_t);
var
  LNewstate: integer;
  LIdx: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LIdx := TEngineRandomRoutines.N_Random mod AActor.state.params.Count;

  if not AActor.state.params.IsComputed[LIdx] then
  begin
    LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[LIdx]);
    AActor.state.params.IntVal[LIdx] := LNewstate;
  end
  else
    LNewstate := AActor.state.params.IntVal[LIdx];

  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonDamageActionsLocal = class sealed
  public
    class procedure P_SetHealth(const AMo: Pmobj_t; const AH: integer); static;
    class procedure P_DoDamage(const AMo: Pmobj_t; const ADamage: integer); static;
    class function P_DoRemoveThing(const AMo: Pmobj_t; const AFlags: integer): boolean; static;
    class function PIT_HealCheck(AThing: Pmobj_t): boolean; static;
  end;

//==============================================================================
//
// P_SetHealth
//
//==============================================================================
class procedure TCommonDamageActionsLocal.P_SetHealth(const AMo: Pmobj_t; const AH: integer);
var
  LP: Pplayer_t;
begin
  if AMo.health <= 0 then
    exit;

  if AH <= 0 then
  begin
    TInteractionRoutines.P_DamageMobj(AMo, nil, nil, 10000);
    exit;
  end;

  AMo.health := AH;
  LP := AMo.player;
  if Assigned(LP) then
    LP.health := AH;
end;

//==============================================================================
//
// A_ResetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_ResetHealth(AActor: Pmobj_t);
begin
  TCommonDamageActionsLocal.P_SetHealth(AActor, AActor.info.spawnhealth);
end;

//==============================================================================
//
// A_SetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_SetHealth(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  TCommonDamageActionsLocal.P_SetHealth(AActor, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_ResetTargetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_ResetTargetHealth(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
    TCommonDamageActionsLocal.P_SetHealth(AActor.target, AActor.target.info.spawnhealth);
end;

//==============================================================================
//
// A_SetTargetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_SetTargetHealth(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  TCommonDamageActionsLocal.P_SetHealth(AActor.target, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_Recoil
//
//==============================================================================
class procedure TCommonMovementActions.A_Recoil(AActor: Pmobj_t);
var
  LXymom: fixed_t;
  LAngle: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LXymom := AActor.state.params.FixedVal[0];

  LAngle := (AActor.angle + ANG180) shr ANGLETOFINESHIFT;
  AActor.momx := AActor.momx + TEngineFixedRoutines.FixedMul(LXymom, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := AActor.momy + TEngineFixedRoutines.FixedMul(LXymom, TEngineTableRoutines.finesine[LAngle]);
end;

//==============================================================================
//
// A_SetSolid
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetSolid(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SOLID;
end;

//==============================================================================
//
// A_UnSetSolid
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetSolid(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SOLID;
end;

//==============================================================================
//
// A_SetFloat
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFloat(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_FLOAT;
end;

//==============================================================================
//
// A_UnSetFloat
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetFloat(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not (MF_FLOAT or MF_INFLOAT);
end;

//==============================================================================
//
// A_ScaleVelocity(scale: float)
// zDoom compatibility
//
//==============================================================================
class procedure TCommonMovementActions.A_ScaleVelocity(AActor: Pmobj_t);
var
  LScale: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LScale := AActor.state.params.FixedVal[0];

  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.momx, LScale);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.momy, LScale);
  AActor.momz := TEngineFixedRoutines.FixedMul(AActor.momz, LScale);
end;

//==============================================================================
//
// A_ChangeVelocity(velx, vely, velz: float; flags: integer)
// zDoom compatibility
//
//==============================================================================
class procedure TCommonMovementActions.A_ChangeVelocity(AActor: Pmobj_t);
var
  LVx, LVy, LVz: fixed_t;
  LVx1, LVy1: fixed_t;
  LAn: angle_t;
  LSina, LCosa: fixed_t;
  LFlags: integer;
  LStmp: string;
  LSc: TScriptScanner;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LVx := AActor.state.params.FixedVal[0];
  LVy := AActor.state.params.FixedVal[1];
  LVz := AActor.state.params.FixedVal[2];

  if not AActor.state.params.IsComputed[3] then
  begin
    LStmp := AActor.state.params.StrVal[3];
    for LI := 1 to Length(LStmp) do
      if LStmp[LI] = '|' then
        LStmp[LI] := ' ';
    LFlags := 0;
    LSc := TScriptScanner.Create(LStmp, TEngineScannerLog.Create);
    while LSc.GetString do
      LFlags := LFlags or (TTokenList.SC_EvalueateIntToken(LSc.AsString, ['CVF_RELATIVE', 'CVF_REPLACE']) + 1);
    LSc.Free;
    AActor.state.params.IntVal[3] := LFlags;
  end
  else
    LFlags := AActor.state.params.IntVal[3];

  if LFlags and 1 <> 0 then
  begin
    LAn := AActor.angle shr ANGLETOFINESHIFT;
    LSina := TEngineTableRoutines.finesine[LAn];
    LCosa := TEngineTableRoutines.finecosine[LAn];
    LVx1 := LVx;
    LVy1 := LVy;
    LVx := TEngineFixedRoutines.FixedMul(LVx1, LCosa) - TEngineFixedRoutines.FixedMul(LVy1, LSina);
    LVy := TEngineFixedRoutines.FixedMul(LVx1, LSina) + TEngineFixedRoutines.FixedMul(LVy1, LCosa);
  end;

  if LFlags and 2 <> 0 then
  begin
    AActor.momx := LVx;
    AActor.momy := LVy;
    AActor.momz := LVz;
  end
  else
  begin
    AActor.momx := AActor.momx + LVx;
    AActor.momy := AActor.momy + LVy;
    AActor.momz := AActor.momz + LVz;
  end;
end;

//==============================================================================
//
// A_SetPushFactor
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetPushFactor(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.pushfactor := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetScale
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetScale(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.scale := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetGravity
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetGravity(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.gravity := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetFloorBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFloorBounce(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex or MF3_EX_FLOORBOUNCE;
end;

//==============================================================================
//
// A_UnSetFloorBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetFloorBounce(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex and not MF3_EX_FLOORBOUNCE;
end;

//==============================================================================
//
// A_SetCeilingBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetCeilingBounce(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex or MF3_EX_CEILINGBOUNCE;
end;

//==============================================================================
//
// A_UnSetCeilingBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetCeilingBounce(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex and not MF3_EX_CEILINGBOUNCE;
end;

//==============================================================================
//
// A_SetWallBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetWallBounce(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex or MF3_EX_WALLBOUNCE;
end;

//==============================================================================
//
// A_UnSetWallBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetWallBounce(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex and not MF3_EX_WALLBOUNCE;
end;

//==============================================================================
//
// A_GlowLight
//
//==============================================================================
class procedure TCommonAppearanceActions.A_GlowLight(AActor: Pmobj_t);
const
  ACL_NONE = 0;
  ACL_WHITE = 1;
  ACL_RED = 2;
  ACL_GREEN = 3;
  ACL_BLUE = 4;
  ACL_YELLOW = 5;
var
  LScolor: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LScolor := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(AActor.state.params.StrVal[0]));
    if LScolor = 'WHITE' then
      AActor.state.params.IntVal[0] := ACL_WHITE
    else if LScolor = 'RED' then
      AActor.state.params.IntVal[0] := ACL_RED
    else if LScolor = 'GREEN' then
      AActor.state.params.IntVal[0] := ACL_GREEN
    else if LScolor = 'BLUE' then
      AActor.state.params.IntVal[0] := ACL_BLUE
    else if LScolor = 'YELLOW' then
      AActor.state.params.IntVal[0] := ACL_YELLOW
    else
      AActor.state.params.IntVal[0] := ACL_NONE;
  end;

  AActor.flags_ex := AActor.flags_ex and not MF_EX_LIGHT;
  case AActor.state.params.IntVal[0] of
    ACL_WHITE: AActor.flags_ex := AActor.flags_ex or MF_EX_WHITELIGHT;
    ACL_RED: AActor.flags_ex := AActor.flags_ex or MF_EX_REDLIGHT;
    ACL_GREEN: AActor.flags_ex := AActor.flags_ex or MF_EX_GREENLIGHT;
    ACL_BLUE: AActor.flags_ex := AActor.flags_ex or MF_EX_BLUELIGHT;
    ACL_YELLOW: AActor.flags_ex := AActor.flags_ex or MF_EX_YELLOWLIGHT;
  end;
end;

//==============================================================================
//
// P_TicsFromState
//
//==============================================================================
class function TCommonStateParamActions.P_TicsFromState(const ASt: Pstate_t): integer;
begin
  if ASt.flags_ex and MF_EX_STATE_RANDOM_SELECT <> 0 then
  begin
    if TEngineRandomRoutines.P_Random < 128 then
      result := ASt.tics
    else
      result := ASt.tics2;
  end
  else if ASt.flags_ex and MF_EX_STATE_RANDOM_RANGE <> 0 then
  begin
    if ASt.tics2 > ASt.tics then
      result := ASt.tics + TEngineRandomRoutines.P_Random mod (ASt.tics2 - ASt.tics + 1)
    else if ASt.tics2 < ASt.tics then
      result := ASt.tics + TEngineRandomRoutines.P_Random mod (ASt.tics - ASt.tics2 + 1)
    else
      result := ASt.tics;
  end
  else
    result := ASt.tics;
end;

const
  DEFTRACEANGLE = 15 * ANG1;

//==============================================================================
//
// A_TraceNearestPlayer(pct: integer, [maxturn: angle])
// pct -> propability
//
//==============================================================================
class procedure TCommonMovementActions.A_TraceNearestPlayer(AActor: Pmobj_t);
var
  LPct: integer;
  LExact: angle_t;
  LDist: fixed_t;
  LSlope: fixed_t;
  LDest: Pmobj_t;
  LI: integer;
  LNearest: integer;
  LMindist: integer;
  LMaxturn: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LPct := AActor.state.params.IntVal[0];
  if LPct < TEngineRandomRoutines.P_Random then
    exit;

  LDest := nil;
  LNearest := MAXINT;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      if Assigned(TGameSession.Players[LI].mo) then
        if TGameSession.Players[LI].mo.health >= 0 then
        begin
          LMindist := TMapUtilRoutines.P_AproxDistance(TGameSession.Players[LI].mo.x - AActor.x, TGameSession.Players[LI].mo.y - AActor.y);
          if LMindist < LNearest then
          begin
            LNearest := LMindist;
            LDest := TGameSession.Players[LI].mo;
          end;
        end;

  if not Assigned(LDest) then
    exit;

  // change angle
  LExact := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LDest.x, LDest.y);

  if AActor.state.params.Count >= 2 then
    LMaxturn := AActor.state.params.IntVal[1] * ANG1
  else
    LMaxturn := DEFTRACEANGLE;

  if LExact <> AActor.angle then
  begin
    if LExact - AActor.angle > ANG180 then
    begin
      AActor.angle := AActor.angle - LMaxturn;
      if LExact - AActor.angle < ANG180 then
        AActor.angle := LExact;
    end
    else
    begin
      AActor.angle := AActor.angle + LMaxturn;
      if LExact - AActor.angle > ANG180 then
        AActor.angle := LExact;
    end;
  end;

{$IFDEF FPC}
  LExact := TDelphiRoutines._SHRW(AActor.angle, ANGLETOFINESHIFT);
{$ELSE}
  LExact := AActor.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finecosine[LExact]);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finesine[LExact]);

  // change slope
  LDist := TMapUtilRoutines.P_AproxDistance(LDest.x - AActor.x, LDest.y - AActor.y);

  LDist := LDist div AActor.info.speed;

  if LDist < 1 then
    LDist := 1;
  LSlope := (LDest.z + 40 * FRACUNIT - AActor.z) div LDist;

  if LSlope < AActor.momz then
    AActor.momz := AActor.momz - FRACUNIT div 8
  else
    AActor.momz := AActor.momz + FRACUNIT div 8;
end;

//==============================================================================
//
// A_ChangeFlag
//
//==============================================================================
class procedure TCommonGameDependentActions.A_ChangeFlag(AActor: Pmobj_t);
var
  LSflag: string;
  LChange: boolean;
  LFlg: Cardinal;
  LIdx: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LSflag := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);
  LChange := AActor.state.params.BoolVal[1];

  LIdx := TDehMainRoutines.mobj_flags.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags.IndexOf('MF_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags := AActor.flags or LFlg
    else
      AActor.flags := AActor.flags and not LFlg;
    exit;
  end;

{$IFDEF HERETIC_OR_HEXEN}
  LIdx := TDehMainRoutines.mobj_flags2.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags2.IndexOf('MF2_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags2 := AActor.flags2 or LFlg
    else
      AActor.flags2 := AActor.flags2 and not LFlg;
    exit;
  end;
{$ENDIF}

  LIdx := TDehMainRoutines.mobj_flags_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags_ex.IndexOf('MF_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags_ex := AActor.flags_ex or LFlg
    else
      AActor.flags_ex := AActor.flags_ex and not LFlg;
    exit;
  end;

  LIdx := TDehMainRoutines.mobj_flags2_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags2_ex.IndexOf('MF2_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags2_ex := AActor.flags2_ex or LFlg
    else
      AActor.flags2_ex := AActor.flags2_ex and not LFlg;
    exit;
  end;

  LIdx := TDehMainRoutines.mobj_flags3_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags3_ex.IndexOf('MF3_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags3_ex := AActor.flags3_ex or LFlg
    else
      AActor.flags3_ex := AActor.flags3_ex and not LFlg;
    exit;
  end;

  LIdx := TDehMainRoutines.mobj_flags4_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags4_ex.IndexOf('MF4_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags4_ex := AActor.flags4_ex or LFlg
    else
      AActor.flags4_ex := AActor.flags4_ex and not LFlg;
    exit;
  end;

  LIdx := TDehMainRoutines.mobj_flags5_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags5_ex.IndexOf('MF5_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags5_ex := AActor.flags5_ex or LFlg
    else
      AActor.flags5_ex := AActor.flags5_ex and not LFlg;
    exit;
  end;

  LIdx := TDehMainRoutines.mobj_flags6_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags6_ex.IndexOf('MF6_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    if LChange then
      AActor.flags6_ex := AActor.flags6_ex or LFlg
    else
      AActor.flags6_ex := AActor.flags6_ex and not LFlg;
    exit;
  end;
end;

//==============================================================================
//
// A_CheckFloor
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckFloor(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if AActor.z <= AActor.floorz then
  begin
    LOffset := AActor.info.deathstate;

    if Assigned(AActor.state.params) then
      if AActor.state.params.Count > 0 then
        LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[0]);

    if LOffset = AActor.info.deathstate then
      TExtraRoutines.A_Gravity(AActor); // JVAL SOS

    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_CheckCeiling
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckCeiling(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if AActor.z >= AActor.ceilingz then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[0]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_StopSound
//
//==============================================================================
class procedure TCommonSoundActions.A_StopSound(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StopSound(AActor);
end;

//==============================================================================
//
// A_JumpIfTargetOutsideMeleeRange
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetOutsideMeleeRange(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if not TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[0]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfTargetInsideMeleeRange
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetInsideMeleeRange(AActor: Pmobj_t);
var
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[0]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_JumpIfTracerCloser(distancetotarget: float, offset: integer)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCloser(AActor: Pmobj_t);
var
  LDist: fixed_t;
  LOffset: integer;
begin
  if TDehMainRoutines.ismbf21 then
  begin
    A_JumpIfTracerCloserMBF21(AActor);
    exit;
  end;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  // No tracer - no jump
  if not Assigned(AActor.tracer) then
    exit;

  LDist := AActor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.tracer.x, AActor.y - AActor.tracer.y) < LDist then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_SetMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetMass(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.mass := AActor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetTargetMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetTargetMass(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  AActor.target.mass := AActor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetTracerMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetTracerMass(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  AActor.tracer.mass := AActor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetMasterMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetMasterMass(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if not Assigned(AActor.master) then
    exit;

  AActor.master.mass := AActor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_CheckSight(offset: integer)
// Jumps to offset if no player can see this actor
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckSight(AActor: Pmobj_t);
var
  LI: integer;
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      if TGameSession.Players[LI].mo <> AActor then
        if TSightRoutines.P_CheckSight(TGameSession.Players[LI].mo, AActor) then
          exit;

  LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[0]);
  if @TInfoRoutines.states[LOffset] <> AActor.state then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
end;

//==============================================================================
//
// A_CheckSightOrRange(distance: float; offset: integer; [twodi: boolean=false])
// Jumps to offset if no player can see this actor or out of player range
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckSightOrRange(AActor: Pmobj_t);
var
  LI: integer;
  LOffset: integer;
  LDistance: fixed64_t;
  LRange: fixed64_t;
  LTwodi: boolean;
  LDx, LDy, LDz: fixed64_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LDistance := AActor.state.params.FixedVal[0];
  LDistance := TEngineFixedRoutines.FixedMul64(LDistance, LDistance);
  LTwodi := AActor.state.params.BoolVal[2];

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      if TGameSession.Players[LI].mo <> AActor then
      begin
        LDx := TGameSession.Players[LI].mo.x - AActor.x;
        LDy := TGameSession.Players[LI].mo.y - AActor.y;
        if LTwodi then
        begin
          LDz := TGameSession.Players[LI].mo.z - AActor.z;
          LRange := TEngineFixedRoutines.FixedMul64(LDx, LDx) + TEngineFixedRoutines.FixedMul64(LDy, LDy) + TEngineFixedRoutines.FixedMul64(LDz, LDz);
        end
        else
          LRange := TEngineFixedRoutines.FixedMul64(LDx, LDx) + TEngineFixedRoutines.FixedMul64(LDy, LDy);
        if LDistance <= LRange then
          exit;
      end;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      if TGameSession.Players[LI].mo <> AActor then
        if TSightRoutines.P_CheckSight(TGameSession.Players[LI].mo, AActor) then
          exit;

  LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
  if @TInfoRoutines.states[LOffset] <> AActor.state then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
end;

//==============================================================================
//
// A_CheckRange(distance: float; offset: integer; [twodi: boolean=false])
// Jumps to offset if out of player range
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckRange(AActor: Pmobj_t);
var
  LI: integer;
  LOffset: integer;
  LDistance: fixed64_t;
  LRange: fixed64_t;
  LTwodi: boolean;
  LDx, LDy, LDz: fixed64_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LDistance := AActor.state.params.FixedVal[0];
  LDistance := TEngineFixedRoutines.FixedMul64(LDistance, LDistance);
  LTwodi := AActor.state.params.BoolVal[2];

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      if TGameSession.Players[LI].mo <> AActor then
      begin
        LDx := TGameSession.Players[LI].mo.x - AActor.x;
        LDy := TGameSession.Players[LI].mo.y - AActor.y;
        if LTwodi then
        begin
          LDz := TGameSession.Players[LI].mo.z - AActor.z;
          LRange := TEngineFixedRoutines.FixedMul64(LDx, LDx) + TEngineFixedRoutines.FixedMul64(LDy, LDy) + TEngineFixedRoutines.FixedMul64(LDz, LDz);
        end
        else
          LRange := TEngineFixedRoutines.FixedMul64(LDx, LDx) + TEngineFixedRoutines.FixedMul64(LDy, LDy);
        if LDistance <= LRange then
          exit;
      end;

  LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
  if @TInfoRoutines.states[LOffset] <> AActor.state then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
end;

//==============================================================================
//
// A_CountdownArg(arg: integer; offset: integer);
//
//==============================================================================
class procedure TCommonStateParamActions.A_CountdownArg(AActor: Pmobj_t);
var
  LArg: integer;
  LSarg: string;
  LOffset: integer;
begin
  if not P_CheckStateParams(AActor, 2) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LSarg := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);
    if LSarg = 'C_ARG1' then
      AActor.state.params.IntVal[0] := 0
    else if LSarg = 'C_ARG2' then
      AActor.state.params.IntVal[0] := 1
    else if LSarg = 'C_ARG3' then
      AActor.state.params.IntVal[0] := 2
    else if LSarg = 'C_ARG4' then
      AActor.state.params.IntVal[0] := 3
    else if LSarg = 'C_ARG5' then
      AActor.state.params.IntVal[0] := 4;
  end;

  LArg := AActor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(LArg, 0, 4) then
    exit;

  if AActor.args[LArg] = 0 then
    Exit;

  Dec(AActor.args[LArg]);
  if AActor.args[LArg] = 0 then
  begin
    if AActor.state.params.Count = 1 then
      LOffset := -1
    else
      LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
    if LOffset = -1 then
    begin
      if AActor.flags and MF_MISSILE <> 0 then
      begin
        TMobjBaseRoutines.P_ExplodeMissile(AActor);
        Exit;
      end
      else if AActor.flags and MF_SHOOTABLE <> 0 then
      begin
        TInteractionRoutines.P_DamageMobj(AActor, nil, nil, 10000);
        Exit;
      end
      else
      begin
        LOffset := AActor.info.deathstate;
        if LOffset < 0 then
          LOffset := Ord(S_NULL);
      end;
    end;
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_SetArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetArg(AActor: Pmobj_t);
var
  LArg: integer;
  LSarg: string;
begin
  if not P_CheckStateParams(AActor, 2) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LSarg := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);
    if LSarg = 'C_ARG1' then
      AActor.state.params.IntVal[0] := 0
    else if LSarg = 'C_ARG2' then
      AActor.state.params.IntVal[0] := 1
    else if LSarg = 'C_ARG3' then
      AActor.state.params.IntVal[0] := 2
    else if LSarg = 'C_ARG4' then
      AActor.state.params.IntVal[0] := 3
    else if LSarg = 'C_ARG5' then
      AActor.state.params.IntVal[0] := 4;
  end;

  LArg := AActor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(LArg, 0, 4) then
    exit;

  AActor.args[LArg] := AActor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetMasterArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetMasterArg(AActor: Pmobj_t);
var
  LArg: integer;
  LSarg: string;
begin
  if not Assigned(AActor.master) then
    exit;
  if not P_CheckStateParams(AActor, 2) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LSarg := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);
    if LSarg = 'C_ARG1' then
      AActor.state.params.IntVal[0] := 0
    else if LSarg = 'C_ARG2' then
      AActor.state.params.IntVal[0] := 1
    else if LSarg = 'C_ARG3' then
      AActor.state.params.IntVal[0] := 2
    else if LSarg = 'C_ARG4' then
      AActor.state.params.IntVal[0] := 3
    else if LSarg = 'C_ARG5' then
      AActor.state.params.IntVal[0] := 4;
  end;

  LArg := AActor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(LArg, 0, 4) then
    exit;

  AActor.master.args[LArg] := AActor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetTargetArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetTargetArg(AActor: Pmobj_t);
var
  LArg: integer;
  LSarg: string;
begin
  if not Assigned(AActor.target) then
    exit;
  if not P_CheckStateParams(AActor, 2) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LSarg := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);
    if LSarg = 'C_ARG1' then
      AActor.state.params.IntVal[0] := 0
    else if LSarg = 'C_ARG2' then
      AActor.state.params.IntVal[0] := 1
    else if LSarg = 'C_ARG3' then
      AActor.state.params.IntVal[0] := 2
    else if LSarg = 'C_ARG4' then
      AActor.state.params.IntVal[0] := 3
    else if LSarg = 'C_ARG5' then
      AActor.state.params.IntVal[0] := 4;
  end;

  LArg := AActor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(LArg, 0, 4) then
    exit;

  AActor.target.args[LArg] := AActor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetTracerArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetTracerArg(AActor: Pmobj_t);
var
  LArg: integer;
  LSarg: string;
begin
  if not Assigned(AActor.tracer) then
    exit;
  if not P_CheckStateParams(AActor, 2) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LSarg := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);
    if LSarg = 'C_ARG1' then
      AActor.state.params.IntVal[0] := 0
    else if LSarg = 'C_ARG2' then
      AActor.state.params.IntVal[0] := 1
    else if LSarg = 'C_ARG3' then
      AActor.state.params.IntVal[0] := 2
    else if LSarg = 'C_ARG4' then
      AActor.state.params.IntVal[0] := 3
    else if LSarg = 'C_ARG5' then
      AActor.state.params.IntVal[0] := 4;
  end;

  LArg := AActor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(LArg, 0, 4) then
    exit;

  AActor.tracer.args[LArg] := AActor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetSpecial(special: integer; [arg1, arg2, arg3, arg4, arg5: integer]);
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetSpecial(AActor: Pmobj_t);
var
  LCnt: integer;
begin
  if not P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  AActor.special := AActor.state.params.IntVal[0];

  LCnt := AActor.state.params.Count;
  if LCnt > 1 then
  begin
    AActor.args[0] := AActor.state.params.IntVal[1];
    if LCnt > 2 then
    begin
      AActor.args[1] := AActor.state.params.IntVal[2];
      if LCnt > 3 then
      begin
        AActor.args[2] := AActor.state.params.IntVal[3];
        if LCnt > 4 then
        begin
          AActor.args[3] := AActor.state.params.IntVal[4];
          if LCnt > 5 then
            AActor.args[4] := AActor.state.params.IntVal[5];
        end;
      end;
    end;
  end;
end;

//==============================================================================
//
// A_CheckFlag(flag: string; offset: integer; [aaprt: AAPTR]);
//
//==============================================================================
class procedure TCommonGameDependentActions.A_CheckFlag(AActor: Pmobj_t);
var
  LSflag: string;
  LDojump: boolean;
  LFlg: Cardinal;
  LIdx: integer;
  LOffset: integer;
  LMo: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LSflag := TDelphiRoutines.strupper(AActor.state.params.StrVal[0]);

  LDojump := false;

  LMo := TActorPointerRoutines.COPY_AAPTR(AActor, AActor.state.params.IntVal[2]);
  if not Assigned(LMo) then
    exit;

  LIdx := TDehMainRoutines.mobj_flags.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags.IndexOf('MF_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    LDojump := LMo.flags and LFlg <> 0;
  end;

{$IFDEF HERETIC_OR_HEXEN}
  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags2.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags2.IndexOf('MF2_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags2 and LFlg <> 0;
    end;
  end;
{$ENDIF}

  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags_ex.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags_ex.IndexOf('MF_EX_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags_ex and LFlg <> 0;
    end;
  end;

  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags2_ex.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags2_ex.IndexOf('MF2_EX_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags2_ex and LFlg <> 0;
    end;
  end;

  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags3_ex.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags3_ex.IndexOf('MF3_EX_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags3_ex and LFlg <> 0;
    end;
  end;

  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags4_ex.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags4_ex.IndexOf('MF4_EX_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags4_ex and LFlg <> 0;
    end;
  end;

  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags5_ex.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags5_ex.IndexOf('MF5_EX_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags5_ex and LFlg <> 0;
    end;
  end;

  if not LDojump then
  begin
    LIdx := TDehMainRoutines.mobj_flags6_ex.IndexOf(LSflag);
    if LIdx < 0 then
      LIdx := TDehMainRoutines.mobj_flags6_ex.IndexOf('MF6_EX_' + LSflag);
    if LIdx >= 0 then
    begin
      LFlg := 1 shl LIdx;
      LDojump := LMo.flags6_ex and LFlg <> 0;
    end;
  end;

  if not LDojump then
    exit;

  LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
  if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
end;

//==============================================================================
//
// A_SetAngle(angle: integer: [flags: integer]; [aaprt: AAPTR]);
//
//==============================================================================
class procedure TCommonMovementActions.A_SetAngle(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAng: angle_t;
  LFlags: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LMo := TActorPointerRoutines.COPY_AAPTR(AActor, AActor.state.params.IntVal[2]);
  if not Assigned(LMo) then
    exit;

  LAng := ANG1 * AActor.state.params.IntVal[0];
  LFlags := AActor.state.params.IntVal[1];
  if LFlags = SPF_FORCECLAMP then
    LMo.flags3_ex := LMo.flags3_ex or MF3_EX_NORENDERINTERPOLATION
  else if LFlags = SPF_INTERPOLATE then
    LMo.flags3_ex := LMo.flags3_ex and not MF3_EX_NORENDERINTERPOLATION;

  LMo.angle := LAng;
end;

//==============================================================================
//
// A_SetUserVar(varname: string; value: integer)
// Note: If the variable does not exist we create a new one with the name given.
// In ZDoom displays an error message.
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetUserVar(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_SetUserArray(varname: string; index: integer; value: integer)
// Note #1: If the variable does not exist we create a new one with the name given.
// Note #2: No bounds check, since the array is stored as a sparse array.
// Note #3: A variable and an array can share the same name
// Note #4: The name is not nessesary to start with "user_"
// In ZDoom displays an error message.
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetUserArray(AActor: Pmobj_t);
var
  LArr: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  TDelphiRoutines.sprintf(LArr, '%s[%d]', [AActor.state.params.StrVal[0], AActor.state.params.IntVal[1]]);
  TMobjParamRoutines.P_SetMobjCustomParam(AActor, LArr, AActor.state.params.IntVal[2]);
end;

//==============================================================================
//
// A_SetTics(tics: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetTics(AActor: Pmobj_t);
begin
  if not P_CheckStateParams(AActor, 1) then
    exit;

  AActor.tics := AActor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_DropItem(spawntype: string; amount: integer; chance: integer);
//
//==============================================================================
class procedure TCommonGameDependentActions.A_DropItem(AActor: Pmobj_t);
var
  LMobjNo: integer;
  LMo: Pmobj_t;
  LPropability: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  LPropability := AActor.state.params.IntVal[0];
  if TEngineRandomRoutines.N_Random >= LPropability then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobjNo := AActor.state.params.IntVal[0]
  else
  begin
    LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobjNo;
  end;
  if LMobjNo = -1 then
  begin
    I_Warning('A_DropItem(): Unknown item %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, LMobjNo);
{$IFDEF HEXEN}
  LMo.flags2 := LMo.flags2 or MF2_DROPPED; // special versions of items
{$ELSE}
  LMo.flags := LMo.flags or MF_DROPPED; // special versions of items
{$ENDIF}
  // JVAL Dropped items fall down to floor.
  LMo.z := LMo.z + 32 * FRACUNIT;
  LMo.momz := 4 * FRACUNIT;
  LMo.momx := 64 * TEngineRandomRoutines.N_Random;
  LMo.momy := 64 * TEngineRandomRoutines.N_Random;
  LMo.angle := AActor.angle;
end;

//==============================================================================
//
// P_DoDamage
//
//==============================================================================
class procedure TCommonDamageActionsLocal.P_DoDamage(const AMo: Pmobj_t; const ADamage: integer);
begin
  if ADamage > 0 then
    TInteractionRoutines.P_DamageMobj(AMo, nil, nil, ADamage)
  else if ADamage < 0 then
    P_SetHealth(AMo, AMo.health - ADamage);
end;

//==============================================================================
//
// A_DamageSelf(const damage: integer);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageSelf(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LDamage := AActor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(AActor, LDamage);
end;

//==============================================================================
//
// A_DamageTarget(const damage: integer);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageTarget(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LDamage := AActor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(AActor.target, LDamage);
end;

//==============================================================================
//
// A_DamageTracer(const damage: integer);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageTracer(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  LDamage := AActor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(AActor.tracer, LDamage);
end;

//==============================================================================
//
// A_DamageMaster(const damage: integer);
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageMaster(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  if not Assigned(AActor.master) then
    exit;

  LDamage := AActor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(AActor.master, LDamage);
end;

//==============================================================================
//
// A_KillTarget
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillTarget(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, AActor.target.health);
end;

//==============================================================================
//
// A_KillTracer
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillTracer(AActor: Pmobj_t);
begin
  if not Assigned(AActor.tracer) then
    exit;

  TInteractionRoutines.P_DamageMobj(AActor.tracer, AActor, AActor, AActor.tracer.health);
end;

//==============================================================================
//
// A_KillMaster
//
//==============================================================================
class procedure TCommonDamageActions.A_KillMaster(AActor: Pmobj_t);
begin
  if not Assigned(AActor.master) then
    exit;

  TInteractionRoutines.P_DamageMobj(AActor.master, AActor, AActor, AActor.master.health);
end;

//==============================================================================
//
// P_DoRemoveThing
//
//==============================================================================
class function TCommonDamageActionsLocal.P_DoRemoveThing(const AMo: Pmobj_t; const AFlags: integer): boolean;
begin
  result := true;
  if AFlags and RMVF_EVERYTHING <> 0 then
    TMobjBaseRoutines.P_RemoveMobj(AMo)
  else if (AFlags and RMVF_MISC <> 0) and not (TInfoRandomRoutines.Info_IsMonster(AMo._type) and (AMo.flags and MF_MISSILE <> 0)) then
    TMobjBaseRoutines.P_RemoveMobj(AMo)
  else if TInfoRandomRoutines.Info_IsMonster(AMo._type) and (AFlags and RMVF_NOMONSTERS = 0) then
    TMobjBaseRoutines.P_RemoveMobj(AMo)
  else if (AMo.flags and MF_MISSILE <> 0) and (AFlags and RMVF_MISSILES <> 0) then
    TMobjBaseRoutines.P_RemoveMobj(AMo)
  else
    result := false;
end;

//==============================================================================
//
// A_RemoveTarget([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveTarget(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  if Assigned(AActor.target.player) then // No players
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(AActor.target, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_RemoveTracer([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveTracer(AActor: Pmobj_t);
begin
  if not Assigned(AActor.tracer) then
    exit;

  if Assigned(AActor.tracer.player) then // No players
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(AActor.tracer, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_RemoveMaster([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveMaster(AActor: Pmobj_t);
begin
  if not Assigned(AActor.master) then
    exit;

  if Assigned(AActor.master.player) then // No players
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(AActor.master, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_Remove(aaprt: AAPTR; [flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_Remove(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TActorPointerRoutines.COPY_AAPTR(AActor, AActor.state.params.IntVal[0]);
  if not Assigned(LMo) then
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(LMo, AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_SetFloatBobPhase(bob: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFloatBobPhase(AActor: Pmobj_t);
var
  LBob: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LBob := AActor.state.params.IntVal[0];
  if TDelphiRoutines.IsIntegerInRange(LBob, 0, FLOATBOBSIZE - 1) then
    AActor.bob := LBob;
end;

//==============================================================================
//
// A_Detonate
// killough 8/9/98: same as A_Explode, except that the damage is variable
//
//==============================================================================
class procedure TCommonGameDependentActions.A_Detonate(AActor: Pmobj_t);
begin
  TMapBaseRoutines.P_RadiusAttack(AActor, AActor.target, AActor.info.damage
{$IFDEF HEXEN}, AActor.info.damage, true
{$ENDIF});
end;

//==============================================================================
//
// P_SetMobjRelativeState
//
//==============================================================================
class procedure TCommonStateParamActions.P_SetMobjRelativeState(const AMo: Pmobj_t; const AOffset: integer);
var
  LCur: integer;
begin
  LCur := (NativeInt(AMo.state) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t);
  TMobjBaseRoutines.P_SetMobjState(AMo, statenum_t(LCur + AOffset));
end;

//==============================================================================
//
// P_TransferFriendliness
//
//==============================================================================
class procedure TCommonGameDependentActionsLocal.P_TransferFriendliness(const ASrc, ADest: Pmobj_t);
begin
{$IFDEF STRIFE}
  if ASrc.flags and MF_ALLY <> 0 then
    ADest.flags := ADest.flags or MF_ALLY
  else
    ADest.flags := ADest.flags and not MF_ALLY;
{$ENDIF}
  if ASrc.flags2_ex and MF2_EX_FRIEND <> 0 then
    ADest.flags2_ex := ADest.flags2_ex or MF2_EX_FRIEND
  else
    ADest.flags2_ex := ADest.flags2_ex and not MF2_EX_FRIEND;
end;

//==============================================================================
// A_Spawn
//
// killough 11/98
//
// The following were inspired by Len Pitre
//
// A small set of highly-sought-after code pointers
//
//==============================================================================
class procedure TCommonSpawnActions.A_Spawn(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if AActor.state.misc1 > 0 then
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.state.misc2 * FRACUNIT + AActor.z, AActor.state.misc1 - 1);
    if Assigned(LMo) then
      TCommonGameDependentActionsLocal.P_TransferFriendliness(AActor, LMo);
  end;
end;

//==============================================================================
//
// A_Face
//
//==============================================================================
class procedure TCommonMovementActions.A_Face(AActor: Pmobj_t);
begin
  AActor.angle := AActor.angle + AActor.state.misc1 * ANG1;
end;

//==============================================================================
//
// A_Scratch
//
//==============================================================================
class procedure TCommonAttackActions.A_Scratch(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
  begin
    TEnemyBaseRoutines.A_FaceTarget(AActor);
    if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    begin
      if AActor.state.misc2 > 0 then
        TSoundRoutines.S_StartSound(AActor, AActor.state.misc2);
      TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, AActor.state.misc1);
    end;
  end;
end;

//==============================================================================
//
// PlayerToId
//
//==============================================================================
class function TCommonFriendActions.PlayerToId(const AP: Pplayer_t): integer;
var
  LI: integer;
begin
  for LI := 0 to MAXPLAYERS - 1 do
    if AP = @TGameSession.Players[LI] then
    begin
      result := LI;
      exit;
    end;

  result := -1;
end;

//==============================================================================
//
// A_RandomJump
//
// [crispy] this is pretty much the only action pointer that makes sense for both mobj and pspr states
// JVAL: modified to hold both a player_t and a mobj_t in first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_RandomJump(AObj: pointer; APsp: Ppspdef_t);
var
  LPlayer: Pplayer_t;
  LMo: Pmobj_t;
  LId: integer;
begin
  if not Assigned(AObj) then
    exit;

  // [crispy] first, try to apply to pspr states
  // JVAL: Check if obj is a player_t
  LPlayer := AObj;
  LId := TCommonFriendActions.PlayerToId(LPlayer);
  if (Assigned(APsp)) and (LId >= 0) then
  begin
    if TEngineRandomRoutines.N_Random < APsp.state.misc2 then
      TPspriteRoutines.P_SetPSprite(LPlayer, TDelphiRoutines.pdiff(APsp, @LPlayer.psprites[0], SizeOf(pspdef_t)), statenum_t(APsp.state.misc1));
    exit;
  end;

  // [crispy] second, apply to mobj states
  // JVAL: Check if obj is a mobj_t
  LMo := AObj;
  if @LMo.thinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
  begin
    if TEngineRandomRoutines.N_Random < LMo.state.misc2 then
      TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.state.misc1));
  end;
end;

{$IFNDEF HEXEN}

//==============================================================================
//
// A_LineEffect
//
//==============================================================================
class procedure TCommonStateParamActions.A_LineEffect(AActor: Pmobj_t);
var
  LPlayer: player_t;
  LOldplayer: Pplayer_t;
  LJunk: line_t;
begin
  if AActor.flags3_ex and MF3_EX_LINEDONE <> 0 then            // Unless already used up
    exit;

  LJunk := TSetupBaseRoutines.lines[0];                                           // Fake linedef set to 1st
  LJunk.special := AActor.state.misc1;                          // Linedef type
  if LJunk.special <> 0 then
  begin
    LOldplayer := AActor.player;                                // Remember player status
    LPlayer.health := 100;                                     // Alive player
    AActor.player := @LPlayer;                                  // Fake player
    LJunk.tag := AActor.state.misc2;                            // Sector tag for linedef
    if not TSwitchRoutines.P_UseSpecialLine(AActor, @LJunk, 0) then             // Try using it
      TSpecRoutines.P_CrossSpecialLinePtr(@LJunk, 0, AActor);                 // Try crossing it
    if LJunk.special = 0 then                                  // If type cleared,
      AActor.flags3_ex := AActor.flags3_ex or MF3_EX_LINEDONE;  // no more for this thing
    AActor.player := LOldplayer;
  end;
end;
{$ENDIF}

//==============================================================================
//
// A_FlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FlipSprite(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex or MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_RandomFlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_RandomFlipSprite(AActor: Pmobj_t);
var
  LChance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LChance := AActor.state.params.IntVal[0];
  if LChance < TEngineRandomRoutines.P_Random then
    AActor.flags3_ex := AActor.flags3_ex or MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_NoFlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_NoFlipSprite(AActor: Pmobj_t);
begin
  AActor.flags3_ex := AActor.flags3_ex and not MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_RandomNoFlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_RandomNoFlipSprite(AActor: Pmobj_t);
var
  LChance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LChance := AActor.state.params.IntVal[0];
  if LChance < TEngineRandomRoutines.P_Random then
    AActor.flags3_ex := AActor.flags3_ex and not MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_ChangeSpriteFlip(propability: integer)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_ChangeSpriteFlip(AActor: Pmobj_t);
var
  LOk: Boolean;
begin
  if not Assigned(AActor.state.params) then
    LOk := True
  else if AActor.state.params.Count = 0 then
    LOk := True
  else if AActor.state.params.EvaluateStrVal[0] = 'TRUE' then
    LOk := True
  else
    LOk := TEngineRandomRoutines.N_Random < AActor.state.params.IntVal[0];

  if not LOk then
    Exit;

  if AActor.flags3_ex or MF3_EX_FLIPSPRITE <> 0 then
    AActor.flags3_ex := AActor.flags3_ex and not MF3_EX_FLIPSPRITE
  else
    AActor.flags3_ex := AActor.flags3_ex or MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
//  A_CustomMeleeAttack(damage: integer, meleesound: string, misssound: string)
//
//==============================================================================
class procedure TCommonAttackActions.A_CustomMeleeAttack(AActor: Pmobj_t);
var
  LDamage: integer;
  LSndidx: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    if AActor.state.params.IsComputed[1] then
      LSndidx := AActor.state.params.IntVal[1]
    else
    begin
      LSndidx := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[1]);
      AActor.state.params.IntVal[1] := LSndidx;
    end;
    if LSndidx > 0 then
      TSoundRoutines.S_StartSound(AActor, LSndidx);
    LDamage := AActor.state.params.IntVal[0];
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end
  else
  begin
    if AActor.state.params.IsComputed[2] then
      LSndidx := AActor.state.params.IntVal[2]
    else
    begin
      LSndidx := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[2]);
      AActor.state.params.IntVal[2] := LSndidx;
    end;
    if LSndidx > 0 then
      TSoundRoutines.S_StartSound(AActor, LSndidx);
  end;
end;

//==============================================================================
//
//  A_CustomComboAttack(missiletype: string, spawnheight: integer, damage: integer, meleesound: string)
//
//==============================================================================
class procedure TCommonAttackActions.A_CustomComboAttack(AActor: Pmobj_t);
var
  LDamage: integer;
  LSndidx: integer;
  LMobjNo: integer;
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
  LMissile: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    if AActor.state.params.IsComputed[3] then
      LSndidx := AActor.state.params.IntVal[3]
    else
    begin
      LSndidx := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[3]);
      AActor.state.params.IntVal[3] := LSndidx;
    end;
    if LSndidx > 0 then
      TSoundRoutines.S_StartSound(AActor, LSndidx);
    LDamage := AActor.state.params.IntVal[2];
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end
  else
  begin
    if AActor.state.params.IsComputed[0] then
      LMobjNo := AActor.state.params.IntVal[0]
    else
    begin
      LMobjNo := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
      AActor.state.params.IntVal[0] := LMobjNo;
    end;
    if LMobjNo = -1 then
      exit;

    LAng := (AActor.angle - ANG90) shr ANGLETOFINESHIFT;
    LX := AActor.x + 32 * TEngineTableRoutines.finecosine[LAng];
    LY := AActor.y + 32 * TEngineTableRoutines.finesine[LAng];
    LZ := AActor.z + AActor.state.params.FixedVal[1] - 32 * FRACUNIT;
    LMissile := TMobjBaseRoutines.P_SpawnMissileXYZ(LX, LY, LZ, AActor, AActor.target, LMobjNo);
    if Assigned(LMissile) then
    begin
      if LMissile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
        LMissile.tracer := AActor.target;
    end;
  end;
end;

//==============================================================================
//
//  A_SetRenderStyle(style: renderstyle_t, alpha: float)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetRenderStyle(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  AActor.renderstyle := TRendererRenderStyles.R_GetRenderstyleForName(AActor.state.params.StrVal[0]);

  if AActor.state.params.Count > 1 then
    AActor.alpha := TDelphiRoutines.GetIntegerInRange(AActor.state.params.FixedVal[1], 0, FRACUNIT);
end;

//==============================================================================
//
// A_FadeTo(targ: integer, ammount: integer, flags: integer)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeTo(AActor: Pmobj_t);
var
  LTarg: fixed_t;
  LAmount: fixed_t;
  LFlags: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LTarg := AActor.state.params.FixedVal[0];
  LAmount := AActor.state.params.FixedVal[1];

  if AActor.alpha > LTarg then
  begin
    AActor.alpha := AActor.alpha - LAmount;
    if AActor.alpha < LTarg then
      AActor.alpha := LTarg;
  end
  else if AActor.alpha < LTarg then
  begin
    AActor.alpha := AActor.alpha + LAmount;
    if AActor.alpha > LTarg then
      AActor.alpha := LTarg;
  end;

  if AActor.state.params.Count > 2 then
  begin
    if AActor.state.params.BoolVal[2] then
      LFlags := FTF_REMOVE
    else
    begin
      LFlags := AActor.state.params.IntVal[2];
      if LFlags and FTF_CLAMP <> 0 then
        AActor.alpha := TDelphiRoutines.GetIntegerInRange(AActor.alpha, 0, FRACUNIT);
    end;
    if (LFlags and FTF_REMOVE <> 0) and (AActor.alpha = LTarg) then
      TMobjBaseRoutines.P_RemoveMobj(AActor);
  end;
end;

//==============================================================================
//
// A_SetSize(newradius: integer, newheight: integer, testpos: boolean)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetSize(AActor: Pmobj_t);
var
  LNewradius, LNewheight: fixed_t;
  LOldradius, LOldheight: fixed_t;
  LTestpos: boolean;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LNewradius := AActor.state.params.IntVal[0];
  LNewheight := AActor.state.params.IntVal[1];
  LOldradius := AActor.radius;
  LOldheight := AActor.height;
  if LNewradius >= 0 then
    AActor.radius := LNewradius;
  if LNewheight >= 0 then
    AActor.height := LNewheight;
  LTestpos := AActor.state.params.BoolVal[2];
  if LTestpos then
    if not TMapBaseRoutines.P_TestMobjLocation(AActor) then
    begin
      AActor.radius := LOldradius;
      AActor.height := LOldheight;
    end;
end;

//==============================================================================
//
// P_CopyFriendliness
//
//==============================================================================
class procedure TCommonGameDependentActions.P_CopyFriendliness(const AOriginator, AMo: Pmobj_t);
begin
  if TInfoRandomRoutines.Info_IsMonster(AOriginator._type) then
  begin
    // If this is a monster transfer all friendliness information
{$IFDEF STRIFE}
    AMo.flags := (AMo.flags and not MF_ALLY) or (AOriginator.flags and MF_ALLY);
{$ENDIF}
    AMo.flags2_ex := (AMo.flags2_ex and not MF2_EX_FRIEND) or (AOriginator.flags2_ex and MF2_EX_FRIEND);
  end
  else if Assigned(AOriginator.player) then
  begin
    // A player always spawns a monster friendly to him
{$IFDEF STRIFE}
    AMo.flags := AMo.flags or MF_ALLY;
{$ENDIF}
    AMo.flags2_ex := AMo.flags2_ex or MF2_EX_FRIEND;
  end;
end;

//==============================================================================
//
// P_RaiseActor
//
//==============================================================================
class function TCommonGameDependentActions.P_RaiseActor(const AThing, ARaiser: Pmobj_t): boolean;
var
  LInfo: Pmobjinfo_t;
  LOldheight: fixed_t;
  LOldradius: fixed_t;
begin
  if not Assigned(AThing) then
  begin
    result := false; // not a monster
    exit;
  end;

  if AThing.flags and MF_CORPSE = 0 then
  begin
    result := false; // not a monster
    exit;
  end;

  if AThing.info.raisestate = Ord(S_NULL) then
  begin
    result := false;
    exit;
  end;

  LInfo := AThing.info;
  AThing.momx := 0;
  AThing.momy := 0;

  // JVAL: Mass, gravity, pushfactor ??
  LOldheight := AThing.height;
  LOldradius := AThing.radius;

  AThing.height := LInfo.height;
  AThing.radius := LInfo.radius;

  if not TMapBaseRoutines.P_CheckPosition(AThing, AThing.x, AThing.y) then
  begin
    AThing.height := LOldheight;
    AThing.radius := LOldradius;
    result := false;
    exit;
  end;

{$IFDEF DOOM_OR_STRIFE}
  TSoundRoutines.S_StartSound(AThing, Ord(sfx_slop));
{$ENDIF}
{$IFDEF HERETIC}
  TSoundRoutines.S_StartSound(AThing, Ord(sfx_respawn));
{$ENDIF}
{$IFDEF HEXEN}
  TSoundRoutines.S_StartSound(AThing, Ord(SFX_RESPAWN));
{$ENDIF}

  TMobjBaseRoutines.P_SetMobjState(AThing, statenum_t(LInfo.raisestate));

  AThing.flags := LInfo.flags;
{$IFDEF HERETIC_OR_HEXEN}
  AThing.flags2 := LInfo.flags2;
{$ENDIF}
  AThing.flags_ex := LInfo.flags_ex;
  AThing.flags2_ex := LInfo.flags2_ex;
  AThing.flags3_ex := LInfo.flags3_ex;
  AThing.flags4_ex := LInfo.flags4_ex;
  AThing.flags5_ex := LInfo.flags5_ex;
  AThing.flags6_ex := LInfo.flags6_ex;

  if Assigned(ARaiser) then
    P_CopyFriendliness(ARaiser, AThing);

  AThing.health := LInfo.spawnhealth;
  AThing.target := nil;

  result := true;
end;

//==============================================================================
//
// A_RaiseMaster(copyfriendliness: boolean)
//
//==============================================================================
class procedure TCommonDamageActions.A_RaiseMaster(AActor: Pmobj_t);
var
  LCopy: boolean;
begin
  if not Assigned(AActor.master) then
    exit;

  if Assigned(AActor.state.params) then
    LCopy := AActor.state.params.BoolVal[0] or (AActor.state.params.IntVal[0] = 1)
  else
    LCopy := true;

  if LCopy then
    TCommonGameDependentActions.P_RaiseActor(AActor.master, AActor)
  else
    TCommonGameDependentActions.P_RaiseActor(AActor.master, nil);
end;

//==============================================================================
//
// A_RaiseChildren(copyfriendliness: boolean)
//
//==============================================================================
class procedure TCommonDamageActions.A_RaiseChildren(AActor: Pmobj_t);
var
  LCopy: boolean;
  LThink: Pthinker_t;
  LMo, LFriend: Pmobj_t;
begin
  if Assigned(AActor.state.params) then
    LCopy := AActor.state.params.BoolVal[0] or (AActor.state.params.IntVal[0] = 1)
  else
    LCopy := true;

  if LCopy then
    LFriend := AActor
  else
    LFriend := nil;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo.master = AActor then
        TCommonGameDependentActions.P_RaiseActor(Pmobj_t(LThink), LFriend);
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_RaiseSiblings(copyfriendliness: boolean)
//
//==============================================================================
class procedure TCommonDamageActions.A_RaiseSiblings(AActor: Pmobj_t);
var
  LCopy: boolean;
  LThink: Pthinker_t;
  LMo, LFriend: Pmobj_t;
begin
  if not Assigned(AActor.master) then
    exit;

  if Assigned(AActor.state.params) then
    LCopy := AActor.state.params.BoolVal[0] or (AActor.state.params.IntVal[0] = 1)
  else
    LCopy := true;

  if LCopy then
    LFriend := AActor
  else
    LFriend := nil;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo <> AActor then
        if LMo.master = AActor.master then
          TCommonGameDependentActions.P_RaiseActor(Pmobj_t(LThink), LFriend);
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_HealThing(amount: integer, max: integer)
//
//==============================================================================
class procedure TCommonGameDependentActions.A_HealThing(AActor: Pmobj_t);
var
  LAmmount: integer;
  LMx: integer;
  LP: Pplayer_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LAmmount := AActor.state.params.IntVal[0];
  LMx := AActor.state.params.IntVal[1];

  if LMx > AActor.info.spawnhealth then
    LMx := AActor.info.spawnhealth;

  LP := AActor.player;

  if (LMx = 0) or (not Assigned(AActor.player)) then
  begin
    AActor.health := AActor.health + LAmmount;

    if AActor.health > AActor.info.spawnhealth then
      AActor.health := AActor.info.spawnhealth;
    if Assigned(LP) then
      LP.health := AActor.health;
    exit;
  end
  else if LMx = 1 then
    LMx :=
{$IFDEF DOOM}TInterRoutines.p_soulspherehealth
{$ELSE}100
{$ENDIF};

  if AActor.health < LMx then
  begin
    AActor.health := AActor.health + LAmmount;
    if (AActor.health > LMx) and (LMx > 0) then
      AActor.health := LMx;
    if Assigned(LP) then
      LP.health := AActor.health;
  end;
end;

//==============================================================================
//
// P_DoAttack
//
//==============================================================================
class procedure TCommonAttackActionsLocal.P_DoAttack(const AActor: Pmobj_t; const ADomelee, ADomissile: boolean;
  const AMeleedamage: integer; const AMeleesound: integer; const AMissiletype: integer;
  const AMissileheight: integer);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if ADomelee and (AMeleedamage > 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LDamage := (TEngineRandomRoutines.P_Random mod 8 + 1) * AMeleedamage;
    if AMeleesound > 0 then
      TSoundRoutines.S_StartSound(AActor, AMeleesound);
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end
  else if ADomissile and (AMissiletype <> 0) then
    TCommonSpawnActionsLocal.P_CustomMissile(AActor, AMissiletype, AMissileheight, 0, 0, 0, 0);
end;

//==============================================================================
//
// A_BasicAttack(MeleeDamage: integer, MeleeSound: integer, MissileType: integer, MissileHeight: float)
//
//==============================================================================
class procedure TCommonAttackActions.A_BasicAttack(AActor: Pmobj_t);
var
  LMeleeDamage: integer;
  LMeleeSound: integer;
  LMissileType: integer;
  LMissileHeight: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 4) then
    exit;

  LMeleeDamage := AActor.state.params.IntVal[0];

  if AActor.state.params.IsComputed[1] then
    LMeleeSound := AActor.state.params.IntVal[0]
  else
  begin
    LMeleeSound := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[1]);
    AActor.state.params.IntVal[1] := LMeleeSound;
  end;

  if AActor.state.params.IsComputed[2] then
    LMissileType := AActor.state.params.IntVal[2]
  else
  begin
    LMissileType := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[2]);
    AActor.state.params.IntVal[2] := LMissileType;
  end;

  LMissileHeight := AActor.state.params.FixedVal[3];

  TCommonAttackActionsLocal.P_DoAttack(AActor, LMeleeDamage <> 0, LMissileType <> -1, LMeleeDamage, LMeleeSound,
    LMissileType, LMissileHeight);
end;

//==============================================================================
//
// P_FloatSpeed
//
//==============================================================================
class function TCommonMovementActions.P_FloatSpeed(const AActor: Pmobj_t): fixed_t;
begin
  if AActor.info.floatspeed > 0 then
  begin
    result := AActor.info.floatspeed;
    if result < 256 then
      result := result * FRACUNIT;
  end
  else
    result := FLOATSPEED;
end;

const
  TRACEANGLE2 = $c000000;

//==============================================================================
//
// A_Tracer2
//
//==============================================================================
class procedure TCommonMovementActions.A_Tracer2(AActor: Pmobj_t);
var
  LExact: angle_t;
  LDist: fixed_t;
  LSlope: fixed_t;
  LDest: Pmobj_t;
begin
  // adjust direction
  LDest := AActor.tracer;

  if (not Assigned(LDest)) or (LDest.health <= 0) then
    exit;

  // change angle
  LExact := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LDest.x, LDest.y);

  if LExact <> AActor.angle then
  begin
    if LExact - AActor.angle > ANG180 then
    begin
      AActor.angle := AActor.angle - TRACEANGLE2;
      if LExact - AActor.angle < ANG180 then
        AActor.angle := LExact;
    end
    else
    begin
      AActor.angle := AActor.angle + TRACEANGLE2;
      if LExact - AActor.angle > ANG180 then
        AActor.angle := LExact;
    end;
  end;

  LExact := AActor.angle shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finecosine[LExact]);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finesine[LExact]);

  if AActor.flags_ex and (MF_EX_FLOORHUGGER or MF_EX_CEILINGHUGGER) = 0 then
  begin
    // change slope
    LDist := TMapUtilRoutines.P_AproxDistance(LDest.x - AActor.x, LDest.y - AActor.y);

    LDist := LDist div AActor.info.speed;

    if LDist < 1 then
      LDist := 1;
    if LDest.height >= 56 * FRACUNIT then
      LSlope := (LDest.z + 40 * FRACUNIT - AActor.z) div LDist
    else
      LSlope := (LDest.z + AActor.height * 2 div 3 - AActor.z) div LDist;

    if LSlope < AActor.momz then
      AActor.momz := AActor.momz - FRACUNIT div 8
    else
      AActor.momz := AActor.momz + FRACUNIT div 8;
  end;
end;

//==============================================================================
//
// A_MonsterRefire(prob: integer, offset: state_t)
//
//==============================================================================
class procedure TCommonSearchActions.A_MonsterRefire(AActor: Pmobj_t);
var
  LProb: integer;
  LOffset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  LProb := AActor.state.params.IntVal[0];
  if TEngineRandomRoutines.N_Random < LProb then
    exit;

  if (not Assigned(AActor.target)) or (AActor.target.health <= 0) or not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    LOffset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[1]);
    if @TInfoRoutines.states[LOffset] <> AActor.state then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LOffset));
  end;
end;

//==============================================================================
//
// A_RearrangePointers(ptr_target: integer, ptr_master: integer, ptr_tracer: integer, flags: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_RearrangePointers(AActor: Pmobj_t);
var
  LGettarget: Pmobj_t;
  LGetmaster: Pmobj_t;
  LGettracer: Pmobj_t;
  LPtrTarget: integer;
  LPtrMaster: integer;
  LPtrTracer: integer;
  LFlags: integer;
begin
  if not P_CheckStateParams(AActor, 3, CSP_AT_LEAST) then
    exit;

  LGettarget := AActor.target;
  LGetmaster := AActor.master;
  LGettracer := AActor.tracer;

  LPtrTarget := AActor.state.params.IntVal[0];
  LPtrMaster := AActor.state.params.IntVal[1];
  LPtrTracer := AActor.state.params.IntVal[2];
  LFlags := AActor.state.params.IntVal[3];

  case LPtrTarget of // pick the new target
  AAPTR_MASTER:
    begin
      AActor.target := LGetmaster;
      if LFlags and PTROP_UNSAFETARGET = 0 then
        TActorPointerRoutines.VerifyTargetChain(AActor);
    end;
  AAPTR_TRACER:
    begin
      AActor.target := LGettracer;
      if (LFlags and PTROP_UNSAFETARGET = 0) then
        TActorPointerRoutines.VerifyTargetChain(AActor);
    end;
  AAPTR_NULL:
    AActor.target := nil;
    // THIS IS NOT "A_ClearTarget", so no other targeting info is removed
  end;

  // presently permitting non-monsters to set master
  case LPtrMaster of // pick the new master
  AAPTR_TARGET:
    begin
      AActor.master := LGettarget;
      if (LFlags and PTROP_UNSAFEMASTER = 0) then
        TActorPointerRoutines.VerifyMasterChain(AActor);
    end;
  AAPTR_TRACER:
    begin
      AActor.master := LGettracer;
      if (LFlags and PTROP_UNSAFEMASTER = 0) then
        TActorPointerRoutines.VerifyMasterChain(AActor);
    end;
  AAPTR_NULL:
    AActor.master := nil;
  end;

  case LPtrTracer of // pick the new tracer
  AAPTR_TARGET:
    begin
      AActor.tracer := LGettarget;
    end; // no verification deemed necessary; the engine never follows a tracer chain(?)
  AAPTR_MASTER:
    begin
      AActor.tracer := LGetmaster;
    end; // no verification deemed necessary; the engine never follows a tracer chain(?)
  AAPTR_NULL:
    AActor.tracer := nil;
  end;
end;

//==============================================================================
//
// A_TransferPointer(ptr_source: integer, ptr_recipient: integer, ptr_sourcefield: integer, [ptr_recipientfield: integer], [flags: integer])
//
//==============================================================================
class procedure TCommonStateParamActions.A_TransferPointer(AActor: Pmobj_t);
var
  LSource, LRecipient: Pmobj_t;
  LPtrSource: integer;
  LPtrRecipient: integer;
  LPtrSourcefield: integer;
  LPtrRecipientfield: integer;
  LFlags: integer;
begin
  if not P_CheckStateParams(AActor, 3, CSP_AT_LEAST) then
    exit;

  LPtrSource := AActor.state.params.IntVal[0];
  LPtrRecipient := AActor.state.params.IntVal[1];

  // Exchange pointers with actors to whom you have pointers (or with yourself, if you must)
  LSource := TActorPointerRoutines.COPY_AAPTR(AActor, LPtrSource);
  LRecipient := TActorPointerRoutines.COPY_AAPTR(AActor, LPtrRecipient); // pick an actor to store the provided pointer value
  if not Assigned(LRecipient) then
    exit;

  LPtrSourcefield := AActor.state.params.IntVal[2];
  // convert source from dataprovider to data
  LSource := TActorPointerRoutines.COPY_AAPTR(LSource, LPtrSourcefield);

  if LSource = LRecipient then
    LSource := nil;  // The recipient should not acquire a pointer to itself; will write nil

  LPtrRecipientfield := AActor.state.params.IntVal[3];
  if LPtrRecipientfield = AAPTR_DEFAULT then
    LPtrRecipientfield := LPtrSourcefield;  // If default: Write to same field as data was read from

  LFlags := AActor.state.params.IntVal[4];
  TActorPointerRoutines.ASSIGN_AAPTR(LRecipient, LPtrRecipientfield, LSource, LFlags);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSearchActionsLocal = class sealed
  public
    class procedure P_RecursiveSoundEx(ASec: Psector_t; ASoundblocks: integer; AMaxdist: fixed_t); static;
    class function RoughBlockCheck(AMo: Pmobj_t; AIndex: integer; AFfov: angle_t): Pmobj_t; static;
  end;

//==============================================================================
//
// P_RecursiveSoundEx
//
//==============================================================================
class procedure TCommonSearchActionsLocal.P_RecursiveSoundEx(ASec: Psector_t; ASoundblocks: integer; AMaxdist: fixed_t);
var
  LI: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
begin
  // wake up all monsters in this sector
  if (ASec.validcount = TRendererMain.validcount) and
     (ASec.soundtraversed <= ASoundblocks + 1) then
    exit; // already flooded

  ASec.validcount := TRendererMain.validcount;
  ASec.soundtraversed := ASoundblocks + 1;

  if TMapUtilRoutines.P_AproxDistance(TCommonAttackActionsLocal.soundtargetex.x - ASec.soundorg.x, TCommonAttackActionsLocal.soundtargetex.y - ASec.soundorg.y) > AMaxdist then
    exit;

  ASec.soundtarget := TCommonAttackActionsLocal.soundtargetex;

  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    if LCheck.flags and ML_TWOSIDED = 0 then
      continue;
    // JVAL: 20200407 - Avoid false ML_TWOSIDED flag
    if (LCheck.sidenum[1] < 0) or (LCheck.sidenum[0] < 0) then
      continue;

    TMapUtilRoutines.P_LineOpening(LCheck, false);

    if TMapUtilRoutines.openrange <= 0 then
      continue; // closed door

    if TSetupBaseRoutines.sides[LCheck.sidenum[0]].sector = ASec then
      LOther := TSetupBaseRoutines.sides[LCheck.sidenum[1]].sector
    else
      LOther := TSetupBaseRoutines.sides[LCheck.sidenum[0]].sector;

    if LCheck.flags and ML_SOUNDBLOCK <> 0 then
    begin
      if ASoundblocks = 0 then
        P_RecursiveSoundEx(LOther, 1, AMaxdist);
    end
    else
      P_RecursiveSoundEx(LOther, ASoundblocks, AMaxdist);
  end;
end;

//==============================================================================
//
// P_NoiseAlertEx
//
//==============================================================================
class procedure TCommonSearchActions.P_NoiseAlertEx(ATarget: Pmobj_t; AEmmiter: Pmobj_t; const AMaxdist: fixed_t);
begin
  TCommonAttackActionsLocal.soundtargetex := ATarget;
  inc(TRendererMain.validcount);
  TCommonSearchActionsLocal.P_RecursiveSoundEx(Psubsector_t(AEmmiter.subsector).sector, 0, AMaxdist);
end;

//==============================================================================
//
// A_AlertMonsters(maxdist: integer, flags: integer)
//
//==============================================================================
class procedure TCommonSearchActions.A_AlertMonsters(AActor: Pmobj_t);
var
  LTarget, LEmitter: Pmobj_t;
  LMaxdist: fixed_t;
  LFlags: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3, CSP_AT_LEAST) then
    exit;

  LTarget := nil;
  LEmitter := AActor;

  LMaxdist := AActor.state.params.FixedVal[0];
  LFlags := AActor.state.params.IntVal[1];

  if (Assigned(AActor.player)) or (LFlags and AMF_TARGETEMITTER <> 0) then
  begin
    LTarget := AActor;
  end
  else if (Assigned(AActor.target)) and (LFlags and AMF_TARGETNONPLAYER <> 0) then
  begin
    LTarget := AActor.target;
  end
  else if (Assigned(AActor.target)) and (Assigned(AActor.target.player)) then
  begin
    LTarget := AActor.target;
  end;

  if LFlags and AMF_EMITFROMTARGET <> 0 then
    LEmitter := LTarget;

  if (Assigned(LTarget)) and (Assigned(LEmitter)) then
    P_NoiseAlertEx(LTarget, LEmitter, LMaxdist);
end;

//==============================================================================
//
// P_LocalEarthQuake
//
//==============================================================================
class procedure TCommonSearchActions.P_LocalEarthQuake(const AActor: Pmobj_t; const ATics: integer; const AIntensity: fixed_t; const AMaxdist: fixed_t);
var
  LI: integer;
  LDist: fixed_t;
  LFrac: fixed_t;
  LTestintensity: fixed_t;
begin
  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - TGameSession.Players[LI].mo.x, AActor.y - TGameSession.Players[LI].mo.y);
      LDist := TMapUtilRoutines.P_AproxDistance(AActor.z - TGameSession.Players[LI].mo.z, LDist); // 3d distance
      if LDist <= AMaxdist then
      begin
        if TGameSession.Players[LI].quaketics < ATics then
          TGameSession.Players[LI].quaketics := ATics;
        LFrac := TEngineFixedRoutines.FixedDiv(LDist, AMaxdist) * (FINEANGLES div 4);
        LTestintensity := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LFrac shr ANGLETOFINESHIFT], AIntensity); // JVAL: 20200508 - Curved
        if TGameSession.Players[LI].quakeintensity < LTestintensity then
          TGameSession.Players[LI].quakeintensity := LTestintensity;
      end;
    end;
end;

//==============================================================================
//
// A_LocalEarthQuake(tics: integer; [intensity: float = 1.0]; [maxdist: float = MAXINT]);
//
//==============================================================================
class procedure TCommonSearchActions.A_LocalEarthQuake(AActor: Pmobj_t);
var
  LTics: integer;
  LIntensity: integer;
  LMaxdist: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LTics := AActor.state.params.FixedVal[0];
  if AActor.state.params.Count > 1 then
    LIntensity := AActor.state.params.FixedVal[1]
  else
    LIntensity := FRACUNIT;
  if AActor.state.params.Count > 2 then
    LMaxdist := AActor.state.params.FixedVal[2]
  else
    LMaxdist := MAXINT;
  P_LocalEarthQuake(AActor, LTics, LIntensity, LMaxdist);
end;

//==============================================================================
//
// A_RemoveChildren([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveChildren(AActor: Pmobj_t);
var
  LFlags: integer;
  LThink: Pthinker_t;
  LMo: Pmobj_t;
begin
  if Assigned(AActor.state.params) then
    LFlags := AActor.state.params.IntVal[0]
  else
    LFlags := 0;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo.master = AActor then
        TCommonDamageActionsLocal.P_DoRemoveThing(LMo, LFlags);
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_RemoveSiblings([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveSiblings(AActor: Pmobj_t);
var
  LFlags: integer;
  LThink: Pthinker_t;
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.master) then
    exit;

  if Assigned(AActor.state.params) then
    LFlags := AActor.state.params.IntVal[0]
  else
    LFlags := 0;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo <> AActor then
        if LMo.master = AActor.master then
          TCommonDamageActionsLocal.P_DoRemoveThing(LMo, LFlags);
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_KillChildren
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillChildren(AActor: Pmobj_t);
var
  LThink: Pthinker_t;
  LMo: Pmobj_t;
begin
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo.master = AActor then
        TInteractionRoutines.P_DamageMobj(LMo, AActor, AActor, LMo.health);
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_KillSiblings
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillSiblings(AActor: Pmobj_t);
var
  LThink: Pthinker_t;
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.master) then
    exit;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo <> AActor then
        if LMo.master = AActor.master then
          TInteractionRoutines.P_DamageMobj(LMo, AActor, AActor, LMo.health);
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_Weave(xyspeed: integer, zspeed: integer, xydist: float, zdist: float)
//
//==============================================================================
class procedure TCommonMovementActions.A_Weave(AActor: Pmobj_t);
var
  LXyspeed: integer;
  LZspeed: integer;
  LXydist: fixed_t;
  LZdist: fixed_t;
  LNewX, LNewY: fixed_t;
  LWeaveXY, LWeaveZ: integer;
  LAngle: angle_t;
  LDist: fixed_t;
begin
  LXyspeed := 2;
  LZspeed := 2;
  LXydist := 2 * FRACUNIT;
  LZdist := FRACUNIT;
  if Assigned(AActor.state.params) then
  begin
    if AActor.state.params.Count >= 1 then
    begin
      LXyspeed := AActor.state.params.IntVal[0];
      if AActor.state.params.Count >= 2 then
      begin
        LZspeed := AActor.state.params.IntVal[1];
        if AActor.state.params.Count >= 3 then
        begin
          LXydist := AActor.state.params.FixedVal[2];
          if AActor.state.params.Count >= 4 then
          begin
            LZdist := AActor.state.params.FixedVal[3];
          end;
        end;
      end;
    end;
  end;

  LWeaveXY := AActor.WeaveIndexXY;
  LWeaveZ := AActor.WeaveIndexZ;
  LAngle := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;

  LDist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[LWeaveXY], LXydist);
  LNewX := AActor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], LDist);
  LDist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[LWeaveZ], LZdist);
  LNewY := AActor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], LDist);
  LWeaveXY := (LWeaveXY + LXyspeed) and FLOATBOBMASK;
  LDist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[LWeaveXY], LXydist);
  LNewX := LNewX - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], LDist);
  LDist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[LWeaveZ], LZdist);
  LNewY := LNewY - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], LDist);
  TMapBaseRoutines.P_TryMove(AActor, LNewX, LNewY);
  LDist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[LWeaveXY], LZdist);
  AActor.z := AActor.z - LDist;
  LWeaveZ := (LWeaveZ + LZspeed) and FLOATBOBMASK;
  AActor.z := AActor.z + FloatBobOffsets[LWeaveZ];

  AActor.WeaveIndexXY := LWeaveXY;
  AActor.WeaveIndexZ := LWeaveZ;
end;

//==============================================================================
//
// A_SetWeaveIndexXY(weavexy: integer)
//
//==============================================================================
class procedure TCommonMovementActions.A_SetWeaveIndexXY(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.WeaveIndexXY := AActor.state.params.IntVal[0] and FLOATBOBMASK;
end;

//==============================================================================
//
// A_SetWeaveIndexZ(weavez: integer)
//
//==============================================================================
class procedure TCommonMovementActions.A_SetWeaveIndexZ(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.WeaveIndexZ := AActor.state.params.IntVal[0] and FLOATBOBMASK;
end;

//==============================================================================
//
// A_SetWeaveIndexes(weavexy: integer, weavez: integer)
//
//==============================================================================
class procedure TCommonMovementActions.A_SetWeaveIndexes(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2) then
    exit;

  AActor.WeaveIndexXY := AActor.state.params.IntVal[0] and FLOATBOBMASK;
  AActor.WeaveIndexZ := AActor.state.params.IntVal[1] and FLOATBOBMASK;
end;

//==============================================================================
//
// A_SetSpriteDX
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetSpriteDX(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.spriteDX := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetSpriteDY
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetSpriteDY(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.spriteDY := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetHeight(newheight: float)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetHeight(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.height := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetFriction(newfriction: float)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFriction(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  AActor.friction := AActor.state.params.FixedVal[0];
end;

//==============================================================================
//
//  A_PlayerHurtExplode(damage: integer; radius: integer);
//
//==============================================================================
class procedure TCommonDamageActions.A_PlayerHurtExplode(AActor: Pmobj_t);
var
  LDamage: integer;
  LRadius: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LDamage := AActor.state.params.IntVal[0];
  LRadius := AActor.state.params.IntVal[1];
  TMapBaseRoutines.P_RadiusAttackPlayer(AActor, AActor.target, LDamage, LRadius);

  if AActor.z <= AActor.floorz then
    TMobjBaseRoutines.P_HitFloor(AActor);
end;

//==============================================================================
//
//  A_SetPainChance(value: integer);
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetPainChance(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  AActor.painchance := AActor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetPushable
//
//==============================================================================
class procedure TCommonGameDependentActions.A_SetPushable(AActor: Pmobj_t);
begin
{$IFDEF DOOM_OR_STRIFE}
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_PUSHABLE;
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
  AActor.flags2 := AActor.flags2 or MF2_PUSHABLE;
{$ENDIF}
end;

//==============================================================================
// A_UnSetPushable
//
// A_SetPushable
//
//==============================================================================
class procedure TCommonGameDependentActions.A_UnSetPushable(AActor: Pmobj_t);
begin
{$IFDEF DOOM_OR_STRIFE}
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_PUSHABLE;
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
  AActor.flags2 := AActor.flags2 and not MF2_PUSHABLE;
{$ENDIF}
end;

//  A_MatchTargetZ(const zspeed, threshold, [maxmomz])
//
//==============================================================================
class procedure TCommonMovementActions.A_MatchTargetZ(AActor: Pmobj_t);
var
  LSpeed: fixed_t;
  LThreshold: fixed_t;
  LMaxmomz: fixed_t;
begin
  if not Assigned(AActor.target) then
    exit;

  if not Assigned(AActor.state.params) then
  begin
    LSpeed := FRACUNIT;
    LThreshold := FRACUNIT;
    LMaxmomz := AActor.info.speed;
  end
  else
  begin
    if AActor.state.params.Count > 0 then
    begin
      LSpeed := AActor.state.params.FixedVal[0];
      if LSpeed = 0 then
        exit;
    end
    else
      LSpeed := FRACUNIT;

    if AActor.state.params.Count > 1 then
      LThreshold := AActor.state.params.FixedVal[1]
    else
      LThreshold := FRACUNIT;

    if AActor.state.params.Count > 2 then
      LMaxmomz := AActor.state.params.FixedVal[2]
    else
      LMaxmomz := AActor.info.speed;
  end;

  if LMaxmomz < 256 then
    LMaxmomz := LMaxmomz * FRACUNIT;

  if AActor.z + AActor.momz < AActor.target.z - LThreshold then
  begin
    AActor.momz := AActor.momz + LSpeed;
    if AActor.momz > LMaxmomz then
      AActor.momz := LMaxmomz;
    if AActor.momz < 0 then
      AActor.momz := 0;
  end
  else if AActor.z + AActor.momz > AActor.target.z + LThreshold then
  begin
    AActor.momz := AActor.momz - LSpeed;
    if AActor.momz < -LMaxmomz then
      AActor.momz := -LMaxmomz;
    if AActor.momz > 0 then
      AActor.momz := 0;
  end
  else
  begin
    AActor.momz := AActor.momz * 15 div 16;
    if AActor.momz > LMaxmomz then
      AActor.momz := LMaxmomz
    else if AActor.momz < -LMaxmomz then
      AActor.momz := -LMaxmomz;
  end;

  // JVAL: 20200421 - Do not slam to floor - ceiling
  if AActor.z + AActor.momz + AActor.height >= AActor.ceilingz then
    AActor.momz := (AActor.ceilingz - AActor.z - AActor.height) div 2
  else if AActor.z + AActor.momz <= AActor.floorz then
    AActor.momz := AActor.floorz - AActor.z;
end;

//==============================================================================
//
// A_SetInteractive
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetInteractive(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_INTERACTIVE;
end;

//==============================================================================
//
// A_UnSetInteractive
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetInteractive(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_INTERACTIVE;
end;

//==============================================================================
//
// P_NearestPlayer
//
//==============================================================================
class function TCommonSearchActions.P_NearestPlayer(const AMo: Pmobj_t): Pplayer_t;
var
  LI: integer;
  LNearest: fixed_t;
  LDist: fixed_t;
begin
  result := nil;
  LNearest := MAXINT;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      if (Assigned(TGameSession.Players[LI].mo)) and (TGameSession.Players[LI].mo <> AMo) then
        if TGameSession.Players[LI].mo.health >= 0 then
        begin
          LDist := TMapUtilRoutines.P_AproxDistance(TGameSession.Players[LI].mo.x - AMo.x, TGameSession.Players[LI].mo.y - AMo.y);
          if LDist < LNearest then
          begin
            LNearest := LDist;
            result := @TGameSession.Players[LI];
          end;
        end;
end;

//==============================================================================
//
// P_CheckFlag
//
//==============================================================================
class function TCommonGameDependentActions.P_CheckFlag(const AMo: Pmobj_t; const AAflag: string): boolean;
var
  LSflag: string;
  LFlg: Cardinal;
  LM: boolean;
  LIdx: integer;
begin
  if not Assigned(AMo) then
  begin
    result := false;
    exit;
  end;

  LSflag := TDelphiRoutines.strtrim(TDelphiRoutines.strupper(AAflag));
  if LSflag = '' then
  begin
    result := false;
    exit;
  end;

  if LSflag[1] = '+' then
  begin
    Delete(LSflag, 1, 1);
    if LSflag = '' then
    begin
      result := false;
      exit;
    end;
  end;

  LM := LSflag[1] = 'M';

  LIdx := -1;

  if LM then
    LIdx := TDehMainRoutines.mobj_flags.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags.IndexOf('MF_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags and LFlg <> 0;
    exit;
  end;

{$IFDEF HERETIC_OR_HEXEN}
  if LM then
    LIdx := TDehMainRoutines.mobj_flags2.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags2.IndexOf('MF2_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags2 and LFlg <> 0;
    exit;
  end;
{$ENDIF}

  if LM then
    LIdx := TDehMainRoutines.mobj_flags_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags_ex.IndexOf('MF_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags_ex and LFlg <> 0;
    exit;
  end;

  if LM then
    LIdx := TDehMainRoutines.mobj_flags2_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags2_ex.IndexOf('MF2_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags2_ex and LFlg <> 0;
    exit;
  end;

  if LM then
    LIdx := TDehMainRoutines.mobj_flags3_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags3_ex.IndexOf('MF3_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags3_ex and LFlg <> 0;
    exit;
  end;

  if LM then
    LIdx := TDehMainRoutines.mobj_flags4_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags4_ex.IndexOf('MF4_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags4_ex and LFlg <> 0;
    exit;
  end;

  if LM then
    LIdx := TDehMainRoutines.mobj_flags5_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags5_ex.IndexOf('MF5_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags5_ex and LFlg <> 0;
    exit;
  end;

  if LM then
    LIdx := TDehMainRoutines.mobj_flags6_ex.IndexOf(LSflag);
  if LIdx < 0 then
    LIdx := TDehMainRoutines.mobj_flags6_ex.IndexOf('MF6_EX_' + LSflag);
  if LIdx >= 0 then
  begin
    LFlg := 1 shl LIdx;
    result := AMo.flags6_ex and LFlg <> 0;
    exit;
  end;

  result := false;
end;

//==============================================================================
//
// P_GetPlayerMeleeRange
//
//==============================================================================
class function TCommonGameDependentActions.P_GetPlayerMeleeRange(const AP: Pplayer_t): fixed_t;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
    result :=
{$IFDEF STRIFE}PLAYERMELEERANGE
{$ELSE}MELEERANGE
{$ENDIF}
  else
  begin
    result := AP.mo.info.meleerange;
    if result = 0 then
      result :=
{$IFDEF STRIFE}PLAYERMELEERANGE
{$ELSE}MELEERANGE
{$ENDIF}
    else if result < FRACUNIT then
      result := result * FRACUNIT;
  end;
end;

//==============================================================================
//
// A_SetMonsterInfight
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetMonsterInfight(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_DONTINFIGHTMONSTERS;
end;

//==============================================================================
//
// A_UnSetMonsterInfight
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetMonsterInfight(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_DONTINFIGHTMONSTERS;
end;

//==============================================================================
//
// P_CheckCustomMeleeRange
//
//==============================================================================
class function TCommonGameDependentActions.P_CheckCustomMeleeRange(AActor: Pmobj_t; AMrange: integer): boolean;
var
  LMo: Pmobj_t;
  LDist: fixed_t;
begin
  LMo := AActor.target;
  if not Assigned(LMo) then
  begin
    result := false;
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(LMo, AActor) then
  begin
    result := false;
    exit;
  end;

  LDist := TMapUtilRoutines.P_AproxDistance(LMo.x - AActor.x, LMo.y - AActor.y);

  if LDist >= AMrange then
  begin
    result := false;
    exit;
  end;

{$IFDEF DOOM_OR_STRIFE}
  // JVAL: 20210207 - Added MF3_EX_MELEECHECKZ
  if AActor.flags3_ex and MF3_EX_MELEECHECKZ <> 0 then
{$ENDIF}
  begin
    if LMo.z > AActor.z + AActor.height then
    begin // Target is higher than the attacker
      result := false;
      exit;
    end;

    if AActor.z > LMo.z + LMo.height then
    begin // Attacker is higher
      result := false;
      exit;
    end;
  end;

  result := TSightRoutines.P_CheckSight(AActor, AActor.target);
end;

//----------------------------------------------------------------------------
//
// FUNC P_FaceMobj
//
// Returns 1 if 'source' needs to turn clockwise, or 0 if 'source' needs
// to turn counter clockwise.  'delta' is set to the amount 'source'
// needs to turn.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class function TCommonMovementActions.P_FaceMobj(ASource: Pmobj_t; ATarget: Pmobj_t; var ADelta: angle_t): integer;
var
  LDiff: angle_t;
  LAngle1: angle_t;
  LAngle2: angle_t;
begin
  LAngle1 := ASource.angle;
  LAngle2 := TRendererMain.R_PointToAngle2(ASource.x, ASource.y, ATarget.x, ATarget.y);
  if LAngle2 > LAngle1 then
  begin
    LDiff := LAngle2 - LAngle1;
    if LDiff > ANG180 then
    begin
      ADelta := ANGLE_MAX - LDiff;
      result := 0;
    end
    else
    begin
      ADelta := LDiff;
      result := 1;
    end;
  end
  else
  begin
    LDiff := LAngle1 - LAngle2;
    if LDiff > ANG180 then
    begin
      ADelta := ANGLE_MAX - LDiff;
      result := 1;
    end
    else
    begin
      ADelta := LDiff;
      result := 0;
    end;
  end;
end;

//==============================================================================
//
// mbf21: P_CheckFov
// Returns true if t2 is within t1's field of view.
// Not directly related to P_CheckSight, but often
// used in tandem.
//
// Adapted from Eternity, so big thanks to Quasar
//
//==============================================================================
class function TCommonSearchActions.P_CheckFov(AT1, AT2: Pmobj_t; AFfov: angle_t): boolean;
var
  LAngle, LMinang, LMaxang: angle_t;
begin
  LAngle := TRendererMain.R_PointToAngle2(AT1.x, AT1.y, AT2.x, AT2.y);
  LMinang := AT1.angle - AFfov div 2;
  LMaxang := AT1.angle + AFfov div 2;

  if LMinang > LMaxang then
    result := (LAngle >= LMinang) or (LAngle <= LMaxang)
  else
    result := (LAngle >= LMinang) and (LAngle <= LMaxang);
end;

//==============================================================================
//
// mbf21: RoughBlockCheck
// [XA] adapted from Hexen -- used by P_RoughTargetSearch
//
//==============================================================================
class function TCommonSearchActionsLocal.RoughBlockCheck(AMo: Pmobj_t; AIndex: integer; AFfov: angle_t): Pmobj_t;
var
  LMobj: Pmobj_t;
  LLink: Pblocklinkitem_t;
  LI: integer;
begin
  LLink := @TSetupBaseRoutines.blocklinks[AIndex];

  for LI := 0 to LLink.size - 1 do
  begin
    LMobj := LLink.links[LI];

    // skip non-shootable actors
    if LMobj.flags and MF_COUNTKILL = 0 then
      continue;

    // skip the projectile's owner
    if LMobj = AMo.target then
      continue;

    // skip actors on the same "team", unless infighting or deathmatching
    if Assigned(AMo.target) then
      if TFriendRoutines.P_BothFriends(LMobj, AMo.target) and (LMobj <> AMo.target.target) then
        continue;

    // skip actors outside of specified FOV
    if (AFfov > 0) and not TCommonSearchActions.P_CheckFov(AMo, LMobj, AFfov) then
      continue;

    // skip actors not in line of sight
    if not TSightRoutines.P_CheckSight(AMo, LMobj) then
      continue;

    // all good! return it.
    result := LMobj;
    exit;
  end;

  // couldn't find a valid target
  result := nil;
end;

//==============================================================================
//
// P_RoughTargetSearch
//
// Searches though the surrounding mapblocks for monsters/players
//    distance is in MAPBLOCKUNITS
//
//==============================================================================
class function TCommonSearchActions.P_RoughTargetSearch(AMo: Pmobj_t; AFfov: angle_t; ADistance: integer): Pmobj_t;
var
  LBlockX: integer;
  LBlockY: integer;
  LStartX, LStartY: integer;
  LBlockIndex: integer;
  LFirstStop: integer;
  LSecondStop: integer;
  LThirdStop: integer;
  LFinalStop: integer;
  LCount: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LStartX := TEngineMapBlockRoutines.MapBlockIntX(int64(AMo.x) - int64(TSetupBaseRoutines.bmaporgx));
    LStartY := TEngineMapBlockRoutines.MapBlockIntY(int64(AMo.y) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    LStartX := TEngineMapBlockRoutines.MapBlockInt(AMo.x - TSetupBaseRoutines.bmaporgx);
    LStartY := TEngineMapBlockRoutines.MapBlockInt(AMo.y - TSetupBaseRoutines.bmaporgy);
  end;

  if (LStartX >= 0) and (LStartX < TSetupBaseRoutines.bmapwidth) and (LStartY >= 0) and (LStartY < TSetupBaseRoutines.bmapheight) then
  begin
    result := TCommonSearchActionsLocal.RoughBlockCheck(AMo, LStartY * TSetupBaseRoutines.bmapwidth + LStartX, AFfov);
    if Assigned(result) then
    begin // found a target right away
      exit;
    end;
  end;

  for LCount := 1 to ADistance do
  begin
    LBlockX := LStartX - LCount;
    LBlockY := LStartY - LCount;

    if LBlockY < 0 then
      LBlockY := 0
    else if LBlockY >= TSetupBaseRoutines.bmapheight then
      LBlockY := TSetupBaseRoutines.bmapheight - 1;

    if LBlockX < 0 then
      LBlockX := 0
    else if LBlockX >= TSetupBaseRoutines.bmapwidth then
      LBlockX := TSetupBaseRoutines.bmapwidth - 1;

    LBlockIndex := LBlockY * TSetupBaseRoutines.bmapwidth + LBlockX;
    LFirstStop := LStartX + LCount;
    if LFirstStop < 0 then
      continue;

    if LFirstStop >= TSetupBaseRoutines.bmapwidth then
      LFirstStop := TSetupBaseRoutines.bmapwidth - 1;

    LSecondStop := LStartY + LCount;
    if LSecondStop < 0 then
      continue;

    if LSecondStop >= TSetupBaseRoutines.bmapheight then
      LSecondStop := TSetupBaseRoutines.bmapheight - 1;

    LThirdStop := LSecondStop * TSetupBaseRoutines.bmapwidth + LBlockX;
    LSecondStop := LSecondStop * TSetupBaseRoutines.bmapwidth + LFirstStop;
    LFirstStop := LFirstStop + LBlockY * TSetupBaseRoutines.bmapwidth;
    LFinalStop := LBlockIndex;

    // Trace the first block section (along the top)
    while LBlockIndex <= LFirstStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(AMo, LBlockIndex, AFfov);
      if Assigned(result) then
      begin
        exit;
      end;
      inc(LBlockIndex);
    end;

    // Trace the second block section (right edge)
    dec(LBlockIndex);
    while LBlockIndex <= LSecondStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(AMo, LBlockIndex, AFfov);
      if Assigned(result) then
      begin
        exit;
      end;
      LBlockIndex := LBlockIndex + TSetupBaseRoutines.bmapwidth;
    end;

    // Trace the third block section (bottom edge)
    LBlockIndex := LBlockIndex - TSetupBaseRoutines.bmapwidth;
    while LBlockIndex >= LThirdStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(AMo, LBlockIndex, AFfov);
      if Assigned(result) then
      begin
        exit;
      end;
      dec(LBlockIndex);
    end;

    // Trace the final block section (left edge)
    inc(LBlockIndex);
    while LBlockIndex > LFinalStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(AMo, LBlockIndex, AFfov);
      if Assigned(result) then
      begin
        exit;
      end;
      LBlockIndex := LBlockIndex - TSetupBaseRoutines.bmapwidth;
    end;
  end;
  result := nil;
end;

// MBF21
//
// P_ResolveMBF21Flags
// JVAL: Convert MBF21 flags to DelphiDoom flags
//
//==============================================================================
const
  // the flags of the game that each MBF21 bit means (0: the game does not have it)
  MBF21_MASKS: TMbf21Masks = (
    NoGravity: MF_NOGRAVITY;
{$IFDEF HERETIC_OR_HEXEN}
    Flags2LowGravity: MF2_LOGRAV;
{$ELSE}
    Flags2LowGravity: 0;
{$ENDIF}
    FlagsExLowGravity: MF_EX_LOWGRAVITY;
    Flags2ExMediumGravity: MF2_EX_MEDIUMGRAVITY;
    Flags4ExShortMissileRange: MF4_EX_SHORTMRANGE;
    Flags4ExDamageIgnored: MF4_EX_DMGIGNORED;
    FlagsExNoRadiusDamage: MF_EX_NORADIUSDMG;
    Flags4ExForceRadiusDamage: MF4_EX_FORCERADIUSDMG;
    Flags4ExHigherMissileProbability: MF4_EX_HIGHERMPROB;
    Flags4ExRangeHalf: MF4_EX_RANGEHALF;
    Flags4ExNoThreshold: MF4_EX_NOTHRESHOLD;
    Flags4ExLongMeleeRange: MF4_EX_LONGMELEERANGE;
{$IFDEF HERETIC_OR_HEXEN}
    Flags2Boss: MF2_BOSS;
{$ELSE}
    Flags2Boss: 0;
{$ENDIF}
    FlagsExBoss: MF_EX_BOSS;
    Flags4ExMap07Boss1: MF4_EX_MAP07BOSS1;
    Flags4ExMap07Boss2: MF4_EX_MAP07BOSS2;
{$IFDEF DOOM}
    Flags4ExE1M8Boss: MF4_EX_E1M8BOSS;
    Flags4ExE2M8Boss: MF4_EX_E2M8BOSS;
    Flags4ExE3M8Boss: MF4_EX_E3M8BOSS;
    Flags4ExE4M6Boss: MF4_EX_E4M6BOSS;
    Flags4ExE4M8Boss: MF4_EX_E4M8BOSS;
{$ELSE}
    Flags4ExE1M8Boss: 0;
    Flags4ExE2M8Boss: 0;
    Flags4ExE3M8Boss: 0;
    Flags4ExE4M6Boss: 0;
    Flags4ExE4M8Boss: 0;
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
    Flags2Rip: MF2_RIP;
    Flags4ExRip: 0;
{$ELSE}
    Flags2Rip: 0;
    Flags4ExRip: MF4_EX_RIP;
{$ENDIF}
    Flags2ExFullVolumeDeath: MF2_EX_FULLVOLDEATH;
    Flags2ExFullVolumeSee: MF2_EX_FULLVOLSEE
  );

class procedure TCommonGameDependentActions.P_ResolveMBF21Flags(const AM: Pmobjinfo_t);
var
  LWords: TMbf21FlagWords;
begin
  LWords.Flags := AM.flags;
{$IFDEF HERETIC_OR_HEXEN}
  LWords.Flags2 := AM.flags2;
{$ELSE}
  LWords.Flags2 := 0;
{$ENDIF}
  LWords.FlagsEx := AM.flags_ex;
  LWords.Flags2Ex := AM.flags2_ex;
  LWords.Flags4Ex := AM.flags4_ex;

  TMbf21Flags.Resolve(AM.mbf21bits, MBF21_MASKS, LWords);

  AM.flags := LWords.Flags;
{$IFDEF HERETIC_OR_HEXEN}
  AM.flags2 := LWords.Flags2;
{$ENDIF}
  AM.flags_ex := LWords.FlagsEx;
  AM.flags2_ex := LWords.Flags2Ex;
  AM.flags4_ex := LWords.Flags4Ex;
end;

//==============================================================================
// P_InfightingImmune
//
// mbf21: dehacked infighting groups
//
//==============================================================================
class function TCommonFriendActions.P_InfightingImmune(ATarget, ASource: Pmobj_t): boolean;
begin
  result :=  // not default behaviour, and same group
    (ATarget.infighting_group <> IG_DEFAULT) and
    (ATarget.infighting_group = ASource.infighting_group);
end;

//==============================================================================
// P_ProjectileImmune
//
// mbf21: dehacked projectile groups
//
//==============================================================================
class function TCommonFriendActions.P_ProjectileImmune(ATarget, ASource: Pmobj_t): boolean;
begin
  result :=
    ( // PG_GROUPLESS means no immunity, even to own species
      (ATarget.projectile_group <> PG_GROUPLESS) or
      (ATarget = ASource)
    ) and
    (
      ( // target type has default behaviour, and things are the same type
        (ATarget.projectile_group = PG_DEFAULT) and
        (ASource._type = ATarget._type)
      ) or
      ( // target type has special behaviour, and things have the same group
        (ATarget.projectile_group <> PG_DEFAULT) and
        (ATarget.projectile_group = ASource.projectile_group)
      )
    );
end;

//==============================================================================
// P_SplashImmune
//
// mbf21: dehacked splash groups
//
//==============================================================================
class function TCommonFriendActions.P_SplashImmune(ATarget, ASpot: Pmobj_t): boolean;
begin
  result := // not default behaviour and same group
    (ATarget.splash_group <> SG_DEFAULT) and
    (ATarget.splash_group = ASpot.splash_group);
end;

//==============================================================================
//
// P_CheckStateArgs
// JVAL: Check arguments for MBF21 codeprs
//
//==============================================================================
class function TCommonStateParamActions.P_CheckStateArgs(AState: Pstate_t): boolean;
var
  LDehAction: TActionEntry;
  LDehArgcount: integer;
  LI: integer;
  LTmpargs: array[0..MAX_STATE_ARGS - 1] of integer;
  LSargs: string;
begin
  if not Assigned(AState) then
  begin
    result := false;
    Exit;
  end;

  if AState.flags_ex and MF_EX_STATE_ARGS_CHECKED <> 0 then
  begin
    result := AState.flags_ex and MF_EX_STATE_ARGS_ERROR = 0;
    Exit;
  end;

  AState.flags_ex := AState.flags_ex or MF_EX_STATE_ARGS_CHECKED;

  if not TDehBaseRoutines.DEH_ActionEntry(AState.action, LDehAction) then
  begin
    I_Warning('P_CheckStateArgs(): Unregistered function found in state "%d"'#13#10, [(NativeInt(AState) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t)]);
    AState.flags_ex := AState.flags_ex or MF_EX_STATE_ARGS_ERROR;
    result := false;
    exit;
  end;

  LDehArgcount := Length(LDehAction.DefaultArguments);

  if Assigned(AState.params) then
  begin
    if AState.params.Count = LDehArgcount then
    begin
      result := true;
      exit;
    end
    else if AState.argsdefined <> 0 then
    begin
      if AState.params.Count >= LDehArgcount then
      begin
        I_Warning('P_CheckStateArgs(): Action has %d parameters, i.e. more than %d parameters in state "%d"'#13#10, [AState.params.Count, LDehArgcount, (NativeInt(AState) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t)]);
        AState.flags_ex := AState.flags_ex or MF_EX_STATE_ARGS_ERROR;
        result := false;
        exit;
      end
      else
      begin
        I_Warning('P_CheckStateArgs(): Action has %d parameters, i.e. less than %d parameters in state "%d"'#13#10, [AState.params.Count, LDehArgcount, (NativeInt(AState) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t)]);
        AState.flags_ex := AState.flags_ex or MF_EX_STATE_ARGS_ERROR;
        result := true;
        exit;
      end;
    end;
  end;

  if LDehArgcount = 0 then
  begin
    result := true;
    exit;
  end;

  LSargs := '';
  for LI := 0 to LDehArgcount - 1 do
  begin
    if AState.argsdefined and (1 shl LI) <> 0 then
      LTmpargs[LI] := AState.args[LI]
    else
      LTmpargs[LI] := LDehAction.DefaultArguments[LI];
    if LI = 0 then
      LSargs := TDelphiRoutines.itoa(LTmpargs[LI])
    else
      LSargs := LSargs + ', ' + TDelphiRoutines.itoa(LTmpargs[LI]);
  end;

  // only numbers (the default arguments): the list never asks the evaluator
  AState.params := TCustomParamList.Create(LSargs, nil);
  result := AState.params.Count = LDehArgcount;
end;

//==============================================================================
//
// A_SpawnObject
// Basically just A_Spawn with better behavior and more args.
//   args[0]: Type of actor to spawn
//   args[1]: Angle (degrees, in fixed point), relative to calling actor's angle
//   args[2]: X spawn offset (fixed point), relative to calling actor
//   args[3]: Y spawn offset (fixed point), relative to calling actor
//   args[4]: Z spawn offset (fixed point), relative to calling actor
//   args[5]: X velocity (fixed point)
//   args[6]: Y velocity (fixed point)
//   args[7]: Z velocity (fixed point)
//
//==============================================================================
class procedure TCommonSpawnActions.A_SpawnObject(AActor: Pmobj_t);
var
  LTyp, LOfsX, LOfsY, LOfsZ, LVelX, LVelY, LVelZ: integer;
  LAngle: Int64;
  LAn: angle_t;
  LFan, LDx, LDy: integer;
  LMo: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  LTyp := AActor.state.params.IntVal[0] - 1;
  if LTyp < 0 then
    Exit;
  LAngle := AActor.state.params.MBF21FixedVal[1];
  LOfsX := AActor.state.params.MBF21FixedVal[2];
  LOfsY := AActor.state.params.MBF21FixedVal[3];
  LOfsZ := AActor.state.params.MBF21FixedVal[4];
  LVelX := AActor.state.params.MBF21FixedVal[5];
  LVelY := AActor.state.params.MBF21FixedVal[6];
  LVelZ := AActor.state.params.MBF21FixedVal[7];

  // calculate position offsets
  LAn := AActor.angle + (LAngle * FRACUNIT) div 360;
  LFan := LAn shr ANGLETOFINESHIFT;
  LDx := TEngineFixedRoutines.FixedMul(LOfsX, TEngineTableRoutines.finecosine[LFan]) - TEngineFixedRoutines.FixedMul(LOfsY, TEngineTableRoutines.finesine[LFan]);
  LDy := TEngineFixedRoutines.FixedMul(LOfsX, TEngineTableRoutines.finesine[LFan]) + TEngineFixedRoutines.FixedMul(LOfsY, TEngineTableRoutines.finecosine[LFan]);

  // spawn it, yo
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x + LDx, AActor.y + LDy, AActor.z + LOfsZ, LTyp);
  if not Assigned(LMo) then
    exit;

  // angle dangle
  LMo.angle := LAn;

  // set velocity
  LMo.momx := TEngineFixedRoutines.FixedMul(LVelX, TEngineTableRoutines.finecosine[LFan]) - TEngineFixedRoutines.FixedMul(LVelY, TEngineTableRoutines.finesine[LFan]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LVelX, TEngineTableRoutines.finesine[LFan]) + TEngineFixedRoutines.FixedMul(LVelY, TEngineTableRoutines.finecosine[LFan]);
  LMo.momz := LVelZ;
end;

//==============================================================================
//
// A_MonsterProjectile
// A parameterized monster projectile attack.
//   args[0]: Type of actor to spawn
//   args[1]: Angle (degrees, in fixed point), relative to calling actor's angle
//   args[2]: Pitch (degrees, in fixed point), relative to calling actor's pitch; approximated
//   args[3]: X/Y spawn offset, relative to calling actor's angle
//   args[4]: Z spawn offset, relative to actor's default projectile fire height
//
//==============================================================================
class procedure TCommonSpawnActions.A_MonsterProjectile(AActor: Pmobj_t);
var
  LTyp, LPitch, LSpawnofsXy, LSpawnofsZ: integer;
  LAngle: Int64;
  LMo: Pmobj_t;
  LAn: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LTyp := AActor.state.params.IntVal[0] - 1;
  if LTyp < 0 then
    exit;
  LAngle := AActor.state.params.MBF21FixedVal[1];
  LPitch := AActor.state.params.MBF21FixedVal[2];
  LSpawnofsXy := AActor.state.params.MBF21FixedVal[3];
  LSpawnofsZ := AActor.state.params.MBF21FixedVal[4];

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, LTyp);
  if not Assigned(LMo) then
    exit;

  // adjust angle
  LMo.angle := LMo.angle + (LAngle * FRACUNIT) div 360;
  LAn := LMo.angle shr ANGLETOFINESHIFT;
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);

  // adjust pitch (approximated, using Doom's ye olde
  // finetangent table; same method as monster aim)
  LMo.momz := LMo.momz + TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.DegToSlope(LPitch));

  // adjust position
  LAn := (AActor.angle - ANG90) div ANGLETOFINEUNIT;
  LMo.x := LMo.x + TEngineFixedRoutines.FixedMul(LSpawnofsXy, TEngineTableRoutines.finecosine[LAn]);
  LMo.y := LMo.y + TEngineFixedRoutines.FixedMul(LSpawnofsXy, TEngineTableRoutines.finesine[LAn]);
  LMo.z := LMo.z + LSpawnofsZ;

  // always set the 'tracer' field, so this pointer
  // can be used to fire seeker missiles at will.
  LMo.tracer := AActor.target;
end;

//==============================================================================
//
// A_MonsterBulletAttack
// A parameterized monster bullet attack.
//   args[0]: Horizontal spread (degrees, in fixed point)
//   args[1]: Vertical spread (degrees, in fixed point)
//   args[2]: Number of bullets to fire; if not set, defaults to 1
//   args[3]: Base damage of attack (e.g. for 3d5, customize the 3); if not set, defaults to 3
//   args[4]: Attack damage modulus (e.g. for 3d5, customize the 5); if not set, defaults to 5
//
//==============================================================================
class procedure TCommonAttackActions.A_MonsterBulletAttack(AActor: Pmobj_t);
var
  LHspread, LVspread, LNumbullets, LDamagebase, LDamagemod: integer;
  LAimslope, LI, LDamage, LAngle, LSlope: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LHspread := AActor.state.params.MBF21FixedVal[0];
  LVspread := AActor.state.params.MBF21FixedVal[1];
  LNumbullets := AActor.state.params.IntVal[2];
  LDamagebase := AActor.state.params.IntVal[3];
  LDamagemod := AActor.state.params.IntVal[4];

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TSoundRoutines.S_StartSound(AActor, AActor.info.attacksound);

  LAimslope := TMapBaseRoutines.P_AimLineAttack(AActor, AActor.angle, MISSILERANGE);

  for LI := 0 to LNumbullets - 1 do
  begin
    LDamage := ((TEngineRandomRoutines.N_Random mod LDamagemod) + 1) * LDamagebase;
    LAngle := AActor.angle + TEngineRandomRoutines.P_RandomHitscanAngle(LHspread);
    LSlope := LAimslope + TEngineRandomRoutines.P_RandomHitscanSlope(LVspread);

    TMapBaseRoutines.P_LineAttack(AActor, LAngle, MISSILERANGE, LSlope, LDamage);
  end;
end;

//==============================================================================
//
// A_MonsterMeleeAttack
// A parameterized monster melee attack.
//   args[0]: Base damage of attack (e.g. for 3d8, customize the 3); if not set, defaults to 3
//   args[1]: Attack damage modulus (e.g. for 3d8, customize the 8); if not set, defaults to 8
//   args[2]: Sound to play if attack hits
//   args[3]: Range (fixed point); if not set, defaults to monster's melee range
//
//==============================================================================
class procedure TCommonAttackActions.A_MonsterMeleeAttack(AActor: Pmobj_t);
var
  LDamagebase, LDamagemod, LHitsound, LRange: integer;
  LDamage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LDamagebase := AActor.state.params.IntVal[0];
  LDamagemod := AActor.state.params.IntVal[1];

  if AActor.state.params.IsComputed[2] then
    LHitsound := AActor.state.params.IntVal[2]
  else
  begin
    LHitsound := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[2]);
    AActor.state.params.IntVal[2] := LHitsound;
  end;

  LRange := AActor.state.params.MBF21FixedVal[3];
  if LRange < 1024 then
    LRange := LRange * FRACUNIT;

  if LRange <= 0 then
  begin
    LRange := AActor.info.meleerange;
    if LRange = 0 then
      LRange := MELEERANGE;
  end;

  LRange := LRange + AActor.target.radius - 20 * FRACUNIT;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if not TCommonGameDependentActions.P_CheckCustomMeleeRange(AActor, LRange) then
    exit;

  if LHitsound > 0 then
    TSoundRoutines.S_StartSound(AActor, LHitsound);

  LDamage := (TEngineRandomRoutines.N_Random mod LDamagemod + 1) * LDamagebase;
  TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
end;

//==============================================================================
//
// A_RadiusDamage
// A parameterized version of A_Explode. Friggin' finally. :P
//   args[0]: Damage (int)
//   args[1]: Radius (also int; no real need for fractional precision here)
//
//==============================================================================
class procedure TCommonDamageActions.A_RadiusDamage(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  TMapBaseRoutines.P_RadiusAttackEx(AActor, AActor.target, AActor.state.params.IntVal[0], AActor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_NoiseAlert
// Alerts nearby monsters (via sound) to the calling actor's target's presence.
//
//==============================================================================
class procedure TCommonSearchActions.A_NoiseAlert(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.P_NoiseAlert(AActor.target, AActor);
end;

//
// mbf21: P_HealCorpse
// Check for ressurecting a body
//

//==============================================================================
//
// PIT_HealCheck
//
//==============================================================================
class function TCommonDamageActionsLocal.PIT_HealCheck(AThing: Pmobj_t): boolean;
var
  LMaxdist: integer;
  LCheck: boolean;
begin
  if AThing.flags and MF_CORPSE = 0 then
  begin
    result := true; // not a monster
    exit;
  end;

  if AThing.tics <> -1 then
  begin
    result := true; // not lying still yet
    exit;
  end;

  if AThing.info.raisestate = Ord(S_NULL) then
  begin
    result := true; // monster doesn't have a raise state
    exit;
  end;

  LMaxdist := AThing.info.radius + TCommonAttackActionsLocal.healtryradius;

  if (abs(AThing.x - TCommonAttackActionsLocal.healtryx) > LMaxdist) or
     (abs(AThing.y - TCommonAttackActionsLocal.healtryy) > LMaxdist) then
  begin
    result := true; // not actually touching
    exit;
  end;

  TCommonAttackActionsLocal.healcorpsehit := AThing;
  TCommonAttackActionsLocal.healcorpsehit.momx := 0;
  TCommonAttackActionsLocal.healcorpsehit.momy := 0;
  TCommonAttackActionsLocal.healcorpsehit.height := TDelphiRoutines._SHL(TCommonAttackActionsLocal.healcorpsehit.height, 2);
  LCheck := TMapBaseRoutines.P_CheckPosition(TCommonAttackActionsLocal.healcorpsehit, TCommonAttackActionsLocal.healcorpsehit.x, TCommonAttackActionsLocal.healcorpsehit.y);
  TCommonAttackActionsLocal.healcorpsehit.height := TDelphiRoutines._SHR2(TCommonAttackActionsLocal.healcorpsehit.height);

  if not LCheck then
    result := true    // doesn't fit here
  else
    result := false;  // got one, so stop checking
end;

//==============================================================================
//
// P_HealCorpse
//
//==============================================================================
class function TCommonDamageActions.P_HealCorpse(AActor: Pmobj_t; ARadius: integer; AHealstate: integer; AHealsound: integer): boolean;
var
  LXl, LXh: integer;
  LYl, LYh: integer;
  LBx, LBy: integer;
  LInfo: Pmobjinfo_t;
  LTemp: Pmobj_t;
begin
  if AActor.movedir <> Ord(DI_NODIR) then
  begin
    // check for corpses to raise
    TCommonAttackActionsLocal.healtryx := AActor.x + AActor.info.speed * xspeed[AActor.movedir];
    TCommonAttackActionsLocal.healtryy := AActor.y + AActor.info.speed * yspeed[AActor.movedir];

    if TSetupBaseRoutines.internalblockmapformat then
    begin
      LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TCommonAttackActionsLocal.healtryx) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS * 2);
      LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TCommonAttackActionsLocal.healtryx) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS * 2);
      LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TCommonAttackActionsLocal.healtryy) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS * 2);
      LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TCommonAttackActionsLocal.healtryy) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS * 2);
    end
    else
    begin
      LXl := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryx - TSetupBaseRoutines.bmaporgx - MAXRADIUS * 2);
      LXh := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryx - TSetupBaseRoutines.bmaporgx + MAXRADIUS * 2);
      LYl := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryy - TSetupBaseRoutines.bmaporgy - MAXRADIUS * 2);
      LYh := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryy - TSetupBaseRoutines.bmaporgy + MAXRADIUS * 2);
    end;

    TCommonAttackActionsLocal.healerobj := AActor;
    TCommonAttackActionsLocal.healtryradius := ARadius;
    for LBx := LXl to LXh do
    begin
      for LBy := LYl to LYh do
      begin
        // Call PIT_HealCheck to check
        // whether object is a corpse
        // that canbe raised.
        if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TCommonDamageActionsLocal.PIT_HealCheck) then
        begin
          // got one!
          LTemp := AActor.target;
          AActor.target := TCommonAttackActionsLocal.healcorpsehit;
          TEnemyBaseRoutines.A_FaceTarget(AActor);
          AActor.target := LTemp;

          TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AHealstate));
          if AHealsound > 0 then
            TSoundRoutines.S_StartSound(TCommonAttackActionsLocal.healcorpsehit, AHealsound);
          LInfo := TCommonAttackActionsLocal.healcorpsehit.info;

          TMobjBaseRoutines.P_SetMobjState(TCommonAttackActionsLocal.healcorpsehit, statenum_t(LInfo.raisestate));

          // phares
          TCommonAttackActionsLocal.healcorpsehit.height := LInfo.height; // fix Ghost bug
          TCommonAttackActionsLocal.healcorpsehit.radius := LInfo.radius; // fix Ghost bug
          TCommonAttackActionsLocal.healcorpsehit.flags := LInfo.flags;
          TCommonAttackActionsLocal.healcorpsehit.flags_ex := LInfo.flags_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags2_ex := LInfo.flags2_ex;
          // Inherit friend flag
          if AActor.flags2_ex and MF2_EX_FRIEND = 0 then
            TCommonAttackActionsLocal.healcorpsehit.flags2_ex := TCommonAttackActionsLocal.healcorpsehit.flags2_ex and not MF2_EX_FRIEND
          else
            TCommonAttackActionsLocal.healcorpsehit.flags2_ex := TCommonAttackActionsLocal.healcorpsehit.flags2_ex or MF2_EX_FRIEND;
          TCommonAttackActionsLocal.healcorpsehit.flags3_ex := LInfo.flags3_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags4_ex := LInfo.flags4_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags5_ex := LInfo.flags5_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags6_ex := LInfo.flags6_ex;
          TCommonAttackActionsLocal.healcorpsehit.health := LInfo.spawnhealth;
          TCommonAttackActionsLocal.healcorpsehit.target := nil;
          result := true;
          exit;
        end;
      end;
    end;
  end;

  result := false;
end;

//==============================================================================
//
// A_HealChase
// A parameterized version of A_VileChase.
//   args[0]: State to jump to on the calling actor when resurrecting a corpse
//   args[1]: Sound to play when resurrecting a corpse
//
//==============================================================================
class procedure TCommonDamageActions.A_HealChase(AActor: Pmobj_t);
var
  LState, LSound: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not AActor.state.params.IsComputed[0] then
  begin
    LState := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
    AActor.state.params.IntVal[0] := LState;
  end
  else
    LState := AActor.state.params.IntVal[0];

  if AActor.state.params.IsComputed[2] then
    LSound := AActor.state.params.IntVal[2]
  else
  begin
    LSound := TSoundsRoutines.S_GetSoundNumForName(AActor.state.params.StrVal[1]);
    AActor.state.params.IntVal[1] := LSound;
  end;

  if not P_HealCorpse(AActor, AActor.radius, LState, LSound) then
    TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// P_SeekerMissileEx
//
//==============================================================================
class function TCommonSpawnActions.P_SeekerMissileEx(AActor: Pmobj_t; var ATracer: Pmobj_t; const AThresh, ATurnMax: angle_t;
  const ACenterseek: boolean): boolean;
var
  LDir: integer;
  LDist: integer;
  LDelta: angle_t;
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LSpeed: fixed_t;
  LH2: fixed_t;
begin
  LTarget := ATracer;
  LSpeed := TMapUtilRoutines.P_AproxDistance(AActor.momx, AActor.momy);
  if (not Assigned(LTarget)) or (LSpeed = 0) then
  begin
    result := false;
    exit;
  end;

  if LTarget.flags and MF_SHOOTABLE = 0 then
  begin // Target died
    ATracer := nil;
    result := false;
    exit;
  end;

  LDir := TCommonMovementActions.P_FaceMobj(AActor, LTarget, LDelta);
  if LDelta > AThresh then
  begin
    LDelta := LDelta shr 1;
    if LDelta > ATurnMax then
      LDelta := ATurnMax;
  end;

  if LDir <> 0 then
  begin // Turn clockwise
    AActor.angle := AActor.angle + LDelta;
  end
  else
  begin // Turn counter clockwise
    AActor.angle := AActor.angle - LDelta;
  end;

  LAngle := AActor.angle shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAngle]);
  if (AActor.z + AActor.height < LTarget.z) or
     (LTarget.z + LTarget.height < AActor.z) or
     ACenterseek then
  begin // Need to seek vertically
    LDist := TMapUtilRoutines.P_AproxDistance(LTarget.x - AActor.x, LTarget.y - AActor.y);
    LDist := LDist div LSpeed;
    if LDist < 1 then
      LDist := 1;
    if ACenterseek then
      LH2 := LTarget.height div 2
    else
      LH2 := 0;
    AActor.momz := ((LTarget.z + LH2) - (AActor.z + AActor.height div 2)) div LDist;
  end;
  result := true;
end;

//==============================================================================
//
// A_SeekTracer
// A parameterized seeker missile function.
//   args[0]: direct-homing threshold angle (degrees, in fixed point)
//   args[1]: maximum turn angle (degrees, in fixed point)
//
//==============================================================================
class procedure TCommonSearchActions.A_SeekTracer(AActor: Pmobj_t);
var
  LThreshold, LMaxturnangle: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  LThreshold := TEngineTableRoutines.FixedToAngle(AActor.state.params.MBF21FixedVal[0]);
  LMaxturnangle := TEngineTableRoutines.FixedToAngle(AActor.state.params.MBF21FixedVal[1]);

  TCommonSpawnActions.P_SeekerMissileEx(AActor, AActor.tracer, LThreshold, LMaxturnangle, true);
end;

//==============================================================================
//
// A_FindTracer
// Search for a valid tracer (seek target), if the calling actor doesn't already have one.
//   args[0]: field-of-view to search in (degrees, in fixed point); if zero, will search in all directions
//   args[1]: distance to search (map blocks, i.e. 128 units)
//
//==============================================================================
class procedure TCommonSearchActions.A_FindTracer(AActor: Pmobj_t);
var
  LFfov: angle_t;
  LDist: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if Assigned(AActor.tracer) then
    exit;

  LFfov := TEngineTableRoutines.FixedToAngle(AActor.state.params.MBF21FixedVal[0]);
  LDist := AActor.state.params.IntVal[1];

  AActor.tracer := P_RoughTargetSearch(AActor, LFfov, LDist);
end;

//==============================================================================
//
// A_ClearTracer
// Clear current tracer (seek target).
//
//==============================================================================
class procedure TCommonSearchActions.A_ClearTracer(AActor: Pmobj_t);
begin
  AActor.tracer := nil;
end;

//==============================================================================
//
// A_JumpIfHealthBelow
// Jumps to a state if caller's health is below the specified threshold.
//   args[0]: State to jump to
//   args[1]: Health threshold
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfHealthBelow(AActor: Pmobj_t);
var
  LNewstate, LHealth: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  LHealth := AActor.state.params.IntVal[1];

  if AActor.health < LHealth then
  begin
    if not AActor.state.params.IsComputed[0] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
      AActor.state.params.IntVal[0] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_JumpIfTargetInSight
// Jumps to a state if caller's target is in line-of-sight.
//   args[0]: State to jump to
//   args[1]: Field-of-view to check (degrees, in fixed point); if zero, will check in all directions
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetInSight(AActor: Pmobj_t);
var
  LNewstate: integer;
  LFfov: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LFfov := TEngineTableRoutines.FixedToAngle(AActor.state.params.MBF21FixedVal[1]);

  // Check FOV first since it's faster
  if (LFfov > 0) and not TCommonSearchActions.P_CheckFov(AActor, AActor.target, LFfov) then
    exit;

  if TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    if not AActor.state.params.IsComputed[0] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
      AActor.state.params.IntVal[0] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_JumpIfTargetCloser
// Jumps to a state if caller's target is closer than the specified distance.
//   args[0]: State to jump to
//   args[1]: Distance threshold
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCloser(AActor: Pmobj_t);
var
  LNewstate: integer;
  LDistance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LDistance := AActor.state.params.MBF21FixedVal[1];

  if LDistance > TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.target.x, AActor.y - AActor.target.y) then
  begin
    if not AActor.state.params.IsComputed[0] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
      AActor.state.params.IntVal[0] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_JumpIfTracerInSight
// Jumps to a state if caller's tracer (seek target) is in line-of-sight.
//   args[0]: State to jump to
//   args[1]: Field-of-view to check (degrees, in fixed point); if zero, will check in all directions
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerInSight(AActor: Pmobj_t);
var
  LNewstate: integer;
  LFfov: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  LFfov := TEngineTableRoutines.FixedToAngle(AActor.state.params.MBF21FixedVal[1]);

  // Check FOV first since it's faster
  if (LFfov > 0) and not TCommonSearchActions.P_CheckFov(AActor, AActor.tracer, LFfov) then
    exit;

  if TSightRoutines.P_CheckSight(AActor, AActor.tracer) then
  begin
    if not AActor.state.params.IsComputed[0] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
      AActor.state.params.IntVal[0] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
// A_JumpIfTracerCloserMBF21
//
// A_JumpIfTracerCloser
// Jumps to a state if caller's tracer (seek target) is closer than the specified distance.
//   args[0]: State to jump to
//   args[1]: Distance threshold (fixed point)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCloserMBF21(AActor: Pmobj_t);
var
  LNewstate: integer;
  LDistance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  if not Assigned(AActor.tracer) then
    exit;

  LDistance := AActor.state.params.MBF21FixedVal[1];

  if LDistance > TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.tracer.x, AActor.y - AActor.tracer.y) then
  begin
    if not AActor.state.params.IsComputed[0] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
      AActor.state.params.IntVal[0] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

{$IFDEF HEXEN}
const
  MF_MBF21_DROPPED = $20000;
{$ENDIF}

{$IFDEF STRIFE}
const
  MF_MBF21_PICKUP = $800;
  MF_MBF21_SLIDE = $2000;
{$ENDIF}

const
  // The engine flags that the bits of a thing type (DEHACKED flags) turn on, shared by the three routines below
  MF_MBF21_ENGINE_MASK =
    MF_SPECIAL or
    MF_SOLID or
    MF_SHOOTABLE or
    MF_NOSECTOR or
    MF_NOBLOCKMAP or
    MF_AMBUSH or
    MF_JUSTHIT or
    MF_JUSTATTACKED or
    MF_SPAWNCEILING or
    MF_NOGRAVITY or
    MF_DROPOFF or
{$IFNDEF STRIFE}
    MF_PICKUP or
{$ENDIF}
    MF_NOCLIP or
{$IFDEF DOOM}
    MF_SLIDE or
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
    MF_SLIDEONWALLS or
{$ENDIF}
    MF_FLOAT or
{$IFNDEF STRIFE}
    MF_TELEPORT or
{$ENDIF}
    MF_MISSILE or
{$IFNDEF HEXEN}
    MF_DROPPED or
{$ENDIF}
    MF_SHADOW or
    MF_NOBLOOD or
    MF_CORPSE or
    MF_INFLOAT or
    MF_COUNTKILL or
{$IFDEF DOOM_OR_HERETIC}
    MF_COUNTITEM or
{$ENDIF}
{$IFNDEF STRIFE}
    MF_SKULLFLY or
{$ENDIF}
    MF_NOTDMATCH
{$IFNDEF STRIFE} or
    MF_TRANSLATION or
    (MF_TRANSLATION * 2)
{$ENDIF};

//==============================================================================
//
// P_SetMBF21Flags
//
//==============================================================================
class procedure TCommonGameDependentActionsLocal.P_SetMBF21Flags(const AM: Pmobj_t; const ABits, AMbf21bits: integer);
var
  LIstransparent: boolean;
  LIsfriend: boolean;
  LIsbouncy: boolean;
  LIstouchy: boolean;
  LFlags: integer;
begin
  LIstransparent := ABits < 0;
  LIsfriend := ABits and (1 shl 30) <> 0;
  LIsbouncy := ABits and (1 shl 29) <> 0;
  LIstouchy := ABits and (1 shl 28) <> 0;

  LFlags := ABits and MF_MBF21_ENGINE_MASK;

  AM.flags := AM.flags or LFlags;

{$IFDEF HEXEN}
  if LFlags and MF_MBF21_DROPPED <> 0 then
    AM.flags2 := AM.flags2 or MF2_DROPPED;
{$ENDIF}

{$IFDEF STRIFE}
  if LFlags and MF_MBF21_SLIDE <> 0 then
    AM.flags3_ex := AM.flags3_ex or MF3_EX_SLIDE;
{$ENDIF}

  if LIstransparent then
    AM.flags_ex := AM.flags_ex or MF_EX_TRANSPARENT;
  if LIsfriend then
    AM.flags2_ex := AM.flags2_ex or MF2_EX_FRIEND;
  if LIsbouncy then
    AM.flags3_ex := AM.flags3_ex or MF3_EX_BOUNCE;

  if AMbf21bits and MF_MBF21_LOGRAV <> 0 then
  begin
    AM.flags := AM.flags and not MF_NOGRAVITY;
{$IFDEF HERETIC_OR_HEXEN}
    AM.flags2 := AM.flags2 or MF2_LOGRAV;
{$ENDIF}
    AM.flags_ex := AM.flags_ex or MF_EX_LOWGRAVITY;
    AM.flags2_ex := AM.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
  end;

  if AMbf21bits and MF_MBF21_SHORTMRANGE <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_SHORTMRANGE;
  end;

  if AMbf21bits and MF_MBF21_DMGIGNORED <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_DMGIGNORED;
  end;

  if AMbf21bits and MF_MBF21_NORADIUSDMG <> 0 then
  begin
    AM.flags_ex := AM.flags_ex or MF_EX_NORADIUSDMG;
  end;

  if AMbf21bits and MF_MBF21_FORCERADIUSDMG <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_FORCERADIUSDMG;
  end;

  if AMbf21bits and MF_MBF21_HIGHERMPROB <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_HIGHERMPROB;
  end;

  if AMbf21bits and MF_MBF21_RANGEHALF <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_RANGEHALF;
  end;

  if AMbf21bits and MF_MBF21_NOTHRESHOLD <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_NOTHRESHOLD;
  end;

  if AMbf21bits and MF_MBF21_LONGMELEE <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_LONGMELEERANGE;
  end;

  if AMbf21bits and MF_MBF21_BOSS <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    AM.flags2 := AM.flags2 or MF2_BOSS;
{$ENDIF}
    AM.flags_ex := AM.flags_ex or MF_EX_BOSS;
  end;

  if AMbf21bits and MF_MBF21_MAP07BOSS1 <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_MAP07BOSS1;
  end;

  if AMbf21bits and MF_MBF21_MAP07BOSS2 <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex or MF4_EX_MAP07BOSS2;
  end;

  if AMbf21bits and MF_MBF21_E1M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex or MF4_EX_E1M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E2M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex or MF4_EX_E2M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E3M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex or MF4_EX_E3M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E4M6BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex or MF4_EX_E4M6BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E4M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex or MF4_EX_E4M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_RIP <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    AM.flags2 := AM.flags2 or MF2_RIP;
{$ELSE}
    AM.flags4_ex := AM.flags4_ex or MF4_EX_RIP;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_FULLVOLSOUNDS <> 0 then
  begin
    AM.flags2_ex := AM.flags2_ex or MF2_EX_FULLVOLDEATH;
    AM.flags2_ex := AM.flags2_ex or MF2_EX_FULLVOLSEE;
  end;
end;

//==============================================================================
//
// P_UnSetMBF21Flags
//
//==============================================================================
class procedure TCommonGameDependentActionsLocal.P_UnSetMBF21Flags(const AM: Pmobj_t; const ABits, AMbf21bits: integer);
var
  LIstransparent: boolean;
  LIsfriend: boolean;
  LIsbouncy: boolean;
  LIstouchy: boolean;
  LFlags: integer;
begin
  LIstransparent := ABits < 0;
  LIsfriend := ABits and (1 shl 30) <> 0;
  LIsbouncy := ABits and (1 shl 29) <> 0;
  LIstouchy := ABits and (1 shl 28) <> 0;

  LFlags := ABits and MF_MBF21_ENGINE_MASK;

  AM.flags := AM.flags and not LFlags;

{$IFDEF HEXEN}
  if LFlags and MF_MBF21_DROPPED <> 0 then
    AM.flags2 := AM.flags2 and not MF2_DROPPED;
{$ENDIF}

{$IFDEF STRIFE}
  if LFlags and MF_MBF21_PICKUP <> 0 then
    AM.flags3_ex := AM.flags3_ex and not MF3_EX_SLIDE;
{$ENDIF}

  if LIstransparent then
    AM.flags_ex := AM.flags_ex and not MF_EX_TRANSPARENT;
  if LIsfriend then
    AM.flags2_ex := AM.flags2_ex and not MF2_EX_FRIEND;
  if LIsbouncy then
    AM.flags3_ex := AM.flags3_ex and not MF3_EX_BOUNCE;

  if AMbf21bits and MF_MBF21_LOGRAV <> 0 then
  begin
    AM.flags := AM.flags and not MF_NOGRAVITY;
{$IFDEF HERETIC_OR_HEXEN}
    AM.flags2 := AM.flags2 and not MF2_LOGRAV;
{$ENDIF}
    AM.flags_ex := AM.flags_ex and not MF_EX_LOWGRAVITY;
    AM.flags2_ex := AM.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
  end;

  if AMbf21bits and MF_MBF21_SHORTMRANGE <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_SHORTMRANGE;
  end;

  if AMbf21bits and MF_MBF21_DMGIGNORED <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_DMGIGNORED;
  end;

  if AMbf21bits and MF_MBF21_NORADIUSDMG <> 0 then
  begin
    AM.flags_ex := AM.flags_ex and not MF_EX_NORADIUSDMG;
  end;

  if AMbf21bits and MF_MBF21_FORCERADIUSDMG <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_FORCERADIUSDMG;
  end;

  if AMbf21bits and MF_MBF21_HIGHERMPROB <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_HIGHERMPROB;
  end;

  if AMbf21bits and MF_MBF21_RANGEHALF <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_RANGEHALF;
  end;

  if AMbf21bits and MF_MBF21_NOTHRESHOLD <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_NOTHRESHOLD;
  end;

  if AMbf21bits and MF_MBF21_LONGMELEE <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_LONGMELEERANGE;
  end;

  if AMbf21bits and MF_MBF21_BOSS <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    AM.flags2 := AM.flags2 and not MF2_BOSS;
{$ENDIF}
    AM.flags_ex := AM.flags_ex and not MF_EX_BOSS;
  end;

  if AMbf21bits and MF_MBF21_MAP07BOSS1 <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_MAP07BOSS1;
  end;

  if AMbf21bits and MF_MBF21_MAP07BOSS2 <> 0 then
  begin
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_MAP07BOSS2;
  end;

  if AMbf21bits and MF_MBF21_E1M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_E1M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E2M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_E2M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E3M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_E3M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E4M6BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_E4M6BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E4M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_E4M8BOSS;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_RIP <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    AM.flags2 := AM.flags2 and not MF2_RIP;
{$ELSE}
    AM.flags4_ex := AM.flags4_ex and not MF4_EX_RIP;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_FULLVOLSOUNDS <> 0 then
  begin
    AM.flags2_ex := AM.flags2_ex and not MF2_EX_FULLVOLDEATH;
    AM.flags2_ex := AM.flags2_ex and not MF2_EX_FULLVOLSEE;
  end;
end;

//==============================================================================
//
// P_CheckMBF21Flags
//
//==============================================================================
class function TCommonGameDependentActionsLocal.P_CheckMBF21Flags(const AM: Pmobj_t; const ABits, AMbf21bits: integer): boolean;
var
  LIstransparent: boolean;
  LIsfriend: boolean;
  LIsbouncy: boolean;
  LIstouchy: boolean;
  LFlags: integer;
begin
  LIstransparent := ABits < 0;
  LIsfriend := ABits and (1 shl 30) <> 0;
  LIsbouncy := ABits and (1 shl 29) <> 0;
  LIstouchy := ABits and (1 shl 28) <> 0;

  LFlags := ABits and MF_MBF21_ENGINE_MASK;

  result := (AM.flags and LFlags = LFlags);
  if not result then
    exit;

{$IFDEF HEXEN}
  if LFlags and MF_MBF21_DROPPED <> 0 then
  begin
    result := AM.flags2 and MF2_DROPPED <> 0;
    if not result then
      exit;
  end;
{$ENDIF}

{$IFDEF STRIFE}
  if LFlags and MF_MBF21_SLIDE <> 0 then
  begin
    result := AM.flags3_ex and MF3_EX_SLIDE <> 0;
    if not result then
      exit;
  end;

  if LFlags and MF_MBF21_PICKUP <> 0 then
  begin
    result := Assigned(AM.player);
    if not result then
      exit;
  end;
{$ENDIF}

  if LIstransparent then
  begin
    result := AM.flags_ex and MF_EX_TRANSPARENT <> 0;
    if not result then
      exit;
  end;

  if LIsfriend then
  begin
    result := AM.flags2_ex and MF2_EX_FRIEND <> 0;
    if not result then
      exit;
  end;

  if LIsbouncy then
  begin
    result := AM.flags3_ex and MF3_EX_BOUNCE = MF3_EX_BOUNCE;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_LOGRAV <> 0 then
  begin
    result :=
      (AM.flags and MF_NOGRAVITY = 0) and
{$IFDEF HERETIC_OR_HEXEN}
      (AM.flags2 and MF2_LOGRAV <> 0) and
{$ENDIF}
      (AM.flags_ex and MF_EX_LOWGRAVITY <> 0) and
      (AM.flags2_ex and MF2_EX_MEDIUMGRAVITY = 0);
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_SHORTMRANGE <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_SHORTMRANGE <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_DMGIGNORED <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_DMGIGNORED <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_NORADIUSDMG <> 0 then
  begin
    result := AM.flags_ex and MF_EX_NORADIUSDMG <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_FORCERADIUSDMG <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_FORCERADIUSDMG <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_HIGHERMPROB <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_HIGHERMPROB <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_RANGEHALF <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_RANGEHALF <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_NOTHRESHOLD <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_NOTHRESHOLD <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_LONGMELEE <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_LONGMELEERANGE <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_BOSS <> 0 then
  begin
    result :=
{$IFDEF HERETIC_OR_HEXEN}
      (AM.flags2 and MF2_BOSS <> 0) and
{$ENDIF}
      (AM.flags_ex and MF_EX_BOSS <> 0);
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_MAP07BOSS1 <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_MAP07BOSS1 <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_MAP07BOSS2 <> 0 then
  begin
    result := AM.flags4_ex and MF4_EX_MAP07BOSS2 <> 0;
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_E1M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := AM.flags4_ex and MF4_EX_E1M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E2M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := AM.flags4_ex and MF4_EX_E2M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E3M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := AM.flags4_ex and MF4_EX_E3M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E4M6BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := AM.flags4_ex and MF4_EX_E4M6BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_E4M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := AM.flags4_ex and MF4_EX_E4M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if AMbf21bits and MF_MBF21_RIP <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    result := AM.flags2 and MF2_RIP <> 0;
{$ELSE}
    result := AM.flags4_ex and MF4_EX_RIP <> 0;
{$ENDIF}
    if not result then
      exit;
  end;

  if AMbf21bits and MF_MBF21_FULLVOLSOUNDS <> 0 then
  begin
    result :=
      (AM.flags2_ex and MF2_EX_FULLVOLDEATH <> 0) and
      (AM.flags2_ex and MF2_EX_FULLVOLSEE <> 0);
  end;
end;

//==============================================================================
//
// A_JumpIfFlagsSet
// Jumps to a state if caller has the specified thing flags set.
//   args[0]: State to jump to
//   args[1]: Standard Flag(s) to check
//   args[2]: MBF21 Flag(s) to check
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfFlagsSet(AActor: Pmobj_t);
var
  LNewstate: integer;
  LBits, LMbf21bits: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  LBits := AActor.state.params.IntVal[1];
  LMbf21bits := AActor.state.params.IntVal[2];

  if TCommonGameDependentActionsLocal.P_CheckMBF21Flags(AActor, LBits, LMbf21bits) then
  begin
    if not AActor.state.params.IsComputed[0] then
    begin
      LNewstate := TStateNamesRoutines.P_GetStateFromName(AActor, AActor.state.params.StrVal[0]);
      AActor.state.params.IntVal[0] := LNewstate;
    end
    else
      LNewstate := AActor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LNewstate));
  end;
end;

//==============================================================================
//
// A_AddFlags
// Adds the specified thing flags to the caller.
//   args[0]: Standard Flag(s) to add
//   args[1]: MBF21 Flag(s) to add
//
//==============================================================================
class procedure TCommonFlagActions.A_AddFlags(AActor: Pmobj_t);
var
  LBits, LMbf21bits: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  LBits := AActor.state.params.IntVal[0];
  LMbf21bits := AActor.state.params.IntVal[1];

  TCommonGameDependentActionsLocal.P_SetMBF21Flags(AActor, LBits, LMbf21bits);
end;

//==============================================================================
//
// A_RemoveFlags
// Removes the specified thing flags from the caller.
//   args[0]: Flag(s) to remove
//   args[1]: MBF21 Flag(s) to remove
//
//==============================================================================
class procedure TCommonFlagActions.A_RemoveFlags(AActor: Pmobj_t);
var
  LBits, LMbf21bits: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  LBits := AActor.state.params.IntVal[0];
  LMbf21bits := AActor.state.params.IntVal[1];

  TCommonGameDependentActionsLocal.P_UnSetMBF21Flags(AActor, LBits, LMbf21bits);
end;

//==============================================================================
//
// A_WeaponProjectile
// A parameterized player weapon projectile attack. Does not consume ammo.
//   args[0]: Type of actor to spawn
//   args[1]: Angle (degrees, in fixed point), relative to calling player's angle
//   args[2]: Pitch (degrees, in fixed point), relative to calling player's pitch; approximated
//   args[3]: X/Y spawn offset, relative to calling player's angle
//   args[4]: Z spawn offset, relative to player's default projectile fire height
//
//==============================================================================
class procedure TCommonSpawnActions.A_WeaponProjectile(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LTyp, LAngle, LPitch, LSpawnofsXy, LSpawnofsZ: integer;
  LMo: Pmobj_t;
  LAn: integer;
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  if APsp.state.params.IntVal[0] = 0 then
    exit;

  LTyp := APsp.state.params.IntVal[0] - 1;
  LAngle := APsp.state.params.MBF21FixedVal[1];
  LPitch := APsp.state.params.MBF21FixedVal[2];
  LSpawnofsXy := APsp.state.params.MBF21FixedVal[3];
  LSpawnofsZ := APsp.state.params.MBF21FixedVal[4];

  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, LTyp);
  if not Assigned(LMo) then
    exit;

  // adjust angle
  if LAngle <> 0 then
    LMo.angle := LMo.angle + Round(LAngle / 360 * FRACUNIT);
  LAn := LMo.angle div ANGLETOFINEUNIT;
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);

  // adjust pitch (approximated, using Doom's ye olde
  // finetangent table; same method as autoaim)
  LMo.momz := LMo.momz + TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.DegToSlope(LPitch));

  // adjust position
  LAn := (APlayer.mo.angle - ANG90) div ANGLETOFINEUNIT;
  LMo.x := LMo.x + TEngineFixedRoutines.FixedMul(LSpawnofsXy, TEngineTableRoutines.finecosine[LAn]);
  LMo.y := LMo.y + TEngineFixedRoutines.FixedMul(LSpawnofsXy, TEngineTableRoutines.finesine[LAn]);
  LMo.z := LMo.z + LSpawnofsZ;

  // set tracer to the player's autoaim target,
  // so player seeker missiles prioritizing the
  // baddie the player is actually aiming at. ;)
  LMo.tracer := TMapAim.LineTarget;
end;

//==============================================================================
//
// A_WeaponBulletAttack
// A parameterized player weapon bullet attack. Does not consume ammo.
//   args[0]: Horizontal spread (degrees, in fixed point)
//   args[1]: Vertical spread (degrees, in fixed point)
//   args[2]: Number of bullets to fire; if not set, defaults to 1
//   args[3]: Base damage of attack (e.g. for 5d3, customize the 5); if not set, defaults to 5
//   args[4]: Attack damage modulus (e.g. for 5d3, customize the 3); if not set, defaults to 3
//
//==============================================================================
class procedure TCommonAttackActions.A_WeaponBulletAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LHspread, LVspread, LNumbullets, LDamagebase, LDamagemod: integer;
  LI, LDamage, LAngle, LSlope: integer;
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  LHspread := APsp.state.params.MBF21FixedVal[0];
  LVspread := APsp.state.params.MBF21FixedVal[1];
  LNumbullets := APsp.state.params.IntVal[2];
  LDamagebase := APsp.state.params.IntVal[3];
  LDamagemod := APsp.state.params.IntVal[4];

  P_BulletSlope(APlayer.mo);

  for LI := 0 to LNumbullets - 1 do
  begin
    LDamage := (TEngineRandomRoutines.N_Random mod LDamagemod + 1) * LDamagebase;
    LAngle := APlayer.mo.angle + TEngineRandomRoutines.P_RandomHitscanAngle(LHspread);
    LSlope := TCommonAttackActions.bulletslope + TEngineRandomRoutines.P_RandomHitscanSlope(LVspread);

    TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, MISSILERANGE, LSlope, LDamage);
  end;
end;

//==============================================================================
//
// A_WeaponMeleeAttack
// A parameterized player weapon melee attack.
//   args[0]: Base damage of attack (e.g. for 2d10, customize the 2); if not set, defaults to 2
//   args[1]: Attack damage modulus (e.g. for 2d10, customize the 10); if not set, defaults to 10
//   args[2]: Berserk damage multiplier (fixed point); if not set, defaults to 1.0 (no change).
//   args[3]: Sound to play if attack hits
//   args[4]: Range (fixed point); if not set, defaults to player mobj's melee range
//
//==============================================================================
class procedure TCommonGameDependentActions.A_WeaponMeleeAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LDamagebase, LDamagemod, LZerkfactor, LHitsound, LRange: integer;
  LAngle: angle_t;
  LT, LSlope, LDamage: integer;
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  LDamagebase := APsp.state.params.IntVal[0];
  LDamagemod := APsp.state.params.IntVal[1];
  LZerkfactor := APsp.state.params.IntVal[2];
  LRange := APsp.state.params.MBF21FixedVal[4];

  if LRange = 0 then
  begin
    LRange := APlayer.mo.info.meleerange;
    if LRange = 0 then
      LRange := MELEERANGE;
  end;

  LDamage := (TEngineRandomRoutines.N_Random mod LDamagemod + 1) * LDamagebase;
{$IFDEF DOOM_OR_STRIFE}
  if APlayer.powers[Ord(pw_strength)] > 0 then
{$ENDIF}
{$IFDEF HERETIC}
  if APlayer.powers[Ord(pw_weaponlevel2)] > 0 then
{$ENDIF}
    LDamage := (LDamage * LZerkfactor) * FRACUNIT;

  // slight randomization; weird vanillaism here. :P
  LAngle := APlayer.mo.angle;

  LT := TEngineRandomRoutines.N_Random;
  LAngle := LAngle + TDelphiRoutines._SHL((LT - TEngineRandomRoutines.N_Random), 18);

  // make autoaim prefer enemies
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LRange, MF2_EX_FRIEND);
  if not Assigned(TMapAim.LineTarget) then
    LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LRange);

  // attack, dammit!
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LRange, LSlope, LDamage);

  // missed? ah, welp.
  if not Assigned(TMapAim.LineTarget) then
    exit;

  // un-missed!
  if APsp.state.params.IsComputed[3] then
    LHitsound := APsp.state.params.IntVal[3]
  else
  begin
    LHitsound := TSoundsRoutines.S_GetSoundNumForName(APsp.state.params.StrVal[3]);
    APsp.state.params.IntVal[3] := LHitsound;
  end;

  if LHitsound > 0 then
    TSoundRoutines.S_StartSound(APlayer.mo, LHitsound);

  // turn to face target
  APlayer.mo.angle := TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
end;

//==============================================================================
//
// A_WeaponSound
// Plays a sound. Usable from weapons, unlike A_PlaySound
//   args[0]: ID of sound to play
//   args[1]: If 1, play sound at full volume (may be useful in DM?)
//
//==============================================================================
class procedure TCommonSoundActions.A_WeaponSound(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LSndid: integer;
  LFullsound: boolean;
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  if APsp.state.params.IsComputed[0] then
    LSndid := APsp.state.params.IntVal[0]
  else
  begin
    LSndid := TSoundsRoutines.S_GetSoundNumForName(APsp.state.params.StrVal[0]);
    APsp.state.params.IntVal[0] := LSndid;
  end;

  if LSndid > 0 then
  begin
    LFullsound := APsp.state.params.IntVal[0] <> 0;
    if LFullsound then
      TSoundRoutines.S_StartSound(nil, LSndid)
    else
      TSoundRoutines.S_StartSound(APlayer.mo, LSndid);
  end;
end;

//==============================================================================
//
// A_WeaponAlert
// Alerts monsters to the player's presence. Handy when combined with WPF_SILENT.
//
//==============================================================================
class procedure TCommonSearchActions.A_WeaponAlert(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not Assigned(APsp) then
    exit;

  TEnemyBaseRoutines.P_NoiseAlert(APlayer.mo, APlayer.mo);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonWeaponActionsLocal = class sealed
  public
    class procedure P_SetPspritePtr(APlayer: Pplayer_t; APsp: Ppspdef_t; AStnum: statenum_t); static;
  end;

//==============================================================================
//
// P_SetPspritePtr
//
//==============================================================================
class procedure TCommonWeaponActionsLocal.P_SetPspritePtr(APlayer: Pplayer_t; APsp: Ppspdef_t; AStnum: statenum_t);
var
  LPosition: integer;
begin
  LPosition := TDelphiRoutines.pdiff(APsp, @APlayer.psprites[0], SizeOf(pspdef_t));
  TPspriteRoutines.P_SetPsprite(APlayer, LPosition, AStnum);
end;

//==============================================================================
//
// A_WeaponJump
// Jumps to the specified state, with variable random chance.
// Basically the same as A_RandomJump, but for weapons.
//   args[0]: State number
//   args[1]: Chance, out of 255, to make the jump
//
//==============================================================================
class procedure TCommonJumpActions.A_WeaponJump(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  if TEngineRandomRoutines.N_Random < APsp.state.params.IntVal[1] then
    TCommonWeaponActionsLocal.P_SetPspritePtr(APlayer, APsp, statenum_t(APsp.state.params.IntVal[0]));
end;

//==============================================================================
//
// A_ConsumeAmmo
// Subtracts ammo from the player's "inventory". 'Nuff said.
//   args[0]: Amount of ammo to consume. If zero, use the weapon's ammo-per-shot amount.
//
//==============================================================================
class procedure TCommonGameDependentActions.A_ConsumeAmmo(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAmount: integer;
  LTyp: integer;
  LWinf: Pweaponinfo_t;
{$IFDEF HEXEN}
  LI, LI1, LI2: integer;
{$ENDIF}
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  // don't do dumb things, kids
{$IFDEF DOOM_OR_STRIFE}
  LWinf := @TItemsState.weaponinfo[Ord(APlayer.readyweapon)];
  LTyp := Ord(LWinf.ammo);
  if LTyp = Ord(am_noammo) then
    exit;
  // use the weapon's ammo-per-shot amount if zero.
  // to subtract zero ammo, don't call this function. ;)
  LAmount := APsp.state.params.IntVal[0];
  if LAmount <= 0 then
    LAmount := LWinf.ammopershot;
{$ENDIF}
{$IFDEF HERETIC}
  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    LWinf := @TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)]
  else
    LWinf := @TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)];
  LTyp := Ord(LWinf.ammo);
  if LTyp = Ord(am_noammo) then
    exit;
  LAmount := APsp.state.params.IntVal[0];
  if LAmount <= 0 then
  begin
    if (APlayer.powers[Ord(pw_weaponlevel2)] <> 0) and (TGameSession.DeathMatch = 0) then
      LAmount := TPspriteGameRules.WeaponAmmoUsePL2[Ord(APlayer.readyweapon)]
    else
      LAmount := TPspriteGameRules.WeaponAmmoUsePL1[Ord(APlayer.readyweapon)];
  end;
{$ENDIF}
{$IFDEF HEXEN}
  LWinf := @TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)];
  LTyp := Ord(LWinf.mana);
  if LTyp = Ord(MANA_NONE) then
    exit;
  LAmount := APsp.state.params.IntVal[0];
  if LAmount <= 0 then
    LAmount := TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
{$ENDIF}

{$IFDEF HEXEN}
  // subtract ammo, but don't let it get below zero
  if (LTyp = Ord(MANA_1)) or (LTyp = Ord(MANA_2)) then
  begin
    LI1 := LTyp;
    LI2 := LTyp;
  end
  else if LTyp = Ord(MANA_BOTH) then
  begin
    LI1 := Ord(MANA_1);
    LI2 := Ord(MANA_2);
  end
  else
    exit;
  for LI := LI1 to LI2 do
    if APlayer.mana[LI] >= LAmount then
      APlayer.mana[LI] := APlayer.mana[LI] - LAmount
    else
      APlayer.mana[LI] := 0;
{$ELSE}
  // subtract ammo, but don't let it get below zero
  if APlayer.ammo[LTyp] >= LAmount then
    APlayer.ammo[LTyp] := APlayer.ammo[LTyp] - LAmount
  else
    APlayer.ammo[LTyp] := 0;
{$ENDIF}
end;

//==============================================================================
//
// A_CheckAmmo
// Jumps to a state if the player's ammo is lower than the specified amount.
//   args[0]: State to jump to
//   args[1]: Minimum required ammo to NOT jump. If zero, use the weapon's ammo-per-shot amount.
//
//==============================================================================
class procedure TCommonGameDependentActions.A_CheckAmmo(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAmount: integer;
  LTyp: integer;
  LWinf: Pweaponinfo_t;
{$IFDEF HEXEN}
  LI, LI1, LI2: integer;
{$ENDIF}
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  LWinf := @TItemsState.weaponinfo[Ord(APlayer.readyweapon)];
  LTyp := Ord(LWinf.ammo);
  if LTyp = Ord(am_noammo) then
    exit;
  LAmount := APsp.state.params.IntVal[1];
  if LAmount <= 0 then
    LAmount := LWinf.ammopershot;
{$ENDIF}
{$IFDEF HERETIC}
  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    LWinf := @TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)]
  else
    LWinf := @TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)];
  LTyp := Ord(LWinf.ammo);
  if LTyp = Ord(am_noammo) then
    exit;
  LAmount := APsp.state.params.IntVal[0];
  if LAmount <= 0 then
  begin
    if (APlayer.powers[Ord(pw_weaponlevel2)] <> 0) and (TGameSession.DeathMatch = 0) then
      LAmount := TPspriteGameRules.WeaponAmmoUsePL2[Ord(APlayer.readyweapon)]
    else
      LAmount := TPspriteGameRules.WeaponAmmoUsePL1[Ord(APlayer.readyweapon)];
  end;
{$ENDIF}
{$IFDEF HEXEN}
  LWinf := @TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)];
  LTyp := Ord(LWinf.mana);
  if LTyp = Ord(MANA_NONE) then
    exit;
  LAmount := APsp.state.params.IntVal[1];
  if LAmount <= 0 then
    LAmount := TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
{$ENDIF}

{$IFDEF HEXEN}
  if (LTyp = Ord(MANA_1)) or (LTyp = Ord(MANA_2)) then
  begin
    LI1 := LTyp;
    LI2 := LTyp;
  end
  else if LTyp = Ord(MANA_BOTH) then
  begin
    LI1 := Ord(MANA_1);
    LI2 := Ord(MANA_2);
  end
  else
    exit;
  for LI := LI1 to LI2 do
    if APlayer.mana[LI] < LAmount then
    begin
      TCommonWeaponActionsLocal.P_SetPspritePtr(APlayer, APsp, statenum_t(APsp.state.params.IntVal[0]));
      break;
    end;
{$ELSE}
  if APlayer.ammo[LTyp] < LAmount then
    TCommonWeaponActionsLocal.P_SetPspritePtr(APlayer, APsp, statenum_t(APsp.state.params.IntVal[0]));
{$ENDIF}
end;

//==============================================================================
//
// A_RefireTo
// Jumps to a state if the player is holding down the fire button
//   args[0]: State to jump to
//   args[1]: If nonzero, skip the ammo check
//
//==============================================================================
class procedure TCommonWeaponActions.A_RefireTo(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  if ((APsp.state.params.IntVal[1] <> 0) or TWeaponBaseActions.P_CheckAmmo(APlayer)) and
    (APlayer.cmd.buttons and BT_ATTACK <> 0) and
    ((APlayer.pendingweapon = wp_nochange) and (APlayer.health > 0)) then
    TCommonWeaponActionsLocal.P_SetPspritePtr(APlayer, APsp, statenum_t(APsp.state.params.IntVal[0]));
end;

//==============================================================================
//
// A_GunFlashTo
// Sets the weapon flash layer to the specified state.
//   args[0]: State number
//   args[1]: If nonzero, don't change the player actor state
//
//==============================================================================
class procedure TCommonGameDependentActions.A_GunFlashTo(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPstate: integer;
begin
  if not Assigned(APsp) then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(APsp.state) then
    exit;

  if APsp.state.params.IntVal[1] <> 0 then
  begin
{$IFDEF DOOM_OR_HERETIC}
    LPstate := Ord(S_PLAY_ATK2);
{$ENDIF}
{$IFDEF STRIFE}
    LPstate := Ord(S_PLAY_06);
{$ENDIF}
{$IFDEF HEXEN}
    LPstate := Ord(PStateAttack[Ord(APlayer._class)]);
{$ENDIF}
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, statenum_t(LPstate));
  end;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), statenum_t(APsp.state.params.IntVal[0]));
end;

//==============================================================================
//
// A_SetProjectileGroup(group: string);
//
//==============================================================================
class procedure TCommonFriendActions.A_SetProjectileGroup(AActor: Pmobj_t);
var
  LGroup: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LGroup := TInfoCommonRoutines.Info_ProjectileGroupToInt(AActor.state.params.StrVal[0]);
  if LGroup <> IG_INVALID then
    AActor.projectile_group := LGroup;
end;

//==============================================================================
//
// A_SetInfightingGroup(group: string);
//
//==============================================================================
class procedure TCommonFriendActions.A_SetInfightingGroup(AActor: Pmobj_t);
var
  LGroup: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LGroup := TInfoCommonRoutines.Info_InfightingGroupToInt(AActor.state.params.StrVal[0]);
  if LGroup <> IG_INVALID then
    AActor.infighting_group := LGroup;
end;

//==============================================================================
//
// A_SetSplashGroup(group: string);
//
//==============================================================================
class procedure TCommonFriendActions.A_SetSplashGroup(AActor: Pmobj_t);
var
  LGroup: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  LGroup := TInfoCommonRoutines.Info_SplashGroupToInt(AActor.state.params.StrVal[0]);
  if LGroup <> SG_INVALID then
    AActor.splash_group := LGroup;
end;

//==============================================================================
//
// A_Delayfire(tics: integer)
//
//==============================================================================
class procedure TCommonWeaponActions.A_Delayfire(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LTics: integer;
  LState: Pstate_t;
  LP: Pplayer_t;
begin
  if TCommonFriendActions.PlayerToId(APlayer) >= 0 then
  begin
    LP := APlayer;
    LState := APsp.state;
  end
  else
  begin
    LP := Pmobj_t(APlayer).player;
    LState := Pmobj_t(APlayer).state;
  end;

  if not Assigned(LP) then
    exit;

  if not Assigned(LState.params) then
    LTics := TICRATE
  else if LState.params.Count < 1 then
    LTics := TICRATE
  else
    LTics := LState.params.IntVal[0];

  LP.nextfire := TTickState.LevelTime + LTics;
end;

//==============================================================================
//
// A_SetTranslation(trans: string);
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetTranslation(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  AActor.translationname := ShortString(AActor.state.params.StrVal[0]);
  TRendererTranslations.R_InitMobjTranslation(AActor);
end;

//==============================================================================
//
// A_SetBloodColor(color: string);
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetBloodColor(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateArgs(AActor.state) then
    exit;

  AActor.bloodcolor := TTranslationBlood.IdForName(AActor.state.params.StrVal[0]);
end;

//==============================================================================
//
// P_ThrustMobj
//
// villsa [STRIFE] new function
// Thrusts an thing in a specified force/direction
// Beware! This is inlined everywhere in the asm
//
//==============================================================================
class procedure TCommonMovementActions.P_ThrustMobj(AActor: Pmobj_t; AAngle: angle_t; AForce: fixed_t);
var
  LAn: angle_t;
begin
  LAn := AAngle div ANGLETOFINEUNIT;

  AActor.momx := AActor.momx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], AForce);
  AActor.momy := AActor.momy + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], AForce);
end;

end.

