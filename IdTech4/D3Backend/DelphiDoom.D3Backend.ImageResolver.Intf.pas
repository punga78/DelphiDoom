{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the materials (contract)         }
{                                                                              }
{  The image that the image manager gives for a name of a material stage       }
{  (idImageManager::ImageFromFile). Written for the repository.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageResolver.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>
  ///   The image of a name of a material (an image program, "_white", a file name) with the way it is loaded. The
  ///   loading itself is slice 4: until then the images are given by the caller (already uploaded, with their
  ///   texture number)
  /// </summary>
  ID3BackendImageResolver = interface
    ['{E3A50B71-6C2D-4F98-B1E4-27D9C08A5F36}']
    /// <summary>
    ///   The image of the reference (idImageManager::ImageFromFile); nil if there is none (the stage then has no
    ///   image, as a stage without a map)
    /// </summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
  end;

implementation

end.
