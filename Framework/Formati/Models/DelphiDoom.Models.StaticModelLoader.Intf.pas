{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IStaticModelLoader                          }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_local.h   }
{  (idRenderModelStatic). Copyright (C) 1999-2011 id Software LLC, a ZeniMax   }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.StaticModelLoader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Geometry.Bounds, DelphiDoom.Models.Static.Types,
  DelphiDoom.Models.Static.Triangles, DelphiDoom.Models.Static.Intf;

type
  /// <summary>Reads the bytes of a file of one format and builds the model</summary>
  IStaticModelLoader = interface
    ['{9E4A1C77-0D5B-4B38-8F62-A13C7E905D20}']
    /// <summary>Raises EStaticModelException when the file cannot be read</summary>
    function Load(const AData: TBytes; const AName: string): IStaticModel;
  end;

implementation

end.
