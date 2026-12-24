{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: composition root       }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4.Factory;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Md4Reader.Intf, DelphiDoom.Models.Md4Skinner.Intf;

type
  /// <summary>The only place that knows the classes behind the MD4 contracts</summary>
  TMd4Factory = class sealed
  public
    /// <summary>The reader of .md4 files</summary>
    class function CreateReader: IMd4Reader; static;
    /// <summary>A skinner (one per thread)</summary>
    class function CreateSkinner: IMd4Skinner; static;
  end;

implementation

uses
  DelphiDoom.Models.Md4.Reader, DelphiDoom.Models.Md4.Skinner;

class function TMd4Factory.CreateReader: IMd4Reader;
begin
  Result := TMd4Reader.Create;
end;

class function TMd4Factory.CreateSkinner: IMd4Skinner;
begin
  Result := TMd4Skinner.Create;
end;

end.
