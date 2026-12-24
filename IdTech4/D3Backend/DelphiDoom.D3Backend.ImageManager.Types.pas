{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the types of the table of the images           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageManager.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types;

type
  /// <summary>An image of the table as idImage keeps it: its name and the parameters its loading reads</summary>
  TD3ImageEntryInfo = record
    /// <summary>imgName</summary>
    Name: AnsiString;
    /// <summary>An image of ImageFromFile (False: of ImageFromFunction)</summary>
    IsFile: Boolean;
    Filter: TMaterialTextureFilter;
    RepeatMode: TMaterialTextureRepeat;
    AllowDownSize: Boolean;
    Depth: TMaterialTextureDepth;
    CubeMap: TMaterialCubeMap;
  end;

implementation

end.
