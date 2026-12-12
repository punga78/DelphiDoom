{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_wads                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_wads;

interface

uses
  classes;

procedure GetWadMapNames(const AWadfile: string; AList: TStringList);

procedure GetWadDemoNames(const AWadfile: string; AList: TStringList);

function GetMapNameInfo(const AMapname: string; var AEpisode, AMap: integer): boolean;

function IsIWAD(const AFileName: string): boolean;

function IsPWAD(const AFileName: string): boolean;

function IsPak(const AFileName: string): boolean;

implementation

uses
  SysUtils;

type
  char8_t = array[0..7] of char;

  filelump_t = packed record
    filepos: integer;
    size: integer;
    name: char8_t;
  end;
  Pfilelump_t = ^filelump_t;
  Tfilelump_tArray = packed array[0..$FFFF] of filelump_t;
  Pfilelump_tArray = ^Tfilelump_tArray;

function LumpName(const ALump: filelump_t): string;
var
  LI: integer;
begin
  result := '';
  LI := 0;
  while LI < 8 do
  begin
    if ALump.name[LI] = #0 then
      exit
    else
    begin
      result := result + UpCase(ALump.name[LI]);
      inc(LI);
    end;
  end;
end;

procedure GetWadMapNames(const AWadfile: string; AList: TStringList);
var
  LI: integer;
  LF: TFileStream;
  LLumps: Pfilelump_tArray;
  LNumlumps: integer;
  LStart: integer;
  LStmp, LStmp2: string;
begin
  AList.Clear;
  if not FileExists(AWadfile) then
    exit;

  LLumps := nil;
  LNumlumps := 0;

  LF := TFileStream.Create(AWadfile, fmOpenRead or fmShareDenyWrite);
  try
    LF.Read(LI, SizeOf(LI)); // IWAD/PWAD id
    LI := 0;
    LF.Read(LNumlumps, SizeOf(LNumlumps));  // numlumps
    reallocmem(LLumps, LNumlumps * SizeOf(filelump_t));
    LF.Read(LStart, SizeOf(LStart)); // start of lump directory

    LF.Position := LStart;

    LF.Read(LLumps^, LNumlumps * SizeOf(filelump_t));

    for LI := 0 to LNumlumps - 1 do
    begin
      LStmp := LumpName(LLumps[LI]);
      if Length(LStmp) = 4 then
      begin
        if (LStmp[1] = 'E') and (LStmp[3] = 'M') then
          if (LStmp[2] in ['1', '2', '3', '4', '5', '6', '7', '8', '9']) and (LStmp[4] in ['1', '2', '3', '4', '5', '6', '7', '8', '9']) then
            AList.Add(LStmp)
      end
      else if Length(LStmp) = 5 then
      begin
        if (LStmp[1] = 'M') and (LStmp[2] = 'A') and (LStmp[3] = 'P') then
        begin
          LStmp2 := LStmp[4] + LStmp[5];
          if (LStmp2[1] in ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) and (LStmp2[2] in ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) then
            AList.Add(LStmp)
        end;
      end;
    end;

  finally
    reallocmem(LLumps, 0);
    LF.Free;
  end;

  AList.Sort;
end;

procedure GetWadDemoNames(const AWadfile: string; AList: TStringList);
var
  LI: integer;
  LF: TFileStream;
  LLumps: Pfilelump_tArray;
  LNumlumps: integer;
  LStart: integer;
  LStmp: string;
begin
  AList.Clear;

  if not FileExists(AWadfile) then
    exit;

  LLumps := nil;
  LNumlumps := 0;

  LF := TFileStream.Create(AWadfile, fmOpenRead or fmShareDenyWrite);
  try
    LF.Read(LI, SizeOf(LI)); // IWAD/PWAD id
    LI := 0;
    LF.Read(LNumlumps, SizeOf(LNumlumps));  // numlumps
    reallocmem(LLumps, LNumlumps * SizeOf(filelump_t));
    LF.Read(LStart, SizeOf(LStart)); // start of lump directory

    LF.Position := LStart;

    LF.Read(LLumps^, LNumlumps * SizeOf(filelump_t));

    for LI := 0 to LNumlumps - 1 do
    begin
      LStmp := LumpName(LLumps[LI]);
      if Length(LStmp) = 5 then
      begin
        if (LStmp[1] = 'D') and (LStmp[2] = 'E') and
           (LStmp[3] = 'M') and (LStmp[4] = 'O') and
           (LStmp[5] in ['1', '2', '3', '4', '5', '6', '7', '8', '9']) then
            AList.Add(LStmp)
      end
    end;

  finally
    reallocmem(LLumps, 0);
    LF.Free;
  end;

  AList.Sort;
end;

function GetMapNameInfo(const AMapname: string; var AEpisode, AMap: integer): boolean;
var
  LStmp, LStmp2: string;
begin
  result := false;
  LStmp := UpperCase(AMapname);
  if Length(LStmp) = 4 then
  begin
    if (LStmp[1] = 'E') and (LStmp[3] = 'M') then
      if (LStmp[2] in ['1', '2', '3', '4', '5', '6', '7', '8', '9']) and (LStmp[4] in ['1', '2', '3', '4', '5', '6', '7', '8', '9']) then
      begin
        AEpisode := StrToInt(LStmp[2]);
        AMap := StrToInt(LStmp[4]);
        result := true;
        exit;
      end;
  end
  else if Length(LStmp) = 5 then
  begin
    if (LStmp[1] = 'M') and (LStmp[2] = 'A') and (LStmp[3] = 'P') then
    begin
      LStmp2 := LStmp[4] + LStmp[5];
      if (LStmp2[1] in ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) and (LStmp2[2] in ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) then
      begin
        AEpisode := 0;
        AMap := StrToInt(LStmp2);
        result := true;
        exit;
      end;
    end;
  end;
end;

const
  IWAD = integer(Ord('I') or
                (Ord('W') shl 8) or
                (Ord('A') shl 16) or
                (Ord('D') shl 24));

  PWAD = integer(Ord('P') or
                (Ord('W') shl 8) or
                (Ord('A') shl 16) or
                (Ord('D') shl 24));

function IsIWAD(const AFileName: string): boolean;
var
  LF: TFileStream;
  LId: integer;
begin
  result := false;
  LF := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    LF.Read(LId, 4);
    if LId = IWAD then
      result := true;
  finally
    LF.Free;
  end;
end;

function IsPWAD(const AFileName: string): boolean;
var
  LF: TFileStream;
  LId: integer;
begin
  result := false;
  LF := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    LF.Read(LId, 4);
    if LId = PWAD then
      result := true;
  finally
    LF.Free;
  end;
end;

const
  Pakid: Longint = $4B434150;   // 'PACK' In Hex!
  WAD2id: LongInt = $32444157;  // 'WAD2' in Hex!
  WAD3id: LongInt = $33444157;  // 'WAD3' in Hex!
  ZIPFILESIGNATURE = $04034b50;

function IsPak(const AFileName: string): boolean;
var
  LF: TFileStream;
  LId: integer;
begin
  result := false;
  LF := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    LF.Read(LId, 4);
    if (LId = Pakid) or (LId = WAD2id) or (LId = WAD3id) or (LId = ZIPFILESIGNATURE) then
      result := true;
  finally
    LF.Free;
  end;
end;

end.
