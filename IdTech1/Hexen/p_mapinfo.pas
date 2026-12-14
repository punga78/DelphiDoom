//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  DESCRIPTION:
//   MAPINFO
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_mapinfo;
{$I Doom32.inc}

interface

uses
  m_fixed;

//==============================================================================
//
// P_InitMapInfo
//
//==============================================================================
procedure P_InitMapInfo;

//==============================================================================
//
// P_GetMapSky1Texture
//
//==============================================================================
function P_GetMapSky1Texture(AMap: integer): integer;

//==============================================================================
//
// P_GetMapSky2Texture
//
//==============================================================================
function P_GetMapSky2Texture(AMap: integer): integer;

//==============================================================================
//
// P_GetMapSky1ScrollDelta
//
//==============================================================================
function P_GetMapSky1ScrollDelta(AMap: integer): fixed_t;

//==============================================================================
//
// P_GetMapSky2ScrollDelta
//
//==============================================================================
function P_GetMapSky2ScrollDelta(AMap: integer): fixed_t;

//==============================================================================
//
// P_GetMapDoubleSky
//
//==============================================================================
function P_GetMapDoubleSky(AMap: integer): boolean;

//==============================================================================
//
// P_GetMapLightning
//
//==============================================================================
function P_GetMapLightning(AMap: integer): boolean;

//==============================================================================
//
// P_GetMapNoJump
//
//==============================================================================
function P_GetMapNoJump(AMap: integer): boolean;

//==============================================================================
//
// P_GetMapNoCrouch
//
//==============================================================================
function P_GetMapNoCrouch(AMap: integer): boolean;

//==============================================================================
//
// P_TranslateMap
//
//==============================================================================
function P_TranslateMap(AMap: integer): integer;

//==============================================================================
//
// P_GetMapNextMap
//
//==============================================================================
function P_GetMapNextMap(AMap: integer): integer;

//==============================================================================
//
// P_GetMapDescName
//
//==============================================================================
function P_GetMapDescName(const AMap: integer): string;

//==============================================================================
//
// P_GetMapCluster
//
//==============================================================================
function P_GetMapCluster(AMap: integer): integer;

//==============================================================================
//
// P_GetMapFadeTable
//
//==============================================================================
function P_GetMapFadeTable(AMap: integer): integer;

type
  /// <summary>
  ///   MAPINFO of Hexen as static methods with the names of the old free routines (issue #266): no virtual call and no
  ///   interface. The old names stay in the interface as delegates
  /// </summary>
  TMapInfoRoutines = class sealed
  strict private
    /// <summary>The map number, or zero when it is out of range</summary>
    class function P_QualifyMap(AMap: integer): integer; static;
  public
    /// <summary>The descriptive name of the map</summary>
    class function P_GetMapDescName(const AMap: integer): string; static;
    /// <summary>Reads the MAPINFO lump</summary>
    class procedure P_InitMapInfo; static;
    /// <summary>The cluster (hub) of the map</summary>
    class function P_GetMapCluster(AMap: integer): integer; static;
    /// <summary>The map that follows the map</summary>
    class function P_GetMapNextMap(AMap: integer): integer; static;
    /// <summary>The map number of a warp number, -1 when there is none</summary>
    class function P_TranslateMap(AMap: integer): integer; static;
    /// <summary>The first sky texture of the map</summary>
    class function P_GetMapSky1Texture(AMap: integer): integer; static;
    /// <summary>The second sky texture of the map</summary>
    class function P_GetMapSky2Texture(AMap: integer): integer; static;
    /// <summary>The scroll speed of the first sky</summary>
    class function P_GetMapSky1ScrollDelta(AMap: integer): fixed_t; static;
    /// <summary>The scroll speed of the second sky</summary>
    class function P_GetMapSky2ScrollDelta(AMap: integer): fixed_t; static;
    /// <summary>True when the map draws two skies</summary>
    class function P_GetMapDoubleSky(AMap: integer): boolean; static;
    /// <summary>True when the map has lightning</summary>
    class function P_GetMapLightning(AMap: integer): boolean; static;
    /// <summary>True when the map forbids jumping</summary>
    class function P_GetMapNoJump(AMap: integer): boolean; static;
    /// <summary>True when the map forbids crouching</summary>
    class function P_GetMapNoCrouch(AMap: integer): boolean; static;
    /// <summary>The lump of the fade table of the map</summary>
    class function P_GetMapFadeTable(AMap: integer): integer; static;
  end;

implementation

uses
  d_delphi,
  r_data,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Scanner.Text,
  DelphiDoom.Engine.Scanner.Log,
  w_wad;

