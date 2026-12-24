{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests - the names of songs and PK3 sounds as they were before    }
{  TMusicNumberResolver and TPk3SoundNames                                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.OldSoundTables;

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

type
  /// <summary>The games of the {$IFDEF} of S_GetSoundNumForName (Radix and Speed are Doom)</summary>
  TOldSoundGame = (osgDoom, osgHeretic, osgHexen, osgStrife);

  PSfxRecord = ^TSfxRecord;

  /// <summary>
  ///   The fields of the sfxinfo_t of the four games together: the writes of the old code
  ///   that a game does not have are simply not made for it
  /// </summary>
  TSfxRecord = record
    Name: string;
    TagName: string;
    Singularity: Boolean;
    Priority: Integer;
    HasLink: Boolean;
    Pitch: Integer;
    Volume: Integer;
    HasData: Boolean;
    Usefulness: Integer;
    LumpNum: Integer;
    NumChannels: Integer;
    ChangePitch: Boolean;
    RandomList: TList<Integer>;
  end;

  /// <summary>
  ///   Copy of S_GetMusicNumForName of IdTech1\Base\sounds.pas and of S_AddFileName of
  ///   IdTech1\Base\s_pk3sounds.pas at 107c7c4b4 (issue #243), on tables and lumps that the test
  ///   fills (the globals and W_CheckNumForName of the engine), with the helpers of d_delphi
  ///   that they used (atoi, itoa, strupper, Pos1, CharPos, firstword_ch, fext, fname) copied
  ///   as they were
  /// </summary>
  TOldSoundTables = class(TObject)
  private
    class function itoa(AI: Integer): string; static;
    class function strupper(const AText: string): string; static;
    class function Pos1(const ASubs, AText: string): Boolean; static;
    class function CharPos(const ACh: Char; const AText: string): Integer; static;
    class function atoi(const AText: string; const ADefault: Integer): Integer; static;
    class function firstword_ch(const AInp: string; const ASplitter: Char): string; static;
    procedure I_Warning(const AWarning: string; const AArgs: array of const); overload;
    procedure I_Warning(const AWarning: string); overload;
    function IntToStrZfill(const AZ: Integer; const AX: Integer): string;
    function S_SoundAlias(const ASnd: string): string;
  public
    // the sounds: table, game and the aliases of SNDINFO
    Sfxs: array of TSfxRecord;
    numsfx: Integer;
    MAX_NUMSFX: Integer;
    Game: TOldSoundGame;
    DefaultSfx: Integer;
    lastfreesfx: Integer;
    Aliases: TStringList;
    MusicNames: array of string;
    MusicLumps: array of Integer;
    nummusic: Integer;
    MAX_MUS: Integer;
    LumpNames: TStringList;
    Warnings: TStringList;
    constructor Create(AMaxMusic: Integer);
    destructor Destroy; override;
    function W_CheckNumForName(const AName: string): Integer;
    function S_GetMusicNumForName(const AMus_name: string): Integer;
    procedure S_AddFileName(const AFilename: string; AS_names: TStringList);
    /// <summary>The sounds table, with its game, size and default sound</summary>
    procedure InitSounds(AGame: TOldSoundGame; AMaxSounds, AUsed, ADefault: Integer);
    /// <summary>The alias of a name (what sounds.pas asked of the sound aliases of SNDINFO)</summary>
    function Resolve(const ASnd: string): string;
    function S_GetSoundNumForName(const ASfx_name: string): Integer;
    function S_GetSoundNameForNum(const ASfx_num: Integer): string;
    function S_GetRandomSoundList(const ASfx_num: Integer): TList<Integer>;
  end;

implementation

{ TOldSoundTables }

constructor TOldSoundTables.Create(AMaxMusic: Integer);
begin
  inherited Create;
  MAX_MUS := AMaxMusic;
  SetLength(MusicNames, AMaxMusic);
  SetLength(MusicLumps, AMaxMusic);
  LumpNames := TStringList.Create;
  Warnings := TStringList.Create;
  Aliases := TStringList.Create;
end;

procedure TOldSoundTables.InitSounds(AGame: TOldSoundGame; AMaxSounds, AUsed, ADefault: Integer);
var
  LIndex: Integer;
begin
  Game := AGame;
  MAX_NUMSFX := AMaxSounds;
  numsfx := AUsed;
  DefaultSfx := ADefault;
  lastfreesfx := 1;
  SetLength(Sfxs, AMaxSounds);
  for LIndex := 0 to AUsed - 1 do
  begin
    Sfxs[LIndex].Name := Format('snd%d', [LIndex]);
    Sfxs[LIndex].LumpNum := LIndex;
    Sfxs[LIndex].Priority := 64;
    // a few empty slots for the games that look for them, the DEHEXTRA names of Doom
    if (AGame = osgDoom) and (LIndex mod 7 = 5) then
      Sfxs[LIndex].Name := '';
  end;
end;

function TOldSoundTables.IntToStrZfill(const AZ: Integer; const AX: Integer): string;
var
  LI: Integer;
  LLen: Integer;
begin
  result := itoa(AX);
  LLen := Length(result);
  for LI := LLen + 1 to AZ do
    result := '0' + result;
end;

// the aliases of SNDINFO: the test gives lines name=value, a name without one is its own alias
function TOldSoundTables.S_SoundAlias(const ASnd: string): string;
var
  LIndex: Integer;
begin
  LIndex := Aliases.IndexOfName(ASnd);
  if LIndex >= 0 then
    Result := Aliases.ValueFromIndex[LIndex]
  else
    Result := ASnd;
end;

destructor TOldSoundTables.Destroy;
begin
  LumpNames.Free;
  Warnings.Free;
  Aliases.Free;
  inherited Destroy;
end;

class function TOldSoundTables.itoa(AI: Integer): string;
begin
  Result := Format('%d', [AI]);
end;

class function TOldSoundTables.strupper(const AText: string): string;
var
  LCh: Char;
  LL: Integer;
  LSource, LDest: PChar;
begin
  LL := Length(AText);
  SetLength(Result, LL);
  LSource := Pointer(AText);
  LDest := Pointer(Result);
  while LL <> 0 do
  begin
    LCh := LSource^;
    if (LCh >= 'a') and (LCh <= 'z') then
      Dec(LCh, 32);
    LDest^ := LCh;
    Inc(LSource);
    Inc(LDest);
    Dec(LL);
  end;
end;

class function TOldSoundTables.Pos1(const ASubs, AText: string): Boolean;
var
  LLen1: Integer;
begin
  LLen1 := Length(ASubs);
  if Length(AText) < LLen1 then
  begin
    Result := False;
    Exit;
  end;
  Result := CompareMem(PChar(ASubs), PChar(AText), LLen1 * SizeOf(Char));
end;

class function TOldSoundTables.CharPos(const ACh: Char; const AText: string): Integer;
var
  LI: Integer;
begin
  for LI := 1 to Length(AText) do
    if AText[LI] = ACh then
    begin
      Result := LI;
      Exit;
    end;
  Result := 0;
end;

class function TOldSoundTables.atoi(const AText: string; const ADefault: Integer): Integer;
var
  LCode: Integer;
  LRet2: Integer;
begin
  val(AText, Result, LCode);
  if LCode <> 0 then
  begin
    LRet2 := ADefault;
    if Pos1('0x', AText) then
      val('$' + Copy(AText, 3, Length(AText) - 2), LRet2, LCode)
    else if Pos1('-0x', AText) then
    begin
      val('$' + Copy(AText, 4, Length(AText) - 3), LRet2, LCode);
      LRet2 := -LRet2;
    end
    else if CharPos('#', AText) = 1 then
      val(Copy(AText, 2, Length(AText) - 1), LRet2, LCode);
    if LCode = 0 then
      Result := LRet2
    else
      Result := ADefault;
  end;
end;

class function TOldSoundTables.firstword_ch(const AInp: string; const ASplitter: Char): string;
var
  LP, LLen: Integer;
begin
  LP := 1;
  LLen := Length(AInp);
  SetLength(Result, LLen);
  while LP <= LLen do
  begin
    if AInp[LP] = ASplitter then
      Break;
    Result[LP] := AInp[LP];
    Inc(LP);
  end;
  SetLength(Result, LP - 1);
end;

procedure TOldSoundTables.I_Warning(const AWarning: string; const AArgs: array of const);
begin
  I_Warning(Format(AWarning, AArgs));
end;

procedure TOldSoundTables.I_Warning(const AWarning: string);
begin
  Warnings.Add(AWarning);
end;

function TOldSoundTables.W_CheckNumForName(const AName: string): Integer;
begin
  Result := LumpNames.IndexOf(AName);
end;

function TOldSoundTables.S_GetMusicNumForName(const AMus_name: string): Integer;
var
  LI: Integer;
  LName: string;
  LCheck: string;
begin
  result := atoi(AMus_name, -1);
  if (result >= 0) and (result < nummusic) and (itoa(result) = AMus_name) then
    exit;

  if AMus_name = '' then
  begin
    I_Warning('S_GetMusicNumForName(): No music name specified, using default'#13#10);
    result := 0;
    exit;
  end;

  LName := strupper(AMus_name);
  for LI := 1 to nummusic - 1 do
  begin
    LCheck := strupper(MusicNames[LI]);
    if (LCheck = LName) or ('D_' + LCheck = LName) then
    begin
      result := LI;
      exit;
    end;
  end;

  // JVAL: Not found, we will add a new sound

  if nummusic >= MAX_MUS - 1 then // JVAL: Limit exceeded, we will use default music :(
  begin
    I_Warning('S_GetMusicNumForName(): Can not add "%s" music, limit of %d music lumps exceeded'#13#10, [AMus_name, nummusic]);
    result := 0;
    exit;
  end;

  // JVAL: Register the new music

  if Pos1('D_', LName) then
    LName := Copy(LName, 3, Length(LName) - 2);
  if LName = '' then // JVAL: Normally this should not happen!
  begin
    I_Warning('S_GetMusicNumForName(): No sound name specified, using default'#13#10);
    result := 0;
    exit;
  end;

  result := nummusic;
  MusicNames[result] := LName;
  MusicLumps[result] := W_CheckNumForName('D_' + LName);
  if MusicLumps[result] < 0 then
    MusicLumps[result] := W_CheckNumForName(LName);
  inc(nummusic);
end;

function TOldSoundTables.Resolve(const ASnd: string): string;
begin
  Result := S_SoundAlias(ASnd);
end;

function TOldSoundTables.S_GetSoundNumForName(const ASfx_name: string): Integer;
var
  LI: Integer;
  LName: string;
  LCheck: string;
  LSfx: PSfxRecord;
  LIsnumber: Boolean;

  procedure ResetSfx(ASfx: PSfxRecord);
  begin
    ASfx.Singularity := False;
    ASfx.Priority := 72;
    ASfx.HasLink := False;
    ASfx.Pitch := -1;
    ASfx.Volume := -1;
    ASfx.HasData := False;
    ASfx.Usefulness := 0;
    ASfx.LumpNum := -1;
    ASfx.RandomList := nil;
  end;

  function DefaultResult: Integer;
  begin
    Result := DefaultSfx;
  end;

begin
  result := atoi(ASfx_name, -1);
  if Game = osgDoom then
  begin
    LIsnumber := itoa(result) = ASfx_name;
    if LIsnumber then
    begin
      if (result >= 0) and (result < numsfx) and LIsnumber then
        if Sfxs[result].Name <> '' then
          exit;

      if (result >= 500) and (result < 700) then
        if Sfxs[result].Name = 'fre' + IntToStrZfill(3, result) then // DEHEXTRA
        begin
          if numsfx <= result then
            numsfx := result + 1;
          LSfx := @Sfxs[result];
          LSfx.Name := 'fre' + IntToStrZfill(3, result);
          ResetSfx(LSfx);
          exit;
        end;
    end;
  end
  else
  begin
    if (result >= 0) and (result < numsfx) and (itoa(result) = ASfx_name) then
      exit;
  end;

  if ASfx_name = '' then
  begin
    I_Warning('S_GetSoundNumForName(): No sound name specified, using default'#13#10);
    result := DefaultResult;
    exit;
  end;

  LName := strupper(S_SoundAlias(ASfx_name));
  for LI := 1 to numsfx - 1 do
  begin
    if Game = osgHexen then
    begin
      LSfx := @Sfxs[LI];
      if (strupper(LSfx.TagName) = LName) or (strupper(LSfx.Name) = LName) or ('DS' + strupper(LSfx.Name) = LName) then
      begin
        result := LI;
        exit;
      end;
    end
    else
    begin
      LCheck := strupper(Sfxs[LI].Name);
      if (LCheck = LName) or ('DS' + LCheck = LName) then
      begin
        result := LI;
        exit;
      end;
    end;
  end;

  if Game = osgDoom then
  begin
    // JVAL: Not found, trying to find an empty slot
    for LI := lastfreesfx to numsfx - 1 do
      if Sfxs[LI].Name = '' then
      begin
        result := LI;
        lastfreesfx := LI + 1;
        LSfx := @Sfxs[result];
        LSfx.Name := LName;
        ResetSfx(LSfx);
        exit;
      end;
  end;

  if numsfx >= MAX_NUMSFX - 1 then // JVAL: Limit exceeded, we will use default pistol sound :(
  begin
    I_Warning('S_GetSoundNumForName(): Can not add %s sound, limit of %d sounds exceeded'#13#10, [ASfx_name, numsfx]);
    result := DefaultResult;
    exit;
  end;

  // JVAL: Register the new sound

  if Pos1('DS', LName) then
    LName := Copy(LName, 3, Length(LName) - 2);
  if LName = '' then // JVAL: Normally this should not happen!
  begin
    I_Warning('S_GetSoundNumForName(): No sound name specified, using default'#13#10);
    result := DefaultResult;
    exit;
  end;

  result := numsfx;
  LSfx := @Sfxs[result];
  if Game = osgHexen then
    LSfx.TagName := ASfx_name;
  LSfx.Name := LName;
  if Game <> osgHexen then
    LSfx.Singularity := false;
  LSfx.Priority := 72;
  if Game <> osgHexen then
    LSfx.HasLink := false;
  LSfx.Pitch := -1;
  if Game <> osgHexen then
    LSfx.Volume := -1;
  LSfx.HasData := false;
  LSfx.Usefulness := 0;
  LSfx.LumpNum := -1; // JVAL: was = 0;
  if Game = osgHexen then
  begin
    LSfx.NumChannels := 1;
    LSfx.ChangePitch := false;
  end;
  LSfx.RandomList := nil;
  inc(numsfx);
end;

function TOldSoundTables.S_GetSoundNameForNum(const ASfx_num: Integer): string;
begin
  if (ASfx_num < 0) or (ASfx_num >= numsfx) then
  begin
    result := '';
    exit;
  end;

  // JVAL: strupper -> for safety
  result := strupper(Sfxs[ASfx_num].Name);
end;

function TOldSoundTables.S_GetRandomSoundList(const ASfx_num: Integer): TList<Integer>;
var
  LSfxname: string;
  LSfxname1: string;
  LSfxname2: string;
  LSfxname3: string;
  LSfxnum: Integer;
  LCheck: Integer;
  LC: Char;
begin
  LSfxname := S_GetSoundNameForNum(ASfx_num);
  if LSfxname = '' then
  begin
    result := nil;
    exit;
  end;

  if not Assigned(Sfxs[ASfx_num].RandomList) then
    Sfxs[ASfx_num].RandomList := TList<Integer>.Create;

  result := Sfxs[ASfx_num].RandomList;

  if result.Count > 0 then
    exit;

  LCheck := Ord(LSfxname[Length(LSfxname)]);
  if (LCheck < Ord('0')) or (LCheck > Ord('9')) then
  begin
    result.Add(ASfx_num);  // This sound for sure!
    exit;
  end;

  // JVAL: look first for 'ds....' sound names
  if Pos1('DS', LSfxname) then
  begin
    LSfxname1 := LSfxname;
    LSfxname2 := Copy(LSfxname, 3, Length(LSfxname) - 2)
  end
  else
  begin
    LSfxname1 := 'DS' + LSfxname;
    LSfxname2 := LSfxname;
  end;
  LSfxname3 := '';
  if Length(LSfxname1) > 8 then
    SetLength(LSfxname1, 8);
  if Length(LSfxname2) > 8 then
    SetLength(LSfxname2, 8);
  for LC := '0' to '9' do
  begin
    LSfxname1[Length(LSfxname1)] := LC;
    LCheck := W_CheckNumForName(LSfxname1);
    if LCheck = -1 then
    begin
      LSfxname2[Length(LSfxname2)] := LC;
      LCheck := W_CheckNumForName(LSfxname2);
      if LCheck >= 0 then
        LSfxname3 := LSfxname2;
    end
    else
      LSfxname3 := LSfxname1;

    if LCheck >= 0 then
    begin
      LSfxnum := S_GetSoundNumForName(LSfxname3);
      result.Add(LSfxnum);
      Sfxs[LSfxnum].LumpNum := LCheck; // Save the lump number
      if not Assigned(Sfxs[LSfxnum].RandomList) then
        Sfxs[LSfxnum].RandomList := result;
    end;
  end;
end;

procedure TOldSoundTables.S_AddFileName(const AFilename: string; AS_names: TStringList);
var
  LCheck: string;
  LName: string;
  LExt: string;
  LDoadd: Boolean;
begin
  LCheck := strupper(AFilename);
  LExt := ExtractFileExt(LCheck);
  if (LExt = '.WAV') or (LExt = '.OGG') or (LExt = '.FLAC') or (LExt = '.OGA') or
    (LExt = '.AU') or (LExt = '.VOC') or (LExt = '.SND') then
  begin
    LCheck := ExtractFileName(LCheck);
    LName := firstword_ch(LCheck, '.');
    if Length(LName) > 2 then
      if Pos1('DS', LName) then
        Delete(LName, 1, 2);
    if Length(LName) <= 8 then
      if AS_names.IndexOf(LName) < 0 then
      begin
        LDoadd := true;
        if W_CheckNumForName(LName) >= 0 then
          LDoadd := false
        else if Length(LName) <= 6 then
        begin
          LName := 'DS' + LName;
          if W_CheckNumForName(LName) >= 0 then
            LDoadd := false;
        end;
        if LDoadd then
          if AS_names.IndexOf(LName) < 0 then
            AS_names.Add(LName);
      end;
  end;
end;

end.
