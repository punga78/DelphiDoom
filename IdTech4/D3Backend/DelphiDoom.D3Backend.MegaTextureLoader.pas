{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the loading of the mega textures               }
{                                                                              }
{  Port of the file and header part of idMegaTexture::InitFromMegaFile of      }
{  renderer\MegaTexture.cpp of the Doom 3 GPL Source Code. Copyright (C)       }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and trademarks, }
{  no use of the licensors' names for publicity, warranty disclaimer). The     }
{  repository as a whole is GPL v2 or later.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureLoader;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureLoader.Intf,
  DelphiDoom.D3Backend.MegaTextureFile.Intf,
  DelphiDoom.D3Backend.MegaTextureFiles.Intf,
  DelphiDoom.D3Backend.MegaTextureGl.Intf,
  DelphiDoom.D3Backend.MegaTextureImages.Intf,
  DelphiDoom.D3Backend.MegaTextureSettings.Intf;

type
  /// <summary>
  ///   InitFromMegaFile: opens megaTextures/&lt;file base without extension&gt;.mega, checks its header and makes the
  ///   TD3MegaTexture of its levels. The mega textures share the images, the GL calls and the cvars of the loader
  /// </summary>
  TD3MegaTextureLoader = class(TInterfacedObject, ID3MegaTextureLoader)
  strict private
    FFiles: ID3MegaTextureFiles;
    FImages: ID3MegaTextureImages;
    FGl: ID3MegaTextureGl;
    FSettings: ID3MegaTextureSettings;
    FLog: ILog;
  public
    /// <summary>EArgumentNilException if a dependency is nil</summary>
    constructor Create(const AFiles: ID3MegaTextureFiles; const AImages: ID3MegaTextureImages;
      const AGl: ID3MegaTextureGl; const ASettings: ID3MegaTextureSettings; const ALog: ILog);
    /// <summary>
    ///   idStr name = "megaTextures/" + AFileBase, StripFileExtension (from the last '.' of the whole path), ".mega"
    /// </summary>
    class function MegaFileName(const AFileBase: AnsiString): AnsiString; static;
    /// <summary>
    ///   The header of the file (zeros where the file is shorter than 12 bytes, which the original leaves
    ///   uninitialized); False if InitFromMegaFile rejects it: tileSize under 64, tilesWide or tilesHigh under 1
    /// </summary>
    class function ReadHeader(const AFile: ID3MegaTextureFile; out AHeader: TD3MegaTextureHeader): Boolean; static;
    /// <summary>
    ///   The mega texture of the file base; nil (with the message of the original in the log) if the file is missing
    ///   or its header is bad
    /// </summary>
    function Load(const AFileBase: AnsiString): ID3MegaTexture;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.MegaTexture;

resourcestring
  SMegaLoaderFilesNil = 'The loading of the mega textures needs the files';
  SMegaLoaderImagesNil = 'The loading of the mega textures needs the images';
  SMegaLoaderGlNil = 'The loading of the mega textures needs the GL calls';
  SMegaLoaderSettingsNil = 'The loading of the mega textures needs the cvars';
  SMegaLoaderLogNil = 'The loading of the mega textures needs a log';
  // the texts of common->Printf in MegaTexture.cpp
  SMegaLoaderFailedToOpen = 'idMegaTexture: failed to open %s';
  SMegaLoaderBadHeader = 'idMegaTexture: bad header on %s';

const
  MEGA_FOLDER = 'megaTextures/';
  MEGA_EXTENSION = '.mega';

{ TD3MegaTextureLoader }

constructor TD3MegaTextureLoader.Create(const AFiles: ID3MegaTextureFiles; const AImages: ID3MegaTextureImages;
  const AGl: ID3MegaTextureGl; const ASettings: ID3MegaTextureSettings; const ALog: ILog);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create(SMegaLoaderFilesNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SMegaLoaderImagesNil);
  if not Assigned(AGl) then
    raise EArgumentNilException.Create(SMegaLoaderGlNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SMegaLoaderSettingsNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SMegaLoaderLogNil);
  FFiles := AFiles;
  FImages := AImages;
  FGl := AGl;
  FSettings := ASettings;
  FLog := ALog;
end;

class function TD3MegaTextureLoader.MegaFileName(const AFileBase: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  Result := MEGA_FOLDER + AFileBase;
  // idStr::StripFileExtension does not stop at a slash
  for LIndex := Length(Result) downto 1 do
    if Result[LIndex] = '.' then
    begin
      SetLength(Result, LIndex - 1);
      Break;
    end;
  Result := Result + MEGA_EXTENSION;
end;

class function TD3MegaTextureLoader.ReadHeader(const AFile: ID3MegaTextureFile;
  out AHeader: TD3MegaTextureHeader): Boolean;
begin
  AHeader := Default(TD3MegaTextureHeader);
  AFile.ReadAt(0, AHeader, SizeOf(AHeader));
  Result := (AHeader.TileSize >= D3_MEGA_MIN_TILE_SIZE) and (AHeader.TilesWide >= 1) and (AHeader.TilesHigh >= 1);
end;

function TD3MegaTextureLoader.Load(const AFileBase: AnsiString): ID3MegaTexture;
var
  LName: AnsiString;
  LFile: ID3MegaTextureFile;
  LHeader: TD3MegaTextureHeader;
begin
  LName := MegaFileName(AFileBase);

  LFile := FFiles.OpenRead(LName);
  if not Assigned(LFile) then
  begin
    FLog.Info(Format(SMegaLoaderFailedToOpen, [string(LName)]));
    Exit(nil);
  end;

  if not ReadHeader(LFile, LHeader) then
  begin
    FLog.Info(Format(SMegaLoaderBadHeader, [string(LName)]));
    Exit(nil);
  end;

  Result := TD3MegaTexture.Create(LFile, LHeader, AFileBase, FImages, FGl, FSettings);
end;

end.
