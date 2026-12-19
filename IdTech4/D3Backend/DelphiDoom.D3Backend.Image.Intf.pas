{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - an image that the passes bind (contract)       }
{                                                                              }
{  What the passes ask of idImage: bind it on the current texture unit. The    }
{  loading of the images is slice 4. Written for the repository.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Image.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>An image of the backend (idImage) as the passes use it</summary>
  ID3BackendImage = interface
    ['{2B7E40C9-5D18-4A63-9F2C-81E3D6A0B547}']
    /// <summary>idImage::Bind: the image on the current texture unit</summary>
    procedure Bind;
    /// <summary>The name of the image (imgName)</summary>
    function Name: AnsiString;
  end;

implementation

end.