const
  MAPINFO_SCRIPT_NAME = 'MAPINFO';
  MCMD_NOMATCH = -1;
  MCMD_SKY1 = 1;
  MCMD_SKY2 = 2;
  MCMD_LIGHTNING = 3;
  MCMD_FADETABLE = 4;
  MCMD_DOUBLESKY = 5;
  MCMD_CLUSTER = 6;
  MCMD_WARPTRANS = 7;
  MCMD_NEXT = 8;
  MCMD_CDTRACK = 9;
  MCMD_CD_STARTTRACK = 10;
  MCMD_CD_END1TRACK = 11;
  MCMD_CD_END2TRACK = 12;
  MCMD_CD_END3TRACK = 13;
  MCMD_CD_INTERTRACK = 14;
  MCMD_CD_TITLETRACK = 15;
  MCMD_NOJUMP = 16;
  MCMD_NOCROUCH = 17;

const
  MapCmdIDs: array[-1..16] of integer = (
    MCMD_NOMATCH,
    MCMD_SKY1,
    MCMD_SKY2,
    MCMD_DOUBLESKY,
    MCMD_LIGHTNING,
    MCMD_FADETABLE,
    MCMD_CLUSTER,
    MCMD_WARPTRANS,
    MCMD_NEXT,
    MCMD_CDTRACK,
    MCMD_CD_STARTTRACK,
    MCMD_CD_END1TRACK,
    MCMD_CD_END2TRACK,
    MCMD_CD_END3TRACK,
    MCMD_CD_INTERTRACK,
    MCMD_CD_TITLETRACK,
    MCMD_NOJUMP,
    MCMD_NOCROUCH
  );

var
  cd_NonLevelTracks: array[0..5] of integer;

const
  UNKNOWN_MAP_NAME = 'DEVELOPMENT MAP';
  DEFAULT_SKY_NAME = 'SKY1';
  DEFAULT_FADE_TABLE = 'COLORMAP';

type
  mapinfo_t = record // stile-ok: S05, S06 record storico del motore
    cluster: smallint;
    warpTrans: smallint;
    nextMap: smallint;
    cdTrack: smallint;
    name: string[32];
    sky1Texture: smallint;
    sky2Texture: smallint;
    sky1ScrollDelta: fixed_t;
    sky2ScrollDelta: fixed_t;
    doubleSky: boolean;
    lightning: boolean;
    nojump: boolean;
    nocrouch: boolean;
    fadetable: integer;
    songLump: string[10];
  end;
  Pmapinfo_t = ^mapinfo_t;

var
  mapcount: integer;

var
  MapInfo: array[0..99] of mapinfo_t;

//==============================================================================
//
// P_GetMapDescName
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapDescName(const AMap: integer): string;
begin
  Result := string(MapInfo[AMap].name);
end;

//==============================================================================
//
// P_InitMapInfo
//
//==============================================================================
class procedure TMapInfoRoutines.P_InitMapInfo;
var
  LMap: integer;
  LMapMax: integer;
  LCommandValue: integer;
  LInfo: Pmapinfo_t;
  LScanner: TScriptScanner;
  LMapCmdNames: TArray<string>;
