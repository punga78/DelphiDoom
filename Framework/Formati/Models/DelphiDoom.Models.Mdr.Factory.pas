{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3:            }
{  composition root. Based on ioquake3, itself based on the Quake III Arena    }
{  GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc. and the ioquake3 }
{  contributors. This unit is derived from that source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.Factory;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.MdrReader.Intf, DelphiDoom.Models.MdrSkinner.Intf, DelphiDoom.Models.MdrTagLerper.Intf;

type
  /// <summary>The only place that knows the classes behind the MDR contracts</summary>
  TMdrFactory = class sealed
  public
    /// <summary>The reader of .mdr files</summary>
    class function CreateReader: IMdrReader; static;
    /// <summary>A skinner (one per thread)</summary>
    class function CreateSkinner: IMdrSkinner; static;
    /// <summary>The tags of the models</summary>
    class function CreateTagLerper: IMdrTagLerper; static;
  end;

implementation

uses
  DelphiDoom.Models.Mdr.Reader, DelphiDoom.Models.Mdr.Skinner, DelphiDoom.Models.Mdr.TagLerper;

class function TMdrFactory.CreateReader: IMdrReader;
begin
  Result := TMdrReader.Create;
end;

class function TMdrFactory.CreateSkinner: IMdrSkinner;
begin
  Result := TMdrSkinner.Create;
end;

class function TMdrFactory.CreateTagLerper: IMdrTagLerper;
begin
  Result := TMdrTagLerper.Create;
end;

end.
