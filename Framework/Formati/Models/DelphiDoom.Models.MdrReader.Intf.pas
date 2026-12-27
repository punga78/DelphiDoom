{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: reader     }
{  contract. Based on ioquake3 (renderergl1\tr_model.c), itself based on the  }
{  Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc.  }
{  and the ioquake3 contributors. This unit is derived from that source code   }
{  and is therefore available under the GNU General Public License, version 2 }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.MdrReader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Mdr.Intf;

type
  /// <summary>R_LoadMDR of renderergl1\tr_model.c</summary>
  IMdrReader = interface
    ['{C3F18A62-4E9D-4B71-8D05-2A6E7F19B3C8}']
    /// <summary>
    ///   Decodes a little endian MDR file (the ident is not looked at: R_RegisterMDR checks it). EMdrException, with
    ///   the reason, where R_LoadMDR refuses the file, and also for a block outside the file or a bone or vertex
    ///   number that names nothing (the C reads outside the buffers there)
    /// </summary>
    function Read(const AData: TBytes; const AName: AnsiString): IMdrModel;
  end;

implementation

end.
