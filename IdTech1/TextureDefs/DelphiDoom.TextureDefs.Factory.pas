{******************************************************************************}
{                                                                              }
{  DelphiDoom: texture definitions library - the factory: the composition root }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TextureDefs.Factory;

{$I DelphiDoom.TextureDefs.inc}

interface

uses
  DelphiDoom.Logging.Intf, DelphiDoom.TextureDefs.Intf, DelphiDoom.TextureDefs.Types;

type
  /// <summary>The only place that knows the classes behind the contracts of the texture definitions</summary>
  TTextureDefsFactory = class
  public
    /// <summary>The reader of PNAMES</summary>
    class function CreatePatchNamesReader: ITextureDefsPatchNamesReader; static;
    /// <summary>The reader of TEXTURE1..3 with the layout of the game</summary>
    class function CreateTextureLumpReader(AFormat: TTextureDefsFormat): ITextureDefsTextureLumpReader; static;
    /// <summary>The reader of TEXTURE0 with the layout of the game</summary>
    class function CreatePk3Reader(AFormat: TTextureDefsFormat): ITextureDefsPk3Reader; static;
    /// <summary>PNAMES0 and TEXTURE0 with the layout of the game</summary>
    class function CreatePk3Writer(AFormat: TTextureDefsFormat): ITextureDefsPk3Writer; static;
    /// <summary>The parser of FLATINFO</summary>
    /// <param name="ALog">May be nil</param>
    class function CreateFlatInfoParser(const ALog: ILog): ITextureDefsFlatInfoParser; static;
    /// <summary>PNAMES, TEXTURE1..3 and TEXTURE0 with the layout of the game</summary>
    class function CreateLoader(const ASource: ITextureDefsLumpSource;
      AFormat: TTextureDefsFormat): ITextureDefsLoader; overload; static;
    /// <summary>
    ///   The same with a layout for TEXTURE1..3 and one for TEXTURE0: the Strife teaser has the
    ///   old TEXTUREx of Doom, but TEXTURE0 is written by the engine with the layout of Strife
    /// </summary>
    class function CreateLoader(const ASource: ITextureDefsLumpSource;
      ALumpFormat, APk3Format: TTextureDefsFormat): ITextureDefsLoader; overload; static;
  end;

implementation

uses
  DelphiDoom.TextureDefs.PatchNamesReader, DelphiDoom.TextureDefs.TextureLumpReader,
  DelphiDoom.TextureDefs.Pk3Reader, DelphiDoom.TextureDefs.FlatInfoParser,
  DelphiDoom.TextureDefs.Loader, DelphiDoom.TextureDefs.Pk3Writer;

{ TTextureDefsFactory }

class function TTextureDefsFactory.CreatePatchNamesReader: ITextureDefsPatchNamesReader;
begin
  Result := TTextureDefsPatchNamesReader.Create;
end;

class function TTextureDefsFactory.CreateTextureLumpReader(
  AFormat: TTextureDefsFormat): ITextureDefsTextureLumpReader;
begin
  Result := TTextureDefsTextureLumpReader.Create(AFormat);
end;

class function TTextureDefsFactory.CreatePk3Reader(AFormat: TTextureDefsFormat): ITextureDefsPk3Reader;
begin
  Result := TTextureDefsPk3Reader.Create(AFormat);
end;

class function TTextureDefsFactory.CreatePk3Writer(AFormat: TTextureDefsFormat): ITextureDefsPk3Writer;
begin
  Result := TTextureDefsPk3Writer.Create(AFormat);
end;

class function TTextureDefsFactory.CreateFlatInfoParser(const ALog: ILog): ITextureDefsFlatInfoParser;
begin
  Result := TTextureDefsFlatInfoParser.Create(ALog);
end;

class function TTextureDefsFactory.CreateLoader(const ASource: ITextureDefsLumpSource;
  AFormat: TTextureDefsFormat): ITextureDefsLoader;
begin
  Result := CreateLoader(ASource, AFormat, AFormat);
end;

class function TTextureDefsFactory.CreateLoader(const ASource: ITextureDefsLumpSource;
  ALumpFormat, APk3Format: TTextureDefsFormat): ITextureDefsLoader;
begin
  Result := TTextureDefsLoader.Create(ASource, CreatePatchNamesReader,
    CreateTextureLumpReader(ALumpFormat), CreatePk3Reader(APk3Format));
end;

end.
