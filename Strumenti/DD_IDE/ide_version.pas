{******************************************************************************}
{                                                                              }
{  DelphiDoom: ide_version                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit ide_version;

interface

const
  IDEVERSION = '1.0';

type
  /// <summary>The version of the files of the editor</summary>
  TIdeVersionRoutines = class sealed
  public
    /// <summary>The FileVersion of a file (of the program when the name is empty), '' when it has none</summary>
    class function I_VersionBuilt(const AFileName: string = ''): string; static;
  end;

implementation

uses
  Windows,
  SysUtils;

//==============================================================================
//
// I_VersionBuilt
//
//==============================================================================
class function TIdeVersionRoutines.I_VersionBuilt(const AFileName: string): string;
var
  LFileName: string;
  LVsize: LongWord;
  LZero: LongWord;
  LBuffer: PByteArray;
  LRes: pointer;
  LLen: LongWord;
  LI: integer;
begin
  LFileName := AFileName;
  if LFileName = '' then
    LFileName := ParamStr(0);
  LVsize := GetFileVersionInfoSize(PChar(LFileName), LZero);
  if LVsize = 0 then
  begin
    result := '';
    exit;
  end;

  GetMem(LBuffer, LVsize + 1);
  GetFileVersionInfo(PChar(LFileName), 0, LVsize, LBuffer);
  VerQueryValue(LBuffer, '\StringFileInfo\040904E4\FileVersion', LRes, LLen);
  result := '';
  for LI := 0 to LLen - 1 do
  begin
    if PChar(LRes)^ = #0 then
      break;
    result := result + PChar(LRes)^;
    LRes := PChar(LRes) + 1; // one character (2 bytes), and no pointer cut to 32 bit
  end;
  FreeMem(LBuffer, LVsize + 1);
end;

end.
