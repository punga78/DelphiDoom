{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the table of the images                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageManager.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf;

type
  /// <summary>
  ///   idImageManager as the renderer asks it (slice 9 of docs\DOOM3_BACKEND_ARB2.md): the images by name, the built
  ///   in ones of Init and those of the files, and what the loading of the files did
  /// </summary>
  ID3ImageManager = interface
    ['{8F31C6A4-2D57-4B09-9E6A-1C47B3D82E05}']
    /// <summary>
    ///   idImageManager::ImageFromFile: the image of the name with the way it is loaded, made the first time (the
    ///   file is read when the image is first bound); "", "default" and "_default" give the default image
    /// </summary>
    function ImageFromFile(const AName: AnsiString; const AFilter: TMaterialTextureFilter;
      const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat; const ADepth: TMaterialTextureDepth;
      const ACubeMap: TMaterialCubeMap): ID3BackendImage;
    /// <summary>idImageManager::ImageFromFunction: the image of the name with its generator, made the first time</summary>
    function ImageFromFunction(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
    /// <summary>idImageManager::GetImage: the image of the name; nil if there is none</summary>
    function GetImage(const AName: AnsiString): ID3BackendImage;
    /// <summary>The images in the table (built in and of the files)</summary>
    function ImageCount: Integer;
    /// <summary>The images of the files in the table</summary>
    function FileImageCount: Integer;
    /// <summary>The images of the files whose pixels were loaded</summary>
    function LoadedFileCount: Integer;
    /// <summary>The images of the files that could not be loaded and were given the default pixels</summary>
    function DefaultedFileCount: Integer;
    /// <summary>The names of the images of DefaultedFileCount, in the order they failed</summary>
    function DefaultedFileNames: TArray<AnsiString>;
    /// <summary>
    ///   idImageManager::PurgeAllImages: the texture of every image given back to the device; an image bound again is
    ///   loaded again (and counted again by LoadedFileCount)
    /// </summary>
    procedure PurgeAllImages;
  end;

implementation

end.
