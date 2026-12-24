{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of the mega textures   }
{  as lines                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeMegaTextureImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.MegaTextureImages.Intf;

type
  /// <summary>
  ///   ID3MegaTextureImages whose images write "bind name"; a level image is generated at once, as image_preload 1
  ///   (the default of the original) does, and writes "generate name width height filter allowDownSize repeat depth
  ///   fnv" ("ub" in place of the hash from level 7 on, whose colour the original reads past its table)
  /// </summary>
  TTestD3FakeMegaTextureImages = class(TInterfacedObject, ID3MegaTextureImages)
  strict private
    type
      TImage = class(TInterfacedObject, ID3BackendImage, ID3GeneratedImage)
      strict private
        FLines: TStrings;
        FName: AnsiString;
      public
        constructor Create(const ALines: TStrings; const AName: AnsiString);
        procedure Bind;
        function Name: AnsiString;
        procedure GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
          const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean;
          const ARepeat: TMaterialTextureRepeat; const ADepth: TMaterialTextureDepth);
        procedure GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
          const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean;
          const ADepth: TMaterialTextureDepth);
        procedure MakeDefault;
      end;
  strict private
    FLines: TStrings;
    FBorderClamp: ID3BackendImage;
    FWhite: ID3BackendImage;
    FBlack: ID3BackendImage;
    FLevels: TDictionary<AnsiString, ID3BackendImage>;
  public
    /// <summary>The lines go to ALines (not owned)</summary>
    constructor Create(const ALines: TStrings);
    destructor Destroy; override;
    /// <summary>_borderClamp</summary>
    function BorderClampImage: ID3BackendImage;
    /// <summary>_white</summary>
    function WhiteImage: ID3BackendImage;
    /// <summary>_black</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>The image of the name as ImageFromFunction names it, made and generated the first time</summary>
    function LevelImage(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
  end;

implementation

uses
  System.AnsiStrings,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureGl;

const
  // the first level whose fill colour the original reads past its table
  FIRST_UNDEFINED_LEVEL = 7;

{ TTestD3FakeMegaTextureImages.TImage }

constructor TTestD3FakeMegaTextureImages.TImage.Create(const ALines: TStrings; const AName: AnsiString);
begin
  inherited Create;
  FLines := ALines;
  FName := AName;
end;

procedure TTestD3FakeMegaTextureImages.TImage.Bind;
begin
  FLines.Add('bind ' + string(FName));
end;

function TTestD3FakeMegaTextureImages.TImage.Name: AnsiString;
begin
  Result := FName;
end;

procedure TTestD3FakeMegaTextureImages.TImage.GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
  const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat;
  const ADepth: TMaterialTextureDepth);
var
  LLevelText: string;
  LLevel: Integer;
  LHash: string;
begin
  LLevelText := string(FName);
  LLevelText := Copy(LLevelText, LastDelimiter('_', LLevelText) + 1, MaxInt);
  if TryStrToInt(LLevelText, LLevel) and (LLevel >= FIRST_UNDEFINED_LEVEL) then
    LHash := 'ub'
  else
    LHash := TTestD3FakeMegaTextureGl.Fnv32(@APixels[0], AWidth * AHeight * 4);
  FLines.Add(Format('generate %s %d %d %d %d %d %d %s', [string(FName), AWidth, AHeight, Ord(AFilter),
    Ord(AAllowDownSize), Ord(ARepeat), Ord(ADepth), LHash]));
end;

procedure TTestD3FakeMegaTextureImages.TImage.GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
  const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ADepth: TMaterialTextureDepth);
begin
  FLines.Add('generatecube ' + string(FName));
end;

procedure TTestD3FakeMegaTextureImages.TImage.MakeDefault;
begin
  FLines.Add('makedefault ' + string(FName));
end;

{ TTestD3FakeMegaTextureImages }

constructor TTestD3FakeMegaTextureImages.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
  FBorderClamp := TImage.Create(ALines, '_borderClamp');
  FWhite := TImage.Create(ALines, '_white');
  FBlack := TImage.Create(ALines, '_black');
  FLevels := TDictionary<AnsiString, ID3BackendImage>.Create;
end;

destructor TTestD3FakeMegaTextureImages.Destroy;
begin
  FLevels.Free;
  inherited Destroy;
end;

function TTestD3FakeMegaTextureImages.BorderClampImage: ID3BackendImage;
begin
  Result := FBorderClamp;
end;

function TTestD3FakeMegaTextureImages.WhiteImage: ID3BackendImage;
begin
  Result := FWhite;
end;

function TTestD3FakeMegaTextureImages.BlackImage: ID3BackendImage;
begin
  Result := FBlack;
end;

function TTestD3FakeMegaTextureImages.LevelImage(const AName: AnsiString;
  const AGenerator: TD3ImageGenerator): ID3BackendImage;
var
  LName: AnsiString;
  LKey: AnsiString;
  LImage: TImage;
begin
  // the naming of idImageManager::ImageFromFunction (and of TD3ImageManager): ".tga" taken out, backslashes made
  // slashes, case ignored
  LName := System.AnsiStrings.StringReplace(AName, '.tga', '', [rfReplaceAll]);
  LName := System.AnsiStrings.StringReplace(LName, '\', '/', [rfReplaceAll]);
  LKey := System.AnsiStrings.LowerCase(LName);
  if FLevels.TryGetValue(LKey, Result) then
    Exit;
  LImage := TImage.Create(FLines, LName);
  Result := LImage;
  FLevels.Add(LKey, Result);
  AGenerator(LImage);
end;

end.
