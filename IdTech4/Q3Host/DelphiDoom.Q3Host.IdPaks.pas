{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the paks of the game that are not sent }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_idPak). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived  }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.IdPaks;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The paks of the game itself, which no server sends and no client asks for</summary>
  TQ3IdPaks = class
  public
    /// <summary>
    ///   FS_idPak for every folder: "folder/pak0" to "folder/pak8" is a pak of the game. The name may have ".pk3" (a
    ///   name of a download does; the C compares it without and so never finds a match in the server)
    /// </summary>
    class function Matches(const AName: string; const AFolders: TArray<string>): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Paths;

const
  // NUM_ID_PAKS
  NUM_ID_PAKS = 9;

class function TQ3IdPaks.Matches(const AName: string; const AFolders: TArray<string>): Boolean;
var
  LName, LFolder: string;
  LIndex: Integer;
begin
  LName := AName;
  if (Length(LName) > 4) and SameText(Copy(LName, Length(LName) - 3, 4), '.pk3') then
    SetLength(LName, Length(LName) - 4);
  for LFolder in AFolders do
    for LIndex := 0 to NUM_ID_PAKS - 1 do
      if TGameFsPaths.NamesEqual(LName, Format('%s/pak%d', [LFolder, LIndex])) then
        Exit(True);
  Result := False;
end;

end.
