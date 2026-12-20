{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the files of the ARB programs (contract)       }
{                                                                              }
{  What R_LoadARBProgram asks of the file system of id Tech 4: the bytes of    }
{  a file of glprogs/. Written for the repository.                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ProgramSource.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The file system as the loading of the programs uses it (fileSystem->ReadFile)</summary>
  ID3ProgramSource = interface
    ['{6E1B3D74-A925-4C08-8F3B-D5A27C619E40}']
    /// <summary>
    ///   The bytes of the file (a relative path with '/', 'glprogs/interaction.vfp') as they are on the disk or in
    ///   the pack; False if there is no such file
    /// </summary>
    function ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
  end;

implementation

end.
