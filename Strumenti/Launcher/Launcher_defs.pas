{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_defs                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_defs;

interface

type
  gameengine_t = (
    ge_doom,
    ge_heretic,
    ge_hexen,
    ge_strife,
    ge_radix, // the order is the one of TLauncherEngines and of the radio group of the engines
    NUMGAMEENGINES,
    ge_unknown
  );

type
  gameinfo_t = record
    description: string;
    mainwad: string;
    pwad: string;
    extracmdline: string;
    gameengine: gameengine_t;
  end;
  Pgameinfo_t = ^gameinfo_t;

  gametype_t = (
    gt_sharewaredoom,
    gt_registereddoom,
    gt_retaildoom,
    gt_doom2,
    gt_plutonia,
    gt_tnt,
    gt_sharewareheretic,
    gt_registeredheretic,
    gt_extendedheretic,
    gt_sharewarehexen,
    gt_registeredhexen,
    gt_expansionhexen, // HEXDD.WAD ????
    gt_strife,
    gt_strifeteaser,
    gt_custom01,
    gt_custom02,
    gt_custom03,
    gt_custom04,
    gt_custom05,
    gt_custom06,
    gt_custom07,
    gt_custom08,
    gt_custom09,
    gt_custom10,
    gt_custom11,
    gt_custom12,
    gt_custom13,
    gt_custom14,
    gt_custom15,
    gt_custom16,
    gt_custom17,
    gt_custom18,
    gt_custom19,
    gt_custom20,
    gt_custom21,
    gt_custom22,
    gt_custom23,
    gt_custom24,
    gt_custom25,
    gt_custom26,
    gt_custom27,
    gt_custom28,
    gt_custom29,
    gt_custom30,
    gt_custom31,
    gt_custom32,
    gt_custom33,
    gt_custom34,
    gt_custom35,
    gt_custom36,
    gt_custom37,
    gt_custom38,
    gt_custom39,
    gt_custom40,
    gt_custom41,
    gt_custom42,
    gt_custom43,
    gt_custom44,
    gt_custom45,
    gt_custom46,
    gt_custom47,
    gt_custom48,
    gt_custom49,
    gt_custom50,
    gt_custom51,
    gt_custom52,
    gt_custom53,
    gt_custom54,
    gt_custom55,
    gt_custom56,
    gt_custom57,
    gt_custom58,
    gt_custom59,
    gt_custom60,
    gt_custom61,
    gt_custom62,
    gt_custom63,
    gt_custom64,
    gt_custom65,
    gt_custom66,
    gt_custom67,
    gt_custom68,
    gt_custom69,
    gt_custom70,
    gt_custom71,
    gt_custom72,
    gt_custom73,
    gt_custom74,
    gt_custom75,
    gt_custom76,
    gt_custom77,
    gt_custom78,
    gt_custom79,
    gt_custom80,
    gt_custom81,
    gt_custom82,
    gt_custom83,
    gt_custom84,
    gt_custom85,
    gt_custom86,
    gt_custom87,
    gt_custom88,
    gt_custom89,
    gt_custom90,
    gt_custom91,
    gt_custom92,
    gt_custom93,
    gt_custom94,
    gt_custom95,
    gt_custom96,
    gt_custom97,
    gt_custom98,
    gt_custom99,
    // after the custom games: a Launcher.ini written before Radix keeps its custom games in their places
    gt_radix,
    NUMGAMETYPES
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. It also holds the state of the unit: the paths of the games, the
  ///   list of the games and the options of the launcher (issue #281)
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TLauncherDefaultsRoutines = class sealed
  public
    class var
      gamepaths: array[0..Ord(NUMGAMEENGINES) - 1] of string;
      gameinfo: array[0..Ord(NUMGAMETYPES) - 1] of gameinfo_t;
      opt_ScreenResolution: string;
      opt_DetailLevel: integer;
      opt_Skill: integer;
      opt_DevelopmentMode: integer;
      opt_NoMonsters: integer;
      opt_Respawn: integer;
      opt_UseMMX: integer;
      opt_RandomMonsters: integer;
      opt_Fast: integer;
      opt_SpecifyZoneSize: boolean;
      opt_ZoneSize: integer;
      opt_FullScreen: integer;
      opt_Interpolation: integer;
      opt_ZAxisShift: integer;
      opt_Emulate3d: integer;
      opt_UseTransparentSprites: integer;
      opt_ChaseCamera: integer;
      opt_UseLightBoost: integer;
      opt_SpecifyLightBoost: boolean;
      opt_LightBoost: integer;
      opt_NoSound: integer;
      opt_NoMusic: integer;
      opt_UseMouse: integer;
      opt_UseJoystick: integer;
    /// <summary>Fills the list of the games with the known ones.</summary>
    class procedure MakeDefaultGameInfo; static;
    /// <summary>Loads the settings of the launcher from a file.</summary>
    class procedure M_LoadDefaults(const ADefaultfile: string); static;
    /// <summary>Saves the settings of the launcher to a file.</summary>
    class procedure M_SaveDefaults(const ADefaultfile: string); static;
  end;
type
  ttype_t = (tString, tInteger, tBoolean, tGroup);

  default_t = record
    name: string;
    location: pointer;
    defaultsvalue: string;
    defaultivalue: integer;
    defaultbvalue: boolean;
    _type: ttype_t;
  end;
  Pdefault_t = ^default_t;

const
  NUMDEFAULTS = 31;

  defaults: array[0..NUMDEFAULTS - 1] of default_t = (
    (name: 'Directories';
     location: nil;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'doom_path';
     location: @TLauncherDefaultsRoutines.gamepaths[Ord(ge_doom)];
     defaultsvalue: 'doom\';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'heretic_path';
     location: @TLauncherDefaultsRoutines.gamepaths[Ord(ge_heretic)];
     defaultsvalue: 'heretic\';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'hexen_path';
     location: @TLauncherDefaultsRoutines.gamepaths[Ord(ge_hexen)];
     defaultsvalue: 'hexen\';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'strife_path';
     location: @TLauncherDefaultsRoutines.gamepaths[Ord(ge_strife)];
     defaultsvalue: 'strife\';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'radix_path';
     location: @TLauncherDefaultsRoutines.gamepaths[Ord(ge_radix)];
     defaultsvalue: 'radix\';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'Options';
     location: nil;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'screen_resolution';
     location: @TLauncherDefaultsRoutines.opt_ScreenResolution;
     defaultsvalue: '640x480';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'detail_level';
     location: @TLauncherDefaultsRoutines.opt_DetailLevel;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'skill';
     location: @TLauncherDefaultsRoutines.opt_Skill;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'development_mode';
     location: @TLauncherDefaultsRoutines.opt_DevelopmentMode;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'no_monsters';
     location: @TLauncherDefaultsRoutines.opt_NoMonsters;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'respawn_monsters';
     location: @TLauncherDefaultsRoutines.opt_Respawn;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'use_mmx';
     location: @TLauncherDefaultsRoutines.opt_UseMMX;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'random_monsters';
     location: @TLauncherDefaultsRoutines.opt_RandomMonsters;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'fast';
     location: @TLauncherDefaultsRoutines.opt_Fast;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'specify_zone';
     location: @TLauncherDefaultsRoutines.opt_SpecifyZoneSize;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'zone_size';
     location: @TLauncherDefaultsRoutines.opt_ZoneSize;
     defaultsvalue: '';
     defaultivalue: 32;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'fullscreen';
     location: @TLauncherDefaultsRoutines.opt_FullScreen;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'interpolate';
     location: @TLauncherDefaultsRoutines.opt_Interpolation;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'zaxisshift';
     location: @TLauncherDefaultsRoutines.opt_ZAxisShift;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'fake3d';
     location: @TLauncherDefaultsRoutines.opt_Emulate3d;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'transparent_sprites';
     location: @TLauncherDefaultsRoutines.opt_UseTransparentSprites;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'chase_camera';
     location: @TLauncherDefaultsRoutines.opt_ChaseCamera;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'use_light_boost';
     location: @TLauncherDefaultsRoutines.opt_UseLightBoost;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'specify_light_boost';
     location: @TLauncherDefaultsRoutines.opt_SpecifyLightBoost;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'light_boost';
     location: @TLauncherDefaultsRoutines.opt_LightBoost;
     defaultsvalue: '';
     defaultivalue: 256;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'no_sound';
     location: @TLauncherDefaultsRoutines.opt_NoSound;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'no_music';
     location: @TLauncherDefaultsRoutines.opt_NoMusic;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'use_mouse';
     location: @TLauncherDefaultsRoutines.opt_UseMouse;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'use_joystick';
     location: @TLauncherDefaultsRoutines.opt_UseJoystick;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger)

  );

const
  LAUNCHERVERSION = 'DelphiDoom Launcher version 1.8';

implementation

uses
  SysUtils, Classes;

class procedure TLauncherDefaultsRoutines.MakeDefaultGameInfo;
var
  LI: integer;
  LIdx: integer;
begin
  FillChar(gameinfo, SizeOf(gameinfo), Chr(0));

  gameinfo[Ord(gt_sharewaredoom)].description := 'Shareware Doom';
  gameinfo[Ord(gt_sharewaredoom)].mainwad := 'DOOM1.WAD';
  gameinfo[Ord(gt_sharewaredoom)].pwad := '';
  gameinfo[Ord(gt_sharewaredoom)].extracmdline := '';
  gameinfo[Ord(gt_sharewaredoom)].gameengine := ge_doom;

  gameinfo[Ord(gt_registereddoom)].description := 'Registered Doom';
  gameinfo[Ord(gt_registereddoom)].mainwad := 'DOOM.WAD';
  gameinfo[Ord(gt_registereddoom)].pwad := '';
  gameinfo[Ord(gt_registereddoom)].extracmdline := '';
  gameinfo[Ord(gt_registereddoom)].gameengine := ge_doom;

  gameinfo[Ord(gt_retaildoom)].description := 'Ultimate Doom';
  gameinfo[Ord(gt_retaildoom)].mainwad := 'DOOMU.WAD';
  gameinfo[Ord(gt_retaildoom)].pwad := '';
  gameinfo[Ord(gt_retaildoom)].extracmdline := '';
  gameinfo[Ord(gt_retaildoom)].gameengine := ge_doom;

  gameinfo[Ord(gt_doom2)].description := 'Doom2: Hell On Earth';
  gameinfo[Ord(gt_doom2)].mainwad := 'DOOM2.WAD';
  gameinfo[Ord(gt_doom2)].pwad := '';
  gameinfo[Ord(gt_doom2)].extracmdline := '';
  gameinfo[Ord(gt_doom2)].gameengine := ge_doom;

  gameinfo[Ord(gt_plutonia)].description := 'Final Doom: The Plutonia Experiment';
  gameinfo[Ord(gt_plutonia)].mainwad := 'PLUTONIA.WAD';
  gameinfo[Ord(gt_plutonia)].pwad := '';
  gameinfo[Ord(gt_plutonia)].extracmdline := '';
  gameinfo[Ord(gt_plutonia)].gameengine := ge_doom;

  gameinfo[Ord(gt_tnt)].description := 'Final Doom: TNT Evilution';
  gameinfo[Ord(gt_tnt)].mainwad := 'TNT.WAD';
  gameinfo[Ord(gt_tnt)].pwad := '';
  gameinfo[Ord(gt_tnt)].extracmdline := '';
  gameinfo[Ord(gt_tnt)].gameengine := ge_doom;

  gameinfo[Ord(gt_sharewareheretic)].description := 'Shareware Heretic';
  gameinfo[Ord(gt_sharewareheretic)].mainwad := 'HERETIC1.WAD';
  gameinfo[Ord(gt_sharewareheretic)].pwad := '';
  gameinfo[Ord(gt_sharewareheretic)].extracmdline := '';
  gameinfo[Ord(gt_sharewareheretic)].gameengine := ge_heretic;

  gameinfo[Ord(gt_registeredheretic)].description := 'Registered Heretic';
  gameinfo[Ord(gt_registeredheretic)].mainwad := 'HERETIC.WAD';
  gameinfo[Ord(gt_registeredheretic)].pwad := '';
  gameinfo[Ord(gt_registeredheretic)].extracmdline := '';
  gameinfo[Ord(gt_registeredheretic)].gameengine := ge_heretic;

  gameinfo[Ord(gt_extendedheretic)].description := 'Heretic Extended version';
  gameinfo[Ord(gt_extendedheretic)].mainwad := 'HERETIC.WAD';
  gameinfo[Ord(gt_extendedheretic)].pwad := '';
  gameinfo[Ord(gt_extendedheretic)].extracmdline := '';
  gameinfo[Ord(gt_extendedheretic)].gameengine := ge_heretic;

  gameinfo[Ord(gt_sharewarehexen)].description := 'Shareware Hexen';
  gameinfo[Ord(gt_sharewarehexen)].mainwad := 'HEXEN1.WAD';
  gameinfo[Ord(gt_sharewarehexen)].pwad := '';
  gameinfo[Ord(gt_sharewarehexen)].extracmdline := '';
  gameinfo[Ord(gt_sharewarehexen)].gameengine := ge_hexen;

  gameinfo[Ord(gt_registeredhexen)].description := 'Registered Hexen';
  gameinfo[Ord(gt_registeredhexen)].mainwad := 'HEXEN.WAD';
  gameinfo[Ord(gt_registeredhexen)].pwad := '';
  gameinfo[Ord(gt_registeredhexen)].extracmdline := '';
  gameinfo[Ord(gt_registeredhexen)].gameengine := ge_hexen;

  gameinfo[Ord(gt_expansionhexen)].description := 'Hexen: Death Kings of the Dark Citadel';
  gameinfo[Ord(gt_expansionhexen)].mainwad := 'HEXEN.WAD';
  gameinfo[Ord(gt_expansionhexen)].pwad := 'HEXDD.WAD';
  gameinfo[Ord(gt_expansionhexen)].extracmdline := '';
  gameinfo[Ord(gt_expansionhexen)].gameengine := ge_hexen;

  gameinfo[Ord(gt_strife)].description := 'Strife: Quest for the Sigil';
  gameinfo[Ord(gt_strife)].mainwad := 'STRIFE1.WAD';
  gameinfo[Ord(gt_strife)].pwad := '';
  gameinfo[Ord(gt_strife)].extracmdline := '';
  gameinfo[Ord(gt_strife)].gameengine := ge_strife;

  gameinfo[Ord(gt_strifeteaser)].description := 'Strife: Teaser Demo';
  gameinfo[Ord(gt_strifeteaser)].mainwad := 'STRIFE0.WAD';
  gameinfo[Ord(gt_strifeteaser)].pwad := '';
  gameinfo[Ord(gt_strifeteaser)].extracmdline := '';
  gameinfo[Ord(gt_strifeteaser)].gameengine := ge_strife;

  LIdx := 1;
  for LI := Ord(gt_strifeteaser) + 1 to Ord(NUMGAMETYPES) -  1 do
  begin
    gameinfo[LI].description := 'Custom Game ' + IntToStr(LIdx);
    gameinfo[LI].mainwad := '';
    gameinfo[LI].pwad := '';
    gameinfo[LI].gameengine := ge_unknown;
    inc(LIdx);
  end;

  gameinfo[Ord(gt_radix)].description := 'Radix: Beyond the Void';
  gameinfo[Ord(gt_radix)].mainwad := 'RADIX.DAT';
  gameinfo[Ord(gt_radix)].pwad := '';
  gameinfo[Ord(gt_radix)].extracmdline := '';
  gameinfo[Ord(gt_radix)].gameengine := ge_radix;
end;

class procedure TLauncherDefaultsRoutines.M_LoadDefaults(const ADefaultfile: string);
var
  LI: integer;
  LJ: integer;
  LIdx: integer;
  LPd: Pdefault_t;
  LS: TStringList;
  LN: string;
  LToken: string;

  procedure ParseGameInfo(const AIdx: string);
  var
    LGi: Pgameinfo_t;
  begin
    if StrToIntDef(AIdx, -1) > 0 then
    begin
      LGi := @gameinfo[StrToIntDef(AIdx, -1) - 1];

      inc(LI);
      LToken := LS.Strings[LI];
      if Pos(UpperCase('description='), UpperCase(LToken)) <> 1 then
        exit;
      LGi.description := Copy(LToken, 13, length(LToken) - 12);

      inc(LI);
      LToken := LS.Strings[LI];
      if Pos(UpperCase('mainwad='), UpperCase(LToken)) <> 1 then
        exit;
      LGi.mainwad := Copy(LToken, 9, length(LToken) - 8);

      inc(LI);
      LToken := LS.Strings[LI];
      if Pos(UpperCase('PWADs='), UpperCase(LToken)) <> 1 then
        exit;
      LGi.pwad := Copy(LToken, 7, length(LToken) - 6);

      inc(LI);
      LToken := LS.Strings[LI];
      if Pos(UpperCase('extra params='), UpperCase(LToken)) <> 1 then
        exit;
      LGi.extracmdline := Copy(LToken, 14, length(LToken) - 13);

      inc(LI);
      LToken := LS.Strings[LI];
      if Pos(UpperCase('gameengine='), UpperCase(LToken)) <> 1 then
        exit;
      LToken := Copy(LToken, 12, length(LToken) - 11);
      // another number (the "unknown" of a file of any version) leaves the engine of the default
      if (length(LToken) = 1) and (LToken[1] >= '0') and (Ord(LToken[1]) - Ord('0') < Ord(NUMGAMEENGINES)) then
        LGi.gameengine := gameengine_t(Ord(LToken[1]) - Ord('0'));
    end;
  end;

begin
  MakeDefaultGameInfo;

  // set everything to base values
  for LI := 0 to NUMDEFAULTS - 1 do
    if defaults[LI]._type = tInteger then
      PInteger(defaults[LI].location)^ := defaults[LI].defaultivalue
    else if defaults[LI]._type = tBoolean then
      PBoolean(defaults[LI].location)^ := defaults[LI].defaultbvalue
    else if defaults[LI]._type = tString then
      PString(defaults[LI].location)^ := defaults[LI].defaultsvalue;

  LS := TStringList.Create;
  try
    // read the file in, overriding any set defaults
    if FileExists(ADefaultfile) then
      LS.LoadFromFile(ADefaultfile);

    for LI := LS.Count - 1 downto 0 do
    begin
      LS.Strings[LI] := trim(LS.Strings[LI]);
      if LS.Strings[LI] = '' then
        LS.Delete(LI);
    end;

    if LS.Count > 1 then
    begin

      for LI := 0 to LS.Count - 1 do
      begin
        LIdx := -1;
        LN := LowerCase(LS.Names[LI]);
        for LJ := 0 to NUMDEFAULTS - 1 do
          if defaults[LJ].name = LN then
          begin
            LIdx := LJ;
            break;
          end;

        if LIdx > -1 then
        begin
          LPd := @defaults[LIdx];
          if LPd._type = tInteger then
            PInteger(LPd.location)^ := StrToInt(LS.Values[LN])
          else if LPd._type = tBoolean then
            PBoolean(LPd.location)^ := StrToInt(LS.Values[LN]) <> 0
          else if LPd._type = tString then
            PString(LPd.location)^ := LS.Values[LN];
        end;
      end;

      LI := 0;
      while LI < LS.Count do
      begin
        LToken := LS[LI];
        if Pos(UpperCase('[Gameinfo #'), UpperCase(LToken)) = 1 then
        begin
          LToken := Copy(LToken, 12, Length(LToken) - 11);
          if length(LToken) > 0 then
          begin
            if LToken[length(LToken)] = ']' then
              SetLength(LToken, length(LToken) - 1);
            ParseGameInfo(LToken);
          end;
        end;
        inc(LI);
      end;
    end;

  finally
    LS.Free;
  end;
end;

class procedure TLauncherDefaultsRoutines.M_SaveDefaults(const ADefaultfile: string);
var
  LI: integer;
  LPd: Pdefault_t;
  LS: TStringList;
  LVerstr: string;
begin
  LS := TStringList.Create;
  try
    LVerstr := '[' + LAUNCHERVERSION + ']';
    LS.Add(LVerstr);

    LPd := @defaults[0];
    for LI := 0 to NUMDEFAULTS - 1 do
    begin
      if LPd._type = tInteger then
        LS.Add(LPd.name + '=' + IntToStr(PInteger(LPd.location)^))
      else if LPd._type = tString then
        LS.Add(LPd.name + '=' + PString(LPd.location)^)
      else if LPd._type = tBoolean then
        LS.Add(LPd.name + '=' + IntToStr(integer(PBoolean(LPd.location)^)))
      else if LPd._type = tGroup then
      begin
        LS.Add('');
        LS.Add('[' + LPd.name + ']');
      end;
      inc(LPd);
    end;

    for LI := 0 to Ord(NUMGAMETYPES) - 1 do
    begin
      LS.Add('');
      LS.Add('[Gameinfo #' + IntToStr(LI + 1) + ']');
      LS.Add('description=' + gameinfo[LI].description);
      LS.Add('mainwad=' + gameinfo[LI].mainwad);
      LS.Add('PWADs=' + gameinfo[LI].pwad);
      LS.Add('extra params=' + gameinfo[LI].extracmdline);
      LS.Add('gameengine=' + IntToStr(Ord(gameinfo[LI].gameengine)));
    end;

    LS.SaveToFile(ADefaultfile);

  finally
    LS.Free;
  end;
end;

end.
