{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the loading of the image files                 }
{                                                                              }
{  Port of R_LoadImageProgram (renderer\Image_program.cpp) and                 }
{  R_LoadCubeImages (renderer\Image_files.cpp) of the Doom 3 GPL Source Code   }
{  (id Software). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media     }
{  company.                                                                    }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageFileLoader;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Imaging.ImageProgram.Intf,
  DelphiDoom.D3Backend.ImageFileLoader.Intf;

type
  /// <summary>
  ///   R_LoadImageProgram on TImagingImageProgram (the image programs of Framework\Formati\Imaging read with the
  ///   idLexer of id Tech 4) and R_LoadCubeImages on six programs. The warnings of the original go to the log
  /// </summary>
  TD3ImageFileLoader = class(TInterfacedObject, ID3ImageFileLoader)
  strict private
    FSource: IImagingProgramSource;
    FLog: ILog;
  public
    /// <summary>Over the source of the images of the programs; EArgumentNilException if a dependency is nil</summary>
    constructor Create(const ASource: IImagingProgramSource; const ALog: ILog);
    /// <summary>R_LoadImageProgram: the pixels of the program; False when nothing was loaded</summary>
    function LoadImageProgram(const AName: AnsiString; out AImage: TImagingRgbaImage;
      var ADepth: TMaterialTextureDepth): Boolean;
    /// <summary>
    ///   R_LoadCubeImages with the six names of the original (_px, _nx... or _forward, _back...), the camera faces
    ///   rotated and flipped as the original does; a missing face or a face of another size is a warning and False
    /// </summary>
    function LoadCubeImages(const AName: AnsiString; const ACubeMap: TMaterialCubeMap; out AFaces: TArray<TBytes>;
      out ASize: Integer): Boolean;
  end;

implementation

uses
  DelphiDoom.Imaging.Rgba.Sampler,
  DelphiDoom.Imaging.ImageProgram.Interpreter;

resourcestring
  SImageFileLoaderSourceNil = 'The loading of the images needs the source of the image programs';
  SImageFileLoaderLogNil = 'The loading of the images needs a log';
  SImageFileLoaderMismatched = 'Mismatched sizes on cube map ''%s''';

const
  CUBE_FACES = 6;
  CAMERA_SIDES: array[0..CUBE_FACES - 1] of AnsiString = ('_forward.tga', '_back.tga', '_left.tga', '_right.tga',
    '_up.tga', '_down.tga');
  AXIS_SIDES: array[0..CUBE_FACES - 1] of AnsiString = ('_px.tga', '_nx.tga', '_py.tga', '_ny.tga', '_pz.tga',
    '_nz.tga');

{ TD3ImageFileLoader }

constructor TD3ImageFileLoader.Create(const ASource: IImagingProgramSource; const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ASource) then
    raise EArgumentNilException.Create(SImageFileLoaderSourceNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SImageFileLoaderLogNil);
  FSource := ASource;
  FLog := ALog;
end;

function TD3ImageFileLoader.LoadImageProgram(const AName: AnsiString; out AImage: TImagingRgbaImage;
  var ADepth: TMaterialTextureDepth): Boolean;
var
  LProgram: TImagingImageProgram;
  LResult: TImagingProgramResult;
begin
  AImage := Default(TImagingRgbaImage);
  LProgram := TImagingImageProgram.Create(FSource);
  try
    Result := LProgram.Load(string(AName), LResult) and not LResult.Image.IsEmpty;
  finally
    LProgram.Free;
  end;
  if not Result then
    Exit;
  AImage := LResult.Image;
  // R_ParseImageProgram_r: heightmap, addnormals and smoothnormals set *depth = TD_BUMP
  if LResult.IsBump then
    ADepth := TMaterialTextureDepth.Bump;
end;

function TD3ImageFileLoader.LoadCubeImages(const AName: AnsiString; const ACubeMap: TMaterialCubeMap;
  out AFaces: TArray<TBytes>; out ASize: Integer): Boolean;
var
  LFace: Integer;
  LImage: TImagingRgbaImage;
  LDepth: TMaterialTextureDepth;
  LSide: AnsiString;
begin
  SetLength(AFaces, CUBE_FACES);
  ASize := 0;
  for LFace := 0 to CUBE_FACES - 1 do
  begin
    if ACubeMap = TMaterialCubeMap.Camera then
      LSide := CAMERA_SIDES[LFace]
    else
      LSide := AXIS_SIDES[LFace];
    LDepth := TMaterialTextureDepth.Default;
    // a missing file leaves the width at 0: the original goes on and stops at the first size that differs
    if not LoadImageProgram(AName + LSide, LImage, LDepth) then
      LImage := Default(TImagingRgbaImage);
    if LFace = 0 then
      ASize := LImage.Width;
    if (LImage.Width <> ASize) or (LImage.Height <> ASize) then
    begin
      FLog.Warning(Format(SImageFileLoaderMismatched, [string(AName)]));
      Break;
    end;
    if (ACubeMap = TMaterialCubeMap.Camera) and not LImage.IsEmpty then
      // convert from "camera" images to native cube map images
      case LFace of
        0, 4, 5:
          TImagingRgbaSampler.RotatePic(LImage);
        1:
          begin
            TImagingRgbaSampler.RotatePic(LImage);
            TImagingRgbaSampler.HorizontalFlip(LImage);
            TImagingRgbaSampler.VerticalFlip(LImage);
          end;
        2:
          TImagingRgbaSampler.VerticalFlip(LImage);
        3:
          TImagingRgbaSampler.HorizontalFlip(LImage);
      end;
    AFaces[LFace] := LImage.Pixels;
  end;
  // the original checks only the first face and uploads the others even when they are NULL (a missing face after
  // the first one): here a cube without its six faces is not loaded
  Result := ASize > 0;
  for LFace := 0 to CUBE_FACES - 1 do
    Result := Result and Assigned(AFaces[LFace]);
end;

end.
