{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 session - fake files of the saves           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.SessionSaveFilesFake;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.D3Host.SessionMenu.Intf;

type
  /// <summary>
  ///   The files of the saves in memory: text and timestamp by relative path, the listing in the order the files were
  ///   added, every remove written in the log; the dates are <c>date N</c> and a tab and <c>time N</c>
  /// </summary>
  TFakeSessionSaveFiles = class(TInterfacedObject, ID3SessionSaveFiles)
  strict private
    FTexts: TDictionary<AnsiString, AnsiString>;
    FTimes: TDictionary<AnsiString, Int64>;
    FOrder: TList<AnsiString>;
    FRemoved: TStringList;
  public
    /// <summary>No file</summary>
    constructor Create;
    /// <summary>Frees the files</summary>
    destructor Destroy; override;
    /// <summary>A file with its text and its timestamp</summary>
    procedure AddFile(const ARelativePath, AText: AnsiString; const ATimeStamp: Int64);
    /// <summary>The fake <c>ListFiles</c>: the names of the folder with the extension, as added</summary>
    function ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
    /// <summary>The fake <c>FileTimestamp</c>: the one given, 0 for a missing file</summary>
    function FileTimestamp(const ARelativePath: AnsiString): Int64;
    /// <summary>The fake <c>FileExists</c></summary>
    function FileExists(const ARelativePath: AnsiString): Boolean;
    /// <summary>The fake <c>ReadText</c></summary>
    function ReadText(const ARelativePath: AnsiString; out AText: AnsiString): Boolean;
    /// <summary>The fake <c>RemoveFile</c>: written in <c>Removed</c>, the file goes</summary>
    procedure RemoveFile(const ARelativePath: AnsiString);
    /// <summary>The fake <c>TimeStampToStr</c>: <c>date N</c>, a tab, <c>time N</c></summary>
    function TimeStampToStr(const ATimeStamp: Int64): AnsiString;
    /// <summary>The paths removed, in order</summary>
    property Removed: TStringList read FRemoved;
  end;

implementation

uses
  System.SysUtils;

constructor TFakeSessionSaveFiles.Create;
begin
  inherited Create;
  FTexts := TDictionary<AnsiString, AnsiString>.Create;
  FTimes := TDictionary<AnsiString, Int64>.Create;
  FOrder := TList<AnsiString>.Create;
  FRemoved := TStringList.Create;
end;

destructor TFakeSessionSaveFiles.Destroy;
begin
  FRemoved.Free;
  FOrder.Free;
  FTimes.Free;
  FTexts.Free;
  inherited Destroy;
end;

procedure TFakeSessionSaveFiles.AddFile(const ARelativePath, AText: AnsiString; const ATimeStamp: Int64);
begin
  if not FTexts.ContainsKey(ARelativePath) then
    FOrder.Add(ARelativePath);
  FTexts.AddOrSetValue(ARelativePath, AText);
  FTimes.AddOrSetValue(ARelativePath, ATimeStamp);
end;

function TFakeSessionSaveFiles.ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
var
  LPath: AnsiString;
  LPrefix: AnsiString;
begin
  Result := nil;
  LPrefix := AFolder + '/';
  for LPath in FOrder do
    if (Copy(LPath, 1, Length(LPrefix)) = LPrefix) and
      (Copy(LPath, Length(LPath) - Length(AExtension) + 1, MaxInt) = AExtension) then
      Result := Result + [Copy(LPath, Length(LPrefix) + 1, MaxInt)];
end;

function TFakeSessionSaveFiles.FileTimestamp(const ARelativePath: AnsiString): Int64;
begin
  if not FTimes.TryGetValue(ARelativePath, Result) then
    Result := 0;
end;

function TFakeSessionSaveFiles.FileExists(const ARelativePath: AnsiString): Boolean;
begin
  Result := FTexts.ContainsKey(ARelativePath);
end;

function TFakeSessionSaveFiles.ReadText(const ARelativePath: AnsiString; out AText: AnsiString): Boolean;
begin
  Result := FTexts.TryGetValue(ARelativePath, AText);
end;

procedure TFakeSessionSaveFiles.RemoveFile(const ARelativePath: AnsiString);
begin
  FRemoved.Add(string(ARelativePath));
  FTexts.Remove(ARelativePath);
  FTimes.Remove(ARelativePath);
  FOrder.Remove(ARelativePath);
end;

function TFakeSessionSaveFiles.TimeStampToStr(const ATimeStamp: Int64): AnsiString;
begin
  Result := AnsiString(Format('date %d'#9'time %d', [ATimeStamp, ATimeStamp]));
end;

end.
