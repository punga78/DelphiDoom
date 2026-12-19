{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of every view (contract)            }
{                                                                              }
{  What the passes ask of globalImages: the images every view uses, nothing    }
{  bound. Written for the repository.                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Images.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>The images of globalImages that the passes of slice 2 use, and BindNull</summary>
  ID3BackendImages = interface
    ['{A61C3F85-27D4-4B90-8E5A-C4F09B12D736}']
    /// <summary>globalImages->whiteImage (_white): the image of the solid depth fill</summary>
    function WhiteImage: ID3BackendImage;
    /// <summary>globalImages->alphaNotchImage (_alphaNotch): the clip plane of the mirrors in the depth fill</summary>
    function AlphaNotchImage: ID3BackendImage;
    /// <summary>idImageManager::BindNull: no texture on the current unit</summary>
    procedure BindNull;
  end;

implementation

end.
