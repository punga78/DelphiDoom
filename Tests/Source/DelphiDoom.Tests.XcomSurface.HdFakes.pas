{******************************************************************************}
{                                                                              }
{  DelphiDoom: fakes of the HD pack of sprites for the tests (issue 217): the  }
{  files of a pack in memory and a decoder that paints a color                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdFakes;

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.Hd.Intf;

type
  /// <summary>IXcomHdFiles in memory: a file is its extension and its bytes</summary>
  // stile-ok: S05 test fakes of one contract live together
  TFakeHdFiles = class(TInterfacedObject, IXcomHdFiles)
  strict private
    FFiles: TDictionary<string, TBytes>;
    FExtensions: TDictionary<string, string>;
    class function KeyOf(const ASetName: string; AIndex: Integer): string; static;
  public
    /// <summary>A pack without files</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds the file of a sprite</summary>
    procedure Add(const ASetName: string; AIndex: Integer; const AExtension: string; const AData: TBytes);
    /// <summary>IXcomHdFiles.SetNames</summary>
    function SetNames: TArray<string>;
    /// <summary>IXcomHdFiles.Indexes</summary>
    function Indexes(const ASetName: string): TArray<Integer>;
    /// <summary>IXcomHdFiles.TryRead</summary>
    function TryRead(const ASetName: string; AIndex: Integer; out AExtension: string; out AData: TBytes): Boolean;
  end;

  /// <summary>
  ///   IXcomHdDecoder that paints the whole picture with the color in the first four bytes of the file
  ///   ($AARRGGBB, little endian); a file shorter than four bytes is refused, a file that starts with 'X' raises
  /// </summary>
  // stile-ok: S05 test fakes of one contract live together
  TFakeHdDecoder = class(TInterfacedObject, IXcomHdDecoder)
  strict private
    FCalls: Integer;
  public
    /// <summary>IXcomHdDecoder.Decode</summary>
    function Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
      out APixels: TArray<Cardinal>; out AReason: string): Boolean;
    /// <summary>How many times Decode was called</summary>
    property Calls: Integer read FCalls;
    /// <summary>The bytes of a file of one color</summary>
    class function FileOf(AColor: Cardinal): TBytes; static;
  end;

implementation

const
  SBrokenFile = 'broken file';
  STooShort = 'too short';

constructor TFakeHdFiles.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
  FExtensions := TDictionary<string, string>.Create;
end;

destructor TFakeHdFiles.Destroy;
begin
  FExtensions.Free;
  FFiles.Free;
  inherited Destroy;
end;

class function TFakeHdFiles.KeyOf(const ASetName: string; AIndex: Integer): string;
begin
  Result := UpperCase(ASetName) + '|' + IntToStr(AIndex);
end;

procedure TFakeHdFiles.Add(const ASetName: string; AIndex: Integer; const AExtension: string; const AData: TBytes);
begin
  FFiles.AddOrSetValue(KeyOf(ASetName, AIndex), AData);
  FExtensions.AddOrSetValue(KeyOf(ASetName, AIndex), AExtension);
end;

function TFakeHdFiles.SetNames: TArray<string>;
var
  LNames: TList<string>;
  LKey: string;
  LName: string;
begin
  LNames := TList<string>.Create;
  try
    for LKey in FFiles.Keys do
    begin
      LName := Copy(LKey, 1, Pos('|', LKey) - 1);
      if not LNames.Contains(LName) then
        LNames.Add(LName);
    end;
    LNames.Sort;
    Result := LNames.ToArray;
  finally
    LNames.Free;
  end;
end;

function TFakeHdFiles.Indexes(const ASetName: string): TArray<Integer>;
var
  LIndexes: TList<Integer>;
  LKey: string;
begin
  LIndexes := TList<Integer>.Create;
  try
    for LKey in FFiles.Keys do
      if Copy(LKey, 1, Pos('|', LKey) - 1) = UpperCase(ASetName) then
        LIndexes.Add(StrToInt(Copy(LKey, Pos('|', LKey) + 1, MaxInt)));
    LIndexes.Sort;
    Result := LIndexes.ToArray;
  finally
    LIndexes.Free;
  end;
end;

function TFakeHdFiles.TryRead(const ASetName: string; AIndex: Integer; out AExtension: string;
  out AData: TBytes): Boolean;
begin
  AExtension := '';
  Result := FFiles.TryGetValue(KeyOf(ASetName, AIndex), AData);
  if Result then
    AExtension := FExtensions[KeyOf(ASetName, AIndex)];
end;

function TFakeHdDecoder.Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
  out APixels: TArray<Cardinal>; out AReason: string): Boolean;
var
  LColor: Cardinal;
  LIndex: Integer;
begin
  Inc(FCalls);
  APixels := nil;
  AReason := '';
  if (Length(AData) > 0) and (AData[0] = Ord('X')) then
    raise EInvalidOpException.Create(SBrokenFile);
  if Length(AData) < 4 then
  begin
    AReason := STooShort;
    Exit(False);
  end;
  Move(AData[0], LColor, SizeOf(LColor));
  SetLength(APixels, ASpriteWidth * AScale * ASpriteHeight * AScale);
  for LIndex := 0 to High(APixels) do
    APixels[LIndex] := LColor;
  Result := True;
end;

class function TFakeHdDecoder.FileOf(AColor: Cardinal): TBytes;
begin
  SetLength(Result, SizeOf(AColor));
  Move(AColor, Result[0], SizeOf(AColor));
end;

end.
