{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the material names of the model files     }
{                                                                              }
{  Port of Doom 3 (id Software): idFileSystemLocal::OSPathToRelativePath       }
{  (framework\FileSystem.cpp), without the folders of the mods.                }
{                                                                              }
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
unit DelphiDoom.D3Game.ModelPathResolver;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf;

type
  /// <summary>The paths that the ASE and MA files keep</summary>
  TD3ModelPaths = class
  public
    /// <summary>
    ///   What follows the first folder <c>base</c> of the path; '' with a warning when there is none. The mods
    ///   (<c>fs_game</c>) are not looked up
    /// </summary>
    class function RelativePath(const APath: AnsiString; const ALog: IIdLibLog): AnsiString; static;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings;

const
  SBaseFolder: AnsiString = 'base';
  SRelativePathFailed = 'idFileSystem::OSPathToRelativePath failed on %s';

class function TD3ModelPaths.RelativePath(const APath: AnsiString; const ALog: IIdLibLog): AnsiString;
var
  LStart: Integer;
  LAfter: Integer;
begin
  LStart := System.AnsiStrings.PosEx(SBaseFolder, APath, 1);
  while LStart > 0 do
  begin
    // the first complete folder name
    LAfter := LStart + Length(SBaseFolder);
    if (LStart > 1) and (APath[LStart - 1] in ['/', '\']) and (LAfter <= Length(APath))
      and (APath[LAfter] in ['/', '\']) then
      Exit(Copy(APath, LAfter + 1, MaxInt));
    LStart := System.AnsiStrings.PosEx(SBaseFolder, APath, LStart + 1);
  end;

  if Assigned(ALog) then
    ALog.Warning(Format(SRelativePathFailed, [string(APath)]));
  Result := '';
end;

end.
