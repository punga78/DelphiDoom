{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - the loading of the compiler libraries                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.LibraryApi.Intf;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

type
  /// <summary>What the transport towards the compiler DLLs asks to the operating system.</summary>
  IDdcLibraryApi = interface
    ['{5B0E2C71-9A3D-4F86-B1C4-7E2D08A6F953}']
    /// <summary>Loads a library; gives 0 if it can not be loaded.</summary>
    function LoadLibrary(const AFileName: string): HMODULE;
    /// <summary>Frees a library loaded with LoadLibrary.</summary>
    function FreeLibrary(const AModule: HMODULE): Boolean;
    /// <summary>The address of an export of the library; nil if it is not there.</summary>
    function GetProcAddress(const AModule: HMODULE; const AName: string): Pointer;
  end;

implementation

end.
