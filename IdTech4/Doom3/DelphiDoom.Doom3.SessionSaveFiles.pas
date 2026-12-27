{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the files of the saves for the menus  }
{                                                                              }
{  Port of Doom 3 (id Software): sys\sys_local.cpp (Sys_TimeStampToStr); the   }
{  rest is the file system of the program behind the contract of the menus.   }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionSaveFiles;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.SessionMenu.Intf, DelphiDoom.Doom3.Files;

type
  /// <summary>
  ///   <c>ID3SessionSaveFiles</c> of the program: the list, the timestamps, the descriptions and the deletes on the file
  ///   system of the engine (the saves are in the game folder of <c>fs_savepath</c>, which is in the search list), the
  ///   dates of Sys_TimeStampToStr in the local time, English when <c>sys_lang</c> is <c>english</c>
  /// </summary>
  TD3SessionSaveFiles = class(TInterfacedObject, ID3SessionSaveFiles)
  strict private
    FFiles: TD3EngineFiles;
    FCVars: ID3CVarServices;
  public
    /// <summary>Over the files of the engine (not owned) and the cvars; EArgumentNilException when one is nil</summary>
    constructor Create(const AFiles: TD3EngineFiles; const ACVars: ID3CVarServices);
    /// <summary>
    ///   Sys_TimeStampToStr of a local time: English <c>mm/dd/yyyy</c>, a tab, <c>hh:mm</c> and <c>am</c>/<c>pm</c> (12 for
    ///   the hour 0 and 12), the others <c>dd/mm/yyyy</c>, a tab, <c>hh:mm</c> of 24 hours
    /// </summary>
    class function FormatTime(const ALocalTime: TDateTime; const AEnglish: Boolean): AnsiString; static;
    { ID3SessionSaveFiles }
    /// <summary>The files of the folder with the extension, from the folders and the paks of the search list</summary>
    function ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
    /// <summary>The timestamp of a file of the search list; 0 when it is not there</summary>
    function FileTimestamp(const ARelativePath: AnsiString): Int64;
    /// <summary>A file of the search list is there</summary>
    function FileExists(const ARelativePath: AnsiString): Boolean;
    /// <summary>The bytes of a file of the search list</summary>
    function ReadText(const ARelativePath: AnsiString; out AText: AnsiString): Boolean;
    /// <summary>Removes the file from the save path (and the dev path)</summary>
    procedure RemoveFile(const ARelativePath: AnsiString);
    /// <summary>FormatTime of the timestamp in the local time, in the language of <c>sys_lang</c></summary>
    function TimeStampToStr(const ATimeStamp: Int64): AnsiString;
  end;

implementation

uses
  System.DateUtils, DelphiDoom.IdLib.IdLibFileData;

const
  SLanguageCVar = 'sys_lang';
  SEnglish = 'english';
  // the hour of noon: 12pm, and the hour 0 is 12am
  NOON = 12;

constructor TD3SessionSaveFiles.Create(const AFiles: TD3EngineFiles; const ACVars: ID3CVarServices);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  FFiles := AFiles;
  FCVars := ACVars;
end;

class function TD3SessionSaveFiles.FormatTime(const ALocalTime: TDateTime; const AEnglish: Boolean): AnsiString;
var
  LYear, LMonth, LDay, LHour, LMinute, LSecond, LMilliseconds: Word;
  LHourText: string;
  LSuffix: string;
begin
  DecodeDateTime(ALocalTime, LYear, LMonth, LDay, LHour, LMinute, LSecond, LMilliseconds);
  if not AEnglish then
    // europeans get "day/month/year  24hour:min"
    Exit(AnsiString(Format('%.2d/%.2d/%d'#9'%.2d:%.2d', [LDay, LMonth, LYear, LHour, LMinute])));
  // english gets "month/day/year  hour:min" + "am" or "pm"
  if LHour > NOON then
    LHourText := Format('%.2d', [LHour - NOON])
  else if LHour = 0 then
    LHourText := '12'
  else
    LHourText := Format('%.2d', [LHour]);
  if LHour >= NOON then
    LSuffix := 'pm'
  else
    LSuffix := 'am';
  Result := AnsiString(Format('%.2d/%.2d/%d'#9'%s:%.2d%s', [LMonth, LDay, LYear, LHourText, LMinute, LSuffix]));
end;

function TD3SessionSaveFiles.ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
begin
  Result := FFiles.ListFiles(AFolder, AExtension);
end;

function TD3SessionSaveFiles.FileTimestamp(const ARelativePath: AnsiString): Int64;
begin
  Result := FFiles.FileTimestamp(ARelativePath);
end;

function TD3SessionSaveFiles.FileExists(const ARelativePath: AnsiString): Boolean;
begin
  Result := FFiles.FileExists(ARelativePath);
end;

function TD3SessionSaveFiles.ReadText(const ARelativePath: AnsiString; out AText: AnsiString): Boolean;
var
  LData: TIdLibFileData;
begin
  AText := '';
  Result := FFiles.TryReadFile(ARelativePath, False, LData);
  if Result and (Length(LData.Data) > 0) then
  begin
    SetLength(AText, Length(LData.Data));
    Move(LData.Data[0], AText[1], Length(LData.Data));
  end;
end;

procedure TD3SessionSaveFiles.RemoveFile(const ARelativePath: AnsiString);
begin
  FFiles.RemoveFile(ARelativePath);
end;

function TD3SessionSaveFiles.TimeStampToStr(const ATimeStamp: Int64): AnsiString;
begin
  // localtime( &timeStamp )
  Result := FormatTime(UnixToDateTime(ATimeStamp, False),
    SameText(string(FCVars.GetCVarString(SLanguageCVar)), SEnglish));
end;

end.
