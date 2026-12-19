{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom formats library - the factory: the composition root        }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.Factory;

{$I DelphiDoom.Xcom.inc}

interface

uses
  System.SysUtils, DelphiDoom.Xcom.Intf;

type
  /// <summary>The only place that knows the classes behind the contracts of the xcom formats library</summary>
  TXcomFactory = class
  public
    /// <summary>The files in the folders; a file is taken from the first folder that has it</summary>
    class function CreateFolderFiles(const AFolders: array of string): IXcomDataFiles; static;
    /// <summary>Creates the decoder of SCR images.</summary>
    class function CreateScrDecoder: IXcomImageDecoder; static;
    /// <summary>Creates the decoder of SPK images.</summary>
    class function CreateSpkDecoder: IXcomImageDecoder; static;
    /// <summary>Creates the decoder of BDY images.</summary>
    class function CreateBdyDecoder: IXcomImageDecoder; static;
    /// <summary>Creates the decoder of PCK image sets.</summary>
    class function CreatePckDecoder: IXcomPckDecoder; static;
    /// <summary>Creates the decoder of DAT files.</summary>
    class function CreateDatDecoder: IXcomDatDecoder; static;
    /// <summary>Creates the reader of palettes.</summary>
    class function CreatePaletteReader: IXcomPaletteReader; static;
    /// <param name="ABytes">The whole .CAT file</param>
    /// <summary>Creates the reader of a CAT archive held in memory.</summary>
    class function CreateCatArchive(const ABytes: TBytes): IXcomCatArchive; static;
    /// <summary>Creates the reader of MAP files.</summary>
    class function CreateMapReader: IXcomMapReader; static;
    /// <summary>Creates the reader of RMP route files.</summary>
    class function CreateRouteReader: IXcomRouteReader; static;
    /// <summary>Creates the reader of MCD terrain files.</summary>
    class function CreateMcdReader: IXcomMcdReader; static;
    /// <summary>Creates the reader of the world polygons.</summary>
    class function CreateWorldReader: IXcomWorldReader; static;
    /// <summary>Creates the reader of word tables.</summary>
    class function CreateWordTableReader: IXcomWordTableReader; static;
    /// <summary>Creates the reader of LBM pictures.</summary>
    class function CreateLbmReader: IXcomLbmReader; static;
    /// <summary>The data of the game in the given files, with all the readers</summary>
    class function CreateGameData(const AFiles: IXcomDataFiles): IXcomGameData; static;
  end;

implementation

uses
  DelphiDoom.Platform.FolderFiles.Factory,
  DelphiDoom.Xcom.FolderFiles, DelphiDoom.Xcom.ScrDecoder, DelphiDoom.Xcom.SpkDecoder, DelphiDoom.Xcom.BdyDecoder,
  DelphiDoom.Xcom.PckDecoder, DelphiDoom.Xcom.DatDecoder, DelphiDoom.Xcom.PaletteReader, DelphiDoom.Xcom.CatArchive,
  DelphiDoom.Xcom.MapReader, DelphiDoom.Xcom.RouteReader, DelphiDoom.Xcom.McdReader, DelphiDoom.Xcom.WorldReader,
  DelphiDoom.Xcom.WordTableReader, DelphiDoom.Xcom.LbmReader, DelphiDoom.Xcom.GameData;

{ TXcomFactory }

class function TXcomFactory.CreateFolderFiles(const AFolders: array of string): IXcomDataFiles;
begin
  Result := TXcomFolderFiles.Create(TFolderFilesFactory.CreateFolderFiles(AFolders));
end;

class function TXcomFactory.CreateScrDecoder: IXcomImageDecoder;
begin
  Result := TXcomScrDecoder.Create;
end;

class function TXcomFactory.CreateSpkDecoder: IXcomImageDecoder;
begin
  Result := TXcomSpkDecoder.Create;
end;

class function TXcomFactory.CreateBdyDecoder: IXcomImageDecoder;
begin
  Result := TXcomBdyDecoder.Create;
end;

class function TXcomFactory.CreatePckDecoder: IXcomPckDecoder;
begin
  Result := TXcomPckDecoder.Create;
end;

class function TXcomFactory.CreateDatDecoder: IXcomDatDecoder;
begin
  Result := TXcomDatDecoder.Create;
end;

class function TXcomFactory.CreatePaletteReader: IXcomPaletteReader;
begin
  Result := TXcomPaletteReader.Create;
end;

class function TXcomFactory.CreateCatArchive(const ABytes: TBytes): IXcomCatArchive;
begin
  Result := TXcomCatArchive.Create(ABytes);
end;

class function TXcomFactory.CreateMapReader: IXcomMapReader;
begin
  Result := TXcomMapReader.Create;
end;

class function TXcomFactory.CreateRouteReader: IXcomRouteReader;
begin
  Result := TXcomRouteReader.Create;
end;

class function TXcomFactory.CreateMcdReader: IXcomMcdReader;
begin
  Result := TXcomMcdReader.Create;
end;

class function TXcomFactory.CreateWorldReader: IXcomWorldReader;
begin
  Result := TXcomWorldReader.Create;
end;

class function TXcomFactory.CreateLbmReader: IXcomLbmReader;
begin
  Result := TXcomLbmReader.Create;
end;

class function TXcomFactory.CreateWordTableReader: IXcomWordTableReader;
begin
  Result := TXcomWordTableReader.Create;
end;

class function TXcomFactory.CreateGameData(const AFiles: IXcomDataFiles): IXcomGameData;
begin
  Result := TXcomGameData.Create(AFiles, CreatePaletteReader, CreateScrDecoder, CreateSpkDecoder,
    CreateBdyDecoder, CreatePckDecoder, CreateDatDecoder, CreateMapReader, CreateRouteReader, CreateMcdReader);
end;

end.
