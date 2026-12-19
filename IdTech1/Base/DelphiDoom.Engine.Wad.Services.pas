{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - WAD services made of the classes of Framework\Formati\Wad }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Wad.Services;

interface

uses
  d_delphi, DelphiDoom.Wad.Types, DelphiDoom.Wad.Intf, DelphiDoom.Wad.Pak.Intf,
  DelphiDoom.Wad.PakPathResolver.Intf, DelphiDoom.Engine.Wad.Intf;

type
  /// <summary>IEngineWadServices on top of TWadFactory and the sources of the library</summary>
  TEngineWadServices = class(TInterfacedObject, IEngineWadServices)
  public
    /// <summary>
    ///   Opens the file or folder APath as a WAD source through TWadFactory, which picks WAD, PAK, ZIP or directory
    ///   handling.
    /// </summary>
    function OpenPath(const APath: string): IWadSource;
    /// <summary>
    ///   Makes a WAD source named AName from the engine stream AStream: a single lump file when ASingleLump is True,
    ///   a normal WAD otherwise. The source owns the adapter around the stream, not the stream.
    /// </summary>
    function OpenStream(const AName: string; AStream: TDStream; ASingleLump: Boolean): IWadSource;
    /// <summary>
    ///   Wraps ADirectory in a source that can read the file APath again, so the directory can be reloaded.
    /// </summary>
    function MakeReloadable(const APath: string; const ADirectory: IWadSource): IWadSource;
    /// <summary>
    ///   Creates an empty lump directory with TWadFactory.
    /// </summary>
    function CreateDirectory: IWadDirectory;
    /// <summary>
    ///   Creates the object that finds lumps by name in ADirectory.
    /// </summary>
    function CreateFinder(const ADirectory: IWadDirectory): IWadFinder;
    /// <summary>
    ///   Creates the object that reads the data of the lumps of ADirectory.
    /// </summary>
    function CreateReader(const ADirectory: IWadDirectory): ILumpReader;
    /// <summary>
    ///   Creates a builder that writes a file of the kind AKind (WAD, PAK, ZIP and so on).
    /// </summary>
    function CreateBuilder(AKind: TWadKind): IWadBuilder;
    /// <summary>
    ///   Creates an empty index of the files inside the PAK and PK3 archives.
    /// </summary>
    function CreatePakIndex: IPakIndex;
    /// <summary>
    ///   Creates the resolver that turns a path into an entry of the PAK index AIndex.
    /// </summary>
    function CreatePakResolver(const AIndex: IPakIndex): IPakPathResolver;
  end;

implementation

uses
  DelphiDoom.Wad.Factory,
  DelphiDoom.Wad.Source.Wad,
  DelphiDoom.Wad.Source.SingleFile,
  DelphiDoom.Wad.DStreamAdapter,
  DelphiDoom.Wad.ReloadableSource;

{ TEngineWadServices }

function TEngineWadServices.OpenPath(const APath: string): IWadSource;
begin
  Result := TWadFactory.OpenPath(APath);
end;

function TEngineWadServices.OpenStream(const AName: string; AStream: TDStream;
  ASingleLump: Boolean): IWadSource;
var
  LAdapter: TDStreamAdapter;
begin
  // the source owns the adapter (and frees it if its constructor fails), not the stream
  LAdapter := TDStreamAdapter.Create(AStream);
  if ASingleLump then
    Result := TSingleFileSource.Create(AName, LAdapter, True)
  else
    Result := TWadFileSource.Create(AName, LAdapter, True);
end;

function TEngineWadServices.MakeReloadable(const APath: string;
  const ADirectory: IWadSource): IWadSource;
begin
  Result := TReloadableWadSource.Create(APath, ADirectory);
end;

function TEngineWadServices.CreateDirectory: IWadDirectory;
begin
  Result := TWadFactory.CreateDirectory;
end;

function TEngineWadServices.CreateFinder(const ADirectory: IWadDirectory): IWadFinder;
begin
  Result := TWadFactory.CreateFinder(ADirectory);
end;

function TEngineWadServices.CreateReader(const ADirectory: IWadDirectory): ILumpReader;
begin
  Result := TWadFactory.CreateReader(ADirectory);
end;

function TEngineWadServices.CreateBuilder(AKind: TWadKind): IWadBuilder;
begin
  Result := TWadFactory.CreateBuilder(AKind);
end;

function TEngineWadServices.CreatePakIndex: IPakIndex;
begin
  Result := TWadFactory.CreatePakIndex;
end;

function TEngineWadServices.CreatePakResolver(const AIndex: IPakIndex): IPakPathResolver;
begin
  Result := TWadFactory.CreatePakResolver(AIndex);
end;

end.
