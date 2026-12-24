{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - the loading of the compiler libraries through Windows     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.LibraryApi.Windows;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

uses
  DelphiDoom.Ddc.LibraryApi.Intf;

type
  /// <summary>IDdcLibraryApi on the functions of Windows.</summary>
  TDdcWindowsLibraryApi = class(TInterfacedObject, IDdcLibraryApi)
  public
    /// <summary>Loads a library; gives 0 if it can not be loaded.</summary>
    function LoadLibrary(const AFileName: string): HMODULE;
    /// <summary>Frees a library loaded with LoadLibrary.</summary>
    function FreeLibrary(const AModule: HMODULE): Boolean;
    /// <summary>The address of an export of the library; nil if it is not there.</summary>
    function GetProcAddress(const AModule: HMODULE; const AName: string): Pointer;
  end;

implementation

uses
  Windows;

{ TDdcWindowsLibraryApi }

function TDdcWindowsLibraryApi.LoadLibrary(const AFileName: string): HMODULE;
begin
  Result := Windows.LoadLibrary(PChar(AFileName));
end;

function TDdcWindowsLibraryApi.FreeLibrary(const AModule: HMODULE): Boolean;
begin
  Result := Windows.FreeLibrary(AModule);
end;

function TDdcWindowsLibraryApi.GetProcAddress(const AModule: HMODULE; const AName: string): Pointer;
begin
  Result := Windows.GetProcAddress(AModule, PChar(AName));
end;

end.
