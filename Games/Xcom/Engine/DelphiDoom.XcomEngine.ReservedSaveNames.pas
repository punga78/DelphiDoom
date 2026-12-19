{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the file names of the saved games that   }
{  the game writes by itself (quick save and autosaves) and of their older     }
{  copies (issue 215)                                                          }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.ReservedSaveNames;

{$I DelphiDoom.XcomEngine.inc}

interface

type
  /// <summary>
  ///   The reserved names: the quick save and the two autosaves of SavedGame, all with the extension .asav that no
  ///   save of the user has (the save screen adds .sav). An older copy of one of them has its number between the
  ///   name and the extension (_quick_.1.asav is the one before the last)
  /// </summary>
  TXcomReservedSaveNames = class
  public
    const
      QUICKSAVE = '_quick_.asav';
      AUTOSAVE_GEOSCAPE = '_autogeo_.asav';
      AUTOSAVE_BATTLESCAPE = '_autobattle_.asav';
      EXTENSION = '.asav';
      /// <summary>How many copies of a reserved save are kept when the rotation is on</summary>
      GENERATIONS = 3;
    /// <summary>One of the three names the game gives (not an older copy)</summary>
    class function IsCurrent(const AFileName: string): Boolean; static;
    /// <summary>The name of the copy that is AIndex saves old; 0 is the name itself</summary>
    class function Slot(const AFileName: string; AIndex: Integer): string; static;
    /// <summary>True for a reserved name or an older copy of one: its current name and its age</summary>
    class function TryParse(const AFileName: string; out ACurrent: string; out AIndex: Integer): Boolean; static;
  end;

implementation

uses
  System.SysUtils;

class function TXcomReservedSaveNames.IsCurrent(const AFileName: string): Boolean;
begin
  Result := SameText(AFileName, QUICKSAVE) or SameText(AFileName, AUTOSAVE_GEOSCAPE) or
    SameText(AFileName, AUTOSAVE_BATTLESCAPE);
end;

class function TXcomReservedSaveNames.Slot(const AFileName: string; AIndex: Integer): string;
begin
  if AIndex <= 0 then
    Result := AFileName
  else
    Result := ChangeFileExt(AFileName, '') + '.' + IntToStr(AIndex) + EXTENSION;
end;

class function TXcomReservedSaveNames.TryParse(const AFileName: string; out ACurrent: string;
  out AIndex: Integer): Boolean;
var
  LStem: string;
  LNumber: string;
begin
  ACurrent := '';
  AIndex := 0;
  if not SameText(ExtractFileExt(AFileName), EXTENSION) then
    Exit(False);
  if IsCurrent(AFileName) then
  begin
    ACurrent := AFileName;
    Exit(True);
  end;
  LStem := ChangeFileExt(AFileName, '');
  LNumber := Copy(ExtractFileExt(LStem), 2, MaxInt);
  ACurrent := ChangeFileExt(LStem, '') + EXTENSION;
  AIndex := StrToIntDef(LNumber, 0);
  // only the exact spelling that Slot gives: "01" or "+1" are names of somebody else
  Result := (AIndex > 0) and (LNumber = IntToStr(AIndex)) and IsCurrent(ACurrent);
  if not Result then
  begin
    ACurrent := '';
    AIndex := 0;
  end;
end;

end.
