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
    class procedure A_SetFrightened(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFrightened
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_FRIGHTENED from the actor's flags2_ex, ending the frightened condition set by A_SetFrightened.
    /// </summary>
    class procedure A_UnSetFrightened(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetNoDamage
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_NODAMAGE in the actor's flags2_ex, making it ignore damage until A_UnSetNoDamage clears the
    ///   flag.
    /// </summary>
    class procedure A_SetNoDamage(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetNoDamage
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_NODAMAGE from the actor's flags2_ex so the actor can be damaged again.
    /// </summary>
    class procedure A_UnSetNoDamage(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Missile
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_MISSILE in the actor's flags, so it starts to behave as a projectile for collisions and damage.
    ///   Takes no parameters; the opposite is A_NoMissile.
    /// </summary>
    class procedure A_Missile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoMissile
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF_MISSILE from the actor's flags so it stops being treated as a projectile.
    /// </summary>
    class procedure A_NoMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Blocking
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_SOLID in the actor's flags so that it blocks movement again. Takes no parameters; same effect as
    ///   A_SetSolid.
    /// </summary>
    class procedure A_Blocking(actor: Pmobj_t); static;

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
    class procedure A_DoNotRunScripts(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DoRunScripts
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_DONTRUNSCRIPTS from the actor's flags2_ex, so the actor can again trigger line specials when
    ///   it crosses, shoots or uses lines.
    /// </summary>
    class procedure A_DoRunScripts(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSolid
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_SOLID in the actor's flags so that other things can no longer walk through it.
    /// </summary>
    class procedure A_SetSolid(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetSolid
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF_SOLID from the actor's flags so that other things can walk through it.
    /// </summary>
    class procedure A_UnSetSolid(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloat
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_FLOAT in the actor's flags, making it a floating monster that moves freely in the vertical
    ///   direction.
    /// </summary>
    class procedure A_SetFloat(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloat
    //
    //==============================================================================
    /// <summary>
    ///   Clears both MF_FLOAT and MF_INFLOAT from the actor's flags, so it stops floating and falls under gravity.
    /// </summary>
    class procedure A_UnSetFloat(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetPushFactor
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's pushfactor (fixed point) to parameter 0 of the state, the multiplier applied when something
    ///   pushes the actor. Needs one parameter.
    /// </summary>
    class procedure A_SetPushFactor(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetGravity
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's gravity multiplier (fixed point) to parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloorBounce
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_FLOORBOUNCE in the actor's flags3_ex so it bounces when it hits a floor.
    /// </summary>
    class procedure A_SetFloorBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloorBounce
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_FLOORBOUNCE from the actor's flags3_ex.
    /// </summary>
    class procedure A_UnSetFloorBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetCeilingBounce
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_CEILINGBOUNCE in the actor's flags3_ex so it bounces when it hits a ceiling.
    /// </summary>
    class procedure A_SetCeilingBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetCeilingBounce
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_CEILINGBOUNCE from the actor's flags3_ex.
    /// </summary>
    class procedure A_UnSetCeilingBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWallBounce
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_WALLBOUNCE in the actor's flags3_ex so it bounces off walls.
    /// </summary>
    class procedure A_SetWallBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetWallBounce
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_WALLBOUNCE from the actor's flags3_ex.
    /// </summary>
    class procedure A_UnSetWallBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's mass to the integer in parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetMass(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the mass of the actor's target to the integer in parameter 0; does nothing without a target or
    ///   parameters.
    /// </summary>
    class procedure A_SetTargetMass(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTracerMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the mass of the actor's tracer to the integer in parameter 0; does nothing without a tracer or
    ///   parameters.
    /// </summary>
    class procedure A_SetTracerMass(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMasterMass
    //
    //==============================================================================
    /// <summary>
    ///   Sets the mass of the actor's master to the integer in parameter 0; does nothing without a master or
    ///   parameters.
    /// </summary>
    class procedure A_SetMasterMass(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloatBobPhase
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's bob phase to parameter 0, used as the starting index in the float-bob table; values outside
    ///   0 to FLOATBOBSIZE-1 are ignored.
    /// </summary>
    class procedure A_SetFloatBobPhase(actor: Pmobj_t); static;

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
    class procedure A_SetSize(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetHeight
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's height (fixed point) to parameter 0 of the state without testing whether it fits. Needs one
    ///   parameter.
    /// </summary>
    class procedure A_SetHeight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFriction
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's friction (fixed point) to parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetFriction(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetPainChance
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's painchance to the integer in parameter 0 of the state (0-255 scale).
    /// </summary>
    class procedure A_SetPainChance(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInteractive
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_INTERACTIVE in the actor's flags2_ex so the player's use action can activate it (a living actor
    ///   whose mobjinfo has an interact state enters that state when used).
    /// </summary>
    class procedure A_SetInteractive(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInteractive
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_INTERACTIVE from the actor's flags2_ex so the use action no longer triggers its interact
    ///   state.
    /// </summary>
    class procedure A_UnSetInteractive(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMonsterInfight
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF2_EX_DONTINFIGHTMONSTERS in the actor's flags2_ex so the actor does not fight other monsters. Undone
    ///   by A_UnSetMonsterInfight.
    /// </summary>
    class procedure A_SetMonsterInfight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetMonsterInfight
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF2_EX_DONTINFIGHTMONSTERS from the actor's flags2_ex so the actor may infight again.
    /// </summary>
    class procedure A_UnSetMonsterInfight(actor: Pmobj_t); static;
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
    class procedure A_SetTranslucent(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut
    //
    //==============================================================================
    /// <summary>
    ///   Reduces the actor's alpha by parameter 0 (fixed point, default 10 percent), switching a normal render style
    ///   to translucent first. When alpha reaches zero the actor is removed with P_RemoveMobj.
    /// </summary>
    class procedure A_FadeOut(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut10
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor out by 10 percent of full alpha through the shared Do_FadeOut helper; the actor is removed
    ///   when it becomes fully transparent.
    /// </summary>
    class procedure A_FadeOut10(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut20
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor out by 20 percent of full alpha through the shared Do_FadeOut helper; the actor is removed
    ///   when it becomes fully transparent.
    /// </summary>
    class procedure A_FadeOut20(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeOut30
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor out by 30 percent of full alpha through the shared Do_FadeOut helper; the actor is removed
    ///   when it becomes fully transparent.
    /// </summary>
    class procedure A_FadeOut30(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn
    //
    //==============================================================================
    /// <summary>
    ///   Increases the actor's alpha by parameter 0 (fixed point, default 10 percent); does nothing for a normal
    ///   render style. When alpha reaches full it is clamped and the style returns to normal.
    /// </summary>
    class procedure A_FadeIn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn10
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor in by 10 percent of full alpha through the shared Do_FadeIn helper.
    /// </summary>
    class procedure A_FadeIn10(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn20
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor in by 20 percent of full alpha through the shared Do_FadeIn helper.
    /// </summary>
    class procedure A_FadeIn20(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FadeIn30
    //
    //==============================================================================
    /// <summary>
    ///   Fades the actor in by 30 percent of full alpha through the shared Do_FadeIn helper.
    /// </summary>
    class procedure A_FadeIn30(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GhostOn
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF_SHADOW in the actor's flags so it is drawn with the fuzz (partial invisibility) effect.
    /// </summary>
    class procedure A_GhostOn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GhostOff
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF_SHADOW from the actor's flags so it is drawn normally again.
    /// </summary>
    class procedure A_GhostOff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetScale
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's sprite scale (fixed point) to parameter 0 of the state. Needs one parameter.
    /// </summary>
    class procedure A_SetScale(actor: Pmobj_t); static;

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
    class procedure A_GlowLight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_FLIPSPRITE in the actor's flags3_ex so its sprite is drawn mirrored.
    /// </summary>
    class procedure A_FlipSprite(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomFlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Sets MF3_EX_FLIPSPRITE when a random byte is above parameter 0 (so parameter 0 is the chance of not
    ///   flipping, 0-255).
    /// </summary>
    class procedure A_RandomFlipSprite(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_FLIPSPRITE from the actor's flags3_ex so the sprite is drawn unmirrored.
    /// </summary>
    class procedure A_NoFlipSprite(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomNoFlipSprite
    //
    //==============================================================================
    /// <summary>
    ///   Clears MF3_EX_FLIPSPRITE when a random byte is above parameter 0 of the state.
    /// </summary>
    class procedure A_RandomNoFlipSprite(actor: Pmobj_t); static;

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
    class procedure A_ChangeSpriteFlip(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetRenderStyle
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's render style from the style name in parameter 0 and, if given, its alpha from parameter 1
    ///   (fixed point, clamped to 0..FRACUNIT).
    /// </summary>
    class procedure A_SetRenderStyle(actor: Pmobj_t); static;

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
    class procedure A_FadeTo(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSpriteDX
    //
    //==============================================================================
    /// <summary>
    ///   Sets the horizontal sprite offset (spriteDX, fixed point) of the actor to parameter 0 of the state; the
    ///   renderer shifts the drawn sprite by this amount. Needs one parameter.
    /// </summary>
    class procedure A_SetSpriteDX(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSpriteDY
    //
    //==============================================================================
    /// <summary>
    ///   Sets the vertical sprite offset (spriteDY, fixed point) of the actor to parameter 0 of the state; the
    ///   renderer shifts the drawn sprite by this amount. Needs one parameter.
    /// </summary>
    class procedure A_SetSpriteDY(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTranslation
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's translationname from the string in parameter 0 and rebuilds its colour translation with
    ///   R_InitMobjTranslation. Uses the MBF21-style argument check.
    /// </summary>
    class procedure A_SetTranslation(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetBloodColor
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's bloodcolor to the id of the blood colour named in parameter 0 of the state. Uses the
    ///   MBF21-style argument check.
    /// </summary>
    class procedure A_SetBloodColor(actor: Pmobj_t); static;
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
    class procedure A_CustomSound1(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomSound2
    //
    //==============================================================================
    /// <summary>
    ///   Plays the actor's customsound2 from the mobjinfo, if it is not zero. When MF_EX_RANDOMCUSTOMSOUND2 is set a
    ///   random entry of the sound list is played via A_RandomCustomSound2.
    /// </summary>
    class procedure A_CustomSound2(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomSound3
    //
    //==============================================================================
    /// <summary>
    ///   Plays the actor's customsound3 from the mobjinfo, if it is not zero. When MF_EX_RANDOMCUSTOMSOUND3 is set a
    ///   random entry of the sound list is played via A_RandomCustomSound3.
    /// </summary>
    class procedure A_CustomSound3(mo: Pmobj_t); static;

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
    class procedure P_RandomSound(const actor: Pmobj_t; const soundnum: integer); static;

    //==============================================================================
    //
    // A_RandomPainSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's painsound list through P_RandomSound. The sound is played at full volume
    ///   (no emitter) when MF2_EX_FULLVOLPAIN is set.
    /// </summary>
    class procedure A_RandomPainSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomSeeSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's seesound list through P_RandomSound; at full volume with no emitter when
    ///   MF2_EX_FULLVOLSEE is set.
    /// </summary>
    class procedure A_RandomSeeSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomAttackSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's attacksound list through P_RandomSound; at full volume with no emitter
    ///   when MF2_EX_FULLVOLATTACK is set.
    /// </summary>
    class procedure A_RandomAttackSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomDeathSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's deathsound list through P_RandomSound; at full volume with no emitter
    ///   when MF2_EX_FULLVOLDEATH is set.
    /// </summary>
    class procedure A_RandomDeathSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomActiveSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's activesound list through P_RandomSound; at full volume with no emitter
    ///   when MF2_EX_FULLVOLACTIVE is set.
    /// </summary>
    class procedure A_RandomActiveSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomRipSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's ripsound list through P_RandomSound; at full volume with no emitter when
    ///   MF4_EX_FULLVOLRIP is set in flags4_ex.
    /// </summary>
    class procedure A_RandomRipSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound1
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's customsound1 list through P_RandomSound, emitted by the actor. Called by
    ///   A_CustomSound1 when MF_EX_RANDOMCUSTOMSOUND1 is set.
    /// </summary>
    class procedure A_RandomCustomSound1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound2
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's customsound2 list through P_RandomSound, emitted by the actor. Called by
    ///   A_CustomSound2 when MF_EX_RANDOMCUSTOMSOUND2 is set.
    /// </summary>
    class procedure A_RandomCustomSound2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound3
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's customsound3 list through P_RandomSound, emitted by the actor. Called by
    ///   A_CustomSound3 when MF_EX_RANDOMCUSTOMSOUND3 is set.
    /// </summary>
    class procedure A_RandomCustomSound3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomCustomSound
    //
    //==============================================================================
    /// <summary>
    ///   Picks at random one of the actor's defined custom sounds (customsound1, 2 and 3 greater than zero) and plays
    ///   it through P_RandomSound. Does nothing if none is defined.
    /// </summary>
    class procedure A_RandomCustomSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomMeleeSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a random sound of the actor's meleesound list through P_RandomSound, emitted by the actor.
    /// </summary>
    class procedure A_RandomMeleeSound(actor: Pmobj_t); static;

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
    class procedure A_Playsound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayWeaponsound
    //
    //==============================================================================
    /// <summary>
    ///   Plays a sound like A_Playsound: it simply forwards to A_Playsound with the same actor and the same state
    ///   parameters.
    /// </summary>
    class procedure A_PlayWeaponsound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays one sound chosen at random among all the sound names listed in the state parameters (each resolved
    ///   once and cached). Does nothing if the parameters are missing or the chosen sound is not valid.
    /// </summary>
    class procedure A_RandomSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StopSound
    //
    //==============================================================================
    /// <summary>
    ///   Stops any sound currently playing from the actor.
    /// </summary>
    class procedure A_StopSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponSound
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 weapon sound: arg 0 is the sound and arg 1 is meant to select full volume. As written, the volume flag
    ///   is read from the same argument as the sound id, so any valid sound plays with no emitter (full volume).
    /// </summary>
    class procedure A_WeaponSound(player: Pplayer_t; psp: Ppspdef_t); static;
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
    class procedure A_SetCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Adds the integer in parameter 1 to the actor's custom parameter named by parameter 0; if the parameter does
    ///   not exist yet it is created with that value.
    /// </summary>
    class procedure A_AddCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Subtracts the integer in parameter 1 from the actor's custom parameter named by parameter 0; if missing it
    ///   is created as the negated value.
    /// </summary>
    class procedure A_SubtractCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetCustomParam but acts on the actor's target (parameter 0 name, parameter 1 value); does nothing
    ///   when there is no target.
    /// </summary>
    class procedure A_SetTargetCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_AddCustomParam but acts on the actor's target; does nothing when there is no target.
    /// </summary>
    class procedure A_AddTargetCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SubtractCustomParam but acts on the actor's target; does nothing when there is no target.
    /// </summary>
    class procedure A_SubtractTargetCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetCustomParam but acts on the actor's master; does nothing when there is no master.
    /// </summary>
    class procedure A_SetMasterCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_AddCustomParam but acts on the actor's master; does nothing when there is no master.
    /// </summary>
    class procedure A_AddMasterCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SubtractCustomParam but acts on the actor's master; does nothing when there is no master.
    /// </summary>
    class procedure A_SubtractMasterCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetCustomParam but acts on the actor's tracer; does nothing when there is no tracer.
    /// </summary>
    class procedure A_SetTracerCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_AddCustomParam but acts on the actor's tracer; does nothing when there is no tracer.
    /// </summary>
    class procedure A_AddTracerCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SubtractTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SubtractCustomParam but acts on the actor's tracer; does nothing when there is no tracer.
    /// </summary>
    class procedure A_SubtractTracerCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMapStr
    //
    //==============================================================================
    /// <summary>
    ///   Sets the map-wide script string variable named in parameter 0 to the remaining string parameters joined with
    ///   spaces. The variable is shared with the scripts of the current map.
    /// </summary>
    class procedure A_SetMapStr(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWorldStr
    //
    //==============================================================================
    /// <summary>
    ///   Sets the world-wide script string variable named in parameter 0 to the remaining string parameters joined
    ///   with spaces. World variables persist across maps.
    /// </summary>
    class procedure A_SetWorldStr(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMapInt
    //
    //==============================================================================
    /// <summary>
    ///   Sets the map script integer variable named in parameter 0 to the integer in parameter 1.
    /// </summary>
    class procedure A_SetMapInt(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWorldInt
    //
    //==============================================================================
    /// <summary>
    ///   Sets the world script integer variable named in parameter 0 to the integer in parameter 1.
    /// </summary>
    class procedure A_SetWorldInt(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMapFloat
    //
    //==============================================================================
    /// <summary>
    ///   Sets the map script float variable named in parameter 0 to the float in parameter 1.
    /// </summary>
    class procedure A_SetMapFloat(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWorldFloat
    //
    //==============================================================================
    /// <summary>
    ///   Sets the world script float variable named in parameter 0 to the float in parameter 1.
    /// </summary>
    class procedure A_SetWorldFloat(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetUserVar
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's custom (user) variable named in parameter 0 to the integer in parameter 1, creating it if
    ///   missing (ZDoom would give an error instead). Same as A_SetCustomParam.
    /// </summary>
    class procedure A_SetUserVar(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetUserArray
    //
    //==============================================================================
    /// <summary>
    ///   Sets one element of an actor's user array: it stores parameter 2 in the custom parameter named name[index]
    ///   built from parameters 0 and 1. No bounds check; the array is sparse.
    /// </summary>
    class procedure A_SetUserArray(actor: Pmobj_t); static;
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
    class procedure A_GoTo(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCloser
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 1 when the distance to the target is less than parameter 0 (fixed
    ///   point). For a player the target is the autoaim target found with P_BulletSlope; no target means no jump.
    /// </summary>
    class procedure A_GoToIfCloser(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfHealthLower
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 1 when the actor's health is lower than the integer in parameter 0.
    ///   State number is resolved once and cached.
    /// </summary>
    class procedure A_GoToIfHealthLower(actor: Pmobj_t); static;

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
    class procedure A_JumpIf(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the actor's custom parameter named in parameter 0 equals the
    ///   integer in parameter 1. No jump if the target state is the current one.
    /// </summary>
    class procedure A_JumpIfCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the actor's custom parameter named in parameter 0 is less than
    ///   the integer in parameter 1.
    /// </summary>
    class procedure A_JumpIfCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the actor's custom parameter named in parameter 0 is greater
    ///   than the integer in parameter 1.
    /// </summary>
    class procedure A_JumpIfCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParam but reads the custom parameter of the actor's target; does nothing when there is no
    ///   target.
    /// </summary>
    class procedure A_JumpIfTargetCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamLess but reads the custom parameter of the actor's target; does nothing when there
    ///   is no target.
    /// </summary>
    class procedure A_JumpIfTargetCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamGreater but reads the custom parameter of the actor's target; does nothing when
    ///   there is no target.
    /// </summary>
    class procedure A_JumpIfTargetCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParam but reads the custom parameter of the actor's master; does nothing when there is no
    ///   master.
    /// </summary>
    class procedure A_JumpIfMasterCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMasterCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamLess but reads the custom parameter of the actor's master; does nothing when there
    ///   is no master.
    /// </summary>
    class procedure A_JumpIfMasterCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMasterCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamGreater but reads the custom parameter of the actor's master; does nothing when
    ///   there is no master.
    /// </summary>
    class procedure A_JumpIfMasterCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParam but reads the custom parameter of the actor's tracer; does nothing when there is no
    ///   tracer.
    /// </summary>
    class procedure A_JumpIfTracerCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamLess but reads the custom parameter of the actor's tracer; does nothing when there
    ///   is no tracer.
    /// </summary>
    class procedure A_JumpIfTracerCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_JumpIfCustomParamGreater but reads the custom parameter of the actor's tracer; does nothing when
    ///   there is no tracer.
    /// </summary>
    class procedure A_JumpIfTracerCustomParamGreater(actor: Pmobj_t); static;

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
    class procedure A_JumpIfMapStringEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script string variable named in parameter 0 is less
    ///   than the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapStringLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script string variable named in parameter 0 is greater
    ///   than the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapStringGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script integer variable named in parameter 0 equals
    ///   the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapIntegerEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapIntegerLess(actor: Pmobj_t); static;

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
    class procedure A_JumpIfMapIntegerGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script float variable named in parameter 0 equals the
    ///   float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapFloatEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script float variable named in parameter 0 is less
    ///   than the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapFloatLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfMapFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the Map script float variable named in parameter 0 is greater
    ///   than the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfMapFloatGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script string variable named in parameter 0 equals
    ///   the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldStringEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script string variable named in parameter 0 is less
    ///   than the string in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldStringLess(actor: Pmobj_t); static;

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
    class procedure A_JumpIfWorldStringGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script integer variable named in parameter 0 equals
    ///   the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldIntegerEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldIntegerLess(actor: Pmobj_t); static;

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
    class procedure A_JumpIfWorldIntegerGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script float variable named in parameter 0 equals
    ///   the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldFloatEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfWorldFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 2 when the World script float variable named in parameter 0 is less
    ///   than the float in parameter 1. No jump if the target state is the current one. Needs three parameters.
    /// </summary>
    class procedure A_JumpIfWorldFloatLess(actor: Pmobj_t); static;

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
    class procedure A_JumpIfWorldFloatGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the actor's custom parameter named in parameter 0 equals the
    ///   integer in parameter 1. State resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the actor's custom parameter named in parameter 0 is less than
    ///   the integer in parameter 1.
    /// </summary>
    class procedure A_GoToIfCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the actor's custom parameter named in parameter 0 is greater
    ///   than the integer in parameter 1.
    /// </summary>
    class procedure A_GoToIfCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTargetCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParam but reads the custom parameter of the actor's target; does nothing when there is no
    ///   target.
    /// </summary>
    class procedure A_GoToIfTargetCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTargetCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamLess but reads the custom parameter of the actor's target; does nothing when there
    ///   is no target.
    /// </summary>
    class procedure A_GoToIfTargetCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTargetCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamGreater but reads the custom parameter of the actor's target; does nothing when
    ///   there is no target.
    /// </summary>
    class procedure A_GoToIfTargetCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMasterCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParam but reads the custom parameter of the actor's master; does nothing when there is no
    ///   master.
    /// </summary>
    class procedure A_GoToIfMasterCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMasterCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamLess but reads the custom parameter of the actor's master; does nothing when there
    ///   is no master.
    /// </summary>
    class procedure A_GoToIfMasterCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMasterCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamGreater but reads the custom parameter of the actor's master; does nothing when
    ///   there is no master.
    /// </summary>
    class procedure A_GoToIfMasterCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTracerCustomParam
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParam but reads the custom parameter of the actor's tracer; does nothing when there is no
    ///   tracer.
    /// </summary>
    class procedure A_GoToIfTracerCustomParam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTracerCustomParamLess
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamLess but reads the custom parameter of the actor's tracer; does nothing when there
    ///   is no tracer.
    /// </summary>
    class procedure A_GoToIfTracerCustomParamLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfTracerCustomParamGreater
    //
    //==============================================================================
    /// <summary>
    ///   Like A_GoToIfCustomParamGreater but reads the custom parameter of the actor's tracer; does nothing when
    ///   there is no tracer.
    /// </summary>
    class procedure A_GoToIfTracerCustomParamGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script string variable named in parameter 0 equals the
    ///   string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapStringEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script string variable named in parameter 0 is less
    ///   than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapStringLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script string variable named in parameter 0 is greater
    ///   than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapStringGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script integer variable named in parameter 0 equals the
    ///   integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapIntegerEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapIntegerLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapIntegerGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script integer variable named in parameter 0 is greater
    ///   than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapIntegerGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script float variable named in parameter 0 equals the
    ///   float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapFloatEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script float variable named in parameter 0 is less than
    ///   the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapFloatLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfMapFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the Map script float variable named in parameter 0 is greater
    ///   than the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfMapFloatGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldStringEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script string variable named in parameter 0 equals
    ///   the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldStringEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldStringLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script string variable named in parameter 0 is less
    ///   than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldStringLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldStringGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script string variable named in parameter 0 is
    ///   greater than the string in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldStringGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldIntegerEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script integer variable named in parameter 0 equals
    ///   the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldIntegerEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldIntegerLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script integer variable named in parameter 0 is less
    ///   than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldIntegerLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldIntegerGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script integer variable named in parameter 0 is
    ///   greater than the integer in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldIntegerGreater(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldFloatEqual
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script float variable named in parameter 0 equals the
    ///   float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldFloatEqual(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldFloatLess
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script float variable named in parameter 0 is less
    ///   than the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldFloatLess(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GoToIfWorldFloatGreater
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state named by parameter 2 when the World script float variable named in parameter 0 is greater
    ///   than the float in parameter 1. State number resolved once and cached. Needs three parameters.
    /// </summary>
    class procedure A_GoToIfWorldFloatGreater(actor: Pmobj_t); static;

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
    class procedure A_Jump(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfCloser
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by a state offset (parameter 1) when the distance to the target is less than parameter 0 (fixed
    ///   point). For a player the target comes from the autoaim (P_BulletSlope); with no target it does nothing.
    /// </summary>
    class procedure A_JumpIfCloser(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfHealthLower
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 1 when the actor's health is lower than the integer in parameter 0.
    /// </summary>
    class procedure A_JumpIfHealthLower(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomGoto
    //
    //==============================================================================
    /// <summary>
    ///   Switches to a state chosen at random among the state names given as parameters (resolved once and cached).
    ///   Needs at least one parameter.
    /// </summary>
    class procedure A_RandomGoto(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetOutsideMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset in parameter 0 when the actor's target is NOT within melee range
    ///   (P_CheckMeleeRange false).
    /// </summary>
    class procedure A_JumpIfTargetOutsideMeleeRange(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetInsideMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset in parameter 0 when the actor's target is within melee range (P_CheckMeleeRange
    ///   true).
    /// </summary>
    class procedure A_JumpIfTargetInsideMeleeRange(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCloser
    //
    //==============================================================================
    /// <summary>
    ///   Jumps by the state offset in parameter 1 when the tracer is closer than parameter 0 (fixed point). In MBF21
    ///   mode it forwards to A_JumpIfTracerCloserMBF21; does nothing without a tracer.
    /// </summary>
    class procedure A_JumpIfTracerCloser(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomJump
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to state misc1 with a probability of misc2 in 256. Works for weapon sprite states (when called with a
    ///   player and its sprite) and for mobj states (checks that the object is a thing thinker).
    /// </summary>
    class procedure A_RandomJump(obj: pointer; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_JumpIfHealthBelow
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state to jump to and arg 1 the threshold. Jumps when the actor's health is below the
    ///   threshold.
    /// </summary>
    class procedure A_JumpIfHealthBelow(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetInSight
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the field of view (0 means all directions). Jumps if the target is within
    ///   the field of view and line of sight.
    /// </summary>
    class procedure A_JumpIfTargetInSight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTargetCloser
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the distance (fixed point). Jumps when the target is closer than that
    ///   distance.
    /// </summary>
    class procedure A_JumpIfTargetCloser(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerInSight
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the field of view (0 means all directions). Jumps if the tracer is within
    ///   the field of view and line of sight.
    /// </summary>
    class procedure A_JumpIfTracerInSight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfTracerCloserMBF21
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the distance (fixed point). Jumps when the tracer is closer than that
    ///   distance. Called by A_JumpIfTracerCloser in MBF21 mode.
    /// </summary>
    class procedure A_JumpIfTracerCloserMBF21(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_JumpIfFlagsSet
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 standard flags and arg 2 MBF21 flags to test. Jumps when the actor has the
    ///   flags set.
    /// </summary>
    class procedure A_JumpIfFlagsSet(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponJump
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 weapon state jump: arg 0 is the state and arg 1 the chance out of 255. Jumps the weapon sprite when a
    ///   random byte is below the chance.
    /// </summary>
    class procedure A_WeaponJump(player: Pplayer_t; psp: Ppspdef_t); static;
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
    class procedure A_Stop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AdjustSideSpot
    //
    //==============================================================================
    /// <summary>
    ///   Moves the actor sideways: adds the fixed point offset in parameter 0 along the direction of its angle to x
    ///   and y (no collision check). Needs one parameter.
    /// </summary>
    class procedure A_AdjustSideSpot(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustZ
    //
    //==============================================================================
    /// <summary>
    ///   Adds parameter 0 (fixed point) to the actor's vertical momentum.
    /// </summary>
    class procedure A_ThrustZ(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustXY
    //
    //==============================================================================
    /// <summary>
    ///   Adds to the actor's x/y momentum the force in parameter 0 (fixed point) in the direction of its angle plus
    ///   the degrees in parameter 1.
    /// </summary>
    class procedure A_ThrustXY(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Turn
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by the degrees in parameter 0 (float). Without a parameter list it uses misc1 as degrees
    ///   (DEHEXTRA).
    /// </summary>
    class procedure A_Turn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Wander
    //
    //==============================================================================
    /// <summary>
    ///   Random wandering step: decrements the threshold, steers the angle toward the move direction, then moves;
    ///   when it cannot move or the count expires it picks a new random direction and adds 5 to movecount.
    /// </summary>
    class procedure A_Wander(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Turn5
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by 5 degrees by adding 5 times ANG1 to its angle.
    /// </summary>
    class procedure A_Turn5(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Turn10
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by 10 degrees by adding 10 times ANG1 to its angle.
    /// </summary>
    class procedure A_Turn10(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Recoil
    //
    //==============================================================================
    /// <summary>
    ///   Pushes the actor backwards: adds to its x/y momentum parameter 0 (fixed point) in the direction opposite to
    ///   its facing angle. Needs one parameter.
    /// </summary>
    class procedure A_Recoil(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ScaleVelocity
    //
    //==============================================================================
    /// <summary>
    ///   Multiplies the actor's momx, momy and momz by parameter 0 (fixed point), for ZDoom compatibility.
    /// </summary>
    class procedure A_ScaleVelocity(actor: Pmobj_t); static;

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
    class procedure A_ChangeVelocity(actor: Pmobj_t); static;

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
    class procedure A_TraceNearestPlayer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetAngle
    //
    //==============================================================================
    /// <summary>
    ///   Sets the angle of the actor selected by an optional pointer (parameter 2) to parameter 0 degrees. Flag
    ///   parameter 1 chooses whether the render interpolation is suppressed or kept.
    /// </summary>
    class procedure A_SetAngle(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Face
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor by misc1 degrees: adds misc1 times ANG1 to the actor's angle.
    /// </summary>
    class procedure A_Face(actor: Pmobj_t); static;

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
    class procedure A_Tracer2(actor: Pmobj_t); static;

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
    class procedure A_Weave(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWeaveIndexXY
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's horizontal weave index to parameter 0 masked to the float-bob table size. Used with
    ///   A_Weave.
    /// </summary>
    class procedure A_SetWeaveIndexXY(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWeaveIndexZ
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's vertical weave index to parameter 0 masked to the float-bob table size. Used with A_Weave.
    /// </summary>
    class procedure A_SetWeaveIndexZ(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetWeaveIndexes
    //
    //==============================================================================
    /// <summary>
    ///   Sets both weave indices of the actor from parameters 0 (xy) and 1 (z), masked to the float-bob table size.
    /// </summary>
    class procedure A_SetWeaveIndexes(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MatchTargetZ
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: zspeed, threshold, optional max momz. Accelerates the actor's vertical momentum toward the
    ///   target's height so it follows the target vertically. Does nothing without a target.
    /// </summary>
    class procedure A_MatchTargetZ(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_FaceMobj
    //
    //==============================================================================
    /// <summary>
    ///   Computes how the source must turn to face the target: sets ADelta to the angle to turn and returns 1 for
    ///   clockwise or 0 for counter clockwise.
    /// </summary>
    class function P_FaceMobj(source: Pmobj_t; target: Pmobj_t; var delta: angle_t): integer; static;

    //==============================================================================
    //
    // P_FloatSpeed
    //
    //==============================================================================
    /// <summary>
    ///   Returns the actor's vertical float speed in fixed point: the mobjinfo floatspeed (scaled by FRACUNIT when it
    ///   is below 256) or the default FLOATSPEED when none is set.
    /// </summary>
    class function P_FloatSpeed(const actor: Pmobj_t): fixed_t; static;

    //==============================================================================
    //
    // P_ThrustMobj
    //
    //==============================================================================
    /// <summary>
    ///   Adds AForce along direction AAngle to the actor's x and y momentum.
    /// </summary>
    class procedure P_ThrustMobj(actor: Pmobj_t; angle: angle_t; force: fixed_t); static;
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
    class procedure A_GlobalEarthQuake(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckFloor
    //
    //==============================================================================
    /// <summary>
    ///   When the actor is on the floor jumps to the state named by the first parameter (default: its death state,
    ///   calling A_Gravity in that case). Does nothing while airborne.
    /// </summary>
    class procedure A_CheckFloor(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckCeiling
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset named by parameter 0 when the actor's z reaches its ceiling. Needs one parameter.
    /// </summary>
    class procedure A_CheckCeiling(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSight
    //
    //==============================================================================
    /// <summary>
    ///   Jumps to the state offset in parameter 0 when no player can see the actor; returns without jumping as soon
    ///   as any player (other than the actor itself) has line of sight.
    /// </summary>
    class procedure A_CheckSight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSightOrRange
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: distance, offset, optional 3D flag. Jumps to the offset only when no player is within distance
    ///   of the actor (3D if requested) and none has line of sight to it.
    /// </summary>
    class procedure A_CheckSightOrRange(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckRange
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: distance, offset, optional 3D flag. Jumps to the offset when no player is within distance of the
    ///   actor (3D if the third parameter is true).
    /// </summary>
    class procedure A_CheckRange(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterRefire
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: probability, state offset. Faces the target and, unless a random byte is below the probability,
    ///   jumps to the state when the target is missing, dead or not visible.
    /// </summary>
    class procedure A_MonsterRefire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AlertMonsters
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: max distance, flags. Chooses the target (the actor or its target, depending on the AMF flags)
    ///   and the emitter, then alerts monsters via P_NoiseAlertEx.
    /// </summary>
    class procedure A_AlertMonsters(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LocalEarthQuake
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: tics, optional intensity (default 1.0), optional max distance (default unlimited). Starts a
    ///   local quake through P_LocalEarthQuake.
    /// </summary>
    class procedure A_LocalEarthQuake(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckFov
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when AT2 lies within the field of view AFfov centered on AT1's facing angle.
    /// </summary>
    class function P_CheckFov(t1, t2: Pmobj_t; ffov: angle_t): boolean; static;

    //==============================================================================
    //
    // P_RoughTargetSearch
    //
    //==============================================================================
    /// <summary>
    ///   Searches the blockmap blocks around AMo, up to ADistance blocks, for a monster or player inside the field of
    ///   view AFfov, returning the first found or nil.
    /// </summary>
    class function P_RoughTargetSearch(mo: Pmobj_t; ffov: angle_t; distance: integer): Pmobj_t; static;

    //==============================================================================
    //
    // A_NoiseAlert
    //
    //==============================================================================
    /// <summary>
    ///   Alerts nearby monsters, through sound propagation, to the presence of the actor's target. Does nothing
    ///   without a target.
    /// </summary>
    class procedure A_NoiseAlert(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SeekTracer
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 seeker missile: arg 0 is the direct homing threshold and arg 1 the maximum turn angle (degrees in
    ///   fixed point); steers toward the tracer with P_SeekerMissileEx.
    /// </summary>
    class procedure A_SeekTracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FindTracer
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: if the actor has no tracer it searches for one with arg 0 as field of view (0 means all directions)
    ///   and arg 1 as distance in map blocks.
    /// </summary>
    class procedure A_FindTracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClearTracer
    //
    //==============================================================================
    /// <summary>
    ///   Clears the actor's tracer pointer (sets it to nil).
    /// </summary>
    class procedure A_ClearTracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponAlert
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: alerts monsters to the player's presence with P_NoiseAlert, handy with silent weapons.
    /// </summary>
    class procedure A_WeaponAlert(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_NoiseAlertEx
    //
    //==============================================================================
    /// <summary>
    ///   Wakes monsters within AMaxDist of AEmmiter by propagating the noise through sectors, setting ATarget as the
    ///   sound target.
    /// </summary>
    class procedure P_NoiseAlertEx(target: Pmobj_t; emmiter: Pmobj_t; const maxdist: fixed_t); static;

    //==============================================================================
    //
    // P_LocalEarthQuake
    //
    //==============================================================================
    /// <summary>
    ///   Shakes players within AMaxDist (3D distance) of AActor: raises their quaketics to ATics and quakeintensity
    ///   to AIntensity scaled by a cosine falloff with distance.
    /// </summary>
    class procedure P_LocalEarthQuake(const actor: Pmobj_t; const tics: integer; const intensity: fixed_t; const maxdist: fixed_t); static;

    //==============================================================================
    //
    // P_NearestPlayer
    //
    //==============================================================================
    /// <summary>
    ///   Returns the nearest living player (other than AMo) by horizontal distance, or nil when there is none.
    /// </summary>
    class function P_NearestPlayer(const mo: Pmobj_t): Pplayer_t; static;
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
    class function P_CheckStateParams(actor: Pmobj_t; const numparms: integer = -1; const flags: Cardinal = 0): boolean; static;

    //==============================================================================
    //
    // A_ConsoleCommand
    //
    //==============================================================================
    /// <summary>
    ///   Builds a console command line from all the string parameters of the state (separated by spaces) and queues
    ///   it on the engine console. Does nothing when the state has no parameters.
    /// </summary>
    class procedure A_ConsoleCommand(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Overrides the item dropped on death: sets the actor's dropitem to the thing type named in parameter 0 and
    ///   sets MF2_EX_CUSTOMDROPITEM.
    /// </summary>
    class procedure A_SetDropItem(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetDefaultDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Restores the default death drop: clears dropitem and MF2_EX_CUSTOMDROPITEM on the actor.
    /// </summary>
    class procedure A_SetDefaultDropItem(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TargetDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetDropItem but applied to the actor's target; does nothing without a target.
    /// </summary>
    class procedure A_TargetDropItem(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DefaultTargetDropItem
    //
    //==============================================================================
    /// <summary>
    ///   Restores the default death drop of the actor's target: clears its dropitem and MF2_EX_CUSTOMDROPITEM; does
    ///   nothing without a target.
    /// </summary>
    class procedure A_DefaultTargetDropItem(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_ActorTarget
    //
    //==============================================================================
    /// <summary>
    ///   Returns the thing AActor is attacking: its target for monsters, or the autoaim target found with
    ///   P_BulletSlope for players. Returns nil when AActor is nil.
    /// </summary>
    class function P_ActorTarget(const actor: Pmobj_t): Pmobj_t; static;

    //==============================================================================
    //
    // A_CountdownArg
    //
    //==============================================================================
    /// <summary>
    ///   Decrements the actor's arg (parameter 0, an index 0-4 or C_ARG1 to C_ARG5). When it reaches zero it jumps to
    ///   the state in parameter 1; without that state the actor explodes if a missile or is killed if shootable.
    /// </summary>
    class procedure A_CountdownArg(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetArg
    //
    //==============================================================================
    /// <summary>
    ///   Sets one of the actor's five args (parameter 0 is an index 0-4 or a name C_ARG1 to C_ARG5) to the integer in
    ///   parameter 1.
    /// </summary>
    class procedure A_SetArg(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetMasterArg
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetArg but sets the arg on the actor's master; does nothing without a master.
    /// </summary>
    class procedure A_SetMasterArg(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetArg
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetArg but sets the arg on the actor's target; does nothing without a target.
    /// </summary>
    class procedure A_SetTargetArg(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTracerArg
    //
    //==============================================================================
    /// <summary>
    ///   Like A_SetArg but sets the arg on the actor's tracer; does nothing without a tracer.
    /// </summary>
    class procedure A_SetTracerArg(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's special to parameter 0 and optionally its five args from the parameters that follow.
    /// </summary>
    class procedure A_SetSpecial(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTics
    //
    //==============================================================================
    /// <summary>
    ///   Sets the remaining tics of the actor's current state to parameter 0.
    /// </summary>
    class procedure A_SetTics(actor: Pmobj_t); static;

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
    class procedure A_LineEffect(actor: Pmobj_t); static;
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
    class procedure A_RearrangePointers(actor: Pmobj_t); static;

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
    class procedure A_TransferPointer(actor: Pmobj_t); static;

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
    class function P_CheckStateArgs(state: Pstate_t): boolean; static;

    //==============================================================================
    //
    // P_TicsFromState
    //
    //==============================================================================
    /// <summary>
    ///   Returns the tics to use for state ASt: its tics, or one of tics and tics2 at random
    ///   (MF_EX_STATE_RANDOM_SELECT), or a random value between them (MF_EX_STATE_RANDOM_RANGE).
    /// </summary>
    class function P_TicsFromState(const st: Pstate_t): integer; static;

    //==============================================================================
    //
    // P_SetMobjRelativeState
    //
    //==============================================================================
    /// <summary>
    ///   Sets the state of AMo to the state whose index is the current state index plus AOffset, so a state can jump
    ///   to a nearby state by offset. Goes through P_SetMobjState.
    /// </summary>
    class procedure P_SetMobjRelativeState(const mo: Pmobj_t; const offset: integer); static;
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
    class procedure A_ScreamAndUnblock(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ResetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Resets the actor's health to the spawn health of its mobjinfo, mirroring it into the player's health; does
    ///   nothing if the actor is already dead.
    /// </summary>
    class procedure A_ResetHealth(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's health to parameter 0, mirrored into the player's health. A value of zero or less kills the
    ///   actor with a huge damage; ignored when it is already dead.
    /// </summary>
    class procedure A_SetHealth(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ResetTargetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Resets the actor's target health to its mobjinfo spawn health; does nothing without a target.
    /// </summary>
    class procedure A_ResetTargetHealth(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTargetHealth
    //
    //==============================================================================
    /// <summary>
    ///   Sets the target's health to parameter 0 as A_SetHealth does; zero or less kills it. Does nothing without a
    ///   target.
    /// </summary>
    class procedure A_SetTargetHealth(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageSelf
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor itself by parameter 0 through the shared damage helper.
    /// </summary>
    class procedure A_DamageSelf(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageTarget
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor's target by parameter 0 through the shared damage helper; does nothing without a target.
    /// </summary>
    class procedure A_DamageTarget(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageTracer
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor's tracer by parameter 0 through the shared damage helper; does nothing without a tracer.
    /// </summary>
    class procedure A_DamageTracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DamageMaster
    //
    //==============================================================================
    /// <summary>
    ///   Damages the actor's master by parameter 0 through the shared damage helper; does nothing without a master.
    /// </summary>
    class procedure A_DamageMaster(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillTarget
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor's target by inflicting its whole health as damage, with the actor as inflictor and source;
    ///   does nothing without a target.
    /// </summary>
    class procedure A_KillTarget(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillTracer
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor's tracer by inflicting its whole health as damage; does nothing without a tracer.
    /// </summary>
    class procedure A_KillTracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillMaster
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor's master by inflicting its whole health as damage; does nothing without a master.
    /// </summary>
    class procedure A_KillMaster(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveTarget
    //
    //==============================================================================
    /// <summary>
    ///   Removes the actor's target from the game using the remove flags in parameter 0; players are never removed.
    /// </summary>
    class procedure A_RemoveTarget(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveTracer
    //
    //==============================================================================
    /// <summary>
    ///   Removes the actor's tracer from the game using the remove flags in parameter 0; players are never removed.
    /// </summary>
    class procedure A_RemoveTracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveMaster
    //
    //==============================================================================
    /// <summary>
    ///   Removes the actor's master from the game using the remove flags in parameter 0; players are never removed.
    /// </summary>
    class procedure A_RemoveMaster(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Remove
    //
    //==============================================================================
    /// <summary>
    ///   Removes the thing selected by the actor pointer in parameter 0 using the RMVF flags in parameter 1.
    /// </summary>
    class procedure A_Remove(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseMaster
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects the actor's master through P_RaiseActor. Optional parameter 0 says whether to copy friendliness
    ///   to it; default true. Does nothing without a master.
    /// </summary>
    class procedure A_RaiseMaster(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseChildren
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects every corpse whose master is the actor through P_RaiseActor, optionally copying the actor's
    ///   friendliness (parameter 0, default true).
    /// </summary>
    class procedure A_RaiseChildren(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseSiblings
    //
    //==============================================================================
    /// <summary>
    ///   Resurrects every corpse that shares the actor's master (except the actor), optionally copying friendliness
    ///   (parameter 0, default true).
    /// </summary>
    class procedure A_RaiseSiblings(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveChildren
    //
    //==============================================================================
    /// <summary>
    ///   Removes every thing whose master is the actor, applying the RMVF flags in parameter 0 (default 0).
    /// </summary>
    class procedure A_RemoveChildren(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveSiblings
    //
    //==============================================================================
    /// <summary>
    ///   Removes every other thing that shares the actor's master, applying the RMVF flags in parameter 0; does
    ///   nothing without a master.
    /// </summary>
    class procedure A_RemoveSiblings(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillChildren
    //
    //==============================================================================
    /// <summary>
    ///   Kills every thing whose master is the actor by inflicting its whole health as damage.
    /// </summary>
    class procedure A_KillChildren(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KillSiblings
    //
    //==============================================================================
    /// <summary>
    ///   Kills every other thing sharing the actor's master; does nothing when the actor has no master.
    /// </summary>
    class procedure A_KillSiblings(actor: Pmobj_t); static;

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
    class procedure A_PlayerHurtExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RadiusDamage
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 parameterized A_Explode: arg 0 is the damage and arg 1 the radius, applied around the actor on behalf
    ///   of its target. Does nothing without a target.
    /// </summary>
    class procedure A_RadiusDamage(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_HealCorpse
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a raisable corpse in the blocks around the actor's move direction within ARadius. If found it
    ///   faces the corpse, switches to AHealState, plays AHealSound on the corpse and returns true.
    /// </summary>
    class function P_HealCorpse(actor: Pmobj_t; radius: integer; healstate: integer; healsound: integer): boolean; static;

    //==============================================================================
    //
    // A_HealChase
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 version of A_VileChase: arg 0 is the state to enter and arg 1 the sound. Tries to resurrect a corpse
    ///   through P_HealCorpse and otherwise does a normal A_Chase.
    /// </summary>
    class procedure A_HealChase(actor: Pmobj_t); static;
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
    class procedure A_CustomMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomMissile
    //
    //==============================================================================
    /// <summary>
    ///   Fires one missile type chosen at random from the type names in the state parameters, aimed at the target.
    ///   The missile owner is traced back to the original shooter and a seeker missile receives the actor's tracer.
    /// </summary>
    class procedure A_RandomMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnItem
    //
    //==============================================================================
    /// <summary>
    ///   ZDoom A_SpawnItem. Parameters: type, distance, z height, angle. Spawns the thing in front of the actor
    ///   (distance plus the radii) with the actor's facing angle. Warns for an unknown type.
    /// </summary>
    class procedure A_SpawnItem(actor: Pmobj_t); static;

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
    class procedure A_SpawnItemEx(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SeekerMissile
    //
    //==============================================================================
    /// <summary>
    ///   Homing missile action: turns the actor toward its tracer using P_SeekerMissile with a direction threshold
    ///   and a maximum turn angle, both given in degrees in parameters 0 and 1.
    /// </summary>
    class procedure A_SeekerMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Spawn
    //
    //==============================================================================
    /// <summary>
    ///   MBF spawn action: when misc1 of the state is positive it spawns the thing of type misc1 minus one at the
    ///   actor's x,y and at z plus misc2 map units, then copies the actor's friendliness to it.
    /// </summary>
    class procedure A_Spawn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnObject
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 spawn: args are type, angle, x/y/z offsets and x/y/z velocity (relative to the caller's angle). Spawns
    ///   the thing, sets its angle and velocity. Does nothing when the type is not valid or the arguments fail.
    /// </summary>
    class procedure A_SpawnObject(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterProjectile
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 monster missile: args are type, angle, pitch, xy offset and z offset. Faces the target, spawns the
    ///   missile, then adjusts its angle, vertical speed and position and sets its tracer to the actor's target.
    /// </summary>
    class procedure A_MonsterProjectile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_SeekerMissileEx
    //
    //==============================================================================
    /// <summary>
    ///   Steers a seeker projectile toward ATracer: turns by the angle (limited to ATurnMax once beyond AThresh) and
    ///   updates momentum, and vertical seeking when needed. Clears ATracer and returns false if the target died.
    /// </summary>
    class function P_SeekerMissileEx(actor: Pmobj_t; var tracer: Pmobj_t; const thresh, turnMax: angle_t;
      const centerseek: boolean): boolean; static;

    //==============================================================================
    //
    // A_WeaponProjectile
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 player weapon projectile: args are type, angle, pitch, xy offset and z offset. Spawns the missile from
    ///   the player, adjusts it, and sets its tracer to the autoaim target. No ammo is consumed.
    /// </summary>
    class procedure A_WeaponProjectile(player: Pplayer_t; psp: Ppspdef_t); static;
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
    class procedure A_MissileAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scratch
    //
    //==============================================================================
    /// <summary>
    ///   MBF melee attack: faces the target and, if it is within melee range, plays the sound in misc2 (when
    ///   positive) and damages the target by misc1. Does nothing without a target.
    /// </summary>
    class procedure A_Scratch(actor: Pmobj_t); static;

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
    class procedure A_CustomMeleeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: missile type, spawn height, damage, melee sound. Faces the target; in melee range it plays the
    ///   sound and damages the target, otherwise it fires the missile from the given height.
    /// </summary>
    class procedure A_CustomComboAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BasicAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameters: melee damage, melee sound, missile type, missile height. Performs a melee attack when damage is
    ///   non zero and fires the missile when the type is valid, via P_DoAttack. Needs four parameters.
    /// </summary>
    class procedure A_BasicAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 hitscan attack: args are horizontal spread, vertical spread, bullet count, damage base and modulus.
    ///   Faces the target, plays the attack sound and fires the bullets with random spread.
    /// </summary>
    class procedure A_MonsterBulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MonsterMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 melee attack: args are damage base, modulus, hit sound and range. Faces the target and if within range
    ///   plays the sound and damages the target.
    /// </summary>
    class procedure A_MonsterMeleeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WeaponBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 player hitscan: args are horizontal spread, vertical spread, bullet count, damage base and modulus.
    ///   Fires bullets using the autoaim slope from P_BulletSlope. No ammo is consumed.
    /// </summary>
    class procedure A_WeaponBulletAttack(player: Pplayer_t; psp: Ppspdef_t); static;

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
    class procedure P_BulletSlope(mo: Pmobj_t); static;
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
    class function P_InfightingImmune(target, source: Pmobj_t): boolean; static;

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
    class function P_ProjectileImmune(target, source: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_SplashImmune
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when the target is immune to splash damage from ASpot because both have the same non default
    ///   splash group (MBF21).
    /// </summary>
    class function P_SplashImmune(target, spot: Pmobj_t): boolean; static;

    //==============================================================================
    // A_SetProjectileGroup
    //
    // Non MBF21 codeptrs for manupulating MBF21 features
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's projectile group from the group name in parameter 0; unknown names are ignored.
    /// </summary>
    class procedure A_SetProjectileGroup(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInfightingGroup
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's infighting group from the group name in parameter 0; unknown names are ignored.
    /// </summary>
    class procedure A_SetInfightingGroup(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetSplashGroup
    //
    //==============================================================================
    /// <summary>
    ///   Sets the actor's splash group from the group name in parameter 0; unknown names are ignored.
    /// </summary>
    class procedure A_SetSplashGroup(actor: Pmobj_t); static;

    //==============================================================================
    //
    // PlayerToId
    //
    //==============================================================================
    /// <summary>
    ///   Returns the index of player AP in the players array, or -1 when the pointer is not one of the game's player
    ///   slots. Used to tell a player_t from a mobj_t passed in the same untyped pointer.
    /// </summary>
    class function PlayerToId(const p: Pplayer_t): integer; static;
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
    class procedure A_AddFlags(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemoveFlags
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: removes from the actor the standard flags in arg 0 and the MBF21 flags in arg 1.
    /// </summary>
    class procedure A_RemoveFlags(actor: Pmobj_t); static;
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
    class procedure A_RefireTo(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Delayfire
    //
    //==============================================================================
    /// <summary>
    ///   Sets the player's nextfire to the current level time plus parameter 0 tics (default TICRATE). Accepts a
    ///   player or a mobj.
    /// </summary>
    class procedure A_Delayfire(player: Pplayer_t; psp: Ppspdef_t); static;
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
    class procedure A_CStaffMissileSlither(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChangeFlag
    //
    //==============================================================================
    /// <summary>
    ///   Sets or clears the named thing flag on the actor: parameter 0 is the flag name (with or without prefix),
    ///   parameter 1 true to set or false to clear. The name is looked up in the flag tables in turn.
    /// </summary>
    class procedure A_ChangeFlag(actor: Pmobj_t); static;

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
    class procedure A_CheckFlag(actor: Pmobj_t); static;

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
    class procedure A_DropItem(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Detonate
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion centered on the actor with the actor's mobjinfo damage as both damage and radius (Hexen
    ///   adds the extra flag), attributed to its target. Like A_Explode but the damage is variable (killough 8/9/98).
    /// </summary>
    class procedure A_Detonate(actor: Pmobj_t); static;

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
    class procedure A_HealThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetPushable
    //
    //==============================================================================
    /// <summary>
    ///   Marks the actor as pushable: sets MF2_EX_PUSHABLE in flags2_ex (Doom and Strife) or MF2_PUSHABLE in flags2
    ///   (Heretic and Hexen).
    /// </summary>
    class procedure A_SetPushable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetPushable
    //
    //==============================================================================
    /// <summary>
    ///   Clears the pushable flag: MF2_EX_PUSHABLE in flags2_ex (Doom and Strife) or MF2_PUSHABLE in flags2 (Heretic
    ///   and Hexen).
    /// </summary>
    class procedure A_UnSetPushable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckCustomMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Returns true if the actor's target is within AMRange horizontally, not a friend, and visible; in Doom and
    ///   Strife with MF3_EX_MELEECHECKZ the vertical overlap is also required.
    /// </summary>
    class function P_CheckCustomMeleeRange(actor: Pmobj_t; mrange: integer): boolean; static;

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
    class procedure P_ResolveMBF21Flags(const m: Pmobjinfo_t); static;

    //==============================================================================
    //
    // A_WeaponMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   MBF21 player melee: args are damage base, modulus, berserk factor, hit sound and range. Attacks with a
    ///   slightly random angle and plays the hit sound when it connects.
    /// </summary>
    class procedure A_WeaponMeleeAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ConsumeAmmo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: removes from the player's ammo for the ready weapon the amount in arg 0 (zero means the weapon's ammo
    ///   per shot). Per game it uses weaponinfo, the Heretic level 1 or 2 info or Hexen mana.
    /// </summary>
    class procedure A_ConsumeAmmo(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CheckAmmo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the state, arg 1 the minimum ammo. Jumps when the ready weapon's ammo is lower than the
    ///   amount (zero means the ammo per shot).
    /// </summary>
    class procedure A_CheckAmmo(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlashTo
    //
    //==============================================================================
    /// <summary>
    ///   MBF21: arg 0 is the flash state, arg 1 nonzero to leave the player's mobj state alone. Otherwise it puts the
    ///   player in its attack state; then sets the flash layer to the state.
    /// </summary>
    class procedure A_GunFlashTo(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_CopyFriendliness
    //
    //==============================================================================
    /// <summary>
    ///   Transfers friendliness: if AOriginator is a monster, AMo copies its friend flag (and the ally flag in
    ///   Strife); if AOriginator is a player, AMo becomes friendly to it.
    /// </summary>
    class procedure P_CopyFriendliness(const originator, mo: Pmobj_t); static;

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
    class function P_RaiseActor(const thing, raiser: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_CheckFlag
    //
    //==============================================================================
    /// <summary>
    ///   Returns true when the thing has the flag named AFlag set. The name (optional plus prefix, case insensitive)
    ///   is looked up in the flag tables; false for nil thing or empty name.
    /// </summary>
    class function P_CheckFlag(const mo: Pmobj_t; const aflag: string): boolean; static;

    //==============================================================================
    //
    // P_GetPlayerMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Returns the melee range of player AP in fixed point: the vanilla MELEERANGE (PLAYERMELEERANGE in Strife) in
    ///   compatibility mode, otherwise the mobjinfo meleerange of the player thing.
    /// </summary>
    class function P_GetPlayerMeleeRange(const p: Pplayer_t): fixed_t; static;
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
    class procedure P_DoBulletSlope(mo: Pmobj_t; const igflags: integer); static;
    class procedure P_DoAttack(const actor: Pmobj_t; const domelee, domissile: boolean;
      const meleedamage: integer; const meleesound: integer; const missiletype: integer;
      const missileheight: integer); static;
  end;

//==============================================================================
// P_DoBulletSlope
//
// P_BulletSlope
// Sets a slope so a near miss is at aproximately
// the height of the intended target
//
//==============================================================================
class procedure TCommonAttackActionsLocal.P_DoBulletSlope(mo: Pmobj_t; const igflags: integer);
var
  an: angle_t;
begin
  // see which target is to be aimed at
  an := mo.angle;
  TCommonAttackActions.bulletslope := TMapBaseRoutines.P_AimLineAttack(mo, an, 16 * 64 * FRACUNIT, igflags);

  if TMapAim.LineTarget = nil then
  begin
    an := an + $4000000;
    TCommonAttackActions.bulletslope := TMapBaseRoutines.P_AimLineAttack(mo, an, 16 * 64 * FRACUNIT, igflags);
    if TMapAim.LineTarget = nil then
    begin
      an := an - $8000000;
      TCommonAttackActions.bulletslope := TMapBaseRoutines.P_AimLineAttack(mo, an, 16 * 64 * FRACUNIT, igflags);
      if mo.player <> nil then
        if TGameDefState.zaxisshift and (TMapAim.LineTarget = nil) then
          TCommonAttackActions.bulletslope := (Pplayer_t(mo.player).lookdir * FRACUNIT) div 173;
    end;
  end;
end;

//==============================================================================
//
// P_BulletSlope
//
//==============================================================================
class procedure TCommonAttackActions.P_BulletSlope(mo: Pmobj_t);
begin
  if TGameRoutines.G_PlayingEngineVersion >= 207 then
  begin
    TCommonAttackActionsLocal.P_DoBulletSlope(mo, MF2_EX_FRIEND);
    if TMapAim.LineTarget = nil then
      TCommonAttackActionsLocal.P_DoBulletSlope(mo, 0);
  end
  else
    TCommonAttackActionsLocal.P_DoBulletSlope(mo, 0);
end;

//==============================================================================
//
// P_CheckStateParams
//
//==============================================================================
class function TCommonStateParamActions.P_CheckStateParams(actor: Pmobj_t; const numparms: integer = -1; const flags: Cardinal = 0): boolean;
begin
  if numparms = 0 then
  begin
    if actor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
    begin
      I_Warning('P_CheckStateParams(): Expected params can not be 0 in actor "%s"'#13#10, [TInfoCommonRoutines.Info_GetMobjName(actor.info)]);
      actor.state.flags_ex := actor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
    end;
    result := false;
    exit;
  end;

  if actor.state.params = nil then
  begin
    if actor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
    begin
      I_Warning('P_CheckStateParams(): Parameter list is null in actor "%s"', [TInfoCommonRoutines.Info_GetMobjName(actor.info)]);
      if numparms > 0 then
        I_Warning(', %d parameters expected', [numparms]);
      I_Warning(#13#10);
      actor.state.flags_ex := actor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
    end;
    result := false;
    exit;
  end;

  if numparms <> -1 then
  begin
    if (flags = 0) and (actor.state.params.Count <> numparms) then
    begin
      if actor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
      begin
        I_Warning('P_CheckStateParams(): Parameter list has %d parameters, but %d parameters expected in actor "%s"'#13#10, [actor.state.params.Count, numparms, TInfoCommonRoutines.Info_GetMobjName(actor.info)]);
        actor.state.flags_ex := actor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
      end;
      result := false;
      exit;
    end
    else if (flags and CSP_AT_LEAST <> 0) and (actor.state.params.Count < numparms) then
    begin
      if actor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
      begin
        I_Warning('P_CheckStateParams(): Parameter list has %d parameters, but at least %d parameters expected in actor "%s"'#13#10, [actor.state.params.Count, numparms, TInfoCommonRoutines.Info_GetMobjName(actor.info)]);
        actor.state.flags_ex := actor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
      end;
      result := false;
      exit;
    end
    else if (flags and CSP_AT_MOST <> 0) and (actor.state.params.Count > numparms) then
    begin
      if actor.state.flags_ex and MF_EX_STATE_PARAMS_ERROR = 0 then
      begin
        I_Warning('P_CheckStateParams(): Parameter list has %d parameters, but at most %d parameters expected in actor "%s"'#13#10, [actor.state.params.Count, numparms, TInfoCommonRoutines.Info_GetMobjName(actor.info)]);
        actor.state.flags_ex := actor.state.flags_ex or MF_EX_STATE_PARAMS_ERROR;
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
class procedure TCommonJumpActions.A_GoTo(actor: Pmobj_t);
var
  propability: integer;
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  propability := actor.state.params.IntVal[0];  // JVAL simple integer values are precalculated

  if TEngineRandomRoutines.N_Random < propability then
  begin
    if not actor.state.params.IsComputed[1] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[1]);
      actor.state.params.IntVal[1] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[1];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// A_GoToIfCloser(distancetotarget: float, newstate: integer)
// Jump conditionally to another state if distance to target is closer to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCloser(actor: Pmobj_t);
var
  dist: fixed_t;
  target: Pmobj_t;
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.player = nil then
    target := actor.target
  else
  begin
    // Does the player aim at something that can be shot?
    TCommonAttackActions.P_BulletSlope(actor);
    target := TMapAim.LineTarget;
  end;

  // No target - no jump
  if target = nil then
    exit;

  dist := actor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y) < dist then
  begin
    if not actor.state.params.IsComputed[1] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[1]);
      actor.state.params.IntVal[1] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[1];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// A_GoToIfHealthLower(health: integer; newstate: integer)
// Jump conditionally to another state if health is lower to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfHealthLower(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.health < actor.state.params.IntVal[0] then
  begin
    if not actor.state.params.IsComputed[1] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[1]);
      actor.state.params.IntVal[1] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[1];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_ConsoleCommand
//
//==============================================================================
class procedure TCommonStateParamActions.A_ConsoleCommand(actor: Pmobj_t);
var
  cmd: string;
  i: integer;
begin
  if not P_CheckStateParams(actor) then
    exit;

  cmd := actor.state.params.StrVal[0];
  for i := 1 to actor.state.params.Count - 1 do
    cmd := cmd + ' ' + actor.state.params.StrVal[i];

  P_Console.AddCommand(cmd);
end;

//==============================================================================
//
// A_SetFrightened
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFrightened(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_FRIGHTENED;
end;

//==============================================================================
//
// A_UnSetFrightened
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetFrightened(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_FRIGHTENED;
end;

//==============================================================================
//
// A_SetNoDamage
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetNoDamage(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_NODAMAGE;
end;

//==============================================================================
//
// A_UnSetNoDamage
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetNoDamage(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_NODAMAGE;
end;

//==============================================================================
//
// A_SetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetCustomParam(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(actor, actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor, sparm);
  if parm = nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor, sparm, actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor, sparm, parm.value + actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor, sparm);
  if parm <> nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor, sparm, parm.value - actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor, sparm, - actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SetTargetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetTargetCustomParam(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.target = nil then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(actor.target, actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddTargetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddTargetCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.target = nil then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor.target, sparm);
  if parm = nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor.target, sparm, actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor.target, sparm, parm.value + actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractTargetCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractTargetCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.target = nil then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor.target, sparm);
  if parm <> nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor.target, sparm, parm.value - actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor.target, sparm, - actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SetMasterCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMasterCustomParam(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.master = nil then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(actor.master, actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddMasterCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddMasterCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.master = nil then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor.master, sparm);
  if parm = nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor.master, sparm, actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor.master, sparm, parm.value + actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractMasterCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractMasterCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.master = nil then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor.master, sparm);
  if parm <> nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor.master, sparm, parm.value - actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor.master, sparm, - actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SetTracerCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetTracerCustomParam(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.tracer = nil then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(actor.tracer, actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_AddTracerCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_AddTracerCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.tracer = nil then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor.tracer, sparm);
  if parm = nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor.tracer, sparm, actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor.tracer, sparm, parm.value + actor.state.params.IntVal[1])
end;

//==============================================================================
//
// A_SubtractTracerCustomParam
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SubtractTracerCustomParam(actor: Pmobj_t);
var
  parm: Pmobjcustomparam_t;
  sparm: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.tracer = nil then
    exit;

  sparm := actor.state.params.StrVal[0];
  parm := TMobjParamRoutines.P_GetMobjCustomParam(actor.tracer, sparm);
  if parm <> nil then
    TMobjParamRoutines.P_SetMobjCustomParam(actor.tracer, sparm, parm.value - actor.state.params.IntVal[1])
  else
    TMobjParamRoutines.P_SetMobjCustomParam(actor.tracer, sparm, - actor.state.params.IntVal[1])
end;

//==============================================================================
//
// JVAL
// Conditionally change state offset
// A_JumpIf(logical expression, offset to jump when true)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIf(actor: Pmobj_t);
var
  offset: integer;
  boolret: boolean;
  N: TDNumberList;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  boolret := actor.state.params.BoolVal[0];
  if boolret then
  begin
    N := TDNumberList.Create;
    for i := 1 to actor.state.params.Count - 1 do
    begin
      offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[i]);
      N.Add(offset);
    end;
    if N.Count > 0 then
    begin
      offset := N.Numbers[TEngineRandomRoutines.N_Random mod N.Count];
      if @TInfoRoutines.states[offset] <> actor.state then
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
    end;
    N.Free;
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCustomParam(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCustomParamLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCustomParamGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTargetCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCustomParam(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.target, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTargetCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCustomParamLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.target, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTargetCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetCustomParamGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.target, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfMasterCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMasterCustomParam(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.master = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.master, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfMasterCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMasterCustomParamLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.master = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.master, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfMasterCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMasterCustomParamGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.master = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.master, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTracerCustomParam(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCustomParam(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.tracer = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.tracer, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTracerCustomParamLess(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCustomParamLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.tracer = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.tracer, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_JumpIfTracerCustomParamGreater(customparam, value of customparam, offset)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCustomParamGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.tracer = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.tracer, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapStringEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapStringEqual(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[actor.state.params.StrVal[0]] = actor.state.params.StrVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapStringLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapStringLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[actor.state.params.StrVal[0]] < actor.state.params.StrVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapStringGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapStringGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[actor.state.params.StrVal[0]] > actor.state.params.StrVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapIntegerEqual(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[actor.state.params.StrVal[0]] = actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapIntegerLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[actor.state.params.StrVal[0]] < actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapIntegerGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[actor.state.params.StrVal[0]] > actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapFloatEqual(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[actor.state.params.StrVal[0]] = actor.state.params.FloatVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapFloatLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[actor.state.params.StrVal[0]] < actor.state.params.FloatVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfMapFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfMapFloatGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[actor.state.params.StrVal[0]] > actor.state.params.FloatVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldStringEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldStringEqual(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[actor.state.params.StrVal[0]] = actor.state.params.StrVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldStringLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldStringLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[actor.state.params.StrVal[0]] < actor.state.params.StrVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldStringGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldStringGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[actor.state.params.StrVal[0]] > actor.state.params.StrVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldIntegerEqual(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[actor.state.params.StrVal[0]] = actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldIntegerLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[actor.state.params.StrVal[0]] < actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldIntegerGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[actor.state.params.StrVal[0]] > actor.state.params.IntVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldFloatEqual(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[actor.state.params.StrVal[0]] = actor.state.params.FloatVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldFloatLess(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[actor.state.params.StrVal[0]] < actor.state.params.FloatVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfWorldFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfWorldFloatGreater(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[actor.state.params.StrVal[0]] > actor.state.params.FloatVal[1] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[2]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCustomParam(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCustomParamLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfCustomParamGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTargetCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTargetCustomParam(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.target, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTargetCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTargetCustomParamLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.target, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTargetCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTargetCustomParamGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.target, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMasterCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMasterCustomParam(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.master = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.master, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMasterCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMasterCustomParamLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.master = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.master, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMasterCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMasterCustomParamGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.master = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.master, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTracerCustomParam(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTracerCustomParam(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.tracer = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.tracer, actor.state.params.StrVal[0]) = actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTracerCustomParamLess(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTracerCustomParamLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.tracer = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.tracer, actor.state.params.StrVal[0]) < actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfTracerCustomParamGreater(customparam, value of customparam, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfTracerCustomParamGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if actor.tracer = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TMobjParamRoutines.P_GetMobjCustomParamValue(actor.tracer, actor.state.params.StrVal[0]) > actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMapStringEqual(map variable, value of map variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapStringEqual(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[actor.state.params.StrVal[0]] = actor.state.params.StrVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMapStringLess(map variable, value of map variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapStringLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[actor.state.params.StrVal[0]] < actor.state.params.StrVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfMapStringGreater(map variable, value of map variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapStringGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.StrVal[actor.state.params.StrVal[0]] > actor.state.params.StrVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapIntegerEqual(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[actor.state.params.StrVal[0]] = actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapIntegerLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[actor.state.params.StrVal[0]] < actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapIntegerGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.IntVal[actor.state.params.StrVal[0]] > actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapFloatEqual(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[actor.state.params.StrVal[0]] = actor.state.params.FloatVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapFloatLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[actor.state.params.StrVal[0]] < actor.state.params.FloatVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfMapFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfMapFloatGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.mapvars.FloatVal[actor.state.params.StrVal[0]] > actor.state.params.FloatVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfWorldStringEqual(World variable, value of World variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldStringEqual(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[actor.state.params.StrVal[0]] = actor.state.params.StrVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfWorldStringLess(World variable, value of World variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldStringLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[actor.state.params.StrVal[0]] < actor.state.params.StrVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// JVAL
// Change state
// A_GoToIfWorldStringGreater(World variable, value of World variable, newstate)
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldStringGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.StrVal[actor.state.params.StrVal[0]] > actor.state.params.StrVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldIntegerEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldIntegerEqual(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[actor.state.params.StrVal[0]] = actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldIntegerLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldIntegerLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[actor.state.params.StrVal[0]] < actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldIntegerGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldIntegerGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.IntVal[actor.state.params.StrVal[0]] > actor.state.params.IntVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldFloatEqual
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldFloatEqual(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[actor.state.params.StrVal[0]] = actor.state.params.FloatVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldFloatLess
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldFloatLess(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[actor.state.params.StrVal[0]] < actor.state.params.FloatVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_GoToIfWorldFloatGreater
//
//==============================================================================
class procedure TCommonJumpActions.A_GoToIfWorldFloatGreater(actor: Pmobj_t);
var
  newstate: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  if TScriptGlobalImports.worldvars.FloatVal[actor.state.params.StrVal[0]] > actor.state.params.FloatVal[1] then
  begin
    if not actor.state.params.IsComputed[2] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[2];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
  end;
end;

//==============================================================================
//
// A_CustomSound1
//
//==============================================================================
class procedure TCommonSoundActions.A_CustomSound1(mo: Pmobj_t);
begin
  if mo.info.customsound1 <> 0 then
  begin
    if mo.flags_ex and MF_EX_RANDOMCUSTOMSOUND1 <> 0 then
      A_RandomCustomSound1(mo)
    else
      TSoundRoutines.S_StartSound(mo, mo.info.customsound1);
  end;
end;

//==============================================================================
//
// A_CustomSound2
//
//==============================================================================
class procedure TCommonSoundActions.A_CustomSound2(mo: Pmobj_t);
begin
  if mo.info.customsound2 <> 0 then
  begin
    if mo.flags_ex and MF_EX_RANDOMCUSTOMSOUND2 <> 0 then
      A_RandomCustomSound2(mo)
    else
      TSoundRoutines.S_StartSound(mo, mo.info.customsound2);
  end;
end;

//==============================================================================
//
// A_CustomSound3
//
//==============================================================================
class procedure TCommonSoundActions.A_CustomSound3(mo: Pmobj_t);
begin
  if mo.info.customsound3 <> 0 then
  begin
    if mo.flags_ex and MF_EX_RANDOMCUSTOMSOUND3 <> 0 then
      A_RandomCustomSound3(mo)
    else
      TSoundRoutines.S_StartSound(mo, mo.info.customsound3);
  end;
end;

//==============================================================================
//
// P_RandomSound
//
//==============================================================================
class procedure TCommonSoundActions.P_RandomSound(const actor: Pmobj_t; const soundnum: integer);
var
  randomlist: TDNumberList;
  rndidx: integer;
begin
  if soundnum <> 0 then
  begin
    randomlist := TSoundsRoutines.S_GetRandomSoundList(soundnum);
    if randomlist <> nil then
    begin
      if randomlist.Count > 0 then
      begin
        rndidx := TEngineRandomRoutines.N_Random mod randomlist.Count;
        TSoundRoutines.S_StartSound(actor, randomlist[rndidx]);
      end
      else
      // JVAL: This should never happen, see S_GetRandomSoundList() in sounds.pas
        I_Error('P_RandomSound(): Random list is empty for sound no %d', [soundnum]);
    end;
  end;
end;

//==============================================================================
//
// A_RandomPainSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomPainSound(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLPAIN <> 0 then
    P_RandomSound(nil, actor.info.painsound)
  else
    P_RandomSound(actor, actor.info.painsound);
end;

//==============================================================================
//
// A_RandomSeeSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomSeeSound(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLSEE <> 0 then
    P_RandomSound(nil, actor.info.seesound)
  else
    P_RandomSound(actor, actor.info.seesound);
end;

//==============================================================================
//
// A_RandomAttackSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomAttackSound(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLATTACK <> 0 then
    P_RandomSound(nil, actor.info.attacksound)
  else
    P_RandomSound(actor, actor.info.attacksound);
end;

//==============================================================================
//
// A_RandomDeathSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomDeathSound(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLDEATH <> 0 then
    P_RandomSound(nil, actor.info.deathsound)
  else
    P_RandomSound(actor, actor.info.deathsound);
end;

//==============================================================================
//
// A_RandomActiveSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomActiveSound(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLACTIVE <> 0 then
    P_RandomSound(nil, actor.info.activesound)
  else
    P_RandomSound(actor, actor.info.activesound);
end;

//==============================================================================
//
// A_RandomRipSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomRipSound(actor: Pmobj_t);
begin
  if actor.flags4_ex and MF4_EX_FULLVOLRIP <> 0 then
    P_RandomSound(nil, actor.info.ripsound)
  else
    P_RandomSound(actor, actor.info.ripsound);
end;

//==============================================================================
//
// A_RandomCustomSound1
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound1(actor: Pmobj_t);
begin
  P_RandomSound(actor, actor.info.customsound1);
end;

//==============================================================================
//
// A_RandomCustomSound2
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound2(actor: Pmobj_t);
begin
  P_RandomSound(actor, actor.info.customsound2);
end;

//==============================================================================
//
// A_RandomCustomSound3
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound3(actor: Pmobj_t);
begin
  P_RandomSound(actor, actor.info.customsound3);
end;

//==============================================================================
//
// A_RandomCustomSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomCustomSound(actor: Pmobj_t);
var
  list: TDNumberList;
  rndidx: integer;
begin
  list := TDNumberList.Create;
  try
    if actor.info.customsound1 > 0 then
      list.Add(actor.info.customsound1);
    if actor.info.customsound2 > 0 then
      list.Add(actor.info.customsound2);
    if actor.info.customsound3 > 0 then
      list.Add(actor.info.customsound3);
    if list.Count > 0 then
    begin
      rndidx := TEngineRandomRoutines.N_Random mod list.Count;
      P_RandomSound(actor, list[rndidx]);
    end;
  finally
    list.Free;
  end;
end;

//==============================================================================
//
// A_RandomMeleeSound
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomMeleeSound(actor: Pmobj_t);
begin
  P_RandomSound(actor, actor.info.meleesound);
end;

//==============================================================================
//
// JVAL
// Play a sound
// A_Playsound(soundname)
//
//==============================================================================
class procedure TCommonSoundActions.A_Playsound(actor: Pmobj_t);
var
  sndidx: integer;
begin
  // JVAL: 20210109 - DEHEXTRA support
  if actor.state.params = nil then
  begin
    if actor.state.misc2 <> 0 then
      TSoundRoutines.S_StartSound(nil, actor.state.misc1)
    else
      TSoundRoutines.S_StartSound(actor, actor.state.misc1);
    exit;
  end;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if actor.state.params.IsComputed[0] then
    sndidx := actor.state.params.IntVal[0]
  else
  begin
    sndidx := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[0]);
    actor.state.params.IntVal[0] := sndidx;
  end;

  if sndidx > 0 then
    TSoundRoutines.S_StartSound(actor, sndidx);
end;

//==============================================================================
//
// A_PlayWeaponsound
//
//==============================================================================
class procedure TCommonSoundActions.A_PlayWeaponsound(actor: Pmobj_t);
begin
  A_Playsound(actor);
end;

//==============================================================================
//
// JVAL
// Random sound
// A_RandomSound(sound1, sound2, ...)
//
//==============================================================================
class procedure TCommonSoundActions.A_RandomSound(actor: Pmobj_t);
var
  sidxs: TDNumberList;
  sndidx: integer;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  if actor.state.params.Count = 0 then // Should never happen
    exit;

  sidxs := TDNumberList.Create;
  try
    for i := 0 to actor.state.params.Count - 1 do
    begin
      if actor.state.params.IsComputed[i] then
        sndidx := actor.state.params.IntVal[i]
      else
      begin
        sndidx := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[i]);
        actor.state.params.IntVal[i] := sndidx;
      end;
      sidxs.Add(sndidx);
    end;
    sndidx := TEngineRandomRoutines.N_Random mod sidxs.Count;
    if sidxs[sndidx] > 0 then
      TSoundRoutines.S_StartSound(actor, sidxs[sndidx]);
  finally
    sidxs.Free;
  end;
end;

//==============================================================================
// A_Stop
//
// JVAL
// Set all momentum to zero
//
//==============================================================================
class procedure TCommonMovementActions.A_Stop(actor: Pmobj_t);
begin
  actor.momx := 0;
  actor.momy := 0;
  actor.momz := 0;
end;

//==============================================================================
//
// JVAL
// Change state offset
// A_Jump(propability, offset1, offset2, ....)
//
//==============================================================================
class procedure TCommonJumpActions.A_Jump(actor: Pmobj_t);
var
  propability: integer;
  offset: integer;
  N: TDNumberList;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  propability := actor.state.params.IntVal[0];  // JVAL simple integer values are precalculated

  if TEngineRandomRoutines.N_Random < propability then
  begin
    N := TDNumberList.Create;
    for i := 1 to actor.state.params.Count - 1 do
    begin
      offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[i]);
      N.Add(offset);
    end;
    if N.Count > 0 then
    begin
      offset := N.Numbers[TEngineRandomRoutines.N_Random mod N.Count];
      if @TInfoRoutines.states[offset] <> actor.state then
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
    end;
    N.Free;
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSpawnActionsLocal = class sealed
  public
    class procedure P_CustomMissile(const actor: Pmobj_t; const missiletype: integer;
      const spawnheight: fixed_t; const spawnoffs: fixed_t; const angle: angle_t;
      const aimmode: integer; const pitch: angle_t); static;
  end;

//==============================================================================
//
// P_CustomMissile
//
//==============================================================================
class procedure TCommonSpawnActionsLocal.P_CustomMissile(const actor: Pmobj_t; const missiletype: integer;
  const spawnheight: fixed_t; const spawnoffs: fixed_t; const angle: angle_t;
  const aimmode: integer; const pitch: angle_t);
var
  missile: Pmobj_t;
  ang: angle_t;
  x, y, z: fixed_t;
  vx, vz: fixed_t;
  velocity: TVec3;
  missilespeed: fixed_t;
  owner: Pmobj_t;
  pitchang: angle_t;
begin
  if missiletype < 0 then
    exit;

  if TInfoRoutines.mobjinfo[missiletype].speed < 2048 then
    TInfoRoutines.mobjinfo[missiletype].speed := TInfoRoutines.mobjinfo[missiletype].speed * FRACUNIT;  // JVAL fix me!!!
  if (actor.target <> nil) or (aimmode = 2) then
  begin
    ang := (actor.angle - ANG90) shr ANGLETOFINESHIFT;
    x := TEngineFixedRoutines.FixedMul(spawnoffs, TEngineTableRoutines.finecosine[ang]);
    y := TEngineFixedRoutines.FixedMul(spawnoffs, TEngineTableRoutines.finesine[ang]);
    if aimmode <> 0 then
      z := spawnheight
    else
      z := spawnheight - 32 * FRACUNIT;
    case aimmode of
      1:
        begin
          missile := TMobjBaseRoutines.P_SpawnMissileXYZ(actor.x + x, actor.y + y, actor.z + z, actor, actor.target, missiletype);
        end;
      2:
        begin
          missile := TMobjBaseRoutines.P_SpawnMissileAngleZ(actor, actor.z + z, missiletype, actor.angle, 0, 0);

          // It is not necessary to use the correct angle here.
          // The only important thing is that the horizontal momentum is correct.
          // Therefore use 0 as the missile's angle and simplify the calculations accordingly.
          // The actual momentum vector is set below.
          if missile <> nil then
          begin
            pitchang := pitch shr ANGLETOFINESHIFT;
            vx := TEngineTableRoutines.finecosine[pitchang];
            vz := TEngineTableRoutines.finesine[pitchang];
            missile.momx := TEngineFixedRoutines.FixedMul(vx, missile.info.speed);
            missile.momy := 0;
            missile.momz := TEngineFixedRoutines.FixedMul(vz, missile.info.speed);
          end;
        end;
      else
      begin
        inc(actor.x, x);
        inc(actor.y, y);
        inc(actor.z, z);
        missile := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, missiletype);
        dec(actor.x, x);
        dec(actor.y, y);
        dec(actor.z, z);

      end;
    end;  // case

    if missile <> nil then
    begin
      // Use the actual momentum instead of the missile's Speed property
      // so that this can handle missiles with a high vertical velocity
      // component properly.
      velocity[0] := missile.momx;
      velocity[1] := missile.momy;
      velocity[2] := 0.0;

      missilespeed := round(TVectorMath.Length3(velocity));

      missile.angle := missile.angle + angle;
      ang := missile.angle shr ANGLETOFINESHIFT;
      missile.momx := TEngineFixedRoutines.FixedMul(missilespeed, TEngineTableRoutines.finecosine[ang]);
      missile.momy := TEngineFixedRoutines.FixedMul(missilespeed, TEngineTableRoutines.finesine[ang]);

      // handle projectile shooting projectiles - track the
      // links back to a real owner
      if (actor.flags and MF_MISSILE <> 0) or (aimmode and 4 <> 0) then
      begin
        owner := actor;
        while (owner.flags and MF_MISSILE <> 0) and (owner.target <> nil) do
          owner := owner.target;
         missile.target := owner;
        // automatic handling of seeker missiles
        if actor.flags_ex and missile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
          missile.tracer := actor.tracer;
      end
      else if missile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
      // automatic handling of seeker missiles
        missile.tracer := actor.target;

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
class procedure TCommonSpawnActions.A_CustomMissile(actor: Pmobj_t);
var
  mobj_no: integer;
  spawnheight: fixed_t;
  spawnoffs: fixed_t;
  angle: angle_t;
  aimmode: integer;
  pitch: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_CustomMissile(): Unknown missile %s'#13#10, [actor.state.params.StrVal[0]]);
    exit;
  end;

  spawnheight := actor.state.params.FixedVal[1];
  spawnoffs := actor.state.params.FixedVal[2];
  angle := ANG1 * actor.state.params.IntVal[3];
  aimmode := actor.state.params.IntVal[4] and 3;
  pitch := ANG1 * actor.state.params.IntVal[5];

  TCommonSpawnActionsLocal.P_CustomMissile(actor, mobj_no, spawnheight, spawnoffs, angle, aimmode, pitch);
end;

//==============================================================================
//
// JVAL
// Standard random missile procedure
// A_RandomMissile(type1, type2, type3, ...)
//
//==============================================================================
class procedure TCommonSpawnActions.A_RandomMissile(actor: Pmobj_t);
var
  ridx: integer;
  mobj_no: integer;
  spawnheight: fixed_t;
  spawnoffs: integer;
  angle: angle_t;
  missile: Pmobj_t;
  ang: angle_t;
  x, y, z: fixed_t;
  velocity: TVec3;
  missilespeed: fixed_t;
  owner: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  // Random index
  ridx := TEngineRandomRoutines.N_Random mod actor.state.params.Count;

  if actor.state.params.IsComputed[ridx] then
    mobj_no := actor.state.params.IntVal[ridx]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[ridx]);
    actor.state.params.IntVal[ridx] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_RandomMissile(): Unknown missile %s'#13#10, [actor.state.params.StrVal[ridx]]);
    exit;
  end;

  if TInfoRoutines.mobjinfo[mobj_no].speed < 2048 then
    TInfoRoutines.mobjinfo[mobj_no].speed := TInfoRoutines.mobjinfo[mobj_no].speed * FRACUNIT;  // JVAL fix me!!!
  spawnheight := 0;
  spawnoffs := 0;
  angle := 0;

  if actor.target <> nil then
  begin
    ang := (actor.angle - ANG90) shr ANGLETOFINESHIFT;
    x := spawnoffs * TEngineTableRoutines.finecosine[ang];
    y := spawnoffs * TEngineTableRoutines.finesine[ang];
    z := (spawnheight - 32) * FRACUNIT;
    inc(actor.x, x);
    inc(actor.y, y);
    inc(actor.z, z);
    missile := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, mobj_no);
    dec(actor.x, x);
    dec(actor.y, y);
    dec(actor.z, z);

    if missile <> nil then
    begin
      // Use the actual momentum instead of the missile's Speed property
      // so that this can handle missiles with a high vertical velocity
      // component properly.
      velocity[0] := missile.momx;
      velocity[1] := missile.momy;
      velocity[2] := 0.0;

      missilespeed := round(TVectorMath.Length3(velocity));

      missile.angle := missile.angle + angle;
      ang := missile.angle shr ANGLETOFINESHIFT;
      missile.momx := TEngineFixedRoutines.FixedMul(missilespeed, TEngineTableRoutines.finecosine[ang]);
      missile.momy := TEngineFixedRoutines.FixedMul(missilespeed, TEngineTableRoutines.finesine[ang]);

      owner := actor;
      while (owner.flags and MF_MISSILE <> 0) and (owner.target <> nil) do
        owner := owner.target;
       missile.target := owner;
      // automatic handling of seeker missiles
      if actor.flags_ex and missile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
        missile.tracer := actor.tracer;

    end;
  end;
end;

//==============================================================================
//
// A_SpawnItem(type, distance, zheight, angle)
//
//==============================================================================
class procedure TCommonSpawnActions.A_SpawnItem(actor: Pmobj_t);
var
  mobj_no: integer;
  distance: fixed_t;
  zheight: fixed_t;
  mo: Pmobj_t;
  ang: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_SpawnItem(): Unknown item %s'#13#10, [actor.state.params.StrVal[0]]);
    exit;
  end;

  distance := actor.state.params.FixedVal[1] + actor.radius + TInfoRoutines.mobjinfo[mobj_no].radius;

  zheight := actor.state.params.FixedVal[2];
  ang := ANG1 * actor.state.params.IntVal[3];

  ang := (ang + actor.angle) shr ANGLETOFINESHIFT;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x + TEngineFixedRoutines.FixedMul(distance, TEngineTableRoutines.finecosine[ang]),
                    actor.y + TEngineFixedRoutines.FixedMul(distance, TEngineTableRoutines.finesine[ang]),
                    actor.z{ - actor.floorz }+ zheight, mobj_no);
  if mo <> nil then
    mo.angle := actor.angle;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonGameDependentActionsLocal = class sealed
  public
    class function InitSpawnedItem(const self, mo: Pmobj_t; flags: integer): boolean; static;
    class procedure P_TransferFriendliness(const src, dest: Pmobj_t); static;
    class procedure P_SetMBF21Flags(const m: Pmobj_t; const bits, mbf21bits: integer); static;
    class procedure P_UnSetMBF21Flags(const m: Pmobj_t; const bits, mbf21bits: integer); static;
    class function P_CheckMBF21Flags(const m: Pmobj_t; const bits, mbf21bits: integer): boolean; static;
  end;

//==============================================================================
//
// InitSpawnedItem
//
//==============================================================================
class function TCommonGameDependentActionsLocal.InitSpawnedItem(const self, mo: Pmobj_t; flags: integer): boolean;
const
  MAXLOOP = 64;
var
  originator: Pmobj_t;
  loop: integer;
begin
  if mo = nil then
  begin
    result := false;
    exit;
  end;

  // JVAL: 20211118 - Dropped flag
  if flags and SIXF_DROPPED <> 0 then
{$IFDEF HEXEN}
    mo.flags2 := mo.flags2 or MF2_DROPPED;
{$ELSE}
    mo.flags := mo.flags or MF_DROPPED;
{$ENDIF}

  if flags and SIXF_TRANSFERTRANSLATION <> 0 then
    mo.flags := (mo.flags and not MF_TRANSLATION) or (self.flags and MF_TRANSLATION);

  if flags and SIXF_TRANSFERPOINTERS <> 0 then
  begin
    mo.target := self.target;
    mo.master := self.master; // This will be overridden later if SIXF_SETMASTER is set
    mo.tracer := self.tracer;
  end;

  originator := self;

  if flags and SIXF_ORIGINATOR = 0 then
  begin
    loop := 0;
    while originator <> nil do
    begin
      if originator.flags and MF_MISSILE = 0 then
        break;
      if loop = MAXLOOP then
        break;
      originator := originator.target;
      inc(loop);
    end;
  end;

  if flags and SIXF_TELEFRAG <> 0 then
  begin
    TMapBaseRoutines.P_TeleportMove(mo, mo.x, mo.y);
    // This is needed to ensure consistent behavior.
    // Otherwise it will only spawn if nothing gets telefragged
    flags := flags or SIXF_NOCHECKPOSITION;
  end;

  if TInfoRandomRoutines.Info_IsMonster(mo._type) then
  begin
    if (flags and SIXF_NOCHECKPOSITION = 0) and not TMapBaseRoutines.P_TestMobjLocation(mo) then
    begin
      // The monster is blocked so don't spawn it at all!
      TMobjBaseRoutines.P_RemoveMobj(mo);
      result := false;
      exit;
    end
    else if (originator <> nil) and (flags and SIXF_NOPOINTERS = 0) then
      TCommonGameDependentActions.P_CopyFriendliness(originator, mo);
  end
  else if flags and SIXF_TRANSFERPOINTERS <> 0 then
  begin
    // If this is a missile or something else set the target to the originator
    if originator <> nil then
      mo.target := originator
    else
      mo.target := self;
  end;

  if flags and SIXF_NOPOINTERS <> 0 then
  begin
    //[MC]Intentionally eliminate pointers. Overrides TRANSFERPOINTERS, but is overridden by SETMASTER/TARGET/TRACER.
    mo.target := nil;
    mo.master := nil;
    mo.tracer := nil;
  end;

  if flags and SIXF_SETMASTER <> 0 then
  begin
    // don't let it attack you (optional)!
    mo.master := originator;
  end;

  if flags and SIXF_SETTARGET <> 0 then
  begin
    mo.target := originator;
  end;

  if flags and SIXF_SETTRACER <> 0 then
  begin
    mo.tracer := originator;
  end;

  if flags and SIXF_TRANSFERSCALE <> 0 then
  begin
    mo.scale := self.scale;
  end;

  if flags and SIXF_TRANSFERAMBUSHFLAG <> 0 then
  begin
    mo.flags := (mo.flags and not MF_AMBUSH) or (self.flags and MF_AMBUSH);
  end;

{$IFDEF HEXEN}
  if flags and SIXF_CLEARCALLERTID <> 0 then
  begin
    TMobjRoutines.P_RemoveMobjFromTIDList(self);
    self.tid := 0;
    TMobjRoutines.P_InsertMobjIntoTIDList(self, 0); // ?
  end;
{$ENDIF}

  if flags and SIXF_TRANSFERSPECIAL <> 0 then
  begin
    mo.special := self.special;
    mo.args := self.args;
  end;

  if flags and SIXF_CLEARCALLERSPECIAL <> 0 then
  begin
    self.special := 0;
    FillChar(self.args, SizeOf(self.args), Chr(0));
  end;

  if flags and SIXF_TRANSFERALPHA <> 0 then
  begin
    mo.alpha := self.alpha;
  end;

  if flags and SIXF_TRANSFERRENDERSTYLE <> 0 then
  begin
    mo.RenderStyle := self.RenderStyle;
  end;

  if flags and SIXF_TRANSFERSPRITEFRAME <> 0 then
  begin
    mo.sprite := self.sprite;
    mo.frame := self.frame;
  end;

  if flags and SIXF_ISTARGET <> 0 then
  begin
    self.target := mo;
  end;

  if flags and SIXF_ISMASTER <> 0 then
  begin
    self.master := mo;
  end;

  if flags and SIXF_ISTRACER <> 0 then
  begin
    self.tracer := mo;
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
class procedure TCommonSpawnActions.A_SpawnItemEx(actor: Pmobj_t);
var
  mobj_no: integer;
  x, y: fixed_t;
  xofs, yofs, zofs: fixed_t;
  momx, momy, momz: fixed_t;
  newxmom: fixed_t;
  mo: Pmobj_t;
  ang, pang1: angle_t;
  flags: integer;
  chance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  chance := actor.state.params.IntVal[9];

  if (chance > 0) and (chance < TEngineRandomRoutines.N_Random) then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_SpawnItemEx(): Unknown item %s'#13#10, [actor.state.params.StrVal[0]]);
    exit;
  end;

  // JVAL 20180222 -> IntVal changed to FixedVal
  xofs := actor.state.params.FixedVal[1];
  yofs := actor.state.params.FixedVal[2];
  zofs := actor.state.params.FixedVal[3];
  momx := actor.state.params.FixedVal[4];
  momy := actor.state.params.FixedVal[5];
  momz := actor.state.params.FixedVal[6];
  pang1 := round(actor.state.params.FloatVal[7] * ANG1);
  flags := actor.state.params.IntVal[8];

  if flags and SIXF_ABSOLUTEANGLE = 0 then
    pang1 := pang1 + actor.angle;

  ang := pang1 shr ANGLETOFINESHIFT;

  if flags and SIXF_ABSOLUTEPOSITION <> 0 then
  begin
    x := actor.x + xofs;
    y := actor.y + yofs;
  end
  else
  begin
    // in relative mode negative y values mean 'left' and positive ones mean 'right'
    // This is the inverse orientation of the absolute mode!
    x := actor.x + TEngineFixedRoutines.FixedMul(xofs, TEngineTableRoutines.finecosine[ang]) + TEngineFixedRoutines.FixedMul(yofs, TEngineTableRoutines.finesine[ang]);
    y := actor.y + TEngineFixedRoutines.FixedMul(xofs, TEngineTableRoutines.finesine[ang]) - TEngineFixedRoutines.FixedMul(yofs, TEngineTableRoutines.finecosine[ang]);
  end;

  if flags and SIXF_ABSOLUTEMOMENTUM = 0 then
  begin
    // Same orientation issue here!
    newxmom := TEngineFixedRoutines.FixedMul(momx, TEngineTableRoutines.finecosine[ang]) + TEngineFixedRoutines.FixedMul(momy, TEngineTableRoutines.finesine[ang]);
    momy := TEngineFixedRoutines.FixedMul(momx, TEngineTableRoutines.finesine[ang]) - TEngineFixedRoutines.FixedMul(momy, TEngineTableRoutines.finecosine[ang]);
    momx := newxmom;
  end;

  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, actor.z + zofs, mobj_no);

  if mo <> nil then
  begin
    mo.angle := ang1;
    TCommonGameDependentActionsLocal.InitSpawnedItem(actor, mo, flags);
    if flags and SIXF_MULTIPLYSPEED <> 0 then
    begin
      if mo.info.speed < 64 then
      begin
        mo.momx := momx * mo.info.speed;
        mo.momy := momy * mo.info.speed;
        mo.momz := momz * mo.info.speed;
      end
      else
      begin
        mo.momx := TEngineFixedRoutines.FixedMul(momx, mo.info.speed);
        mo.momy := TEngineFixedRoutines.FixedMul(momy, mo.info.speed);
        mo.momz := TEngineFixedRoutines.FixedMul(momz, mo.info.speed);
      end;
    end
    else
    begin
      mo.momx := momx;
      mo.momy := momy;
      mo.momz := momz;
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
class procedure TCommonSpawnActions.A_SeekerMissile(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  TMobjBaseRoutines.P_SeekerMissile(actor, actor.state.params.IntVal[0] * ANG1, actor.state.params.IntVal[1] * ANG1);
end;

//==============================================================================
//
// A_CStaffMissileSlither
//
//==============================================================================
class procedure TCommonGameDependentActions.A_CStaffMissileSlither(actor: Pmobj_t);
var
  newX, newY: fixed_t;
  weaveXY: integer;
  angle: angle_t;
begin
  weaveXY :=
{$IFDEF HEXEN}actor.special2
{$ELSE}actor.bob
{$ENDIF};
  angle := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  newX := actor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY]);
  newY := actor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY]);
  weaveXY := (weaveXY + 3) and 63;
  newX := newX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY]);
  newY := newY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY]);
  TMapBaseRoutines.P_TryMove(actor, newX, newY);
{$IFDEF HEXEN}actor.special2
{$ELSE}actor.bob
{$ENDIF} := weaveXY;
end;

//==============================================================================
//
// A_SetTranslucent
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetTranslucent(actor: Pmobj_t);
var
  newstyle: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  actor.alpha := actor.state.params.FixedVal[0];

  if actor.alpha <= 0 then
  begin
    actor.renderstyle := mrs_normal;
    actor.flags := actor.flags or MF_SHADOW;
    actor.alpha := 0;
  end
  else if actor.alpha >= FRACUNIT then
  begin
    actor.renderstyle := mrs_normal;
    actor.flags := actor.flags and not MF_SHADOW;
    actor.alpha := FRACUNIT;
  end
  else
  begin
    if actor.renderstyle = mrs_normal then
      actor.renderstyle := mrs_translucent;
  end;

  if actor.state.params.Count = 1 then
    Exit;

  if not actor.state.params.IsComputed[1] then
    actor.state.params.IntVal[1] := Ord(TRendererRenderStyles.R_GetRenderstyleForName(actor.state.params.StrVal[1]));

  newstyle := actor.state.params.IntVal[1];
  if newstyle = Ord(mrs_translucent) then
  begin
    actor.renderstyle := mrs_translucent;
    actor.flags := actor.flags and not MF_SHADOW;
  end
  else if newstyle = Ord(mrs_add) then
  begin
    actor.renderstyle := mrs_add;
    actor.flags := actor.flags and not MF_SHADOW;
  end
  else if newstyle = Ord(mrs_subtract) then
  begin
    actor.renderstyle := mrs_subtract;
    actor.flags := actor.flags and not MF_SHADOW;
  end
  else if newstyle = Ord(mrs_normal) then
  begin
    actor.renderstyle := mrs_normal;
    actor.flags := actor.flags and not MF_SHADOW;
  end;

end;

//==============================================================================
// A_FadeOut
//
// FadeOut(reduce = 10%)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut(actor: Pmobj_t);
var
  reduce: fixed_t;
begin
  reduce := FRACUNIT div 10;

  if actor.state.params <> nil then
    if actor.state.params.Count > 0 then
      reduce := actor.state.params.FixedVal[0];

  if actor.renderstyle = mrs_normal then
  begin
    actor.renderstyle := mrs_translucent;
    actor.alpha := FRACUNIT;
  end;

  actor.alpha := actor.alpha - reduce;
  if actor.alpha <= 0 then
    TMobjBaseRoutines.P_RemoveMobj(actor);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonAppearanceActionsLocal = class sealed
  public
    class procedure Do_FadeOut(actor: Pmobj_t; const reduce: integer); static;
    class procedure Do_FadeIn(actor: Pmobj_t; const incriment: integer); static;
  end;

//==============================================================================
// Do_FadeOut
//
// reduce -> percentage to reduce fading
//
//==============================================================================
class procedure TCommonAppearanceActionsLocal.Do_FadeOut(actor: Pmobj_t; const reduce: integer);
begin
  if actor.renderstyle = mrs_normal then
  begin
    actor.renderstyle := mrs_translucent;
    actor.alpha := FRACUNIT;
  end;

  actor.alpha := actor.alpha - (reduce * FRACUNIT) div 100;
  if actor.alpha <= 0 then
    TMobjBaseRoutines.P_RemoveMobj(actor);
end;

//==============================================================================
//
// A_FadeOut10
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut10(actor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeOut(actor, 10);
end;

//==============================================================================
//
// A_FadeOut20
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut20(actor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeOut(actor, 20);
end;

//==============================================================================
//
// A_FadeOut30
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeOut30(actor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeOut(actor, 30);
end;

//==============================================================================
// A_FadeIn
//
// FadeIn(incriment = 10%)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn(actor: Pmobj_t);
var
  incriment: fixed_t;
begin
  if actor.renderstyle = mrs_normal then
    exit;

  incriment := FRACUNIT div 10;

  if actor.state.params <> nil then
    if actor.state.params.Count > 0 then
      incriment := actor.state.params.FixedVal[0];

  actor.alpha := actor.alpha + incriment;
  if actor.alpha >= FRACUNIT then
  begin
    actor.renderstyle := mrs_normal;
    actor.alpha := FRACUNIT;
  end;
end;

//==============================================================================
// Do_FadeIn
//
// incriment -> percentage to inscrease fading
//
//==============================================================================
class procedure TCommonAppearanceActionsLocal.Do_FadeIn(actor: Pmobj_t; const incriment: integer);
begin
  actor.renderstyle := mrs_translucent;
  actor.alpha := actor.alpha + (incriment * FRACUNIT) div 100;
  if actor.alpha > FRACUNIT then
  begin
    actor.alpha := FRACUNIT;
    actor.renderstyle := mrs_normal
  end;
end;

//==============================================================================
//
// A_FadeIn10
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn10(actor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeIn(actor, 10);
end;

//==============================================================================
//
// A_FadeIn20
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn20(actor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeIn(actor, 20);
end;

//==============================================================================
//
// A_FadeIn30
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeIn30(actor: Pmobj_t);
begin
  TCommonAppearanceActionsLocal.Do_FadeIn(actor, 30);
end;

//==============================================================================
//
// A_MissileAttack(missilename = actor.info.missiletype)
//
//==============================================================================
class procedure TCommonAttackActions.A_MissileAttack(actor: Pmobj_t);
var
  missile: Pmobj_t;
  mobj_no: integer;
begin
  mobj_no := actor.info.missiletype;

  if actor.state.params <> nil then
  begin
    if actor.state.params.IsComputed[0] then
      mobj_no := actor.state.params.IntVal[0]
    else
    begin
      mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
      actor.state.params.IntVal[0] := mobj_no;
    end;
    if mobj_no = -1 then
    begin
      I_Warning('A_MissileAttack(): Unknown missile %s'#13#10, [actor.state.params.StrVal[0]]);
      exit;
    end;
  end
  else if mobj_no <= 0 then
  begin
    I_Warning('A_MissileAttack(): Unknown missile'#13#10);
    exit;
  end;

  if TInfoRoutines.mobjinfo[mobj_no].speed < 256 then
    TInfoRoutines.mobjinfo[mobj_no].speed := TInfoRoutines.mobjinfo[mobj_no].speed * FRACUNIT;  // JVAL fix me!!!

  missile := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, mobj_no);

  if missile <> nil then
  begin
    if missile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
      missile.tracer := actor.target;
  end;

end;

//==============================================================================
//
// A_AdjustSideSpot(sideoffset: float)
//
//==============================================================================
class procedure TCommonMovementActions.A_AdjustSideSpot(actor: Pmobj_t);
var
  offs: fixed_t;
  ang: angle_t;
  x, y: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  offs := actor.state.params.Fixedval[0];

  ang := actor.angle shr ANGLETOFINESHIFT;

  x := TEngineFixedRoutines.FixedMul(offs, TEngineTableRoutines.finecosine[ang]);
  y := TEngineFixedRoutines.FixedMul(offs, TEngineTableRoutines.finesine[ang]);

  actor.x := actor.x + x;
  actor.y := actor.y + y;
end;

//==============================================================================
//
// JVAL
// A_ThrustZ(momz: float)
// Changes z momentum
//
//==============================================================================
class procedure TCommonMovementActions.A_ThrustZ(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.momz := actor.momz + actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// JVAL
// A_ThrustXY(mom: float; ang: angle)
// Changes x, y momentum
//
//==============================================================================
class procedure TCommonMovementActions.A_ThrustXY(actor: Pmobj_t);
var
  ang: angle_t;
  thrust: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  thrust := actor.state.params.FixedVal[0];

  ang := actor.angle + round(actor.state.params.FloatVal[1] * ANG1);
  ang := ang shr ANGLETOFINESHIFT;

  actor.momx := actor.momx + TEngineFixedRoutines.FixedMul(thrust, TEngineTableRoutines.finecosine[ang]);
  actor.momy := actor.momy + TEngineFixedRoutines.FixedMul(thrust, TEngineTableRoutines.finesine[ang]);
end;

//==============================================================================
//
// JVAL
// A_Turn(angle: float)
// Changes the actor's angle
//
//==============================================================================
class procedure TCommonMovementActions.A_Turn(actor: Pmobj_t);
var
  ang: angle_t;
begin
  // JVAL: 20210109 - DEHEXTRA support
  if actor.state.params = nil then
  begin
    actor.angle := actor.angle + actor.state.misc1 * ANG1;
    exit;
  end;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  ang := round(actor.state.params.FloatVal[0] * ANG1);
  actor.angle := actor.angle + ang;
end;

//==============================================================================
//
// JVAL
// A_JumpIfCloser(distancetotarget: float, offset: integer)
// Jump conditionally to another state if distance to target is closer to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfCloser(actor: Pmobj_t);
var
  dist: fixed_t;
  target: Pmobj_t;
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.player = nil then
    target := actor.target
  else
  begin
    // Does the player aim at something that can be shot?
    TCommonAttackActions.P_BulletSlope(actor);
    target := TMapAim.LineTarget;
  end;

  // No target - no jump
  if target = nil then
    exit;

  dist := actor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y) < dist then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// JVAL
// A_JumpIfHealthLower(health: integer; offset: integer)
// Jump conditionally to another state if health is lower to first parameter
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfHealthLower(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  if actor.health < actor.state.params.IntVal[0] then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_ScreamAndUnblock
//
//==============================================================================
class procedure TCommonDamageActions.A_ScreamAndUnblock(actor: Pmobj_t);
begin
  TMonsterBaseActions.A_Scream(actor);
{$IFDEF HERETIC}
  THereticMonsterActions.A_NoBlocking(actor);
{$ELSE}
  TExtraRoutines.A_NoBlocking(actor);
{$ENDIF}
end;

//==============================================================================
//
// A_Missile
//
//==============================================================================
class procedure TCommonStateBitActions.A_Missile(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_MISSILE;
end;

//==============================================================================
//
// A_NoMissile
//
//==============================================================================
class procedure TCommonStateBitActions.A_NoMissile(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_MISSILE;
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
    class procedure P_RandomChaseDir(actor: Pmobj_t); static;
  end;

//==============================================================================
//
// P_RandomChaseDir
//
//==============================================================================
class procedure TCommonMovementActionsLocal.P_RandomChaseDir(actor: Pmobj_t);
var
  turndir, tdir: integer;
  olddir: integer;
  turnaround: dirtype_t;
begin
  olddir := actor.movedir;
  turnaround := opposite[olddir];

  // If the actor elects to continue in its current direction, let it do
  // so unless the way is blocked. Then it must turn.
  if TEngineRandomRoutines.N_Random < 150 then
  begin
    if TEnemyBaseRoutines.P_TryWalk(actor) then
      exit;
  end;

  turndir := 1 - 2 * (TEngineRandomRoutines.N_Random and 1);

  if olddir = Ord(DI_NODIR) then
    olddir := TEngineRandomRoutines.N_Random and 7;

  tdir := (Ord(olddir) + turndir) and 7;
  while tdir <> olddir do
  begin
    if tdir <> Ord(turnaround) then
    begin
      actor.movedir := tdir;
      if TEnemyBaseRoutines.P_TryWalk(actor) then
        exit;
    end;
    tdir := (tdir + turndir) and 7;
  end;

  if turnaround <> DI_NODIR then
  begin
    actor.movedir := Ord(turnaround);
    if TEnemyBaseRoutines.P_TryWalk(actor) then
    begin
      actor.movecount := TEngineRandomRoutines.N_Random and 15;
      exit;
    end;
  end;

  actor.movedir := Ord(DI_NODIR);  // cannot move
end;

//==============================================================================
//
// A_Wander
//
//==============================================================================
class procedure TCommonMovementActions.A_Wander(actor: Pmobj_t);
var
  delta: integer;
begin
  // modify target threshold
  if actor.threshold <> 0 then
    actor.threshold := actor.threshold - 1;

  // turn towards movement direction if not there yet
  if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);

    if delta > 0 then
      actor.angle := actor.angle - ANG45
    else if delta < 0 then
      actor.angle := actor.angle + ANG45;
  end;

  dec(actor.movecount);
  if (actor.movecount < 0) or TEnemyBaseRoutines.P_Move(actor) then
  begin
    TCommonMovementActionsLocal.P_RandomChaseDir(actor);
    actor.movecount := actor.movecount + 5;
  end;
end;

//==============================================================================
//
// A_GhostOn
//
//==============================================================================
class procedure TCommonAppearanceActions.A_GhostOn(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SHADOW;
end;

//==============================================================================
//
// A_GhostOff
//
//==============================================================================
class procedure TCommonAppearanceActions.A_GhostOff(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SHADOW;
end;

//==============================================================================
//
// A_Turn5
//
//==============================================================================
class procedure TCommonMovementActions.A_Turn5(actor: Pmobj_t);
var
  ang: angle_t;
begin
  ang := 5 * ANG1;
  actor.angle := actor.angle + ang;
end;

//==============================================================================
//
// A_Turn10
//
//==============================================================================
class procedure TCommonMovementActions.A_Turn10(actor: Pmobj_t);
var
  ang: angle_t;
begin
  ang := 10 * ANG1;
  actor.angle := actor.angle + ang;
end;

//==============================================================================
// A_Blocking
//
// JVAL
// Set blocking flag
//
//==============================================================================
class procedure TCommonStateBitActions.A_Blocking(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SOLID;
end;

//==============================================================================
//
// A_DoNotRunScripts
//
//==============================================================================
class procedure TCommonStateBitActions.A_DoNotRunScripts(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_DONTRUNSCRIPTS;
end;

//==============================================================================
//
// A_DoRunScripts
//
//==============================================================================
class procedure TCommonStateBitActions.A_DoRunScripts(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_DONTRUNSCRIPTS;
end;

//==============================================================================
//
// A_SetDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetDropItem(actor: Pmobj_t);
var
  mobj_no: integer;
begin
  if not P_CheckStateParams(actor, 1) then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_SetDropItem(): Unknown item %s'#13#10, [actor.state.params.StrVal[0]]);
    exit;
  end;

  actor.dropitem := mobj_no;
  actor.flags2_ex := actor.flags2_ex or MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// A_SetDefaultDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetDefaultDropItem(actor: Pmobj_t);
begin
  actor.dropitem := 0;
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// A_TargetDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_TargetDropItem(actor: Pmobj_t);
var
  mobj_no: integer;
begin
  if not P_CheckStateParams(actor, 1) then
    exit;

  if actor.target = nil then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_TargetDropItem(): Unknown item %s'#13#10, [actor.state.params.StrVal[0]]);
    exit;
  end;

  actor.target.dropitem := mobj_no;
  actor.target.flags2_ex := actor.target.flags2_ex or MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// A_DefaultTargetDropItem
//
//==============================================================================
class procedure TCommonStateParamActions.A_DefaultTargetDropItem(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  actor.target.dropitem := 0;
  actor.target.flags2_ex := actor.target.flags2_ex and not MF2_EX_CUSTOMDROPITEM;
end;

//==============================================================================
//
// P_ActorTarget
//
//==============================================================================
class function TCommonStateParamActions.P_ActorTarget(const actor: Pmobj_t): Pmobj_t;
begin
  if actor = nil then
  begin
    result := nil;
    exit;
  end;

  if actor.player = nil then
    result := actor.target
  else
  begin
    // Does the player aim at something that can be shot?
    TCommonAttackActions.P_BulletSlope(actor);
    result := TMapAim.LineTarget;
  end;
end;

//==============================================================================
//
// A_GlobalEarthQuake (tics: integer);
//
//==============================================================================
class procedure TCommonSearchActions.A_GlobalEarthQuake(actor: Pmobj_t);
var
  qtics: integer;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  qtics := actor.state.params.IntVal[0] * FRACUNIT;
  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
    begin
      TGameSession.Players[i].quaketics := qtics;
      TGameSession.Players[i].quakeintensity := FRACUNIT;
    end;
end;

// A_SetMapStr(var: string; value1: string; [value2: string],...)
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMapStr(actor: Pmobj_t);
var
  s: string;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  s := '';
  for i := 1 to actor.state.params.Count - 1 do
  begin
    s := s + actor.state.params.StrVal[i];
    if i < actor.state.params.Count - 1 then
      s := s + ' ';
  end;

  TScriptGlobalImports.PS_SetMapStr(actor.state.params.StrVal[0], s);
end;

// A_SetWorldStr(var: string; value1: string; [value2: string],...)
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetWorldStr(actor: Pmobj_t);
var
  s: string;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  s := '';
  for i := 1 to actor.state.params.Count - 1 do
  begin
    s := s + actor.state.params.StrVal[i];
    if i < actor.state.params.Count - 1 then
      s := s + ' ';
  end;

  TScriptGlobalImports.PS_SetWorldStr(actor.state.params.StrVal[0], s);
end;

// A_SetMapInt(var: string; value: integer);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMapInt(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TScriptGlobalImports.PS_SetMapInt(actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
end;

// A_SetWorldInt(var: string; value: integer);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetWorldInt(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TScriptGlobalImports.PS_SetWorldInt(actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
end;

// A_SetMapFloat(var: string; value: float);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetMapFloat(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TScriptGlobalImports.PS_SetMapFloat(actor.state.params.StrVal[0], actor.state.params.FloatVal[1]);
end;

// A_SetWorldFloat(var: string; value: float);
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetWorldFloat(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TScriptGlobalImports.PS_SetWorldFloat(actor.state.params.StrVal[0], actor.state.params.FloatVal[1]);
end;

//==============================================================================
//
// A_RandomGoto(state1, state2, ....)
//
//==============================================================================
class procedure TCommonJumpActions.A_RandomGoto(actor: Pmobj_t);
var
  newstate: integer;
  idx: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  idx := TEngineRandomRoutines.N_Random mod actor.state.params.Count;

  if not actor.state.params.IsComputed[idx] then
  begin
    newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[idx]);
    actor.state.params.IntVal[idx] := newstate;
  end
  else
    newstate := actor.state.params.IntVal[idx];

  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonDamageActionsLocal = class sealed
  public
    class procedure P_SetHealth(const mo: Pmobj_t; const h: integer); static;
    class procedure P_DoDamage(const mo: Pmobj_t; const damage: integer); static;
    class function P_DoRemoveThing(const mo: Pmobj_t; const flags: integer): boolean; static;
    class function PIT_HealCheck(thing: Pmobj_t): boolean; static;
  end;

//==============================================================================
//
// P_SetHealth
//
//==============================================================================
class procedure TCommonDamageActionsLocal.P_SetHealth(const mo: Pmobj_t; const h: integer);
var
  p: Pplayer_t;
begin
  if mo.health <= 0 then
    exit;

  if h <= 0 then
  begin
    TInteractionRoutines.P_DamageMobj(mo, nil, nil, 10000);
    exit;
  end;

  mo.health := h;
  p := mo.player;
  if p <> nil then
    p.health := h;
end;

//==============================================================================
//
// A_ResetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_ResetHealth(actor: Pmobj_t);
begin
  TCommonDamageActionsLocal.P_SetHealth(actor, actor.info.spawnhealth);
end;

//==============================================================================
//
// A_SetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_SetHealth(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  TCommonDamageActionsLocal.P_SetHealth(actor, actor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_ResetTargetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_ResetTargetHealth(actor: Pmobj_t);
begin
  if actor.target <> nil then
    TCommonDamageActionsLocal.P_SetHealth(actor.target, actor.target.info.spawnhealth);
end;

//==============================================================================
//
// A_SetTargetHealth
//
//==============================================================================
class procedure TCommonDamageActions.A_SetTargetHealth(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  TCommonDamageActionsLocal.P_SetHealth(actor.target, actor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_Recoil
//
//==============================================================================
class procedure TCommonMovementActions.A_Recoil(actor: Pmobj_t);
var
  xymom: fixed_t;
  angle: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  xymom := actor.state.params.FixedVal[0];

  angle := (actor.angle + ANG180) shr ANGLETOFINESHIFT;
  actor.momx := actor.momx + TEngineFixedRoutines.FixedMul(xymom, TEngineTableRoutines.finecosine[angle]);
  actor.momy := actor.momy + TEngineFixedRoutines.FixedMul(xymom, TEngineTableRoutines.finesine[angle]);
end;

//==============================================================================
//
// A_SetSolid
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetSolid(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SOLID;
end;

//==============================================================================
//
// A_UnSetSolid
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetSolid(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SOLID;
end;

//==============================================================================
//
// A_SetFloat
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFloat(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_FLOAT;
end;

//==============================================================================
//
// A_UnSetFloat
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetFloat(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not (MF_FLOAT or MF_INFLOAT);
end;

//==============================================================================
//
// A_ScaleVelocity(scale: float)
// zDoom compatibility
//
//==============================================================================
class procedure TCommonMovementActions.A_ScaleVelocity(actor: Pmobj_t);
var
  scale: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  scale := actor.state.params.FixedVal[0];

  actor.momx := TEngineFixedRoutines.FixedMul(actor.momx, scale);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.momy, scale);
  actor.momz := TEngineFixedRoutines.FixedMul(actor.momz, scale);
end;

//==============================================================================
//
// A_ChangeVelocity(velx, vely, velz: float; flags: integer)
// zDoom compatibility
//
//==============================================================================
class procedure TCommonMovementActions.A_ChangeVelocity(actor: Pmobj_t);
var
  vx, vy, vz: fixed_t;
  vx1, vy1: fixed_t;
  an: angle_t;
  sina, cosa: fixed_t;
  flags: integer;
  stmp: string;
  sc: TScriptScanner;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  vx := actor.state.params.FixedVal[0];
  vy := actor.state.params.FixedVal[1];
  vz := actor.state.params.FixedVal[2];

  if not actor.state.params.IsComputed[3] then
  begin
    stmp := actor.state.params.StrVal[3];
    for i := 1 to Length(stmp) do
      if stmp[i] = '|' then
        stmp[i] := ' ';
    flags := 0;
    sc := TScriptScanner.Create(stmp, TEngineScannerLog.Create);
    while sc.GetString do
      flags := flags or (TTokenList.SC_EvalueateIntToken(sc.AsString, ['CVF_RELATIVE', 'CVF_REPLACE']) + 1);
    sc.Free;
    actor.state.params.IntVal[3] := flags;
  end
  else
    flags := actor.state.params.IntVal[3];

  if flags and 1 <> 0 then
  begin
    an := actor.angle shr ANGLETOFINESHIFT;
    sina := TEngineTableRoutines.finesine[an];
    cosa := TEngineTableRoutines.finecosine[an];
    vx1 := vx;
    vy1 := vy;
    vx := TEngineFixedRoutines.FixedMul(vx1, cosa) - TEngineFixedRoutines.FixedMul(vy1, sina);
    vy := TEngineFixedRoutines.FixedMul(vx1, sina) + TEngineFixedRoutines.FixedMul(vy1, cosa);
  end;

  if flags and 2 <> 0 then
  begin
    actor.momx := vx;
    actor.momy := vy;
    actor.momz := vz;
  end
  else
  begin
    actor.momx := actor.momx + vx;
    actor.momy := actor.momy + vy;
    actor.momz := actor.momz + vz;
  end;
end;

//==============================================================================
//
// A_SetPushFactor
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetPushFactor(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.pushfactor := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetScale
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetScale(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.scale := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetGravity
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetGravity(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.gravity := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetFloorBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFloorBounce(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex or MF3_EX_FLOORBOUNCE;
end;

//==============================================================================
//
// A_UnSetFloorBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetFloorBounce(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex and not MF3_EX_FLOORBOUNCE;
end;

//==============================================================================
//
// A_SetCeilingBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetCeilingBounce(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex or MF3_EX_CEILINGBOUNCE;
end;

//==============================================================================
//
// A_UnSetCeilingBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetCeilingBounce(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex and not MF3_EX_CEILINGBOUNCE;
end;

//==============================================================================
//
// A_SetWallBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetWallBounce(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex or MF3_EX_WALLBOUNCE;
end;

//==============================================================================
//
// A_UnSetWallBounce
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetWallBounce(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex and not MF3_EX_WALLBOUNCE;
end;

//==============================================================================
//
// A_GlowLight
//
//==============================================================================
class procedure TCommonAppearanceActions.A_GlowLight(actor: Pmobj_t);
const
  ACL_NONE = 0;
  ACL_WHITE = 1;
  ACL_RED = 2;
  ACL_GREEN = 3;
  ACL_BLUE = 4;
  ACL_YELLOW = 5;
var
  scolor: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    scolor := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(actor.state.params.StrVal[0]));
    if scolor = 'WHITE' then
      actor.state.params.IntVal[0] := ACL_WHITE
    else if scolor = 'RED' then
      actor.state.params.IntVal[0] := ACL_RED
    else if scolor = 'GREEN' then
      actor.state.params.IntVal[0] := ACL_GREEN
    else if scolor = 'BLUE' then
      actor.state.params.IntVal[0] := ACL_BLUE
    else if scolor = 'YELLOW' then
      actor.state.params.IntVal[0] := ACL_YELLOW
    else
      actor.state.params.IntVal[0] := ACL_NONE;
  end;

  actor.flags_ex := actor.flags_ex and not MF_EX_LIGHT;
  case actor.state.params.IntVal[0] of
    ACL_WHITE: actor.flags_ex := actor.flags_ex or MF_EX_WHITELIGHT;
    ACL_RED: actor.flags_ex := actor.flags_ex or MF_EX_REDLIGHT;
    ACL_GREEN: actor.flags_ex := actor.flags_ex or MF_EX_GREENLIGHT;
    ACL_BLUE: actor.flags_ex := actor.flags_ex or MF_EX_BLUELIGHT;
    ACL_YELLOW: actor.flags_ex := actor.flags_ex or MF_EX_YELLOWLIGHT;
  end;
end;

//==============================================================================
//
// P_TicsFromState
//
//==============================================================================
class function TCommonStateParamActions.P_TicsFromState(const st: Pstate_t): integer;
begin
  if st.flags_ex and MF_EX_STATE_RANDOM_SELECT <> 0 then
  begin
    if TEngineRandomRoutines.P_Random < 128 then
      result := st.tics
    else
      result := st.tics2;
  end
  else if st.flags_ex and MF_EX_STATE_RANDOM_RANGE <> 0 then
  begin
    if st.tics2 > st.tics then
      result := st.tics + TEngineRandomRoutines.P_Random mod (st.tics2 - st.tics + 1)
    else if st.tics2 < st.tics then
      result := st.tics + TEngineRandomRoutines.P_Random mod (st.tics - st.tics2 + 1)
    else
      result := st.tics;
  end
  else
    result := st.tics;
end;

const
  DEFTRACEANGLE = 15 * ANG1;

//==============================================================================
//
// A_TraceNearestPlayer(pct: integer, [maxturn: angle])
// pct -> propability
//
//==============================================================================
class procedure TCommonMovementActions.A_TraceNearestPlayer(actor: Pmobj_t);
var
  pct: integer;
  exact: angle_t;
  dist: fixed_t;
  slope: fixed_t;
  dest: Pmobj_t;
  i: integer;
  nearest: integer;
  mindist: integer;
  maxturn: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  pct := actor.state.params.IntVal[0];
  if pct < TEngineRandomRoutines.P_Random then
    exit;

  dest := nil;
  nearest := MAXINT;

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      if TGameSession.Players[i].mo <> nil then
        if TGameSession.Players[i].mo.health >= 0 then
        begin
          mindist := TMapUtilRoutines.P_AproxDistance(TGameSession.Players[i].mo.x - actor.x, TGameSession.Players[i].mo.y - actor.y);
          if mindist < nearest then
          begin
            nearest := mindist;
            dest := TGameSession.Players[i].mo;
          end;
        end;

  if dest = nil then
    exit;

  // change angle
  exact := TRendererMain.R_PointToAngle2(actor.x, actor.y, dest.x, dest.y);

  if actor.state.params.Count >= 2 then
    maxturn := actor.state.params.IntVal[1] * ANG1
  else
    maxturn := DEFTRACEANGLE;

  if exact <> actor.angle then
  begin
    if exact - actor.angle > ANG180 then
    begin
      actor.angle := actor.angle - maxturn;
      if exact - actor.angle < ANG180 then
        actor.angle := exact;
    end
    else
    begin
      actor.angle := actor.angle + maxturn;
      if exact - actor.angle > ANG180 then
        actor.angle := exact;
    end;
  end;

{$IFDEF FPC}
  exact := TDelphiRoutines._SHRW(actor.angle, ANGLETOFINESHIFT);
{$ELSE}
  exact := actor.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  actor.momx := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finecosine[exact]);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finesine[exact]);

  // change slope
  dist := TMapUtilRoutines.P_AproxDistance(dest.x - actor.x, dest.y - actor.y);

  dist := dist div actor.info.speed;

  if dist < 1 then
    dist := 1;
  slope := (dest.z + 40 * FRACUNIT - actor.z) div dist;

  if slope < actor.momz then
    actor.momz := actor.momz - FRACUNIT div 8
  else
    actor.momz := actor.momz + FRACUNIT div 8;
end;

//==============================================================================
//
// A_ChangeFlag
//
//==============================================================================
class procedure TCommonGameDependentActions.A_ChangeFlag(actor: Pmobj_t);
var
  sflag: string;
  change: boolean;
  flg: Cardinal;
  idx: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  sflag := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);
  change := actor.state.params.BoolVal[1];

  idx := TDehMainRoutines.mobj_flags.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags.IndexOf('MF_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags := actor.flags or flg
    else
      actor.flags := actor.flags and not flg;
    exit;
  end;

{$IFDEF HERETIC_OR_HEXEN}
  idx := TDehMainRoutines.mobj_flags2.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags2.IndexOf('MF2_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags2 := actor.flags2 or flg
    else
      actor.flags2 := actor.flags2 and not flg;
    exit;
  end;
{$ENDIF}

  idx := TDehMainRoutines.mobj_flags_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags_ex.IndexOf('MF_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags_ex := actor.flags_ex or flg
    else
      actor.flags_ex := actor.flags_ex and not flg;
    exit;
  end;

  idx := TDehMainRoutines.mobj_flags2_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags2_ex.IndexOf('MF2_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags2_ex := actor.flags2_ex or flg
    else
      actor.flags2_ex := actor.flags2_ex and not flg;
    exit;
  end;

  idx := TDehMainRoutines.mobj_flags3_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags3_ex.IndexOf('MF3_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags3_ex := actor.flags3_ex or flg
    else
      actor.flags3_ex := actor.flags3_ex and not flg;
    exit;
  end;

  idx := TDehMainRoutines.mobj_flags4_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags4_ex.IndexOf('MF4_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags4_ex := actor.flags4_ex or flg
    else
      actor.flags4_ex := actor.flags4_ex and not flg;
    exit;
  end;

  idx := TDehMainRoutines.mobj_flags5_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags5_ex.IndexOf('MF5_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags5_ex := actor.flags5_ex or flg
    else
      actor.flags5_ex := actor.flags5_ex and not flg;
    exit;
  end;

  idx := TDehMainRoutines.mobj_flags6_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags6_ex.IndexOf('MF6_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    if change then
      actor.flags6_ex := actor.flags6_ex or flg
    else
      actor.flags6_ex := actor.flags6_ex and not flg;
    exit;
  end;
end;

//==============================================================================
//
// A_CheckFloor
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckFloor(actor: Pmobj_t);
var
  offset: integer;
begin
  if actor.z <= actor.floorz then
  begin
    offset := actor.info.deathstate;

    if actor.state.params <> nil then
      if actor.state.params.Count > 0 then
        offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[0]);

    if offset = actor.info.deathstate then
      TExtraRoutines.A_Gravity(actor); // JVAL SOS

    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_CheckCeiling
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckCeiling(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if actor.z >= actor.ceilingz then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[0]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_StopSound
//
//==============================================================================
class procedure TCommonSoundActions.A_StopSound(actor: Pmobj_t);
begin
  TSoundRoutines.S_StopSound(actor);
end;

//==============================================================================
//
// A_JumpIfTargetOutsideMeleeRange
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetOutsideMeleeRange(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if not TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[0]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfTargetInsideMeleeRange
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTargetInsideMeleeRange(actor: Pmobj_t);
var
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[0]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_JumpIfTracerCloser(distancetotarget: float, offset: integer)
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfTracerCloser(actor: Pmobj_t);
var
  dist: fixed_t;
  offset: integer;
begin
  if TDehMainRoutines.ismbf21 then
  begin
    A_JumpIfTracerCloserMBF21(actor);
    exit;
  end;

  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  // No tracer - no jump
  if actor.tracer = nil then
    exit;

  dist := actor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(actor.x - actor.tracer.x, actor.y - actor.tracer.y) < dist then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_SetMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetMass(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.mass := actor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetTargetMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetTargetMass(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if actor.target = nil then
    exit;

  actor.target.mass := actor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetTracerMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetTracerMass(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if actor.tracer = nil then
    exit;

  actor.tracer.mass := actor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetMasterMass(mass: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetMasterMass(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if actor.master = nil then
    exit;

  actor.master.mass := actor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_CheckSight(offset: integer)
// Jumps to offset if no player can see this actor
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckSight(actor: Pmobj_t);
var
  i: integer;
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      if TGameSession.Players[i].mo <> actor then
        if TSightRoutines.P_CheckSight(TGameSession.Players[i].mo, actor) then
          exit;

  offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[0]);
  if @TInfoRoutines.states[offset] <> actor.state then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
end;

//==============================================================================
//
// A_CheckSightOrRange(distance: float; offset: integer; [twodi: boolean=false])
// Jumps to offset if no player can see this actor or out of player range
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckSightOrRange(actor: Pmobj_t);
var
  i: integer;
  offset: integer;
  distance: fixed64_t;
  range: fixed64_t;
  twodi: boolean;
  dx, dy, dz: fixed64_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  distance := actor.state.params.FixedVal[0];
  distance := TEngineFixedRoutines.FixedMul64(distance, distance);
  twodi := actor.state.params.BoolVal[2];

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      if TGameSession.Players[i].mo <> actor then
      begin
        dx := TGameSession.Players[i].mo.x - actor.x;
        dy := TGameSession.Players[i].mo.y - actor.y;
        if twodi then
        begin
          dz := TGameSession.Players[i].mo.z - actor.z;
          range := TEngineFixedRoutines.FixedMul64(dx, dx) + TEngineFixedRoutines.FixedMul64(dy, dy) + TEngineFixedRoutines.FixedMul64(dz, dz);
        end
        else
          range := TEngineFixedRoutines.FixedMul64(dx, dx) + TEngineFixedRoutines.FixedMul64(dy, dy);
        if distance <= range then
          exit;
      end;

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      if TGameSession.Players[i].mo <> actor then
        if TSightRoutines.P_CheckSight(TGameSession.Players[i].mo, actor) then
          exit;

  offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
  if @TInfoRoutines.states[offset] <> actor.state then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
end;

//==============================================================================
//
// A_CheckRange(distance: float; offset: integer; [twodi: boolean=false])
// Jumps to offset if out of player range
//
//==============================================================================
class procedure TCommonSearchActions.A_CheckRange(actor: Pmobj_t);
var
  i: integer;
  offset: integer;
  distance: fixed64_t;
  range: fixed64_t;
  twodi: boolean;
  dx, dy, dz: fixed64_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  distance := actor.state.params.FixedVal[0];
  distance := TEngineFixedRoutines.FixedMul64(distance, distance);
  twodi := actor.state.params.BoolVal[2];

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      if TGameSession.Players[i].mo <> actor then
      begin
        dx := TGameSession.Players[i].mo.x - actor.x;
        dy := TGameSession.Players[i].mo.y - actor.y;
        if twodi then
        begin
          dz := TGameSession.Players[i].mo.z - actor.z;
          range := TEngineFixedRoutines.FixedMul64(dx, dx) + TEngineFixedRoutines.FixedMul64(dy, dy) + TEngineFixedRoutines.FixedMul64(dz, dz);
        end
        else
          range := TEngineFixedRoutines.FixedMul64(dx, dx) + TEngineFixedRoutines.FixedMul64(dy, dy);
        if distance <= range then
          exit;
      end;

  offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
  if @TInfoRoutines.states[offset] <> actor.state then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
end;

//==============================================================================
//
// A_CountdownArg(arg: integer; offset: integer);
//
//==============================================================================
class procedure TCommonStateParamActions.A_CountdownArg(actor: Pmobj_t);
var
  arg: integer;
  sarg: string;
  offset: integer;
begin
  if not P_CheckStateParams(actor, 2) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    sarg := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);
    if sarg = 'C_ARG1' then
      actor.state.params.IntVal[0] := 0
    else if sarg = 'C_ARG2' then
      actor.state.params.IntVal[0] := 1
    else if sarg = 'C_ARG3' then
      actor.state.params.IntVal[0] := 2
    else if sarg = 'C_ARG4' then
      actor.state.params.IntVal[0] := 3
    else if sarg = 'C_ARG5' then
      actor.state.params.IntVal[0] := 4;
  end;

  arg := actor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(arg, 0, 4) then
    exit;

  if actor.args[arg] = 0 then
    Exit;

  Dec(actor.args[arg]);
  if actor.args[arg] = 0 then
  begin
    if actor.state.params.Count = 1 then
      offset := -1
    else
      offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
    if offset = -1 then
    begin
      if actor.flags and MF_MISSILE <> 0 then
      begin
        TMobjBaseRoutines.P_ExplodeMissile(actor);
        Exit;
      end
      else if actor.flags and MF_SHOOTABLE <> 0 then
      begin
        TInteractionRoutines.P_DamageMobj(actor, nil, nil, 10000);
        Exit;
      end
      else
      begin
        offset := actor.info.deathstate;
        if offset < 0 then
          offset := Ord(S_NULL);
      end;
    end;
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_SetArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetArg(actor: Pmobj_t);
var
  arg: integer;
  sarg: string;
begin
  if not P_CheckStateParams(actor, 2) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    sarg := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);
    if sarg = 'C_ARG1' then
      actor.state.params.IntVal[0] := 0
    else if sarg = 'C_ARG2' then
      actor.state.params.IntVal[0] := 1
    else if sarg = 'C_ARG3' then
      actor.state.params.IntVal[0] := 2
    else if sarg = 'C_ARG4' then
      actor.state.params.IntVal[0] := 3
    else if sarg = 'C_ARG5' then
      actor.state.params.IntVal[0] := 4;
  end;

  arg := actor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(arg, 0, 4) then
    exit;

  actor.args[arg] := actor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetMasterArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetMasterArg(actor: Pmobj_t);
var
  arg: integer;
  sarg: string;
begin
  if actor.master = nil then
    exit;
  if not P_CheckStateParams(actor, 2) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    sarg := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);
    if sarg = 'C_ARG1' then
      actor.state.params.IntVal[0] := 0
    else if sarg = 'C_ARG2' then
      actor.state.params.IntVal[0] := 1
    else if sarg = 'C_ARG3' then
      actor.state.params.IntVal[0] := 2
    else if sarg = 'C_ARG4' then
      actor.state.params.IntVal[0] := 3
    else if sarg = 'C_ARG5' then
      actor.state.params.IntVal[0] := 4;
  end;

  arg := actor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(arg, 0, 4) then
    exit;

  actor.master.args[arg] := actor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetTargetArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetTargetArg(actor: Pmobj_t);
var
  arg: integer;
  sarg: string;
begin
  if actor.target = nil then
    exit;
  if not P_CheckStateParams(actor, 2) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    sarg := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);
    if sarg = 'C_ARG1' then
      actor.state.params.IntVal[0] := 0
    else if sarg = 'C_ARG2' then
      actor.state.params.IntVal[0] := 1
    else if sarg = 'C_ARG3' then
      actor.state.params.IntVal[0] := 2
    else if sarg = 'C_ARG4' then
      actor.state.params.IntVal[0] := 3
    else if sarg = 'C_ARG5' then
      actor.state.params.IntVal[0] := 4;
  end;

  arg := actor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(arg, 0, 4) then
    exit;

  actor.target.args[arg] := actor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetTracerArg(arg: integer; value: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetTracerArg(actor: Pmobj_t);
var
  arg: integer;
  sarg: string;
begin
  if actor.tracer = nil then
    exit;
  if not P_CheckStateParams(actor, 2) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    sarg := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);
    if sarg = 'C_ARG1' then
      actor.state.params.IntVal[0] := 0
    else if sarg = 'C_ARG2' then
      actor.state.params.IntVal[0] := 1
    else if sarg = 'C_ARG3' then
      actor.state.params.IntVal[0] := 2
    else if sarg = 'C_ARG4' then
      actor.state.params.IntVal[0] := 3
    else if sarg = 'C_ARG5' then
      actor.state.params.IntVal[0] := 4;
  end;

  arg := actor.state.params.IntVal[0];
  if not TDelphiRoutines.IsIntegerInRange(arg, 0, 4) then
    exit;

  actor.tracer.args[arg] := actor.state.params.IntVal[1];
end;

//==============================================================================
//
// A_SetSpecial(special: integer; [arg1, arg2, arg3, arg4, arg5: integer]);
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetSpecial(actor: Pmobj_t);
var
  cnt: integer;
begin
  if not P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  actor.special := actor.state.params.IntVal[0];

  cnt := actor.state.params.Count;
  if cnt > 1 then
  begin
    actor.args[0] := actor.state.params.IntVal[1];
    if cnt > 2 then
    begin
      actor.args[1] := actor.state.params.IntVal[2];
      if cnt > 3 then
      begin
        actor.args[2] := actor.state.params.IntVal[3];
        if cnt > 4 then
        begin
          actor.args[3] := actor.state.params.IntVal[4];
          if cnt > 5 then
            actor.args[4] := actor.state.params.IntVal[5];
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
class procedure TCommonGameDependentActions.A_CheckFlag(actor: Pmobj_t);
var
  sflag: string;
  dojump: boolean;
  flg: Cardinal;
  idx: integer;
  offset: integer;
  mo: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  sflag := TDelphiRoutines.strupper(actor.state.params.StrVal[0]);

  dojump := false;

  mo := TActorPointerRoutines.COPY_AAPTR(actor, actor.state.params.IntVal[2]);
  if mo = nil then
    exit;

  idx := TDehMainRoutines.mobj_flags.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags.IndexOf('MF_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    dojump := mo.flags and flg <> 0;
  end;

{$IFDEF HERETIC_OR_HEXEN}
  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags2.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags2.IndexOf('MF2_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags2 and flg <> 0;
    end;
  end;
{$ENDIF}

  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags_ex.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags_ex.IndexOf('MF_EX_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags_ex and flg <> 0;
    end;
  end;

  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags2_ex.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags2_ex.IndexOf('MF2_EX_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags2_ex and flg <> 0;
    end;
  end;

  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags3_ex.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags3_ex.IndexOf('MF3_EX_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags3_ex and flg <> 0;
    end;
  end;

  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags4_ex.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags4_ex.IndexOf('MF4_EX_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags4_ex and flg <> 0;
    end;
  end;

  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags5_ex.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags5_ex.IndexOf('MF5_EX_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags5_ex and flg <> 0;
    end;
  end;

  if not dojump then
  begin
    idx := TDehMainRoutines.mobj_flags6_ex.IndexOf(sflag);
    if idx < 0 then
      idx := TDehMainRoutines.mobj_flags6_ex.IndexOf('MF6_EX_' + sflag);
    if idx >= 0 then
    begin
      flg := 1 shl idx;
      dojump := mo.flags6_ex and flg <> 0;
    end;
  end;

  if not dojump then
    exit;

  offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
  if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
end;

//==============================================================================
//
// A_SetAngle(angle: integer: [flags: integer]; [aaprt: AAPTR]);
//
//==============================================================================
class procedure TCommonMovementActions.A_SetAngle(actor: Pmobj_t);
var
  mo: Pmobj_t;
  ang: angle_t;
  flags: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  mo := TActorPointerRoutines.COPY_AAPTR(actor, actor.state.params.IntVal[2]);
  if mo = nil then
    exit;

  ang := ANG1 * actor.state.params.IntVal[0];
  flags := actor.state.params.IntVal[1];
  if flags = SPF_FORCECLAMP then
    mo.flags3_ex := mo.flags3_ex or MF3_EX_NORENDERINTERPOLATION
  else if flags = SPF_INTERPOLATE then
    mo.flags3_ex := mo.flags3_ex and not MF3_EX_NORENDERINTERPOLATION;

  mo.angle := ang;
end;

//==============================================================================
//
// A_SetUserVar(varname: string; value: integer)
// Note: If the variable does not exist we create a new one with the name given.
// In ZDoom displays an error message.
//
//==============================================================================
class procedure TCommonCustomParamActions.A_SetUserVar(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(actor, actor.state.params.StrVal[0], actor.state.params.IntVal[1]);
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
class procedure TCommonCustomParamActions.A_SetUserArray(actor: Pmobj_t);
var
  arr: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  TDelphiRoutines.sprintf(arr, '%s[%d]', [actor.state.params.StrVal[0], actor.state.params.IntVal[1]]);
  TMobjParamRoutines.P_SetMobjCustomParam(actor, arr, actor.state.params.IntVal[2]);
end;

//==============================================================================
//
// A_SetTics(tics: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_SetTics(actor: Pmobj_t);
begin
  if not P_CheckStateParams(actor, 1) then
    exit;

  actor.tics := actor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_DropItem(spawntype: string; amount: integer; chance: integer);
//
//==============================================================================
class procedure TCommonGameDependentActions.A_DropItem(actor: Pmobj_t);
var
  mobj_no: integer;
  mo: Pmobj_t;
  propability: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3) then
    exit;

  propability := actor.state.params.IntVal[0];
  if TEngineRandomRoutines.N_Random >= propability then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;
  if mobj_no = -1 then
  begin
    I_Warning('A_DropItem(): Unknown item %s'#13#10, [actor.state.params.StrVal[0]]);
    exit;
  end;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, mobj_no);
{$IFDEF HEXEN}
  mo.flags2 := mo.flags2 or MF2_DROPPED; // special versions of items
{$ELSE}
  mo.flags := mo.flags or MF_DROPPED; // special versions of items
{$ENDIF}
  // JVAL Dropped items fall down to floor.
  mo.z := mo.z + 32 * FRACUNIT;
  mo.momz := 4 * FRACUNIT;
  mo.momx := 64 * TEngineRandomRoutines.N_Random;
  mo.momy := 64 * TEngineRandomRoutines.N_Random;
  mo.angle := actor.angle;
end;

//==============================================================================
//
// P_DoDamage
//
//==============================================================================
class procedure TCommonDamageActionsLocal.P_DoDamage(const mo: Pmobj_t; const damage: integer);
begin
  if damage > 0 then
    TInteractionRoutines.P_DamageMobj(mo, nil, nil, damage)
  else if damage < 0 then
    P_SetHealth(mo, mo.health - damage);
end;

//==============================================================================
//
// A_DamageSelf(const damage: integer);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageSelf(actor: Pmobj_t);
var
  damage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  damage := actor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(actor, damage);
end;

//==============================================================================
//
// A_DamageTarget(const damage: integer);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageTarget(actor: Pmobj_t);
var
  damage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  if actor.target = nil then
    exit;

  damage := actor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(actor.target, damage);
end;

//==============================================================================
//
// A_DamageTracer(const damage: integer);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageTracer(actor: Pmobj_t);
var
  damage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  if actor.tracer = nil then
    exit;

  damage := actor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(actor.tracer, damage);
end;

//==============================================================================
//
// A_DamageMaster(const damage: integer);
//
//==============================================================================
class procedure TCommonDamageActions.A_DamageMaster(actor: Pmobj_t);
var
  damage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  if actor.master = nil then
    exit;

  damage := actor.state.params.IntVal[0];
  TCommonDamageActionsLocal.P_DoDamage(actor.master, damage);
end;

//==============================================================================
//
// A_KillTarget
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillTarget(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, actor.target.health);
end;

//==============================================================================
//
// A_KillTracer
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillTracer(actor: Pmobj_t);
begin
  if actor.tracer = nil then
    exit;

  TInteractionRoutines.P_DamageMobj(actor.tracer, actor, actor, actor.tracer.health);
end;

//==============================================================================
//
// A_KillMaster
//
//==============================================================================
class procedure TCommonDamageActions.A_KillMaster(actor: Pmobj_t);
begin
  if actor.master = nil then
    exit;

  TInteractionRoutines.P_DamageMobj(actor.master, actor, actor, actor.master.health);
end;

//==============================================================================
//
// P_DoRemoveThing
//
//==============================================================================
class function TCommonDamageActionsLocal.P_DoRemoveThing(const mo: Pmobj_t; const flags: integer): boolean;
begin
  result := true;
  if flags and RMVF_EVERYTHING <> 0 then
    TMobjBaseRoutines.P_RemoveMobj(mo)
  else if (flags and RMVF_MISC <> 0) and not (TInfoRandomRoutines.Info_IsMonster(mo._type) and (mo.flags and MF_MISSILE <> 0)) then
    TMobjBaseRoutines.P_RemoveMobj(mo)
  else if TInfoRandomRoutines.Info_IsMonster(mo._type) and (flags and RMVF_NOMONSTERS = 0) then
    TMobjBaseRoutines.P_RemoveMobj(mo)
  else if (mo.flags and MF_MISSILE <> 0) and (flags and RMVF_MISSILES <> 0) then
    TMobjBaseRoutines.P_RemoveMobj(mo)
  else
    result := false;
end;

//==============================================================================
//
// A_RemoveTarget([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveTarget(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  if actor.target.player <> nil then // No players
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(actor.target, actor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_RemoveTracer([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveTracer(actor: Pmobj_t);
begin
  if actor.tracer = nil then
    exit;

  if actor.tracer.player <> nil then // No players
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(actor.tracer, actor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_RemoveMaster([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveMaster(actor: Pmobj_t);
begin
  if actor.master = nil then
    exit;

  if actor.master.player <> nil then // No players
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(actor.master, actor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_Remove(aaprt: AAPTR; [flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_Remove(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TActorPointerRoutines.COPY_AAPTR(actor, actor.state.params.IntVal[0]);
  if mo = nil then
    exit;

  TCommonDamageActionsLocal.P_DoRemoveThing(mo, actor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_SetFloatBobPhase(bob: integer)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFloatBobPhase(actor: Pmobj_t);
var
  bob: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  bob := actor.state.params.IntVal[0];
  if TDelphiRoutines.IsIntegerInRange(bob, 0, FLOATBOBSIZE - 1) then
    actor.bob := bob;
end;

//==============================================================================
//
// A_Detonate
// killough 8/9/98: same as A_Explode, except that the damage is variable
//
//==============================================================================
class procedure TCommonGameDependentActions.A_Detonate(actor: Pmobj_t);
begin
  TMapBaseRoutines.P_RadiusAttack(actor, actor.target, actor.info.damage
{$IFDEF HEXEN}, actor.info.damage, true
{$ENDIF});
end;

//==============================================================================
//
// P_SetMobjRelativeState
//
//==============================================================================
class procedure TCommonStateParamActions.P_SetMobjRelativeState(const mo: Pmobj_t; const offset: integer);
var
  cur: integer;
begin
  cur := (NativeInt(mo.state) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t);
  TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(cur + offset));
end;

//==============================================================================
//
// P_TransferFriendliness
//
//==============================================================================
class procedure TCommonGameDependentActionsLocal.P_TransferFriendliness(const src, dest: Pmobj_t);
begin
{$IFDEF STRIFE}
  if src.flags and MF_ALLY <> 0 then
    dest.flags := dest.flags or MF_ALLY
  else
    dest.flags := dest.flags and not MF_ALLY;
{$ENDIF}
  if src.flags2_ex and MF2_EX_FRIEND <> 0 then
    dest.flags2_ex := dest.flags2_ex or MF2_EX_FRIEND
  else
    dest.flags2_ex := dest.flags2_ex and not MF2_EX_FRIEND;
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
class procedure TCommonSpawnActions.A_Spawn(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.state.misc1 > 0 then
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.state.misc2 * FRACUNIT + actor.z, actor.state.misc1 - 1);
    if mo <> nil then
      TCommonGameDependentActionsLocal.P_TransferFriendliness(actor, mo);
  end;
end;

//==============================================================================
//
// A_Face
//
//==============================================================================
class procedure TCommonMovementActions.A_Face(actor: Pmobj_t);
begin
  actor.angle := actor.angle + actor.state.misc1 * ANG1;
end;

//==============================================================================
//
// A_Scratch
//
//==============================================================================
class procedure TCommonAttackActions.A_Scratch(actor: Pmobj_t);
begin
  if actor.target <> nil then
  begin
    TEnemyBaseRoutines.A_FaceTarget(actor);
    if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    begin
      if actor.state.misc2 > 0 then
        TSoundRoutines.S_StartSound(actor, actor.state.misc2);
      TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, actor.state.misc1);
    end;
  end;
end;

//==============================================================================
//
// PlayerToId
//
//==============================================================================
class function TCommonFriendActions.PlayerToId(const p: Pplayer_t): integer;
var
  i: integer;
begin
  for i := 0 to MAXPLAYERS - 1 do
    if p = @TGameSession.Players[i] then
    begin
      result := i;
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
class procedure TCommonJumpActions.A_RandomJump(obj: pointer; psp: Ppspdef_t);
var
  player: Pplayer_t;
  mo: Pmobj_t;
  id: integer;
begin
  if obj = nil then
    exit;

  // [crispy] first, try to apply to pspr states
  // JVAL: Check if obj is a player_t
  player := obj;
  id := TCommonFriendActions.PlayerToId(player);
  if (psp <> nil) and (id >= 0) then
  begin
    if TEngineRandomRoutines.N_Random < psp.state.misc2 then
      TPspriteRoutines.P_SetPSprite(player, TDelphiRoutines.pdiff(psp, @player.psprites[0], SizeOf(pspdef_t)), statenum_t(psp.state.misc1));
    exit;
  end;

  // [crispy] second, apply to mobj states
  // JVAL: Check if obj is a mobj_t
  mo := obj;
  if @mo.thinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
  begin
    if TEngineRandomRoutines.N_Random < mo.state.misc2 then
      TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.state.misc1));
  end;
end;

{$IFNDEF HEXEN}

//==============================================================================
//
// A_LineEffect
//
//==============================================================================
class procedure TCommonStateParamActions.A_LineEffect(actor: Pmobj_t);
var
  player: player_t;
  oldplayer: Pplayer_t;
  junk: line_t;
begin
  if actor.flags3_ex and MF3_EX_LINEDONE <> 0 then            // Unless already used up
    exit;

  junk := TSetupBaseRoutines.lines[0];                                           // Fake linedef set to 1st
  junk.special := actor.state.misc1;                          // Linedef type
  if junk.special <> 0 then
  begin
    oldplayer := actor.player;                                // Remember player status
    player.health := 100;                                     // Alive player
    actor.player := @player;                                  // Fake player
    junk.tag := actor.state.misc2;                            // Sector tag for linedef
    if not TSwitchRoutines.P_UseSpecialLine(actor, @junk, 0) then             // Try using it
      TSpecRoutines.P_CrossSpecialLinePtr(@junk, 0, actor);                 // Try crossing it
    if junk.special = 0 then                                  // If type cleared,
      actor.flags3_ex := actor.flags3_ex or MF3_EX_LINEDONE;  // no more for this thing
    actor.player := oldplayer;
  end;
end;
{$ENDIF}

//==============================================================================
//
// A_FlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FlipSprite(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex or MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_RandomFlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_RandomFlipSprite(actor: Pmobj_t);
var
  chance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  chance := actor.state.params.IntVal[0];
  if chance < TEngineRandomRoutines.P_Random then
    actor.flags3_ex := actor.flags3_ex or MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_NoFlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_NoFlipSprite(actor: Pmobj_t);
begin
  actor.flags3_ex := actor.flags3_ex and not MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_RandomNoFlipSprite
//
//==============================================================================
class procedure TCommonAppearanceActions.A_RandomNoFlipSprite(actor: Pmobj_t);
var
  chance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  chance := actor.state.params.IntVal[0];
  if chance < TEngineRandomRoutines.P_Random then
    actor.flags3_ex := actor.flags3_ex and not MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
// A_ChangeSpriteFlip(propability: integer)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_ChangeSpriteFlip(actor: Pmobj_t);
var
  ok: Boolean;
begin
  if actor.state.params = nil then
    ok := True
  else if actor.state.params.Count = 0 then
    ok := True
  else if actor.state.params.EvaluateStrVal[0] = 'TRUE' then
    ok := True
  else
    ok := TEngineRandomRoutines.N_Random < actor.state.params.IntVal[0];

  if not ok then
    Exit;

  if actor.flags3_ex or MF3_EX_FLIPSPRITE <> 0 then
    actor.flags3_ex := actor.flags3_ex and not MF3_EX_FLIPSPRITE
  else
    actor.flags3_ex := actor.flags3_ex or MF3_EX_FLIPSPRITE;
end;

//==============================================================================
//
//  A_CustomMeleeAttack(damage: integer, meleesound: string, misssound: string)
//
//==============================================================================
class procedure TCommonAttackActions.A_CustomMeleeAttack(actor: Pmobj_t);
var
  damage: integer;
  sndidx: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    if actor.state.params.IsComputed[1] then
      sndidx := actor.state.params.IntVal[1]
    else
    begin
      sndidx := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[1]);
      actor.state.params.IntVal[1] := sndidx;
    end;
    if sndidx > 0 then
      TSoundRoutines.S_StartSound(actor, sndidx);
    damage := actor.state.params.IntVal[0];
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end
  else
  begin
    if actor.state.params.IsComputed[2] then
      sndidx := actor.state.params.IntVal[2]
    else
    begin
      sndidx := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[2]);
      actor.state.params.IntVal[2] := sndidx;
    end;
    if sndidx > 0 then
      TSoundRoutines.S_StartSound(actor, sndidx);
  end;
end;

//==============================================================================
//
//  A_CustomComboAttack(missiletype: string, spawnheight: integer, damage: integer, meleesound: string)
//
//==============================================================================
class procedure TCommonAttackActions.A_CustomComboAttack(actor: Pmobj_t);
var
  damage: integer;
  sndidx: integer;
  mobj_no: integer;
  ang: angle_t;
  x, y, z: fixed_t;
  missile: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    if actor.state.params.IsComputed[3] then
      sndidx := actor.state.params.IntVal[3]
    else
    begin
      sndidx := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[3]);
      actor.state.params.IntVal[3] := sndidx;
    end;
    if sndidx > 0 then
      TSoundRoutines.S_StartSound(actor, sndidx);
    damage := actor.state.params.IntVal[2];
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end
  else
  begin
    if actor.state.params.IsComputed[0] then
      mobj_no := actor.state.params.IntVal[0]
    else
    begin
      mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
      actor.state.params.IntVal[0] := mobj_no;
    end;
    if mobj_no = -1 then
      exit;

    ang := (actor.angle - ANG90) shr ANGLETOFINESHIFT;
    x := actor.x + 32 * TEngineTableRoutines.finecosine[ang];
    y := actor.y + 32 * TEngineTableRoutines.finesine[ang];
    z := actor.z + actor.state.params.FixedVal[1] - 32 * FRACUNIT;
    missile := TMobjBaseRoutines.P_SpawnMissileXYZ(x, y, z, actor, actor.target, mobj_no);
    if missile <> nil then
    begin
      if missile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
        missile.tracer := actor.target;
    end;
  end;
end;

//==============================================================================
//
//  A_SetRenderStyle(style: renderstyle_t, alpha: float)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetRenderStyle(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  actor.renderstyle := TRendererRenderStyles.R_GetRenderstyleForName(actor.state.params.StrVal[0]);

  if actor.state.params.Count > 1 then
    actor.alpha := TDelphiRoutines.GetIntegerInRange(actor.state.params.FixedVal[1], 0, FRACUNIT);
end;

//==============================================================================
//
// A_FadeTo(targ: integer, ammount: integer, flags: integer)
//
//==============================================================================
class procedure TCommonAppearanceActions.A_FadeTo(actor: Pmobj_t);
var
  targ: fixed_t;
  amount: fixed_t;
  flags: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  targ := actor.state.params.FixedVal[0];
  amount := actor.state.params.FixedVal[1];

  if actor.alpha > targ then
  begin
    actor.alpha := actor.alpha - amount;
    if actor.alpha < targ then
      actor.alpha := targ;
  end
  else if actor.alpha < targ then
  begin
    actor.alpha := actor.alpha + amount;
    if actor.alpha > targ then
      actor.alpha := targ;
  end;

  if actor.state.params.Count > 2 then
  begin
    if actor.state.params.BoolVal[2] then
      flags := FTF_REMOVE
    else
    begin
      flags := actor.state.params.IntVal[2];
      if flags and FTF_CLAMP <> 0 then
        actor.alpha := TDelphiRoutines.GetIntegerInRange(actor.alpha, 0, FRACUNIT);
    end;
    if (flags and FTF_REMOVE <> 0) and (actor.alpha = targ) then
      TMobjBaseRoutines.P_RemoveMobj(actor);
  end;
end;

//==============================================================================
//
// A_SetSize(newradius: integer, newheight: integer, testpos: boolean)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetSize(actor: Pmobj_t);
var
  newradius, newheight: fixed_t;
  oldradius, oldheight: fixed_t;
  testpos: boolean;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  newradius := actor.state.params.IntVal[0];
  newheight := actor.state.params.IntVal[1];
  oldradius := actor.radius;
  oldheight := actor.height;
  if newradius >= 0 then
    actor.radius := newradius;
  if newheight >= 0 then
    actor.height := newheight;
  testpos := actor.state.params.BoolVal[2];
  if testpos then
    if not TMapBaseRoutines.P_TestMobjLocation(actor) then
    begin
      actor.radius := oldradius;
      actor.height := oldheight;
    end;
end;

//==============================================================================
//
// P_CopyFriendliness
//
//==============================================================================
class procedure TCommonGameDependentActions.P_CopyFriendliness(const originator, mo: Pmobj_t);
begin
  if TInfoRandomRoutines.Info_IsMonster(originator._type) then
  begin
    // If this is a monster transfer all friendliness information
{$IFDEF STRIFE}
    mo.flags := (mo.flags and not MF_ALLY) or (originator.flags and MF_ALLY);
{$ENDIF}
    mo.flags2_ex := (mo.flags2_ex and not MF2_EX_FRIEND) or (originator.flags2_ex and MF2_EX_FRIEND);
  end
  else if originator.player <> nil then
  begin
    // A player always spawns a monster friendly to him
{$IFDEF STRIFE}
    mo.flags := mo.flags or MF_ALLY;
{$ENDIF}
    mo.flags2_ex := mo.flags2_ex or MF2_EX_FRIEND;
  end;
end;

//==============================================================================
//
// P_RaiseActor
//
//==============================================================================
class function TCommonGameDependentActions.P_RaiseActor(const thing, raiser: Pmobj_t): boolean;
var
  info: Pmobjinfo_t;
  oldheight: fixed_t;
  oldradius: fixed_t;
begin
  if thing = nil then
  begin
    result := false; // not a monster
    exit;
  end;

  if thing.flags and MF_CORPSE = 0 then
  begin
    result := false; // not a monster
    exit;
  end;

  if thing.info.raisestate = Ord(S_NULL) then
  begin
    result := false;
    exit;
  end;

  info := thing.info;
  thing.momx := 0;
  thing.momy := 0;

  // JVAL: Mass, gravity, pushfactor ??
  oldheight := thing.height;
  oldradius := thing.radius;

  thing.height := info.height;
  thing.radius := info.radius;

  if not TMapBaseRoutines.P_CheckPosition(thing, thing.x, thing.y) then
  begin
    thing.height := oldheight;
    thing.radius := oldradius;
    result := false;
    exit;
  end;

{$IFDEF DOOM_OR_STRIFE}
  TSoundRoutines.S_StartSound(thing, Ord(sfx_slop));
{$ENDIF}
{$IFDEF HERETIC}
  TSoundRoutines.S_StartSound(thing, Ord(sfx_respawn));
{$ENDIF}
{$IFDEF HEXEN}
  TSoundRoutines.S_StartSound(thing, Ord(SFX_RESPAWN));
{$ENDIF}

  TMobjBaseRoutines.P_SetMobjState(thing, statenum_t(info.raisestate));

  thing.flags := info.flags;
{$IFDEF HERETIC_OR_HEXEN}
  thing.flags2 := info.flags2;
{$ENDIF}
  thing.flags_ex := info.flags_ex;
  thing.flags2_ex := info.flags2_ex;
  thing.flags3_ex := info.flags3_ex;
  thing.flags4_ex := info.flags4_ex;
  thing.flags5_ex := info.flags5_ex;
  thing.flags6_ex := info.flags6_ex;

  if raiser <> nil then
    P_CopyFriendliness(raiser, thing);

  thing.health := info.spawnhealth;
  thing.target := nil;

  result := true;
end;

//==============================================================================
//
// A_RaiseMaster(copyfriendliness: boolean)
//
//==============================================================================
class procedure TCommonDamageActions.A_RaiseMaster(actor: Pmobj_t);
var
  copy: boolean;
begin
  if actor.master = nil then
    exit;

  if actor.state.params <> nil then
    copy := actor.state.params.BoolVal[0] or (actor.state.params.IntVal[0] = 1)
  else
    copy := true;

  if copy then
    TCommonGameDependentActions.P_RaiseActor(actor.master, actor)
  else
    TCommonGameDependentActions.P_RaiseActor(actor.master, nil);
end;

//==============================================================================
//
// A_RaiseChildren(copyfriendliness: boolean)
//
//==============================================================================
class procedure TCommonDamageActions.A_RaiseChildren(actor: Pmobj_t);
var
  copy: boolean;
  think: Pthinker_t;
  mo, friend: Pmobj_t;
begin
  if actor.state.params <> nil then
    copy := actor.state.params.BoolVal[0] or (actor.state.params.IntVal[0] = 1)
  else
    copy := true;

  if copy then
    friend := actor
  else
    friend := nil;

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if mo.master = actor then
        TCommonGameDependentActions.P_RaiseActor(Pmobj_t(think), friend);
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_RaiseSiblings(copyfriendliness: boolean)
//
//==============================================================================
class procedure TCommonDamageActions.A_RaiseSiblings(actor: Pmobj_t);
var
  copy: boolean;
  think: Pthinker_t;
  mo, friend: Pmobj_t;
begin
  if actor.master = nil then
    exit;

  if actor.state.params <> nil then
    copy := actor.state.params.BoolVal[0] or (actor.state.params.IntVal[0] = 1)
  else
    copy := true;

  if copy then
    friend := actor
  else
    friend := nil;

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if mo <> actor then
        if mo.master = actor.master then
          TCommonGameDependentActions.P_RaiseActor(Pmobj_t(think), friend);
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_HealThing(amount: integer, max: integer)
//
//==============================================================================
class procedure TCommonGameDependentActions.A_HealThing(actor: Pmobj_t);
var
  ammount: integer;
  mx: integer;
  p: Pplayer_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  ammount := actor.state.params.IntVal[0];
  mx := actor.state.params.IntVal[1];

  if mx > actor.info.spawnhealth then
    mx := actor.info.spawnhealth;

  p := actor.player;

  if (mx = 0) or (actor.player = nil) then
  begin
    actor.health := actor.health + ammount;

    if actor.health > actor.info.spawnhealth then
      actor.health := actor.info.spawnhealth;
    if p <> nil then
      p.health := actor.health;
    exit;
  end
  else if mx = 1 then
    mx :=
{$IFDEF DOOM}TInterRoutines.p_soulspherehealth
{$ELSE}100
{$ENDIF};

  if actor.health < mx then
  begin
    actor.health := actor.health + ammount;
    if (actor.health > mx) and (mx > 0) then
      actor.health := mx;
    if p <> nil then
      p.health := actor.health;
  end;
end;

//==============================================================================
//
// P_DoAttack
//
//==============================================================================
class procedure TCommonAttackActionsLocal.P_DoAttack(const actor: Pmobj_t; const domelee, domissile: boolean;
  const meleedamage: integer; const meleesound: integer; const missiletype: integer;
  const missileheight: integer);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if domelee and (meleedamage > 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    damage := (TEngineRandomRoutines.P_Random mod 8 + 1) * meleedamage;
    if meleesound > 0 then
      TSoundRoutines.S_StartSound(actor, meleesound);
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end
  else if domissile and (missiletype <> 0) then
    TCommonSpawnActionsLocal.P_CustomMissile(actor, missiletype, missileheight, 0, 0, 0, 0);
end;

//==============================================================================
//
// A_BasicAttack(MeleeDamage: integer, MeleeSound: integer, MissileType: integer, MissileHeight: float)
//
//==============================================================================
class procedure TCommonAttackActions.A_BasicAttack(actor: Pmobj_t);
var
  MeleeDamage: integer;
  MeleeSound: integer;
  MissileType: integer;
  MissileHeight: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 4) then
    exit;

  MeleeDamage := actor.state.params.IntVal[0];

  if actor.state.params.IsComputed[1] then
    MeleeSound := actor.state.params.IntVal[0]
  else
  begin
    MeleeSound := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[1]);
    actor.state.params.IntVal[1] := MeleeSound;
  end;

  if actor.state.params.IsComputed[2] then
    MissileType := actor.state.params.IntVal[2]
  else
  begin
    MissileType := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[2]);
    actor.state.params.IntVal[2] := MissileType;
  end;

  MissileHeight := actor.state.params.FixedVal[3];

  TCommonAttackActionsLocal.P_DoAttack(actor, MeleeDamage <> 0, MissileType <> -1, MeleeDamage, MeleeSound,
    MissileType, MissileHeight);
end;

//==============================================================================
//
// P_FloatSpeed
//
//==============================================================================
class function TCommonMovementActions.P_FloatSpeed(const actor: Pmobj_t): fixed_t;
begin
  if actor.info.floatspeed > 0 then
  begin
    result := actor.info.floatspeed;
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
class procedure TCommonMovementActions.A_Tracer2(actor: Pmobj_t);
var
  exact: angle_t;
  dist: fixed_t;
  slope: fixed_t;
  dest: Pmobj_t;
begin
  // adjust direction
  dest := actor.tracer;

  if (dest = nil) or (dest.health <= 0) then
    exit;

  // change angle
  exact := TRendererMain.R_PointToAngle2(actor.x, actor.y, dest.x, dest.y);

  if exact <> actor.angle then
  begin
    if exact - actor.angle > ANG180 then
    begin
      actor.angle := actor.angle - TRACEANGLE2;
      if exact - actor.angle < ANG180 then
        actor.angle := exact;
    end
    else
    begin
      actor.angle := actor.angle + TRACEANGLE2;
      if exact - actor.angle > ANG180 then
        actor.angle := exact;
    end;
  end;

  exact := actor.angle shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finecosine[exact]);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finesine[exact]);

  if actor.flags_ex and (MF_EX_FLOORHUGGER or MF_EX_CEILINGHUGGER) = 0 then
  begin
    // change slope
    dist := TMapUtilRoutines.P_AproxDistance(dest.x - actor.x, dest.y - actor.y);

    dist := dist div actor.info.speed;

    if dist < 1 then
      dist := 1;
    if dest.height >= 56 * FRACUNIT then
      slope := (dest.z + 40 * FRACUNIT - actor.z) div dist
    else
      slope := (dest.z + actor.height * 2 div 3 - actor.z) div dist;

    if slope < actor.momz then
      actor.momz := actor.momz - FRACUNIT div 8
    else
      actor.momz := actor.momz + FRACUNIT div 8;
  end;
end;

//==============================================================================
//
// A_MonsterRefire(prob: integer, offset: state_t)
//
//==============================================================================
class procedure TCommonSearchActions.A_MonsterRefire(actor: Pmobj_t);
var
  prob: integer;
  offset: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  prob := actor.state.params.IntVal[0];
  if TEngineRandomRoutines.N_Random < prob then
    exit;

  if (actor.target = nil) or (actor.target.health <= 0) or not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    offset := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(actor, actor.state.params.StrVal[1]);
    if @TInfoRoutines.states[offset] <> actor.state then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(offset));
  end;
end;

//==============================================================================
//
// A_RearrangePointers(ptr_target: integer, ptr_master: integer, ptr_tracer: integer, flags: integer)
//
//==============================================================================
class procedure TCommonStateParamActions.A_RearrangePointers(actor: Pmobj_t);
var
  gettarget: Pmobj_t;
  getmaster: Pmobj_t;
  gettracer: Pmobj_t;
  ptr_target: integer;
  ptr_master: integer;
  ptr_tracer: integer;
  flags: integer;
begin
  if not P_CheckStateParams(actor, 3, CSP_AT_LEAST) then
    exit;

  gettarget := actor.target;
  getmaster := actor.master;
  gettracer := actor.tracer;

  ptr_target := actor.state.params.IntVal[0];
  ptr_master := actor.state.params.IntVal[1];
  ptr_tracer := actor.state.params.IntVal[2];
  flags := actor.state.params.IntVal[3];

  case ptr_target of // pick the new target
  AAPTR_MASTER:
    begin
      actor.target := getmaster;
      if flags and PTROP_UNSAFETARGET = 0 then
        TActorPointerRoutines.VerifyTargetChain(actor);
    end;
  AAPTR_TRACER:
    begin
      actor.target := gettracer;
      if (flags and PTROP_UNSAFETARGET = 0) then
        TActorPointerRoutines.VerifyTargetChain(actor);
    end;
  AAPTR_NULL:
    actor.target := nil;
    // THIS IS NOT "A_ClearTarget", so no other targeting info is removed
  end;

  // presently permitting non-monsters to set master
  case ptr_master of // pick the new master
  AAPTR_TARGET:
    begin
      actor.master := gettarget;
      if (flags and PTROP_UNSAFEMASTER = 0) then
        TActorPointerRoutines.VerifyMasterChain(actor);
    end;
  AAPTR_TRACER:
    begin
      actor.master := gettracer;
      if (flags and PTROP_UNSAFEMASTER = 0) then
        TActorPointerRoutines.VerifyMasterChain(actor);
    end;
  AAPTR_NULL:
    actor.master := nil;
  end;

  case ptr_tracer of // pick the new tracer
  AAPTR_TARGET:
    begin
      actor.tracer := gettarget;
    end; // no verification deemed necessary; the engine never follows a tracer chain(?)
  AAPTR_MASTER:
    begin
      actor.tracer := getmaster;
    end; // no verification deemed necessary; the engine never follows a tracer chain(?)
  AAPTR_NULL:
    actor.tracer := nil;
  end;
end;

//==============================================================================
//
// A_TransferPointer(ptr_source: integer, ptr_recipient: integer, ptr_sourcefield: integer, [ptr_recipientfield: integer], [flags: integer])
//
//==============================================================================
class procedure TCommonStateParamActions.A_TransferPointer(actor: Pmobj_t);
var
  source, recipient: Pmobj_t;
  ptr_source: integer;
  ptr_recipient: integer;
  ptr_sourcefield: integer;
  ptr_recipientfield: integer;
  flags: integer;
begin
  if not P_CheckStateParams(actor, 3, CSP_AT_LEAST) then
    exit;

  ptr_source := actor.state.params.IntVal[0];
  ptr_recipient := actor.state.params.IntVal[1];

  // Exchange pointers with actors to whom you have pointers (or with yourself, if you must)
  source := TActorPointerRoutines.COPY_AAPTR(actor, ptr_source);
  recipient := TActorPointerRoutines.COPY_AAPTR(actor, ptr_recipient); // pick an actor to store the provided pointer value
  if recipient = nil then
    exit;

  ptr_sourcefield := actor.state.params.IntVal[2];
  // convert source from dataprovider to data
  source := TActorPointerRoutines.COPY_AAPTR(source, ptr_sourcefield);

  if source = recipient then
    source := nil;  // The recipient should not acquire a pointer to itself; will write nil

  ptr_recipientfield := actor.state.params.IntVal[3];
  if ptr_recipientfield = AAPTR_DEFAULT then
    ptr_recipientfield := ptr_sourcefield;  // If default: Write to same field as data was read from

  flags := actor.state.params.IntVal[4];
  TActorPointerRoutines.ASSIGN_AAPTR(recipient, ptr_recipientfield, source, flags);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonSearchActionsLocal = class sealed
  public
    class procedure P_RecursiveSoundEx(sec: Psector_t; soundblocks: integer; maxdist: fixed_t); static;
    class function RoughBlockCheck(mo: Pmobj_t; index: integer; ffov: angle_t): Pmobj_t; static;
  end;

//==============================================================================
//
// P_RecursiveSoundEx
//
//==============================================================================
class procedure TCommonSearchActionsLocal.P_RecursiveSoundEx(sec: Psector_t; soundblocks: integer; maxdist: fixed_t);
var
  i: integer;
  check: Pline_t;
  other: Psector_t;
begin
  // wake up all monsters in this sector
  if (sec.validcount = TRendererMain.validcount) and
     (sec.soundtraversed <= soundblocks + 1) then
    exit; // already flooded

  sec.validcount := TRendererMain.validcount;
  sec.soundtraversed := soundblocks + 1;

  if TMapUtilRoutines.P_AproxDistance(TCommonAttackActionsLocal.soundtargetex.x - sec.soundorg.x, TCommonAttackActionsLocal.soundtargetex.y - sec.soundorg.y) > maxdist then
    exit;

  sec.soundtarget := TCommonAttackActionsLocal.soundtargetex;

  for i := 0 to sec.linecount - 1 do
  begin
    check := sec.lines[i];
    if check.flags and ML_TWOSIDED = 0 then
      continue;
    // JVAL: 20200407 - Avoid false ML_TWOSIDED flag
    if (check.sidenum[1] < 0) or (check.sidenum[0] < 0) then
      continue;

    TMapUtilRoutines.P_LineOpening(check, false);

    if TMapUtilRoutines.openrange <= 0 then
      continue; // closed door

    if TSetupBaseRoutines.sides[check.sidenum[0]].sector = sec then
      other := TSetupBaseRoutines.sides[check.sidenum[1]].sector
    else
      other := TSetupBaseRoutines.sides[check.sidenum[0]].sector;

    if check.flags and ML_SOUNDBLOCK <> 0 then
    begin
      if soundblocks = 0 then
        P_RecursiveSoundEx(other, 1, maxdist);
    end
    else
      P_RecursiveSoundEx(other, soundblocks, maxdist);
  end;
end;

//==============================================================================
//
// P_NoiseAlertEx
//
//==============================================================================
class procedure TCommonSearchActions.P_NoiseAlertEx(target: Pmobj_t; emmiter: Pmobj_t; const maxdist: fixed_t);
begin
  TCommonAttackActionsLocal.soundtargetex := target;
  inc(TRendererMain.validcount);
  TCommonSearchActionsLocal.P_RecursiveSoundEx(Psubsector_t(emmiter.subsector).sector, 0, maxdist);
end;

//==============================================================================
//
// A_AlertMonsters(maxdist: integer, flags: integer)
//
//==============================================================================
class procedure TCommonSearchActions.A_AlertMonsters(actor: Pmobj_t);
var
  target, emitter: Pmobj_t;
  maxdist: fixed_t;
  flags: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 3, CSP_AT_LEAST) then
    exit;

  target := nil;
  emitter := actor;

  maxdist := actor.state.params.FixedVal[0];
  flags := actor.state.params.IntVal[1];

  if (actor.player <> nil) or (flags and AMF_TARGETEMITTER <> 0) then
  begin
    target := actor;
  end
  else if (actor.target <> nil) and (flags and AMF_TARGETNONPLAYER <> 0) then
  begin
    target := actor.target;
  end
  else if (actor.target <> nil) and (actor.target.player <> nil) then
  begin
    target := actor.target;
  end;

  if flags and AMF_EMITFROMTARGET <> 0 then
    emitter := target;

  if (target <> nil) and (emitter <> nil) then
    P_NoiseAlertEx(target, emitter, maxdist);
end;

//==============================================================================
//
// P_LocalEarthQuake
//
//==============================================================================
class procedure TCommonSearchActions.P_LocalEarthQuake(const actor: Pmobj_t; const tics: integer; const intensity: fixed_t; const maxdist: fixed_t);
var
  i: integer;
  dist: fixed_t;
  frac: fixed_t;
  testintensity: fixed_t;
begin
  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
    begin
      dist := TMapUtilRoutines.P_AproxDistance(actor.x - TGameSession.Players[i].mo.x, actor.y - TGameSession.Players[i].mo.y);
      dist := TMapUtilRoutines.P_AproxDistance(actor.z - TGameSession.Players[i].mo.z, dist); // 3d distance
      if dist <= maxdist then
      begin
        if TGameSession.Players[i].quaketics < tics then
          TGameSession.Players[i].quaketics := tics;
        frac := TEngineFixedRoutines.FixedDiv(dist, maxdist) * (FINEANGLES div 4);
        testintensity := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[frac shr ANGLETOFINESHIFT], intensity); // JVAL: 20200508 - Curved
        if TGameSession.Players[i].quakeintensity < testintensity then
          TGameSession.Players[i].quakeintensity := testintensity;
      end;
    end;
end;

//==============================================================================
//
// A_LocalEarthQuake(tics: integer; [intensity: float = 1.0]; [maxdist: float = MAXINT]);
//
//==============================================================================
class procedure TCommonSearchActions.A_LocalEarthQuake(actor: Pmobj_t);
var
  tics: integer;
  intensity: integer;
  maxdist: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  tics := actor.state.params.FixedVal[0];
  if actor.state.params.Count > 1 then
    intensity := actor.state.params.FixedVal[1]
  else
    intensity := FRACUNIT;
  if actor.state.params.Count > 2 then
    maxdist := actor.state.params.FixedVal[2]
  else
    maxdist := MAXINT;
  P_LocalEarthQuake(actor, tics, intensity, maxdist);
end;

//==============================================================================
//
// A_RemoveChildren([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveChildren(actor: Pmobj_t);
var
  flags: integer;
  think: Pthinker_t;
  mo: Pmobj_t;
begin
  if actor.state.params <> nil then
    flags := actor.state.params.IntVal[0]
  else
    flags := 0;

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if mo.master = actor then
        TCommonDamageActionsLocal.P_DoRemoveThing(mo, flags);
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_RemoveSiblings([flags: integer]);
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_RemoveSiblings(actor: Pmobj_t);
var
  flags: integer;
  think: Pthinker_t;
  mo: Pmobj_t;
begin
  if actor.master = nil then
    exit;

  if actor.state.params <> nil then
    flags := actor.state.params.IntVal[0]
  else
    flags := 0;

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if mo <> actor then
        if mo.master = actor.master then
          TCommonDamageActionsLocal.P_DoRemoveThing(mo, flags);
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_KillChildren
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillChildren(actor: Pmobj_t);
var
  think: Pthinker_t;
  mo: Pmobj_t;
begin
  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if mo.master = actor then
        TInteractionRoutines.P_DamageMobj(mo, actor, actor, mo.health);
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_KillSiblings
// JVAL: incomplete
//
//==============================================================================
class procedure TCommonDamageActions.A_KillSiblings(actor: Pmobj_t);
var
  think: Pthinker_t;
  mo: Pmobj_t;
begin
  if actor.master = nil then
    exit;

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if mo <> actor then
        if mo.master = actor.master then
          TInteractionRoutines.P_DamageMobj(mo, actor, actor, mo.health);
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_Weave(xyspeed: integer, zspeed: integer, xydist: float, zdist: float)
//
//==============================================================================
class procedure TCommonMovementActions.A_Weave(actor: Pmobj_t);
var
  xyspeed: integer;
  zspeed: integer;
  xydist: fixed_t;
  zdist: fixed_t;
  newX, newY: fixed_t;
  weaveXY, weaveZ: integer;
  angle: angle_t;
  dist: fixed_t;
begin
  xyspeed := 2;
  zspeed := 2;
  xydist := 2 * FRACUNIT;
  zdist := FRACUNIT;
  if actor.state.params <> nil then
  begin
    if actor.state.params.Count >= 1 then
    begin
      xyspeed := actor.state.params.IntVal[0];
      if actor.state.params.Count >= 2 then
      begin
        zspeed := actor.state.params.IntVal[1];
        if actor.state.params.Count >= 3 then
        begin
          xydist := actor.state.params.FixedVal[2];
          if actor.state.params.Count >= 4 then
          begin
            zdist := actor.state.params.FixedVal[3];
          end;
        end;
      end;
    end;
  end;

  weaveXY := actor.WeaveIndexXY;
  weaveZ := actor.WeaveIndexZ;
  angle := (actor.angle + ANG90) shr ANGLETOFINESHIFT;

  dist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[weaveXY], xydist);
  newX := actor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], dist);
  dist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[weaveZ], zdist);
  newY := actor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], dist);
  weaveXY := (weaveXY + xyspeed) and FLOATBOBMASK;
  dist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[weaveXY], xydist);
  newX := newX - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], dist);
  dist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[weaveZ], zdist);
  newY := newY - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], dist);
  TMapBaseRoutines.P_TryMove(actor, newX, newY);
  dist := TEngineFixedRoutines.FixedMul(FloatBobOffsets[weaveXY], zdist);
  actor.z := actor.z - dist;
  weaveZ := (weaveZ + zspeed) and FLOATBOBMASK;
  actor.z := actor.z + FloatBobOffsets[weaveZ];

  actor.WeaveIndexXY := weaveXY;
  actor.WeaveIndexZ := weaveZ;
end;

//==============================================================================
//
// A_SetWeaveIndexXY(weavexy: integer)
//
//==============================================================================
class procedure TCommonMovementActions.A_SetWeaveIndexXY(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.WeaveIndexXY := actor.state.params.IntVal[0] and FLOATBOBMASK;
end;

//==============================================================================
//
// A_SetWeaveIndexZ(weavez: integer)
//
//==============================================================================
class procedure TCommonMovementActions.A_SetWeaveIndexZ(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.WeaveIndexZ := actor.state.params.IntVal[0] and FLOATBOBMASK;
end;

//==============================================================================
//
// A_SetWeaveIndexes(weavexy: integer, weavez: integer)
//
//==============================================================================
class procedure TCommonMovementActions.A_SetWeaveIndexes(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2) then
    exit;

  actor.WeaveIndexXY := actor.state.params.IntVal[0] and FLOATBOBMASK;
  actor.WeaveIndexZ := actor.state.params.IntVal[1] and FLOATBOBMASK;
end;

//==============================================================================
//
// A_SetSpriteDX
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetSpriteDX(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.spriteDX := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetSpriteDY
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetSpriteDY(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.spriteDY := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetHeight(newheight: float)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetHeight(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.height := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
// A_SetFriction(newfriction: float)
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetFriction(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  actor.friction := actor.state.params.FixedVal[0];
end;

//==============================================================================
//
//  A_PlayerHurtExplode(damage: integer; radius: integer);
//
//==============================================================================
class procedure TCommonDamageActions.A_PlayerHurtExplode(actor: Pmobj_t);
var
  damage: integer;
  radius: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 2, CSP_AT_LEAST) then
    exit;

  damage := actor.state.params.IntVal[0];
  radius := actor.state.params.IntVal[1];
  TMapBaseRoutines.P_RadiusAttackPlayer(actor, actor.target, damage, radius);

  if actor.z <= actor.floorz then
    TMobjBaseRoutines.P_HitFloor(actor);
end;

//==============================================================================
//
//  A_SetPainChance(value: integer);
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetPainChance(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1, CSP_AT_LEAST) then
    exit;

  actor.painchance := actor.state.params.IntVal[0];
end;

//==============================================================================
//
// A_SetPushable
//
//==============================================================================
class procedure TCommonGameDependentActions.A_SetPushable(actor: Pmobj_t);
begin
{$IFDEF DOOM_OR_STRIFE}
  actor.flags2_ex := actor.flags2_ex or MF2_EX_PUSHABLE;
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
  actor.flags2 := actor.flags2 or MF2_PUSHABLE;
{$ENDIF}
end;

//==============================================================================
// A_UnSetPushable
//
// A_SetPushable
//
//==============================================================================
class procedure TCommonGameDependentActions.A_UnSetPushable(actor: Pmobj_t);
begin
{$IFDEF DOOM_OR_STRIFE}
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_PUSHABLE;
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
  actor.flags2 := actor.flags2 and not MF2_PUSHABLE;
{$ENDIF}
end;

//  A_MatchTargetZ(const zspeed, threshold, [maxmomz])
//
//==============================================================================
class procedure TCommonMovementActions.A_MatchTargetZ(actor: Pmobj_t);
var
  speed: fixed_t;
  threshold: fixed_t;
  maxmomz: fixed_t;
begin
  if actor.target = nil then
    exit;

  if actor.state.params = nil then
  begin
    speed := FRACUNIT;
    threshold := FRACUNIT;
    maxmomz := actor.info.speed;
  end
  else
  begin
    if actor.state.params.Count > 0 then
    begin
      speed := actor.state.params.FixedVal[0];
      if speed = 0 then
        exit;
    end
    else
      speed := FRACUNIT;

    if actor.state.params.Count > 1 then
      threshold := actor.state.params.FixedVal[1]
    else
      threshold := FRACUNIT;

    if actor.state.params.Count > 2 then
      maxmomz := actor.state.params.FixedVal[2]
    else
      maxmomz := actor.info.speed;
  end;

  if maxmomz < 256 then
    maxmomz := maxmomz * FRACUNIT;

  if actor.z + actor.momz < actor.target.z - threshold then
  begin
    actor.momz := actor.momz + speed;
    if actor.momz > maxmomz then
      actor.momz := maxmomz;
    if actor.momz < 0 then
      actor.momz := 0;
  end
  else if actor.z + actor.momz > actor.target.z + threshold then
  begin
    actor.momz := actor.momz - speed;
    if actor.momz < -maxmomz then
      actor.momz := -maxmomz;
    if actor.momz > 0 then
      actor.momz := 0;
  end
  else
  begin
    actor.momz := actor.momz * 15 div 16;
    if actor.momz > maxmomz then
      actor.momz := maxmomz
    else if actor.momz < -maxmomz then
      actor.momz := -maxmomz;
  end;

  // JVAL: 20200421 - Do not slam to floor - ceiling
  if actor.z + actor.momz + actor.height >= actor.ceilingz then
    actor.momz := (actor.ceilingz - actor.z - actor.height) div 2
  else if actor.z + actor.momz <= actor.floorz then
    actor.momz := actor.floorz - actor.z;
end;

//==============================================================================
//
// A_SetInteractive
//
//==============================================================================
class procedure TCommonStateBitActions.A_SetInteractive(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_INTERACTIVE;
end;

//==============================================================================
//
// A_UnSetInteractive
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetInteractive(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_INTERACTIVE;
end;

//==============================================================================
//
// P_NearestPlayer
//
//==============================================================================
class function TCommonSearchActions.P_NearestPlayer(const mo: Pmobj_t): Pplayer_t;
var
  i: integer;
  nearest: fixed_t;
  dist: fixed_t;
begin
  result := nil;
  nearest := MAXINT;

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      if (TGameSession.Players[i].mo <> nil) and (TGameSession.Players[i].mo <> mo) then
        if TGameSession.Players[i].mo.health >= 0 then
        begin
          dist := TMapUtilRoutines.P_AproxDistance(TGameSession.Players[i].mo.x - mo.x, TGameSession.Players[i].mo.y - mo.y);
          if dist < nearest then
          begin
            nearest := dist;
            result := @TGameSession.Players[i];
          end;
        end;
end;

//==============================================================================
//
// P_CheckFlag
//
//==============================================================================
class function TCommonGameDependentActions.P_CheckFlag(const mo: Pmobj_t; const aflag: string): boolean;
var
  sflag: string;
  flg: Cardinal;
  m: boolean;
  idx: integer;
begin
  if mo = nil then
  begin
    result := false;
    exit;
  end;

  sflag := TDelphiRoutines.strtrim(TDelphiRoutines.strupper(aflag));
  if sflag = '' then
  begin
    result := false;
    exit;
  end;

  if sflag[1] = '+' then
  begin
    Delete(sflag, 1, 1);
    if sflag = '' then
    begin
      result := false;
      exit;
    end;
  end;

  m := sflag[1] = 'M';

  idx := -1;

  if m then
    idx := TDehMainRoutines.mobj_flags.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags.IndexOf('MF_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags and flg <> 0;
    exit;
  end;

{$IFDEF HERETIC_OR_HEXEN}
  if m then
    idx := TDehMainRoutines.mobj_flags2.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags2.IndexOf('MF2_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags2 and flg <> 0;
    exit;
  end;
{$ENDIF}

  if m then
    idx := TDehMainRoutines.mobj_flags_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags_ex.IndexOf('MF_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags_ex and flg <> 0;
    exit;
  end;

  if m then
    idx := TDehMainRoutines.mobj_flags2_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags2_ex.IndexOf('MF2_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags2_ex and flg <> 0;
    exit;
  end;

  if m then
    idx := TDehMainRoutines.mobj_flags3_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags3_ex.IndexOf('MF3_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags3_ex and flg <> 0;
    exit;
  end;

  if m then
    idx := TDehMainRoutines.mobj_flags4_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags4_ex.IndexOf('MF4_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags4_ex and flg <> 0;
    exit;
  end;

  if m then
    idx := TDehMainRoutines.mobj_flags5_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags5_ex.IndexOf('MF5_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags5_ex and flg <> 0;
    exit;
  end;

  if m then
    idx := TDehMainRoutines.mobj_flags6_ex.IndexOf(sflag);
  if idx < 0 then
    idx := TDehMainRoutines.mobj_flags6_ex.IndexOf('MF6_EX_' + sflag);
  if idx >= 0 then
  begin
    flg := 1 shl idx;
    result := mo.flags6_ex and flg <> 0;
    exit;
  end;

  result := false;
end;

//==============================================================================
//
// P_GetPlayerMeleeRange
//
//==============================================================================
class function TCommonGameDependentActions.P_GetPlayerMeleeRange(const p: Pplayer_t): fixed_t;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
    result :=
{$IFDEF STRIFE}PLAYERMELEERANGE
{$ELSE}MELEERANGE
{$ENDIF}
  else
  begin
    result := p.mo.info.meleerange;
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
class procedure TCommonStateBitActions.A_SetMonsterInfight(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_DONTINFIGHTMONSTERS;
end;

//==============================================================================
//
// A_UnSetMonsterInfight
//
//==============================================================================
class procedure TCommonStateBitActions.A_UnSetMonsterInfight(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_DONTINFIGHTMONSTERS;
end;

//==============================================================================
//
// P_CheckCustomMeleeRange
//
//==============================================================================
class function TCommonGameDependentActions.P_CheckCustomMeleeRange(actor: Pmobj_t; mrange: integer): boolean;
var
  mo: Pmobj_t;
  dist: fixed_t;
begin
  mo := actor.target;
  if mo = nil then
  begin
    result := false;
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(mo, actor) then
  begin
    result := false;
    exit;
  end;

  dist := TMapUtilRoutines.P_AproxDistance(mo.x - actor.x, mo.y - actor.y);

  if dist >= mrange then
  begin
    result := false;
    exit;
  end;

{$IFDEF DOOM_OR_STRIFE}
  // JVAL: 20210207 - Added MF3_EX_MELEECHECKZ
  if actor.flags3_ex and MF3_EX_MELEECHECKZ <> 0 then
{$ENDIF}
  begin
    if mo.z > actor.z + actor.height then
    begin // Target is higher than the attacker
      result := false;
      exit;
    end;

    if actor.z > mo.z + mo.height then
    begin // Attacker is higher
      result := false;
      exit;
    end;
  end;

  result := TSightRoutines.P_CheckSight(actor, actor.target);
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
class function TCommonMovementActions.P_FaceMobj(source: Pmobj_t; target: Pmobj_t; var delta: angle_t): integer;
var
  diff: angle_t;
  angle1: angle_t;
  angle2: angle_t;
begin
  angle1 := source.angle;
  angle2 := TRendererMain.R_PointToAngle2(source.x, source.y, target.x, target.y);
  if angle2 > angle1 then
  begin
    diff := angle2 - angle1;
    if diff > ANG180 then
    begin
      delta := ANGLE_MAX - diff;
      result := 0;
    end
    else
    begin
      delta := diff;
      result := 1;
    end;
  end
  else
  begin
    diff := angle1 - angle2;
    if diff > ANG180 then
    begin
      delta := ANGLE_MAX - diff;
      result := 1;
    end
    else
    begin
      delta := diff;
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
class function TCommonSearchActions.P_CheckFov(t1, t2: Pmobj_t; ffov: angle_t): boolean;
var
  angle, minang, maxang: angle_t;
begin
  angle := TRendererMain.R_PointToAngle2(t1.x, t1.y, t2.x, t2.y);
  minang := t1.angle - ffov div 2;
  maxang := t1.angle + ffov div 2;

  if minang > maxang then
    result := (angle >= minang) or (angle <= maxang)
  else
    result := (angle >= minang) and (angle <= maxang);
end;

//==============================================================================
//
// mbf21: RoughBlockCheck
// [XA] adapted from Hexen -- used by P_RoughTargetSearch
//
//==============================================================================
class function TCommonSearchActionsLocal.RoughBlockCheck(mo: Pmobj_t; index: integer; ffov: angle_t): Pmobj_t;
var
  mobj: Pmobj_t;
  link: Pblocklinkitem_t;
  i: integer;
begin
  link := @TSetupBaseRoutines.blocklinks[index];

  for i := 0 to link.size - 1 do
  begin
    mobj := link.links[i];

    // skip non-shootable actors
    if mobj.flags and MF_COUNTKILL = 0 then
      continue;

    // skip the projectile's owner
    if mobj = mo.target then
      continue;

    // skip actors on the same "team", unless infighting or deathmatching
    if mo.target <> nil then
      if TFriendRoutines.P_BothFriends(mobj, mo.target) and (mobj <> mo.target.target) then
        continue;

    // skip actors outside of specified FOV
    if (ffov > 0) and not TCommonSearchActions.P_CheckFov(mo, mobj, ffov) then
      continue;

    // skip actors not in line of sight
    if not TSightRoutines.P_CheckSight(mo, mobj) then
      continue;

    // all good! return it.
    result := mobj;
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
class function TCommonSearchActions.P_RoughTargetSearch(mo: Pmobj_t; ffov: angle_t; distance: integer): Pmobj_t;
var
  blockX: integer;
  blockY: integer;
  startX, startY: integer;
  blockIndex: integer;
  firstStop: integer;
  secondStop: integer;
  thirdStop: integer;
  finalStop: integer;
  count: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    startX := TEngineMapBlockRoutines.MapBlockIntX(int64(mo.x) - int64(TSetupBaseRoutines.bmaporgx));
    startY := TEngineMapBlockRoutines.MapBlockIntY(int64(mo.y) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    startX := TEngineMapBlockRoutines.MapBlockInt(mo.x - TSetupBaseRoutines.bmaporgx);
    startY := TEngineMapBlockRoutines.MapBlockInt(mo.y - TSetupBaseRoutines.bmaporgy);
  end;

  if (startX >= 0) and (startX < TSetupBaseRoutines.bmapwidth) and (startY >= 0) and (startY < TSetupBaseRoutines.bmapheight) then
  begin
    result := TCommonSearchActionsLocal.RoughBlockCheck(mo, startY * TSetupBaseRoutines.bmapwidth + startX, ffov);
    if result <> nil then
    begin // found a target right away
      exit;
    end;
  end;

  for count := 1 to distance do
  begin
    blockX := startX - count;
    blockY := startY - count;

    if blockY < 0 then
      blockY := 0
    else if blockY >= TSetupBaseRoutines.bmapheight then
      blockY := TSetupBaseRoutines.bmapheight - 1;

    if blockX < 0 then
      blockX := 0
    else if blockX >= TSetupBaseRoutines.bmapwidth then
      blockX := TSetupBaseRoutines.bmapwidth - 1;

    blockIndex := blockY * TSetupBaseRoutines.bmapwidth + blockX;
    firstStop := startX + count;
    if firstStop < 0 then
      continue;

    if firstStop >= TSetupBaseRoutines.bmapwidth then
      firstStop := TSetupBaseRoutines.bmapwidth - 1;

    secondStop := startY + count;
    if secondStop < 0 then
      continue;

    if secondStop >= TSetupBaseRoutines.bmapheight then
      secondStop := TSetupBaseRoutines.bmapheight - 1;

    thirdStop := secondStop * TSetupBaseRoutines.bmapwidth + blockX;
    secondStop := secondStop * TSetupBaseRoutines.bmapwidth + firstStop;
    firstStop := firstStop + blockY * TSetupBaseRoutines.bmapwidth;
    finalStop := blockIndex;

    // Trace the first block section (along the top)
    while blockIndex <= firstStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(mo, blockIndex, ffov);
      if result <> nil then
      begin
        exit;
      end;
      inc(blockIndex);
    end;

    // Trace the second block section (right edge)
    dec(blockIndex);
    while blockIndex <= secondStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(mo, blockIndex, ffov);
      if result <> nil then
      begin
        exit;
      end;
      blockIndex := blockIndex + TSetupBaseRoutines.bmapwidth;
    end;

    // Trace the third block section (bottom edge)
    blockIndex := blockIndex - TSetupBaseRoutines.bmapwidth;
    while blockIndex >= thirdStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(mo, blockIndex, ffov);
      if result <> nil then
      begin
        exit;
      end;
      dec(blockIndex);
    end;

    // Trace the final block section (left edge)
    inc(blockindex);
    while blockIndex > finalStop do
    begin
      result := TCommonSearchActionsLocal.RoughBlockCheck(mo, blockIndex, ffov);
      if result <> nil then
      begin
        exit;
      end;
      blockIndex := blockIndex - TSetupBaseRoutines.bmapwidth;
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

class procedure TCommonGameDependentActions.P_ResolveMBF21Flags(const m: Pmobjinfo_t);
var
  words: TMbf21FlagWords;
begin
  words.Flags := m.flags;
{$IFDEF HERETIC_OR_HEXEN}
  words.Flags2 := m.flags2;
{$ELSE}
  words.Flags2 := 0;
{$ENDIF}
  words.FlagsEx := m.flags_ex;
  words.Flags2Ex := m.flags2_ex;
  words.Flags4Ex := m.flags4_ex;

  TMbf21Flags.Resolve(m.mbf21bits, MBF21_MASKS, words);

  m.flags := words.Flags;
{$IFDEF HERETIC_OR_HEXEN}
  m.flags2 := words.Flags2;
{$ENDIF}
  m.flags_ex := words.FlagsEx;
  m.flags2_ex := words.Flags2Ex;
  m.flags4_ex := words.Flags4Ex;
end;

//==============================================================================
// P_InfightingImmune
//
// mbf21: dehacked infighting groups
//
//==============================================================================
class function TCommonFriendActions.P_InfightingImmune(target, source: Pmobj_t): boolean;
begin
  result :=  // not default behaviour, and same group
    (target.infighting_group <> IG_DEFAULT) and
    (target.infighting_group = source.infighting_group);
end;

//==============================================================================
// P_ProjectileImmune
//
// mbf21: dehacked projectile groups
//
//==============================================================================
class function TCommonFriendActions.P_ProjectileImmune(target, source: Pmobj_t): boolean;
begin
  result :=
    ( // PG_GROUPLESS means no immunity, even to own species
      (target.projectile_group <> PG_GROUPLESS) or
      (target = source)
    ) and
    (
      ( // target type has default behaviour, and things are the same type
        (target.projectile_group = PG_DEFAULT) and
        (source._type = target._type)
      ) or
      ( // target type has special behaviour, and things have the same group
        (target.projectile_group <> PG_DEFAULT) and
        (target.projectile_group = source.projectile_group)
      )
    );
end;

//==============================================================================
// P_SplashImmune
//
// mbf21: dehacked splash groups
//
//==============================================================================
class function TCommonFriendActions.P_SplashImmune(target, spot: Pmobj_t): boolean;
begin
  result := // not default behaviour and same group
    (target.splash_group <> SG_DEFAULT) and
    (target.splash_group = spot.splash_group);
end;

//==============================================================================
//
// P_CheckStateArgs
// JVAL: Check arguments for MBF21 codeprs
//
//==============================================================================
class function TCommonStateParamActions.P_CheckStateArgs(state: Pstate_t): boolean;
var
  deh_action: TActionEntry;
  deh_argcount: integer;
  i: integer;
  tmpargs: array[0..MAX_STATE_ARGS - 1] of integer;
  sargs: string;
begin
  if state = nil then
  begin
    result := false;
    Exit;
  end;

  if state.flags_ex and MF_EX_STATE_ARGS_CHECKED <> 0 then
  begin
    result := state.flags_ex and MF_EX_STATE_ARGS_ERROR = 0;
    Exit;
  end;

  state.flags_ex := state.flags_ex or MF_EX_STATE_ARGS_CHECKED;

  if not TDehBaseRoutines.DEH_ActionEntry(state.action, deh_action) then
  begin
    I_Warning('P_CheckStateArgs(): Unregistered function found in state "%d"'#13#10, [(NativeInt(state) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t)]);
    state.flags_ex := state.flags_ex or MF_EX_STATE_ARGS_ERROR;
    result := false;
    exit;
  end;

  deh_argcount := Length(deh_action.DefaultArguments);

  if state.params <> nil then
  begin
    if state.params.Count = deh_argcount then
    begin
      result := true;
      exit;
    end
    else if state.argsdefined <> 0 then
    begin
      if state.params.Count >= deh_argcount then
      begin
        I_Warning('P_CheckStateArgs(): Action has %d parameters, i.e. more than %d parameters in state "%d"'#13#10, [state.params.Count, deh_argcount, (NativeInt(state) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t)]);
        state.flags_ex := state.flags_ex or MF_EX_STATE_ARGS_ERROR;
        result := false;
        exit;
      end
      else
      begin
        I_Warning('P_CheckStateArgs(): Action has %d parameters, i.e. less than %d parameters in state "%d"'#13#10, [state.params.Count, deh_argcount, (NativeInt(state) - NativeInt(TInfoRoutines.states)) div SizeOf(state_t)]);
        state.flags_ex := state.flags_ex or MF_EX_STATE_ARGS_ERROR;
        result := true;
        exit;
      end;
    end;
  end;

  if deh_argcount = 0 then
  begin
    result := true;
    exit;
  end;

  sargs := '';
  for i := 0 to deh_argcount - 1 do
  begin
    if state.argsdefined and (1 shl i) <> 0 then
      tmpargs[i] := state.args[i]
    else
      tmpargs[i] := deh_action.DefaultArguments[i];
    if i = 0 then
      sargs := TDelphiRoutines.itoa(tmpargs[i])
    else
      sargs := sargs + ', ' + TDelphiRoutines.itoa(tmpargs[i]);
  end;

  // only numbers (the default arguments): the list never asks the evaluator
  state.params := TCustomParamList.Create(sargs, nil);
  result := state.params.Count = deh_argcount;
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
class procedure TCommonSpawnActions.A_SpawnObject(actor: Pmobj_t);
var
  typ, ofs_x, ofs_y, ofs_z, vel_x, vel_y, vel_z: integer;
  angle: Int64;
  an: angle_t;
  fan, dx, dy: integer;
  mo: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  typ := actor.state.params.IntVal[0] - 1;
  if typ < 0 then
    Exit;
  angle := actor.state.params.MBF21FixedVal[1];
  ofs_x := actor.state.params.MBF21FixedVal[2];
  ofs_y := actor.state.params.MBF21FixedVal[3];
  ofs_z := actor.state.params.MBF21FixedVal[4];
  vel_x := actor.state.params.MBF21FixedVal[5];
  vel_y := actor.state.params.MBF21FixedVal[6];
  vel_z := actor.state.params.MBF21FixedVal[7];

  // calculate position offsets
  an := actor.angle + (angle * FRACUNIT) div 360;
  fan := an shr ANGLETOFINESHIFT;
  dx := TEngineFixedRoutines.FixedMul(ofs_x, TEngineTableRoutines.finecosine[fan]) - TEngineFixedRoutines.FixedMul(ofs_y, TEngineTableRoutines.finesine[fan]);
  dy := TEngineFixedRoutines.FixedMul(ofs_x, TEngineTableRoutines.finesine[fan]) + TEngineFixedRoutines.FixedMul(ofs_y, TEngineTableRoutines.finecosine[fan]);

  // spawn it, yo
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x + dx, actor.y + dy, actor.z + ofs_z, typ);
  if mo = nil then
    exit;

  // angle dangle
  mo.angle := an;

  // set velocity
  mo.momx := TEngineFixedRoutines.FixedMul(vel_x, TEngineTableRoutines.finecosine[fan]) - TEngineFixedRoutines.FixedMul(vel_y, TEngineTableRoutines.finesine[fan]);
  mo.momy := TEngineFixedRoutines.FixedMul(vel_x, TEngineTableRoutines.finesine[fan]) + TEngineFixedRoutines.FixedMul(vel_y, TEngineTableRoutines.finecosine[fan]);
  mo.momz := vel_z;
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
class procedure TCommonSpawnActions.A_MonsterProjectile(actor: Pmobj_t);
var
  typ, pitch, spawnofs_xy, spawnofs_z: integer;
  angle: Int64;
  mo: Pmobj_t;
  an: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.target = nil then
    exit;

  typ := actor.state.params.IntVal[0] - 1;
  if typ < 0 then
    exit;
  angle := actor.state.params.MBF21FixedVal[1];
  pitch := actor.state.params.MBF21FixedVal[2];
  spawnofs_xy := actor.state.params.MBF21FixedVal[3];
  spawnofs_z := actor.state.params.MBF21FixedVal[4];

  TEnemyBaseRoutines.A_FaceTarget(actor);
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, typ);
  if mo = nil then
    exit;

  // adjust angle
  mo.angle := mo.angle + (angle * FRACUNIT) div 360;
  an := mo.angle shr ANGLETOFINESHIFT;
  mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);

  // adjust pitch (approximated, using Doom's ye olde
  // finetangent table; same method as monster aim)
  mo.momz := mo.momz + TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.DegToSlope(pitch));

  // adjust position
  an := (actor.angle - ANG90) div ANGLETOFINEUNIT;
  mo.x := mo.x + TEngineFixedRoutines.FixedMul(spawnofs_xy, TEngineTableRoutines.finecosine[an]);
  mo.y := mo.y + TEngineFixedRoutines.FixedMul(spawnofs_xy, TEngineTableRoutines.finesine[an]);
  mo.z := mo.z + spawnofs_z;

  // always set the 'tracer' field, so this pointer
  // can be used to fire seeker missiles at will.
  mo.tracer := actor.target;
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
class procedure TCommonAttackActions.A_MonsterBulletAttack(actor: Pmobj_t);
var
  hspread, vspread, numbullets, damagebase, damagemod: integer;
  aimslope, i, damage, angle, slope: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.target = nil then
    exit;

  hspread := actor.state.params.MBF21FixedVal[0];
  vspread := actor.state.params.MBF21FixedVal[1];
  numbullets := actor.state.params.IntVal[2];
  damagebase := actor.state.params.IntVal[3];
  damagemod := actor.state.params.IntVal[4];

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TSoundRoutines.S_StartSound(actor, actor.info.attacksound);

  aimslope := TMapBaseRoutines.P_AimLineAttack(actor, actor.angle, MISSILERANGE);

  for i := 0 to numbullets - 1 do
  begin
    damage := ((TEngineRandomRoutines.N_Random mod damagemod) + 1) * damagebase;
    angle := actor.angle + TEngineRandomRoutines.P_RandomHitscanAngle(hspread);
    slope := aimslope + TEngineRandomRoutines.P_RandomHitscanSlope(vspread);

    TMapBaseRoutines.P_LineAttack(actor, angle, MISSILERANGE, slope, damage);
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
class procedure TCommonAttackActions.A_MonsterMeleeAttack(actor: Pmobj_t);
var
  damagebase, damagemod, hitsound, range: integer;
  damage: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.target = nil then
    exit;

  damagebase := actor.state.params.IntVal[0];
  damagemod := actor.state.params.IntVal[1];

  if actor.state.params.IsComputed[2] then
    hitsound := actor.state.params.IntVal[2]
  else
  begin
    hitsound := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[2]);
    actor.state.params.IntVal[2] := hitsound;
  end;

  range := actor.state.params.MBF21FixedVal[3];
  if range < 1024 then
    range := range * FRACUNIT;

  if range <= 0 then
  begin
    range := actor.info.meleerange;
    if range = 0 then
      range := MELEERANGE;
  end;

  range := range + actor.target.radius - 20 * FRACUNIT;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if not TCommonGameDependentActions.P_CheckCustomMeleeRange(actor, range) then
    exit;

  if hitsound > 0 then
    TSoundRoutines.S_StartSound(actor, hitsound);

  damage := (TEngineRandomRoutines.N_Random mod damagemod + 1) * damagebase;
  TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
end;

//==============================================================================
//
// A_RadiusDamage
// A parameterized version of A_Explode. Friggin' finally. :P
//   args[0]: Damage (int)
//   args[1]: Radius (also int; no real need for fractional precision here)
//
//==============================================================================
class procedure TCommonDamageActions.A_RadiusDamage(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.target = nil then
    exit;

  TMapBaseRoutines.P_RadiusAttackEx(actor, actor.target, actor.state.params.IntVal[0], actor.state.params.IntVal[1]);
end;

//==============================================================================
//
// A_NoiseAlert
// Alerts nearby monsters (via sound) to the calling actor's target's presence.
//
//==============================================================================
class procedure TCommonSearchActions.A_NoiseAlert(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.P_NoiseAlert(actor.target, actor);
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
class function TCommonDamageActionsLocal.PIT_HealCheck(thing: Pmobj_t): boolean;
var
  maxdist: integer;
  check: boolean;
begin
  if thing.flags and MF_CORPSE = 0 then
  begin
    result := true; // not a monster
    exit;
  end;

  if thing.tics <> -1 then
  begin
    result := true; // not lying still yet
    exit;
  end;

  if thing.info.raisestate = Ord(S_NULL) then
  begin
    result := true; // monster doesn't have a raise state
    exit;
  end;

  maxdist := thing.info.radius + TCommonAttackActionsLocal.healtryradius;

  if (abs(thing.x - TCommonAttackActionsLocal.healtryx) > maxdist) or
     (abs(thing.y - TCommonAttackActionsLocal.healtryy) > maxdist) then
  begin
    result := true; // not actually touching
    exit;
  end;

  TCommonAttackActionsLocal.healcorpsehit := thing;
  TCommonAttackActionsLocal.healcorpsehit.momx := 0;
  TCommonAttackActionsLocal.healcorpsehit.momy := 0;
  TCommonAttackActionsLocal.healcorpsehit.height := TDelphiRoutines._SHL(TCommonAttackActionsLocal.healcorpsehit.height, 2);
  check := TMapBaseRoutines.P_CheckPosition(TCommonAttackActionsLocal.healcorpsehit, TCommonAttackActionsLocal.healcorpsehit.x, TCommonAttackActionsLocal.healcorpsehit.y);
  TCommonAttackActionsLocal.healcorpsehit.height := TDelphiRoutines._SHR2(TCommonAttackActionsLocal.healcorpsehit.height);

  if not check then
    result := true    // doesn't fit here
  else
    result := false;  // got one, so stop checking
end;

//==============================================================================
//
// P_HealCorpse
//
//==============================================================================
class function TCommonDamageActions.P_HealCorpse(actor: Pmobj_t; radius: integer; healstate: integer; healsound: integer): boolean;
var
  xl, xh: integer;
  yl, yh: integer;
  bx, by: integer;
  info: Pmobjinfo_t;
  temp: Pmobj_t;
begin
  if actor.movedir <> Ord(DI_NODIR) then
  begin
    // check for corpses to raise
    TCommonAttackActionsLocal.healtryx := actor.x + actor.info.speed * xspeed[actor.movedir];
    TCommonAttackActionsLocal.healtryy := actor.y + actor.info.speed * yspeed[actor.movedir];

    if TSetupBaseRoutines.internalblockmapformat then
    begin
      xl := TEngineMapBlockRoutines.MapBlockIntX(int64(TCommonAttackActionsLocal.healtryx) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS * 2);
      xh := TEngineMapBlockRoutines.MapBlockIntX(int64(TCommonAttackActionsLocal.healtryx) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS * 2);
      yl := TEngineMapBlockRoutines.MapBlockIntY(int64(TCommonAttackActionsLocal.healtryy) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS * 2);
      yh := TEngineMapBlockRoutines.MapBlockIntY(int64(TCommonAttackActionsLocal.healtryy) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS * 2);
    end
    else
    begin
      xl := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryx - TSetupBaseRoutines.bmaporgx - MAXRADIUS * 2);
      xh := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryx - TSetupBaseRoutines.bmaporgx + MAXRADIUS * 2);
      yl := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryy - TSetupBaseRoutines.bmaporgy - MAXRADIUS * 2);
      yh := TEngineMapBlockRoutines.MapBlockInt(TCommonAttackActionsLocal.healtryy - TSetupBaseRoutines.bmaporgy + MAXRADIUS * 2);
    end;

    TCommonAttackActionsLocal.healerobj := actor;
    TCommonAttackActionsLocal.healtryradius := radius;
    for bx := xl to xh do
    begin
      for by := yl to yh do
      begin
        // Call PIT_HealCheck to check
        // whether object is a corpse
        // that canbe raised.
        if not TMapUtilRoutines.P_BlockThingsIterator(bx, by, TCommonDamageActionsLocal.PIT_HealCheck) then
        begin
          // got one!
          temp := actor.target;
          actor.target := TCommonAttackActionsLocal.healcorpsehit;
          TEnemyBaseRoutines.A_FaceTarget(actor);
          actor.target := temp;

          TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(healstate));
          if healsound > 0 then
            TSoundRoutines.S_StartSound(TCommonAttackActionsLocal.healcorpsehit, healsound);
          info := TCommonAttackActionsLocal.healcorpsehit.info;

          TMobjBaseRoutines.P_SetMobjState(TCommonAttackActionsLocal.healcorpsehit, statenum_t(info.raisestate));

          // phares
          TCommonAttackActionsLocal.healcorpsehit.height := info.height; // fix Ghost bug
          TCommonAttackActionsLocal.healcorpsehit.radius := info.radius; // fix Ghost bug
          TCommonAttackActionsLocal.healcorpsehit.flags := info.flags;
          TCommonAttackActionsLocal.healcorpsehit.flags_ex := info.flags_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags2_ex := info.flags2_ex;
          // Inherit friend flag
          if actor.flags2_ex and MF2_EX_FRIEND = 0 then
            TCommonAttackActionsLocal.healcorpsehit.flags2_ex := TCommonAttackActionsLocal.healcorpsehit.flags2_ex and not MF2_EX_FRIEND
          else
            TCommonAttackActionsLocal.healcorpsehit.flags2_ex := TCommonAttackActionsLocal.healcorpsehit.flags2_ex or MF2_EX_FRIEND;
          TCommonAttackActionsLocal.healcorpsehit.flags3_ex := info.flags3_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags4_ex := info.flags4_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags5_ex := info.flags5_ex;
          TCommonAttackActionsLocal.healcorpsehit.flags6_ex := info.flags6_ex;
          TCommonAttackActionsLocal.healcorpsehit.health := info.spawnhealth;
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
class procedure TCommonDamageActions.A_HealChase(actor: Pmobj_t);
var
  state, sound: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if not actor.state.params.IsComputed[0] then
  begin
    state := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
    actor.state.params.IntVal[0] := state;
  end
  else
    state := actor.state.params.IntVal[0];

  if actor.state.params.IsComputed[2] then
    sound := actor.state.params.IntVal[2]
  else
  begin
    sound := TSoundsRoutines.S_GetSoundNumForName(actor.state.params.StrVal[1]);
    actor.state.params.IntVal[1] := sound;
  end;

  if not P_HealCorpse(actor, actor.radius, state, sound) then
    TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// P_SeekerMissileEx
//
//==============================================================================
class function TCommonSpawnActions.P_SeekerMissileEx(actor: Pmobj_t; var tracer: Pmobj_t; const thresh, turnMax: angle_t;
  const centerseek: boolean): boolean;
var
  dir: integer;
  dist: integer;
  delta: angle_t;
  angle: angle_t;
  target: Pmobj_t;
  speed: fixed_t;
  h2: fixed_t;
begin
  target := tracer;
  speed := TMapUtilRoutines.P_AproxDistance(actor.momx, actor.momy);
  if (target = nil) or (speed = 0) then
  begin
    result := false;
    exit;
  end;

  if target.flags and MF_SHOOTABLE = 0 then
  begin // Target died
    tracer := nil;
    result := false;
    exit;
  end;

  dir := TCommonMovementActions.P_FaceMobj(actor, target, delta);
  if delta > thresh then
  begin
    delta := delta shr 1;
    if delta > turnMax then
      delta := turnMax;
  end;

  if dir <> 0 then
  begin // Turn clockwise
    actor.angle := actor.angle + delta;
  end
  else
  begin // Turn counter clockwise
    actor.angle := actor.angle - delta;
  end;

  angle := actor.angle shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[angle]);
  actor.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[angle]);
  if (actor.z + actor.height < target.z) or
     (target.z + target.height < actor.z) or
     centerseek then
  begin // Need to seek vertically
    dist := TMapUtilRoutines.P_AproxDistance(target.x - actor.x, target.y - actor.y);
    dist := dist div speed;
    if dist < 1 then
      dist := 1;
    if centerseek then
      h2 := target.height div 2
    else
      h2 := 0;
    actor.momz := ((target.z + h2) - (actor.z + actor.height div 2)) div dist;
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
class procedure TCommonSearchActions.A_SeekTracer(actor: Pmobj_t);
var
  threshold, maxturnangle: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  threshold := TEngineTableRoutines.FixedToAngle(actor.state.params.MBF21FixedVal[0]);
  maxturnangle := TEngineTableRoutines.FixedToAngle(actor.state.params.MBF21FixedVal[1]);

  TCommonSpawnActions.P_SeekerMissileEx(actor, actor.tracer, threshold, maxturnangle, true);
end;

//==============================================================================
//
// A_FindTracer
// Search for a valid tracer (seek target), if the calling actor doesn't already have one.
//   args[0]: field-of-view to search in (degrees, in fixed point); if zero, will search in all directions
//   args[1]: distance to search (map blocks, i.e. 128 units)
//
//==============================================================================
class procedure TCommonSearchActions.A_FindTracer(actor: Pmobj_t);
var
  ffov: angle_t;
  dist: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.tracer <> nil then
    exit;

  ffov := TEngineTableRoutines.FixedToAngle(actor.state.params.MBF21FixedVal[0]);
  dist := actor.state.params.IntVal[1];

  actor.tracer := P_RoughTargetSearch(actor, ffov, dist);
end;

//==============================================================================
//
// A_ClearTracer
// Clear current tracer (seek target).
//
//==============================================================================
class procedure TCommonSearchActions.A_ClearTracer(actor: Pmobj_t);
begin
  actor.tracer := nil;
end;

//==============================================================================
//
// A_JumpIfHealthBelow
// Jumps to a state if caller's health is below the specified threshold.
//   args[0]: State to jump to
//   args[1]: Health threshold
//
//==============================================================================
class procedure TCommonJumpActions.A_JumpIfHealthBelow(actor: Pmobj_t);
var
  newstate, health: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  health := actor.state.params.IntVal[1];

  if actor.health < health then
  begin
    if not actor.state.params.IsComputed[0] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
      actor.state.params.IntVal[0] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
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
class procedure TCommonJumpActions.A_JumpIfTargetInSight(actor: Pmobj_t);
var
  newstate: integer;
  ffov: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.target = nil then
    exit;

  ffov := TEngineTableRoutines.FixedToAngle(actor.state.params.MBF21FixedVal[1]);

  // Check FOV first since it's faster
  if (ffov > 0) and not TCommonSearchActions.P_CheckFov(actor, actor.target, ffov) then
    exit;

  if TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    if not actor.state.params.IsComputed[0] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
      actor.state.params.IntVal[0] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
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
class procedure TCommonJumpActions.A_JumpIfTargetCloser(actor: Pmobj_t);
var
  newstate: integer;
  distance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.target = nil then
    exit;

  distance := actor.state.params.MBF21FixedVal[1];

  if distance > TMapUtilRoutines.P_AproxDistance(actor.x - actor.target.x, actor.y - actor.target.y) then
  begin
    if not actor.state.params.IsComputed[0] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
      actor.state.params.IntVal[0] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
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
class procedure TCommonJumpActions.A_JumpIfTracerInSight(actor: Pmobj_t);
var
  newstate: integer;
  ffov: angle_t;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.tracer = nil then
    exit;

  ffov := TEngineTableRoutines.FixedToAngle(actor.state.params.MBF21FixedVal[1]);

  // Check FOV first since it's faster
  if (ffov > 0) and not TCommonSearchActions.P_CheckFov(actor, actor.tracer, ffov) then
    exit;

  if TSightRoutines.P_CheckSight(actor, actor.tracer) then
  begin
    if not actor.state.params.IsComputed[0] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
      actor.state.params.IntVal[0] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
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
class procedure TCommonJumpActions.A_JumpIfTracerCloserMBF21(actor: Pmobj_t);
var
  newstate: integer;
  distance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  if actor.tracer = nil then
    exit;

  distance := actor.state.params.MBF21FixedVal[1];

  if distance > TMapUtilRoutines.P_AproxDistance(actor.x - actor.tracer.x, actor.y - actor.tracer.y) then
  begin
    if not actor.state.params.IsComputed[0] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
      actor.state.params.IntVal[0] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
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
class procedure TCommonGameDependentActionsLocal.P_SetMBF21Flags(const m: Pmobj_t; const bits, mbf21bits: integer);
var
  istransparent: boolean;
  isfriend: boolean;
  isbouncy: boolean;
  istouchy: boolean;
  flags: integer;
begin
  istransparent := bits < 0;
  isfriend := bits and (1 shl 30) <> 0;
  isbouncy := bits and (1 shl 29) <> 0;
  istouchy := bits and (1 shl 28) <> 0;

  flags := bits and MF_MBF21_ENGINE_MASK;

  m.flags := m.flags or flags;

{$IFDEF HEXEN}
  if flags and MF_MBF21_DROPPED <> 0 then
    m.flags2 := m.flags2 or MF2_DROPPED;
{$ENDIF}

{$IFDEF STRIFE}
  if flags and MF_MBF21_SLIDE <> 0 then
    m.flags3_ex := m.flags3_ex or MF3_EX_SLIDE;
{$ENDIF}

  if istransparent then
    m.flags_ex := m.flags_ex or MF_EX_TRANSPARENT;
  if isfriend then
    m.flags2_ex := m.flags2_ex or MF2_EX_FRIEND;
  if isbouncy then
    m.flags3_ex := m.flags3_ex or MF3_EX_BOUNCE;

  if mbf21bits and MF_MBF21_LOGRAV <> 0 then
  begin
    m.flags := m.flags and not MF_NOGRAVITY;
{$IFDEF HERETIC_OR_HEXEN}
    m.flags2 := m.flags2 or MF2_LOGRAV;
{$ENDIF}
    m.flags_ex := m.flags_ex or MF_EX_LOWGRAVITY;
    m.flags2_ex := m.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
  end;

  if mbf21bits and MF_MBF21_SHORTMRANGE <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_SHORTMRANGE;
  end;

  if mbf21bits and MF_MBF21_DMGIGNORED <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_DMGIGNORED;
  end;

  if mbf21bits and MF_MBF21_NORADIUSDMG <> 0 then
  begin
    m.flags_ex := m.flags_ex or MF_EX_NORADIUSDMG;
  end;

  if mbf21bits and MF_MBF21_FORCERADIUSDMG <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_FORCERADIUSDMG;
  end;

  if mbf21bits and MF_MBF21_HIGHERMPROB <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_HIGHERMPROB;
  end;

  if mbf21bits and MF_MBF21_RANGEHALF <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_RANGEHALF;
  end;

  if mbf21bits and MF_MBF21_NOTHRESHOLD <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_NOTHRESHOLD;
  end;

  if mbf21bits and MF_MBF21_LONGMELEE <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_LONGMELEERANGE;
  end;

  if mbf21bits and MF_MBF21_BOSS <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    m.flags2 := m.flags2 or MF2_BOSS;
{$ENDIF}
    m.flags_ex := m.flags_ex or MF_EX_BOSS;
  end;

  if mbf21bits and MF_MBF21_MAP07BOSS1 <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_MAP07BOSS1;
  end;

  if mbf21bits and MF_MBF21_MAP07BOSS2 <> 0 then
  begin
    m.flags4_ex := m.flags4_ex or MF4_EX_MAP07BOSS2;
  end;

  if mbf21bits and MF_MBF21_E1M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex or MF4_EX_E1M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E2M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex or MF4_EX_E2M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E3M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex or MF4_EX_E3M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E4M6BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex or MF4_EX_E4M6BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E4M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex or MF4_EX_E4M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_RIP <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    m.flags2 := m.flags2 or MF2_RIP;
{$ELSE}
    m.flags4_ex := m.flags4_ex or MF4_EX_RIP;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_FULLVOLSOUNDS <> 0 then
  begin
    m.flags2_ex := m.flags2_ex or MF2_EX_FULLVOLDEATH;
    m.flags2_ex := m.flags2_ex or MF2_EX_FULLVOLSEE;
  end;
end;

//==============================================================================
//
// P_UnSetMBF21Flags
//
//==============================================================================
class procedure TCommonGameDependentActionsLocal.P_UnSetMBF21Flags(const m: Pmobj_t; const bits, mbf21bits: integer);
var
  istransparent: boolean;
  isfriend: boolean;
  isbouncy: boolean;
  istouchy: boolean;
  flags: integer;
begin
  istransparent := bits < 0;
  isfriend := bits and (1 shl 30) <> 0;
  isbouncy := bits and (1 shl 29) <> 0;
  istouchy := bits and (1 shl 28) <> 0;

  flags := bits and MF_MBF21_ENGINE_MASK;

  m.flags := m.flags and not flags;

{$IFDEF HEXEN}
  if flags and MF_MBF21_DROPPED <> 0 then
    m.flags2 := m.flags2 and not MF2_DROPPED;
{$ENDIF}

{$IFDEF STRIFE}
  if flags and MF_MBF21_PICKUP <> 0 then
    m.flags3_ex := m.flags3_ex and not MF3_EX_SLIDE;
{$ENDIF}

  if istransparent then
    m.flags_ex := m.flags_ex and not MF_EX_TRANSPARENT;
  if isfriend then
    m.flags2_ex := m.flags2_ex and not MF2_EX_FRIEND;
  if isbouncy then
    m.flags3_ex := m.flags3_ex and not MF3_EX_BOUNCE;

  if mbf21bits and MF_MBF21_LOGRAV <> 0 then
  begin
    m.flags := m.flags and not MF_NOGRAVITY;
{$IFDEF HERETIC_OR_HEXEN}
    m.flags2 := m.flags2 and not MF2_LOGRAV;
{$ENDIF}
    m.flags_ex := m.flags_ex and not MF_EX_LOWGRAVITY;
    m.flags2_ex := m.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
  end;

  if mbf21bits and MF_MBF21_SHORTMRANGE <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_SHORTMRANGE;
  end;

  if mbf21bits and MF_MBF21_DMGIGNORED <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_DMGIGNORED;
  end;

  if mbf21bits and MF_MBF21_NORADIUSDMG <> 0 then
  begin
    m.flags_ex := m.flags_ex and not MF_EX_NORADIUSDMG;
  end;

  if mbf21bits and MF_MBF21_FORCERADIUSDMG <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_FORCERADIUSDMG;
  end;

  if mbf21bits and MF_MBF21_HIGHERMPROB <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_HIGHERMPROB;
  end;

  if mbf21bits and MF_MBF21_RANGEHALF <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_RANGEHALF;
  end;

  if mbf21bits and MF_MBF21_NOTHRESHOLD <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_NOTHRESHOLD;
  end;

  if mbf21bits and MF_MBF21_LONGMELEE <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_LONGMELEERANGE;
  end;

  if mbf21bits and MF_MBF21_BOSS <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    m.flags2 := m.flags2 and not MF2_BOSS;
{$ENDIF}
    m.flags_ex := m.flags_ex and not MF_EX_BOSS;
  end;

  if mbf21bits and MF_MBF21_MAP07BOSS1 <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_MAP07BOSS1;
  end;

  if mbf21bits and MF_MBF21_MAP07BOSS2 <> 0 then
  begin
    m.flags4_ex := m.flags4_ex and not MF4_EX_MAP07BOSS2;
  end;

  if mbf21bits and MF_MBF21_E1M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex and not MF4_EX_E1M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E2M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex and not MF4_EX_E2M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E3M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex and not MF4_EX_E3M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E4M6BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex and not MF4_EX_E4M6BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E4M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    m.flags4_ex := m.flags4_ex and not MF4_EX_E4M8BOSS;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_RIP <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    m.flags2 := m.flags2 and not MF2_RIP;
{$ELSE}
    m.flags4_ex := m.flags4_ex and not MF4_EX_RIP;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_FULLVOLSOUNDS <> 0 then
  begin
    m.flags2_ex := m.flags2_ex and not MF2_EX_FULLVOLDEATH;
    m.flags2_ex := m.flags2_ex and not MF2_EX_FULLVOLSEE;
  end;
end;

//==============================================================================
//
// P_CheckMBF21Flags
//
//==============================================================================
class function TCommonGameDependentActionsLocal.P_CheckMBF21Flags(const m: Pmobj_t; const bits, mbf21bits: integer): boolean;
var
  istransparent: boolean;
  isfriend: boolean;
  isbouncy: boolean;
  istouchy: boolean;
  flags: integer;
begin
  istransparent := bits < 0;
  isfriend := bits and (1 shl 30) <> 0;
  isbouncy := bits and (1 shl 29) <> 0;
  istouchy := bits and (1 shl 28) <> 0;

  flags := bits and MF_MBF21_ENGINE_MASK;

  result := (m.flags and flags = flags);
  if not result then
    exit;

{$IFDEF HEXEN}
  if flags and MF_MBF21_DROPPED <> 0 then
  begin
    result := m.flags2 and MF2_DROPPED <> 0;
    if not result then
      exit;
  end;
{$ENDIF}

{$IFDEF STRIFE}
  if flags and MF_MBF21_SLIDE <> 0 then
  begin
    result := m.flags3_ex and MF3_EX_SLIDE <> 0;
    if not result then
      exit;
  end;

  if flags and MF_MBF21_PICKUP <> 0 then
  begin
    result := m.player <> nil;
    if not result then
      exit;
  end;
{$ENDIF}

  if istransparent then
  begin
    result := m.flags_ex and MF_EX_TRANSPARENT <> 0;
    if not result then
      exit;
  end;

  if isfriend then
  begin
    result := m.flags2_ex and MF2_EX_FRIEND <> 0;
    if not result then
      exit;
  end;

  if isbouncy then
  begin
    result := m.flags3_ex and MF3_EX_BOUNCE = MF3_EX_BOUNCE;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_LOGRAV <> 0 then
  begin
    result :=
      (m.flags and MF_NOGRAVITY = 0) and
{$IFDEF HERETIC_OR_HEXEN}
      (m.flags2 and MF2_LOGRAV <> 0) and
{$ENDIF}
      (m.flags_ex and MF_EX_LOWGRAVITY <> 0) and
      (m.flags2_ex and MF2_EX_MEDIUMGRAVITY = 0);
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_SHORTMRANGE <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_SHORTMRANGE <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_DMGIGNORED <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_DMGIGNORED <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_NORADIUSDMG <> 0 then
  begin
    result := m.flags_ex and MF_EX_NORADIUSDMG <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_FORCERADIUSDMG <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_FORCERADIUSDMG <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_HIGHERMPROB <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_HIGHERMPROB <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_RANGEHALF <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_RANGEHALF <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_NOTHRESHOLD <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_NOTHRESHOLD <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_LONGMELEE <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_LONGMELEERANGE <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_BOSS <> 0 then
  begin
    result :=
{$IFDEF HERETIC_OR_HEXEN}
      (m.flags2 and MF2_BOSS <> 0) and
{$ENDIF}
      (m.flags_ex and MF_EX_BOSS <> 0);
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_MAP07BOSS1 <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_MAP07BOSS1 <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_MAP07BOSS2 <> 0 then
  begin
    result := m.flags4_ex and MF4_EX_MAP07BOSS2 <> 0;
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_E1M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := m.flags4_ex and MF4_EX_E1M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E2M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := m.flags4_ex and MF4_EX_E2M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E3M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := m.flags4_ex and MF4_EX_E3M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E4M6BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := m.flags4_ex and MF4_EX_E4M6BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_E4M8BOSS <> 0 then
  begin
{$IFDEF DOOM}
    result := m.flags4_ex and MF4_EX_E4M8BOSS <> 0;
    if not result then
      exit;
{$ENDIF}
  end;

  if mbf21bits and MF_MBF21_RIP <> 0 then
  begin
{$IFDEF HERETIC_OR_HEXEN}
    result := m.flags2 and MF2_RIP <> 0;
{$ELSE}
    result := m.flags4_ex and MF4_EX_RIP <> 0;
{$ENDIF}
    if not result then
      exit;
  end;

  if mbf21bits and MF_MBF21_FULLVOLSOUNDS <> 0 then
  begin
    result :=
      (m.flags2_ex and MF2_EX_FULLVOLDEATH <> 0) and
      (m.flags2_ex and MF2_EX_FULLVOLSEE <> 0);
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
class procedure TCommonJumpActions.A_JumpIfFlagsSet(actor: Pmobj_t);
var
  newstate: integer;
  bits, mbf21bits: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  bits := actor.state.params.IntVal[1];
  mbf21bits := actor.state.params.IntVal[2];

  if TCommonGameDependentActionsLocal.P_CheckMBF21Flags(actor, bits, mbf21bits) then
  begin
    if not actor.state.params.IsComputed[0] then
    begin
      newstate := TStateNamesRoutines.P_GetStateFromName(actor, actor.state.params.StrVal[0]);
      actor.state.params.IntVal[0] := newstate;
    end
    else
      newstate := actor.state.params.IntVal[0];

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(newstate));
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
class procedure TCommonFlagActions.A_AddFlags(actor: Pmobj_t);
var
  bits, mbf21bits: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  bits := actor.state.params.IntVal[0];
  mbf21bits := actor.state.params.IntVal[1];

  TCommonGameDependentActionsLocal.P_SetMBF21Flags(actor, bits, mbf21bits);
end;

//==============================================================================
//
// A_RemoveFlags
// Removes the specified thing flags from the caller.
//   args[0]: Flag(s) to remove
//   args[1]: MBF21 Flag(s) to remove
//
//==============================================================================
class procedure TCommonFlagActions.A_RemoveFlags(actor: Pmobj_t);
var
  bits, mbf21bits: integer;
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  bits := actor.state.params.IntVal[0];
  mbf21bits := actor.state.params.IntVal[1];

  TCommonGameDependentActionsLocal.P_UnSetMBF21Flags(actor, bits, mbf21bits);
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
class procedure TCommonSpawnActions.A_WeaponProjectile(player: Pplayer_t; psp: Ppspdef_t);
var
  typ, angle, pitch, spawnofs_xy, spawnofs_z: integer;
  mo: Pmobj_t;
  an: integer;
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  if psp.state.params.IntVal[0] = 0 then
    exit;

  typ := psp.state.params.IntVal[0] - 1;
  angle := psp.state.params.MBF21FixedVal[1];
  pitch := psp.state.params.MBF21FixedVal[2];
  spawnofs_xy := psp.state.params.MBF21FixedVal[3];
  spawnofs_z := psp.state.params.MBF21FixedVal[4];

  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, typ);
  if mo = nil then
    exit;

  // adjust angle
  if angle <> 0 then
    mo.angle := mo.angle + Round(angle / 360 * FRACUNIT);
  an := mo.angle div ANGLETOFINEUNIT;
  mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);

  // adjust pitch (approximated, using Doom's ye olde
  // finetangent table; same method as autoaim)
  mo.momz := mo.momz + TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.DegToSlope(pitch));

  // adjust position
  an := (player.mo.angle - ANG90) div ANGLETOFINEUNIT;
  mo.x := mo.x + TEngineFixedRoutines.FixedMul(spawnofs_xy, TEngineTableRoutines.finecosine[an]);
  mo.y := mo.y + TEngineFixedRoutines.FixedMul(spawnofs_xy, TEngineTableRoutines.finesine[an]);
  mo.z := mo.z + spawnofs_z;

  // set tracer to the player's autoaim target,
  // so player seeker missiles prioritizing the
  // baddie the player is actually aiming at. ;)
  mo.tracer := TMapAim.LineTarget;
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
class procedure TCommonAttackActions.A_WeaponBulletAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  hspread, vspread, numbullets, damagebase, damagemod: integer;
  i, damage, angle, slope: integer;
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  hspread := psp.state.params.MBF21FixedVal[0];
  vspread := psp.state.params.MBF21FixedVal[1];
  numbullets := psp.state.params.IntVal[2];
  damagebase := psp.state.params.IntVal[3];
  damagemod := psp.state.params.IntVal[4];

  P_BulletSlope(player.mo);

  for i := 0 to numbullets - 1 do
  begin
    damage := (TEngineRandomRoutines.N_Random mod damagemod + 1) * damagebase;
    angle := player.mo.angle + TEngineRandomRoutines.P_RandomHitscanAngle(hspread);
    slope := TCommonAttackActions.bulletslope + TEngineRandomRoutines.P_RandomHitscanSlope(vspread);

    TMapBaseRoutines.P_LineAttack(player.mo, angle, MISSILERANGE, slope, damage);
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
class procedure TCommonGameDependentActions.A_WeaponMeleeAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  damagebase, damagemod, zerkfactor, hitsound, range: integer;
  angle: angle_t;
  t, slope, damage: integer;
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  damagebase := psp.state.params.IntVal[0];
  damagemod := psp.state.params.IntVal[1];
  zerkfactor := psp.state.params.IntVal[2];
  range := psp.state.params.MBF21FixedVal[4];

  if range = 0 then
  begin
    range := player.mo.info.meleerange;
    if range = 0 then
      range := MELEERANGE;
  end;

  damage := (TEngineRandomRoutines.N_Random mod damagemod + 1) * damagebase;
{$IFDEF DOOM_OR_STRIFE}
  if player.powers[Ord(pw_strength)] > 0 then
{$ENDIF}
{$IFDEF HERETIC}
  if player.powers[Ord(pw_weaponlevel2)] > 0 then
{$ENDIF}
    damage := (damage * zerkfactor) * FRACUNIT;

  // slight randomization; weird vanillaism here. :P
  angle := player.mo.angle;

  t := TEngineRandomRoutines.N_Random;
  angle := angle + TDelphiRoutines._SHL((t - TEngineRandomRoutines.N_Random), 18);

  // make autoaim prefer enemies
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, range, MF2_EX_FRIEND);
  if TMapAim.LineTarget = nil then
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, range);

  // attack, dammit!
  TMapBaseRoutines.P_LineAttack(player.mo, angle, range, slope, damage);

  // missed? ah, welp.
  if TMapAim.LineTarget = nil then
    exit;

  // un-missed!
  if psp.state.params.IsComputed[3] then
    hitsound := psp.state.params.IntVal[3]
  else
  begin
    hitsound := TSoundsRoutines.S_GetSoundNumForName(psp.state.params.StrVal[3]);
    psp.state.params.IntVal[3] := hitsound;
  end;

  if hitsound > 0 then
    TSoundRoutines.S_StartSound(player.mo, hitsound);

  // turn to face target
  player.mo.angle := TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
end;

//==============================================================================
//
// A_WeaponSound
// Plays a sound. Usable from weapons, unlike A_PlaySound
//   args[0]: ID of sound to play
//   args[1]: If 1, play sound at full volume (may be useful in DM?)
//
//==============================================================================
class procedure TCommonSoundActions.A_WeaponSound(player: Pplayer_t; psp: Ppspdef_t);
var
  sndid: integer;
  fullsound: boolean;
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  if psp.state.params.IsComputed[0] then
    sndid := psp.state.params.IntVal[0]
  else
  begin
    sndid := TSoundsRoutines.S_GetSoundNumForName(psp.state.params.StrVal[0]);
    psp.state.params.IntVal[0] := sndid;
  end;

  if sndid > 0 then
  begin
    fullsound := psp.state.params.IntVal[0] <> 0;
    if fullsound then
      TSoundRoutines.S_StartSound(nil, sndid)
    else
      TSoundRoutines.S_StartSound(player.mo, sndid);
  end;
end;

//==============================================================================
//
// A_WeaponAlert
// Alerts monsters to the player's presence. Handy when combined with WPF_SILENT.
//
//==============================================================================
class procedure TCommonSearchActions.A_WeaponAlert(player: Pplayer_t; psp: Ppspdef_t);
begin
  if psp = nil then
    exit;

  TEnemyBaseRoutines.P_NoiseAlert(player.mo, player.mo);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TCommonWeaponActionsLocal = class sealed
  public
    class procedure P_SetPspritePtr(player: Pplayer_t; psp: Ppspdef_t; stnum: statenum_t); static;
  end;

//==============================================================================
//
// P_SetPspritePtr
//
//==============================================================================
class procedure TCommonWeaponActionsLocal.P_SetPspritePtr(player: Pplayer_t; psp: Ppspdef_t; stnum: statenum_t);
var
  position: integer;
begin
  position := TDelphiRoutines.pdiff(psp, @player.psprites[0], SizeOf(pspdef_t));
  TPspriteRoutines.P_SetPsprite(player, position, stnum);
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
class procedure TCommonJumpActions.A_WeaponJump(player: Pplayer_t; psp: Ppspdef_t);
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  if TEngineRandomRoutines.N_Random < psp.state.params.IntVal[1] then
    TCommonWeaponActionsLocal.P_SetPspritePtr(player, psp, statenum_t(psp.state.params.IntVal[0]));
end;

//==============================================================================
//
// A_ConsumeAmmo
// Subtracts ammo from the player's "inventory". 'Nuff said.
//   args[0]: Amount of ammo to consume. If zero, use the weapon's ammo-per-shot amount.
//
//==============================================================================
class procedure TCommonGameDependentActions.A_ConsumeAmmo(player: Pplayer_t; psp: Ppspdef_t);
var
  amount: integer;
  typ: integer;
  winf: Pweaponinfo_t;
{$IFDEF HEXEN}
  i, i1, i2: integer;
{$ENDIF}
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  // don't do dumb things, kids
{$IFDEF DOOM_OR_STRIFE}
  winf := @TItemsState.weaponinfo[Ord(player.readyweapon)];
  typ := Ord(winf.ammo);
  if typ = Ord(am_noammo) then
    exit;
  // use the weapon's ammo-per-shot amount if zero.
  // to subtract zero ammo, don't call this function. ;)
  amount := psp.state.params.IntVal[0];
  if amount <= 0 then
    amount := winf.ammopershot;
{$ENDIF}
{$IFDEF HERETIC}
  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    winf := @TPspriteHState.wpnlev2info[Ord(player.readyweapon)]
  else
    winf := @TPspriteHState.wpnlev1info[Ord(player.readyweapon)];
  typ := Ord(winf.ammo);
  if typ = Ord(am_noammo) then
    exit;
  amount := psp.state.params.IntVal[0];
  if amount <= 0 then
  begin
    if (player.powers[Ord(pw_weaponlevel2)] <> 0) and (TGameSession.DeathMatch = 0) then
      amount := TPspriteGameRules.WeaponAmmoUsePL2[Ord(player.readyweapon)]
    else
      amount := TPspriteGameRules.WeaponAmmoUsePL1[Ord(player.readyweapon)];
  end;
{$ENDIF}
{$IFDEF HEXEN}
  winf := @TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)];
  typ := Ord(winf.mana);
  if typ = Ord(MANA_NONE) then
    exit;
  amount := psp.state.params.IntVal[0];
  if amount <= 0 then
    amount := TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
{$ENDIF}

{$IFDEF HEXEN}
  // subtract ammo, but don't let it get below zero
  if (typ = Ord(MANA_1)) or (typ = Ord(MANA_2)) then
  begin
    i1 := typ;
    i2 := typ;
  end
  else if typ = Ord(MANA_BOTH) then
  begin
    i1 := Ord(MANA_1);
    i2 := Ord(MANA_2);
  end
  else
    exit;
  for i := i1 to i2 do
    if player.mana[i] >= amount then
      player.mana[i] := player.mana[i] - amount
    else
      player.mana[i] := 0;
{$ELSE}
  // subtract ammo, but don't let it get below zero
  if player.ammo[typ] >= amount then
    player.ammo[typ] := player.ammo[typ] - amount
  else
    player.ammo[typ] := 0;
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
class procedure TCommonGameDependentActions.A_CheckAmmo(player: Pplayer_t; psp: Ppspdef_t);
var
  amount: integer;
  typ: integer;
  winf: Pweaponinfo_t;
{$IFDEF HEXEN}
  i, i1, i2: integer;
{$ENDIF}
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  winf := @TItemsState.weaponinfo[Ord(player.readyweapon)];
  typ := Ord(winf.ammo);
  if typ = Ord(am_noammo) then
    exit;
  amount := psp.state.params.IntVal[1];
  if amount <= 0 then
    amount := winf.ammopershot;
{$ENDIF}
{$IFDEF HERETIC}
  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    winf := @TPspriteHState.wpnlev2info[Ord(player.readyweapon)]
  else
    winf := @TPspriteHState.wpnlev1info[Ord(player.readyweapon)];
  typ := Ord(winf.ammo);
  if typ = Ord(am_noammo) then
    exit;
  amount := psp.state.params.IntVal[0];
  if amount <= 0 then
  begin
    if (player.powers[Ord(pw_weaponlevel2)] <> 0) and (TGameSession.DeathMatch = 0) then
      amount := TPspriteGameRules.WeaponAmmoUsePL2[Ord(player.readyweapon)]
    else
      amount := TPspriteGameRules.WeaponAmmoUsePL1[Ord(player.readyweapon)];
  end;
{$ENDIF}
{$IFDEF HEXEN}
  winf := @TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)];
  typ := Ord(winf.mana);
  if typ = Ord(MANA_NONE) then
    exit;
  amount := psp.state.params.IntVal[1];
  if amount <= 0 then
    amount := TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
{$ENDIF}

{$IFDEF HEXEN}
  if (typ = Ord(MANA_1)) or (typ = Ord(MANA_2)) then
  begin
    i1 := typ;
    i2 := typ;
  end
  else if typ = Ord(MANA_BOTH) then
  begin
    i1 := Ord(MANA_1);
    i2 := Ord(MANA_2);
  end
  else
    exit;
  for i := i1 to i2 do
    if player.mana[i] < amount then
    begin
      TCommonWeaponActionsLocal.P_SetPspritePtr(player, psp, statenum_t(psp.state.params.IntVal[0]));
      break;
    end;
{$ELSE}
  if player.ammo[typ] < amount then
    TCommonWeaponActionsLocal.P_SetPspritePtr(player, psp, statenum_t(psp.state.params.IntVal[0]));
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
class procedure TCommonWeaponActions.A_RefireTo(player: Pplayer_t; psp: Ppspdef_t);
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  if ((psp.state.params.IntVal[1] <> 0) or TWeaponBaseActions.P_CheckAmmo(player)) and
    (player.cmd.buttons and BT_ATTACK <> 0) and
    ((player.pendingweapon = wp_nochange) and (player.health > 0)) then
    TCommonWeaponActionsLocal.P_SetPspritePtr(player, psp, statenum_t(psp.state.params.IntVal[0]));
end;

//==============================================================================
//
// A_GunFlashTo
// Sets the weapon flash layer to the specified state.
//   args[0]: State number
//   args[1]: If nonzero, don't change the player actor state
//
//==============================================================================
class procedure TCommonGameDependentActions.A_GunFlashTo(player: Pplayer_t; psp: Ppspdef_t);
var
  pstate: integer;
begin
  if psp = nil then
    exit;

  if not TCommonStateParamActions.P_CheckStateArgs(psp.state) then
    exit;

  if psp.state.params.IntVal[1] <> 0 then
  begin
{$IFDEF DOOM_OR_HERETIC}
    pstate := Ord(S_PLAY_ATK2);
{$ENDIF}
{$IFDEF STRIFE}
    pstate := Ord(S_PLAY_06);
{$ENDIF}
{$IFDEF HEXEN}
    pstate := Ord(PStateAttack[Ord(player._class)]);
{$ENDIF}
    TMobjBaseRoutines.P_SetMobjState(player.mo, statenum_t(pstate));
  end;

  TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), statenum_t(psp.state.params.IntVal[0]));
end;

//==============================================================================
//
// A_SetProjectileGroup(group: string);
//
//==============================================================================
class procedure TCommonFriendActions.A_SetProjectileGroup(actor: Pmobj_t);
var
  group: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  group := TInfoCommonRoutines.Info_ProjectileGroupToInt(actor.state.params.StrVal[0]);
  if group <> IG_INVALID then
    actor.projectile_group := group;
end;

//==============================================================================
//
// A_SetInfightingGroup(group: string);
//
//==============================================================================
class procedure TCommonFriendActions.A_SetInfightingGroup(actor: Pmobj_t);
var
  group: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  group := TInfoCommonRoutines.Info_InfightingGroupToInt(actor.state.params.StrVal[0]);
  if group <> IG_INVALID then
    actor.infighting_group := group;
end;

//==============================================================================
//
// A_SetSplashGroup(group: string);
//
//==============================================================================
class procedure TCommonFriendActions.A_SetSplashGroup(actor: Pmobj_t);
var
  group: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  group := TInfoCommonRoutines.Info_SplashGroupToInt(actor.state.params.StrVal[0]);
  if group <> SG_INVALID then
    actor.splash_group := group;
end;

//==============================================================================
//
// A_Delayfire(tics: integer)
//
//==============================================================================
class procedure TCommonWeaponActions.A_Delayfire(player: Pplayer_t; psp: Ppspdef_t);
var
  tics: integer;
  state: Pstate_t;
  p: Pplayer_t;
begin
  if TCommonFriendActions.PlayerToId(player) >= 0 then
  begin
    p := player;
    state := psp.state;
  end
  else
  begin
    p := Pmobj_t(player).player;
    state := Pmobj_t(player).state;
  end;

  if p = nil then
    exit;

  if state.params = nil then
    tics := TICRATE
  else if state.params.Count < 1 then
    tics := TICRATE
  else
    tics := state.params.IntVal[0];

  p.nextfire := TTickState.LevelTime + tics;
end;

//==============================================================================
//
// A_SetTranslation(trans: string);
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetTranslation(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  actor.translationname := ShortString(actor.state.params.StrVal[0]);
  TRendererTranslations.R_InitMobjTranslation(actor);
end;

//==============================================================================
//
// A_SetBloodColor(color: string);
//
//==============================================================================
class procedure TCommonAppearanceActions.A_SetBloodColor(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateArgs(actor.state) then
    exit;

  actor.bloodcolor := TTranslationBlood.IdForName(actor.state.params.StrVal[0]);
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
class procedure TCommonMovementActions.P_ThrustMobj(actor: Pmobj_t; angle: angle_t; force: fixed_t);
var
  an: angle_t;
begin
  an := angle div ANGLETOFINEUNIT;

  actor.momx := actor.momx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], force);
  actor.momy := actor.momy + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], force);
end;

end.

