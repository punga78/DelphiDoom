{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IMd3Reader                                  }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_md3.cpp,  }
{  renderer\Model_local.h. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md3Reader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Geometry.Bounds, DelphiDoom.Models.Static.Intf,
  DelphiDoom.Models.Static.Md3.Types, DelphiDoom.Models.Static.Md3.Intf;

type
  /// <summary>Reads the bytes of an .md3 file into a model with all its frames</summary>
  IMd3Reader = interface
    ['{C47E91A8-2B3D-4F56-8E10-6A9D5B2C7F83}']
    /// <summary>Raises EStaticModelException when the file cannot be read</summary>
    function Read(const AData: TBytes; const AName: string): IMd3Model;
  end;

implementation

end.
