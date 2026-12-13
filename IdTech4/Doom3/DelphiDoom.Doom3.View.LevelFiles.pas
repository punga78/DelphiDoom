{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the files of a level                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.LevelFiles;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.MapFile.Map, DelphiDoom.MapFile.Proc.ProcFile;

type
  /// <summary><c>maps/name.proc</c> and <c>maps/name.map</c> of the file system of the game</summary>
  TD3ViewLevelFiles = class
  strict private
    FFileSystem: IGameFileSystem;
    function TryReadText(const AName: string; out AText: AnsiString): Boolean;
  public
    /// <summary>Over a started file system; EArgumentNilException when nil</summary>
    constructor Create(const AFileSystem: IGameFileSystem);
    /// <summary>The path of the map without extension, under <c>maps/</c></summary>
    class function MapPath(const AMapName: string): string; static;
    /// <summary>The compiled geometry; ED3ViewException when the file is not there. The caller owns it</summary>
    function LoadProc(const AMapName: string): TProcFile;
    /// <summary>The entities; nil when the file is not there. The caller owns it</summary>
    function LoadMap(const AMapName: string): TMapFile;
  end;

implementation

uses
  DelphiDoom.MapFile.Factory, DelphiDoom.MapFile.Proc.Factory, DelphiDoom.Doom3.View.Types;

const
  SMapsFolder = 'maps/';
  SNoProc = 'Can''t find %s';

constructor TD3ViewLevelFiles.Create(const AFileSystem: IGameFileSystem);
begin
  inherited Create;
  if not Assigned(AFileSystem) then
    raise EArgumentNilException.Create('AFileSystem');
  FFileSystem := AFileSystem;
end;

class function TD3ViewLevelFiles.MapPath(const AMapName: string): string;
begin
  Result := ChangeFileExt(AMapName.Replace('\', '/'), '');
  if not Result.StartsWith(SMapsFolder, True) then
    Result := SMapsFolder + Result;
end;

function TD3ViewLevelFiles.TryReadText(const AName: string; out AText: AnsiString): Boolean;
var
  LData: TBytes;
begin
  AText := '';
  Result := FFileSystem.ReadFile(AName, LData);
  if Result and (Length(LData) > 0) then
    SetString(AText, PAnsiChar(@LData[0]), Length(LData));
end;

function TD3ViewLevelFiles.LoadProc(const AMapName: string): TProcFile;
var
  LText: AnsiString;
  LName: string;
begin
  LName := MapPath(AMapName) + '.proc';
  if not TryReadText(LName, LText) then
    raise ED3ViewException.CreateFmt(SNoProc, [LName]);
  Result := TProcFileFactory.CreateReader(nil).ParseText(LText, AnsiString(MapPath(AMapName)));
end;

function TD3ViewLevelFiles.LoadMap(const AMapName: string): TMapFile;
var
  LText: AnsiString;
begin
  Result := nil;
  if TryReadText(MapPath(AMapName) + '.map', LText) then
    Result := TMapFileFactory.CreateReader(nil).ParseText(LText, AnsiString(MapPath(AMapName)));
end;

end.
