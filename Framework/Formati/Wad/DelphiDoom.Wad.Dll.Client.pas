{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - the library through the DLL                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Dll.Client;

interface

uses
  System.SysUtils, DelphiDoom.Wad.Types, DelphiDoom.Wad.Intf, DelphiDoom.Wad.Dll.Intf;

type
  /// <summary>
  ///   What TWadFactory is, but through an IWadDll: the objects it gives are the interfaces
  ///   of the library (IWadSource, IWadDirectory, IWadBuilder ...), so the code that uses the
  ///   library works the same on the DLL, on the engine linked in the executable or on a fake
  ///   IWadDll in the tests. The IWadDll is given by the constructor
  /// </summary>
  /// <remarks>
  ///   The sources and the directories of one client work together; those of a client and
  ///   those of the classes of the library do not mix
  /// </remarks>
  TWadDllClient = class
  private
    FDll: IWadDll;
  public
    /// <summary>
    /// Creates a client over a DLL entry point.
    /// </summary>
    /// <remarks>Raises EArgumentNilException if ADll is nil.</remarks>
    constructor Create(const ADll: IWadDll);
    /// <summary>
    /// Opens a path through the DLL and wraps the result as an IWadSource whose entries are read at
    /// once.
    /// </summary>
    /// <remarks>Raises EWadException with the DLL message if the call fails.</remarks>
    function OpenPath(const APath: string): IWadSource;
    /// <summary>
    /// Gives the bytes to the DLL, which copies them, and wraps the result as a source.
    /// </summary>
    /// <remarks>Raises EWadException if ABytes is empty or the DLL refuses it.</remarks>
    function OpenBytes(const AName: string; const ABytes: TBytes): IWadSource;
    /// <summary>
    /// Creates a directory in the DLL and wraps it as an IWadDirectory that also searches and
    /// reads.
    /// </summary>
    function CreateDirectory: IWadDirectory;
    /// <summary>
    /// Returns the directory as an IWadFinder.
    /// </summary>
    /// <remarks>Raises EWadException if the directory does not support searching by name.</remarks>
    function CreateFinder(const ADirectory: IWadDirectory): IWadFinder;
    /// <summary>
    /// Returns the directory as an ILumpReader.
    /// </summary>
    /// <remarks>Raises EWadException if the directory cannot read lumps.</remarks>
    function CreateReader(const ADirectory: IWadDirectory): ILumpReader;
    /// <summary>
    /// Creates a builder in the DLL and wraps it as an IWadBuilder.
    /// </summary>
    function CreateBuilder(AKind: TWadKind = TWadKind.PWad): IWadBuilder;
  end;

implementation

uses
  DelphiDoom.Wad.Dll.ClientCheck, DelphiDoom.Wad.Dll.ClientSource,
  DelphiDoom.Wad.Dll.ClientDirectory, DelphiDoom.Wad.Dll.ClientBuilder;

const
  STheDirectoryDoesNotReadLumps = 'The directory does not read lumps';
  STheDirectoryDoesNotSearchByName = 'The directory does not search by name';
  SIsEmpty = '%s is empty';

{ TWadDllClient }

constructor TWadDllClient.Create(const ADll: IWadDll);
begin
  inherited Create;
  if not Assigned(ADll) then
    raise EArgumentNilException.Create('ADll');
  FDll := ADll;
end;

function TWadDllClient.OpenPath(const APath: string): IWadSource;
var
  LPath: UTF8String;
  LSource: IWadDllSource;
begin
  LPath := UTF8String(APath);
  TWadDllClientCheck.Check(FDll, FDll.OpenPath(PAnsiChar(LPath), LSource));
  Result := TWadDllClientSource.Create(FDll, LSource);
end;

function TWadDllClient.OpenBytes(const AName: string; const ABytes: TBytes): IWadSource;
var
  LName: UTF8String;
  LSource: IWadDllSource;
begin
  LName := UTF8String(AName);
  if Length(ABytes) = 0 then
    raise EWadException.CreateFmt(SIsEmpty, [AName]);
  TWadDllClientCheck.Check(FDll, FDll.OpenMemory(PAnsiChar(LName), @ABytes[0], Cardinal(Length(ABytes)),
    LSource));
  Result := TWadDllClientSource.Create(FDll, LSource);
end;

function TWadDllClient.CreateDirectory: IWadDirectory;
var
  LDirectory: IWadDllDirectory;
begin
  TWadDllClientCheck.Check(FDll, FDll.CreateDirectory(LDirectory));
  Result := TWadDllClientDirectory.Create(FDll, LDirectory);
end;

function TWadDllClient.CreateFinder(const ADirectory: IWadDirectory): IWadFinder;
begin
  if not Supports(ADirectory, IWadFinder, Result) then
    raise EWadException.Create(STheDirectoryDoesNotSearchByName);
end;

function TWadDllClient.CreateReader(const ADirectory: IWadDirectory): ILumpReader;
begin
  if not Supports(ADirectory, ILumpReader, Result) then
    raise EWadException.Create(STheDirectoryDoesNotReadLumps);
end;

function TWadDllClient.CreateBuilder(AKind: TWadKind): IWadBuilder;
var
  LBuilder: IWadDllBuilder;
begin
  TWadDllClientCheck.Check(FDll, FDll.CreateBuilder(Ord(AKind), LBuilder));
  Result := TWadDllClientBuilder.Create(FDll, LBuilder);
end;

end.