begin
  LMapCmdNames := nil;
  LMapCmdNames := LMapCmdNames + ['SKY1'];
  LMapCmdNames := LMapCmdNames + ['SKY2'];
  LMapCmdNames := LMapCmdNames + ['DOUBLESKY'];
  LMapCmdNames := LMapCmdNames + ['LIGHTNING'];
  LMapCmdNames := LMapCmdNames + ['FADETABLE'];
  LMapCmdNames := LMapCmdNames + ['CLUSTER'];
  LMapCmdNames := LMapCmdNames + ['WARPTRANS'];
  LMapCmdNames := LMapCmdNames + ['NEXT'];
  LMapCmdNames := LMapCmdNames + ['CDTRACK'];
  LMapCmdNames := LMapCmdNames + ['CD_START_TRACK'];
  LMapCmdNames := LMapCmdNames + ['CD_END1_TRACK'];
  LMapCmdNames := LMapCmdNames + ['CD_END2_TRACK'];
  LMapCmdNames := LMapCmdNames + ['CD_END3_TRACK'];
  LMapCmdNames := LMapCmdNames + ['CD_INTERMISSION_TRACK'];
  LMapCmdNames := LMapCmdNames + ['CD_TITLE_TRACK'];
  LMapCmdNames := LMapCmdNames + ['NOJUMP'];
  LMapCmdNames := LMapCmdNames + ['NOCROUCH'];

  LMapMax := 1;

  // Put defaults into MapInfo[0]
  LInfo := @MapInfo[0];
  LInfo.cluster := 0;
  LInfo.warpTrans := 0;
  LInfo.nextMap := 1; // Always go to map 1 if not specified
  LInfo.cdTrack := 1;
  LInfo.sky1Texture := R_CheckTextureNumForName(DEFAULT_SKY_NAME); // JVAL: Originally was R_TextureNumForName
  LInfo.sky2Texture := LInfo.sky1Texture;
  LInfo.sky1ScrollDelta := 0;
  LInfo.sky2ScrollDelta := 0;
  LInfo.doubleSky := false;
  LInfo.lightning := false;
  LInfo.nojump := false;
  LInfo.fadetable := TWadRoutines.W_GetNumForName(DEFAULT_FADE_TABLE);
  LInfo.name := UNKNOWN_MAP_NAME;

  LScanner := TScriptScanner.Create(TScannerText.RemoveLineQuotes(TWadRoutines.W_TextLumpName(MAPINFO_SCRIPT_NAME)), TEngineScannerLog.Create);
  while LScanner.GetString do
  begin
    if not LScanner.Compare('MAP') then
    begin
      LScanner.Warn('"MAP" expected'#13#10);
    end;
    LScanner.MustGetInteger;
    if (LScanner.AsInteger < 1) or (LScanner.AsInteger > 99) then
    begin //
      LScanner.Warn('Map number (%d) must be in [1..99] range'#13#10, [LScanner.AsInteger]);
    end;
    LMap := LScanner.AsInteger;

    LInfo := @MapInfo[LMap];

    // Copy defaults to current map definition
    TDelphiRoutines.memcpy(LInfo, @MapInfo[0], SizeOf(mapinfo_t));

    // The warp translation defaults to the map number
    LInfo.warpTrans := LMap;

    // Map name must follow the number
    LScanner.MustGetString;
    LInfo.name := ShortString(LScanner.AsString);

    // Process optional tokens
    while LScanner.GetString do
    begin
      if LScanner.Compare('MAP') then
      begin // Start next map definition
        LScanner.UnGet;
        break;
      end;
      LCommandValue := MapCmdIDs[LScanner.MustMatchString(LMapCmdNames)];
      case LCommandValue of
        MCMD_CLUSTER:
          begin
            LScanner.MustGetInteger;
            LInfo.cluster := LScanner.AsInteger;
          end;
        MCMD_WARPTRANS:
          begin
            LScanner.MustGetInteger;
            LInfo.warpTrans := LScanner.AsInteger;
          end;
        MCMD_NEXT:
          begin
            LScanner.MustGetInteger;
            LInfo.nextMap := LScanner.AsInteger;
          end;
        MCMD_CDTRACK:
          begin
            LScanner.MustGetInteger;
            LInfo.cdTrack := LScanner.AsInteger;
          end;
        MCMD_SKY1:
          begin
            LScanner.MustGetString;
            LInfo.sky1Texture := R_TextureNumForName(LScanner.AsString);
            LScanner.MustGetInteger;
            LInfo.sky1ScrollDelta := LScanner.AsInteger * 256;
          end;
        MCMD_SKY2:
          begin
            LScanner.MustGetString;
            LInfo.sky2Texture := R_TextureNumForName(LScanner.AsString);
            LScanner.MustGetInteger;
            LInfo.sky2ScrollDelta := LScanner.AsInteger * 256;
          end;
        MCMD_DOUBLESKY:
          begin
            LInfo.doubleSky := true;
          end;
        MCMD_LIGHTNING:
          begin
            LInfo.lightning := true;
          end;
        MCMD_NOJUMP:
          begin
            LInfo.nojump := true;
          end;
        MCMD_NOCROUCH:
          begin
            LInfo.nocrouch := true;
          end;
        MCMD_FADETABLE:
          begin
            LScanner.MustGetString;
            LInfo.fadetable := TWadRoutines.W_GetNumForName(LScanner.AsString);
          end;
        MCMD_CD_STARTTRACK,
        MCMD_CD_END1TRACK,
        MCMD_CD_END2TRACK,
        MCMD_CD_END3TRACK,
        MCMD_CD_INTERTRACK,
        MCMD_CD_TITLETRACK:
          begin
            LScanner.MustGetInteger;
            cd_NonLevelTracks[LCommandValue - MCMD_CD_STARTTRACK] := LScanner.AsInteger;
          end;
      end;
    end;
    if LMap > LMapMax then
      LMapMax := LMap;
  end;
  LScanner.Free;
  MapCount := LMapMax;
end;

//==============================================================================
//
// P_QualifyMap
//
//==============================================================================
class function TMapInfoRoutines.P_QualifyMap(AMap: integer): integer;
begin
  if (AMap < 1) or (AMap > MapCount) then
    Result := 0
  else
    Result := AMap;
end;

//==============================================================================
//
// P_GetMapCluster
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapCluster(AMap: integer): integer;
begin
  Result := MapInfo[P_QualifyMap(AMap)].cluster;
end;

//==============================================================================
//
// P_GetMapNextMap
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapNextMap(AMap: integer): integer;
begin
  Result := MapInfo[P_QualifyMap(AMap)].nextMap;
end;

//==============================================================================
//
// P_TranslateMap
//
// Returns the actual map number given a warp map number.
//
//==============================================================================
class function TMapInfoRoutines.P_TranslateMap(AMap: integer): integer;
var
  LI: integer;
begin
  for LI := 1 to 98 do // Make this a macro
  begin
    if MapInfo[LI].warpTrans = AMap then
    begin
      Result := LI;
      exit;
    end;
  end;
  // Not found
  Result := -1;
end;

//==============================================================================
//
// P_GetMapSky1Texture
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapSky1Texture(AMap: integer): integer;
begin
  Result := MapInfo[P_QualifyMap(AMap)].sky1Texture;
end;

//==============================================================================
//
// P_GetMapSky2Texture
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapSky2Texture(AMap: integer): integer;
begin
  Result := MapInfo[P_QualifyMap(AMap)].sky2Texture;
end;

//==============================================================================
//
// P_GetMapSky1ScrollDelta
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapSky1ScrollDelta(AMap: integer): fixed_t;
begin
  Result := MapInfo[P_QualifyMap(AMap)].sky1ScrollDelta;
end;

//==============================================================================
//
// P_GetMapSky2ScrollDelta
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapSky2ScrollDelta(AMap: integer): fixed_t;
begin
  Result := MapInfo[P_QualifyMap(AMap)].sky2ScrollDelta;
end;

//==============================================================================
//
// P_GetMapDoubleSky
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapDoubleSky(AMap: integer): boolean;
begin
  Result := MapInfo[P_QualifyMap(AMap)].doubleSky;
end;

//==============================================================================
//
// P_GetMapLightning
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapLightning(AMap: integer): boolean;
begin
  Result := MapInfo[P_QualifyMap(AMap)].lightning;
end;

//==============================================================================
//
// P_GetMapNoJump
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapNoJump(AMap: integer): boolean;
begin
  Result := MapInfo[P_QualifyMap(AMap)].nojump;
end;

//==============================================================================
//
// P_GetMapNoCrouch
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapNoCrouch(AMap: integer): boolean;
begin
  Result := MapInfo[P_QualifyMap(AMap)].nocrouch;
end;

//==============================================================================
//
// P_GetMapFadeTable
//
//==============================================================================
class function TMapInfoRoutines.P_GetMapFadeTable(AMap: integer): integer;
begin
  Result := MapInfo[P_QualifyMap(AMap)].fadetable;
end;

function P_GetMapDescName(const AMap: integer): string;
begin
  Result := TMapInfoRoutines.P_GetMapDescName(AMap);
end;

procedure P_InitMapInfo;
begin
  TMapInfoRoutines.P_InitMapInfo;
end;

function P_GetMapCluster(AMap: integer): integer;
begin
  Result := TMapInfoRoutines.P_GetMapCluster(AMap);
end;

function P_GetMapNextMap(AMap: integer): integer;
begin
  Result := TMapInfoRoutines.P_GetMapNextMap(AMap);
end;

function P_TranslateMap(AMap: integer): integer;
begin
  Result := TMapInfoRoutines.P_TranslateMap(AMap);
end;

function P_GetMapSky1Texture(AMap: integer): integer;
begin
  Result := TMapInfoRoutines.P_GetMapSky1Texture(AMap);
end;

function P_GetMapSky2Texture(AMap: integer): integer;
begin
  Result := TMapInfoRoutines.P_GetMapSky2Texture(AMap);
end;

function P_GetMapSky1ScrollDelta(AMap: integer): fixed_t;
begin
  Result := TMapInfoRoutines.P_GetMapSky1ScrollDelta(AMap);
end;

function P_GetMapSky2ScrollDelta(AMap: integer): fixed_t;
begin
  Result := TMapInfoRoutines.P_GetMapSky2ScrollDelta(AMap);
end;

function P_GetMapDoubleSky(AMap: integer): boolean;
begin
  Result := TMapInfoRoutines.P_GetMapDoubleSky(AMap);
end;

function P_GetMapLightning(AMap: integer): boolean;
begin
  Result := TMapInfoRoutines.P_GetMapLightning(AMap);
end;

function P_GetMapNoJump(AMap: integer): boolean;
begin
  Result := TMapInfoRoutines.P_GetMapNoJump(AMap);
end;

function P_GetMapNoCrouch(AMap: integer): boolean;
begin
  Result := TMapInfoRoutines.P_GetMapNoCrouch(AMap);
end;

function P_GetMapFadeTable(AMap: integer): integer;
begin
  Result := TMapInfoRoutines.P_GetMapFadeTable(AMap);
end;

end.
 
