{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the LWO loader               }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model.cpp       }
{  (idRenderModelStatic::LoadLWO). Copyright (C) 1999-2011 id Software LLC, a  }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.Loader;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Types,
  DelphiDoom.Models.Static.Intf,
  DelphiDoom.Models.StaticModelLoader.Intf;

type
  /// <summary>The bytes of a .lwo file to a static model: the reader and the converter in a row</summary>
  TLwoModelLoader = class(TInterfacedObject, IStaticModelLoader)
  strict private
    FOptions: TStaticLoadOptions;
  public
    /// <summary>Remembers the options that the converter will use; nothing is read yet.</summary>
    constructor Create(const AOptions: TStaticLoadOptions);
    /// <summary>
    /// Reads a LightWave object (IFF, big endian) and converts its first layer. LightWave Y up becomes
    /// Z up and the texture t coordinate is inverted. Polygons that are not triangles are skipped with
    /// a warning in the model.
    /// </summary>
    /// <param name="AData">Raw bytes of the .lwo file.</param>
    /// <param name="AName">Name given to the model.</param>
    /// <remarks>
    /// Raises EStaticModelException (with the byte offset) for a truncated or damaged file, a missing
    /// surface or point list, or a texture map that is not two dimensional.
    /// </remarks>
    function Load(const AData: TBytes; const AName: string): IStaticModel;
  end;

implementation

uses
  DelphiDoom.Models.Static.Lwo.Types,
  DelphiDoom.Models.Static.Lwo.Reader,
  DelphiDoom.Models.Static.Lwo.Converter;

{ TLwoModelLoader }

constructor TLwoModelLoader.Create(const AOptions: TStaticLoadOptions);
begin
  inherited Create;
  FOptions := AOptions;
end;

function TLwoModelLoader.Load(const AData: TBytes; const AName: string): IStaticModel;
var
  LReader: TLwoReader;
  LConverter: TLwoConverter;
begin
  LReader := TLwoReader.Create;
  try
    LConverter := TLwoConverter.Create(FOptions);
    try
      Result := LConverter.Convert(LReader.Read(AData), AName);
    finally
      LConverter.Free;
    end;
  finally
    LReader.Free;
  end;
end;

end.
