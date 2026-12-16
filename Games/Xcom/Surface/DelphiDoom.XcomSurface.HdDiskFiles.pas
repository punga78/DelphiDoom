{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the files of the HD pack of sprites in a }
{  folder of the disk (issue 217)                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.HdDiskFiles;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.Hd.Intf;

type
  /// <summary>
  ///   IXcomHdFiles on a folder: every folder in it is a set, every file '&lt;index&gt;.png' or '&lt;index&gt;.svg'
  ///   in a set a sprite (a PNG wins over an SVG with the same index). Other files are not looked at. The folder is
  ///   read once, when the object is made; a folder that does not exist is a pack without sets
  /// </summary>
  TXcomHdDiskFiles = class(TInterfacedObject, IXcomHdFiles)
  strict private
    FSets: TDictionary<string, string>;
    FIndexes: TObjectDictionary<string, TDictionary<Integer, string>>;
    procedure ReadSet(const AFolder: string);
    class function TryIndexOf(const AFileName: string; out AIndex: Integer; out AExtension: string): Boolean; static;
  public
    /// <summary>The pack in AFolder</summary>
    constructor Create(const AFolder: string);
    destructor Destroy; override;
    /// <summary>IXcomHdFiles.SetNames</summary>
    function SetNames: TArray<string>;
    /// <summary>IXcomHdFiles.Indexes</summary>
    function Indexes(const ASetName: string): TArray<Integer>;
    /// <summary>IXcomHdFiles.TryRead</summary>
    function TryRead(const ASetName: string; AIndex: Integer; out AExtension: string; out AData: TBytes): Boolean;
  end;

implementation

uses
  System.IOUtils;

const
  EXTENSION_PNG = 'png';
  EXTENSION_SVG = 'svg';

constructor TXcomHdDiskFiles.Create(const AFolder: string);
var
  LFolder: string;
begin
  inherited Create;
  FSets := TDictionary<string, string>.Create;
  FIndexes := TObjectDictionary<string, TDictionary<Integer, string>>.Create([doOwnsValues]);
  if (AFolder = '') or (not TDirectory.Exists(AFolder)) then
    Exit;
  for LFolder in TDirectory.GetDirectories(AFolder) do
    ReadSet(LFolder);
end;

destructor TXcomHdDiskFiles.Destroy;
begin
  FIndexes.Free;
  FSets.Free;
  inherited Destroy;
end;

class function TXcomHdDiskFiles.TryIndexOf(const AFileName: string; out AIndex: Integer;
  out AExtension: string): Boolean;
var
  LName: string;
begin
  AExtension := LowerCase(TPath.GetExtension(AFileName));
  if (AExtension <> '') and (AExtension[1] = '.') then
    Delete(AExtension, 1, 1);
  LName := TPath.GetFileNameWithoutExtension(AFileName);
  Result := ((AExtension = EXTENSION_PNG) or (AExtension = EXTENSION_SVG)) and (LName <> '')
    and (LName[1] >= '0') and (LName[1] <= '9') and TryStrToInt(LName, AIndex) and (AIndex >= 0);
end;

procedure TXcomHdDiskFiles.ReadSet(const AFolder: string);
var
  LKey: string;
  LFile: string;
  LIndex: Integer;
  LExtension: string;
  LFiles: TDictionary<Integer, string>;
  LKnown: string;
begin
  LKey := UpperCase(TPath.GetFileName(AFolder));
  LFiles := TDictionary<Integer, string>.Create;
  for LFile in TDirectory.GetFiles(AFolder) do
  begin
    if not TryIndexOf(LFile, LIndex, LExtension) then
      Continue;
    // a PNG is the drawing of the artist at its size: it wins over an SVG of the same sprite
    if LFiles.TryGetValue(LIndex, LKnown) and (LowerCase(TPath.GetExtension(LKnown)) = '.' + EXTENSION_PNG) then
      Continue;
    LFiles.AddOrSetValue(LIndex, LFile);
  end;
  if LFiles.Count = 0 then
  begin
    LFiles.Free;
    Exit;
  end;
  FSets.AddOrSetValue(LKey, TPath.GetFileName(AFolder));
  FIndexes.AddOrSetValue(LKey, LFiles);
end;

function TXcomHdDiskFiles.SetNames: TArray<string>;
begin
  Result := FSets.Values.ToArray;
  TArray.Sort<string>(Result);
end;

function TXcomHdDiskFiles.Indexes(const ASetName: string): TArray<Integer>;
var
  LFiles: TDictionary<Integer, string>;
begin
  Result := nil;
  if not FIndexes.TryGetValue(UpperCase(ASetName), LFiles) then
    Exit;
  Result := LFiles.Keys.ToArray;
  TArray.Sort<Integer>(Result);
end;

function TXcomHdDiskFiles.TryRead(const ASetName: string; AIndex: Integer; out AExtension: string;
  out AData: TBytes): Boolean;
var
  LFiles: TDictionary<Integer, string>;
  LFile: string;
begin
  AExtension := '';
  AData := nil;
  Result := FIndexes.TryGetValue(UpperCase(ASetName), LFiles) and LFiles.TryGetValue(AIndex, LFile);
  if not Result then
    Exit;
  AExtension := LowerCase(TPath.GetExtension(LFile));
  Delete(AExtension, 1, 1);
  AData := TFile.ReadAllBytes(LFile);
end;

end.
