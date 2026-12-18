{******************************************************************************}
{                                                                              }
{  DelphiDoom: zlib - loads DDZlib.dll and creates the IZlib it exports        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Zlib.Loader;

{$I DelphiDoom.Zlib.inc}

interface

uses
  Winapi.Windows, System.SysUtils, DelphiDoom.Zlib.Intf;

type
  /// <summary>
  ///   Owns the DLL: loads it, asks it for an IZlib and unloads it when
  ///   destroyed, after having released the interface
  /// </summary>
  /// <remarks>
  ///   Every IZlib obtained from Zlib must be released before the loader is
  ///   destroyed, because its code lives inside the DLL
  /// </remarks>
  TZlibLoader = class
  private
    FLibraryName: string;
    FHandle: HMODULE;
    FZlib: IZlib;
  public
    /// <summary>
    /// Loads the DLL by name, finds its create export and gets the IZlib from it.
    /// </summary>
    /// <exception cref="EZlibException">The DLL cannot be loaded, lacks the export or the export
    /// fails.</exception>
    constructor Create(const ALibraryName: string = DDZLIB_LIBRARY_NAME);
    destructor Destroy; override;
    /// <summary>
    /// Name of the zlib DLL passed to the constructor, DDZlib.dll by default.
    /// </summary>
    property LibraryName: string read FLibraryName;
    /// <summary>
    /// The interface from the DLL; the loader releases it before freeing the library.
    /// </summary>
    property Zlib: IZlib read FZlib;
  end;

implementation

const
  SDoesNotExport = '%s does not export %s';
  SCannotLoad = 'Cannot load %s: %s';

{ TZlibLoader }

constructor TZlibLoader.Create(const ALibraryName: string);
var
  LCreate: TDDZlibCreate;
  LCode: Integer;
begin
  inherited Create;
  FLibraryName := ALibraryName;

  FHandle := LoadLibrary(PChar(FLibraryName));
  if FHandle = 0 then
    raise EZlibException.CreateFmt(SCannotLoad,
      [FLibraryName, SysErrorMessage(GetLastError)]);

  LCreate := TDDZlibCreate(GetProcAddress(FHandle, DDZLIB_CREATE_EXPORT));
  if not Assigned(LCreate) then
    raise EZlibException.CreateFmt(SDoesNotExport,
      [FLibraryName, DDZLIB_CREATE_EXPORT]);

  LCode := LCreate(FZlib);
  if (LCode <> ZLIB_OK) or not Assigned(FZlib) then
    raise EZlibException.CreateCode(LCode);
end;

destructor TZlibLoader.Destroy;
begin
  FZlib := nil;
  if FHandle <> 0 then
    FreeLibrary(FHandle);
  inherited;
end;

end.
