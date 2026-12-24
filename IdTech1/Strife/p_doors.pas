//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
// DESCRIPTION:
//    Door animation code (opening/closing)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_doors;

{$I Doom32.inc}

interface

uses
  doomdef,
  p_mobj_h,
  DelphiDoom.Engine.World.SectorSearch,
  p_spec_h,
  p_spec,
  r_defs,
  s_sound,
  sounddata;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TDoorRoutines = class sealed
  public
    //==============================================================================
    //
    // T_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker of a vertical door: advances the door movement and, when it finishes, clears the sector's ceiling data
    ///   and removes the thinker.
    /// </summary>
    class procedure T_VerticalDoor(ADoor: Pvldoor_t); static;

    //==============================================================================
    //
    // EV_DoLockedDoor
    //
    //==============================================================================
    /// <summary>
    ///   Opens a key-locked door for a player holding the required Strife key or card, otherwise shows the missing-key
    ///   message, plays the oof sound and returns 0.
    /// </summary>
    class function EV_DoLockedDoor(ALine: Pline_t; A_type: vldoor_e; AThing: Pmobj_t): integer; static;

    //==============================================================================
    //
    // EV_DoDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a vertical door thinker of the given type on every inactive sector with the line's tag; returns 1 if
    ///   any door was started.
    /// </summary>
    class function EV_DoDoor(ALine: Pline_t; A_type: vldoor_e): integer; static;

    //==============================================================================
    //
    // EV_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Handles a player using a door line: checks the required key or card, shows the message when missing, then
    ///   opens, closes or reverses the door.
    /// </summary>
    class procedure EV_VerticalDoor(ALine: Pline_t; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // EV_SlidingDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts or reverses the sliding door on the line's back sector (only players can reverse a waiting one) and
    ///   begins its animation.
    /// </summary>
    class procedure EV_SlidingDoor(ALine: Pline_t; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // EV_ClearForceFields
    //
    //==============================================================================
    /// <summary>
    ///   Removes the force fields of the tagged sectors: clears the line special and, on special 148 two-sided lines,
    ///   the blocking flag and middle textures.
    /// </summary>
    class function EV_ClearForceFields(ALine: Pline_t): integer; static;

    //==============================================================================
    //
    // EV_RemoteSlidingDoor
    //
    //==============================================================================
    /// <summary>
    ///   Activates the sliding doors of the tagged sectors from a remote line, using the sector's first four lines that
    ///   are sliding door types; returns 1 if any started.
    /// </summary>
    class function EV_RemoteSlidingDoor(ALine: Pline_t; AThing: Pmobj_t): integer; static;

    //==============================================================================
    //
    // P_SpawnDoorCloseIn30
    //
    //==============================================================================
    /// <summary>Spawns a door thinker that closes the sector's door after 30 seconds.</summary>
    class procedure P_SpawnDoorCloseIn30(ASec: Psector_t); static;

    //==============================================================================
    //
    // P_SpawnDoorRaiseIn5Mins
    //
    //==============================================================================
    /// <summary>Spawns a door thinker that raises the sector's door after five minutes.</summary>
    class procedure P_SpawnDoorRaiseIn5Mins(ASec: Psector_t; ASecnum: integer); static;

    //==============================================================================
    //
    // P_InitSlidingDoorFrames
    //
    //==============================================================================
    /// <summary>
    ///   Loads the animation frame texture numbers of every sliding door type at game start, leaving the frames unset
    ///   when the texture is missing.
    /// </summary>
    class procedure P_InitSlidingDoorFrames; static;

    //==============================================================================
    //
    // T_SlidingDoor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker of a sliding door: animates it frame by frame through opening, waiting and closing, clearing line
    ///   blocking when open and removing itself at the end.
    /// </summary>
    class procedure T_SlidingDoor(ADoor: Pslidedoor_t); static;
  end;

implementation

uses
  d_delphi,
  deh_main,
  i_system,
  doomdata,
  d_player,
  g_game,
  m_fixed,
  info_h,
  r_data,
  p_dialog,
  p_tick,
  p_setup,
  p_floor,
  w_wad,
  z_zone,
  DelphiDoom.Thinkers.Door.Types,
  DelphiDoom.Engine.Door.Thinker;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TDoorLocalRoutines = class sealed
  public
    class var
      slideFrames: array[0..MAXSLIDEDOORS - 1] of slideframe_t;
  public
{$WRITEABLECONST ON}
    const
      //
      // villsa [STRIFE]
      //
      // Sliding door name information
      //
      slideFrameNames: array[0..MAXSLIDEDOORS - 1] of slidename_t = (
        // SIGLDR
       (
        frame1: 'SIGLDR01';  // frame1
        frame2: 'SIGLDR02';  // frame2
        frame3: 'SIGLDR03';  // frame3
        frame4: 'SIGLDR04';  // frame4
        frame5: 'SIGLDR05';  // frame5
        frame6: 'SIGLDR06';  // frame6
        frame7: 'SIGLDR07';  // frame7
        frame8: 'SIGLDR08';  // frame8
       ),

        // DORSTN
       (
        frame1: 'DORSTN01';  // frame1
        frame2: 'DORSTN02';  // frame2
        frame3: 'DORSTN03';  // frame3
        frame4: 'DORSTN04';  // frame4
        frame5: 'DORSTN05';  // frame5
        frame6: 'DORSTN06';  // frame6
        frame7: 'DORSTN07';  // frame7
        frame8: 'DORSTN08';  // frame8
       ),

        // DORQTR
       (
        frame1: 'DORQTR01';  // frame1
        frame2: 'DORQTR02';  // frame2
        frame3: 'DORQTR03';  // frame3
        frame4: 'DORQTR04';  // frame4
        frame5: 'DORQTR05';  // frame5
        frame6: 'DORQTR06';  // frame6
        frame7: 'DORQTR07';  // frame7
        frame8: 'DORQTR08';  // frame8
       ),

        // DORCRG
       (
        frame1: 'DORCRG01';  // frame1
        frame2: 'DORCRG02';  // frame2
        frame3: 'DORCRG03';  // frame3
        frame4: 'DORCRG04';  // frame4
        frame5: 'DORCRG05';  // frame5
        frame6: 'DORCRG06';  // frame6
        frame7: 'DORCRG07';  // frame7
        frame8: 'DORCRG08';  // frame8
       ),

        // DORCHN
       (
        frame1: 'DORCHN01';  // frame1
        frame2: 'DORCHN02';  // frame2
        frame3: 'DORCHN03';  // frame3
        frame4: 'DORCHN04';  // frame4
        frame5: 'DORCHN05';  // frame5
        frame6: 'DORCHN06';  // frame6
        frame7: 'DORCHN07';  // frame7
        frame8: 'DORCHN08';  // frame8
       ),

        // DORIRS
       (
        frame1: 'DORIRS01';  // frame1
        frame2: 'DORIRS02';  // frame2
        frame3: 'DORIRS03';  // frame3
        frame4: 'DORIRS04';  // frame4
        frame5: 'DORIRS05';  // frame5
        frame6: 'DORIRS06';  // frame6
        frame7: 'DORIRS07';  // frame7
        frame8: 'DORIRS08';  // frame8
       ),

        // DORALN
       (
        frame1: 'DORALN01';  // frame1
        frame2: 'DORALN02';  // frame2
        frame3: 'DORALN03';  // frame3
        frame4: 'DORALN04';  // frame4
        frame5: 'DORALN05';  // frame5
        frame6: 'DORALN06';  // frame6
        frame7: 'DORALN07';  // frame7
        frame8: 'DORALN08';  // frame8
       ),

       (
        frame1: '';  // frame1
        frame2: '';  // frame2
        frame3: '';  // frame3
        frame4: '';  // frame4
        frame5: '';  // frame5
        frame6: '';  // frame6
        frame7: '';  // frame7
        frame8: '';  // frame8
       )

      );

      //
      // villsa [STRIFE]
      //
      // Sliding door open sounds
      //
      slideOpenSounds: array[0..MAXSLIDEDOORS - 1] of sfxenum_t = (
        sfx_drlmto, sfx_drston, sfx_airlck, sfx_drsmto,
        sfx_drchno, sfx_airlck, sfx_airlck, sfx_None
      );

      //
      // villsa [STRIFE]
      //
      // Sliding door close sounds
      //
      slideCloseSounds: array[0..MAXSLIDEDOORS - 1] of sfxenum_t = (
        sfx_drlmtc, sfx_drston, sfx_airlck, sfx_drsmtc,
        sfx_drchnc, sfx_airlck, sfx_airlck, sfx_None
      );
{$WRITEABLECONST OFF}
  public
    class procedure P_SoundNumForDoor(ADoor: Pvldoor_t); static;
    class function P_FindSlidingDoorType(ALine: Pline_t): integer; static;
  end;

//==============================================================================
//
// VERTICAL DOORS
//
// T_VerticalDoor
//
//==============================================================================
class procedure TDoorRoutines.T_VerticalDoor(ADoor: Pvldoor_t);
begin
  // the state machine of the door is in IdTech1\Thinkers (DelphiDoom.Thinkers.Door.*)
  if TDoorThinkerRoutines.DoorTickClassic(ADoor) then
  begin
    ADoor.sector.ceilingdata := nil;
    TTickRoutines.P_RemoveThinker(@ADoor.thinker); // unlink and free
  end;
end;

//==============================================================================
//
// EV_DoLockedDoor
// Move a locked door up/down
//
// [STRIFE] This game has a crap load of keys. And this function doesn't even
// deal with all of them...
//
//==============================================================================
class function TDoorRoutines.EV_DoLockedDoor(ALine: Pline_t; A_type: vldoor_e; AThing: Pmobj_t): integer;
var
  LP: Pplayer_t;
begin
  LP := AThing.player;

  // only players can open locked doors
  if not Assigned(LP) then
  begin
    result := 0;
    exit;
  end;

  case ALine.special of
    99,
   133:
      begin
        if not LP.cards[Ord(key_IDCard)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id card'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   134,
   135:
      begin
        if not LP.cards[Ord(key_IDBadge)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id badge'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   136,
   137:
      begin
        if not LP.cards[Ord(key_Passcard)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You need a pass card'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   151,
   164:
      begin
        if not LP.cards[Ord(key_GoldKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You need a gold key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   153,
   163:
      begin
        if not LP.cards[Ord(key_SilverKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You need a silver key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   152,
   162:
      begin
        if not LP.cards[Ord(key_BrassKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You need a brass key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   167,
   168:
      begin
        if not LP.cards[Ord(key_SeveredHand)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('Hand print not on file'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   171:
      begin
        if not LP.cards[Ord(key_PrisonKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key to the prison'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   172:
      begin
        if not LP.cards[Ord(key_Power1Key)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   173:
      begin
        if not LP.cards[Ord(key_Power2Key)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   176:
      begin
        if not LP.cards[Ord(key_Power3Key)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   189:
      begin
        if not LP.cards[Ord(key_OracleKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   191:
      begin
        if not LP.cards[Ord(key_MilitaryID)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   192:
      begin
        if not LP.cards[Ord(key_WarehouseKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   223:
      begin
        if not LP.cards[Ord(key_MineKey)] then
        begin
          LP._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

  end;

  result := EV_DoDoor(ALine, A_type);
end;

//==============================================================================
//
// R_SoundNumForDoor
//
// villsa [STRIFE] - new function
// Set sounds associated with door though why
// on earth is this function placed here?
//
// JVAL: changed to P_SoundNumForDoor
//
//==============================================================================
class procedure TDoorLocalRoutines.P_SoundNumForDoor(ADoor: Pvldoor_t);
var
  LI: integer;
  LSector: Psector_t;
  LLine: Pline_t;
  LTexture: Ptexture_t;
  LName: string;
  LC1, LC2: char;
begin
  // set default sounds
  ADoor.opensound := Ord(sfx_drsmto);
  ADoor.closesound := Ord(sfx_drsmtc);

  LSector := ADoor.sector;
  for LI := 0 to LSector.linecount - 1 do
  begin
    LLine := LSector.lines[LI];

    if LLine.flags and ML_TWOSIDED = 0 then
      continue;

    LTexture := TRendererData.textures[TSetupBaseRoutines.sides[LLine.sidenum[0]].toptexture];
    LName := TWadRoutines.char8tostring(LTexture.name);

    if not TDelphiRoutines.Pos1('DOR', LName) then
      continue;

    while length(LName) < 8 do
      LName := LName + ' ';

    LC1 := LName[4];
    LC2 := LName[5];

    // S type
    if LC1 = 'S' then
    begin
      ADoor.opensound := Ord(sfx_drston);
      ADoor.closesound := Ord(sfx_drston);
      exit;
    end;

    // M type
    if LC1 = 'M' then
    begin
      // L subtype
      if LC2 = 'L' then
      begin
        ADoor.opensound := Ord(sfx_drlmto);
        ADoor.closesound := Ord(sfx_drlmtc);
      end
      // S subtype
      else if LC2 = 'S' then
      begin
        ADoor.opensound := Ord(sfx_drsmto);
        ADoor.closesound := Ord(sfx_drsmtc);
      end;
      exit;
    end
    // W type
    else if LC1 = 'W' then
    begin
      // L subtype
      if LC2 = 'L' then
      begin
        ADoor.opensound := Ord(sfx_drlwud);
        ADoor.closesound := Ord(sfx_drlwud);
      end
      // S subtype
      else if LC2 = 'S' then
      begin
        ADoor.opensound := Ord(sfx_drswud);
        ADoor.closesound := Ord(sfx_drswud);
      end;
      exit;
    end;
  end;
end;

//==============================================================================
//
// EV_DoDoor
//
//==============================================================================
class function TDoorRoutines.EV_DoDoor(ALine: Pline_t; A_type: vldoor_e): integer;
var
  LInitial: boolean;
  LSecnum: integer;
  LSec: Psector_t;
  LDoor: Pvldoor_t;
begin
  LSecnum := -1;
  result := 0;

  LInitial := true;
  while (LSecnum >= 0) or LInitial do
  begin
    LInitial := false;
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      break;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, LSec) then
      continue;

    // new door thinker
    result := 1;
    LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LDoor.thinker);
    LSec.ceilingdata := LDoor;

    LDoor.thinker._function.acp1 := @T_VerticalDoor;
    LDoor.sector := LSec;
    LDoor.line := nil;
    TDoorLocalRoutines.P_SoundNumForDoor(LDoor);    // villsa [STRIFE] set door sounds
    // direction, top, speed and sound of the kind: IdTech1\Thinkers
    TDoorThinkerRoutines.DoorInitTagged(LDoor, A_type, VDOORSPEED, VDOORWAIT, false);
  end;
end;

//==============================================================================
//
// EV_ClearForceFields
//
// villsa [STRIFE] new function
//
//==============================================================================
class function TDoorRoutines.EV_ClearForceFields(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
  LI: integer;
  LSecline: Pline_t;
  LInitial: boolean;
  LSn: integer;
begin
  LSecnum := -1;
  result := 0;

  LInitial := true;
  while (LSecnum >= 0) or LInitial do
  begin
    LInitial := false;
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      break;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    ALine.special := 0;
    result := 1;

    // haleyjd 09/18/10: fixed to continue w/linecount == 0, not return
    for LI := 0 to LSec.linecount - 1 do
    begin
      LSecline := LSec.lines[LI];
      if LSecline.flags and ML_TWOSIDED = 0 then
        continue;
      if LSecline.special <> 148 then
        continue;

      LSecline.flags := LSecline.flags and not ML_BLOCKING;
      LSecline.special := 0;

      LSn := LSecline.sidenum[0];
      if LSn >= 0 then
        TSetupBaseRoutines.sides[LSn].midtexture := 0;
      LSn := LSecline.sidenum[1];
      if LSn >= 0 then
        TSetupBaseRoutines.sides[LSn].midtexture := 0;
    end;
  end;
end;

//==============================================================================
//
// EV_VerticalDoor : open a door manually, no tag value
//
// [STRIFE] Tons of new door types were added.
//
//==============================================================================
class procedure TDoorRoutines.EV_VerticalDoor(ALine: Pline_t; AThing: Pmobj_t);
var
  LPlayer: Pplayer_t;
  LSec: Psector_t;
  LDoor: Pvldoor_t;
  LAction: TDoorRetrigger;
begin
  // Check for locks
  LPlayer := AThing.player;

  case ALine.special of
    26, // DR ID Card door
    32: // D1 ID Card door
      begin
        if not Assigned(LPlayer) then
          exit;

        if not LPlayer.cards[Ord(key_IDCard)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id card to open this door'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

    27, // DR Pass Card door
    34: // D1 Pass Card door
      begin
        if not Assigned(LPlayer) then
          exit;

        if not LPlayer.cards[Ord(key_Passcard)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need a pass card key to open this door'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

    28, // DR ID Badge door
    33: // D1 ID Badge door
      begin
        if not Assigned(LPlayer) then
          exit;

        if not LPlayer.cards[Ord(key_IDBadge)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id badge to open this door'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   156, // D1 brass key door
   161: // DR brass key door
      begin
        if not LPlayer.cards[Ord(key_BrassKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need a brass key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   157, // D1 silver key door
   160: // DR silver key door
      begin
        if not LPlayer.cards[Ord(key_SilverKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need a silver key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   158, // D1 gold key door
   159: // DR gold key door
      begin
        if not LPlayer.cards[Ord(key_GoldKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need a gold key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   // villsa [STRIFE] added 09/15/10
   165:
      begin
        LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('That doesn''t seem to work'));
        TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
        exit;
      end;

   166: // DR Hand Print door
      begin
        if not LPlayer.cards[Ord(key_SeveredHand)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('Hand print not on file'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   169: // DR Base key door
      begin
        if not LPlayer.cards[Ord(key_BaseKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   170: // DR Gov's Key door
      begin
        if not LPlayer.cards[Ord(key_GovsKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   190: // DR Order Key door
      begin
        if not LPlayer.cards[Ord(key_OrderKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   205: // DR "Only in retail"
      begin
        LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('THIS AREA IS ONLY AVAILABLE IN THE RETAIL VERSION OF STRIFE'));
        TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
        exit;
      end;

   213: // DR Chalice door
      begin
        if TDialogRoutines.P_PlayerHasItem(LPlayer, MT_INV_CHALICE) = 0 then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need the chalice!'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   217: // DR Core Key door
      begin
        if not LPlayer.cards[Ord(key_CoreKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   221: // DR Mauler Key door
      begin
        if not LPlayer.cards[Ord(key_MaulerKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   224: // DR Chapel Key door
      begin
        if not LPlayer.cards[Ord(key_ChapelKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   225: // DR Catacomb Key door
      begin
        if not LPlayer.cards[Ord(key_CatacombKey)] then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   232: // DR Oracle Pass door
      begin
        if LPlayer.questflags and QF_QUEST18 = 0 then
        begin
          LPlayer._message := ShortString(TDehMainRoutines.DEH_GetString('You need the Oracle Pass!'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

  end;

  // if the wrong side of door is pushed, give oof sound
  if ALine.sidenum[1] = -1 then  // killough
  begin
    TSoundRoutines.S_StartSound(LPlayer.mo, Ord(sfx_oof));  // killough 3/20/98
    exit;
  end;

  // if the sector has an active thinker, use it
  // back sides
  LSec := TSetupBaseRoutines.sides[ALine.sidenum[1]].sector;

  if TSectorSearchRoutines.P_SectorActive(ceiling_special, LSec) then
  begin
    LDoor := LSec.ceilingdata;
    // [STRIFE] Adjusted to handle linetypes handled here by Strife.
    // BUG: Not all door types are checked here. This means that certain
    // door lines are allowed to fall through and start a new thinker on the
    // sector! This is why some doors can become jammed in Strife - stuck in
    // midair, or unable to be opened at all. Multiple thinkers will fight
    // over how to move the door. They should have added a default return if
    // they weren't going to handle this unconditionally...
    // JVAL: Added special 221 from svstrife
    // (the list of the lines that reuse the door is in IdTech1\Thinkers)
    if TDoorThinkerRoutines.DoorRetrigger(ALine.special, LDoor.direction, Assigned(AThing.player), false, LAction) then
    begin
      case LAction of
        TDoorRetrigger.GoUp:
          LDoor.direction := 1; // go back up
        TDoorRetrigger.GoDown:
          LDoor.direction := -1; // start going down immediately
      end;
      exit;
    end;
  end;

  // new door thinker
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LDoor.thinker);
  LSec.ceilingdata := LDoor;
  LDoor.thinker._function.acp1 := @T_VerticalDoor;
  LDoor.sector := LSec;
  LDoor.line := nil;
  TDoorLocalRoutines.P_SoundNumForDoor(LDoor);   // haleyjd 09/15/10: [STRIFE] Get door sounds

  // kind (pretty important to have a default one), speed, top and sound of the
  // special of the line: IdTech1\Thinkers
  if TDoorThinkerRoutines.DoorInitManual(LDoor, ALine.special, VDOORSPEED, VDOORWAIT, false) then
    ALine.special := 0;
end;

//==============================================================================
// P_SpawnDoorCloseIn30
//
// Spawn a door that closes after 30 seconds
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorCloseIn30(ASec: Psector_t);
var
  LDoor: Pvldoor_t;
begin
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LDoor.thinker);

  ASec.ceilingdata := LDoor;
  ASec.special := 0;

  LDoor.thinker._function.acp1 := @T_VerticalDoor;
  LDoor.sector := ASec;
  LDoor.line := nil; // remember line that triggered us
  TDoorThinkerRoutines.DoorInitCloseIn30(LDoor);
end;

//==============================================================================
// P_SpawnDoorRaiseIn5Mins
//
// Spawn a door that opens after 5 minutes
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorRaiseIn5Mins(ASec: Psector_t; ASecnum: integer);
var
  LDoor: Pvldoor_t;
begin
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LDoor.thinker);

  ASec.ceilingdata := LDoor;
  ASec.special := 0;

  LDoor.thinker._function.acp1 := @T_VerticalDoor;
  LDoor.sector := ASec;
  LDoor.line := nil; // remember line that triggered us
  TDoorThinkerRoutines.DoorInitRaiseIn5Mins(LDoor);
end;

// villsa [STRIFE] resurrected sliding doors
//


//==============================================================================
//
// P_InitSlidingDoorFrames
//
// villsa [STRIFE] resurrected
//
// JVAL: Allow missing from IWAD, calls R_CheckTextureNumForName instead of R_TextureNumForName
//
//==============================================================================
class procedure TDoorRoutines.P_InitSlidingDoorFrames;
var
  LI: integer;
begin
  TDelphiRoutines.ZeroMemory(@TDoorLocalRoutines.slideFrames, SizeOf(slideframe_t) * MAXSLIDEDOORS);

  for LI := 0 to MAXSLIDEDOORS - 1 do
  begin
    TDoorLocalRoutines.slideFrames[LI].frames[0] := TRendererData.R_CheckTextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame1));
    if TDoorLocalRoutines.slideFrames[LI].frames[0] = -1 then
    begin
      TDoorLocalRoutines.slideFrames[LI].frames[1] := -1;
      TDoorLocalRoutines.slideFrames[LI].frames[2] := -1;
      TDoorLocalRoutines.slideFrames[LI].frames[3] := -1;
      TDoorLocalRoutines.slideFrames[LI].frames[4] := -1;
      TDoorLocalRoutines.slideFrames[LI].frames[5] := -1;
      TDoorLocalRoutines.slideFrames[LI].frames[6] := -1;
      TDoorLocalRoutines.slideFrames[LI].frames[7] := -1;
    end
    else
    begin
      TDoorLocalRoutines.slideFrames[LI].frames[1] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame2));
      TDoorLocalRoutines.slideFrames[LI].frames[2] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame3));
      TDoorLocalRoutines.slideFrames[LI].frames[3] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame4));
      TDoorLocalRoutines.slideFrames[LI].frames[4] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame5));
      TDoorLocalRoutines.slideFrames[LI].frames[5] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame6));
      TDoorLocalRoutines.slideFrames[LI].frames[6] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame7));
      TDoorLocalRoutines.slideFrames[LI].frames[7] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[LI].frame8));
    end;
  end;
end;

//==============================================================================
//
// P_FindSlidingDoorType
//
// Return index into "slideFrames" array
// for which door type to use
//
// villsa [STRIFE] resurrected
//
//==============================================================================
class function TDoorLocalRoutines.P_FindSlidingDoorType(ALine: Pline_t): integer;
var
  LI: integer;
begin
  for LI := 0 to MAXSLIDEDOORS - 1 do
    if TSetupBaseRoutines.sides[ALine.sidenum[0]].toptexture = TDoorLocalRoutines.slideFrames[LI].frames[0] then
    begin
      result := LI;
      exit;
    end;

  result := -1;
end;

//==============================================================================
//
// T_SlidingDoor
//
// villsa [STRIFE] resurrected
//
//==============================================================================
class procedure TDoorRoutines.T_SlidingDoor(ADoor: Pslidedoor_t);
var
  LSec: Psector_t;
  LSpeed: fixed_t;
  LCheight: fixed_t;
begin
  LSec := ADoor.frontsector;

  case ADoor.status of
    sd_opening:
      begin
        dec(ADoor.timer);
        if ADoor.timer <= 0 then
        begin
          inc(ADoor.frame);
          if ADoor.frame = SNUMFRAMES then
          begin
            // IF DOOR IS DONE OPENING...
            ADoor.line1.flags := ADoor.line1.flags and not ML_BLOCKING;
            ADoor.line2.flags := ADoor.line2.flags and not ML_BLOCKING;

            if ADoor._type = sdt_openOnly then
            begin
              ADoor.frontsector.ceilingdata := nil;
              TTickRoutines.P_RemoveThinker(@ADoor.thinker);
              exit;
            end;

            ADoor.timer := SDOORWAIT;
            ADoor.status := sd_waiting;
          end
          else
          begin
            // IF DOOR NEEDS TO ANIMATE TO NEXT FRAME...
            ADoor.timer := SWAITTICS;

            TSetupBaseRoutines.sides[ADoor.line2.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];

            TSetupBaseRoutines.sides[ADoor.line2.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];

            TSetupBaseRoutines.sides[ADoor.line1.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];

            TSetupBaseRoutines.sides[ADoor.line1.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];
          end;
        end;
      end;

    sd_waiting:
      begin
        // IF DOOR IS DONE WAITING...
        dec(ADoor.timer);
        if ADoor.timer <= -1 then
        begin
          LSec := ADoor.frontsector;

          // CAN DOOR CLOSE?
          if Assigned(LSec.thinglist) then
          begin
            ADoor.timer := SDOORWAIT;
            exit;
          end
          else
          begin
            LCheight := LSec.ceilingheight;
            LSpeed := LCheight - LSec.floorheight - (10 * FRACUNIT);

            // something blocking it?
            if TFloorRoutines.T_MovePlane(LSec, LSpeed, LSec.floorheight, false, 1, -1) = crushed then
            begin
              ADoor.timer := SDOORWAIT;
              exit;
            end
            else
            begin
              // Instantly move plane
              TFloorRoutines.T_MovePlane(LSec, 128 * FRACUNIT, LCheight, false, 1, 1);

              // turn line blocking back on
              ADoor.line1.flags := ADoor.line1.flags or ML_BLOCKING;
              ADoor.line2.flags := ADoor.line2.flags or ML_BLOCKING;

              // play close sound
              TSoundRoutines.S_StartSound(@LSec.soundorg, Ord(TDoorLocalRoutines.slideCloseSounds[ADoor.whichDoorIndex]));

              ADoor.status := sd_closing;
              ADoor.timer := SWAITTICS;
            end;
          end;
        end;
      end;

    sd_closing:
      begin
        dec(ADoor.timer);
        if ADoor.timer <= -1 then
        begin
          dec(ADoor.frame);
          if ADoor.frame < 0 then
          begin
            // IF DOOR IS DONE CLOSING...
            TFloorRoutines.T_MovePlane(LSec, 128 * FRACUNIT, LSec.floorheight, false, 1, -1);
            ADoor.frontsector.ceilingdata := nil;
            TTickRoutines.P_RemoveThinker(@ADoor.thinker);
            exit;
          end
          else
          begin
            // IF DOOR NEEDS TO ANIMATE TO NEXT FRAME...
            ADoor.timer := SWAITTICS;

            TSetupBaseRoutines.sides[ADoor.line2.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];

            TSetupBaseRoutines.sides[ADoor.line2.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];

            TSetupBaseRoutines.sides[ADoor.line1.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];

            TSetupBaseRoutines.sides[ADoor.line1.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[ADoor.whichDoorIndex].frames[ADoor.frame];
          end;
        end;
      end;

  end;
end;

//==============================================================================
//
// EV_RemoteSlidingDoor
//
// villsa [STRIFE] new function
//
//==============================================================================
class function TDoorRoutines.EV_RemoteSlidingDoor(ALine: Pline_t; AThing: Pmobj_t): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
  LI: integer;
  LSecline: Pline_t;
begin
  result := 0;

  LSecnum := -1;
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if Assigned(LSec.ceilingdata) then
      continue;

    // JVAL: Check sector linecount
    if LSec.linecount < 4 then
      continue;

    for LI := 0 to 3 do
    begin
      LSecline := LSec.lines[LI];

      if TDoorLocalRoutines.P_FindSlidingDoorType(LSecline) < 0 then
        continue;

      LSec.renderflags := LSec.renderflags or SRF_NO_INTERPOLATE;
      EV_SlidingDoor(LSecline, AThing);
      result := 1;
    end;
  end;
end;

//==============================================================================
//
// EV_SlidingDoor
//
// villsa [STRIFE]
//
//==============================================================================
class procedure TDoorRoutines.EV_SlidingDoor(ALine: Pline_t; AThing: Pmobj_t);
var
  LSec: Psector_t;
  LDoor: Pslidedoor_t;
  LI: integer;
  LSecline: Pline_t;
  LSide1, LSide2: Pside_t;
begin
  // Make sure door isn't already being animated
  LSec := TSetupBaseRoutines.sides[ALine.sidenum[1]].sector;
  LDoor := nil;
  if Assigned(LSec.ceilingdata) then
  begin
    if not Assigned(AThing.player) then
      exit;

    LDoor := LSec.ceilingdata;

    if LDoor._type = sdt_openAndClose then
    begin
      if LDoor.status = sd_waiting then
      begin
        LDoor.status := sd_closing;
        LDoor.timer := SWAITTICS;    // villsa [STRIFE]
      end
    end
    else
      exit;
  end;

  LSec.renderflags := LSec.renderflags or SRF_NO_INTERPOLATE;

  // Init sliding door vars
  if not Assigned(LDoor) then
  begin
    LDoor := TZoneRoutines.Z_Malloc(SizeOf(slidedoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LDoor.thinker);

    LSec.ceilingdata := LDoor;

    LDoor._type := sdt_openAndClose;
    LDoor.status := sd_opening;
    LDoor.whichDoorIndex := TDoorLocalRoutines.P_FindSlidingDoorType(ALine);

    // villsa [STRIFE] different error message
    if LDoor.whichDoorIndex < 0 then
      I_Error('EV_SlidingDoor(): Textures are not defined for sliding door!');

    TSetupBaseRoutines.sides[ALine.sidenum[0]].midtexture := TSetupBaseRoutines.sides[ALine.sidenum[0]].toptexture;

    // villsa [STRIFE]
    LDoor.line1 := ALine;
    LDoor.line2 := ALine;

    // villsa [STRIFE] this loop assumes that the sliding door is made up
    // of only four linedefs!
    for LI := 0 to 3 do
    begin
      LSecline := LSec.lines[LI];
      if LSecline <> ALine then
      begin
        LSide1 := @TSetupBaseRoutines.sides[LSecline.sidenum[0]];
        LSide2 := @TSetupBaseRoutines.sides[ALine.sidenum[0]];

        if LSide1.toptexture = LSide2.toptexture then
          LDoor.line2 := LSecline;
      end;
    end;

    LDoor.thinker._function.acp1 := @T_SlidingDoor;
    LDoor.timer := SWAITTICS;
    LDoor.frontsector := LSec;
    LDoor.frame := 0;

    // villsa [STRIFE] preset flags
    LDoor.line1.flags := LDoor.line1.flags or ML_BLOCKING;
    LDoor.line2.flags := LDoor.line2.flags or ML_BLOCKING;

    // villsa [STRIFE] set the closing sector
    TFloorRoutines.T_MovePlane(
            LDoor.frontsector,
            128 * FRACUNIT,
            TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LDoor.frontsector),
            false,
            1,
            1);

    // villsa [STRIFE] play open sound
    TSoundRoutines.S_StartSound(@LDoor.frontsector.soundorg, Ord(TDoorLocalRoutines.slideOpenSounds[LDoor.whichDoorIndex]));
  end;
end;

end.
