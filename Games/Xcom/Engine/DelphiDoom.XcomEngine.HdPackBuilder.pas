{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - writes the files of an HD pack of sprites }
{  from the frames of a set of the data of the player (issue 217)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.HdPackBuilder;

interface

uses
  System.SysUtils, DelphiDoom.Png.Client, DelphiDoom.Xcom.Image, DelphiDoom.XcomEngine.Intf;

type
  /// <summary>What happened to the frames of a set</summary>
  TXcomHdPackTally = record
    /// <summary>Files written</summary>
    Written: Integer;
    /// <summary>Sprites that already had a file (PNG or SVG), left as they are</summary>
    Kept: Integer;
    /// <summary>Frames with nothing to see, for which no file is written</summary>
    Empty: Integer;
  end;

  /// <summary>
  ///   Makes the pack on the computer of the player: a folder for each set and a PNG for each frame, named by its
  ///   index, enlarged by TXcomHdUpscaler. A file that is already there is never written over (the player may have
  ///   drawn or retouched it). The pictures are derived from the data of the game: they are not to be shared
  /// </summary>
  // stile-ok: S05 the tally is only the result of this class
  TXcomHdPackBuilder = class
  strict private
    FFiles: IXcomFileSystem;
    FPng: TPngClient;
    FFolder: string;
    class function IsEmpty(const AImage: TXcomImage): Boolean; static;
    class function ColorsOf(const AImage: TXcomImage): TArray<Cardinal>; static;
    function Encode(const AImage: TXcomImage; AScale: Integer; ASharp: Boolean): TBytes;
  public
    /// <summary>A builder of the pack in AFolder; the PNG client is not owned</summary>
    constructor Create(const AFiles: IXcomFileSystem; APng: TPngClient; const AFolder: string);
    /// <summary>
    ///   The name the game knows a set by: the name of a terrain (a file of TERRAIN\) has no extension, the one of
    ///   the other sets has it ('CURSOR.PCK')
    /// </summary>
    class function SetNameOf(const AFileName: string): string; static;
    /// <summary>Writes the files of the frames of a set; every frame needs its palette</summary>
    function Add(const ASetName: string; const AFrames: TArray<TXcomImage>; AScale: Integer;
      ASharp: Boolean): TXcomHdPackTally;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.XcomSurface.HdUpscaler;

const
  TERRAIN_FOLDER = 'TERRAIN';
  SNoPalette = 'Xcom: a frame of %s has no palette';

constructor TXcomHdPackBuilder.Create(const AFiles: IXcomFileSystem; APng: TPngClient; const AFolder: string);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(APng) then
    raise EArgumentNilException.Create('APng');
  FFiles := AFiles;
  FPng := APng;
  FFolder := AFolder;
end;

class function TXcomHdPackBuilder.SetNameOf(const AFileName: string): string;
var
  LName: string;
  LParts: TArray<string>;
begin
  LName := UpperCase(AFileName).Replace('/', '\');
  LParts := LName.Split(['\']);
  Result := LParts[High(LParts)];
  if (Length(LParts) > 1) and (LParts[High(LParts) - 1] = TERRAIN_FOLDER) then
    Result := ChangeFileExt(Result, '');
end;

class function TXcomHdPackBuilder.IsEmpty(const AImage: TXcomImage): Boolean;
var
  LPixel: Byte;
begin
  for LPixel in AImage.Pixels do
    if LPixel <> 0 then
      Exit(False);
  Result := True;
end;

class function TXcomHdPackBuilder.ColorsOf(const AImage: TXcomImage): TArray<Cardinal>;
var
  LRgb: TBytes;
  LIndex: Integer;
begin
  LRgb := AImage.Palette.ToRgbBytes;
  SetLength(Result, Length(LRgb) div 3);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := (Cardinal(LRgb[LIndex * 3]) shl 16) or (Cardinal(LRgb[LIndex * 3 + 1]) shl 8)
      or LRgb[LIndex * 3 + 2];
end;

function TXcomHdPackBuilder.Encode(const AImage: TXcomImage; AScale: Integer; ASharp: Boolean): TBytes;
var
  LPixels: TArray<Cardinal>;
  LBytes: TBytes;
begin
  LPixels := TXcomHdUpscaler.Upscale(AImage.Pixels, AImage.Width, AImage.Height, ColorsOf(AImage), AScale, ASharp);
  // $AARRGGBB in a little endian Cardinal is B, G, R, A in memory, the layout the PNG library takes
  SetLength(LBytes, Length(LPixels) * SizeOf(Cardinal));
  Move(LPixels[0], LBytes[0], Length(LBytes));
  Result := FPng.Encode(LBytes, AImage.Width * AScale, AImage.Height * AScale);
end;

function TXcomHdPackBuilder.Add(const ASetName: string; const AFrames: TArray<TXcomImage>; AScale: Integer;
  ASharp: Boolean): TXcomHdPackTally;
var
  LFolder: string;
  LName: string;
  LIndex: Integer;
begin
  Result := Default(TXcomHdPackTally);
  LFolder := TPath.Combine(FFolder, ASetName);
  for LIndex := 0 to High(AFrames) do
  begin
    LName := TPath.Combine(LFolder, IntToStr(LIndex));
    if FFiles.FileExists(LName + '.png') or FFiles.FileExists(LName + '.svg') then
    begin
      Inc(Result.Kept);
      Continue;
    end;
    if IsEmpty(AFrames[LIndex]) then
    begin
      Inc(Result.Empty);
      Continue;
    end;
    if not AFrames[LIndex].HasPalette then
      raise EArgumentException.CreateFmt(SNoPalette, [ASetName]);
    FFiles.WriteAll(LName + '.png', Encode(AFrames[LIndex], AScale, ASharp));
    Inc(Result.Written);
  end;
end;

end.
