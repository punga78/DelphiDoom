{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the table of the images                        }
{                                                                              }
{  Port of idImageManager::Init, ImageFromFunction, ImageFromFile, GetImage    }
{  and PurgeAllImages (renderer\Image_init.cpp) and of the file part of        }
{  idImage::ActuallyLoadImage (renderer\Image_load.cpp) of the Doom 3 GPL      }
{  Source Code (id Software). Copyright (C) 1999-2011 id Software LLC, a       }
{  ZeniMax Media company.                                                      }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageManager;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.ImageSettings.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.ImageFileLoader.Intf,
  DelphiDoom.D3Backend.ImageManager.Intf,
  DelphiDoom.D3Backend.ImageManager.Types,
  DelphiDoom.D3Backend.ImageGenerators;

type
  /// <summary>
  ///   idImageManager: the images of a renderer by name (TD3GlImage), the built in images of Init, the images of the
  ///   materials (ID3BackendImageResolver) and the images of globalImages that the interactions compare by identity
  ///   (ID3BackendInteractionImages: the same instance as the one a material that names it gets). An image of a file
  ///   is loaded the first time it is bound, as the original does with image_preload 0; the precompressed files
  ///   (image_usePrecompressedTextures) are not read. An image kept after the table is freed keeps its texture, but
  ///   one never loaded cannot be loaded any more (Bind: ED3BackendException)
  /// </summary>
  TD3ImageManager = class(TInterfacedObject, ID3ImageManager, ID3BackendImageResolver, ID3BackendInteractionImages)
  strict private
    type
      /// <summary>An image of the table and the parameters of idImage that its loading reads</summary>
      TEntry = class
      public
        Name: AnsiString;
        Image: ID3BackendImage;
        IsFile: Boolean;
        Filter: TMaterialTextureFilter;
        RepeatMode: TMaterialTextureRepeat;
        AllowDownSize: Boolean;
        Depth: TMaterialTextureDepth;
        CubeMap: TMaterialCubeMap;
      end;
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3ImageSettings;
    FLog: ILog;
    FConfig: TD3ImageConfig;
    FLoader: ID3ImageFileLoader;
    FGenerators: TD3ImageGenerators;
    FEntries: TObjectList<TEntry>;
    FTable: TObjectDictionary<AnsiString, TList<TEntry>>;
    FDefaultImage: ID3BackendImage;
    FBlackImage: ID3BackendImage;
    FFlatNormalMap: ID3BackendImage;
    FAmbientNormalMap: ID3BackendImage;
    FSpecularTableImage: ID3BackendImage;
    FSpecular2DTableImage: ID3BackendImage;
    FNormalCubeMapImage: ID3BackendImage;
    FFileImages: Integer;
    FLoadedFiles: Integer;
    FDefaultedFiles: TList<AnsiString>;
    procedure Init;
    function Find(const AName: AnsiString; out AList: TList<TEntry>): Boolean;
    function AddEntry(const AName: AnsiString): TEntry;
    function FileGenerator(const AEntry: TEntry): TD3ImageGenerator;
    procedure LoadFile(const AEntry: TEntry; const AImage: ID3GeneratedImage);
    procedure FailFile(const AEntry: TEntry; const AImage: ID3GeneratedImage; const AMessage: string);
    class function CanonicalName(const AName: AnsiString): AnsiString; static;
    class function LowerAscii(const AText: AnsiString): AnsiString; static;
    class function IsDefaultName(const AName: AnsiString): Boolean; static;
  public
    /// <summary>
    ///   The table with the built in images of idImageManager::Init (made with TD3ImageGenerators, loaded when first
    ///   bound) on the device, the GL state and the context; the files come from ALoader. EArgumentNilException if a
    ///   dependency is nil
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3ImageSettings;
      const ALog: ILog; const AConfig: TD3ImageConfig; const ALoader: ID3ImageFileLoader);
    destructor Destroy; override;
    /// <summary>
    ///   idImageManager::ImageFromFile: ".tga" taken out anywhere in the name and backslashes made slashes; the same
    ///   name (case ignored) with the same filter and repeat is the same image (a built in "_" image always), another
    ///   filter or repeat makes another image, and of two references the highest allowDownSize and depth win; the
    ///   cube state of a name cannot change (ED3BackendException, common->Error of the original)
    /// </summary>
    function ImageFromFile(const AName: AnsiString; const AFilter: TMaterialTextureFilter;
      const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat; const ADepth: TMaterialTextureDepth;
      const ACubeMap: TMaterialCubeMap): ID3BackendImage;
    /// <summary>idImageManager::ImageFromFunction: the existing image of the name, or a new one with the generator</summary>
    function ImageFromFunction(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
    /// <summary>idImageManager::GetImage: the default image for "", "default" and "_default", nil for an unknown name</summary>
    function GetImage(const AName: AnsiString): ID3BackendImage;
    /// <summary>The images of the table</summary>
    function ImageCount: Integer;
    /// <summary>The images of the files</summary>
    function FileImageCount: Integer;
    /// <summary>The images of the files whose pixels were loaded</summary>
    function LoadedFileCount: Integer;
    /// <summary>The images of the files given the default pixels ("Couldn't load image")</summary>
    function DefaultedFileCount: Integer;
    /// <summary>Their names, in the order they failed</summary>
    function DefaultedFileNames: TArray<AnsiString>;
    /// <summary>idImageManager::PurgeAllImages: every texture given back; a bind loads the image again</summary>
    procedure PurgeAllImages;
    /// <summary>
    ///   The image of a stage as Material.cpp asks it: ImageFromFile(name, filter, allowPicmip, repeat, depth, cube)
    /// </summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
    /// <summary>_normalCubeMap</summary>
    function NormalCubeMap: ID3BackendImage;
    /// <summary>_ambient</summary>
    function AmbientNormalMap: ID3BackendImage;
    /// <summary>_specularTable</summary>
    function SpecularTable: ID3BackendImage;
    /// <summary>_specular2DTable</summary>
    function Specular2DTable: ID3BackendImage;
    /// <summary>_black</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>_flat</summary>
    function FlatNormalMap: ID3BackendImage;
    /// <summary>
    ///   An image of the table by its number (the order of creation: images[] of the original) and the parameters
    ///   its loading reads now; EArgumentOutOfRangeException out of 0..ImageCount - 1
    /// </summary>
    function EntryInfo(const AIndex: Integer): TD3ImageEntryInfo;
    /// <summary>The number of the image in the table; -1 if it is not one of the table</summary>
    function IndexOfImage(const AImage: ID3BackendImage): Integer;
  end;

implementation

uses
  System.AnsiStrings,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlImage;

resourcestring
  SImageManagerDeviceNil = 'The table of the images needs a device';
  SImageManagerStateNil = 'The table of the images needs the GL state';
  SImageManagerSettingsNil = 'The table of the images needs the settings of the images';
  SImageManagerLogNil = 'The table of the images needs a log';
  SImageManagerLoaderNil = 'The table of the images needs the loading of the files';
  SImageManagerCubeConflict = 'Image ''%s'' has been referenced with conflicting cube map states';
  SImageManagerNoImage = 'Couldn''t load image: %s';
  SImageManagerNoCubeImage = 'Couldn''t load cube image: %s';
  SImageManagerIndex = 'The image %d is not in the table (0..%d)';

const
  SDefaultName = 'default';
  SDefaultImageName = '_default';
  SFontImage = 'fontImage_';
  // the names of idImageManager::Init after the generators of TD3ImageGenerators: the same R_RGBA8Image and
  // makeNormalizeVectorCubeMap under other names
  RGBA8_NAMES: array[0..5] of AnsiString = ('_cinematic', '_scratch', '_scratch2', '_accum', '_scratchCubeMap',
    '_currentRender');

{ TD3ImageManager }

constructor TD3ImageManager.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3ImageSettings; const ALog: ILog; const AConfig: TD3ImageConfig;
  const ALoader: ID3ImageFileLoader);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SImageManagerDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SImageManagerStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SImageManagerSettingsNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SImageManagerLogNil);
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create(SImageManagerLoaderNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FLog := ALog;
  FConfig := AConfig;
  FLoader := ALoader;
  FGenerators := TD3ImageGenerators.Create(ADevice, ASettings, AConfig);
  FEntries := TObjectList<TEntry>.Create(True);
  FTable := TObjectDictionary<AnsiString, TList<TEntry>>.Create([doOwnsValues]);
  FDefaultedFiles := TList<AnsiString>.Create;
  Init;
end;

destructor TD3ImageManager.Destroy;
var
  LEntry: TEntry;
begin
  FDefaultImage := nil;
  FBlackImage := nil;
  FFlatNormalMap := nil;
  FAmbientNormalMap := nil;
  FSpecularTableImage := nil;
  FSpecular2DTableImage := nil;
  FNormalCubeMapImage := nil;
  FDefaultedFiles.Free;
  FTable.Free;
  // a caller can keep an image after the table: its generator points to the table, its entry and its generators
  if Assigned(FEntries) then
    for LEntry in FEntries do
      if Assigned(LEntry.Image) then
        ((LEntry.Image as TObject) as TD3GlImage).DetachGenerator;
  FEntries.Free;
  FGenerators.Free;
  inherited Destroy;
end;

procedure TD3ImageManager.Init;
var
  LName: AnsiString;
  LGenerator: TD3ImageGenerator;
  LList: TList<TEntry>;
begin
  // idImageManager::Init, in its order
  for LName in TD3ImageGenerators.BuiltInNames do
    if (LName <> '_rgba8') and (LName <> '_rgb8') then
      ImageFromFunction(LName, FGenerators.ByName(LName));
  for LName in RGBA8_NAMES do
  begin
    if LName = '_scratchCubeMap' then
      LGenerator := FGenerators.NormalizeCubeMap()
    else
      LGenerator := FGenerators.Rgba8Image();
    ImageFromFunction(LName, LGenerator);
  end;
  // GetImage gives FDefaultImage for its names: the table has it
  if Find(SDefaultImageName, LList) then
    FDefaultImage := LList[0].Image;
  FBlackImage := GetImage('_black');
  FFlatNormalMap := GetImage('_flat');
  FAmbientNormalMap := GetImage('_ambient');
  FSpecularTableImage := GetImage('_specularTable');
  FSpecular2DTableImage := GetImage('_specular2DTable');
  FNormalCubeMapImage := GetImage('_normalCubeMap');
end;

class function TD3ImageManager.LowerAscii(const AText: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  Result := AText;
  for LIndex := 1 to Length(Result) do
    if Result[LIndex] in ['A'..'Z'] then
      Result[LIndex] := AnsiChar(Ord(Result[LIndex]) + 32);
end;

class function TD3ImageManager.CanonicalName(const AName: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  // idStr::Replace( ".tga", "" ) is case sensitive, then BackSlashesToSlashes
  Result := System.AnsiStrings.StringReplace(AName, '.tga', '', [rfReplaceAll]);
  for LIndex := 1 to Length(Result) do
    if Result[LIndex] = '\' then
      Result[LIndex] := '/';
end;

class function TD3ImageManager.IsDefaultName(const AName: AnsiString): Boolean;
var
  LLower: AnsiString;
begin
  LLower := LowerAscii(AName);
  Result := (AName = '') or (LLower = SDefaultName) or (LLower = SDefaultImageName);
end;

function TD3ImageManager.Find(const AName: AnsiString; out AList: TList<TEntry>): Boolean;
begin
  Result := FTable.TryGetValue(LowerAscii(AName), AList);
end;

function TD3ImageManager.AddEntry(const AName: AnsiString): TEntry;
var
  LList: TList<TEntry>;
begin
  Result := TEntry.Create;
  FEntries.Add(Result);
  Result.Name := AName;
  if not Find(AName, LList) then
  begin
    LList := TList<TEntry>.Create;
    FTable.Add(LowerAscii(AName), LList);
  end;
  // AllocImage puts the new image at the head of its hash chain
  LList.Insert(0, Result);
end;

function TD3ImageManager.ImageFromFunction(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
var
  LName: AnsiString;
  LList: TList<TEntry>;
begin
  LName := CanonicalName(AName);
  if Find(LName, LList) then
    // the original only prints "reused image with mixed generators" when the generator differs
    Exit(LList[0].Image);
  Result := TD3GlImage.Create(FDevice, FState, FSettings, FLog, FConfig, LName, AGenerator);
  AddEntry(LName).Image := Result;
end;

function TD3ImageManager.ImageFromFile(const AName: AnsiString; const AFilter: TMaterialTextureFilter;
  const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat; const ADepth: TMaterialTextureDepth;
  const ACubeMap: TMaterialCubeMap): ID3BackendImage;
var
  LName: AnsiString;
  LList: TList<TEntry>;
  LEntry: TEntry;
  LAllowDownSize: Boolean;
  LDepth: TMaterialTextureDepth;
begin
  if IsDefaultName(AName) then
    Exit(FDefaultImage);
  LName := CanonicalName(AName);
  LAllowDownSize := AAllowDownSize;
  LDepth := ADepth;
  if Find(LName, LList) then
    for LEntry in LList do
    begin
      // the built in's, like _white and _flat always match the other options
      // the name can be empty (".tga" taken out): the original reads its terminator
      if (LName <> '') and (LName[1] = '_') then
        Exit(LEntry.Image);
      if LEntry.CubeMap <> ACubeMap then
        raise ED3BackendException.CreateFmt(SImageManagerCubeConflict, [string(AName)]);
      if (LEntry.Filter <> AFilter) or (LEntry.RepeatMode <> ARepeat) then
        Continue;
      if (LEntry.AllowDownSize = LAllowDownSize) and (LEntry.Depth = LDepth) then
        Exit(LEntry.Image);
      // the same image with another allowDownSize or depth: the highest of the two
      if not LEntry.AllowDownSize then
        LAllowDownSize := False;
      if Ord(LEntry.Depth) > Ord(LDepth) then
        LDepth := LEntry.Depth;
      // an image already loaded keeps its texture (image_preload 0: it is not loaded again)
      LEntry.AllowDownSize := LAllowDownSize;
      LEntry.Depth := LDepth;
      Exit(LEntry.Image);
    end;
  // HACK of the original: the fonts are not mip mapped
  if System.AnsiStrings.AnsiPos(SFontImage, LName) > 0 then
    LAllowDownSize := False;
  LEntry := AddEntry(LName);
  LEntry.IsFile := True;
  LEntry.Filter := AFilter;
  LEntry.RepeatMode := ARepeat;
  LEntry.AllowDownSize := LAllowDownSize;
  LEntry.Depth := LDepth;
  LEntry.CubeMap := ACubeMap;
  LEntry.Image := TD3GlImage.Create(FDevice, FState, FSettings, FLog, FConfig, LName, FileGenerator(LEntry));
  Inc(FFileImages);
  Result := LEntry.Image;
end;

function TD3ImageManager.FileGenerator(const AEntry: TEntry): TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    begin
      LoadFile(AEntry, AImage);
    end;
end;

procedure TD3ImageManager.LoadFile(const AEntry: TEntry; const AImage: ID3GeneratedImage);
var
  LImage: TImagingRgbaImage;
  LDepth: TMaterialTextureDepth;
  LFaces: TArray<TBytes>;
  LSize: Integer;
begin
  // idImage::ActuallyLoadImage of an image of a file, without the precompressed and the partial images
  if AEntry.CubeMap <> TMaterialCubeMap.Flat2D then
  begin
    if not FLoader.LoadCubeImages(AEntry.Name, AEntry.CubeMap, LFaces, LSize) then
    begin
      FailFile(AEntry, AImage, Format(SImageManagerNoCubeImage, [string(AEntry.Name)]));
      Exit;
    end;
    AImage.GenerateCubeImage(LFaces, LSize, AEntry.Filter, AEntry.AllowDownSize, AEntry.Depth);
  end
  else
  begin
    LDepth := AEntry.Depth;
    if not FLoader.LoadImageProgram(AEntry.Name, LImage, LDepth) then
    begin
      FailFile(AEntry, AImage, Format(SImageManagerNoImage, [string(AEntry.Name)]));
      Exit;
    end;
    // R_LoadImageProgram writes the depth of the image (TD_BUMP for a normal map made by the program)
    AEntry.Depth := LDepth;
    AImage.GenerateImage(LImage.Pixels, LImage.Width, LImage.Height, AEntry.Filter, AEntry.AllowDownSize,
      AEntry.RepeatMode, AEntry.Depth);
  end;
  Inc(FLoadedFiles);
end;

procedure TD3ImageManager.FailFile(const AEntry: TEntry; const AImage: ID3GeneratedImage; const AMessage: string);
begin
  FLog.Warning(AMessage);
  FDefaultedFiles.Add(AEntry.Name);
  AImage.MakeDefault;
end;

function TD3ImageManager.GetImage(const AName: AnsiString): ID3BackendImage;
var
  LList: TList<TEntry>;
begin
  if IsDefaultName(AName) then
    Exit(FDefaultImage);
  if Find(CanonicalName(AName), LList) then
    Exit(LList[0].Image);
  Result := nil;
end;

function TD3ImageManager.ImageCount: Integer;
begin
  Result := FEntries.Count;
end;

function TD3ImageManager.FileImageCount: Integer;
begin
  Result := FFileImages;
end;

function TD3ImageManager.LoadedFileCount: Integer;
begin
  Result := FLoadedFiles;
end;

function TD3ImageManager.DefaultedFileCount: Integer;
begin
  Result := FDefaultedFiles.Count;
end;

function TD3ImageManager.DefaultedFileNames: TArray<AnsiString>;
begin
  Result := FDefaultedFiles.ToArray;
end;

procedure TD3ImageManager.PurgeAllImages;
var
  LEntry: TEntry;
begin
  // the built in images too, as the original: their generators make them again at the next bind
  for LEntry in FEntries do
    if Assigned(LEntry.Image) then
      ((LEntry.Image as TObject) as TD3GlImage).PurgeImage;
end;

function TD3ImageManager.ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
begin
  Result := ImageFromFile(AImage.Name, AImage.Filter, AImage.AllowPicmip, AImage.RepeatMode, AImage.Depth,
    AImage.CubeMap);
end;

function TD3ImageManager.NormalCubeMap: ID3BackendImage;
begin
  Result := FNormalCubeMapImage;
end;

function TD3ImageManager.AmbientNormalMap: ID3BackendImage;
begin
  Result := FAmbientNormalMap;
end;

function TD3ImageManager.SpecularTable: ID3BackendImage;
begin
  Result := FSpecularTableImage;
end;

function TD3ImageManager.Specular2DTable: ID3BackendImage;
begin
  Result := FSpecular2DTableImage;
end;

function TD3ImageManager.BlackImage: ID3BackendImage;
begin
  Result := FBlackImage;
end;

function TD3ImageManager.FlatNormalMap: ID3BackendImage;
begin
  Result := FFlatNormalMap;
end;

function TD3ImageManager.EntryInfo(const AIndex: Integer): TD3ImageEntryInfo;
var
  LEntry: TEntry;
begin
  if (AIndex < 0) or (AIndex >= FEntries.Count) then
    raise EArgumentOutOfRangeException.CreateFmt(SImageManagerIndex, [AIndex, FEntries.Count - 1]);
  LEntry := FEntries[AIndex];
  Result.Name := LEntry.Name;
  Result.IsFile := LEntry.IsFile;
  Result.Filter := LEntry.Filter;
  Result.RepeatMode := LEntry.RepeatMode;
  Result.AllowDownSize := LEntry.AllowDownSize;
  Result.Depth := LEntry.Depth;
  Result.CubeMap := LEntry.CubeMap;
end;

function TD3ImageManager.IndexOfImage(const AImage: ID3BackendImage): Integer;
begin
  for Result := 0 to FEntries.Count - 1 do
    if FEntries[Result].Image = AImage then
      Exit;
  Result := -1;
end;

end.
