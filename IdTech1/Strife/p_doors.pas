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

{$I Doom32.inc}

unit p_doors;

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
    class procedure T_VerticalDoor(door: Pvldoor_t); static;

    //==============================================================================
    //
    // EV_DoLockedDoor
    //
    //==============================================================================
    /// <summary>
    ///   Opens a key-locked door for a player holding the required Strife key or card, otherwise shows the missing-key
    ///   message, plays the oof sound and returns 0.
    /// </summary>
    class function EV_DoLockedDoor(line: Pline_t; _type: vldoor_e; thing: Pmobj_t): integer; static;

    //==============================================================================
    //
    // EV_DoDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a vertical door thinker of the given type on every inactive sector with the line's tag; returns 1 if
    ///   any door was started.
    /// </summary>
    class function EV_DoDoor(line: Pline_t; _type: vldoor_e): integer; static;

    //==============================================================================
    //
    // EV_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Handles a player using a door line: checks the required key or card, shows the message when missing, then
    ///   opens, closes or reverses the door.
    /// </summary>
    class procedure EV_VerticalDoor(line: Pline_t; thing: Pmobj_t); static;

    //==============================================================================
    //
    // EV_SlidingDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts or reverses the sliding door on the line's back sector (only players can reverse a waiting one) and
    ///   begins its animation.
    /// </summary>
    class procedure EV_SlidingDoor(line: Pline_t; thing: Pmobj_t); static;

    //==============================================================================
    //
    // EV_ClearForceFields
    //
    //==============================================================================
    /// <summary>
    ///   Removes the force fields of the tagged sectors: clears the line special and, on special 148 two-sided lines,
    ///   the blocking flag and middle textures.
    /// </summary>
    class function EV_ClearForceFields(line: Pline_t): integer; static;

    //==============================================================================
    //
    // EV_RemoteSlidingDoor
    //
    //==============================================================================
    /// <summary>
    ///   Activates the sliding doors of the tagged sectors from a remote line, using the sector's first four lines that
    ///   are sliding door types; returns 1 if any started.
    /// </summary>
    class function EV_RemoteSlidingDoor(line: Pline_t; thing: Pmobj_t): integer; static;

    //==============================================================================
    //
    // P_SpawnDoorCloseIn30
    //
    //==============================================================================
    /// <summary>Spawns a door thinker that closes the sector's door after 30 seconds.</summary>
    class procedure P_SpawnDoorCloseIn30(sec: Psector_t); static;

    //==============================================================================
    //
    // P_SpawnDoorRaiseIn5Mins
    //
    //==============================================================================
    /// <summary>Spawns a door thinker that raises the sector's door after five minutes.</summary>
    class procedure P_SpawnDoorRaiseIn5Mins(sec: Psector_t; secnum: integer); static;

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
    class procedure T_SlidingDoor(door: Pslidedoor_t); static;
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
    class procedure P_SoundNumForDoor(door: Pvldoor_t); static;
    class function P_FindSlidingDoorType(line: Pline_t): integer; static;
  end;

//==============================================================================
//
// VERTICAL DOORS
//
// T_VerticalDoor
//
//==============================================================================
class procedure TDoorRoutines.T_VerticalDoor(door: Pvldoor_t);
begin
  // the state machine of the door is in IdTech1\Thinkers (DelphiDoom.Thinkers.Door.*)
  if TDoorThinkerRoutines.DoorTickClassic(door) then
  begin
    door.sector.ceilingdata := nil;
    TTickRoutines.P_RemoveThinker(@door.thinker); // unlink and free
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
class function TDoorRoutines.EV_DoLockedDoor(line: Pline_t; _type: vldoor_e; thing: Pmobj_t): integer;
var
  p: Pplayer_t;
