{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the folder the files are written in         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.WriteFolder;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, System.IOUtils;

type
  /// <summary>
  ///   Says if fs_homepath may be written: nothing is written in the data of the game, that is in "baseoa" and in
  ///   the folder of fs_game below fs_basepath. The C has no such rule (its fs_homepath is fs_basepath on Windows)
  /// </summary>
  TQ3WriteFolder = class
  strict private
    class function IsInside(const AFolder, AContainer: string): Boolean; static;
  public
    /// <summary>
    ///   AHomePath, or AFallback when AHomePath is empty or what would be written there (AHomePath and the folder
    ///   of AGame) falls in the data folders of ABasePath
    /// </summary>
    class function Resolve(const AHomePath, ABasePath, AGameBase, AGame, AFallback: string): string; static;
  end;

implementation

class function TQ3WriteFolder.IsInside(const AFolder, AContainer: string): Boolean;
var
  LFolder, LContainer: string;
begin
  LFolder := IncludeTrailingPathDelimiter(TPath.GetFullPath(AFolder));
  LContainer := IncludeTrailingPathDelimiter(TPath.GetFullPath(AContainer));
  // Windows: the names of the folders have no case
  Result := SameText(Copy(LFolder, 1, Length(LContainer)), LContainer);
end;

class function TQ3WriteFolder.Resolve(const AHomePath, ABasePath, AGameBase, AGame, AFallback: string): string;
var
  LTarget: string;
begin
  if AHomePath = '' then
    Exit(AFallback);
  LTarget := TPath.Combine(AHomePath, AGame);
  if IsInside(LTarget, TPath.Combine(ABasePath, AGameBase)) or IsInside(LTarget, TPath.Combine(ABasePath, AGame)) then
    Exit(AFallback);
  Result := AHomePath;
end;

end.
