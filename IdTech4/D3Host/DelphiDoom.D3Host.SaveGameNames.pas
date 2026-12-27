{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the names of the files of the saves       }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp                         }
{  (idSessionLocal::ScrubSaveGameFileName) with idStr::RemoveColors and        }
{  idStr::StripFileExtension of idlib\Str.cpp.                                 }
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
unit DelphiDoom.D3Host.SaveGameNames;

{$I DelphiDoom.D3Host.inc}

interface

type
  /// <summary>The names the session gives to the files of a save (<c>savegames/&lt;name&gt;.save</c>, <c>.txt</c>, <c>.tga</c>)</summary>
  TD3SaveGameNames = class sealed
  public
    const
      /// <summary>The folder of the saves, below the game folder of the save path</summary>
      FOLDER = 'savegames';
      /// <summary>The extension of the file of the game</summary>
      SAVE_EXTENSION = '.save';
      /// <summary>The extension of the description</summary>
      DESCRIPTION_EXTENSION = '.txt';
      /// <summary>The extension of the screenshot</summary>
      SCREENSHOT_EXTENSION = '.tga';
    /// <summary>
    ///   ScrubSaveGameFileName: the colours (<c>^</c> and any character but a space) and the extension go, every character
    ///   a file name cannot have, every high character and every space becomes '_'
    /// </summary>
    class function Scrub(const ASaveName: AnsiString): AnsiString; static;
    /// <summary>idStr::StripFileExtension: the text before the last '.', wherever it is (also before a '/')</summary>
    class function StripFileExtension(const AText: AnsiString): AnsiString; static;
    /// <summary><c>savegames/&lt;name&gt;&lt;extension&gt;</c> of a name already scrubbed (the names of the list)</summary>
    class function FileName(const AName, AExtension: AnsiString): AnsiString; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings;

const
  // the characters that ScrubSaveGameFileName turns into '_' (strchr also finds the terminator: no character is #0)
  JUNK: set of AnsiChar = ['''', '"', ',', '.', '~', '!', '@', '#', '$', '%', '^', '&', '*', '(', ')', '[', ']',
    '{', '}', '<', '>', '\', '|', '/', '=', '?', '+', ';', ':', '-'];

class function TD3SaveGameNames.StripFileExtension(const AText: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  Result := AText;
  for LIndex := Length(Result) downto 1 do
    if Result[LIndex] = '.' then
    begin
      SetLength(Result, LIndex - 1);
      Exit;
    end;
end;

class function TD3SaveGameNames.Scrub(const ASaveName: AnsiString): AnsiString;
var
  LName: AnsiString;
  LChar: AnsiChar;
begin
  LName := StripFileExtension(TIdStrings.RemoveColors(ASaveName));
  Result := '';
  for LChar in LName do
    if (LChar in JUNK) or (Ord(LChar) >= 128) or (LChar = ' ') then
      Result := Result + '_'
    else
      Result := Result + LChar;
end;

class function TD3SaveGameNames.FileName(const AName, AExtension: AnsiString): AnsiString;
begin
  Result := FOLDER + '/' + AName + AExtension;
end;

end.