begin
  p := thing.player;

  // only players can open locked doors
  if p = nil then
  begin
    result := 0;
    exit;
  end;

  case line.special of
    99,
   133:
      begin
        if not p.cards[Ord(key_IDCard)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id card'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   134,
   135:
      begin
        if not p.cards[Ord(key_IDBadge)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id badge'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   136,
   137:
      begin
        if not p.cards[Ord(key_Passcard)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You need a pass card'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   151,
   164:
      begin
        if not p.cards[Ord(key_GoldKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You need a gold key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   153,
   163:
      begin
        if not p.cards[Ord(key_SilverKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You need a silver key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   152,
   162:
      begin
        if not p.cards[Ord(key_BrassKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You need a brass key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   167,
   168:
      begin
        if not p.cards[Ord(key_SeveredHand)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('Hand print not on file'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   171:
      begin
        if not p.cards[Ord(key_PrisonKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key to the prison'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   172:
      begin
        if not p.cards[Ord(key_Power1Key)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   173:
      begin
        if not p.cards[Ord(key_Power2Key)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   176:
      begin
        if not p.cards[Ord(key_Power3Key)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   189:
      begin
        if not p.cards[Ord(key_OracleKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   191:
      begin
        if not p.cards[Ord(key_MilitaryID)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   192:
      begin
        if not p.cards[Ord(key_WarehouseKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   223:
      begin
        if not p.cards[Ord(key_MineKey)] then
        begin
          p._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

  end;

  result := EV_DoDoor(line, _type);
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
class procedure TDoorLocalRoutines.P_SoundNumForDoor(door: Pvldoor_t);
var
  i: integer;
  sector: Psector_t;
  line: Pline_t;
  texture: Ptexture_t;
  name: string;
  c1, c2: char;
begin
  // set default sounds
  door.opensound := Ord(sfx_drsmto);
  door.closesound := Ord(sfx_drsmtc);

  sector := door.sector;
  for i := 0 to sector.linecount - 1 do
  begin
    line := sector.lines[i];

    if line.flags and ML_TWOSIDED = 0 then
      continue;

    texture := TRendererData.textures[TSetupBaseRoutines.sides[line.sidenum[0]].toptexture];
    name := TWadRoutines.char8tostring(texture.name);

    if not TDelphiRoutines.Pos1('DOR', name) then
      continue;

    while length(name) < 8 do
      name := name + ' ';

    c1 := name[4];
    c2 := name[5];

    // S type
    if c1 = 'S' then
    begin
      door.opensound := Ord(sfx_drston);
      door.closesound := Ord(sfx_drston);
      exit;
    end;

    // M type
    if c1 = 'M' then
    begin
      // L subtype
      if c2 = 'L' then
      begin
        door.opensound := Ord(sfx_drlmto);
        door.closesound := Ord(sfx_drlmtc);
      end
      // S subtype
      else if c2 = 'S' then
      begin
        door.opensound := Ord(sfx_drsmto);
        door.closesound := Ord(sfx_drsmtc);
      end;
      exit;
    end
    // W type
    else if c1 = 'W' then
    begin
      // L subtype
      if c2 = 'L' then
      begin
        door.opensound := Ord(sfx_drlwud);
        door.closesound := Ord(sfx_drlwud);
      end
      // S subtype
      else if c2 = 'S' then
      begin
        door.opensound := Ord(sfx_drswud);
        door.closesound := Ord(sfx_drswud);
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
class function TDoorRoutines.EV_DoDoor(line: Pline_t; _type: vldoor_e): integer;
var
  initial: boolean;
  secnum: integer;
  sec: Psector_t;
  door: Pvldoor_t;
begin
  secnum := -1;
  result := 0;

  initial := true;
  while (secnum >= 0) or initial do
  begin
    initial := false;
    secnum := TSpecBaseRoutines.P_FindSectorFromLineTag(line, secnum);
    if secnum < 0 then
      break;

    sec := @TSetupBaseRoutines.sectors[secnum];
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, sec) then
      continue;

    // new door thinker
    result := 1;
    door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@door.thinker);
    sec.ceilingdata := door;

    door.thinker._function.acp1 := @T_VerticalDoor;
    door.sector := sec;
    door.line := nil;
    TDoorLocalRoutines.P_SoundNumForDoor(door);    // villsa [STRIFE] set door sounds
    // direction, top, speed and sound of the kind: IdTech1\Thinkers
    TDoorThinkerRoutines.DoorInitTagged(door, _type, VDOORSPEED, VDOORWAIT, false);
  end;
end;

//==============================================================================
//
// EV_ClearForceFields
//
// villsa [STRIFE] new function
//
//==============================================================================
class function TDoorRoutines.EV_ClearForceFields(line: Pline_t): integer;
var
  secnum: integer;
  sec: Psector_t;
  i: integer;
  secline: Pline_t;
  initial: boolean;
  sn: integer;
begin
  secnum := -1;
  result := 0;

  initial := true;
  while (secnum >= 0) or initial do
  begin
    initial := false;
    secnum := TSpecBaseRoutines.P_FindSectorFromLineTag(line, secnum);
    if secnum < 0 then
      break;

    sec := @TSetupBaseRoutines.sectors[secnum];

    line.special := 0;
    result := 1;

    // haleyjd 09/18/10: fixed to continue w/linecount == 0, not return
    for i := 0 to sec.linecount - 1 do
    begin
      secline := sec.lines[i];
      if secline.flags and ML_TWOSIDED = 0 then
        continue;
      if secline.special <> 148 then
        continue;

      secline.flags := secline.flags and not ML_BLOCKING;
      secline.special := 0;

      sn := secline.sidenum[0];
      if sn >= 0 then
        TSetupBaseRoutines.sides[sn].midtexture := 0;
      sn := secline.sidenum[1];
      if sn >= 0 then
        TSetupBaseRoutines.sides[sn].midtexture := 0;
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
class procedure TDoorRoutines.EV_VerticalDoor(line: Pline_t; thing: Pmobj_t);
var
  player: Pplayer_t;
  sec: Psector_t;
  door: Pvldoor_t;
  action: TDoorRetrigger;
begin
  // Check for locks
  player := thing.player;

  case line.special of
    26, // DR ID Card door
    32: // D1 ID Card door
      begin
        if player = nil then
          exit;

        if not player.cards[Ord(key_IDCard)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id card to open this door'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

    27, // DR Pass Card door
    34: // D1 Pass Card door
      begin
        if player = nil then
          exit;

        if not player.cards[Ord(key_Passcard)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need a pass card key to open this door'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

    28, // DR ID Badge door
    33: // D1 ID Badge door
      begin
        if player = nil then
          exit;

        if not player.cards[Ord(key_IDBadge)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need an id badge to open this door'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   156, // D1 brass key door
   161: // DR brass key door
      begin
        if not player.cards[Ord(key_BrassKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need a brass key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   157, // D1 silver key door
   160: // DR silver key door
      begin
        if not player.cards[Ord(key_SilverKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need a silver key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   158, // D1 gold key door
   159: // DR gold key door
      begin
        if not player.cards[Ord(key_GoldKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need a gold key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   // villsa [STRIFE] added 09/15/10
   165:
      begin
        player._message := ShortString(TDehMainRoutines.DEH_GetString('That doesn''t seem to work'));
        TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
        exit;
      end;

   166: // DR Hand Print door
      begin
        if not player.cards[Ord(key_SeveredHand)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('Hand print not on file'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   169: // DR Base key door
      begin
        if not player.cards[Ord(key_BaseKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   170: // DR Gov's Key door
      begin
        if not player.cards[Ord(key_GovsKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   190: // DR Order Key door
      begin
        if not player.cards[Ord(key_OrderKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   205: // DR "Only in retail"
      begin
        player._message := ShortString(TDehMainRoutines.DEH_GetString('THIS AREA IS ONLY AVAILABLE IN THE RETAIL VERSION OF STRIFE'));
        TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
        exit;
      end;

   213: // DR Chalice door
      begin
        if TDialogRoutines.P_PlayerHasItem(player, MT_INV_CHALICE) = 0 then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need the chalice!'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   217: // DR Core Key door
      begin
        if not player.cards[Ord(key_CoreKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   221: // DR Mauler Key door
      begin
        if not player.cards[Ord(key_MaulerKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   224: // DR Chapel Key door
      begin
        if not player.cards[Ord(key_ChapelKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   225: // DR Catacomb Key door
      begin
        if not player.cards[Ord(key_CatacombKey)] then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You don''t have the key'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

   232: // DR Oracle Pass door
      begin
        if player.questflags and QF_QUEST18 = 0 then
        begin
          player._message := ShortString(TDehMainRoutines.DEH_GetString('You need the Oracle Pass!'));
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          exit;
        end;
      end;

  end;

  // if the wrong side of door is pushed, give oof sound
  if line.sidenum[1] = -1 then  // killough
  begin
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));  // killough 3/20/98
    exit;
  end;

  // if the sector has an active thinker, use it
  // back sides
  sec := TSetupBaseRoutines.sides[line.sidenum[1]].sector;

  if TSectorSearchRoutines.P_SectorActive(ceiling_special, sec) then
  begin
    door := sec.ceilingdata;
    // [STRIFE] Adjusted to handle linetypes handled here by Strife.
    // BUG: Not all door types are checked here. This means that certain
    // door lines are allowed to fall through and start a new thinker on the
    // sector! This is why some doors can become jammed in Strife - stuck in
    // midair, or unable to be opened at all. Multiple thinkers will fight
    // over how to move the door. They should have added a default return if
    // they weren't going to handle this unconditionally...
    // JVAL: Added special 221 from svstrife
    // (the list of the lines that reuse the door is in IdTech1\Thinkers)
    if TDoorThinkerRoutines.DoorRetrigger(line.special, door.direction, thing.player <> nil, false, action) then
    begin
      case action of
        TDoorRetrigger.GoUp:
          door.direction := 1; // go back up
        TDoorRetrigger.GoDown:
          door.direction := -1; // start going down immediately
      end;
      exit;
    end;
  end;

  // new door thinker
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@door.thinker);
  sec.ceilingdata := door;
  door.thinker._function.acp1 := @T_VerticalDoor;
  door.sector := sec;
  door.line := nil;
  TDoorLocalRoutines.P_SoundNumForDoor(door);   // haleyjd 09/15/10: [STRIFE] Get door sounds

  // kind (pretty important to have a default one), speed, top and sound of the
  // special of the line: IdTech1\Thinkers
  if TDoorThinkerRoutines.DoorInitManual(door, line.special, VDOORSPEED, VDOORWAIT, false) then
    line.special := 0;
end;

//==============================================================================
// P_SpawnDoorCloseIn30
//
// Spawn a door that closes after 30 seconds
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorCloseIn30(sec: Psector_t);
var
  door: Pvldoor_t;
begin
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@door.thinker);

  sec.ceilingdata := door;
  sec.special := 0;

  door.thinker._function.acp1 := @T_VerticalDoor;
  door.sector := sec;
  door.line := nil; // remember line that triggered us
  TDoorThinkerRoutines.DoorInitCloseIn30(door);
end;

//==============================================================================
// P_SpawnDoorRaiseIn5Mins
//
// Spawn a door that opens after 5 minutes
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorRaiseIn5Mins(sec: Psector_t; secnum: integer);
var
  door: Pvldoor_t;
begin
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@door.thinker);

  sec.ceilingdata := door;
  sec.special := 0;

  door.thinker._function.acp1 := @T_VerticalDoor;
  door.sector := sec;
  door.line := nil; // remember line that triggered us
  TDoorThinkerRoutines.DoorInitRaiseIn5Mins(door);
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
  i: integer;
begin
  TDelphiRoutines.ZeroMemory(@TDoorLocalRoutines.slideFrames, SizeOf(slideframe_t) * MAXSLIDEDOORS);

  for i := 0 to MAXSLIDEDOORS - 1 do
  begin
    TDoorLocalRoutines.slideFrames[i].frames[0] := TRendererData.R_CheckTextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame1));
    if TDoorLocalRoutines.slideFrames[i].frames[0] = -1 then
    begin
      TDoorLocalRoutines.slideFrames[i].frames[1] := -1;
      TDoorLocalRoutines.slideFrames[i].frames[2] := -1;
      TDoorLocalRoutines.slideFrames[i].frames[3] := -1;
      TDoorLocalRoutines.slideFrames[i].frames[4] := -1;
      TDoorLocalRoutines.slideFrames[i].frames[5] := -1;
      TDoorLocalRoutines.slideFrames[i].frames[6] := -1;
      TDoorLocalRoutines.slideFrames[i].frames[7] := -1;
    end
    else
    begin
      TDoorLocalRoutines.slideFrames[i].frames[1] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame2));
      TDoorLocalRoutines.slideFrames[i].frames[2] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame3));
      TDoorLocalRoutines.slideFrames[i].frames[3] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame4));
      TDoorLocalRoutines.slideFrames[i].frames[4] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame5));
      TDoorLocalRoutines.slideFrames[i].frames[5] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame6));
      TDoorLocalRoutines.slideFrames[i].frames[6] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame7));
      TDoorLocalRoutines.slideFrames[i].frames[7] := TRendererData.R_TextureNumForName(TDehMainRoutines.DEH_GetString(TDoorLocalRoutines.slideFrameNames[i].frame8));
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
class function TDoorLocalRoutines.P_FindSlidingDoorType(line: Pline_t): integer;
var
  i: integer;
begin
  for i := 0 to MAXSLIDEDOORS - 1 do
    if TSetupBaseRoutines.sides[line.sidenum[0]].toptexture = TDoorLocalRoutines.slideFrames[i].frames[0] then
    begin
      result := i;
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
class procedure TDoorRoutines.T_SlidingDoor(door: Pslidedoor_t);
var
  sec: Psector_t;
  speed: fixed_t;
  cheight: fixed_t;
begin
  sec := door.frontsector;

  case door.status of
    sd_opening:
      begin
        dec(door.timer);
        if door.timer <= 0 then
        begin
          inc(door.frame);
          if door.frame = SNUMFRAMES then
          begin
            // IF DOOR IS DONE OPENING...
            door.line1.flags := door.line1.flags and not ML_BLOCKING;
            door.line2.flags := door.line2.flags and not ML_BLOCKING;

            if door._type = sdt_openOnly then
            begin
              door.frontsector.ceilingdata := nil;
              TTickRoutines.P_RemoveThinker(@door.thinker);
              exit;
            end;

            door.timer := SDOORWAIT;
            door.status := sd_waiting;
          end
          else
          begin
            // IF DOOR NEEDS TO ANIMATE TO NEXT FRAME...
            door.timer := SWAITTICS;

            TSetupBaseRoutines.sides[door.line2.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];

            TSetupBaseRoutines.sides[door.line2.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];

            TSetupBaseRoutines.sides[door.line1.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];

            TSetupBaseRoutines.sides[door.line1.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];
          end;
        end;
      end;

    sd_waiting:
      begin
        // IF DOOR IS DONE WAITING...
        dec(door.timer);
        if door.timer <= -1 then
        begin
          sec := door.frontsector;

          // CAN DOOR CLOSE?
          if sec.thinglist <> nil then
          begin
            door.timer := SDOORWAIT;
            exit;
          end
          else
          begin
            cheight := sec.ceilingheight;
            speed := cheight - sec.floorheight - (10 * FRACUNIT);

            // something blocking it?
            if TFloorRoutines.T_MovePlane(sec, speed, sec.floorheight, false, 1, -1) = crushed then
            begin
              door.timer := SDOORWAIT;
              exit;
            end
            else
            begin
              // Instantly move plane
              TFloorRoutines.T_MovePlane(sec, 128 * FRACUNIT, cheight, false, 1, 1);

              // turn line blocking back on
              door.line1.flags := door.line1.flags or ML_BLOCKING;
              door.line2.flags := door.line2.flags or ML_BLOCKING;

              // play close sound
              TSoundRoutines.S_StartSound(@sec.soundorg, Ord(TDoorLocalRoutines.slideCloseSounds[door.whichDoorIndex]));

              door.status := sd_closing;
              door.timer := SWAITTICS;
            end;
          end;
        end;
      end;

    sd_closing:
      begin
        dec(door.timer);
        if door.timer <= -1 then
        begin
          dec(door.frame);
          if door.frame < 0 then
          begin
            // IF DOOR IS DONE CLOSING...
            TFloorRoutines.T_MovePlane(sec, 128 * FRACUNIT, sec.floorheight, false, 1, -1);
            door.frontsector.ceilingdata := nil;
            TTickRoutines.P_RemoveThinker(@door.thinker);
            exit;
          end
          else
          begin
            // IF DOOR NEEDS TO ANIMATE TO NEXT FRAME...
            door.timer := SWAITTICS;

            TSetupBaseRoutines.sides[door.line2.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];

            TSetupBaseRoutines.sides[door.line2.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];

            TSetupBaseRoutines.sides[door.line1.sidenum[0]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];

            TSetupBaseRoutines.sides[door.line1.sidenum[1]].midtexture :=
                    TDoorLocalRoutines.slideFrames[door.whichDoorIndex].frames[door.frame];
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
class function TDoorRoutines.EV_RemoteSlidingDoor(line: Pline_t; thing: Pmobj_t): integer;
var
  secnum: integer;
  sec: Psector_t;
  i: integer;
  secline: Pline_t;
begin
  result := 0;

  secnum := -1;
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(line, secnum) >= 0 do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];
    if sec.ceilingdata <> nil then
      continue;

    // JVAL: Check sector linecount
    if sec.linecount < 4 then
      continue;

    for i := 0 to 3 do
    begin
      secline := sec.lines[i];

      if TDoorLocalRoutines.P_FindSlidingDoorType(secline) < 0 then
        continue;

      sec.renderflags := sec.renderflags or SRF_NO_INTERPOLATE;
      EV_SlidingDoor(secline, thing);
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
class procedure TDoorRoutines.EV_SlidingDoor(line: Pline_t; thing: Pmobj_t);
var
  sec: Psector_t;
  door: Pslidedoor_t;
  i: integer;
  secline: Pline_t;
  side1, side2: Pside_t;
begin
  // Make sure door isn't already being animated
  sec := TSetupBaseRoutines.sides[line.sidenum[1]].sector;
  door := nil;
  if sec.ceilingdata <> nil then
  begin
    if thing.player = nil then
      exit;

    door := sec.ceilingdata;

    if door._type = sdt_openAndClose then
    begin
      if door.status = sd_waiting then
      begin
        door.status := sd_closing;
        door.timer := SWAITTICS;    // villsa [STRIFE]
      end
    end
    else
      exit;
  end;

  sec.renderflags := sec.renderflags or SRF_NO_INTERPOLATE;

  // Init sliding door vars
  if door = nil then
  begin
    door := TZoneRoutines.Z_Malloc(SizeOf(slidedoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@door.thinker);

    sec.ceilingdata := door;

    door._type := sdt_openAndClose;
    door.status := sd_opening;
    door.whichDoorIndex := TDoorLocalRoutines.P_FindSlidingDoorType(line);

    // villsa [STRIFE] different error message
    if door.whichDoorIndex < 0 then
      I_Error('EV_SlidingDoor(): Textures are not defined for sliding door!');

    TSetupBaseRoutines.sides[line.sidenum[0]].midtexture := TSetupBaseRoutines.sides[line.sidenum[0]].toptexture;

    // villsa [STRIFE]
    door.line1 := line;
    door.line2 := line;

    // villsa [STRIFE] this loop assumes that the sliding door is made up
    // of only four linedefs!
    for i := 0 to 3 do
    begin
      secline := sec.lines[i];
      if secline <> line then
      begin
        side1 := @TSetupBaseRoutines.sides[secline.sidenum[0]];
        side2 := @TSetupBaseRoutines.sides[line.sidenum[0]];

        if side1.toptexture = side2.toptexture then
          door.line2 := secline;
      end;
    end;

    door.thinker._function.acp1 := @T_SlidingDoor;
    door.timer := SWAITTICS;
    door.frontsector := sec;
    door.frame := 0;

    // villsa [STRIFE] preset flags
    door.line1.flags := door.line1.flags or ML_BLOCKING;
    door.line2.flags := door.line2.flags or ML_BLOCKING;

    // villsa [STRIFE] set the closing sector
    TFloorRoutines.T_MovePlane(
            door.frontsector,
            128 * FRACUNIT,
            TSpecBaseRoutines.P_FindLowestCeilingSurrounding(door.frontsector),
            false,
            1,
            1);

    // villsa [STRIFE] play open sound
    TSoundRoutines.S_StartSound(@door.frontsector.soundorg, Ord(TDoorLocalRoutines.slideOpenSounds[door.whichDoorIndex]));
  end;
end;

end.
