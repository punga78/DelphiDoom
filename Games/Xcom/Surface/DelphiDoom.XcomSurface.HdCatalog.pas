{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the catalog of the HD pack of sprites    }
{  (issue 217): (set, index) -> picture at the scale of the screen, kept       }
{  until the scale changes                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.HdCatalog;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.HdImage, DelphiDoom.XcomSurface.Hd.Intf;

type
  /// <summary>
  ///   IXcomHdCatalog on the files of a pack and a decoder for each kind of file. A picture is decoded the first time
  ///   it is asked for at a scale and kept; asking for another scale forgets them all (they are made again at the
  ///   new one). A file that cannot be used is remembered as missing, with a warning, and not read again at that
  ///   scale
  /// </summary>
  TXcomHdCatalog = class(TInterfacedObject, IXcomHdCatalog)
  strict private
    FFiles: IXcomHdFiles;
    FDecoders: TDictionary<string, IXcomHdDecoder>;
    FImages: TObjectDictionary<string, TXcomHdImage>;
    FScale: Integer;
    FWarnings: TList<string>;
    FDecodeCount: Integer;
    FOnWarning: TXcomHdWarning;
    function Make(const ASetName: string; AIndex, ASpriteWidth, ASpriteHeight, AScale: Integer): TXcomHdImage;
  public
    /// <summary>A catalog on a pack (not nil); AOnWarning, when given, hears every warning when it happens (the log)</summary>
    constructor Create(const AFiles: IXcomHdFiles; const AOnWarning: TXcomHdWarning = nil);
    destructor Destroy; override;
    /// <summary>The decoder of the files with an extension (lower case, no dot); the last one given wins</summary>
    procedure AddDecoder(const AExtension: string; const ADecoder: IXcomHdDecoder);
    /// <summary>IXcomHdCatalog.SetNames</summary>
    function SetNames: TArray<string>;
    /// <summary>IXcomHdCatalog.Indexes</summary>
    function Indexes(const ASetName: string): TArray<Integer>;
    /// <summary>IXcomHdCatalog.Find</summary>
    function Find(const ASetName: string; AIndex, ASpriteWidth, ASpriteHeight, AScale: Integer): TXcomHdImage;
    /// <summary>IXcomHdCatalog.Warnings</summary>
    function Warnings: TArray<string>;
    /// <summary>IXcomHdCatalog.Warn</summary>
    procedure Warn(const AText: string);
    /// <summary>How many files were decoded since the catalog was made (the cache is what keeps it low)</summary>
    property DecodeCount: Integer read FDecodeCount;
  end;

implementation

const
  SNoDecoder = '%s %d: no decoder for the files .%s';
  SNotUsed = '%s %d: %s';
  SBadSize = 'the decoder gave a picture of another size';

constructor TXcomHdCatalog.Create(const AFiles: IXcomHdFiles; const AOnWarning: TXcomHdWarning);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FFiles := AFiles;
  FOnWarning := AOnWarning;
  FDecoders := TDictionary<string, IXcomHdDecoder>.Create;
  FImages := TObjectDictionary<string, TXcomHdImage>.Create([doOwnsValues]);
  FWarnings := TList<string>.Create;
end;

destructor TXcomHdCatalog.Destroy;
begin
  FWarnings.Free;
  FImages.Free;
  FDecoders.Free;
  inherited Destroy;
end;

procedure TXcomHdCatalog.AddDecoder(const AExtension: string; const ADecoder: IXcomHdDecoder);
begin
  if not Assigned(ADecoder) then
    raise EArgumentNilException.Create('ADecoder');
  FDecoders.AddOrSetValue(LowerCase(AExtension), ADecoder);
end;

function TXcomHdCatalog.SetNames: TArray<string>;
begin
  Result := FFiles.SetNames;
end;

function TXcomHdCatalog.Indexes(const ASetName: string): TArray<Integer>;
begin
  Result := FFiles.Indexes(ASetName);
end;

function TXcomHdCatalog.Warnings: TArray<string>;
begin
  Result := FWarnings.ToArray;
end;

procedure TXcomHdCatalog.Warn(const AText: string);
begin
  FWarnings.Add(AText);
  if Assigned(FOnWarning) then
    FOnWarning(AText);
end;

function TXcomHdCatalog.Make(const ASetName: string; AIndex, ASpriteWidth, ASpriteHeight,
  AScale: Integer): TXcomHdImage;
var
  LExtension: string;
  LData: TBytes;
  LDecoder: IXcomHdDecoder;
  LPixels: TArray<Cardinal>;
  LReason: string;
begin
  Result := nil;
  if not FFiles.TryRead(ASetName, AIndex, LExtension, LData) then
    Exit;
  if not FDecoders.TryGetValue(LExtension, LDecoder) then
  begin
    Warn(Format(SNoDecoder, [ASetName, AIndex, LExtension]));
    Exit;
  end;
  Inc(FDecodeCount);
  LReason := '';
  // a broken file of the pack must not stop the game: it is a warning and the original sprite stays
  try
    if not LDecoder.Decode(LData, ASpriteWidth, ASpriteHeight, AScale, LPixels, LReason) then
      LPixels := nil;
  except
    on E: Exception do
    begin
      LPixels := nil;
      LReason := E.ClassName + ': ' + E.Message;
    end;
  end;
  if Length(LPixels) <> ASpriteWidth * AScale * ASpriteHeight * AScale then
  begin
    if LReason = '' then
      LReason := SBadSize;
    Warn(Format(SNotUsed, [ASetName, AIndex, LReason]));
    Exit;
  end;
  // a picture that is used, with something to say about it: told once, not again at every scale
  if (LReason <> '') and not FWarnings.Contains(Format(SNotUsed, [ASetName, AIndex, LReason])) then
    Warn(Format(SNotUsed, [ASetName, AIndex, LReason]));
  Result := TXcomHdImage.Create(ASpriteWidth * AScale, ASpriteHeight * AScale, AScale, LPixels);
end;

function TXcomHdCatalog.Find(const ASetName: string; AIndex, ASpriteWidth, ASpriteHeight,
  AScale: Integer): TXcomHdImage;
var
  LKey: string;
begin
  Result := nil;
  if (AScale <= 0) or (ASpriteWidth <= 0) or (ASpriteHeight <= 0) then
    Exit;
  // the pictures are of one scale: another one makes them all again
  if AScale <> FScale then
  begin
    FImages.Clear;
    FScale := AScale;
  end;
  LKey := Format('%s|%d|%d|%d', [UpperCase(ASetName), AIndex, ASpriteWidth, ASpriteHeight]);
  if FImages.TryGetValue(LKey, Result) then
    Exit;
  Result := Make(ASetName, AIndex, ASpriteWidth, ASpriteHeight, AScale);
  // nil too: a sprite without a usable file is not looked for again
  FImages.Add(LKey, Result);
end;

end.
