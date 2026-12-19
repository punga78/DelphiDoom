{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - the file names of the saved games           }
{  (CrossPlatform::sanitizeFilename and the reserved names of SavedGame)       }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.SaveNames;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  DelphiDoom.XcomEngine.ReservedSaveNames;

type
  /// <summary>How a saved game is named on disk</summary>
  TXcomSaveNames = class
  public
    const
      QUICKSAVE = TXcomReservedSaveNames.QUICKSAVE;
      AUTOSAVE_GEOSCAPE = TXcomReservedSaveNames.AUTOSAVE_GEOSCAPE;
      AUTOSAVE_BATTLESCAPE = TXcomReservedSaveNames.AUTOSAVE_BATTLESCAPE;
    /// <summary>sanitizeFilename: the characters that a file system does not allow (&lt; &gt; : " / ? \) become _</summary>
    class function Sanitize(const AName: string): string; static;
  end;

implementation

class function TXcomSaveNames.Sanitize(const AName: string): string;
var
  LIndex: Integer;
begin
  Result := AName;
  for LIndex := 1 to Length(Result) do
    case Result[LIndex] of
      '<', '>', ':', '"', '/', '?', '\':
        Result[LIndex] := '_';
    end;
end;

end.
